---
title: "feat: Alpaca - Per-Model Context Window Setting (Phase 4)"
type: feat
date: 2026-11-06
status: draft-revised
---

# Alpaca - Per-Model Context Window Setting (Phase 4)

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)
**Builds on:** [Custom System Prompts](./2026-11-07-feat-custom-prompts.md) (resolver, optional-callback and dialog patterns), [LM Studio Support](./2026-11-06-feat-lm-studio-support.md) (backend seam, capabilities, load-time context, `validateContextLength`), and the shipped `/status` token-usage work (`42d59d4`, `0765caf`, `54000f1`, `252a65a`)

**Revision 2026-11-06:** user decisions: per-model setting, owned by the models feature and edited from the model card ("settings on the model"), capped at the model's own maximum read from `/api/show`, with a context usage indicator in chat. Stress test applied: delivery is split into three independently shippable stages (core, cap, indicator); see "Stress-test changes".

**Revision 2026-11-06 (b), after LM Studio Stage 3:** `num_ctx` is **Ollama-only**; for LM Studio the context stays the shipped load-time setting (`ModelLoadDialog` + `ChangeModelContext`), and this feature adds no entry point there. Validation reuses the shipped `validateContextLength`/`formatCount`; Ollama-only wiring replaces a capability flag (M11). See "Post-LM-Studio revision".

**Revision 2026-11-17 (c), after the `/status` work landed:** Stage 3 (usage indicator) is **shipped and closed** — token counts flow through both backends and the tool loop as `TokenUsage` on `ChatUpdate.usage`/`totalUsage`, persist on `Message.usage`, and the `/status` dialog shows usage plus the loaded context window (`ChatRepository.contextLength`, via `GET /api/ps` on Ollama and the loaded instance on LM Studio). What remains is the point of the feature: **Stage 1** (store a per-model `num_ctx` and send it as `options.num_ctx`) and **Stage 2** (cap at the model maximum from `/api/show`). Send-path parameter renamed `numCtx` end-to-end to avoid colliding with the shipped `contextLength()` reader (M12). Current State re-verified against `b6fa754`. See "Revision c changes".

```
success-criteria:
  Stage 1 (core)
  verify: unit - ChatRequestDto.toJson includes options.num_ctx when set and
         omits "options" when unset
  verify: unit - SendMessage forwards numCtx on the no-tools path and on every
         tool-loop round; OllamaChatBackend passes it as options.num_ctx;
         LmStudioChatBackend's request is unchanged with and without it
  verify: manual (smoke, ~5 min) - against the user's Ollama, a chat with a
         saved value shows that CONTEXT in `ollama ps`
  Stage 2 (cap)
  verify: unit - the model maximum is parsed from /api/show model_info
         (general.architecture + ".context_length"); missing/unparseable -> null
  every stage
  verify: flutter analyze + very_good test --recursive (i.e. ./scripts/verify.sh)
  VERIFICATION COMMAND: ./scripts/verify.sh
  verify: manual (web, one pass, after Stage 1) - set a value on a model card,
         chat, restart, confirm it persists and is still sent
  Stage 3 (indicator) - SHIPPED 2026-11-12 via the /status work; no criteria remain
```

---

## Overview

Let the user choose the context window (`num_ctx`) Ollama uses for each model and cap it at the model's maximum. The value travels as `options.num_ctx` on `POST /api/chat`. A model with no value set sends no `options`, so behaviour is unchanged (rollback is clearing values).

The "see how much of it a chat is using" half of the original goal **already shipped**: the `/status` dialog reports token usage (summed across tool rounds) and the loaded context window. Once Stage 1 lands, that window reflects the user's `num_ctx` after the next load — no further chat-side work is needed.

**This setting applies to Ollama servers only.** LM Studio fixes the context at load time, and its models screen already ships that (`Load`/`Change context` with `ModelLoadDialog`); a stored per-request value would be silently ignored there, so LM Studio cards get no entry point (M11).

The setting belongs to the model, so the **models feature owns it**: stored per server and model, edited from the model card. Chat reads it on every send through an optional callback wired in `apps/alpaca_app`, the way system prompts are resolved.

---

## Current State (re-verified 2026-11-17 at `b6fa754`)

| Piece | Status |
|-------|--------|
| `options.num_ctx` | Per-request way to set context on `/api/chat` and `/api/generate`; the generate example in `docs/api.md` (`main`) sets `"num_ctx": 1024`. CONFIRMED. **Not implemented in `ollama_client` — no `OllamaOptionsDto`, no `options` on `ChatRequestDto`.** |
| Default context | **No single default.** `docs/context-length.mdx` (`main`): by VRAM, under 24 GiB gets 4k, 24-48 GiB gets 32k, 48 GiB or more gets 256k; cloud models default to their maximum. `OLLAMA_CONTEXT_LENGTH` overrides it server-wide. A Modelfile `PARAMETER num_ctx` can also set a per-model value. The effective window for an unset model depends on the server. |
| Overflow behaviour | Not stated in the official docs fetched. Reports that Ollama truncates silently are UNCONFIRMED. |
| Loaded context | `ollama ps` shows a CONTEXT column, and **`GET /api/ps` does report it**: `OllamaClient.ps()` → `RunningModelDto.contextLength` (shipped with `/status`). LM Studio reads it from the loaded instance in its models list. |
| Model maximum | `POST /api/show` returns `model_info` with `general.architecture` and `<arch>.context_length` (docs example: `llama`, `llama.context_length: 8192`). CONFIRMED from `docs/api.md`. **`OllamaClient` has no `showModel` yet.** The key can be absent for some models; the request field is `model` in current docs (older `name`). |
| Usage counts | **Shipped.** `ChatChunkDto.promptEvalCount`/`evalCount` parse the final `/api/chat` chunk; LM Studio streams `usage` via `stream_options.include_usage`. `ChatUpdate.usage` (last request) and `totalUsage` (summed tool rounds, silent rounds counted) ride `complete`; `Message.usage` persists it on the session. The prompt-cache caveat stands; `/status` presents the figures. |
| Chat seam | `chat_data/src/data_sources/`: `ChatBackend` (`listModels`, `sendMessage({message, modelName, history, tools, systemPrompt})`, `contextLength(modelName)`), `OllamaChatBackend`, `LmStudioChatBackend`; `ChatRepositoryImpl` delegates. `ChatRepository.sendMessage` has **no numCtx parameter yet**; the `contextLength()` reader name is taken (M12). |
| `SendMessage` | Threads `systemPrompt` on the no-tools path and every tool round; the tool path sums usage into its own `complete` (M10 is shipped). |
| Chat UI | `status_dialog.dart` + `conversation_status.dart` (slash command `/status`) show token usage and the loaded window. Slash-command picker ships in `chat_input.dart`. |
| Models feature | `ModelsScreen(repository, {catalogRepository})` — the optional-injection pattern Stage 1 extends with `settingsRepository`. `ModelsBloc` takes list/pull/pullCatalog/delete/load/unload/change-context use cases + capabilities. `ModelCapabilities {canPull, canDelete, canManageLoad, canCancelPull}`. `OllamaModel` has `instances` and nullable `maxContextLength` — **populated only by the LM Studio mapper**; the Ollama mapper leaves it null, so Stage 2's `/api/show` lookup is still needed. `model_load_dialog.dart` ships `validateContextLength(input, {maxContextLength})`; `number_format.dart` ships `formatCount`. `models_data` deps: models_domain, ollama_client, lm_studio_client, hugging_face_client (no `shared_preferences`, no codegen); `models_domain` has `json_annotation`, `patch`, `build.yaml`. |
| App & workspace | Dart **pub workspace**: one `flutter pub get` at the root resolves every package. `scripts/verify.sh` = `flutter pub get && flutter analyze && very_good test --recursive`; a PreToolUse hook blocks raw `flutter test`/`dart test` (use the very_good_cli `test` tool; see `lore/`). `app.dart` swaps `AppDependencies` through a `ValueNotifier`; `router.dart` keys routes on it and passes `resolveSystemPrompt: systemPromptResolverFor(...)` to `ChatScreen`. `AppDependencies.create` holds the only backend `switch`. |

---

## Delivery stages

### Stage 1: Core (per-model value is stored, edited and sent — Ollama)
Client `options`; `ModelSettings` storage in the models feature; model card dialog (positive integer, empty clears, sanity ceiling — reusing `validateContextLength`); chat injection through the backend seam (both `SendMessage` call sites → `OllamaChatBackend`); app wiring in the Ollama dependency branch only.

### Stage 2: Cap at the model maximum
`OllamaClient.showModel`, `getContextLimit`, dialog validation against the maximum and display of it.

### Stage 3: Usage indicator — SHIPPED (2026-11-12)
Delivered by the `/status` work instead of the planned always-visible chip: `TokenUsage` on `ChatUpdate.usage`/`totalUsage` through both backends and the tool loop, persisted on `Message.usage`, surfaced by the `/status` dialog together with `ChatRepository.contextLength` (the loaded window). The chip idea is dropped; revisit only if users want an always-on readout.

Each remaining stage ends green on `./scripts/verify.sh` and can ship alone.

---

## Feature Scope

### In Scope

1. **Stage 1:** per-model `numCtx`, sent as `options.num_ctx`; dialog; persistence per server and model.
2. **Stage 2:** cap at the model maximum from `/api/show`.

### Not in Scope

- A server-wide default (per-model only, by decision)
- Other `options` (temperature, top_p, ...)
- Editing a Modelfile or `/api/create`; `/api/generate`
- **LM Studio per-request context** — its context is the shipped load-time setting; this feature adds no LM Studio entry point, and `LmStudioChatBackend` ignores a resolved value (documented on the parameter)
- Usage counts and their chat surface — **shipped** via `/status` (both backends, including LM Studio `stream_options.include_usage`)
- An always-visible usage chip (dropped; `/status` covers the need)
- Showing the user-set `numCtx` in `/status` before the model loads with it (nice-to-have backlog: the dialog could fall back to the stored value when `contextLength()` is null)
- Clean-up of settings for deleted servers
- Clamping a stored value to a newer, smaller model maximum at send time (the cap is enforced in the dialog only)

---

## Architecture Decisions

- **M1 - Omit when unset.** No value means no `options` key in the request body. `ChatRequestDto.options` is `includeIfNull: false`; the test asserts on the real `toJson` output.
- **M2 - Typed options DTO.** `OllamaOptionsDto` with a nullable `numCtx`, so future options are additive.
- **M3 - The models feature owns the setting.** `ModelSettings` (with JSON via `json_serializable`) lives in `models_domain`, which already has the codegen setup. `ModelSettingsRepository` is an interface in `models_domain`. `models_data` gains a `shared_preferences` dependency and `ModelSettingsRepositoryImpl(prefs, {required String serverId})`, storing one JSON map under a key scoped by server id. It takes no client. No change to `ServerProfile`.
- **M4 - Bound to the active server at construction.** `AppDependencies.create` builds the settings repository for `active.id` **in the Ollama branch of the existing backend switch**; the LM Studio branch passes none. Screens are rebuilt with the new dependencies on a server switch (router keys them on the value). Known consequence: a dialog or in-flight send that started before a switch keeps the old server's key. Accepted, documented, and covered by an app test that uses the `AlpacaApp` `depsFactory` hook to switch servers.
- **M5 - chat_domain stays independent.** Chat receives `Future<int?> Function(String modelName)? resolveNumCtx` from the app, mirroring the shipped `resolveSystemPrompt`. It is resolved inside the `ChatBloc` try; a throw sends with no value (fail open). The value rides `SendMessageRequest.numCtx` -> `ChatRepository.sendMessage` -> `ChatBackend.sendMessage` -> `OllamaChatBackend` (as `OllamaOptionsDto(numCtx:)` only when non-null).
- **M6 - Validation reuses the shipped helper.** `validateContextLength(input, {maxContextLength})` from `model_load_dialog.dart` already enforces positive-integer and an optional maximum, and `formatCount` formats large numbers. Stage 1 passes the sanity ceiling 1,048,576 (a guess, not an Ollama limit; it also avoids integer overflow on web); empty input clears (dialog-level, before validation). Stage 2 passes `modelMaximum ?? ceiling` and shows the maximum ("maximum unknown" when null).
- **M7 - Model maximum parsing (Stage 2).** Read `model_info['general.architecture']`, then `model_info['<arch>.context_length']`; accept only an integer; null otherwise. A failed or slow lookup never blocks editing. `ModelRepository.getContextLimit(String)` -> `Future<int?>`: the Ollama implementation calls `showModel`; the LM Studio implementation returns the listed `maxContextLength` (no HTTP; unreachable from the UI anyway, M11). Note: `ps()`'s loaded `contextLength` is not a substitute — it reports the current load, not the model's architectural maximum, and only while loaded.
- **M8 - SHIPPED (usage semantics).** Delivered by the `/status` work: last-round usage on `complete`, tool rounds summed including silent ones, window read from `contextLength()` when loaded. Kept for the record; no build work remains.
- **M9 - Two chat callbacks for now.** `resolveSystemPrompt` and `resolveNumCtx` stay separate; consolidate when a third per-send setting appears.
- **M10 - SHIPPED (usage through SendMessage).** The tool path attaches the summed usage to its own `complete`; the no-tools path forwards the repository's `complete`. Tests exist in `chat_domain`/`chat_data`.
- **M11 - Ollama-only by wiring, not by switch.** The model card's settings action renders only when `onSettings != null`; `ModelsView` gets it only when `ModelsScreen` received a `settingsRepository`, which the app passes only in the Ollama dependency branch (M4) — the same optional-injection pattern as the shipped `catalogRepository`. No widget reads `backendType` and no new capability flag is added.
- **M12 - The send parameter is `numCtx`, not `contextLength`.** `ChatRepository.contextLength(modelName)` already exists as the *reader* of the loaded window (shipped). The new *setter* parameter is named `numCtx` everywhere (`SendMessageRequest.numCtx`, `sendMessage({..., int? numCtx})` on `ChatRepository`/`ChatBackend`, resolver `resolveNumCtx`) so the two never share a name.

---

## Lessons carried over from custom system prompts and LM Studio

- Forward new parameters at **both** `SendMessage` repository call sites; tests assert every tool-loop round.
- New named parameters on an interface method are optional for **callers**, but every class that `implements` the interface must add them or analysis fails. With the backend seam that list is: `ChatRepository`, `ChatBackend`, **both backend implementations**, and every fake (below).
- Dialogs are built from a passed repository; the app has no provider tree, so no `context.read()` for use cases.
- One `TextEditingController`, seeded once after load; field disabled while saving; a failed load shows an error and no field; save the value captured at save time.
- `Patch` only for nullable `copyWith` fields; hand-written value equality for new models.
- Do not let a stale in-memory copy overwrite saved data.
- Do not couple a dialog to network calls it does not need; here the Stage 2 lookup must not block editing.
- Reuse shipped helpers before writing new ones (`validateContextLength`, `formatCount`); they already carry the agreed copy.
- Run tests with `very_good test --recursive` (or `./scripts/verify.sh`); raw `flutter test`/`dart test` is hook-blocked in this repo.

---

## Implementers and fakes that must be edited

When an interface gains a method or parameter, these change in the same phase as the interface:

- `ChatRepository.sendMessage` + `ChatBackend.sendMessage` (`numCtx`): `ChatRepositoryImpl`, `OllamaChatBackend`, `LmStudioChatBackend` (accepts and ignores), `apps/alpaca_app/test/app_test.dart` (chat fake), `features/chat/chat_presentation/test/support/fake_chat_repository.dart`, `features/chat/chat_domain/test/use_cases_test.dart`, `features/chat/chat_domain/test/send_message_tools_test.dart`, and the chat-backend fakes in `chat_data` tests.
- `ModelRepository.getContextLimit` (Stage 2): `ModelRepositoryImpl` (Ollama, via `showModel`), `LmStudioModelRepository` (returns listed `maxContextLength`), `features/models/models_domain/test/use_cases_test.dart`, `features/models/models_presentation/test/support/fake_model_repository.dart`, any model fake in `apps/alpaca_app/test/app_test.dart`.
- `ModelsScreen`/`ModelsView` new parameters (`settingsRepository`, `onSettings`) are optional so existing construction sites (including `app_test.dart` and the `catalogRepository` wiring) compile unchanged.
- Model settings repository: tests use a small in-memory fake.

---

## Layer-by-Layer Implementation

### shared/ollama_client
- Stage 1: `OllamaOptionsDto` (`numCtx` -> `num_ctx`), `ChatRequestDto.options` (`includeIfNull: false`), `OllamaClient.chat({..., OllamaOptionsDto? options})`; codegen; DTO tests.
- Stage 2: `OllamaClient.showModel(String name)` -> `ShowModelDto` (`modelInfo`; request body field `model`; confirm in the smoke test).

### models_domain
- Stage 1: `ModelSettings` (`int? numCtx`, JSON, equality, `copyWith` with `Patch` for the nullable field, `isValid`); `ModelSettingsRepository` (`get`, `save`); `GetModelSettings`, `SaveModelSettings`.
- Stage 2: `ModelRepository.getContextLimit(String)` -> `Future<int?>`; `GetModelContextLimit`; `isValid(max)`.

### models_data
- Stage 1: add `shared_preferences`; `ModelSettingsRepositoryImpl`; tests for persistence across a rebuilt repository and isolation between two server ids for the same model name.
- Stage 2: `ModelRepositoryImpl.getContextLimit` (Ollama); `LmStudioModelRepository.getContextLimit` (listed value).

### models_presentation
- Stage 1: `ModelCard.onSettings` (button shown only when set, M11); `ModelsView` receives a settings repository (optional) and opens `ModelSettingsDialog` from the card; `ModelsScreen` gets an optional `settingsRepository`. Dialog + bloc: load, edit, clear, validate via `validateContextLength(input, maxContextLength: ceiling)`, save; copy formatted with `formatCount`.
- Stage 2: the dialog also loads the maximum via `GetModelContextLimit` (independent of the saved value; a failure shows "maximum unknown") and validates against it.

### chat_domain / chat_data / chat_presentation
- Stage 1: `numCtx` through `SendMessageRequest`, both `SendMessage` call sites, `ChatRepository.sendMessage`, `ChatBackend.sendMessage`, `OllamaChatBackend` (passes `OllamaOptionsDto(numCtx:)` only when non-null), `LmStudioChatBackend` (ignores, doc comment); `ChatBloc.resolveNumCtx` (mirrors `resolveSystemPrompt`); `ChatScreen` pass-through.

### apps/alpaca_app
- Stage 1: in `AppDependencies.create`'s backend switch, the Ollama branch builds and exposes `ModelSettingsRepositoryImpl(prefs, serverId: active.id)`; add `numCtxResolverFor` beside `systemPromptResolverFor`; wire `ChatScreen` and pass the settings repository to `ModelsScreen` (Ollama branch only).

---

## Implementation Phases

### Phase 0: Smoke check (5 minutes, user at a terminal; not a gate)
After Stage 1 client work: send a chat with `options.num_ctx` and confirm `ollama ps` shows that CONTEXT (the app's own `/status` should show it too, via `contextLength()`). For Stage 2, run `POST /api/show` for two models of different architectures and confirm the `general.architecture`/`<arch>.context_length` layout and the request field name. Note whether a large `num_ctx` makes the first token slow (first-chunk deadline is 2 minutes). Record results here.

### Stage 1
1. **Phase 1.1 Client** - `shared/ollama_client` (options only).
2. **Phase 1.2 Models domain and data** - `models_domain`, `models_data` (pubspec adds `shared_preferences`; JSON codegen already set up in `models_domain`), and the `ModelSettings` fakes.
3. **Phase 1.3 Chat path** and **Phase 1.4 Models UI** - run in parallel in isolated worktrees after 1.2. They touch disjoint files because the interface/fake edits land at the 1.2/1.3 boundaries listed above.
4. **Phase 1.5 App wiring** - `apps/alpaca_app`, then `./scripts/verify.sh` and one manual web pass.

### Stage 2
`ollama_client` (`showModel`), `models_domain`/`models_data` (limit), `models_presentation` (dialog), plus the `ModelRepository` fakes. One chunk, then verify.

One `grade-loop` per stage (not per phase). After Stage 2, update `AGENTS.md` and the design doc status.

---

## Test Plan

- **ollama_client:** request body includes `options.num_ctx` when set and omits `options` when unset (real `toJson`); `showModel` parses a sample response (Stage 2).
- **models_domain:** `ModelSettings` JSON round trip, equality, `copyWith` keeps unset fields and clears with `Clear()`, validation (zero, negative, over ceiling, over maximum, unknown maximum).
- **models_data:** settings persist across a rebuilt repository; two server ids keep separate values for one model name; limit parsing returns the value, null for a missing key, null for a non-integer, null on request failure (Stage 2).
- **chat_data:** `OllamaChatBackend` passes options containing `numCtx` when set and none when unset; `LmStudioChatBackend` sends a byte-identical request with and without it.
- **chat_domain:** `SendMessage` forwards `numCtx` on the no-tools path and every tool round.
- **chat_presentation:** the resolver result reaches `SendMessage`; a throwing resolver sends with no value.
- **models_presentation:** dialog loads, rejects zero and over-ceiling via the shared validator, clears on empty, stays editable when the (Stage 2) limit lookup fails; `ModelCard` shows the action only when `onSettings` is set; existing `ModelsScreen` tests (incl. catalog wiring) pass unchanged.
- **app:** resolver reflects a saved value; switching the active server through `depsFactory` uses the other server's settings; an LM Studio profile gets a `ModelsScreen` with no settings action.
- **Manual:** web pass after Stage 1; smoke check in Phase 0.

---

## Acceptance Criteria

**Stage 1**
- [ ] A set context length is sent as `options.num_ctx` on every `/api/chat` call for that model, including each tool-loop round
- [ ] A model with no value, or an unresolvable value, sends no `options` and does not break the chat
- [ ] The value can be set, changed and cleared from the model card and persists per server and model
- [ ] Zero, negative, non-numeric and over-ceiling input is rejected with the shared validator's message
- [ ] Switching the active server uses that server's settings
- [ ] LM Studio cards show no context-settings action and LM Studio chat is byte-identical with and without a stored value
- [ ] Smoke check done; one manual web pass done; `./scripts/verify.sh` exits 0

**Stage 2**
- [ ] Values above the model maximum are rejected; the maximum is shown; an unknown maximum does not block editing

**Stage 3 — shipped 2026-11-12 via `/status`** (usage through both backends and the tool loop, persisted on messages, dialog shows usage + loaded window). No criteria remain.

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Effective default context depends on the server (VRAM tier, `OLLAMA_CONTEXT_LENGTH`, Modelfile) | No assumed default anywhere; `/status` shows the loaded window as reported |
| Overflow truncation and prompt caching make usage misleading | Already handled by the shipped `/status` presentation; unchanged by this plan |
| A large value makes the first token slow and trips `firstChunkTimeout` | Default is 2 minutes; smoke check measures a large `num_ctx`; if it bites, raise the timeout for requests with `num_ctx` (UNCONFIRMED) |
| Larger window uses more memory or fails to load | Dialog copy says so; Ollama errors surface through the existing chat error path |
| Parallel phases collide on shared fakes | Interface and fake edits land in Phase 1.2 / Stage boundaries; new screen parameters are optional |
| `models_data` lacks storage dependencies | Explicit pubspec step in Phase 1.2 (`shared_preferences`); JSON model lives in `models_domain`, which has codegen |
| Seam edits missed on one backend or fake | The implementers list enumerates `ChatBackend` + both implementations + all fakes; analysis fails loudly on a missed implementer |
| Name confusion between the setter and the shipped reader | M12: the setter is `numCtx` everywhere; `contextLength()` stays the reader |
| Dialog opened before a server switch writes to the old server's key | Accepted (M4); app test documents the behaviour |
| Stored value above a newer smaller maximum is still sent | Accepted for v1 (not in scope) |
| LM Studio users expect the setting there | LM Studio cards keep their shipped load-time `Change context` action; docs state the split |

---

## Open Questions

1. ~~**Ship order.**~~ Resolved by revision (c): Stage 3 shipped; order is Stage 1 → Stage 2.
2. ~~**Usage persistence.**~~ Resolved by the shipped work: `Message.usage` persists with the session.
3. **Orphaned settings.** Leave settings of deleted servers in storage (planned), or delete them with the server? *(Open.)*
4. **Entry point.** Model card only (planned), or also a shortcut from the chat screen's model picker? *(Open; less pressing now that `/status` shows the effective window in chat.)*
5. **Sanity ceiling.** Is 1,048,576 acceptable until the cap lands? *(Open; passed as `maxContextLength` to the shipped `validateContextLength`.)*
6. **Two callbacks vs one settings object** (M9). Revisit with the next per-send setting. *(Open; revision (c) keeps two: `resolveSystemPrompt` + `resolveNumCtx`.)*

---

## Stress-test changes (2026-11-06)

**Added:** three delivery stages; the tool-path usage fix (M10); denominator only when the user set a value (M8); explicit list of implementers/fakes; `models_data` dependency and codegen steps with the JSON model in `models_domain`; optional parameters on `ModelsScreen`/`ModelsView`; correct Ollama default-context facts; rollback statement; first-chunk-timeout risk.

**Corrected:** the Ollama context-length doc is `docs/context-length.mdx` (the earlier 404 came from fetching `.md`); there is no single default context; the `/api/show` key layout is confirmed from the docs, so the spike no longer gates the build; the M3 constructor shape (no client on the settings repository).

**Cut or shrunk:** the spike is a 5-minute smoke check, not a gate; per-phase grade-loops became one per stage.

**Accepted:** no clamp of stored values at send time; settings of deleted servers stay; a dialog open across a server switch writes to the old server's key.

---

## Post-LM-Studio revision (2026-11-06, revision b)

Directed by the LM Studio plan's Documentation section after its Stage 3 landed (`1b7818d`).

**Added:** Ollama-only scope statement and M11 (gate by injected settings repository, wired in the Ollama branch of the app's backend switch — no new capability flag, no widget-level backend check); `LmStudioChatBackend` accepts and ignores the send parameter, with tests pinning that its request is unchanged; seam-wide implementers list.

**Corrected:** Current State re-verified against the shipped code — chat backend seam in `chat_data/src/data_sources/`; `OllamaModel.maxContextLength` exists but is LM Studio-populated only; `firstChunkTimeout` default confirmed at 2 minutes.

**Reused:** `validateContextLength` and `formatCount` from the shipped load dialog replace the plan's hand-rolled validation (M6).

---

## Revision c changes (2026-11-17)

Triggered by the `/status` work (`42d59d4`, `0765caf`, `54000f1`, `252a65a`), the Hugging Face catalog (`064ee20`), and the pub-workspace/CI migration (`5a2ef10`, `a5490db`, `b6fa754`).

**Closed:** Stage 3 — usage counts, tool-round summing (M10), per-message persistence, and a user-facing surface all shipped; the planned always-visible chip is dropped in favour of the `/status` dialog. Open questions 1 and 2 resolved.

**Added:** M12 (send parameter is `numCtx`; `contextLength()` is the shipped reader's name); `catalogRepository` cited as the working precedent for optional screen injection (M11); the very_good_cli test requirement and pub-workspace single-`pub get` in the workflow lessons; a backlog note that `/status` could fall back to the stored `numCtx` when the model is not loaded.

**Corrected:** `GET /api/ps` **does** carry the context length (the pre-revision table said it did not) — `OllamaClient.ps()`/`RunningModelDto.contextLength` ship today; `ChatChunkDto` already parses `promptEvalCount`/`evalCount`; LM Studio usage via `stream_options.include_usage` is implemented, so revision (b)'s "deferred until asked" is void; `verify.sh` now runs `very_good test --recursive`; `ModelCapabilities` gained `canCancelPull`; `ModelsScreen` gained `catalogRepository`.

**Unchanged:** M1-M7, M9, M11; storage design (per-server JSON map in prefs); the Phase 0 smoke check; Stage 1/2 phasing; all accepted risks.
