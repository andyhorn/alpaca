import '../models/server_profile.dart';
import '../models/system_prompt_configuration.dart';
import '../repositories/server_repository.dart';

/// Updates the system prompt configuration for a server.
///
/// Creates a new profile with the updated prompts and persists it.
class UpdateSystemPromptConfiguration {
  final ServerRepository repository;

  const UpdateSystemPromptConfiguration(this.repository);

  /// Updates the system prompt configuration for the server with [serverId].
  ///
  /// Returns the updated [ServerProfile] with the new prompts.
  Future<ServerProfile> call(
    String serverId,
    SystemPromptConfiguration prompts,
  ) async {
    final profile = await repository.listServers().then(
      (servers) => servers.firstWhere((s) => s.id == serverId),
    );
    final updated = profile.copyWith(prompts: prompts);
    await repository.updateServer(updated);
    return updated;
  }
}
