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
/// The input is trimmed. A missing scheme becomes `http://`, before any
/// parsing, because [Uri.tryParse] misreads a bare `host:port`. An `http`
/// address with no port gets LM Studio's `:1234`; an `https` address with
/// no port is left alone, as it may sit behind a reverse proxy. An explicit
/// port is kept, including a scheme-default `:80` or `:443`, and a pasted
/// `/v1` is removed. A trailing slash after a bare host is dropped.
///
/// Input that has no host, or that contains whitespace, is returned with at
/// most the scheme added, so [isValidServerUrl] rejects it.
String normalizeServerUrl(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return trimmed;

  if (trimmed.contains(_whitespace)) return trimmed;

  final withScheme = trimmed.contains('://') ? trimmed : 'http://$trimmed';
  final parsed = Uri.tryParse(withScheme);
  if (parsed == null || parsed.host.isEmpty) return withScheme;

  if (_hasExplicitPort(withScheme)) {
    return _normalizeWithExplicitPort(withScheme);
  }

  final needsPort = parsed.scheme == 'http' && !parsed.hasPort;
  final withPort = needsPort
      ? parsed.replace(port: _lmStudioDefaultPort)
      : parsed;
  final stripped = stripV1Suffix(withPort.toString());
  return stripped.replaceFirstMapped(_bareHostSlash, (match) => match[1]!);
}

final _bareHostSlash = RegExp(r'^([^/?#]+://[^/?#]+)/+$');
final _trailingPort = RegExp(r':\d+$');

/// The text after `://` up to the first `/`, `?` or `#`, without userinfo.
String _hostAndPort(String urlWithScheme) {
  final afterScheme = urlWithScheme.substring(urlWithScheme.indexOf('://') + 3);
  final end = afterScheme.indexOf(RegExp(r'[/?#]'));
  final authority = end < 0 ? afterScheme : afterScheme.substring(0, end);
  return authority.substring(authority.lastIndexOf('@') + 1);
}

/// Dart's [Uri] drops a scheme-default port, so an explicit one is found in
/// the raw text instead.
bool _hasExplicitPort(String urlWithScheme) {
  final hostAndPort = _hostAndPort(urlWithScheme);
  if (hostAndPort.startsWith('[')) {
    final close = hostAndPort.indexOf(']');
    return close >= 0 && _trailingPort.hasMatch(hostAndPort.substring(close));
  }
  return _trailingPort.hasMatch(hostAndPort);
}

String _normalizeWithExplicitPort(String urlWithScheme) {
  final schemeEnd = urlWithScheme.indexOf('://');
  final scheme = urlWithScheme.substring(0, schemeEnd).toLowerCase();
  final rest = urlWithScheme.substring(schemeEnd + 3);
  final pathStart = rest.indexOf(RegExp(r'[/?#]'));
  final authority = pathStart < 0 ? rest : rest.substring(0, pathStart);
  final tail = pathStart < 0 ? '' : rest.substring(pathStart);
  final path = tail.replaceFirst(RegExp(r'/+$'), '');
  final withoutV1 = path.replaceFirst(
    RegExp(r'/v1$', caseSensitive: false),
    '',
  );
  return '$scheme://$authority$withoutV1';
}
