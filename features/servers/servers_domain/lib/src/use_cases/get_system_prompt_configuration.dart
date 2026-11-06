import '../models/system_prompt_configuration.dart';
import '../repositories/server_repository.dart';

/// Gets the system prompt configuration for a server.
///
/// Returns the [SystemPromptConfiguration] for the server with the given ID.
class GetSystemPromptConfiguration {
  final ServerRepository repository;

  const GetSystemPromptConfiguration(this.repository);

  /// Returns the system prompt configuration for the server with [serverId].
  Future<SystemPromptConfiguration> call(String serverId) async {
    final profile = await repository.listServers().then(
      (servers) => servers.firstWhere((s) => s.id == serverId),
    );
    return profile.prompts;
  }
}
