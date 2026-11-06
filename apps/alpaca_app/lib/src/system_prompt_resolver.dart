import 'package:servers_domain/servers_domain.dart';

/// Returns a resolver that looks up the effective system prompt for a model
/// on the currently active server.
///
/// The active server is read on every call, so switching servers takes effect
/// on the next send without rebuilding the resolver.
Future<String?> Function(String modelName) systemPromptResolverFor(
  ServerRepository serverRepository,
) {
  final getSystemPrompt = GetSystemPromptForModel(serverRepository);
  return (modelName) async {
    final active = await serverRepository.getActiveServer();
    return getSystemPrompt(active.id, modelName);
  };
}
