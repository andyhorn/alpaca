import 'package:chat_data/src/data_sources/local_storage.dart';
import 'package:chat_data/src/data_sources/ollama_chat_backend.dart';
import 'package:chat_data/src/repositories/chat_repository_impl.dart';
import 'package:chat_domain/chat_domain.dart' as domain;
import 'package:flutter_test/flutter_test.dart';
import 'package:ollama_client/ollama_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOllamaClient extends OllamaClient {
  _FakeOllamaClient() : super(Uri.parse('http://localhost'));

  List<ChatMessageDto>? lastMessages;
  List<ToolDto>? lastTools;
  List<ChatChunkDto> chunks = [];
  List<RunningModelDto> running = [];

  @override
  Future<List<OllamaModelDto>> listModels() async => [];

  @override
  Future<List<RunningModelDto>> ps() async => running;

  @override
  Stream<ChatChunkDto> chat({
    required String model,
    required List<ChatMessageDto> messages,
    List<ToolDto>? tools,
  }) async* {
    lastMessages = messages;
    lastTools = tools;
    yield* Stream.fromIterable(chunks);
  }
}

void main() {
  group('ChatRepositoryImpl', () {
    test('listModels returns empty list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );

      final models = await repository.listModels();

      expect(models, isEmpty);
    });

    test('contextLength delegates to the backend', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeOllamaClient()
        ..running = [
          const RunningModelDto(
            name: 'llama3',
            model: 'llama3',
            contextLength: 4096,
          ),
        ];
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(client),
      );

      expect(await repository.contextLength('llama3'), 4096);
      expect(await repository.contextLength('unknown'), isNull);
    });

    test('sendMessage yields a complete update', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeOllamaClient()
        ..chunks = [
          const ChatChunkDto(
            model: 'llama3',
            message: ChatMessageDto(role: 'assistant', content: 'Hi'),
            done: true,
          ),
        ];
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(client),
      );

      final updates = await repository
          .sendMessage(message: 'Hi', modelName: 'llama3')
          .toList();

      expect(updates, hasLength(2));
      expect(updates.last.type, equals(domain.ChatUpdateType.complete));
      expect(client.lastTools, isNull);
    });

    test('sendMessage advertises requested tools to the client', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeOllamaClient()
        ..chunks = [const ChatChunkDto(model: 'llama3', done: true)];
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(client),
      );

      await repository
          .sendMessage(
            message: 'Hi',
            modelName: 'llama3',
            tools: const [
              domain.ToolSpec(
                name: 'web_fetch',
                description: 'Fetches a page.',
                parameters: {
                  'type': 'object',
                  'properties': {
                    'url': {'type': 'string'},
                  },
                },
              ),
            ],
          )
          .toList();

      final tools = client.lastTools;
      expect(tools, hasLength(1));
      expect(tools!.single.type, equals('function'));
      expect(tools.single.function.name, equals('web_fetch'));
      expect(tools.single.function.description, equals('Fetches a page.'));
      expect(tools.single.function.parameters, isNotNull);
    });

    test('sendMessage surfaces tool-call chunks as tool updates', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeOllamaClient()
        ..chunks = [
          const ChatChunkDto(
            model: 'llama3',
            message: ChatMessageDto(
              role: 'assistant',
              toolCalls: [
                ToolCallDto(
                  id: 'call-1',
                  type: 'function',
                  function: FunctionCallDto(
                    name: 'web_fetch',
                    arguments: '{"url":"https://example.com"}',
                  ),
                ),
              ],
            ),
            done: true,
          ),
          const ChatChunkDto(model: 'llama3', done: true),
        ];
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(client),
      );

      final updates = await repository
          .sendMessage(message: 'Hi', modelName: 'llama3')
          .toList();

      expect(updates.first.type, equals(domain.ChatUpdateType.tool));
      expect(updates.first.toolCallId, equals('call-1'));
      expect(updates.first.toolName, equals('web_fetch'));
      expect(
        updates.first.toolArguments,
        equals('{"url":"https://example.com"}'),
      );
      expect(updates.last.type, equals(domain.ChatUpdateType.complete));
    });

    test(
      'tool-call chunks with decoded object arguments are normalized',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final client = _FakeOllamaClient()
          ..chunks = [
            const ChatChunkDto(
              model: 'llama3',
              message: ChatMessageDto(
                role: 'assistant',
                toolCalls: [
                  ToolCallDto(
                    id: 'call-1',
                    type: 'function',
                    function: FunctionCallDto(
                      name: 'web_fetch',
                      arguments: {'url': 'https://example.com'},
                    ),
                  ),
                ],
              ),
              done: true,
            ),
          ];
        final repository = ChatRepositoryImpl(
          baseUrl: 'http://localhost',
          prefs: prefs,
          backend: OllamaChatBackend(client),
        );

        final updates = await repository
            .sendMessage(message: 'Hi', modelName: 'llama3')
            .toList();

        expect(
          updates.first.toolArguments,
          equals('{"url":"https://example.com"}'),
        );
      },
    );

    test('parses a native Ollama tool-call chunk without id or type', () async {
      // The payload that crashed parsing: native /api/chat tool calls carry
      // no id or type, and arguments as a decoded object.
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeOllamaClient()
        ..chunks = [
          const ChatChunkDto(
            model: 'llama3',
            message: ChatMessageDto(
              role: 'assistant',
              toolCalls: [
                ToolCallDto(
                  function: FunctionCallDto(
                    name: 'web_fetch',
                    arguments: {'url': 'https://en.wikipedia.org/wiki/Flutter'},
                  ),
                ),
              ],
            ),
            done: false,
          ),
          const ChatChunkDto(model: 'llama3', done: true),
        ];
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(client),
      );

      final updates = await repository
          .sendMessage(message: 'Hi', modelName: 'llama3')
          .toList();

      final toolUpdate = updates.first;
      expect(toolUpdate.type, equals(domain.ChatUpdateType.tool));
      // The id the model omitted is synthesized so tool results keep a key.
      expect(toolUpdate.toolCallId, isNotNull);
      expect(toolUpdate.toolName, equals('web_fetch'));
      expect(
        toolUpdate.toolArguments,
        equals('{"url":"https://en.wikipedia.org/wiki/Flutter"}'),
      );
      expect(updates.last.type, equals(domain.ChatUpdateType.complete));
    });

    test(
      'sendMessage surfaces thinking chunks from thinking-capable models',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final client = _FakeOllamaClient()
          ..chunks = [
            const ChatChunkDto(
              model: 'llama3',
              message: ChatMessageDto(role: 'assistant', thinking: 'Let me'),
              done: false,
            ),
            const ChatChunkDto(
              model: 'llama3',
              message: ChatMessageDto(role: 'assistant', thinking: ' think.'),
              done: false,
            ),
            const ChatChunkDto(
              model: 'llama3',
              message: ChatMessageDto(role: 'assistant', content: 'Answer'),
              done: true,
            ),
            const ChatChunkDto(model: 'llama3', done: true),
          ];
        final repository = ChatRepositoryImpl(
          baseUrl: 'http://localhost',
          prefs: prefs,
          backend: OllamaChatBackend(client),
        );

        final updates = await repository
            .sendMessage(message: 'Hi', modelName: 'llama3')
            .toList();

        expect(updates, hasLength(4));
        expect(updates[0].thinking, equals('Let me'));
        expect(updates[0].content, isNull);
        expect(updates[1].thinking, equals(' think.'));
        expect(updates[2].content, equals('Answer'));
        expect(updates[2].thinking, isNull);
        expect(updates.last.type, equals(domain.ChatUpdateType.complete));
      },
    );

    test('sendMessage replays tool-call and tool-result turns', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeOllamaClient()
        ..chunks = [const ChatChunkDto(model: 'llama3', done: true)];
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(client),
      );

      await repository
          .sendMessage(
            message: '',
            modelName: 'llama3',
            history: [
              domain.Message(
                role: domain.Role.assistant,
                content: '',
                toolCalls: [
                  domain.ToolCall(
                    id: 'call-1',
                    name: 'web_fetch',
                    arguments: '{"url":"https://example.com"}',
                  ),
                ],
              ),
              domain.Message(role: domain.Role.tool, content: 'page text'),
            ],
          )
          .toList();

      final messages = client.lastMessages!;
      expect(messages, hasLength(2));
      expect(messages[0].role, equals('assistant'));
      expect(messages[0].content, isNull);
      expect(messages[0].thinking, isNull);
      expect(messages[0].toolCalls, hasLength(1));
      expect(messages[0].toolCalls!.single.id, equals('call-1'));
      expect(messages[0].toolCalls!.single.function.name, equals('web_fetch'));
      // Outgoing tool_calls carry the decoded object form Ollama accepts.
      expect(messages[0].toolCalls!.single.function.arguments, {
        'url': 'https://example.com',
      });
      expect(messages[1].role, equals('tool'));
      expect(messages[1].content, equals('page text'));
    });

    test('sendMessage replays history before the new message', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _FakeOllamaClient();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(client),
      );

      await repository
          .sendMessage(
            message: 'Follow-up',
            modelName: 'llama3',
            history: [
              domain.Message(role: domain.Role.user, content: 'Hi'),
              domain.Message(role: domain.Role.assistant, content: 'Hello'),
            ],
          )
          .toList();

      expect(
        client.lastMessages?.map((message) => message.role),
        equals(['user', 'assistant', 'user']),
      );
      expect(
        client.lastMessages?.map((message) => message.content),
        equals(['Hi', 'Hello', 'Follow-up']),
      );
    });

    group('system prompt', () {
      Future<List<ChatMessageDto>?> sentMessages(String? systemPrompt) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final client = _FakeOllamaClient();
        final repository = ChatRepositoryImpl(
          baseUrl: 'http://localhost',
          prefs: prefs,
          backend: OllamaChatBackend(client),
        );

        await repository
            .sendMessage(
              message: 'Hi',
              modelName: 'llama3',
              history: [
                domain.Message(role: domain.Role.user, content: 'Earlier'),
              ],
              systemPrompt: systemPrompt,
            )
            .toList();
        return client.lastMessages;
      }

      test('is sent as the leading system message', () async {
        final messages = await sentMessages('Be brief.');

        expect(
          messages?.map((message) => message.role),
          equals(['system', 'user', 'user']),
        );
        expect(messages?.first.content, equals('Be brief.'));
      });

      for (final prompt in <String?>[null, '', '   ']) {
        test(
          'adds no system message for ${prompt == null ? 'null' : "'$prompt'"}',
          () async {
            final messages = await sentMessages(prompt);

            expect(
              messages?.map((message) => message.role),
              equals(['user', 'user']),
            );
          },
        );
      }
    });

    test('getChatHistory returns empty list', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );

      final sessions = await repository.getChatHistory();

      expect(sessions, isEmpty);
    });

    test('saveChatSession completes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );
      final session = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [],
        createdAt: DateTime.now(),
      );

      await expectLater(repository.saveChatSession(session), completes);
    });

    test('deleteChatSession completes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );

      await expectLater(repository.deleteChatSession('s1'), completes);
    });

    test('selectModel completes', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );

      await expectLater(repository.selectModel('llama3'), completes);
    });

    test('getSelectedModel returns null', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );

      final selected = await repository.getSelectedModel();

      expect(selected, isNull);
    });

    test(
      'clearChatHistory removes sessions but keeps other preferences',
      () async {
        SharedPreferences.setMockInitialValues({
          'some-key': 'value',
          'ollama_server_url': 'http://localhost:11434',
        });
        final prefs = await SharedPreferences.getInstance();
        final repository = ChatRepositoryImpl(
          baseUrl: 'http://localhost',
          prefs: prefs,
          backend: OllamaChatBackend(_FakeOllamaClient()),
        );
        await repository.saveChatSession(
          domain.ChatSession(
            id: 's1',
            model: 'llama3',
            title: 'Chat',
            messages: [],
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );

        await repository.clearChatHistory();

        expect(await repository.getChatHistory(), isEmpty);
        expect(prefs.getString('some-key'), 'value');
        expect(prefs.getString('ollama_server_url'), 'http://localhost:11434');
      },
    );

    test('deleteChatSession removes the stored session', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );
      final session = domain.ChatSession(
        id: 's1',
        model: 'llama3',
        title: 'Chat',
        messages: [],
        createdAt: DateTime.utc(2026, 1, 1),
      );
      await repository.saveChatSession(session);

      await repository.deleteChatSession('s1');

      expect(await repository.getChatHistory(), isEmpty);
    });

    test(
      'getChatHistory returns own and legacy sessions but not foreign ones',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repository = ChatRepositoryImpl(
          baseUrl: 'http://localhost',
          prefs: prefs,
          backend: OllamaChatBackend(_FakeOllamaClient()),
        );
        final storage = LocalStorage(prefs);
        await storage.saveChatSession(
          domain.ChatSession(
            id: 'foreign',
            model: 'llama3',
            title: 'Foreign',
            messages: [],
            createdAt: DateTime.utc(2026, 1, 1),
            serverUrl: 'http://other:11434',
          ),
        );
        await storage.saveChatSession(
          domain.ChatSession(
            id: 'legacy',
            model: 'llama3',
            title: 'Legacy',
            messages: [],
            createdAt: DateTime.utc(2026, 1, 2),
          ),
        );
        await repository.saveChatSession(
          domain.ChatSession(
            id: 'own',
            model: 'llama3',
            title: 'Own',
            messages: [],
            createdAt: DateTime.utc(2026, 1, 3),
          ),
        );

        final sessions = await repository.getChatHistory();

        expect(
          sessions.map((session) => session.id),
          unorderedEquals(['own', 'legacy']),
        );
      },
    );

    test('getChatHistory orders sessions most recent first', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );
      final storage = LocalStorage(prefs);
      await storage.saveChatSession(
        domain.ChatSession(
          id: 'created-first',
          model: 'llama3',
          title: 'Created first',
          messages: [],
          createdAt: DateTime.utc(2026, 1, 1),
          updatedAt: DateTime.utc(2026, 3, 1),
        ),
      );
      await storage.saveChatSession(
        domain.ChatSession(
          id: 'created-second',
          model: 'llama3',
          title: 'Created second',
          messages: [],
          createdAt: DateTime.utc(2026, 2, 1),
          serverUrl: 'http://localhost',
        ),
      );
      await storage.saveChatSession(
        domain.ChatSession(
          id: 'created-third',
          model: 'llama3',
          title: 'Created third',
          messages: [],
          createdAt: DateTime.utc(2026, 1, 15),
        ),
      );

      final sessions = await repository.getChatHistory();

      expect(
        sessions.map((session) => session.id),
        equals(['created-first', 'created-second', 'created-third']),
      );
    });

    test(
      'saveChatSession backfills a null serverUrl with the base url',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repository = ChatRepositoryImpl(
          baseUrl: 'http://localhost',
          prefs: prefs,
          backend: OllamaChatBackend(_FakeOllamaClient()),
        );
        await repository.saveChatSession(
          domain.ChatSession(
            id: 's1',
            model: 'llama3',
            title: 'Chat',
            messages: [],
            createdAt: DateTime.utc(2026, 1, 1),
          ),
        );

        final stored = await repository.getChatSession('s1');

        expect(stored?.serverUrl, equals('http://localhost'));
      },
    );

    test('saveChatSession keeps a non-null serverUrl unchanged', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );
      await repository.saveChatSession(
        domain.ChatSession(
          id: 's1',
          model: 'llama3',
          title: 'Chat',
          messages: [],
          createdAt: DateTime.utc(2026, 1, 1),
          serverUrl: 'http://other:11434',
        ),
      );

      final stored = await repository.getChatSession('s1');

      expect(stored?.serverUrl, equals('http://other:11434'));
    });

    test('getChatSession finds sessions on any server', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );
      final storage = LocalStorage(prefs);
      await storage.saveChatSession(
        domain.ChatSession(
          id: 'foreign',
          model: 'llama3',
          title: 'Foreign',
          messages: [],
          createdAt: DateTime.utc(2026, 1, 1),
          serverUrl: 'http://other:11434',
        ),
      );
      await storage.saveChatSession(
        domain.ChatSession(
          id: 'legacy',
          model: 'llama3',
          title: 'Legacy',
          messages: [],
          createdAt: DateTime.utc(2026, 1, 2),
        ),
      );

      final foreign = await repository.getChatSession('foreign');
      final legacy = await repository.getChatSession('legacy');

      expect(foreign?.serverUrl, equals('http://other:11434'));
      expect(legacy?.serverUrl, isNull);
    });

    test('getChatSession returns null for an unknown id', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );

      final session = await repository.getChatSession('unknown');

      expect(session, isNull);
    });

    test('deleteChatSession removes a foreign-server session', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ChatRepositoryImpl(
        baseUrl: 'http://localhost',
        prefs: prefs,
        backend: OllamaChatBackend(_FakeOllamaClient()),
      );
      final storage = LocalStorage(prefs);
      await storage.saveChatSession(
        domain.ChatSession(
          id: 'foreign',
          model: 'llama3',
          title: 'Foreign',
          messages: [],
          createdAt: DateTime.utc(2026, 1, 1),
          serverUrl: 'http://other:11434',
        ),
      );

      await repository.deleteChatSession('foreign');

      expect(await repository.getChatSession('foreign'), isNull);
    });
  });
}
