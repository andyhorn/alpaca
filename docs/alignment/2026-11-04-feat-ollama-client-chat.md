---
title: "feat: Alpaca - Chat Feature Implementation (Phase 1)"
type: feat
date: 2026-11-04
status: done
---

# Alpaca - Chat Feature Implementation (Phase 1)

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)

---

## Overview

This plan covers the implementation of the **Chat Feature** for Alpaca - the core functionality enabling users to interact with Ollama models through a chat-like interface. This is **Phase 1** of the application.

**Architecture:** Feature-First Clean Architecture (FFCA)

**Tech Stack:**
- flutter_bloc for state management
- http for API requests
- simple_routes with code generation for navigation

---

## Feature Scope

### In Scope

1. **Chat Interface**
   - Multi-turn conversation with selected model
   - Streaming responses (real-time text delivery)
   - Model selection per chat
   - Basic message management (send, clear)

2. **Web Tools**
   - `web_fetch` tool: Fetch and read web pages
   - Integration with Ollama tools API
   - Result display in chat

3. **Server Connection**
   - Configure Ollama server URL
   - List available models
   - Model selection for chat

### Out of Scope

- Model download/delete management (deferred to Phase 2)
- Multiple simultaneous chats (deferred to Phase 3)
- Server discovery (deferred to Phase 4)
- Authentication (deferred to future phase)

---

## Layer-by-Layer Implementation

### chat_domain Package

**Purpose:** Pure Dart business logic, no Flutter dependencies

**Structure:**
```
features/chat/chat_domain/
├── lib/
│   ├── chat_domain.dart           # Barrel
│   └── src/
│       ├── models/
│       │   ├── message.dart       # Message, ToolCall, ToolResult, Role
│       │   ├── model.dart         # OllamaModel, ModelDetails
│       │   └── chat_session.dart  # ChatSession
│       ├── repositories/
│       │   ├── chat_repository.dart  # Repository interface
│       │   └── repositories.dart     # Barrel
│       └── use_cases/
│           ├── use_cases.dart     # Base classes
│           ├── chat/              # Chat operations
│           │   ├── send_message.dart
│           │   ├── get_chat_history.dart
│           │   ├── save_chat_session.dart
│           │   └── delete_chat_session.dart
│           └── models/            # Model operations
│               ├── list_models.dart
│               └── select_model.dart
└── pubspec.yaml
```

**Models:**
- `Message` - Chat message with role, content, timestamp, tool calls/results
- `OllamaModel` - Ollama model with name, size, digest, details
- `ChatSession` - Chat session with model, messages, timestamps
- `ChatUpdate` - Stream update types (start, partial, response, tool, error, complete)

**Use Cases:**
- `SendMessage` - Send message, stream response
- `GetChatHistory` - Retrieve past chats
- `SaveChatSession` - Persist session to local storage
- `DeleteChatSession` - Remove session
- `ListModels` - Get available models from server
- `SelectModel` - Set active model

**Repository Interface:**
```dart
abstract interface class ChatRepository {
  Future<List<OllamaModel>> listModels();
  /// [history] carries the earlier turns so the model keeps context.
  Stream<ChatUpdate> sendMessage({
    required String message,
    required String modelName,
    List<Message> history = const [],
    List<ToolCall>? toolCalls,
  });
  Future<List<ChatSession>> getChatHistory();
  Future<void> saveChatSession(ChatSession session);
  Future<void> deleteChatSession(String sessionId);
  Future<void> clearChatHistory();
  Future<void> selectModel(String modelName);
  Future<String?> getSelectedModel();
}
```

---

### chat_data Package

**Purpose:** Ollama API implementation, HTTP client

**Structure:**
```
features/chat/chat_data/
├── lib/
│   ├── chat_data.dart             # Barrel
│   └── src/
│       ├── data_sources/
│       │   ├── ollama_api.dart    # HTTP client wrapper
│       │   ├── ollama_api.darti   # DTOs
│       │   └── local_storage.dart # Session persistence
│       ├── mappers/
│       │   ├── message_mapper.dart
│       │   └── model_mapper.dart
│       └── repositories/
│           └── chat_repository_impl.dart
└── pubspec.yaml
```

**Data Sources:**
- `OllamaApi` - HTTP client for Ollama endpoints:
  - `POST /api/chat` - Chat completions (streaming)
  - `GET /api/tags` - List models
  - `POST /api/generate` - Generate completion
  - `POST /api/pull` - Download model
  - `DELETE /api/delete` - Delete model
  - `POST /api/show/{model}` - Model details
- `LocalStorage` - JSON-based session storage using SharedPreferences

---

### chat_presentation Package

**Purpose:** Blocs, screens, widgets

**Structure:**
```
features/chat/chat_presentation/
├── lib/
│   ├── chat_presentation.dart     # Barrel
│   └── src/
│       ├── chat/
│       │   ├── bloc/
│       │   │   ├── chat.dart      # Barrel
│       │   │   ├── chat_bloc.dart
│       │   │   ├── chat_event.dart
│       │   │   └── chat_state.dart
│       │   └── views/
│       │       ├── views.dart     # Barrel
│       │       ├── chat_screen.dart   # DI: builds the bloc from the repository
│       │       ├── chat_view.dart
│       │       ├── chat_input.dart
│       │       └── message_bubble.dart
│       ├── model_selection/
│       │   └── views/
│       │       └── model_selector.dart
│       └── tools/                 # Sprint 3
│           ├── web_fetch/
│           │   ├── web_fetch_bloc.dart
│           │   └── web_fetch_widget.dart
│           └── tool_executor.dart
└── pubspec.yaml
```

**Bloc State:**
```dart
enum ChatConversationStatus { starting, ready, sending, error }

class ChatState {
  final ChatConversationStatus status;
  final List<OllamaModel> models;
  final String? selectedModel;
  final List<Message> messages;
  final String? error;

  bool get isStarting;
  bool get isSending;
  bool get hasModels;
  bool get canSend;
}
```

Events: `ChatStarted`, `ChatMessageSubmitted`, `ChatModelSelected`, `ChatCleared`, `ChatErrorDismissed`. The streamed response is folded into the last assistant message with `emit.forEach`, so no per-chunk events are needed.

**Web Tool Integration:**
```dart
class WebFetchTool {
  Future<ToolResult> fetch(String url) async {
    final response = await http.get(Uri.parse(url));
    return ToolResult.success(url, await _extractContent(response.body));
  }
}
```

---

## Navigation with simple_routes (Code Generation)

**Route Blueprint:**
```dart
// apps/alpaca_app/lib/routes/route_names.dart
import 'package:simple_routes/simple_routes.dart';

part 'route_names.g.dart';

@Route('/')
abstract class Root {}

@Route('chat')
abstract class Chat {}

@Route('chat/:sessionId', parent: Chat)
abstract class ChatSession({
  @Path('sessionId') required final String id,
}) {}

@Route('models')
abstract class Models {}
```

**Generated Code:**
```dart
// route_names.g.dart (auto-generated)
class ChatSessionRouteData implements SimpleRouteData {
  const ChatSessionRouteData({required this.id});
  factory ChatSessionRouteData.fromState(GoRouterState state);
  final String id;
  @override
  Map<String, String> get parameters => {'sessionId': id};
}
```

**Usage:**
```dart
const ChatSessionRoute().go(context, data: const ChatSessionRouteData(id: '123'));

builder: (context, state) {
  final data = ChatSessionRouteData.fromState(state);
  return ChatScreen(sessionId: data.id);
}
```

---

## Dependencies (Latest Compatible Versions)

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_bloc: ^9.1.1
  go_router: ^17.5.0
  simple_routes: ^3.0.0
  simple_routes_annotations: ^3.0.0
  http: ^1.6.0
  stream_transform: ^2.1.2
  uuid: ^4.6.0
  shared_preferences: ^2.5.6
  path_provider: ^2.1.6

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0
  simple_routes_generator: ^3.0.0
  build_runner: ^2.16.2
```

**Platform Support:**
- Web ✅
- iOS ✅
- Android ✅

---

## Implementation Order

### Sprint 1: Foundation
1. **Setup** ✅ (Complete)
   - FFCA monorepo structure at `~/development/alpaca`
   - All workspace packages with correct pubspec.yaml files
   - Dependencies installed with latest compatible versions via `dart pub`
   - Git repository initialized

2. **chat_domain**
   - ✅ Models (Message, OllamaModel, ChatSession, ToolCall, ToolResult)
   - ✅ Repository interface with ChatUpdate types
   - ✅ Use cases (SendMessage, GetChatHistory, etc.)
   - ✅ Barrel files verified and exports fixed for proper imports

3. **chat_data**
   - ✅ Ollama API client with HTTP endpoints
   - ✅ LocalStorage for session persistence
   - ✅ Repository implementation completed (list models, streaming chat, history, model selection)

4. **shared/ollama_client**
   - ✅ Created package structure

### Sprint 2: Chat Screen
5. **chat_presentation**
   - ✅ ChatBloc with state management (models, selection, streaming, errors)
   - ✅ ChatScreen with message list UI
   - ✅ ChatInput widget
   - ✅ MessageBubble component

6. **Navigation**
   - ✅ Route blueprint files using simple_routes annotations
   - ✅ Code generation with `dart run build_runner build`
   - ✅ Dependency injection setup (`ChatScreen` builds the bloc from `ChatRepository`; app composition root supplies the repository)

### Sprint 3: Tools Integration
> Detailed plan: [Chat Tools Integration](./2026-11-04-feat-chat-tools-integration.md) (agent loop in `chat_domain`, generic `ChatTool` + `web_fetch`).

7. **Web Tool**
   - ✅ Implement web fetch functionality (`WebFetchTool` in `chat_data`, registered in the app composition root)
   - ✅ Create tool executor (generic `ChatTool` + `ToolRegistry` in `chat_domain`; `SendMessage` runs a bounded agent loop, max 3 rounds)
   - ✅ Integrate with Ollama tools API (repository advertises `ToolSpec`s, surfaces tool-call chunks as `ChatUpdateType.tool`)
   - ✅ Display tool results in chat (bloc folds executed calls into the transcript; bubbles render call chips and `Role.tool` results)

### Sprint 4: Polish
8. **Model Selection**
   - ✅ List models from server
   - ✅ Select model per chat (app bar dropdown, choice persisted)
   - ✅ Display model info (parameter size, quantization, and download size in the picker menu)

9. **Error Handling**
   - ✅ Network error states (banner with dismiss + retry)
   - ✅ Timeout handling (one-shot calls time out after 15s; streaming calls after 2min without a first chunk — Ollama stays silent while a cold model loads — as `OllamaNetworkException` with a readable message)
   - ✅ User-friendly error messages (mapped in `ChatBloc._describe`: network → actionable hint pointing at settings; API errors → the server's own message; timeouts → short readable line)

10. **Testing**
    - ✅ Unit tests for domain models
    - ✅ Integration tests for repository
    - ✅ Widget tests for presentation (bloc + screen)

---

## Sprint 2 Changes (2026-11-04)

**Domain**
- `ChatRepository.sendMessage` gained `List<Message> history`. Without it every turn reached Ollama with no context, so replies ignored the conversation so far.
- Added the `GetSelectedModel` use case so the bloc can restore the last model choice on startup.

**Data**
- `ChatRepositoryImpl.sendMessage` replays `history` as `ChatMessageDto`s before the new user message, in order, preserving each `Role`.

**Presentation**
- New package `features/chat/chat_presentation` (dependencies: `flutter_bloc`, `chat_domain`, `patch`, `uuid`). It has no dependency on `chat_data`; the repository arrives through `ChatScreen`.
- `ChatBloc` handles model loading/selection, streaming via `emit.forEach` (stream errors become `ChatConversationStatus.error` while keeping partial content), clearing, and error dismissal.
- `ChatScreen` is the feature's composition root: it builds the four use cases from the injected `ChatRepository` and dispatches `ChatStarted`.
- Views: `ChatView` (app bar model dropdown + clear action, error banner, empty states, reversed message list so streaming follows the newest message), `ChatInput` (send on button or keyboard action), `MessageBubble` (role-labelled, user right / assistant left, inline progress while empty).
- App wiring: `AppDependencies` now owns a `ChatRepository` built over the shared `OllamaClient`; the router renders `ChatScreen` at `chat`; the placeholder `chat_stub_view.dart` is removed.

**Deliberately deferred**
- Conversation persistence: `LocalStorage` stores a single session under one key and `saveChatSession` overwrites it, so the bloc keeps the session in memory and does not call `saveChatSession`. Fixing storage is a separate task.
- Tool calls/`tools` UI (Sprint 3), request timeouts, and model detail display.

**Tests:** 18 new tests in `chat_presentation` (bloc + widget), 2 added in `chat_domain`, 1 in `chat_data`.

---

## Sprint 3 Changes (2026-11-04/05)

**Tools (see the [tools prep doc](./2026-11-04-feat-chat-tools-integration.md))**
- `ChatTool`/`ToolSpec`/`ToolRegistry` in `chat_domain`; `SendMessage` runs a bounded agent loop (max 3 tool rounds). The repository advertises tools and reports tool-call chunks; the loop executes, feeds results back, and never crashes on unknown tools or invalid JSON args.

**Thinking models**
- Ollama streams reasoning-capable models' traces (nemotron, deepseek-r1) in `message.thinking`, which the DTOs previously dropped — a full round could "finish" with nothing displayed. `ChatUpdate` and `Message` now carry `thinking`; the assistant bubble renders a collapsible *Thought process* section, expanded while it is the only content. Thinking is never replayed to the server.

**Wire-format robustness**
- Tool-call `arguments` arrive as a JSON-encoded string *or* a decoded object depending on endpoint/version; the DTO accepts both and the repository normalizes (string in the domain, object on the wire). Native tool calls omitting `id`/`type` get a synthesized id.
- Requests that never answer now time out (15s one-shot, 2min first chunk — Ollama is silent while a cold model loads) as `OllamaNetworkException`, so the chat shows the error banner with retry instead of a stuck spinner.

**App**
- Server settings dialog (Ollama URL + optional web-fetch proxy template on web), applied without a restart; dev CORS proxy at `scripts/cors_proxy.dart`.

**Tests:** chat_domain 43, chat_data 44, chat_presentation 25, ollama_client 48.

---

## Acceptance Criteria

**Phase 1 Complete when:**
- [x] App connects to Ollama server on LAN (verified during Chrome testing against an Ollama server on another device, with the address entered in settings)
- [x] List available models from server
- [x] User can select a model for chat
- [x] Send messages and receive streaming responses
- [x] Web fetch tool works and results display in chat (verified end-to-end in Chrome against a live Ollama server with nemotron: thinking streamed, tool call parsed from the native wire format, result executed and displayed)
- [x] Error states handled gracefully (banner with retry, friendly copy for network/API/timeout failures; server-provided messages shown as-is)
- [x] Chat history cleared on demand (superseded 2026-11-05 by "New chat" + delete-from-list — a cleared conversation is a deleted conversation in a session world; see `2026-11-05-feat-chat-sessions.md`)
- [ ] Works on web, iOS, and Android platforms
- [x] Unit tests pass
- [x] Widget tests pass
- [x] Integration tests pass (repository behaviour over a fake HTTP client)

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Ollama API changes | Abstract HTTP calls in ollama_client package |
| Streaming response handling | Use stream_transform for clean stream processing |
| Network failures | Retry logic, user-friendly error messages |
| Web CORS issues | Proxy server or Ollama CORS config |
| Platform-specific issues | Test on all three platforms. **Findings from the 2026-11-04 audit (device pass still pending):** iOS App Transport Security blocks cleartext HTTP — Ollama speaks `http://`, so `Info.plist` needs an ATS exception (e.g. `NSAllowsLocalNetworking`) before an iOS run; Android release builds lack the `INTERNET` permission (debug manifest only) and need `usesCleartextTraffic` for LAN IPs. |

---

## Testing Strategy

- **Unit tests:** Domain models, use cases, mappers
- **Integration tests:** Repository with mock HTTP client
- **Widget tests:** Presentation layer components
- **E2E tests:** Full chat flow with mocked server

---

*This plan follows VGV's FFCA spec. Dependencies flow unidirectionally: presentation → domain, data → domain, nothing depends on app.*
