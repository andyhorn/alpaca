const _lmStudioDefaultPort = 1234;

final _whitespace = RegExp(r'\s');

/// True when [candidate] is an absolute http(s) address with no whitespace and
/// a non-empty host — the rule every layer applies to server URLs (S7).
///
/// The user-facing error copy stays in the presentation layer; this is
/// only the predicate, used by the edit dialog to decide what may be saved.
bool isValidServerUrl(String candidate) {
  final trimmed = candidate.trim();
  final parsed = Uri.tryParse(trimmed);
  if (parsed == null || trimmed.isEmpty || parsed.host.isEmpty) return false;
  if (trimmed.contains(_whitespace)) return false;
  return parsed.scheme == 'http' || parsed.scheme == 'https';
}

/// Removes a trailing `/v1` path segment (and any trailing slashes) from
/// [url].
///
/// LM Studio documents its OpenAI-compatible base as `http://host:1234/v1`,
/// so users paste that. The client builds its own paths from the origin.
/// Only the parsed path is edited, so a host named `v1` stays intact; text
/// that has no host to parse is cut by the same rule on the raw string.
String stripV1Suffix(String url) {
  final trimmed = url.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.hasAuthority) return _stripV1FromText(trimmed);

  final segments = uri.path.split('/');
  while (segments.isNotEmpty && segments.last.isEmpty) {
    segments.removeLast();
  }
  if (segments.isEmpty || segments.last.toLowerCase() != 'v1') return trimmed;
  segments.removeLast();
  return uri.replace(path: segments.join('/')).toString();
}

String _stripV1FromText(String trimmed) {
  final withoutSlashes = trimmed.replaceFirst(RegExp(r'/+$'), '');
  final stripped = withoutSlashes.replaceFirst(
    RegExp(r'/v1$', caseSensitive: false),
    '',
  );
  return stripped == withoutSlashes ? trimmed : stripped;
}

/// Turns what a user typed into the address that is saved.
///
/// The input is trimmed. Empty input, or input containing whitespace, is
/// returned as is. A missing scheme becomes `http://` before any parsing,
/// because [Uri.tryParse] misreads a bare `host:port`; text with no host is
/// returned at that point, so [isValidServerUrl] rejects it.
///
/// The rest is edited as text, in four parts: the scheme (lower-cased), the
/// authority (any `userinfo@` as typed, the host lower-cased, and the port),
/// the path, and the `?` or `#` remainder, which is kept verbatim. An `http`
/// address with no explicit port gets LM Studio's `:1234`; an `https` address
/// with no port is left alone, as it may sit behind a reverse proxy. An
/// explicit port is always kept, including a scheme-default `:80` or `:443`.
/// In the path only, trailing slashes and a trailing `/v1` are removed until
/// neither remains, so normalizing twice gives the same address.
String normalizeServerUrl(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return trimmed;
  if (trimmed.contains(_whitespace)) return trimmed;

  final withScheme = trimmed.contains('://') ? trimmed : 'http://$trimmed';
  final parsed = Uri.tryParse(withScheme);
  if (parsed == null || parsed.host.isEmpty) return withScheme;

  final schemeEnd = withScheme.indexOf('://');
  final scheme = withScheme.substring(0, schemeEnd).toLowerCase();
  final rest = withScheme.substring(schemeEnd + 3);
  final authorityEnd = _indexOrEnd(rest, RegExp(r'[/?#]'), 0);
  final pathEnd = _indexOrEnd(rest, RegExp(r'[?#]'), authorityEnd);
  final rawAuthority = rest.substring(0, authorityEnd);
  final authority = _normalizeAuthority(scheme, rawAuthority);
  final path = _normalizePath(rest.substring(authorityEnd, pathEnd));
  final suffix = rest.substring(pathEnd);
  return '$scheme://$authority$path$suffix';
}

final _trailingPort = RegExp(r':\d+$');
final _trailingSlashes = RegExp(r'/+$');
final _trailingV1 = RegExp(r'/v1$', caseSensitive: false);

int _indexOrEnd(String text, Pattern pattern, int start) {
  final index = text.indexOf(pattern, start);
  return index < 0 ? text.length : index;
}

String _normalizeAuthority(String scheme, String authority) {
  final userinfoEnd = authority.lastIndexOf('@') + 1;
  final userinfo = authority.substring(0, userinfoEnd);
  var hostPort = authority.substring(userinfoEnd);

  // A bare trailing colon names no port.
  if (hostPort.endsWith(':') && !hostPort.endsWith('::')) {
    hostPort = hostPort.substring(0, hostPort.length - 1);
  }

  final portStart = _explicitPortStart(hostPort);
  final hasPort = portStart >= 0;
  final host = (hasPort ? hostPort.substring(0, portStart) : hostPort)
      .toLowerCase();
  final port = hasPort ? hostPort.substring(portStart) : '';
  final needsPort = scheme == 'http' && !hasPort;
  return '$userinfo$host${needsPort ? ':$_lmStudioDefaultPort' : port}';
}

/// The index of an explicit `:<digits>` port, or -1. A colon inside IPv6
/// brackets is not a port separator.
int _explicitPortStart(String hostPort) {
  final bracketEnd = hostPort.lastIndexOf(']');
  final match = _trailingPort.firstMatch(hostPort);
  if (match == null || match.start < bracketEnd) return -1;
  return match.start;
}

String _normalizePath(String path) {
  var current = path;
  while (true) {
    final next = current
        .replaceFirst(_trailingSlashes, '')
        .replaceFirst(_trailingV1, '');
    if (next == current) return current;
    current = next;
  }
}
