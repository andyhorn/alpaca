---
title: "feat: Alpaca - Custom System Prompts (Phase 4)"
type: feat
date: 2026-11-07
status: implemented-pending-manual-check
---

# Alpaca - Custom System Prompts Feature (Phase 4)

**Revision 2026-11-05:** replaced the `ChatRequestDto.system` approach with a `role: "system"` message (C2, C5), added `listModelNames(serverId)` to the repository, moved prompt resolution out of `chat_domain` (C6), and made the settings bloc use-case-only like `ServersBloc`.

**Revision 2026-11-05 (stress test):** scope cut to the minimal path (user decision): chat injection, app wiring, a global-prompt-only settings dialog, one manual web smoke test. Per-model prompt UI, the chat indicator, `updateServer` validation and the app integration tests are deferred. See "Stress-test changes" below.

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)

```
success-criteria:
  verify: flutter analyze (root + every package, zero issues)
  verify: flutter test (root + every package, all green)
  verify: unit - chat_data captures the /api/chat request body: a leading
         role "system" message when a prompt is set, none when blank
  verify: manual (web, one pass) - set a global prompt in the settings
         dialog, send a message and see it obeyed, restart and see it
         persist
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

1. **System prompt model** - done (`servers_domain`)
2. **Prompt storage** - done (`ServerProfile.prompts`, persisted by `updateServer`)
3. **System message injection** - prepend a `role: "system"` `ChatMessageDto` in `ChatRepositoryImpl.sendMessage` when the prompt is not blank
4. **Settings dialog** - global prompt only: one text field, counter, Save, opened from `ServerCard`
5. **Prompt resolution** - done in `ServerProfile`; blank counts as unset (fix below)
6. **Chat integration** - `ChatBloc` resolves the prompt on every send through an injected callback

### Not in Scope

- Multi-turn system prompt editing (system prompt is set before chat starts)
- System prompt templates or variables
- System prompt sharing between users
- System prompt versioning
- Rich text formatting in prompts (plain text only)
- System prompt for non-chat endpoints (generate, etc.)
- Per-model prompt UI (bloc and data model already support it; deferred)
- Chat "prompt active" indicator (deferred; it would be stale until the first send)
- `updateServer` throwing on invalid prompts (the bloc and `UpdateSystemPromptConfiguration` guard the UI path; a stored over-limit prompt would otherwise block renaming a server)
- App-level integration tests

---

## Architecture Decisions

- **C1 — Per-model prompts override global.** When a model has a specific system prompt configured, it takes precedence over the global (server-wide) prompt. This allows fine-grained control while maintaining sensible defaults.
- **C2 — Empty prompt = no system message.** When no prompt is configured (global or per-model), or the resolved prompt is blank, no `role: "system"` message is added to the request. A per-model prompt that is set but blank is treated as unset, so the global prompt applies.
- **C3 — Prompts stored with server profiles.** Per-model prompts are stored as part of server configuration, since models are server-specific. A `ServerProfile` gains a `SystemPromptConfiguration prompts` holding the global prompt and a `Map<String, String> modelPrompts` keyed by model name.
- **C4 — Global prompt is server-scoped.** The global system prompt is also server-scoped (stored in `ServerProfile`), allowing different servers to have different default behaviors.
- **C5 — No `ollama_client` change.** The system prompt travels as the first `ChatMessageDto(role: 'system', ...)` in `messages`. `ChatRequestDto` and `OllamaClient.chat` stay as they are. Persisted chat history does not store the system message, so editing a prompt affects the next send of an existing chat.
- **C6 — Resolution outside chat_domain.** `chat_domain` must not depend on `servers_domain`. `SystemPromptConfiguration.getPromptForModel` (servers_domain), reached through `GetSystemPromptForModel`, does the resolution. `apps/alpaca_app` wires a `Future<String?> Function(String modelName)` callback into the chat feature (decided 2026-11-05). `chat_domain` only sees the resulting string.
- **C7 — Settings screen in servers feature.** Add system prompt configuration to the existing servers feature rather than creating a new feature package, since prompts are server/model-scoped.
- **C8 — Character limit enforcement.** Enforce a reasonable limit (4096 characters, counted as grapheme clusters like Flutter's `TextField.maxLength`) matching common LLM context limits, validated at the UI and domain layers.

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
  
  /// Per-model prompt, then global prompt, then null. A blank
  /// (empty or whitespace-only) prompt counts as unset.
  String? getPromptForModel(String modelName) {
    final modelPrompt = modelPrompts[modelName];
    if (modelPrompt != null && modelPrompt.trim().isNotEmpty) {
      return modelPrompt;
    }
    final global = globalPrompt;
    if (global != null && global.trim().isNotEmpty) return global;
    return null;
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

3. **Validation**: deferred (see Not in Scope). The 4096-character limit is enforced by the settings bloc (`isValid` before save), not by `updateServer`.

### servers_presentation (extension)

#### Settings dialog

`SystemPromptSettingsDialog` takes a `ServerRepository` and a `serverId` and builds its use cases itself, the way `ServersScreen` does. The app has no provider tree, so nothing uses `context.read()`.

- A `StatefulWidget` owns one `TextEditingController` for the global prompt. It seeds the controller once from the loaded state and never rebuilds it from state, which would reset the cursor on every keystroke.
- Every state (loading, loaded, error) renders inside a `Scaffold`/`AlertDialog` frame with a close control. `state.error` is shown.
- The field uses `maxLength`, which supplies the built-in counter. No second counter.
- Save is enabled only when `hasChanges`.
- `ServerCard` gains an `onPrompts` callback. It is threaded `ServersScreen` -> `ServersView` -> `ServerCard`, and the app opens the dialog.
- When the dialog closes, `ServersBloc` is sent `ServersLoadRequested`. `ServersBloc` edits copy its in-memory profile, so without the reload a later rename would overwrite the saved prompts.

#### New Bloc: SystemPromptSettingsBloc

Built (in `lib/src/servers/bloc/`, with its own event and state files, exported from `servers.dart`). It takes use cases only, as `ServersBloc` does; the dialog builds the three use cases from the `ServerRepository` it is given.

```dart
class SystemPromptSettingsBloc
    extends Bloc<SystemPromptSettingsEvent, SystemPromptSettingsState> {
  SystemPromptSettingsBloc({
    required this.serverId,
    required this.getConfiguration,      // GetSystemPromptConfiguration
    required this.updateConfiguration,   // UpdateSystemPromptConfiguration
  });
}
```

- **Events:** `SystemPromptSettingsLoaded`, `GlobalPromptChanged(prompt)`, `ModelPromptChanged(modelName, prompt)`, `SystemPromptSettingsSaved`. An empty prompt clears the global prompt or removes the model entry.
- **State:** `isLoading`, `isSaving`, `error` (a `Patch<String?>` in `copyWith`, the one nullable field), `configuration`, `originalConfiguration`, `hasChanges`. `hasChanges` compares `configuration` to `originalConfiguration`, which relies on `SystemPromptConfiguration` having value equality.
- **Load:** loads the saved configuration. A failed load sets `error` and the dialog shows no field, so nothing can be saved over a configuration that did not load. The bloc does not fetch the model list: the global-only dialog has no use for it and a down server would block editing. `ServerRepository.listModelNames` and `ListServerModelNames` stay in the domain and data layers for the deferred per-model UI, which will add the model list back to the bloc.
- **Blank handling:** `GlobalPromptChanged` and `ModelPromptChanged` trim; a blank result clears the value. `SystemPromptConfiguration.getPromptForModel` treats a blank per-model entry as absent and falls back to the global prompt.
- **Save:** blocked with an error when `configuration.isValid` is false (4096-character limit); otherwise persists through `updateConfiguration`.

### chat_domain (extension)

`ChatRepository.sendMessage` and `SendMessage` gain `String? systemPrompt`, an optional named parameter defaulting to null so existing fakes and callers compile. `SendMessage` has two repository call sites, the no-tools call and the tool-loop call (once per round). **Both must forward `systemPrompt`.** The app always registers a tool, so the loop path is the one that runs.

### chat_data (extension)

`ChatRepositoryImpl.sendMessage` prepends `ChatMessageDto(role: 'system', content: systemPrompt)` to `messages` when `systemPrompt` is non-null and not blank. History never contains a system message, so it is prepended exactly once per call.

### chat_presentation (extension)

`ChatBloc` takes an optional `Future<String?> Function(String modelName)? resolveSystemPrompt`. In `_onSubmitted` it calls the callback inside the existing `try`, so any failure falls back to sending with no prompt rather than leaving the chat stuck after the user message was emitted. `ChatScreen` gets a pass-through parameter.

### App Integration

- `apps/alpaca_app/lib/src/router.dart` builds the resolver and passes it to `ChatScreen`. The resolver calls `serverRepository.getActiveServer()` on every send, then `GetSystemPromptForModel(serverRepository)(active.id, model)`. It never captures a server id at construction.
- The app opens `SystemPromptSettingsDialog` from the `ServerCard` `onPrompts` callback. No new route and no `build_runner`.
- Prompts are saved per server, but chat uses only the active server. Editing a non-active server's prompt has no effect until that server is activated; the dialog says so.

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
- No route codegen: the settings entry point is a dialog.

---

## Implementation Phases

### Done
- **Domain** (`310a11c`): `SystemPromptConfiguration`, `ServerProfile.prompts`, prompt use cases, `ListServerModelNames`.
- **Bloc** (`e7911a9`): `SystemPromptSettingsBloc` with tests.
- **Chunk A** (`6a9b2fe`, `dcbcf02`, `03cd35e`): chat injection.
- **Chunk B** (`215c4d3`, `147f5b7`): blank handling and the settings dialog.
- **Chunk C** (`138b547`): app wiring.
- **Review rework** (`a364358`): the dialog no longer depends on the model list; `SystemPromptSettingsState.error` is a `Patch`; persistence tests added.
- Grade-loop: passed on round 2 (balanced, 94/100, no blocking items).

### Chunk A: Chat injection
**Files:** `chat_domain`, `chat_data`, `chat_presentation`.
- `systemPrompt` through `ChatRepository`, `SendMessage` (both call sites), `ChatRepositoryImpl`.
- `ChatBloc.resolveSystemPrompt` with fallback, and the `ChatScreen` pass-through.
- Tests: request-body capture in `chat_data` (set, blank, null); `SendMessage` forwards on the no-tools path and on every tool round; `ChatBloc` passes the resolver result and survives a throwing resolver.
**Validation:** analyze and test each touched package.

### Chunk B: Settings dialog and blank handling
**Files:** `servers_domain`, `servers_presentation`.
- Blank-as-unset in `getPromptForModel` and trimming in the bloc, with tests.
- `SystemPromptSettingsDialog`, `ServerCard.onPrompts`, plumbing through `ServersScreen`/`ServersView`, reload on close.
- Widget tests: loads the saved prompt, Save enabled only on change, error shown, `onPrompts` fires.
**Validation:** analyze and test each touched package.

Chunks A and B touch different packages and are independent. Wiring depends on both.

### Chunk C: App wiring and verification
**Files:** `apps/alpaca_app`.
- Resolver closure in `router.dart`, dialog opening, `ServersLoadRequested` on close; update `app_test.dart` as needed.
- `./scripts/verify.sh`, then one manual web pass (global prompt set, message obeyed, restart persists).
- One `grade-loop` over the finished work; update the Phase 4 row in `AGENTS.md`.

---

## Test Plan

- **chat_data:** the captured `/api/chat` body starts with a `system` message when a prompt is set, and has none when the prompt is null or blank.
- **chat_domain:** `SendMessage` forwards `systemPrompt` on the no-tools path and on every tool-loop round.
- **chat_presentation:** the resolver result reaches `SendMessage`; a throwing resolver sends with no prompt.
- **servers_domain:** `getPromptForModel` treats a blank per-model prompt as absent; prompt persistence round-trip through `ServerRepositoryImpl` rebuilt from the same SharedPreferences.
- **servers_presentation:** bloc trims and clears blank prompts; dialog behaviour above; `ServersBloc` reloads after the dialog closes.
- **Manual (web, one pass):** set a global prompt, send a message, restart, confirm it persists.

---

## Acceptance Criteria

**Custom System Prompts (minimal) complete when:**
- [x] A non-blank resolved prompt is sent as a leading `role: "system"` message on every `/api/chat` call, including each tool-loop round
- [x] A blank, null or unresolvable prompt adds no system message and does not break the chat
- [x] A global prompt can be set from the server card and persists (covered by a repository round-trip test; the restart check is part of the manual pass)
- [x] A blank per-model prompt does not shadow the global prompt
- [x] A later server rename does not overwrite saved prompts
- [x] `./scripts/verify.sh` exits 0
- [ ] One manual web pass done (pending: set a global prompt, send a message, restart, confirm it persists)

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

## Stress-test changes (2026-11-05)

**Added:** forward `systemPrompt` at both `SendMessage` call sites; blank-as-unset for per-model prompts; resolver reads the active server per send and falls back on error; request-body wire test; reload `ServersBloc` after the dialog; optional parameters to keep existing fakes compiling.

**Fixed in this doc:** screens build use cases from a passed repository (no `context.read()`); `TextField` uses a controller; router path is `apps/alpaca_app/lib/src/router.dart`; the `Banner` and route snippets and the stale stub-deletion line are gone.

**Cut or deferred:** per-model prompt UI, chat indicator, `updateServer` validation, app integration tests, per-phase grade-loops.

**Accepted risks:** a prompt saved for a non-active server has no effect until that server is activated (the dialog says so); prompts for since-removed models stay in `modelPrompts` and are not visible in the global-only dialog.

**Open for later:** whether to send the prompt trimmed or raw (trimmed on save as planned); whether per-model UI is wanted once the global path is in use.

---

## Success Metrics

- **Code Quality:** Zero analyze issues, 100% test pass rate
- **User Experience:** Users can easily configure and use system prompts
- **Performance:** No measurable impact on chat response time
- **Adoption:** Feature is discoverable and well-documented
