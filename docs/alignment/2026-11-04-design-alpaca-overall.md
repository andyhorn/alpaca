---
title: "design: Alpaca Ollama Client - Overall Architecture"
type: design
date: 2026-11-04
---

# Alpaca Ollama Client - Application Design

## Overview

**Alpaca** is a Flutter application for web, iOS, and Android that provides a modern interface for connecting to Ollama servers on the local network. It enables users to manage models and interact with them through a chat-like interface.

**Architecture:** Feature-First Clean Architecture (FFCA)

**Tech Stack:**
- Flutter (Dart 3.13+)
- flutter_bloc for state management
- go_router + simple_routes for navigation
- http for API communication

---

## Application Architecture

### FFCA Monorepo Structure

```
alpaca/
├── apps/
│   └── alpaca_app/              # Flutter app with routing
├── features/
│   ├── chat/                    # Chat feature (domain, data, presentation)
│   ├── models/                  # Model management feature
│   └── servers/                 # Server management feature
├── shared/
│   ├── ollama_client/           # Ollama API client
│   ├── ui_kit/                  # Shared widgets and theme
│   └── utils/                   # Utility functions
└── pubspec.yaml (workspace)
```

### Dependency Flow

```
apps/ollama_app/    →  features/  →  shared/
                          ↓              ↓
                    domain/         ollama_client/
                          ↓              ↓
                    data/           ui_kit/
```

- **Apps** depend on features and shared packages
- **Features** depend on shared packages
- **Nothing** depends on apps
- **Domain** layers depend only on shared packages
- **Data** layers depend on domain layers
- **Presentation** layers depend on domain layers

---

## Features

### 1. Chat Feature (Phase 1)

**Purpose:** Core chat interface for interacting with Ollama models

**Components:**
- Chat screen with message history
- Streaming responses
- Model selection per chat
- Basic message management
- Web tool integration

**Scope:**
- ✅ Multi-turn conversation with selected model
- ✅ Streaming responses (real-time text delivery)
- ✅ Model selection per chat
- ✅ Basic message management (send, clear)
- ✅ Web fetch tool: Fetch and read web pages
- ✅ Server connection: Configure URL, list models

**Not Included:**
- Model download/delete management (Phase 2)
- Multiple simultaneous chats (Phase 3)
- Server discovery (Phase 4)

### 2. Model Management Feature (Phase 2)

**Purpose:** Manage models on Ollama servers

**Components:**
- Model list view with details
- Download models from registry
- Delete models
- Pull specific model versions
- Model filtering and search

**Scope:**
- List models with details (size, parameters)
- Download models from Ollama registry
- Delete models from server
- Pull specific model by name/digest
- Filter/search models

### 3. Server Management Feature (Phase 3)

**Purpose:** Manage multiple Ollama server connections

**Components:**
- Server configuration screen
- Multiple server profiles
- Server connection status
- Quick server switching
- Server discovery (LAN scanning - optional)

**Scope:**
- Add/edit/delete server configurations
- Save multiple server profiles
- Connection status indicator
- Quick server switching
- Test connection before saving

---

## Phases

### Phase 1: Chat Feature ✅
**Status:** Complete
**Description:** Core chat interface for interacting with Ollama models
**Features:** Chat screen, streaming responses, model selection, web tools
**See:** `2026-11-04-feat-ollama-client-chat.md`

### Phase 2: Model Management ✅
**Status:** Complete
**Description:** Manage models on Ollama servers
**Features:** Download, delete, list models
**See:** `2026-11-04-feat-model-management.md`

### Phase 3: Server Management ✅
**Status:** Complete
**Description:** Manage multiple Ollama server connections
**Features:** 
- Server configuration screen
- Multiple server profiles
- Server connection status
- Quick server switching
- Server discovery (LAN scanning) — deferred to Phase 4
**See:** `2026-11-05-feat-server-management.md`

### Phase 4: Advanced Features
**Status:** In Progress (chat sessions, server discovery, custom prompts implemented; auth remains; custom prompts manual web check pending)
**Description:** Enhanced functionality and persistence
**Features:**
- Server discovery (LAN scanning) ✅ (`2026-11-06-feat-server-discovery.md`)
- Multiple concurrent chats ✅ (`2026-11-05-feat-chat-sessions.md`)
- Chat history persistence ✅ (`2026-11-05-feat-chat-sessions.md`)
- Authentication support
- Model context window setting (draft: `2026-11-06-feat-model-context.md`)
- Custom instructions/prompts ✅ global prompt per server (`2026-11-07-feat-custom-prompts.md`; manual web check pending, per-model prompt UI deferred)

### Phase 5: Analytics
**Status:** Future
**Description:** Usage tracking and insights
**Features:**
- Anonymous usage analytics
- Error reporting
- Feature usage tracking

---

## Navigation Architecture

### simple_routes Code Generation

Route blueprints define the navigation hierarchy:

```dart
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

@Route('servers')
abstract class Servers {}
```

Generated types provide:
- Type-safe route classes
- Route data extraction from state
- Path parameter validation
- Automatic parameter inheritance

---

## Shared Packages

### ollama_client

**Purpose:** Reusable Ollama API client

**Exports:**
- DTOs for Ollama API requests/responses
- HTTP client utilities
- Error handling
- Retry logic

**Responsibilities:**
- HTTP communication with Ollama API
- Request/response transformation
- Timeout handling
- Error parsing

### ui_kit

**Purpose:** Shared UI components and design system

**Exports:**
- Reusable widgets (buttons, cards, inputs)
- Color tokens
- Typography tokens
- Spacing tokens

**Responsibilities:**
- Design system implementation
- Consistent UI across features
- Reusable component library

### utils

**Purpose:** Utility functions

**Exports:**
- Logger wrapper
- Date/time utilities
- Validation helpers
- UUID generation

---

## State Management Strategy

### Pattern: flutter_bloc

**Domain Layer:**
- Pure Dart business logic
- Repository interfaces
- Use cases (commands/queries)

**Data Layer:**
- Concrete repository implementations
- HTTP clients
- Local storage

**Presentation Layer:**
- Blocs manage feature state
- Events trigger state changes
- Widgets react to state

### State Flow

```
User Action → Event → Bloc → Repository → Data Source → State → UI
```

---

## Data Flow

### Unidirectional Data Flow

1. **UI** emits events
2. **Bloc** processes events and emits state
3. **Bloc** calls **Repository** for data
4. **Repository** calls **Data Source**
5. **Data Source** returns data
6. **Repository** maps data to domain model
7. **Bloc** updates state with domain model
8. **UI** rebuilds based on new state

---

## Error Handling Strategy

### Error Categories

1. **Network Errors:** Connection refused, timeout, no internet
2. **API Errors:** Invalid response, invalid model, server error
3. **Storage Errors:** Read/write failures
4. **Parsing Errors:** Invalid JSON, missing fields

### Error Handling Pattern

- Try-catch blocks at data layer
- Meaningful error messages
- User-friendly error display
- Retry mechanisms for transient errors

---

## Testing Strategy

### Test Pyramid

```
           /\
          /  \     E2E Tests (few)
         /----\
        /      \   Widget Tests (many)
       /--------\
      /          \  Unit Tests (many)
     /------------\
    /              \
   /________________\
   Integration Tests
```

### Test Coverage

- **Unit Tests:** Domain models, use cases, mappers
- **Integration Tests:** Repository with mock data sources
- **Widget Tests:** Presentation layer components
- **E2E Tests:** Critical user flows

---

## Build Configuration

### Platforms

- Web: Flutter web with CanvasKit renderer
- iOS: iOS 12+ with bitcode
- Android: API 21+ (Android 5.0)

### Build Targets

- Debug: Hot reload, slow mode, developer tools
- Release: AOT compilation, optimized, production-ready
- Profile: Performance profiling, tracing

---

## Phases

### Phase 1: Chat Feature ✅
**Status:** Complete
**Description:** Core chat interface for interacting with Ollama models
**Features:** Chat screen, streaming responses, model selection, web tools
**See:** `2026-11-04-feat-ollama-client-chat.md`

### Phase 2: Model Management ✅
**Status:** Complete
**Description:** Manage models on Ollama servers
**Features:** Download, delete, list models
**See:** `2026-11-04-feat-model-management.md`

### Phase 3: Server Management ✅
**Status:** Complete
**Description:** Manage multiple Ollama server connections
**Features:** 
- Server configuration screen
- Multiple server profiles
- Server connection status
- Quick server switching
- Server discovery (LAN scanning) — deferred to Phase 4
**See:** `2026-11-05-feat-server-management.md`

### Phase 4: Advanced Features
**Status:** In Progress (chat sessions, server discovery, custom prompts implemented; auth remains; custom prompts manual web check pending)
**Description:** Enhanced functionality and persistence
**Features:**
- Server discovery (LAN scanning) ✅ (`2026-11-06-feat-server-discovery.md`)
- Multiple concurrent chats ✅ (`2026-11-05-feat-chat-sessions.md`)
- Chat history persistence ✅ (`2026-11-05-feat-chat-sessions.md`)
- Authentication support
- Model context window setting (draft: `2026-11-06-feat-model-context.md`)
- Custom instructions/prompts ✅ global prompt per server (`2026-11-07-feat-custom-prompts.md`; manual web check pending, per-model prompt UI deferred)

### Phase 5: Analytics
**Status:** Future
**Description:** Usage tracking and insights
**Features:**
- Anonymous usage analytics
- Error reporting
- Feature usage tracking

---

## Security Considerations

### Data Storage

- Local storage for server URLs (encrypted if sensitive)
- Session persistence using SharedPreferences
- No API keys stored (Ollama typically local)

### Network Security

- Local network only (LAN)
- HTTP (Ollama default) - acceptable for local
- Consider HTTPS for remote Ollama instances

---

## Performance Considerations

### Optimization Targets

- Fast cold start (< 2 seconds)
- Smooth scrolling (60 FPS)
- Efficient memory usage (< 100MB)
- Minimal bundle size for web

### Techniques

- Deferred loading for features
- Lazy loading for lists
- Image caching
- Stream processing for chat

---

## Deployment

### Web

- Static file hosting (Firebase, Netlify, Vercel)
- PWA support for installability
- Responsive design for all screen sizes

### iOS

- App Store distribution
- TestFlight for beta testing
- iOS 12+ support

### Android

- Google Play Store distribution
- Internal testing for beta
- API 21+ support

---

## Phases

### Phase 1: Chat Feature ✅
**Status:** Complete
**Description:** Core chat interface for interacting with Ollama models
**Features:** Chat screen, streaming responses, model selection, web tools
**See:** `2026-11-04-feat-ollama-client-chat.md`

### Phase 2: Model Management ✅
**Status:** Complete
**Description:** Manage models on Ollama servers
**Features:** Download, delete, list models
**See:** `2026-11-04-feat-model-management.md`

### Phase 3: Server Management ✅
**Status:** Complete
**Description:** Manage multiple Ollama server connections
**Features:** 
- Server configuration screen
- Multiple server profiles
- Server connection status
- Quick server switching
- Server discovery (LAN scanning) — deferred to Phase 4
**See:** `2026-11-05-feat-server-management.md`

### Phase 4: Advanced Features
**Status:** In Progress (chat sessions, server discovery, custom prompts implemented; auth remains; custom prompts manual web check pending)
**Description:** Enhanced functionality and persistence
**Features:**
- Server discovery (LAN scanning) ✅ (`2026-11-06-feat-server-discovery.md`)
- Multiple concurrent chats ✅ (`2026-11-05-feat-chat-sessions.md`)
- Chat history persistence ✅ (`2026-11-05-feat-chat-sessions.md`)
- Authentication support
- Model context window setting (draft: `2026-11-06-feat-model-context.md`)
- Custom instructions/prompts ✅ global prompt per server (`2026-11-07-feat-custom-prompts.md`; manual web check pending, per-model prompt UI deferred)

### Phase 5: Analytics
**Status:** Future
**Description:** Usage tracking and insights
**Features:**
- Anonymous usage analytics
- Error reporting
- Feature usage tracking

---

*This design follows VGV's FFCA spec and standard layered architecture principles. Dependencies flow unidirectionally to enforce separation of concerns and testability.*
