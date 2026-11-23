# Alpaca Ollama Client - AGENTS.md

## Quick Start

```bash
cd ~/development/alpaca/apps/alpaca_app
flutter pub get           # Install dependencies
flutter run -d chrome     # Run the app (web, simulator, or device)
flutter analyze           # Run lints and static analysis
flutter test              # Run app tests
```

The design file (OpenPencil) is built from `design/`; see `docs/design-system/OPENPENCIL_IMPLEMENTATION.md`.

The repo is a Dart pub workspace: one `flutter pub get` anywhere in it resolves every package against the root `pubspec.lock`. Each package under `features/` and `shared/` owns its tests:

```bash
cd features/chat/chat_presentation && flutter analyze && flutter test
```

Run every package plus the workspace root with `./scripts/verify.sh`.

## Architecture

**FFCA (Feature-First Clean Architecture)** - Monorepo structure:

```
alpaca/
├── apps/alpaca_app/      # Flutter app (routing, DI, entrypoint, android/ios/web shells)
├── features/
│   ├── chat/             # Chat feature (domain, data, presentation)
│   ├── models/           # Model management feature
│   └── servers/          # Server management feature
├── shared/
│   ├── ollama_client/    # Ollama API client
│   ├── lm_studio_client/ # LM Studio API client
│   ├── hugging_face_client/ # Hugging Face Hub search client (model catalog)
│   ├── ui_kit/           # Shared UI components
│   └── utils/            # Utility functions
└── docs/alignment/       # Plan files
```

**Dependency flow:** `apps → features → shared` (unidirectional)

**Platform shells:** `android/`, `ios/`, and `web/` live in `apps/alpaca_app`. Run, build, and test the app from that directory.

## Features

| Phase | Feature | Status | Docs |
|-------|---------|--------|------|
| 1 | Chat | Done (chat screen + multi-chat sessions; multi-platform smoke deferred) | `docs/alignment/2026-11-04-feat-ollama-client-chat.md` |
| 2 | Model Management | Done (models screen; multi-platform smoke deferred) | `docs/alignment/2026-11-04-feat-model-management.md` |
| 3 | Server Management | Done (servers screen; multi-platform smoke deferred) | `docs/alignment/2026-11-05-feat-server-management.md` |
| 4 | Advanced Features | In Progress (chat sessions, server discovery, custom system prompts implemented; LM Studio Stages 0-3 built, manual chat, web and load passes done except the idle check, Stage 4 token remains; auth remains; system prompt manual web check pending) | `docs/alignment/2026-11-05-feat-chat-sessions.md`, `docs/alignment/2026-11-06-feat-server-discovery.md`, `docs/alignment/2026-11-07-feat-custom-prompts.md`, `docs/alignment/2026-11-06-feat-lm-studio-support.md`, `docs/alignment/2026-11-06-feat-model-context.md` (draft) |
| 5 | Analytics | Future | Context in design doc |
| - | Design migration | Steps P to 4 merged; Step 5 (polish, docs, G1 visual sign-off) in review | `docs/alignment/2026-11-09-feat-design-migration.md` |

## Key Conventions

1. **No code in `lib/` root** - All code belongs in features or shared packages
2. **Barrel exports** - Use `feature_layer.dart` at `lib/` root, import from `lib/src/`
3. **simple_routes code generation** - Define routes with `@Route()` annotations, run `dart run build_runner build`
4. **State management** - Use `flutter_bloc` with `Event` → `Bloc` → `State` pattern
5. **Testing** - Run `flutter analyze` before `flutter test` to catch issues early
6. **Pattern matching** - Use Dart 3.0+ pattern syntax:
   - `if (value case final MyClass())` - Type matching with destructuring
   - `if (obj?.value case final value?)` - Null-aware value extraction
   - `if (object case MyClass(:final value) when value != null)` - Guard clauses
   - `switch (value) { case MyClass(:final x, :final y): ... }` - Record/class destructuring
7. **Nullable map extension** - Use `.map()` extension for nullable objects:
   ```dart
   // In shared/utils/lib/src/extensions.dart
   extension NullableMap<T> on T? {
     R? map<R>(R Function(T) transform) {
       if (this case final value?) return transform(value);
       return null;
     }
   }
   ```
8. **Enum access** - Use dot-notation (`.value`) for enum values, not `MyEnum.value`

## Ollama HTTP

- **All Ollama API calls go through `shared/ollama_client`** - features must not write raw HTTP to Ollama endpoints. `OllamaClient` exposes `listModels`, `getVersion`, `pullModel` (NDJSON stream), `deleteModel`, `chat` (NDJSON stream), `generate` (NDJSON stream).
- Stream errors surface as `OllamaException` subtypes: `OllamaApiException` (server error, may carry `statusCode`) and `OllamaNetworkException` (transport failure). Both implement the neutral `BackendException` types in `shared/utils`; presentation code uses `describeBackendError` and never imports a client package.
- Cancelling a pull/chat/generate stream closes the underlying HTTP response.
- **System prompts:** `/api/chat` has no top-level `system` field (`/api/generate` does). A prompt is sent as a leading `ChatMessageDto(role: 'system', ...)` in `messages`, added in each `ChatBackend.sendMessage`. A blank prompt adds no message. Prompts live on `ServerProfile.prompts`; chat resolves the active server's prompt on every send through a callback wired in `apps/alpaca_app`, so `chat_domain` never depends on `servers_domain`.

## LM Studio HTTP

- **All LM Studio API calls go through `shared/lm_studio_client`.** `LmStudioClient` exposes `listModels`, `loadModel`, `unloadModel`, `downloadModel`, `downloadStatus` and `chat`. Chat uses the OpenAI-compatible endpoint (SSE); everything else uses the native `/api/v1` API.
- **Downloads (LM Studio 0.4+):** `POST /api/v1/models/download` starts a server-side job and `GET /api/v1/models/download/status/{job_id}` reports it. `LmStudioModelRepository` polls the job and turns it into `PullProgress`. Starting a download waits up to `longTimeout`, because the server may look up a Hugging Face repo before answering. The job id from the start response is kept, since status replies may leave it out. A 404 on a download start shows the server's own error text when the body has one (an unknown quantization, for example); with no body it falls back to "update to 0.4". On a status check a 404 means the job is gone. Status checks that cannot reach the server are retried up to 5 times in a row before the pull fails; server-answered errors fail at once. `paused` and unknown statuses keep polling. There is no cancel endpoint, so the repository reports `canCancelPull: false` and the progress card offers **Stop watching** instead of Cancel: it frees the single pull slot and leaves the server downloading. Leaving the models screen also stops watching, and nothing reattaches to a running job on return. The byte counter field names in `DownloadJobDto` are UNVERIFIED against the docs or a live server; parsing accepts several names and degrades to an indeterminate bar.
- **Backend choice:** `ServerProfile.backendType` is set when a profile is created and locked after that. Stored profiles with no value read as `ollama`. `AppDependencies.create` holds the only `switch` that builds repositories. Widgets read `BackendType` data and `ModelCapabilities`, and contain no backend `switch`.
- **Errors:** `LmStudioException` subtypes implement the same neutral types. A 200 can still be a failure: an error body on a one shot call, `event: error` mid stream, or a stream that closes with no `finish_reason` and no `[DONE]`.
- **Model ids:** `listModels` drops embedding models and lists loaded models first, because the server answers an unknown model id with whichever model is loaded. A `key:2` style id is a second loaded instance.
- **Web:** LM Studio needs Enable CORS turned on. The client adds that hint to failures through `unreachableHint`.

## Hugging Face HTTP

- **All Hugging Face calls go through `shared/hugging_face_client`.** `HuggingFaceClient` exposes `searchModels` (`GET /api/models?filter=gguf`) and `listFiles` (`GET /api/models/{id}/tree/main?recursive=true`). Both are public and need no token. The Hub sends `Access-Control-Allow-Origin`, so web builds call it directly.
- **Catalog:** `HuggingFaceCatalogRepository` implements the domain `ModelCatalogRepository`. `CatalogMapper.quantizationsFromFiles` groups GGUF files by the quantization in their names (falling back to the parent folder name), upper-cases labels, sums shards, and skips `mmproj-*`, `mtp-*` and imatrix files as entries. A draft (`mtp-*`) file that shares a quantization's label sets `hasDraftFile` on it and the picker warns, because LM Studio may pick the file from the label alone and download the draft (UNVERIFIED: its selection rule is undocumented; one `Q8_0` pick left an `mtp-*-q8_0.gguf` on disk). `listFiles` follows the Hub's `Link: rel="next"` pagination.
- **Pulling a catalog model:** `ModelRepository.pullFromHuggingFace(repoId, quantization:)`. Ollama pulls `hf.co/{repo}:{quant}`; LM Studio downloads `https://huggingface.co/{repo}` with `quantization`, with any leading `UD-` stripped because LM Studio's labels have none.

## Shared Utilities

The `shared/utils` package contains reusable utility functions and extensions:

- **Nullable map extension** - `map()` for safely transforming nullable objects with pattern matching
- Add new utilities here when they're generic enough to share across packages

## Code Generation Preferences

### JSON Serialization
- **Use `json_serializable`** for `toJson()` and `fromJson()` methods
- Add `json_annotation` as a regular dependency and `json_serializable` as a dev dependency
- Install: `dart pub add json_annotation` and `dart pub add --dev json_serializable`
- Run code generation with: `dart run build_runner build`
- Generated files end in `.g.dart` and should never be manually edited
- Use camelCase field names in JSON (default for `json_serializable`)
- Enable `explicit_to_json: true` in each package's `build.yaml` so nested `JsonSerializable` models serialize recursively:
  ```yaml
  targets:
    $default:
      builders:
        json_serializable:
          options:
            explicit_to_json: true
  ```

### copyWith Functions
- **Use the `patch` package only for nullable fields**, where `copyWith` must tell "set to null" from "not provided". Non-nullable fields use plain optional parameters (`field ?? this.field`).
- Install: `dart pub add patch`
- Pattern (`Patch` params default to `const Unchanged()`; pass `Value(x)` to set and `const Clear()` to null a field):
  ```dart
  MyType copyWith({
    String? name,
    Patch<String?> note = const Unchanged(),
  }) {
    return MyType(
      name: name ?? this.name,
      note: note.resolve(this.note),
    );
  }
  ```

### Shared Package Dependencies
- The `shared/utils` package is imported by `features/chat/chat_data`
- When adding extensions, ensure the path is correct in pubspec.yaml (use `../../../shared/utils`)
- Extensions should be in `shared/utils/lib/src/extensions.dart` and exported via `utils.dart`

## Lint Preferences

### Library Directives
- **Do not use `library` directive** at the top of Dart files
- Remove if present: `library package_name;`

### Analyze Results
- **All issues block the build** - No errors, warnings, or info level issues are acceptable
- Must run `flutter analyze` and fix all issues before committing
- Info level issues to fix:
  - Dangling library doc comments
  - Library names not necessary
- Warning level issues to fix:
  - Fields that could be final
  - Unused imports
  - Unused local variables
  - Unused elements

## Important Constraints

- **Dart SDK:** ^3.13.0
- **Flutter:** >=3.47.0
- **Target platforms:** Web, iOS, Android
- **No Flutter in domain/data layers** - Pure Dart for business logic

## Ollama API Endpoints Used

- `GET /api/tags` - List models
- `GET /api/version` - Server version (connection check)
- `POST /api/chat` - Chat completions (streaming)
- `POST /api/generate` - Generate completion
- `POST /api/pull` - Download model
- `DELETE /api/delete` - Delete model

## LM Studio API Endpoints Used

- `GET /api/v1/models` - List models (also the connection test; there is no version endpoint)
- `POST /v1/chat/completions` - Chat completions (streaming)
- `POST /api/v1/models/load` - Load a model (models screen, with `context_length`)
- `POST /api/v1/models/unload` - Unload an instance (models screen)

## Generated Code

Simple routes are code-generated:
```bash
dart run build_runner build
```

Generated files end in `.g.dart` and should never be manually edited.

## Agent skills

### Issue tracker
GitHub issues are tracked in the GitHub repository. See `docs/agents/issue-tracker.md`.

### Domain docs
Single-context layout with GLOSSARY.md at repo root and ADRs in docs/adr/. See `docs/agents/domain.md`.
