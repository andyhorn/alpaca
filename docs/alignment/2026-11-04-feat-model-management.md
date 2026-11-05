---
title: "feat: Alpaca - Model Management Feature (Phase 2)"
type: feat
date: 2026-11-04
status: done
---

# Alpaca - Model Management Feature (Phase 2)

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)

```
success-criteria:
  verify: flutter analyze (root + every package, zero issues)
  verify: flutter test (root + every package, all green)
  verify: manual (web) - models screen lists server models, or shows a graceful
         error state when no server is reachable; search filters the list;
         pull input starts a download with progress + cancel; delete confirms
         and removes the model
VERIFICATION COMMAND: cd shared/ollama_client && flutter test && cd ../../features/models/models_domain && flutter test && cd ../models_data && flutter test && cd ../models_presentation && flutter test && cd ../../../.. && flutter analyze && flutter test
```

---

## Overview

This plan covers the implementation of the **Model Management Feature** for Alpaca. It lets users view the models on a connected Ollama server, pull new models from the registry with live progress and cancellation, and delete models.

**Architecture:** Feature-First Clean Architecture (FFCA)

**Selected approach (agreed 2026-11-04):** Plan A — build the shared `ollama_client` package and a minimal app shell first, then the full models stack. The chat feature stays stubbed until its own completion; the finished model list will feed the chat model selector.

---

## Feature Scope

### In Scope

1. **Model List View**
   - Display all models on the connected server (`GET /api/tags`)
   - Show model details (name, size, modified date, family, parameter size, quantization)
   - Search/filter models (client-side, over name / family / parameters / quantization)

2. **Model Pull (Download)**
   - Pull a model by name (e.g. `llama3`, `mistral:7b`) from the Ollama registry
   - Live progress: overall percent, speed, ETA
   - Cancel download
   - Error handling (unknown model, network failure)
   - Automatic list refresh after a successful pull

3. **Model Delete**
   - Delete a model from the server with confirmation dialog
   - Error handling

### Out of Scope

- Model export/import (deferred)
- Model comparison, custom tags (deferred)
- Registry browsing/search of remote models — Ollama has no registry listing API; the user enters a model name
- Server management UI (Phase 3) — server URL is read from preferences with a `http://localhost:11434` default

---

## Architecture Decisions

- **D1 — Single shared Ollama client.** All Ollama HTTP lives in `shared/ollama_client`. `models_data` consumes it; no duplicated DTOs in the feature. (Migrating `chat_data`'s existing DTOs onto the shared client is a follow-up when Phase 1 finishes.)
- **D2 — Pull progress is byte-based.** Ollama's `/api/pull` streams NDJSON with `status`/`digest`/`total`/`completed` byte counters — there is no per-layer data. The UI shows overall %, speed, and ETA computed from those counters.
- **D3 — Cancellation = stream cancellation.** Ollama has no cancel endpoint. The repository exposes `pullModel` as a `Stream<PullProgress>`; the bloc holds the subscription and cancels it. `OllamaClient` closes the underlying HTTP response when the stream is cancelled, so the connection is released.
- **D4 — Model details come from `/api/tags`.** Family, parameter size, and quantization are already returned by tags, so there is no `ShowModel` use case and no `POST /api/show` call.
- **D5 — Single `models` route.** All details render on the model card; no separate detail screen in v1.
- **D6 — Search is client-side** (in-memory filter in the bloc state).
- **D7 — Minimal app shell.** Root + chat stub + models routes, go_router + simple_routes codegen, composition root in the app. Server URL from `SharedPreferences` (`ollama_server_url`, default `http://localhost:11434`).

---

## Layer-by-Layer Implementation

### shared/ollama_client (Phase 0)

**Purpose:** Reusable Ollama HTTP client (no Flutter imports; shared by all features).

```
shared/ollama_client/
├── lib/
│   ├── ollama_client.dart           # Barrel
│   └── src/
│       ├── client/
│       │   └── ollama_client.dart   # OllamaClient
│       ├── dto/
│       │   ├── model_dto.dart       # OllamaModelDto, ModelDetailsDto
│       │   ├── pull_dto.dart        # PullRequestDto, PullProgressDto
│       │   ├── chat_dto.dart        # ChatRequestDto, ChatMessageDto, ToolCallDto, ChatChunkDto
│       │   ├── generate_dto.dart    # GenerateRequestDto, GenerateChunkDto
│       │   ├── delete_dto.dart      # DeleteModelRequestDto
│       │   └── dtos.dart
│       └── errors/
│           ├── ollama_exception.dart  # OllamaException, OllamaApiException, OllamaNetworkException
│           └── errors.dart
├── test/
│   └── ollama_client_test.dart
└── pubspec.yaml
```

**Endpoints:** `GET /api/tags`, `POST /api/pull` (NDJSON stream), `DELETE /api/delete`, `POST /api/chat` (NDJSON stream), `POST /api/generate` (NDJSON stream)

**Behavior notes:**
- Timestamps: Ollama returns RFC3339Nano (up to nanosecond precision) — parse with a lenient helper (truncate fraction to ms) via `@JsonKey(fromJson: ...)`.
- Non-2xx responses → `OllamaApiException(statusCode, message)` (message parsed from the `{"error": "..."}` body when present).
- Transport failures → `OllamaNetworkException`.
- Streaming endpoints surface per-event `error` fields as `OllamaApiException` on the stream; `status: "success"` completes the stream.
- Cancelling a stream closes the HTTP response (D3).

---

### models_domain Package (Phase 2)

```
features/models/models_domain/
├── lib/
│   ├── models_domain.dart           # Barrel
│   └── src/
│       ├── models/
│       │   ├── model.dart           # OllamaModel, ModelDetails
│       │   ├── pull_progress.dart   # PullProgress
│       │   └── models.dart
│       ├── repositories/
│       │   ├── model_repository.dart
│       │   └── repositories.dart
│       └── use_cases/
│           ├── list_models.dart
│           ├── pull_model.dart
│           ├── delete_model.dart
│           └── use_cases.dart
└── pubspec.yaml
```

**Models:**
- `OllamaModel` — name, model, modifiedAt, size, digest, details (same shape as chat_domain's; each feature owns its domain model)
- `PullProgress` — status, digest?, total?, completed?; getters `isComplete`, `fractionComplete`

**Repository interface:**
```dart
abstract interface class ModelRepository {
  Future<List<OllamaModel>> listModels();
  /// Completes when the pull succeeds. Cancelling the subscription aborts the download (D3).
  Stream<PullProgress> pullModel(String name);
  Future<void> deleteModel(String name);
}
```

**Use cases:** `ListModels`, `PullModel`, `DeleteModel` (same shape as chat_domain use cases: const constructor + `call()`).

---

### models_data Package (Phase 3)

```
features/models/models_data/
├── lib/
│   ├── models_data.dart             # Barrel
│   └── src/
│       ├── mappers/
│       │   ├── model_mapper.dart    # OllamaModelDto → OllamaModel
│       │   └── mappers.dart
│       └── repositories/
│           ├── model_repository_impl.dart
│           └── repositories.dart
└── pubspec.yaml
```

- `ModelRepositoryImpl` wraps `OllamaClient` (D1) — no HTTP code in this package, no duplicated DTOs.
- `PullProgress` maps 1:1 from `PullProgressDto`.

---

### models_presentation Package (Phase 4)

```
features/models/models_presentation/
├── lib/
│   ├── models_presentation.dart     # Barrel
│   └── src/
│       ├── models/
│       │   ├── bloc/
│       │   │   ├── models_bloc.dart
│       │   │   ├── models_event.dart
│       │   │   └── models_state.dart
│       │   └── views/
│       │       ├── models_screen.dart
│       │       ├── model_card.dart
│       │       ├── model_pull_bar.dart        # name input + pull button
│       │       ├── pull_progress.dart         # bar, %, speed, ETA, cancel
│       │       └── delete_confirmation.dart   # dialog
│       │       └── views.dart
└── pubspec.yaml
```

**Events:** `ModelsLoadRequested`, `ModelsSearchChanged(query)`, `PullRequested(modelName)`, `PullCancelled`, `ModelDeleteConfirmed(modelName)`

**State:**
```dart
class ModelsState {
  final bool isLoading;
  final String? error;
  final List<OllamaModel> models;
  final String query;
  final PullState? activePull;   // model, startedAt, progress
  final String? deletingModel;
  List<OllamaModel> get filteredModels; // D6
}
```

**UI flow:** search field → filtered card list (name, size, family, params, quantization, modified, delete action) · pull bar above the list (model name input, disabled while a pull is active) · active pull renders a progress card with overall %, speed, ETA, cancel (D2) · delete opens a confirmation dialog · after a successful pull the list reloads.

---

### App Shell (Phase 1)

```
apps/alpaca_app/lib/
├── main.dart                        # bootstrap: prefs → OllamaClient → ModelRepositoryImpl → runApp
├── routes/
│   ├── route_names.dart             # simple_routes blueprints
│   └── route_names.g.dart           # generated (never edit)
└── src/
    ├── app.dart                     # MaterialApp.router + theme
    ├── router.dart                  # GoRouter built from generated routes
    └── views/root_view.dart         # home tiles: Models, Chat (stub)
```

**Route blueprint:**
```dart
part 'route_names.g.dart';

@Route('/')
abstract class Root {}

@Route('chat')
abstract class Chat {}

@Route('models')
abstract class Models {}   // wired in Phase 4
```

Generated types: `RootRoute`, `ChatRoute`, `ModelsRoute` (simple routes, `.go(context)`, `fromState`).

**Composition root:** `main()` reads `SharedPreferences('ollama_server_url')` (default `http://localhost:11434`), builds `OllamaClient` + `ModelRepositoryImpl`, passes them into `AlpacaApp`/router. Phase 1 ships Root + Chat stub only; Phase 4 adds the Models route with its bloc.

---

## Dependencies

```yaml
# shared/ollama_client
dependencies:
  http: ^1.6.0
  json_annotation: ^4.9.0
dev_dependencies:
  flutter_test, build_runner: ^2.16.0, json_serializable: ^6.8.0
```
```yaml
# features/models/models_domain
dependencies: patch: ^1.0.1
```
```yaml
# features/models/models_data
dependencies:
  models_domain: path: ../models_domain
  ollama_client: path: ../../../shared/ollama_client
```
```yaml
# features/models/models_presentation
dependencies:
  flutter_bloc: ^9.1.1
  models_domain: path: ../models_domain
```
```yaml
# apps/alpaca_app (added)
dependencies:
  flutter_bloc: ^9.1.1
  shared_preferences: ^2.5.6
  models_domain / models_data / models_presentation: paths
```

Root `pubspec.yaml` gains `dependency_overrides` for `models_domain`, `models_data`, `models_presentation`.

---

## Implementation Phases

### Phase 0: Shared Ollama Client
**Status:** Done
**Scope:** `shared/ollama_client` package (client, DTOs, errors, NDJSON streaming with cancellation, tests). Update this doc + AGENTS.md.
**Files touched:** `shared/ollama_client/**`, `pubspec.yaml` (root, if needed), `AGENTS.md`, this file
**Acceptance:** `flutter test` in `shared/ollama_client` green — covers listModels success/error, delete success/error, pull streaming (multi-chunk NDJSON), pull error event, pull cancellation closes the response, chat + generate streaming, timestamp parsing (RFC3339Nano).
**Validation:** `cd shared/ollama_client && flutter analyze && flutter test`

### Phase 1: App Shell
**Status:** Done
**Scope:** `main.dart`, route blueprints + codegen, GoRouter, theme, RootView, chat stub view, server URL from SharedPreferences.
**Files touched:** `apps/alpaca_app/**`
**Acceptance:** app boots on web, Root shows tiles, chat stub reachable.
**Validation:** `cd apps/alpaca_app && flutter analyze && dart run build_runner build && flutter test` + manual `flutter run -d chrome`

### Phase 2: models_domain
**Status:** Done
**Scope:** domain models, repository interface, use cases, unit tests. Root pubspec override.
**Files touched:** `features/models/models_domain/**`, root `pubspec.yaml`
**Acceptance:** unit tests green (model copyWith, PullProgress fractions, use cases over a fake repository).
**Validation:** `cd features/models/models_domain && flutter analyze && flutter test`

### Phase 3: models_data
**Status:** Done
**Scope:** mapper + `ModelRepositoryImpl` over `OllamaClient`, tests with a fake client. Root pubspec override.
**Files touched:** `features/models/models_data/**`, root `pubspec.yaml`
**Acceptance:** mapper + repository tests green (mapping, stream pass-through, error pass-through).
**Validation:** `cd features/models/models_data && flutter analyze && flutter test`

### Phase 4: models_presentation + wiring
**Status:** Done (see the [presentation prep plan](./2026-11-04-feat-model-management-presentation.md))
**Scope:** bloc (load/search/pull/cancel/delete), views (screen, card, pull bar, progress, delete dialog), widget tests; Models route wired into the app router + composition root; app pubspec deps.
**Files touched:** `features/models/models_presentation/**`, `apps/alpaca_app/**`, root `pubspec.yaml`
**Acceptance:** widget tests green — list renders, search filters, pull shows progress + cancel, delete confirmation flow, error state.
**Validation:** `cd features/models/models_presentation && flutter analyze && flutter test` + app analyze/test

### Phase 5: Verification & Docs
**Status:** Done (automated verify green; live-server smoke run headless on 2026-11-04 against Ollama 0.40.11 — list, pull with real progress events, delete, unknown-model errors, no-server error; interactive browser pass and multi-platform smoke deferred, same as chat)
**Scope:** full verify (analyze + all package tests), manual web pass (start `ollama serve` if available; otherwise verify graceful no-server error state), mark phases Done in this doc, update AGENTS.md feature table.
**Files touched:** `docs/alignment/**`, `AGENTS.md`
**Acceptance:** success-criteria block green.
**Validation:** the `VERIFICATION COMMAND` above

---

## Acceptance Criteria

**Phase 2 Complete when:**
- [x] List models on connected server
- [x] Display model details (name, size, parameters, quantization, modified)
- [x] Search/filter models
- [x] Pull model from registry with live progress (%, speed, ETA)
- [x] Cancel ongoing download
- [x] Delete model with confirmation
- [x] Error states handled gracefully (no server, unknown model, network)
- [ ] Works on web, iOS, and Android platforms (web build compiles; multi-platform smoke remains the standing deferral, same as chat)
- [x] Unit tests pass
- [x] Widget tests pass

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Ollama changes stream format | DTOs + client isolated in `shared/ollama_client`; tests pin the contract |
| Web CORS to localhost Ollama | `ollama serve` sends `Access-Control-Allow-Origin: *` by default; document `OLLAMA_ORIGINS` for non-default origins |
| Large model downloads stall the UI | Progress is stream-driven; cancellation releases the connection (D3) |
| RFC3339Nano timestamps crash parsing | Lenient parser truncates fraction to ms (Phase 0, tested) |
| Phase 1 (chat) and Phase 2 both touch the app shell | App shell lands in Phase 1 of *this* plan with chat stubbed; chat feature fills in later |
