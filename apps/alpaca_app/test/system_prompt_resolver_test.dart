import 'package:alpaca_app/src/system_prompt_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servers_domain/servers_domain.dart';

class _FakeServerRepository implements ServerRepository {
  _FakeServerRepository(this.servers, this.activeId);

  final List<ServerProfile> servers;
  String activeId;

  @override
  Future<List<ServerProfile>> listServers() async => List.of(servers);

  @override
  Future<ServerProfile> getActiveServer() async =>
      servers.firstWhere((s) => s.id == activeId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ServerProfile _server(String id, SystemPromptConfiguration prompts) {
  return ServerProfile(
    id: id,
    name: id,
    url: 'http://$id:11434',
    addedAt: DateTime.utc(2026, 11, 7),
    prompts: prompts,
  );
}

void main() {
  test('returns the active server global prompt', () async {
    final repository = _FakeServerRepository([
      _server('a', const SystemPromptConfiguration(globalPrompt: 'be brief')),
    ], 'a');

    final resolve = systemPromptResolverFor(repository);

    expect(await resolve('llama3'), 'be brief');
  });

  test('prefers the per-model prompt over the global one', () async {
    final repository = _FakeServerRepository([
      _server(
        'a',
        const SystemPromptConfiguration(
          globalPrompt: 'global',
          modelPrompts: {'llama3': 'specific'},
        ),
      ),
    ], 'a');

    final resolve = systemPromptResolverFor(repository);

    expect(await resolve('llama3'), 'specific');
    expect(await resolve('other'), 'global');
  });

  test('returns null when no prompt is configured', () async {
    final repository = _FakeServerRepository([
      _server('a', const SystemPromptConfiguration()),
    ], 'a');

    final resolve = systemPromptResolverFor(repository);

    expect(await resolve('llama3'), isNull);
  });

  test('re-reads the active server on every call', () async {
    final repository = _FakeServerRepository([
      _server('a', const SystemPromptConfiguration(globalPrompt: 'from a')),
      _server('b', const SystemPromptConfiguration(globalPrompt: 'from b')),
    ], 'a');

    final resolve = systemPromptResolverFor(repository);
    expect(await resolve('llama3'), 'from a');

    repository.activeId = 'b';

    expect(await resolve('llama3'), 'from b');
  });
}
