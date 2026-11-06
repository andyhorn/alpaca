import '../repositories/server_repository.dart';

/// Gets the effective system prompt for a specific model on a server.
///
/// Resolves the prompt using the precedence: per-model > global > null.
class GetSystemPromptForModel {
  final ServerRepository repository;

  const GetSystemPromptForModel(this.repository);

  /// Returns the effective system prompt for [modelName] on the server with
  /// [serverId], or null if no prompt is configured.
  ///
  /// Resolution order:
  /// 1. Per-model prompt (if set and not blank)
  /// 2. Global prompt (if set and not blank)
  /// 3. null (no prompt configured)
  Future<String?> call(String serverId, String modelName) async {
    final servers = await repository.listServers();
    final profile = servers.firstWhere((server) => server.id == serverId);
    return profile.prompts.getPromptForModel(modelName);
  }
}
