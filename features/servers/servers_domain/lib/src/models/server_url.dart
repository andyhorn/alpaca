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
