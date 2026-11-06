---
title: "feat: Alpaca - Custom System Prompts (Phase 4)"
type: feat
date: 2026-11-07
status: revised
---

# Alpaca - Custom System Prompts Feature (Phase 4)

**Revision 2026-11-05:** replaced the `ChatRequestDto.system` approach with a `role: "system"` message (C2, C5), added `listModelNames(serverId)` to the repository, moved prompt resolution out of `chat_domain` (C6), and made the settings bloc use-case-only like `ServersBloc`.

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)

```
success-criteria:
  verify: flutter analyze (root + every package, zero issues)
  verify: flutter test (root + every package, all green)
  verify: manual (web) - system prompt settings screen allows configuring
         global and per-model prompts; prompts are applied in chat;
         prompts persist across app restarts; empty prompt adds no system
         message to the Ollama request
  VERIFICATION COMMAND: ./scripts/verify.sh
```

---

## Overview

This plan implements **custom system prompts** (the Phase 4 "custom instructions/prompts" item from the design doc). It enables users to configure system-level instructions that guide model behavior, providing context, persona, or specific instructions for how the model should respond.

Ollama's `/api/chat` has no top-level `system` parameter; a system prompt is a message with `role: "system"` in `messages` (checked 2026-11-05 against `docs/api.md` on `main`). The current implementation never sends one. This feature adds UI and persistence for configuring prompts at both the global (server-wide) and per-model levels, with per-model prompts taking precedence.

**Architecture:** Feature-First Clean Architecture (FFCA)

---

## Current State (verified 2026-11-07)

| Piece | Status |
|-------|--------|
| Ollama API | `/api/chat` has no `system` field; system prompts go in `messages` as `role: "system"` (`/api/generate` has `system`, but is out of scope) |
| `ChatRequestDto` | Unchanged; no DTO work is needed |
| Chat flow | Working end-to-end: model selection, message history, streaming |
| Server configuration | Server profiles exist with name/URL, no prompt storage |
| Model configuration | Model list exists, no per-model metadata storage |

---

## Feature Scope

### In Scope

1. **System prompt model** - Domain model for storing prompts (global and per-model)
2. **Prompt storage** - Persist prompts in SharedPreferences (global) and with server/model data
3. **System message injection** - Prepend a `role: "system"` `ChatMessageDto` in `ChatRepositoryImpl.sendMessage` when a prompt is set
4. **Settings UI** - Screen to configure global and per-model system prompts
5. **Prompt resolution** - Logic to resolve which prompt to use (per-model > global > none)
6. **Chat integration** - Apply resolved system prompt to chat requests
7. **Prompt validation** - Length limits, character constraints
8. **Prompt indicators** - Visual indication when a system prompt is active in chat

### Not in Scope

- Multi-turn system prompt editing (system prompt is set before chat starts)
- System prompt templates or variables
- System prompt sharing between users
- System prompt versioning
- Rich text formatting in prompts (plain text only)
- System prompt for non-chat endpoints (generate, etc.)

---

## Architecture Decisions

- **C1 — Per-model prompts override global.** When a model has a specific system prompt configured, it takes precedence over the global (server-wide) prompt. This allows fine-grained control while maintaining sensible defaults.
- **C2 — Empty prompt = no system message.** When no prompt is configured (global or per-model), or the resolved prompt is blank, no `role: "system"` message is added to the request. A per-model prompt that is set but blank is treated as unset, so the global prompt applies.
- **C3 — Prompts stored with server profiles.** Per-model prompts are stored as part of server configuration, since models are server-specific. A `ServerProfile` gains a `Map<String, String> modelPrompts` mapping model names to their system prompts.
- **C4 — Global prompt is server-scoped.** The global system prompt is also server-scoped (stored in `ServerProfile`), allowing different servers to have different default behaviors.
- **C5 — No `ollama_client` change.** The system prompt travels as the first `ChatMessageDto(role: 'system', ...)` in `messages`. `ChatRequestDto` and `OllamaClient.chat` stay as they are. Persisted chat history does not store the system message, so editing a prompt affects the next send of an existing chat.
- **C6 — Resolution outside chat_domain.** `chat_domain` must not depend on `servers_domain`. `ServerProfile.getSystemPromptForModel` (servers_domain) does the resolution. `apps/alpaca_app` wires a `Future<String?> Function(String modelName)` callback into the chat feature (decided 2026-11-05). `chat_domain` only sees the resulting string.
- **C7 — Settings screen in servers feature.** Add system prompt configuration to the existing servers feature rather than creating a new feature package, since prompts are server/model-scoped.
- **C8 — Character limit enforcement.** Enforce a reasonable limit (4096 characters) matching common LLM context limits, validated at the UI and domain layers.

---

## Layer-by-Layer Implementation

### shared/ollama_client (no change)

No DTO or client change. An earlier draft added `system` to `ChatRequestDto`; that field does not exist in Ollama's `/api/chat`, and it was removed.

### servers_domain (extension)

#### New Model: SystemPromptConfiguration
```dart
/// Configuration for system prompts at global and per-model levels
@JsonSerializable()
class SystemPromptConfiguration {
  /// Global system prompt for all models on this server
  final String? globalPrompt;
  
  /// Per-model system prompts, keyed by model name
  /// Takes precedence over globalPrompt when present
  final Map<String, String> modelPrompts;
  
  const SystemPromptConfiguration({
    this.globalPrompt,
    this.modelPrompts = const {},
  });
  
  factory SystemPromptConfiguration.fromJson(Map<String, dynamic> json) =>
      _$SystemPromptConfigurationFromJson(json);
  Map<String, dynamic> toJson() => _$SystemPromptConfigurationToJson(this);
  
  SystemPromptConfiguration copyWith({
    Patch<String?> globalPrompt = const Unchanged(),
    Map<String, String>? modelPrompts,
  }) {
    return SystemPromptConfiguration(
      globalPrompt: globalPrompt.resolve(this.globalPrompt),
      modelPrompts: modelPrompts ?? this.modelPrompts,
    );
  }
  
  /// Maximum allowed length for any prompt (characters)
  static const int maxPromptLength = 4096;
  
  /// Validates that all prompts are within the maximum length
  bool get isValid =>
      (globalPrompt == null || globalPrompt!.length <= maxPromptLength) &&
      modelPrompts.values.every((prompt) => prompt.length <= maxPromptLength);
  
  /// Gets the effective system prompt for a specific model
  /// Returns null if no prompt is configured (global or per-model)
  String? getPromptForModel(String modelName) {
    // Per-model takes precedence
    if (modelPrompts.containsKey(modelName)) {
      return modelPrompts[modelName];
    }
    // Fall back to global
    return globalPrompt;
  }
}
```

#### Extended Model: ServerProfile
```dart
@JsonSerializable()
class ServerProfile {
  final String id;
  final String name;
  final String url;
  final DateTime addedAt;
  
  // NEW: System prompt configuration for this server
  final SystemPromptConfiguration prompts;
  
  const ServerProfile({
    required this.id,
    required this.name,
    required this.url,
    required this.addedAt,
    this.prompts = const SystemPromptConfiguration(),
  });
  
  factory ServerProfile.fromJson(Map<String, dynamic> json) =>
      _$ServerProfileFromJson(json);
  Map<String, dynamic> toJson() => _$ServerProfileToJson(this);
  
  ServerProfile copyWith({
    String? id,
    String? name,
    String? url,
    DateTime? addedAt,
    SystemPromptConfiguration? prompts,
  }) {
    return ServerProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      url: url ?? this.url,
      addedAt: addedAt ?? this.addedAt,
      prompts: prompts ?? this.prompts,
    );
  }
  
  /// Gets the effective system prompt for a specific model on this server
  String? getSystemPromptForModel(String modelName) {
    return prompts.getPromptForModel(modelName);
  }
}
```

#### New Use Cases
Each is a `const` class holding a `ServerRepository`, like the existing server use cases. There is no `getServer(id)` on the repository; they find the profile with `listServers()` and `firstWhere`.

```dart
/// Gets the system prompt configuration for a server
class GetSystemPromptConfiguration {
  const GetSystemPromptConfiguration(this.repository);
  final ServerRepository repository;

  Future<SystemPromptConfiguration> call(String serverId);
}

/// Replaces the system prompt configuration for a server; returns the updated profile
class UpdateSystemPromptConfiguration {
  const UpdateSystemPromptConfiguration(this.repository);
  final ServerRepository repository;

  Future<ServerProfile> call(String serverId, SystemPromptConfiguration prompts);
}

/// Gets the effective system prompt for a model on a server (per-model, then global, then null)
class GetSystemPromptForModel {
  const GetSystemPromptForModel(this.repository);
  final ServerRepository repository;

  Future<String?> call(String serverId, String modelName);
}

/// Lists the names of the models installed on a server
class ListServerModelNames {
  const ListServerModelNames(this.repository);
  final ServerRepository repository;

  Future<List<String>> call(String serverId);
}
```

#### Extended Repository Interface
One addition. `updateServer(profile)` already replaces the whole stored profile, so `prompts` persist with no change.

```dart
/// Lists the names of the models installed on the server with [serverId].
/// Throws if the profile is unknown or the server cannot be reached.
Future<List<String>> listModelNames(String serverId);
```

### servers_data (extension)

#### Updated Repository Implementation
The `ServerRepositoryImpl` already handles CRUD for server profiles. The changes are:

0. **`listModelNames(serverId)`**: finds the profile, builds a client with the existing `clientFactory`, calls `listModels()` and returns the names. `OllamaException` and `StateError` (unknown id) propagate to the caller.

1. **Storage**: The existing JSON serialization in SharedPreferences will automatically handle the new `prompts` field since `ServerProfile` is `json_serializable`.

2. **Migration**: No migration needed. Existing server profiles will have `prompts` default to `SystemPromptConfiguration()` with empty values.

3. **Validation**: Add validation in `updateServer` to ensure prompts are valid:
```dart
@override
Future<void> updateServer(ServerProfile profile) async {
  if (!profile.prompts.isValid) {
    throw ArgumentError('System prompts exceed maximum length');
  }
  // ... existing update logic ...
}
```

### servers_presentation (extension)

#### New Widgets for System Prompt Configuration

```dart
/// Screen for configuring system prompts for a server
class SystemPromptSettingsScreen extends StatelessWidget {
  final String serverId;

  const SystemPromptSettingsScreen({
    required this.serverId,
    super.key,
  });
  
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => SystemPromptSettingsBloc(
        serverId: serverId,
        getConfiguration: context.read(),
        updateConfiguration: context.read(),
        listModelNames: context.read(),
      )..add(const SystemPromptSettingsLoaded()),
      child: const SystemPromptSettingsView(),
    );
  }
}

/// Main view for system prompt settings
class SystemPromptSettingsView extends StatelessWidget {
  const SystemPromptSettingsView({super.key});
  
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SystemPromptSettingsBloc, SystemPromptSettingsState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        
        return Scaffold(
          appBar: AppBar(
            title: const Text('System Prompts'),
            actions: [
              IconButton(
                icon: const Icon(Icons.save),
                onPressed: state.hasChanges 
                    ? () => context.read<SystemPromptSettingsBloc>()
                        .add(const SystemPromptSettingsSaved())
                    : null,
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Global prompt section
                _GlobalPromptSection(
                  prompt: state.configuration.globalPrompt ?? '',
                  onChanged: (value) => context.read<SystemPromptSettingsBloc>()
                      .add(GlobalPromptChanged(value)),
                  maxLength: SystemPromptConfiguration.maxPromptLength,
                ),
                const Divider(),
                // Per-model prompts section
                _ModelPromptsSection(
                  modelPrompts: state.configuration.modelPrompts,
                  availableModels: state.availableModels,
                  onModelPromptChanged: (modelName, prompt) => 
                      context.read<SystemPromptSettingsBloc>()
                          .add(ModelPromptChanged(modelName, prompt)),
                  maxLength: SystemPromptConfiguration.maxPromptLength,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Section for configuring the global system prompt
class _GlobalPromptSection extends StatelessWidget {
  final String prompt;
  final ValueChanged<String> onChanged;
  final int maxLength;
  
  const _GlobalPromptSection({
    required this.prompt,
    required this.onChanged,
    required this.maxLength,
  });
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Global System Prompt',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'This prompt will be used for all models on this server '
            'unless a model-specific prompt is configured.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            maxLines: 4,
            maxLength: maxLength,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: 'Enter a system prompt...',
              labelText: 'System Prompt',
            ),
            value: TextEditingValue(text: prompt),
            onChanged: onChanged,
          ),
          const SizedBox(height: 4),
          Text(
            '${prompt.length}/$maxLength characters',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Section for configuring per-model system prompts
class _ModelPromptsSection extends StatelessWidget {
  final Map<String, String> modelPrompts;
  final List<String> availableModels;
  final void Function(String modelName, String prompt) onModelPromptChanged;
  final int maxLength;
  
  const _ModelPromptsSection({
    required this.modelPrompts,
    required this.availableModels,
    required this.onModelPromptChanged,
    required this.maxLength,
  });
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Model-Specific Prompts',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Configure prompts for specific models. These override the global prompt.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          ...availableModels.map((modelName) {
            final prompt = modelPrompts[modelName] ?? '';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  modelName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                TextField(
                  maxLines: 2,
                  maxLength: maxLength,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    hintText: 'Enter a model-specific prompt...',
                    labelText: 'Prompt',
                    suffix: prompt.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () => onModelPromptChanged(modelName, ''),
                          )
                        : null,
                  ),
                  value: TextEditingValue(text: prompt),
                  onChanged: (value) => onModelPromptChanged(modelName, value),
                ),
                const SizedBox(height: 4),
                Text(
                  '${prompt.length}/$maxLength characters',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
              ],
            );
          }).toList(),
        ],
      ),
    );
  }
}
```

#### New Bloc: SystemPromptSettingsBloc

Built (in `lib/src/servers/bloc/`, with its own event and state files, exported from `servers.dart`). It takes use cases only, as `ServersBloc` does; the three use cases are provided to the screen from the app's DI.

```dart
class SystemPromptSettingsBloc
    extends Bloc<SystemPromptSettingsEvent, SystemPromptSettingsState> {
  SystemPromptSettingsBloc({
    required this.serverId,
    required this.getConfiguration,      // GetSystemPromptConfiguration
    required this.updateConfiguration,   // UpdateSystemPromptConfiguration
    required this.listModelNames,        // ListServerModelNames
  });
}
```

- **Events:** `SystemPromptSettingsLoaded`, `GlobalPromptChanged(prompt)`, `ModelPromptChanged(modelName, prompt)`, `SystemPromptSettingsSaved`. An empty prompt clears the global prompt or removes the model entry.
- **State:** `isLoading`, `isSaving`, `error`, `configuration`, `originalConfiguration`, `availableModels`, `hasChanges`. `hasChanges` compares `configuration` to `originalConfiguration`, which relies on `SystemPromptConfiguration` having value equality.
- **Load:** the saved configuration loads first. If the model list then fails, `error` is set ("Failed to load models: ...") and `availableModels` stays empty; the saved prompts remain editable.
- **Save:** blocked with an error when `configuration.isValid` is false (4096-character limit); otherwise persists through `updateConfiguration`.

### chat_domain (extension)

No `GetEffectiveSystemPrompt` use case and no `servers_domain` dependency (C6). `ChatRepository.sendMessage` and the `SendMessage` use case gain `String? systemPrompt`. Delete the stub `features/chat/chat_domain/lib/src/use_cases/get_effective_system_prompt.dart`, which does not compile.

### chat_data (extension)

`ChatRepositoryImpl.sendMessage` takes `String? systemPrompt` and prepends `ChatMessageDto(role: 'system', content: systemPrompt)` to `messages` when it is non-null and not blank.

### chat_presentation (extension)

`ChatBloc` takes a `Future<String?> Function(String modelName) resolveSystemPrompt` callback, calls it on each send, passes the result to `SendMessage`, and stores `systemPromptActive` in `ChatState` for the indicator. The callback is injected from `apps/alpaca_app` (C6). Resolve it again on each send, so a changed prompt applies without reopening the chat.

### App Integration

#### Route Extension
```dart
// In apps/alpaca_app/lib/routes/route_names.dart
@Route('servers/:serverId/prompts')
abstract class ServerPromptSettings {
  @Path('serverId') required final String serverId;
}
```

#### Router Configuration
```dart
// In apps/alpaca_app/lib/router.dart
GoRoute(
  path: 'servers/:serverId/prompts',
  builder: (context, state) {
    final serverId = ServerPromptSettingsRouteData.fromState(state).serverId;
    return SystemPromptSettingsScreen(serverId: serverId);
  },
),
```

#### Navigation from Server Settings
Add a "System Prompts" button to the server detail/edit screen that navigates to the system prompt settings screen.

#### Chat UI Indicator
Add a small indicator in the chat screen when a system prompt is active:
```dart
// In chat_view.dart
if (state.systemPromptActive) {
  return Banner(
    message: 'System prompt active',
    location: BannerLocation.topStart,
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
  );
}
```

---

## Dependencies (pubspec deltas)

```yaml
# No new external dependencies required
# All changes use existing packages:
# - json_annotation (already in servers_domain)
# - patch (already in servers_domain)
# - flutter_bloc (already in servers_presentation)
# - shared/ollama_client (already in servers_data)
```

Regenerate codegen:
- `features/servers/servers_domain`: Run `dart run build_runner build` for `SystemPromptConfiguration` and updated `ServerProfile`
- `apps/alpaca_app`: Run `dart run build_runner build` for new route blueprint

---

## Implementation Phases

### Phase 1: Core Infrastructure
**Status:** Done (2026-11-05)
**Scope:** 
- Create `SystemPromptConfiguration` model in `servers_domain` (value equality; `copyWith` uses `Patch` only for the nullable `globalPrompt`)
- Extend `ServerProfile` to include prompts
- Add use cases for prompt management, plus `ListServerModelNames` and `ServerRepository.listModelNames`
- Regenerate codegen

**Files touched:** `features/servers/servers_domain/**`
**Acceptance:** unit tests green for new models and use cases
**Validation:** `cd features/servers/servers_domain && flutter analyze && flutter test`

### Phase 2: Data Layer
**Status:** In progress (`listModelNames` done; validation remains)
**Scope:**
- Implement `ServerRepositoryImpl.listModelNames` (done)
- Update `ServerRepositoryImpl.updateServer` to reject invalid prompts
- Verify serialization/deserialization of prompts in SharedPreferences

**Files touched:** `features/servers/servers_data/**`
**Acceptance:** data tests green, prompts persist correctly
**Validation:** `cd features/servers/servers_data && flutter analyze && flutter test`

### Phase 3: Presentation Layer (Settings UI)
**Status:** In progress (bloc, event, state and bloc tests done; screen and widgets remain)
**Scope:**
- Create `SystemPromptSettingsBloc` (done) and the screen and widgets
- Add character counter and validation
- Test with fake repository

**Files touched:** `features/servers/servers_presentation/**`
**Acceptance:** presentation tests green, UI renders correctly
**Validation:** `cd features/servers/servers_presentation && flutter analyze && flutter test`

### Phase 4: Chat Integration
**Status:** Planned
**Scope:**
- Add `systemPrompt` to `ChatRepository.sendMessage` and `SendMessage`; prepend the system message in `ChatRepositoryImpl`
- Modify `ChatBloc` to take a `resolveSystemPrompt` callback and use it
- Add system prompt indicator to chat UI

**Files touched:** `features/chat/chat_domain/**`, `features/chat/chat_data/**`, `features/chat/chat_presentation/**`
**Acceptance:** chat tests green, system prompts applied correctly
**Validation:** `cd features/chat/chat_* && flutter analyze && flutter test` for each package

### Phase 5: App Integration
**Status:** Planned
**Scope:**
- Add route blueprint and codegen
- Wire up navigation from server settings
- Update app tests

**Files touched:** `apps/alpaca_app/**`
**Acceptance:** app tests green, navigation works
**Validation:** `cd apps/alpaca_app && flutter analyze && dart run build_runner build && flutter test`

### Phase 6: Verification & Documentation
**Status:** Planned
**Scope:** `./scripts/verify.sh`, manual testing, documentation updates
**Files touched:** `docs/alignment/**`, `AGENTS.md`
**Acceptance:** success-criteria block green

---

## Test Plan

### Unit Tests
- **chat_data:** `sendMessage` prepends a `system` message when the prompt is set, and omits it when null or blank
- **servers_domain:**
  - `SystemPromptConfiguration` JSON round-trip
  - `SystemPromptConfiguration.copyWith`
  - `getPromptForModel` returns per-model, then global, then null
  - `isValid` validation for length limits
  - `ServerProfile` JSON round-trip with prompts
  - Use cases return correct prompts
- **servers_data:** Prompt persistence and validation
- **servers_domain:** `ServerProfile.getSystemPromptForModel` resolves per-model, then global, then null

### Widget Tests
- **servers_presentation:**
  - Settings screen loads and displays prompts
  - Global prompt editing updates state
  - Per-model prompt editing updates state
  - Character counter updates correctly
  - Save button enabled/disabled based on changes
  - Validation prevents saving invalid prompts
- **chat_presentation:**
  - System prompt indicator shows when prompt is active
  - Chat sends messages with system prompt

### Integration Tests
- **App:**
  - Navigate to server prompt settings from server screen
  - Configure prompts and verify they're applied in chat
  - Switch servers and verify prompts are server-scoped
  - Per-model prompts override global prompts

---

## Acceptance Criteria

**Custom System Prompts complete when:**
- [ ] A resolved prompt is sent as a leading `role: "system"` message to `/api/chat`
- [ ] System prompts can be configured globally per server
- [ ] System prompts can be configured per model
- [ ] Per-model prompts override global prompts
- [ ] Empty/null/blank prompts add no system message
- [ ] Prompts persist across app restarts
- [ ] Prompts are validated for maximum length (4096 characters)
- [ ] System prompt settings screen is accessible from server management
- [ ] Chat displays an indicator when a system prompt is active
- [ ] System prompts are applied correctly in chat requests
- [ ] `flutter analyze` + tests green for all packages
- [ ] Works on web platform (manual verification)

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Ollama API changes | System messages are part of the documented `/api/chat` roles. Injection is isolated to `ChatRepositoryImpl`. |
| Large prompts affect performance | Enforce 4096 character limit; warn users about token usage. |
| Prompt storage bloats SharedPreferences | Prompts are small text; even with many models, storage impact is minimal. |
| Per-model prompts don't work with models that don't exist | Resolution happens at chat time; if model doesn't exist, global prompt is used. |
| Users confused about prompt precedence | UI clearly indicates per-model overrides global; documentation explains behavior. |
| Backward compatibility with existing chats | System prompts are additive; existing chats work without prompts (no system message). |

---

## Open Questions (for plan review)

1. **Prompt scope for multi-server.** Should system prompts be server-scoped (current plan) or app-wide? *Recommendation: Server-scoped, as different servers may need different contexts.*

2. **Model name matching.** How do we match per-model prompts when model names can have versions (e.g., `llama3:8b`, `llama3:8b-instruct`)? *Recommendation: Exact match on full model name. Users can configure prompts for specific versions.*

3. **Prompt inheritance.** Should there be a hierarchy (server > model family > specific model)? *Recommendation: Keep it simple with just server global + specific model override for now.*

4. **UI location.** Should system prompt settings be in the server edit dialog or a separate screen? *Recommendation: Separate screen to avoid cluttering the server edit dialog, especially with many models.*

5. **Default prompts.** Should we provide any default system prompts for common use cases? *Recommendation: No defaults; leave prompts empty by default for maximum flexibility.*

---

## Success Metrics

- **Code Quality:** Zero analyze issues, 100% test pass rate
- **User Experience:** Users can easily configure and use system prompts
- **Performance:** No measurable impact on chat response time
- **Adoption:** Feature is discoverable and well-documented
