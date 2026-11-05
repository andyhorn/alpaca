---
title: "feat: Alpaca - Chat Feature Implementation (Phase 1)"
type: feat
date: 2026-11-04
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
  Stream<ChatUpdate> sendMessage(String message, String modelName);
  Future<List<ChatSession>> getChatHistory();
  Future<void> saveChatSession(ChatSession session);
  Future<void> deleteChatSession(String sessionId);
  Future<void> clearChatHistory();
  Future<void> selectModel(String modelName);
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
  - `POST /api/delete` - Delete model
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
│       │       ├── chat_view.dart
│       │       ├── chat_screen.dart
│       │       ├── chat_input.dart
│       │       └── message_bubble.dart
│       ├── model_selection/
│       │   ├── bloc/
│       │   │   └── model_selection_bloc.dart
│       │   └── views/
│       │       └── model_selector.dart
│       ├── tools/
│       │   ├── tools.dart         # Barrel
│       │   ├── web_fetch/
│       │   │   ├── web_fetch_bloc.dart
│       │   │   └── web_fetch_widget.dart
│       │   └── tool_executor.dart
│       └── chat_presentation_module.dart  # DI module
└── pubspec.yaml
```

**Bloc State:**
```dart
sealed class ChatState {}

class ChatInitial extends ChatState {}
class ChatLoading extends ChatState {}
class ChatLoaded extends ChatState {
  final ChatSession session;
  final List<Message> messages;
}
class ChatError extends ChatState {
  final String message;
}
```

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
   - ✅ ChatBloc with state management
   - ⏳ ChatScreen with message list UI
   - ⏳ ChatInput widget
   - ⏳ MessageBubble component

6. **Navigation**
   - ✅ Route blueprint files using simple_routes annotations
   - ⏳ Code generation with `dart run build_runner build`
   - ⏳ Dependency injection setup

### Sprint 3: Tools Integration
7. **Web Tool**
   - ⏳ Implement web fetch functionality
   - ⏳ Create tool executor
   - ⏳ Integrate with Ollama tools API
   - ⏳ Display tool results in chat

### Sprint 4: Polish
8. **Model Selection**
   - ⏳ List models from server
   - ⏳ Select model per chat
   - ⏳ Display model info

9. **Error Handling**
   - ⏳ Network error states
   - ⏳ Timeout handling
   - ⏳ User-friendly error messages

10. **Testing**
    - ⏳ Unit tests for domain models
    - ⏳ Integration tests for repository
    - ⏳ Widget tests for presentation

---

## Acceptance Criteria

**Phase 1 Complete when:**
- [ ] App connects to Ollama server on LAN
- [ ] List available models from server
- [ ] User can select a model for chat
- [ ] Send messages and receive streaming responses
- [ ] Web fetch tool works and results display in chat
- [ ] Error states handled gracefully
- [ ] Chat history cleared on demand
- [ ] Works on web, iOS, and Android platforms
- [ ] Unit tests pass
- [ ] Widget tests pass
- [ ] Integration tests pass

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Ollama API changes | Abstract HTTP calls in ollama_client package |
| Streaming response handling | Use stream_transform for clean stream processing |
| Network failures | Retry logic, user-friendly error messages |
| Web CORS issues | Proxy server or Ollama CORS config |
| Platform-specific issues | Test on all three platforms |

---

## Testing Strategy

- **Unit tests:** Domain models, use cases, mappers
- **Integration tests:** Repository with mock HTTP client
- **Widget tests:** Presentation layer components
- **E2E tests:** Full chat flow with mocked server

---

*This plan follows VGV's FFCA spec. Dependencies flow unidirectionally: presentation → domain, data → domain, nothing depends on app.*
