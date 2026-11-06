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
  /// 1. Per-model prompt (if configured for [modelName])
  /// 2. Global prompt (if configured)
  /// 3. null (no prompt configured)
  Future<String?> call(String serverId, String modelName) async {
    final profile = await repository.listServers().then(
      (servers) => servers.firstWhere((s) => s.id == serverId),
    );
    return profile.getSystemPromptForModel(modelName);
  }
}
