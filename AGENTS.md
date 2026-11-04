# Alpaca Ollama Client - AGENTS.md

## Quick Start

```bash
cd ~/development/alpaca
flutter pub get           # Install dependencies
flutter analyze           # Run lints and static analysis
flutter run               # Run on connected device
flutter test              # Run unit tests
```

## Architecture

**FFCA (Feature-First Clean Architecture)** - Monorepo structure:

```
alpaca/
├── apps/alpaca_app/      # Flutter app (routing, DI, entrypoint)
├── features/
│   ├── chat/             # Chat feature (domain, data, presentation)
│   ├── models/           # Model management feature
│   └── servers/          # Server management feature
├── shared/
│   ├── ollama_client/    # Ollama API client
│   ├── ui_kit/           # Shared UI components
│   └── utils/            # Utility functions
└── docs/alignment/       # Plan files
```

**Dependency flow:** `apps → features → shared` (unidirectional)

## Features

| Phase | Feature | Status | Docs |
|-------|---------|--------|------|
| 1 | Chat | Planned | `docs/alignment/2026-11-04-feat-ollama-client-chat.md` |
| 2 | Model Management | Planned | Not yet created |
| 3 | Server Management | Future | Context in `docs/alignment/2026-11-04-design-alpaca-overall.md` |
| 4 | Advanced Features | Future | Context in design doc |
| 5 | Analytics | Future | Context in design doc |

## Key Conventions

1. **No code in `lib/` root** - All code belongs in features or shared packages
2. **Barrel exports** - Use `feature_layer.dart` at `lib/` root, import from `lib/src/`
3. **simple_routes code generation** - Define routes with `@Route()` annotations, run `dart run build_runner build`
4. **State management** - Use `flutter_bloc` with `Event` → `Bloc` → `State` pattern
5. **Test order** - `flutter analyze` → `flutter test`
6. **Pattern matching** - Use Dart 3.0+ pattern syntax:
   - `if (value case final MyClass())` - Type matching with destructuring
   - `if (obj?.value case final value?)` - Null-aware value extraction
   - `if (object case MyClass(:final value) when value != null)` - Guard clauses
   - `switch (value) { case MyClass(:final x, :final y): ... }` - Record/class destructuring
7. **Enum access** - Use dot-notation (`.value`) for enum values, not `MyEnum.value`

## Important Constraints

- **Dart SDK:** ^3.13.0
- **Flutter:** >=3.47.0
- **Target platforms:** Web, iOS, Android
- **No Flutter in domain/data layers** - Pure Dart for business logic

## Ollama API Endpoints Used

- `GET /api/tags` - List models
- `POST /api/chat` - Chat completions (streaming)
- `POST /api/generate` - Generate completion
- `POST /api/pull` - Download model
- `POST /api/delete` - Delete model

## Generated Code

Simple routes are code-generated:
```bash
dart run build_runner build
```

Generated files end in `.g.dart` and should never be manually edited.
