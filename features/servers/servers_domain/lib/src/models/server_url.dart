import 'backend_type.dart';

/// True when [candidate] is an absolute http(s) address with a non-empty
/// host — the rule every layer applies to server URLs (S7).
///
/// The user-facing error copy stays in the presentation layer; this is
/// only the predicate, shared by the edit dialog (what may be saved) and
/// the repository's first-run seeding (what the legacy value may be).
bool isValidServerUrl(String candidate) {
  final trimmed = candidate.trim();
  final parsed = Uri.tryParse(trimmed);
  if (parsed == null || trimmed.isEmpty || parsed.host.isEmpty) return false;
  return parsed.scheme == 'http' || parsed.scheme == 'https';
}

/// Removes a trailing `/v1` path segment (and any trailing slashes) from
/// [url].
///
/// LM Studio documents its OpenAI-compatible base as `http://host:1234/v1`,
/// so users paste that. The client builds its own paths from the origin.
String stripV1Suffix(String url) {
  final trimmed = url.trim();
  final withoutSlashes = trimmed.replaceFirst(RegExp(r'/+$'), '');
  final stripped = withoutSlashes.replaceFirst(
    RegExp(r'/v1$', caseSensitive: false),
    '',
  );
  return stripped == withoutSlashes ? trimmed : stripped;
}

/// The URL to show after the user switches [to] from [from] in the add form.
///
/// [current] is replaced by the new backend's default only when it is empty
/// or still the other backend's default, so an address the user typed is
/// never overwritten.
String urlAfterBackendSwitch({
  required String current,
  required BackendType from,
  required BackendType to,
}) {
  final trimmed = current.trim();
  if (trimmed.isEmpty || trimmed == from.defaultUrl) return to.defaultUrl;
  return current;
}
