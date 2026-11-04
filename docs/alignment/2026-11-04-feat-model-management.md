---
title: "feat: Alpaca - Model Management Feature (Phase 2)"
type: feat
date: 2026-11-04
---

# Alpaca - Model Management Feature (Phase 2)

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)

---

## Overview

This plan covers the implementation of the **Model Management Feature** for Alpaca. This feature enables users to manage models on their Ollama servers, including downloading, deleting, and viewing model details.

**Architecture:** Feature-First Clean Architecture (FFCA)

---

## Feature Scope

### In Scope

1. **Model List View**
   - Display all models on connected server
   - Show model details (name, size, digest, parameters)
   - Visual indicators for model status
   - Search/filter models

2. **Model Details**
   - Detailed model information
   - Family and parameter size
   - Quantization level
   - Model capabilities

3. **Model Download**
   - Pull model from Ollama registry
   - Progress indicator
   - Estimated time remaining
   - Cancel download option
   - Error handling for downloads

4. **Model Deletion**
   - Delete model from server
   - Confirmation dialog
   - Progress indicator
   - Error handling

### Out of Scope

- Model export/import (deferred to Phase 3)
- Multiple model comparison (deferred to Phase 3)
- Custom model tags (deferred to future phase)

---

## Layer-by-Layer Implementation

### models_domain Package

**Purpose:** Pure Dart business logic for model management

**Structure:**
```
features/models/models_domain/
├── lib/
│   ├── models_domain.dart         # Barrel
│   └── src/
│       ├── models/
│       │   ├── model.dart         # OllamaModel
│       │   └── download_task.dart # Download progress
│       ├── repositories/
│       │   ├── model_repository.dart
│       │   └── repositories.dart
│       └── use_cases/
│           ├── models/
│           │   ├── list_models.dart
│           │   ├── show_model.dart
│           │   └── delete_model.dart
│           └── downloads/
│               ├── pull_model.dart
│               └── cancel_download.dart
└── pubspec.yaml
```

**Models:**
- `OllamaModel` - Extended with download status
- `DownloadTask` - Track download progress

**Use Cases:**
- `ListModels` - Get models from server
- `ShowModel` - Get model details
- `DeleteModel` - Remove model from server
- `PullModel` - Download model from registry
- `CancelDownload` - Cancel ongoing download

---

### models_data Package

**Purpose:** Data sources for model management

**Structure:**
```
features/models/models_data/
├── lib/
│   ├── models_data.dart           # Barrel
│   └── src/
│       ├── data_sources/
│       │   ├── ollama_api.dart    # Extended API
│       │   └── download_manager.dart
│       ├── mappers/
│       │   ├── model_mapper.dart
│       │   └── download_mapper.dart
│       └── repositories/
│           └── model_repository_impl.dart
└── pubspec.yaml
```

**Data Sources:**
- `OllamaApi` - Extended with download endpoints
- `DownloadManager` - Track and manage downloads

---

### models_presentation Package

**Purpose:** UI and state management

**Structure:**
```
features/models/models_presentation/
├── lib/
│   ├── models_presentation.dart   # Barrel
│   └── src/
│       ├── models_list/
│       │   ├── bloc/
│       │   │   ├── models_bloc.dart
│       │   │   ├── models_event.dart
│       │   │   └── models_state.dart
│       │   └── views/
│       │       ├── models_list_screen.dart
│       │       └── model_card.dart
│       ├── model_detail/
│       │   ├── bloc/
│       │   │   ├── model_detail_bloc.dart
│       │   │   └── model_detail_state.dart
│       │   └── views/
│       │       └── model_detail_screen.dart
│       └── download/
│           ├── bloc/
│           │   ├── download_bloc.dart
│           │   └── download_state.dart
│           └── views/
│               ├── download_progress.dart
│               └── download_dialog.dart
└── pubspec.yaml
```

**Bloc States:**
- `ModelsInitial` - Initial state
- `ModelsLoading` - Loading models
- `ModelsLoaded` - Models displayed
- `ModelsError` - Error state
- `DownloadStarted` - Download begun
- `Downloading` - Progress updates
- `DownloadComplete` - Download finished
- `DownloadError` - Download failed

---

## UI Components

### Model Card
```
┌─────────────────────────────────┐
│ Model Name                      │
│ ─────────────────────────────── │
│ Size: 4.7 GB                    │
│ Family: llama2                  │
│ Parameters: 7B                  │
│ Quantization: Q4_K_M            │
│ ─────────────────────────────── │
│ [✓] Downloaded  [✓] Selected    │
│ [  Pull  ]  [  Delete  ]        │
└─────────────────────────────────┘
```

### Download Progress
```
Pulling model: llama2:14b
──────────────────────────────────
✓ Layer 1/29  ████████░░░░░░░░░ 34%
✓ Layer 2/29  ████████░░░░░░░░░ 34%
✓ Layer 3/29  ████████░░░░░░░░░ 34%
──────────────────────────────────
Downloaded: 1.5 GB / 4.3 GB
Speed: 12.3 MB/s  ETA: 0:00:22

[  Cancel  ]
```

---

## Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_bloc: ^9.1.1
  go_router: ^17.5.0
  simple_routes: ^3.0.0
  http: ^1.6.0
  uuid: ^4.6.0
  path_provider: ^2.1.6

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0
  simple_routes_generator: ^3.0.0
  build_runner: ^2.16.2
```

---

## Implementation Order

### Sprint 1: Foundation
1. **models_domain**
   - Define models (OllamaModel, DownloadTask)
   - Create repository interface
   - Implement use cases

2. **models_data**
   - Implement Ollama API for downloads
   - Create download manager
   - Implement repository

### Sprint 2: UI
3. **models_list_screen**
   - Model card component
   - List view with filtering
   - Loading states

4. **model_detail_screen**
   - Model information display
   - Delete confirmation

5. **download UI**
   - Progress indicator
   - Cancel button
   - Error display

### Sprint 3: Polish
6. **Error handling**
   - Network errors
   - Download failures
   - User-friendly messages

7. **Testing**
   - Unit tests
   - Widget tests
   - Integration tests

---

## Acceptance Criteria

**Phase 2 Complete when:**
- [ ] List models on connected server
- [ ] Display model details (name, size, parameters)
- [ ] Search/filter models
- [ ] Pull model from registry with progress
- [ ] Cancel ongoing download
- [ ] Delete model with confirmation
- [ ] Error states handled gracefully
- [ ] Works on web, iOS, and Android platforms
- [ ] Unit tests pass
- [ ] Widget tests pass

---

*This plan follows VGV's FFCA spec. Dependencies flow unidirectionally: presentation → domain, data → domain, nothing depends on app.*
