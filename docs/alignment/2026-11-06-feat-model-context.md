---
title: "feat: Alpaca - Per-Model Context Window Setting (Phase 4)"
type: feat
date: 2026-11-06
status: draft-revised
---

# Alpaca - Per-Model Context Window Setting (Phase 4)

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)
**Builds on:** [Custom System Prompts](./2026-11-07-feat-custom-prompts.md) (resolver, optional-callback and dialog patterns) and [LM Studio Support](./2026-11-06-feat-lm-studio-support.md) (backend seam, capabilities, load-time context, `validateContextLength`)

**Revision 2026-11-06:** user decisions: per-model setting, owned by the models feature and edited from the model card ("settings on the model"), capped at the model's own maximum read from `/api/show`, with a context usage indicator in chat. Stress test applied: delivery is split into three independently shippable stages (core, cap, indicator); see "Stress-test changes".

**Revision 2026-11-06 (b), after LM Studio Stage 3** — the revision that plan's Documentation section directs: `num_ctx` is **Ollama-only**; for LM Studio the context stays the shipped load-time setting (`ModelLoadDialog` + `ChangeModelContext`), and this feature adds no entry point there. Current State re-verified against the chat backend seam (`1b7818d`); validation reuses the shipped `validateContextLength`/`formatCount`; Ollama-only wiring replaces a capability flag (M11); Stage 3 usage is backend-aware. Details in "Post-LM-Studio revision".

```
success-criteria:
  Stage 1 (core)
  verify: unit - ChatRequestDto.toJson includes options.num_ctx when set and
         omits "options" when unset
  verify: unit - SendMessage forwards the context length on the no-tools path
         and on every tool-loop round; OllamaChatBackend passes it as
         options.num_ctx; LmStudioChatBackend ignores it
  verify: manual (smoke, ~5 min) - against the user's Ollama, a chat with a
         saved value shows that CONTEXT in `ollama ps`
  Stage 2 (cap)
  verify: unit - the model maximum is parsed from /api/show model_info
         (general.architecture + ".context_length"); missing/unparseable -> null
  Stage 3 (indicator)
  verify: unit - usage reaches ChatBloc on the TOOL path (SendMessage), not
         just the no-tools path
  every stage
  verify: flutter analyze + flutter test, root and every package
  VERIFICATION COMMAND: ./scripts/verify.sh
  verify: manual (web, one pass, after Stage 1) - set a value on a model card,
         chat, restart, confirm it persists and is still sent
```

---

## Overview

Let the user choose the context window (`num_ctx`) Ollama uses for each model, cap it at the model's maximum, and see how much of it a chat is using. The value travels as `options.num_ctx` on `POST /api/chat`. A model with no value set sends no `options`, so behaviour is unchanged (rollback is clearing values).

**This setting applies to Ollama servers only.** LM Studio fixes the context at load time, and its models screen already ships that (`Load`/`Change context` with `ModelLoadDialog`); a stored per-request value would be silently ignored there, so LM Studio cards get no entry point (M11).

The setting belongs to the model, so the **models feature owns it**: stored per server and model, edited from the model card. Chat reads it on every send through an optional callback wired in `apps/alpaca_app`, the way system prompts are resolved.

---

## Current State (re-verified 2026-11-06 after LM Studio Stage 3, `1b7818d`)

| Piece | Status |
|-------|--------|
| `options.num_ctx` | Per-request way to set context on `/api/chat` and `/api/generate`; the generate example in `docs/api.md` (`main`) sets `"num_ctx": 1024`. CONFIRMED. |
| Default context | **No single default.** `docs/context-length.mdx` (`main`): by VRAM, under 24 GiB gets 4k, 24-48 GiB gets 32k, 48 GiB or more gets 256k; cloud models default to their maximum. `OLLAMA_CONTEXT_LENGTH` overrides it server-wide. A Modelfile `PARAMETER num_ctx` (visible in `/api/show`'s `modelfile` and `parameters` text) can also set a per-model value. The effective window for an unset model depends on the server. |
| Overflow behaviour | Not stated in the official docs fetched. Reports that Ollama truncates silently are UNCONFIRMED. |
| Loaded context | `ollama ps` shows a CONTEXT column. `GET /api/ps` has no context field. |
| Model maximum | `POST /api/show` returns `model_info` with `general.architecture` and `<arch>.context_length` (docs example: `llama`, `llama.context_length: 8192`). CONFIRMED from `docs/api.md`. The key can be absent for some models; the request field is `model` in current docs (older `name`). |
| Usage counts | The final `/api/chat` chunk reports `prompt_eval_count` and `eval_count` (docs example). Caveat UNCONFIRMED: a reused prompt cache may make `prompt_eval_count` smaller than the real prompt. |
| `ChatRequestDto` | `model`, `messages`, `stream`, `tools`; default include-if-null (`"tools": null` is sent today). No `options`. |
| `ChatChunkDto` | `model`, `message`, `done`, `doneReason`. No token counts. |
| `OllamaClient` | No `/api/show`. Chat is wrapped in `firstChunkTimeout`, default **2 minutes** (`defaultFirstChunkTimeout`, read from the client); one-shot calls use `requestTimeout`, default 15s. |
| Chat backends | `chat_data/src/data_sources/`: `ChatBackend` interface (`listModels`, `sendMessage({message, modelName, history, tools, systemPrompt})`), `OllamaChatBackend`, `LmStudioChatBackend`; `ChatRepositoryImpl` delegates to the injected backend. `ChatUpdate` (in `chat_domain/src/repositories/chat_repository.dart`) has `type/content/thinking/tool*/error/done/servedBy/toolCallId/toolSuccess` — **no token counts**. |
| `SendMessage` | Threads `systemPrompt` through `SendMessageRequest`, the no-tools call and every tool-loop round. On the tool path it **discards** each repository `complete` update and yields its own `complete` after the loop; only the no-tools path passes updates through. |
| Models feature | `ModelRepository`: `capabilities`, `listModels`, `pullModel`, `deleteModel`, `loadModel(name, contextLength)`, `unloadModel(instanceId)`. `ModelCapabilities {canPull, canDelete, canManageLoad}`; widgets gate on capabilities, no backend switches. `OllamaModel` has `instances` and nullable `maxContextLength` — **populated only by the LM Studio mapper**; the Ollama mapper leaves it null. `ModelsScreen(repository)` builds the bloc with the load/unload/change-context use cases + capabilities. `model_load_dialog.dart` ships `validateContextLength(input, {maxContextLength})` ("Enter a whole number greater than 0" / "At most N"); `number_format.dart` ships `formatCount`. `models_data` deps: flutter, models_domain, ollama_client, lm_studio_client (no `shared_preferences`, no JSON codegen, no `build.yaml`); `models_domain` has `json_annotation`, `patch` and a `build.yaml`. |
| App | `app.dart` swaps `AppDependencies` through a `ValueNotifier`; `router.dart` rebuilds the Chat, ChatSession and Models routes keyed on the new value and passes `resolveSystemPrompt: systemPromptResolverFor(...)` to `ChatScreen`. `AppDependencies.create` holds the only backend `switch` (on `active.backendType`). The system prompt resolver re-reads `getActiveServer()` on every call. |

---

## Delivery stages

### Stage 1: Core (per-model value is stored, edited and sent — Ollama)
Client `options`; `ModelSettings` storage in the models feature; model card dialog (positive integer, empty clears, sanity ceiling — reusing `validateContextLength`); chat injection through the backend seam (both `SendMessage` call sites → `OllamaChatBackend`); app wiring in the Ollama dependency branch only.

### Stage 2: Cap at the model maximum
`OllamaClient.showModel`, `getContextLimit`, dialog validation against the maximum and display of it.

### Stage 3: Usage indicator (Ollama counts)
Token counts on the final chunk -> `ChatUpdate` -> `SendMessage` (tool path) -> `ChatBloc` -> chat chip. LM Studio yields no counts; the chip stays hidden there.

Each stage ends green on `./scripts/verify.sh` and can ship alone. Stage 2 and 3 are separate small plans in effect; keep them in this document unless they grow.

---

## Feature Scope

### In Scope

1. **Stage 1:** per-model `numCtx`, sent as `options.num_ctx`; dialog; persistence per server and model.
2. **Stage 2:** cap at the model maximum from `/api/show`.
3. **Stage 3:** usage chip in chat (Ollama token counts).

### Not in Scope

- A server-wide default (per-model only, by decision)
- Other `options` (temperature, top_p, ...)
- Editing a Modelfile or `/api/create`; `/api/generate`
- **LM Studio per-request context** — its context is the shipped load-time setting; this feature adds no LM Studio entry point, and `LmStudioChatBackend` ignores a resolved value (documented on the parameter)
- **LM Studio usage counts** (OpenAI SSE `usage` needs `stream_options`; deferred until asked)
- Persisting usage per chat session across restarts
- Clean-up of settings for deleted servers
- Clamping a stored value to a newer, smaller model maximum at send time (the cap is enforced in the dialog only)

---

## Architecture Decisions

- **M1 - Omit when unset.** No value means no `options` key in the request body. `ChatRequestDto.options` is `includeIfNull: false`; the test asserts on the real `toJson` output.
- **M2 - Typed options DTO.** `OllamaOptionsDto` with a nullable `numCtx`, so future options are additive.
- **M3 - The models feature owns the setting.** `ModelSettings` (with JSON via `json_serializable`) lives in `models_domain`, which already has the codegen setup. `ModelSettingsRepository` is an interface in `models_domain`. `models_data` gains a `shared_preferences` dependency and `ModelSettingsRepositoryImpl(prefs, {required String serverId})`, storing one JSON map under a key scoped by server id. It takes no client. No change to `ServerProfile`.
- **M4 - Bound to the active server at construction.** `AppDependencies.create` builds the settings repository for `active.id` **in the Ollama branch of the existing backend switch**; the LM Studio branch passes none. Screens are rebuilt with the new dependencies on a server switch (router keys them on the value). This differs from the system prompt resolver, which re-reads the active server per call. Known consequence: a dialog or in-flight send that started before a switch keeps the old server's key. Accepted, documented, and covered by an app test that uses the `AlpacaApp` `depsFactory` hook to switch servers.
- **M5 - chat_domain stays independent.** Chat receives `Future<int?> Function(String modelName)? resolveContextLength` from the app, mirroring the shipped `resolveSystemPrompt`. It is resolved inside the `ChatBloc` try; a throw sends with no value (fail open). The value rides `SendMessageRequest.contextLength` -> `ChatRepository.sendMessage` -> `ChatBackend.sendMessage` -> `OllamaChatBackend` (as `OllamaOptionsDto(numCtx:)` only when non-null).
- **M6 - Validation reuses the shipped helper.** `validateContextLength(input, {maxContextLength})` from `model_load_dialog.dart` already enforces positive-integer and an optional maximum, and `formatCount` formats large numbers. Stage 1 passes the sanity ceiling 1,048,576 (a guess, not an Ollama limit; it also avoids integer overflow on web); empty input clears (dialog-level, before validation). Stage 2 passes `modelMaximum ?? ceiling` and shows the maximum ("maximum unknown" when null).
- **M7 - Model maximum parsing (Stage 2).** Read `model_info['general.architecture']`, then `model_info['<arch>.context_length']`; accept only an integer; null otherwise. A failed or slow lookup never blocks editing. `ModelRepository.getContextLimit(String)` -> `Future<int?>`: the Ollama implementation calls `showModel`; the LM Studio implementation returns the listed `maxContextLength` (no HTTP; unreachable from the UI anyway, M11).
- **M8 - Usage semantics (Stage 3), backend-aware.** Tokens used = `prompt_eval_count + eval_count` from the **last round's** final chunk (the last round's prompt contains the whole history, so summing rounds would double count). Counts arrive as nullable `ChatUpdate.promptTokens`/`responseTokens`; only `OllamaChatBackend` populates them, so on LM Studio the chip never renders. The window (denominator) is shown **only when the user set `numCtx`**; otherwise the chip shows the count alone. The chip is labelled approximate and highlights when used is within a few percent of the window, because overflow truncation and prompt caching can make the count misleading.
- **M9 - Two chat callbacks for now.** `resolveSystemPrompt` and `resolveContextLength` stay separate; consolidate when a third per-send setting appears.
- **M10 - Usage must pass through SendMessage.** On the tool path the usage from the last round is attached to the single `complete` update `SendMessage` yields; the no-tools path forwards the repository's `complete` as is. Test both.
- **M11 - Ollama-only by wiring, not by switch.** The model card's settings action renders only when `onSettings != null`; `ModelsView` gets it only when `ModelsScreen` received a `settingsRepository`, which the app passes only in the Ollama dependency branch (M4). No widget reads `backendType` and no new capability flag is added — presence of the injected repository is the gate, consistent with the no-switches-in-widgets rule.

---

## Lessons carried over from custom system prompts and LM Studio

- Forward new parameters at **both** `SendMessage` repository call sites; tests assert every tool-loop round.
- New named parameters on an interface method are optional for **callers**, but every class that `implements` the interface must add them or analysis fails. With the backend seam that list grew: `ChatRepository`, `ChatBackend`, **both backend implementations**, and every fake (below).
- Dialogs are built from a passed repository; the app has no provider tree, so no `context.read()` for use cases.
- One `TextEditingController`, seeded once after load; field disabled while saving; a failed load shows an error and no field; save the value captured at save time.
- `Patch` only for nullable `copyWith` fields; hand-written value equality for new models.
- Do not let a stale in-memory copy overwrite saved data.
- Do not couple a dialog to network calls it does not need; here the Stage 2 lookup must not block editing.
- Reuse shipped helpers before writing new ones (`validateContextLength`, `formatCount`); they already carry the agreed copy.

---

## Implementers and fakes that must be edited

When an interface gains a method or parameter, these change in the same phase as the interface:

- `ChatRepository.sendMessage` + `ChatBackend.sendMessage` (`contextLength`): `ChatRepositoryImpl`, `OllamaChatBackend`, `LmStudioChatBackend` (accepts and ignores), `apps/alpaca_app/test/app_test.dart` (chat fake), `features/chat/chat_presentation/test/support/fake_chat_repository.dart`, `features/chat/chat_domain/test/use_cases_test.dart`, `features/chat/chat_domain/test/send_message_tools_test.dart`, and any chat-backend fake in `chat_data` tests.
- `ModelRepository.getContextLimit` (Stage 2): `ModelRepositoryImpl` (Ollama, via `showModel`), `LmStudioModelRepository` (returns listed `maxContextLength`), `features/models/models_domain/test/use_cases_test.dart`, `features/models/models_presentation/test/support/fake_model_repository.dart`, any model fake in `apps/alpaca_app/test/app_test.dart`.
- `ModelsScreen`/`ModelsView` new parameters (`settingsRepository`, `onSettings`) are optional so existing construction sites (including `app_test.dart`) compile unchanged.
- Model settings repository: tests use a small in-memory fake.

---

## Layer-by-Layer Implementation

### shared/ollama_client
- Stage 1: `OllamaOptionsDto` (`numCtx` -> `num_ctx`), `ChatRequestDto.options` (`includeIfNull: false`), `OllamaClient.chat({..., OllamaOptionsDto? options})`; codegen; DTO tests.
- Stage 2: `OllamaClient.showModel(String name)` -> `ShowModelDto` (`modelInfo`; request body field `model`; confirm in the smoke test).
- Stage 3: `ChatChunkDto.promptEvalCount`, `evalCount`.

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
- Stage 1: `contextLength` through `SendMessageRequest`, both `SendMessage` call sites, `ChatRepository.sendMessage`, `ChatBackend.sendMessage`, `OllamaChatBackend` (passes `OllamaOptionsDto(numCtx:)` only when non-null), `LmStudioChatBackend` (ignores, doc comment); `ChatBloc.resolveContextLength` (mirrors `resolveSystemPrompt`); `ChatScreen` pass-through.
- Stage 3: `ChatUpdate.promptTokens`/`responseTokens` (nullable); mapper from `ChatChunkDto` in the Ollama backend only; `SendMessage` carries the last round's counts to its `complete`; `ChatState.contextUsage` (`used`, optional `window`); `ChatView` chip.

### apps/alpaca_app
- Stage 1: in `AppDependencies.create`'s backend switch, the Ollama branch builds and exposes `ModelSettingsRepositoryImpl(prefs, serverId: active.id)`; add `contextLengthResolverFor` beside `systemPromptResolverFor`; wire `ChatScreen` and pass the settings repository to `ModelsScreen` (Ollama branch only).

---

## Implementation Phases

### Phase 0: Smoke check (5 minutes, user at a terminal; not a gate)
After Stage 1 client work: send a chat with `options.num_ctx` and confirm `ollama ps` shows that CONTEXT. For Stage 2, run `POST /api/show` for two models of different architectures and confirm the `general.architecture`/`<arch>.context_length` layout and the request field name. The first-chunk deadline is known (2 minutes default), so just note whether a large `num_ctx` makes the first token slow. Record results here.

### Stage 1
1. **Phase 1.1 Client** - `shared/ollama_client` (options only).
2. **Phase 1.2 Models domain and data** - `models_domain`, `models_data` (pubspec adds `shared_preferences`; JSON codegen already set up in `models_domain`), and the `ModelSettings` fakes.
3. **Phase 1.3 Chat path** and **Phase 1.4 Models UI** - run in parallel in isolated worktrees after 1.2. They touch disjoint files because the interface/fake edits for chat and models land in 1.2/1.3 boundaries as listed above.
4. **Phase 1.5 App wiring** - `apps/alpaca_app`, then `./scripts/verify.sh` and one manual web pass.

### Stage 2
`ollama_client` (`showModel`), `models_domain`/`models_data` (limit), `models_presentation` (dialog), plus the `ModelRepository` fakes. One chunk, then verify.

### Stage 3
`ollama_client` (counts), chat packages (usage path through `SendMessage` and the Ollama backend), `ChatView` chip. One chunk, then verify.

One `grade-loop` per stage (not per phase). After Stage 3, update `AGENTS.md` and the design doc status.

---

## Test Plan

- **ollama_client:** request body includes `options.num_ctx` when set and omits `options` when unset (real `toJson`); `ChatChunkDto` parses counts; `showModel` parses a sample response.
- **models_domain:** `ModelSettings` JSON round trip, equality, `copyWith` keeps unset fields and clears with `Clear()`, validation (zero, negative, over ceiling, over maximum, unknown maximum).
- **models_data:** settings persist across a rebuilt repository; two server ids keep separate values for one model name; limit parsing returns the value, null for a missing key, null for a non-integer, null on request failure.
- **chat_data:** `OllamaChatBackend` passes options containing `numCtx` when set and none when unset; `LmStudioChatBackend` sends the same request with and without a context length; final update carries counts (Stage 3, Ollama only).
- **chat_domain:** `SendMessage` forwards `contextLength` on the no-tools path and every tool round; usage on the tool path comes from the last round (Stage 3).
- **chat_presentation:** the resolver result reaches `SendMessage`; a throwing resolver sends with no value; usage state set from the final update; chip renders with and without a window and in the near-limit state; no counts -> no chip (the LM Studio case).
- **models_presentation:** dialog loads, rejects zero and over-ceiling via the shared validator, clears on empty, stays editable when the (Stage 2) limit lookup fails; `ModelCard` shows the action only when `onSettings` is set; existing `ModelsScreen` tests still pass unchanged.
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

**Stage 3**
- [ ] After a response (with and without tools) the chat shows tokens used; the window is shown only when the user set one; a near-limit value is flagged and labelled approximate; LM Studio chats show no chip

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Effective default context depends on the server (VRAM tier, `OLLAMA_CONTEXT_LENGTH`, Modelfile) | Denominator only when the user set a value; no assumed default |
| Overflow truncation and prompt caching make usage misleading | Label approximate, flag near-limit; do not present as exact |
| A large value makes the first token slow and trips `firstChunkTimeout` | Default is 2 minutes; smoke check measures a large `num_ctx`; if it bites, raise the timeout for requests with `num_ctx` (UNCONFIRMED) |
| Larger window uses more memory or fails to load | Dialog copy says so; Ollama errors surface through the existing chat error path |
| Usage never updates on the tool path | M10 plus a tool-path test |
| Parallel phases collide on shared fakes | Interface and fake edits land in Phase 1.2 / Stage boundaries; new screen parameters are optional |
| `models_data` lacks storage dependencies | Explicit pubspec step in Phase 1.2 (`shared_preferences`); JSON model lives in `models_domain`, which has codegen |
| Seam edits missed on one backend or fake | The implementers list above enumerates `ChatBackend` + both implementations + all fakes; analysis fails loudly on a missed implementer |
| Dialog opened before a server switch writes to the old server's key | Accepted (M4); app test documents the behaviour |
| Stored value above a newer smaller maximum is still sent | Accepted for v1 (not in scope) |
| LM Studio users expect the setting there | LM Studio cards keep their shipped load-time `Change context` action; docs state the split |

---

## Open Questions

1. **Ship order.** Are the three stages in the right order, or do you want the indicator before the cap? *(Open.)*
2. **Usage persistence.** Live session only (planned), or store the last figure on the chat session? *(Open.)*
3. **Orphaned settings.** Leave settings of deleted servers in storage (planned), or delete them with the server? *(Open.)*
4. **Entry point.** Model card only (planned), or also a shortcut from the chat screen's model picker? *(Reshaped by revision (b): LM Studio cards already carry load-time context actions; the question now concerns Ollama cards only.)*
5. **Sanity ceiling.** Is 1,048,576 acceptable until the cap lands? *(Now passed as `maxContextLength` to the shipped `validateContextLength`; only the number is open.)*
6. **Two callbacks vs one settings object** (M9). Revisit with the next per-send setting. *(Open; revision (b) keeps two, mirroring the shipped prompt resolver.)*

---

## Stress-test changes (2026-11-06)

**Added:** three delivery stages; the tool-path usage fix (M10); denominator only when the user set a value (M8); explicit list of implementers/fakes; `models_data` dependency and codegen steps with the JSON model in `models_domain`; optional parameters on `ModelsScreen`/`ModelsView`; correct Ollama default-context facts; rollback statement; first-chunk-timeout risk.

**Corrected:** the Ollama context-length doc is `docs/context-length.mdx` (the earlier 404 came from fetching `.md`); there is no single default context; the `/api/show` key layout is confirmed from the docs, so the spike no longer gates the build; the M3 constructor shape (no client on the settings repository).

**Cut or shrunk:** the spike is a 5-minute smoke check, not a gate; per-phase grade-loops became one per stage.

**Accepted:** no clamp of stored values at send time; settings of deleted servers stay; a dialog open across a server switch writes to the old server's key.

---

## Post-LM-Studio revision (2026-11-06, revision b)

Directed by the LM Studio plan's Documentation section after its Stage 3 landed (`1b7818d`).

**Added:** Ollama-only scope statement and M11 (gate by injected settings repository, wired in the Ollama branch of the app's backend switch — no new capability flag, no widget-level backend check); `LmStudioChatBackend` accepts and ignores `contextLength`, with tests pinning that its request is unchanged; Stage 3 made backend-aware (nullable counts on `ChatUpdate`; only the Ollama backend populates them; chip hidden on LM Studio; LM Studio SSE `usage` explicitly out of scope); seam-wide implementers list (`ChatBackend` + both backends + backend fakes); acceptance items for LM Studio non-regression.

**Corrected:** Current State re-verified against the shipped code — chat now has a backend seam in `chat_data/src/data_sources/` (`ChatRepositoryImpl` delegates; `systemPrompt` already threads through both `SendMessage` call sites, so the pattern to mirror exists); `OllamaModel` already carries `instances` and a nullable `maxContextLength` (LM Studio mapper only — the Ollama mapper leaves it null, which is why Stage 2's `/api/show` lookup is still needed); `firstChunkTimeout` default confirmed at 2 minutes; `models_data` now also depends on `lm_studio_client`; `ModelsScreen` builds its bloc with load/unload/change-context use cases and capabilities.

**Reused:** `validateContextLength` (positive-integer + optional-maximum validation with agreed copy) and `formatCount` from the shipped load dialog replace the plan's hand-rolled validation (M6); `GetModelContextLimit`'s LM Studio implementation returns the listed `maxContextLength` instead of throwing, since the value is already in hand.

**Unchanged:** M1-M5, M7-M10; the three-stage delivery; storage design (per-server JSON map in prefs); the Phase 0 smoke check; all accepted risks.
