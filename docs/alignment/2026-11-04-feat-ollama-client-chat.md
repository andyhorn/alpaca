---
title: "feat: Ollama client chat interface with web tools"
type: feat
date: 2026-11-04
---

# Ollama Client - Chat Feature with Web Tools

## Overview

Build a Flutter app for web, iOS, and Android that connects to Ollama servers on the LAN for model management and chat interaction. This plan covers **Phase 1: Chat with basic web tools**.

**Architecture:** Feature-First Clean Architecture (FFCA)

**Tech Stack:**
- `flutter_bloc` for state management
- `http` for API requests
- `go_router` + `simple_routes` for navigation
- Dart/Flutter multi-platform (web + iOS + Android)

---

## Architecture Decision

Using **FFCA** instead of standard layered architecture because:
1. AI-assisted development benefits from package boundaries
2. Clear feature isolation enables future enhancements (model management, server management)
3. Package boundaries enforced by compiler, not just convention
4. Deferred loading support for web bundle splitting

**Monorepo structure:**
```
alpaca/
├── apps/
│   └── alpaca_app/              # Flutter app with routing
├── features/
│   ├── chat/                    # Chat feature (chat_domain, chat_data, chat_presentation)
│   ├── models/                  # Model management feature
│   └── servers/                 # Server management feature
├── shared/
│   ├── ollama_client/           # Ollama API client (data layer dependency)
│   ├── ui_kit/                  # Shared widgets
│   └── utils/                   # Utilities (logging, error handling)
└── pubspec.yaml (workspace)
```

**Project Location:** `~/development/alpaca` (git initialized)

---

## Phase 1: Chat Feature with Web Tools

### Feature Scope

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

### Not in Phase 1
- Model download/delete management (deferred to Phase 2)
- Multiple simultaneous chats (chat history persistence)
- Server discovery (LAN scanning)
- Authentication
- Desktop platforms (macOS, Windows, Linux) - not in scope

---

## Layer-by-Layer Implementation

### chat_domain Package

**Purpose:** Pure Dart business logic, no Flutter dependencies

**Structure:**
```
chat_domain/
├── lib/
│   ├── chat_domain.dart              # Barrel
│   └── src/
│       ├── models/
│       │   ├── message.dart          # Message, ChatSession
│       │   └── model.dart            # OllamaModel
│       ├── repositories/
│       │   └── chat_repository.dart  # Interface
│       └── use_cases/
│           ├── chat/
│           │   ├── send_message.dart
│           │   └── get_chat_history.dart
│           └── models/
│               ├── list_models.dart
│               └── select_model.dart
└── pubspec.yaml
```

**Models:**
```dart
// Message
- id: String
- role: 'user' | 'assistant' | 'tool'
- content: String
- timestamp: DateTime
- toolCalls?: List<ToolCall>
- toolResults?: List<ToolResult>

// OllamaModel
- name: String
- size: int
- digest: String
- details: ModelDetails

// ChatSession
- id: String
- model: OllamaModel
- messages: List<Message>
- createdAt: DateTime
```

**Use Cases:**
- `SendMessage` - Send message to Ollama, stream response
- `GetChatHistory` - Retrieve past chats
- `ListModels` - Get available models from server
- `SelectModel` - Set active model for chat

**Repository Interface:**
```dart
abstract interface class ChatRepository {
  Future<List<OllamaModel>> listModels();
  Stream<ChatUpdate> sendMessage(String message);
  Future<List<ChatSession>> getChatHistory();
  Future<void> selectModel(String modelName);
}
```

---

### chat_data Package

**Purpose:** Ollama API implementation, HTTP client

**Structure:**
```
chat_data/
├── lib/
│   ├── chat_data.dart                # Barrel
│   └── src/
│       ├── data_sources/
│       │   ├── ollama_api.dart       # HTTP client wrapper
│       │   └── local_storage.dart    # Session persistence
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
- `LocalStorage` - JSON-based session storage

**HTTP Client Setup:**
```dart
final client = HttpClient()
  ..timeout = Duration(seconds: 30);

final baseUrl = 'http://192.168.1.100:11434'; // Configurable
```

---

### chat_presentation Package

**Purpose:** Blocs, screens, widgets

**Structure:**
```
chat_presentation/
├── lib/
│   ├── chat_presentation.dart        # Barrel
│   └── src/
│       ├── chat/
│       │   ├── bloc/
│       │   │   ├── chat_bloc.dart
│       │   │   ├── chat_event.dart
│       │   │   └── chat_state.dart
│       │   └── views/
│       │       ├── chat_screen.dart
│       │       ├── chat_input.dart
│       │       └── message_bubble.dart
│       ├── model_selection/
│       │   ├── bloc/
│       │   │   └── model_selection_bloc.dart
│       │   └── views/
│       │       └── model_selector.dart
│       └── tools/
│           ├── web_fetch/
│           │   ├── bloc/
│           │   │   └── web_fetch_bloc.dart
│           │   └── views/
│           │       └── web_fetch_widget.dart
│           └── tool_executor.dart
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
    return ToolResult(
      content: await _extractContent(response.body),
      isError: false,
    );
  }
}
```

---

### shared/ollama_client Package

**Purpose:** Reusable Ollama API client

**Exports:**
- DTOs for Ollama API requests/responses
- HTTP client utilities
- Error handling (connection refused, timeout, etc.)

---

## Navigation with simple_routes

**simple_routes v3.0.0** uses code generation for type-safe routing with go_router.

**Route Blueprint (annotation-based):**
```dart
// routes/route_names.dart
import 'package:simple_routes/simple_routes.dart';

part 'route_names.g.dart';

@Route('/')
abstract class Root {}

@Route('chat')
abstract class Chat {}

@Route('chat/:sessionId', parent: Chat)
abstract class ChatSession({
  @Path('sessionId') required final String id,
});

@Route('models')
abstract class Models {}

@Route('settings/server')
abstract class ServerConfig {}
```

**Generated Code (run: `dart run build_runner build`):**
```dart
// route_names.g.dart (auto-generated)
class RootRoute extends SimpleRoute {
  const RootRoute() : super('/');
}

class ChatRoute extends SimpleRoute {
  const ChatRoute() : super('chat');
}

class ChatSessionRouteData implements SimpleRouteData {
  const ChatSessionRouteData({required this.id});
  
  factory ChatSessionRouteData.fromState(GoRouterState state) =>
      ChatSessionRouteData(id: state.pathParameters['sessionId']!);
  
  final String id;
  
  @override
  Map<String, String> get parameters => {'sessionId': id};
}

class ChatSessionRoute extends SimpleDataRoute<ChatSessionRouteData>
    implements ChildRoute<ChatRoute> {
  const ChatSessionRoute() : super('chat/:sessionId');
  
  @override
  ChatRoute get parent => const ChatRoute();
}
```

**Usage:**
```dart
// Navigation
const ChatRoute().go(context);
const ChatSessionRoute().go(context, data: const ChatSessionRouteData(id: '123'));

// In router builder
builder: (context, state) {
  final data = ChatSessionRouteData.fromState(state);
  return ChatScreen(sessionId: data.id);
}
```

**Setup:**
```yaml
dependencies:
  simple_routes: ^3.0.0
  simple_routes_annotations: ^3.0.0

dev_dependencies:
  simple_routes_generator: ^3.0.0
  build_runner: ^2.16.2
```

Generate routes:
```bash
dart run build_runner build
```

---

## Implementation Order

### Completed (Plan Mode Only - Do Not Execute)
1. **Setup** ⏹️ (Not Implemented)
   - FFCA monorepo structure at `~/development/alpaca`
   - All workspace packages with correct pubspec.yaml files
   - Dependencies installed with latest compatible versions via `dart pub`
   - Git repository initialized

2. **chat_domain** ⏹️ (Not Implemented)
   - Models (Message, OllamaModel, ChatSession, ToolCall, ToolResult)
   - Repository interface with ChatUpdate types
   - Use cases (SendMessage, GetChatHistory, etc.)

3. **chat_data** ⏹️ (Not Implemented)
   - Ollama API client with HTTP endpoints
   - LocalStorage for session persistence
   - Repository implementation

### In Progress (Plan Mode - Do Not Execute)
4. **chat_presentation** ⏹️ (Not Implemented)
   - ChatBloc with state management
   - ChatScreen and widgets
   - Web tool integration

5. **Navigation** ⏹️ (Not Implemented)
   - Route blueprint files using simple_routes annotations
   - Code generation with build_runner
   - Dependency injection setup

---

*This plan follows VGV's FFCA spec. Dependencies flow unidirectionally: presentation → domain, data → domain, nothing depends on app.*

*DO NOT IMPLEMENT - Staying in Plan Mode. User requested to use simple_routes code generator and latest dependencies.*
   - Implement web fetch functionality
   - Create tool executor
   - Integrate with Ollama tools API
   - Display tool results in chat

### Sprint 4: Polish
8. **Model Selection**
   - List models from server
   - Select model per chat
   - Display model info

9. **Error Handling**
   - Network error states
   - Timeout handling
   - User-friendly error messages

---

## Dependencies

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

**Project Location:** `~/development/alpaca` (git initialized)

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

---

## Out of Scope (Future Phases)

- **Phase 2:** Model management (download, delete, pull)
- **Phase 3:** Multiple concurrent chats
- **Phase 4:** Chat history persistence
- **Phase 5:** Server discovery (LAN scanning)
- **Phase 6:** Authentication support

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Ollama API changes | Abstract HTTP calls in ollama_client package |
| Streaming response handling | Use stream_transform for clean stream processing |
| Network failures | Retry logic, user-friendly error messages |
| Web CORS issues | Proxy server or Ollama CORS config |

---

## Testing Strategy

- **Unit tests:** Domain models, use cases, mappers
- **Integration tests:** Repository with mock HTTP client
- **Widget tests:** Presentation layer components
- **E2E tests:** Full chat flow with mocked server

## Remaining Work

### Next Steps (After User Approves Plan)
1. **Fix barrel file imports** across all packages
2. **Create implementation files** for each layer
3. **Generate route code** using `dart run build_runner build`
4. **Implement ChatScreen** with message list UI
5. **Implement web_fetch tool** integration
6. **Set up dependency injection** for BlocProvider
7. **Test on web, iOS, and Android**

---

*This plan follows VGV's FFCA spec. Dependencies flow unidirectionally: presentation → domain, data → domain, nothing depends on app.*

*All dependencies use latest compatible versions via `dart pub` commands.*
