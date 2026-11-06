/// The kind of server a profile connects to.
enum BackendType {
  ollama(
    label: 'Ollama',
    defaultUrl: 'http://localhost:11434',
    usesAuthToken: false,
  ),
  lmStudio(
    label: 'LM Studio',
    defaultUrl: 'http://localhost:1234',
    usesAuthToken: true,
  );

  const BackendType({
    required this.label,
    required this.defaultUrl,
    required this.usesAuthToken,
  });

  /// The name shown to the user.
  final String label;

  /// The address the server listens on when installed locally.
  final String defaultUrl;

  /// Whether requests may carry a stored API token.
  final bool usesAuthToken;
}
