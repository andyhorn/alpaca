---
title: "feat: Alpaca - Model Context Window Setting (Phase 4)"
type: feat
date: 2026-11-06
status: draft
---

# Alpaca - Model Context Window Setting (Phase 4)

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)
**Builds on:** [Custom System Prompts](./2026-11-07-feat-custom-prompts.md) (same storage, resolver and dialog patterns)

```
success-criteria:
  verify: flutter analyze (root + every package, zero issues)
  verify: flutter test (root + every package, all green)
  verify: unit - ChatRequestDto.toJson includes options.num_ctx when set and
         omits "options" when unset
  verify: unit - SendMessage forwards the context length on the no-tools path
         and on every tool-loop round
  verify: manual (spike, Phase 0) - against the user's Ollama, a request with
         options.num_ctx changes the loaded context (`ollama ps` CONTEXT
         column) and the default is recorded in this doc
  verify: manual (web, one pass) - set a context length for a server, send a
         message, restart, confirm it persists and is still sent
  VERIFICATION COMMAND: ./scripts/verify.sh
```

---

## Overview

Let the user choose the context window (`num_ctx`) Ollama uses for chats, instead of whatever the server defaults to. The request carries it as `options.num_ctx` on `POST /api/chat`. When no value is set, no `options` object is sent, so behaviour is unchanged.

This follows the shape of the custom system prompts feature: a server-scoped setting stored on `ServerProfile`, resolved on every send through an optional callback wired in `apps/alpaca_app`, and edited in a dialog opened from the server card.

---

## Current State (verified 2026-11-06)

| Piece | Status |
|-------|--------|
| Ollama API | `options` on `/api/chat` and `/api/generate` takes Modelfile parameters; the generate example in `docs/api.md` (`main`) sets `"num_ctx": 1024`. `num_ctx` is not listed in the parameter tables and no default is stated. |
| Model maximum | `POST /api/show` returns `model_info` with an architecture-prefixed key, e.g. `llama.context_length: 8192` in the docs example. Its `modelfile` text can include `PARAMETER num_ctx`. |
| Usage | The final `/api/chat` response reports `prompt_eval_count` and `eval_count`. `GET /api/ps` has no context field. |
| Ollama context-length doc | Fetch returned 404 on 2026-11-06. **Unconfirmed:** the default value, any server-wide setting or environment variable, what happens when a prompt exceeds the window, and whether changing `num_ctx` reloads the model or changes memory use. |
| `ChatRequestDto` | Has `model`, `messages`, `stream`, `tools`. No `options`. |
| `ChatChunkDto` | Has `model`, `message`, `done`, `doneReason`. Does not read token counts. |
| `OllamaClient` | No `/api/show` call. |
| Server profile | `ServerProfile.prompts` holds the system prompt configuration; no model settings. |

---

## Feature Scope

### In Scope

1. **Spike (Phase 0)** - confirm the unconfirmed behaviour above against the user's Ollama before building.
2. **Client** - `options` on `ChatRequestDto` (only `num_ctx` for now), omitted when null.
3. **Storage** - a context configuration on `ServerProfile`: an optional server default and a per-model map, resolved model, then default, then none.
4. **Chat injection** - `contextLength` threaded through `ChatRepository.sendMessage`, `SendMessage` (both call sites) and `ChatBloc` via an optional resolver callback.
5. **Settings UI** - a context length field in the existing server dialog (server default).
6. **App wiring** - resolver reads the active server on every send.

### Not in Scope (v1)

- Per-model UI (the data model supports it; same deferral as per-model prompts)
- Context usage indicator (`prompt_eval_count` display)
- Reading the model maximum via `/api/show` (see Open Questions; likely a follow-up)
- Other `options` (temperature, top_p, ...)
- Editing a model's Modelfile, or anything on `/api/create`
- `/api/generate`

---

## Architecture Decisions

- **M1 - Omit when unset.** No value means no `options` key in the request body, matching today's behaviour. This is enforced and tested at the DTO.
- **M2 - Typed options DTO.** `OllamaOptionsDto` with a nullable `numCtx`, serialized with `includeIfNull: false`, so future options are additive. `ChatRequestDto.options` is also `includeIfNull: false`.
- **M3 - Same storage as prompts.** `ContextConfiguration` on `ServerProfile.context` (`int? defaultNumCtx`, `Map<String, int> modelNumCtx`), defaulting to empty so stored profiles load unchanged. `copyWith` uses `Patch` only for the nullable `defaultNumCtx`; plain optional parameters elsewhere. Value equality is hand-written, as for `SystemPromptConfiguration`.
- **M4 - Resolution in servers_domain, injection from the app.** `chat_domain` must not depend on `servers_domain`. `apps/alpaca_app` supplies a `Future<int?> Function(String modelName)` callback, built like `systemPromptResolverFor`, reading `getActiveServer()` on every call.
- **M5 - Fail open.** A throwing resolver sends with no `num_ctx`, resolved inside the `ChatBloc` try, as the prompt resolver does.
- **M6 - Validation.** A positive integer. The upper bound is an open question (fixed constant vs. the model's reported maximum). Reject non-numeric input in the field with digits-only input formatting.
- **M7 - Two callbacks for now.** A second optional `resolveContextLength` callback, not a combined settings object. Consolidate if a third per-send setting appears.

---

## Lessons carried over from custom system prompts

Applied here so they are not rediscovered:

- Forward the new parameter at **both** `SendMessage` repository call sites (the no-tools call and the tool-loop call); tests assert every round.
- Make new constructor and method parameters optional so existing fakes and callers compile.
- The dialog is built from a passed `ServerRepository`, with no `context.read()`; the app has no provider tree.
- One `TextEditingController`, seeded once after load; the field is disabled while saving; a failed load shows an error and no field.
- Save the exact value captured at save time, so edits during a save stay unsaved.
- `ServersView` already reloads `ServersBloc` after the dialog closes, so a later rename cannot overwrite the saved setting.
- Do not couple the dialog to network calls it does not need.

---

## Layer-by-Layer Implementation

### shared/ollama_client

- `OllamaOptionsDto` (`numCtx` -> `num_ctx`), new file under `lib/src/dto/`, exported.
- `ChatRequestDto.options` (nullable, omitted when null) and `OllamaClient.chat({..., OllamaOptionsDto? options})`.
- Tests: `toJson` includes `options.num_ctx` when set; omits `options` when unset.

### servers_domain

- `ContextConfiguration` (model, `.g.dart` via build_runner, equality, `copyWith`, `getNumCtxForModel`, `isValid`).
- `ServerProfile.context` (default empty).
- Use cases: `GetContextConfiguration`, `UpdateContextConfiguration`, `GetContextLengthForModel`. They find the profile with `listServers()` and `firstWhere`, like the prompt use cases.

### servers_data

No repository change expected: `updateServer` replaces the whole profile. Add tests for persistence across a rebuilt repository and for legacy profiles without `context`.

### servers_presentation

- Extend `SystemPromptSettingsBloc` or add a sibling bloc. Recommendation: rename the dialog's scope to "Server settings" and add a separate `ContextSettingsBloc` rather than growing the prompt bloc, so each stays small. (Open Question 2.)
- Dialog: a numeric field (digits only, hint showing it is optional, empty clears), under the prompt field.
- Tests: bloc (load, edit, clear, invalid, save), dialog (field seeded once, Save enabled only on change, error shown).

### chat_domain / chat_data / chat_presentation

- `ChatRepository.sendMessage` and `SendMessageRequest` gain optional `int? contextLength`; both `SendMessage` call sites forward it.
- `ChatRepositoryImpl.sendMessage` passes `OllamaOptionsDto(numCtx: ...)` only when non-null.
- `ChatBloc` takes an optional `Future<int?> Function(String modelName)? resolveContextLength`, resolved inside the try; `ChatScreen` passes it through.

### apps/alpaca_app

- `contextLengthResolverFor(ServerRepository)` next to `systemPromptResolverFor`; wired into the session route's `ChatScreen`.

---

## Implementation Phases

### Phase 0: Spike (no code merged)
Against the user's Ollama: send a chat with and without `options.num_ctx`; record the default (`ollama ps` CONTEXT column or `prompt_eval_count` behaviour), whether changing it reloads the model, and what happens when the prompt exceeds the window. Write the findings into Current State. **Gate:** do not start Phase 1 until the unconfirmed items are resolved or accepted as risks.

### Phase 1: Client
`shared/ollama_client`. Validation: analyze and test the package.

### Phase 2: Domain and data
`servers_domain`, `servers_data`. Validation: analyze and test both.

### Phase 3: Chat path
`chat_domain`, `chat_data`, `chat_presentation`. These are independent of Phase 4 and can run in parallel with it in isolated worktrees.

### Phase 4: Settings UI
`servers_presentation`.

### Phase 5: App wiring and verification
`apps/alpaca_app`, `./scripts/verify.sh`, one manual web pass, one `grade-loop` at the end, then `AGENTS.md` and design doc status.

---

## Test Plan

- **ollama_client:** request body includes `options.num_ctx` when set and omits `options` when unset.
- **servers_domain:** `ContextConfiguration` resolution (model, default, none), `isValid`, JSON round trip, equality, `copyWith` keeps unset fields and `Clear()` nulls the default.
- **servers_data:** setting persists across a rebuilt repository; a profile stored without `context` loads empty.
- **chat_data:** the options passed to the client contain `numCtx` when set and `null` options when not.
- **chat_domain:** `SendMessage` forwards `contextLength` on the no-tools path and on every tool round.
- **chat_presentation:** the resolver result reaches `SendMessage`; a throwing resolver sends with no value.
- **servers_presentation:** bloc and dialog behaviour above.
- **app:** resolver reads the active server on every call and re-reads after a switch.
- **Manual (web, one pass):** set a value, send a message, restart, confirm it persists.

---

## Acceptance Criteria

- [ ] Spike findings recorded; unconfirmed items resolved or accepted
- [ ] A set context length is sent as `options.num_ctx` on every `/api/chat` call, including each tool-loop round
- [ ] An unset or unresolvable value sends no `options` and does not break the chat
- [ ] The server default can be set, changed and cleared from the server card and persists
- [ ] Invalid input (non-numeric, zero, negative, over the accepted maximum) is rejected with a clear message
- [ ] A later server rename does not overwrite the saved setting
- [ ] `./scripts/verify.sh` exits 0
- [ ] One manual web pass done

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Default, reload and memory behaviour are unconfirmed | Phase 0 spike before any code; UI copy says a larger window may use more memory |
| A very large value could make Ollama slow or fail to load a model | Validate an upper bound; surface Ollama errors through the existing chat error path |
| The same value is wrong for a smaller model | Per-model data is in the model; per-model UI is a fast follow |
| Tool-loop path drops the setting | Test every round, as for system prompts |
| Dialog grows crowded | Keep the prompt and context sections separate widgets; revisit as a tabbed "Server settings" dialog if a third setting arrives |

---

## Open Questions

1. **Scope of v1.** Server default only (recommended; matches the prompt precedent) or per-model UI now?
2. **One dialog or two.** Add the context field to the existing prompt dialog (recommended, retitled "Server settings") with a separate bloc, or a second dialog?
3. **Upper bound.** A fixed constant, or the model's reported maximum from `/api/show`? The latter needs a new client call and a per-model lookup, so it is deferred unless the spike shows large values cause trouble.
4. **Usage indicator.** Show tokens used out of the window? Deferred; needs `prompt_eval_count` on `ChatChunkDto` and a persisted per-chat figure.
5. **Apply when no value is set.** Confirmed behaviour to preserve: send nothing. Should the UI show the server's current default (needs `/api/ps` or `/api/show`)? Deferred.
6. **Two callbacks vs one settings object.** Decision M7 is "two for now"; revisit with the next per-send setting.
