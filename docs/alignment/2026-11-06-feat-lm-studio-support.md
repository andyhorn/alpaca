---
title: "feat: Alpaca - LM Studio Backend Support (Phase 4)"
type: feat
date: 2026-11-06
status: in-progress
---

# Alpaca - LM Studio Backend Support (Phase 4)

**Brainstorm:** [LM Studio Backend Support](../brainstorm/2026-11-06-lm-studio-support-brainstorm-doc.md)
**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)
**Runs before:** [Per-Model Context Window Setting](./2026-11-06-feat-model-context.md), which is revised after Stage 3.
**Branch:** `feat/lm-studio-support`
**Wire captures:** [`fixtures/lm-studio/`](./fixtures/lm-studio/), recorded from a real server on 2026-11-06.

## Handoff (2026-11-06)

**Where it stands:** Stages 0, 1 and 2 are committed on `feat/lm-studio-support`, and `./scripts/verify.sh` passes there. Graded scores: Stage 0 was 97, Stage 1 was 92, and Stage 2 was 96. The manual chat pass and manual web pass have not been run, so real server behaviour is unconfirmed. Stages 3 and 4 are not started.

**Next step:** you run the two manual passes (they are the last verify lines in Success Criteria, plus Stage 2's Exit). Fix what they turn up, then start Stage 3. Stage 3 starts only after the passes are reported.

**What to watch in the passes:** pick the model that is already loaded, because an unloaded one can evict it. The `web_fetch` round is the first live test of `tool_call_id` and of string `content` on assistant tool turns, so suspect those first if it returns a 400.

**Rules for any session or worker on this plan:**
- Nothing contacts `bigmac.local`, a LAN host or a local model port without the user's approval, read only requests included. Unknown wire behaviour is a stop and report. A builder broke this in Stage 1 (see Spike Results).
- There is no git remote, so everything is a commit on this branch. The PR Map and the `/create-pr` step do not apply.
- Stage with explicit paths. `.claude/` holds live nested worktrees, so never use `git add -A`. In zsh, pass file lists through `xargs`.
- Direct `flutter test` is blocked by a hook. Use `./scripts/verify.sh` or the very_good_cli `test` tool. Builders cannot run `dart format`, so the main session formats only the files it changed.
- The full VERIFICATION COMMAND names Stage 3 and 4 test files, so it fails until those exist.

**Open decisions:** FFCA Rule 2 (the written rule bans shared packages depending on shared packages, the validator allows it, and both clients depend on `shared/utils`). The user left this open, and Stage 3 adds no such dependency. Open Questions 8 to 11 below are also still unanswered.

**Stage 3 must pick up:** take context from the re-list, not the load response. Abort a timed out `loadModel`, and close transient `LmStudioClient` instances. Set `canManageLoad` to true on `LmStudioModelRepository`. Confirm a successful load with `context_length`. After Stage 3, revise the model context plan as Documentation says.

**Deferred review items (the report was deleted, so they are listed here):** move the `httpClient` test seam out of `AppDependencies.create`; share the tool call mapping and the two LM Studio model mappers, which also differ in method name; simplify `_streamChat`; replace the two note flags in `ChatBloc` with one value; drop the no host rule in `stripV1Suffix`; split `lm_studio_client_test.dart`; drop the Flutter dependency from `utils` and `lm_studio_client`.

**Noticed, not changed:** the root lint include does not resolve in `ollama_client`, `utils` or `chat_data`, so no lint rules run there. `ui_kit` is not in `verify.sh`. The FFCA audit found 9 existing items, such as unused `ui_kit` and `utils` in the app, and use cases named `call`. The design doc still describes Ollama only, and Documentation updates it after the last shipped stage.

---

## Success Criteria

```success-criteria
GOAL: A user can add an LM Studio server to Alpaca, chat with its models, see which models are loaded, and load or unload them at a chosen context length, while existing Ollama profiles keep working unchanged.

SUCCESS CRITERIA:
- [Stage 0] A stored profile with no backendType reads as ollama, with no prompt | verify: cd features/servers/servers_domain && flutter test test/backend_type_test.dart
- [Stage 0] Presentation lib code no longer imports ollama_client; it stays a dev_dependency for tests | verify: ! grep -rq "package:ollama_client" features/chat/chat_presentation/lib features/models/models_presentation/lib features/servers/servers_presentation/lib
- [Stage 0] An Ollama profile pointed at a server that answers 200 with an error body fails with a readable result, not a TypeError | verify: cd shared/ollama_client && flutter test test/get_version_malformed_test.dart
- [Stage 1] The SSE parser handles every recorded capture: reasoning, usage chunk with empty choices, fragmented tool calls, and event: error after a 200 | verify: cd shared/lm_studio_client && flutter test test/sse_parser_test.dart test/lm_studio_client_test.dart
- [Stage 1] listModels drops embedding models and lists loaded models first, and every request asks the token provider, so a token edit applies on the next call | verify: cd shared/lm_studio_client && flutter test test/lm_studio_client_test.dart
- [Stage 2] Tool arguments go out as strings with tool_call_id on every tool round, and a blank system prompt adds no message | verify: cd features/chat/chat_domain && flutter test test/send_message_tool_ids_test.dart && cd ../chat_data && flutter test test/lm_studio_chat_backend_test.dart
- [Stage 2] A response served by a different model than requested sets the fallback note | verify: cd features/chat/chat_presentation && flutter test test/chat/bloc/chat_bloc_served_by_test.dart
- [Stage 2] Pull and delete are hidden when the repository reports they are unsupported | verify: cd features/models/models_presentation && flutter test test/models/views/model_capabilities_test.dart
- [Stage 2] The LM Studio connection test calls GET /api/v1/models and reports latency with no version, and each backend type builds the right repositories | verify: cd features/servers/servers_data && flutter test test/lm_studio_connection_test.dart && cd ../../../apps/alpaca_app && flutter test test/backend_selection_test.dart
- [Stage 3] A context change unloads before it loads and stops if the unload fails, and the bloc keeps a retry path after a failed load | verify: cd features/models/models_domain && flutter test test/change_model_context_test.dart && cd ../models_presentation && flutter test test/models/bloc/models_load_test.dart
- [Stage 4] The token never appears in the profile JSON, a new profile's token is stored under its minted id, Ollama profiles never read the store, a failed read counts as no token, and deleting a server deletes its token | verify: cd features/servers/servers_data && flutter test test/server_token_test.dart
- [Every stage] The whole workspace analyzes and tests clean | verify: ./scripts/verify.sh
- LM Studio chat works end to end, including one tool round | verify: manual 1. Add http://bigmac.local:1234 as LM Studio. 2. Test shows reachable. 3. Chat with the loaded model and see thinking and answer stream. 4. Ask for a web_fetch and see the follow-up answer. 5. Switch back to an Ollama profile and chat.
- Load and unload work against a real server | verify: manual (needs the user's approval, it changes server state) 1. Load a small model at a chosen context. 2. Confirm the card shows it. 3. Change the context and confirm one instance remains. 4. Leave it idle for a few hours, refresh, and record whether it stayed loaded at that context. 5. Unload.
- Web reaches LM Studio with CORS on and explains itself with CORS off | verify: manual (needs the user to toggle Enable CORS) 1. flutter run -d chrome with CORS off, Test shows the Enable CORS hint. 2. Turn CORS on, Test passes, chat streams.
- Token auth works against a real server | verify: manual (needs the user to turn on Require Authentication) 1. Test with no token and record the result. 2. Test with a wrong token. 3. Save a right token and chat. 4. Confirm chat without rebuilding by hand after a token edit.

NON-GOALS:
- Model download on LM Studio
- LM Studio subnet discovery
- A Stop button in chat
- Renaming the ollama_* SharedPreferences keys
- Renaming OllamaModel
- A common LlmClient interface
- Moving chat to native /api/v1/chat

VERIFICATION COMMAND: ./scripts/verify.sh && ! grep -rq "package:ollama_client" features/chat/chat_presentation/lib features/models/models_presentation/lib features/servers/servers_presentation/lib && (cd features/servers/servers_domain && flutter test test/backend_type_test.dart) && (cd shared/ollama_client && flutter test test/get_version_malformed_test.dart) && (cd shared/lm_studio_client && flutter test test/sse_parser_test.dart test/lm_studio_client_test.dart) && (cd features/chat/chat_domain && flutter test test/send_message_tool_ids_test.dart) && (cd features/chat/chat_data && flutter test test/lm_studio_chat_backend_test.dart) && (cd features/chat/chat_presentation && flutter test test/chat/bloc/chat_bloc_served_by_test.dart) && (cd features/servers/servers_data && flutter test test/lm_studio_connection_test.dart) && (cd apps/alpaca_app && flutter test test/backend_selection_test.dart) && (cd features/models/models_domain && flutter test test/change_model_context_test.dart) && (cd features/models/models_presentation && flutter test test/models/views/model_capabilities_test.dart test/models/bloc/models_load_test.dart) && (cd features/servers/servers_data && flutter test test/server_token_test.dart)
```

Every test file named above is new, so its command fails until that stage lands. Each stage is done when its own criteria and `./scripts/verify.sh` pass; the full command passes only after Stage 4. If Stage 4 is skipped, drop the last clause.

Agent sessions have a hook that blocks direct package test commands in Bash. There, run the per-package checks through the very_good_cli `test` tool. `./scripts/verify.sh` is allowed.

---

## Overview

Each server profile gets a `backendType`. Stored profiles read as `ollama`. On LM Studio, chat uses the OpenAI-compatible `POST /v1/chat/completions`, and listing, load and unload use the native `/api/v1` API. The UI hides what the backend cannot do. It reads capabilities and labels and contains no backend `switch`; the server dialog's selector only sets the type on a new profile.

**Why load/unload is in the first release:** a just-in-time load used a context of 8,192 on a model with a maximum of 262,144. Chat alone would leave the context problem that motivated this work.

---

## Spike Results (verified 2026-11-06 against LM Studio on `bigmac.local:1234`)

Everything here was observed live unless marked otherwise. The docs do not cover most of it.

| Topic | Observed | Consequence |
|-------|----------|-------------|
| Wrong model | An unknown id or an embedding id on `/v1/chat/completions` returns 200 from whichever model is loaded. With nothing loaded: 400 `No models loaded...` | Filter embeddings, list loaded models first, warn on mismatch (L5) |
| JIT | A valid unloaded LLM loaded in 14.2 s at context 8,192 and **evicted** the loaded model | Long first-chunk deadline; loading is not free |
| Second load | Loading a key again creates a second instance, `<key>:2` | A context change is unload, then load (L8) |
| Tool arguments | Strings work. Objects return 400 with a misleading `Invalid 'content'` message | `_argumentsForWire` stays Ollama-only (L6) |
| Tool streaming | First delta has `id` and `name`; later ones carry only `arguments` fragments, keyed by `index` | Assemble in the client (L4) |
| `tool_call_id` | Worked with and without it | Send it anyway; it is the OpenAI contract |
| Thinking | `delta.reasoning_content`, separate from `delta.content` | Maps to `ChatUpdate.thinking` |
| Streamed errors | HTTP 200, then `event: error` with `data: {"error":{"message":...}}` | The parser must read `event:` lines |
| Error bodies | `{"error":"text"}`, `{"error":{"message","type",...}}`, and the SSE form above | Accept all three |
| Context overflow | 400 or `event: error`: `The number of tokens to keep from the initial prompt is greater than the context length...` | The server's text is actionable; show it |
| Version | No version or health endpoint. `/api/version` returns **200** with `{"error":...}` | Use `GET /api/v1/models` as the connection test (L7) |
| CORS | `OPTIONS` returned 400 with no `Access-Control-*` headers | Web needs "Enable CORS" on, and the app must say so (L9) |
| Missing features | `DELETE` on a model path is a routing 404, and no delete appears in the docs read | `canDelete` is false |

**Load and unload request fields:** `POST /api/v1/models/load` takes `model`, and `POST /api/v1/models/unload` takes `instance_id`. Both were observed from error responses to three probes with made-up ids, sent to the test server during Stage 1 without the user's approval. The LM Studio REST docs (`/docs/developer/rest/load`, `/rest/unload`) list the same fields plus an optional `context_length` on load; a successful load with it is UNCONFIRMED until Stage 3's manual pass. Per those docs `load_config` is returned only when the request sets `echo_load_config`, which the client does not send, so Stage 3 takes the context from the re-list and not from the load response.

**From the docs, not exercised live:** auth is off by default and uses `Authorization: Bearer`; download status is polled by job id. Download is out of scope here.

**UNCONFIRMED:** the status and body of a rejected token, and whether auth covers `/v1`; CORS behaviour with the setting on; whether a client disconnect stops generation; whether a stream sends anything during a cold load, and how long the first chunk takes (14.2 s was measured on a non-stream request; a streamed JIT capture succeeded, but its timing was not recorded); which instance serves a chat when two exist; whether unloading during a stream fails it; whether an explicit load evicts another model; why an explicitly loaded instance with no idle timeout was later found unloaded on the test server (cause unknown; nothing in this work unloaded it); whether an in-progress load appears in `loaded_instances`; behaviour with JIT off; whether `/models/load` accepts `parallel` (not in the docs read, so this plan does not send it).

---

## Bugs This Work Fixes Along the Way

- `getVersion` on a server that answers 200 without a version throws `TypeError` (reproduced by running the current client against the real server: `_TypeError: type 'Null' is not a subtype of type 'String' in type cast`). `testConnection` catches only `OllamaException`, so it escapes.
- `selected_model` is one key shared by all servers (`chat_repository_impl.dart`).

---

## Architecture Decisions

- **L1 - `BackendType` on the profile.** Enum `ollama | lmStudio` in `servers_domain`, JSON default `ollama`. The enum carries `label`, `defaultUrl` (`http://localhost:11434`, `http://localhost:1234`) and `usesAuthToken`, so server widgets read data and do not switch on the type. The type is **locked after creation**: the edit dialog shows it read-only. To change it, add a new server.
- **L2 - Choose implementations in `AppDependencies.create`.** A `switch` on `active.backendType` builds the chat and model repositories. `chat_data` and `models_data` do not depend on `servers_domain` (checked in their pubspecs), and none needs to. This answers the brainstorm's open question and follows the system prompt wiring.
- **L3 - Neutral errors.** `BackendException`, `BackendNetworkException` and `BackendApiException` live in `shared/utils` as `abstract interface class` types, the repo convention, because other libraries implement them. `OllamaException` subtypes and the new LM Studio ones implement them, and each client keeps writing user-readable messages. `BackendNetworkException` also carries `guidance`, the fixed advice shown to the user, so `describeBackendError` returns `guidance` for network errors and existing Ollama copy is unchanged. `describeBackendError` replaces `describe_ollama_error.dart`, the duplicate `ModelsBloc._describe`, and `ServersBloc._describe`, which falls through to raw text the same way. Presentation `lib/` then imports `utils` only. In the chat and models presentation packages, `ollama_client` moves to `dev_dependencies`, because `chat_bloc_test.dart`, `models_bloc_test.dart` and `models_view_test.dart` use it. This stays in scope because without it LM Studio errors reach the user as raw `toString()` text.
- **L4 - `shared/lm_studio_client`.** A concrete `LmStudioClient(baseUrl, {tokenProvider, unreachableHint, client, requestTimeout, longTimeout})` with `listModels`, `loadModel`, `unloadModel` and `chat`. `tokenProvider` is `Future<String?> Function()?`, called per request, so a token edit applies on the next call with no client rebuild. `SseParser` is a separate class. `chat` emits assembled tool calls when `finish_reason` arrives, so callers never see fragments. Cancelling closes the HTTP request, using `AbortableRequest` as `OllamaClient` does. Timeouts: 15 s one-shot, and one 5-minute `longTimeout` for load and first chunk, because a non-stream cold load took 14.2 s for 8.5 GB and bigger models will take longer.
- **L5 - Guard against the wrong model.** Three layers: `LmStudioClient.listModels` drops `type != llm`, so chat, the models screen and `listModelNames` all exclude embeddings; it also sorts loaded models first, so the existing `models.first` fallback does not evict a loaded model; and `ChatUpdate` gains `servedBy`, set on content and thinking updates because `SendMessage` passes those through and drops `complete`. `LmStudioChatBackend` strips any `:n` instance suffix first, so `ChatBloc` needs no backend knowledge: it uses plain equality with the requested model and shows a mismatch through `modelFallbackNote` with its own copy, because "no longer available" is wrong for a mismatch. It warns and does not block. The selected model key becomes per-URL (`selected_model:<baseUrl>`). A URL with no value reads the old `selected_model` key, which is never written or deleted again; `_resolveSelection` already rejects a name the server does not list.
- **L6 - `ChatBackend` inside `chat_data`.** A small interface with `listModels` and `sendMessage`, implemented by `OllamaChatBackend` and `LmStudioChatBackend`, under `data_sources/`. `chat_data` exports both so `AppDependencies` can build them. `ChatRepositoryImpl` keeps sessions and selection and delegates the rest. It takes one required `backend:` parameter, replacing `client:`, so there is a single injection path. The 24 test constructors move to `OllamaChatBackend(fakeClient)` in PR 3a. This is one feature's seam, not the common client interface the brainstorm rejected. The Ollama code moves unchanged. The LM Studio backend sends string arguments and `tool_call_id` taken from `Message.toolResults`. **`SendMessage` must set `toolResults` on the tool turns it builds** (`send_message.dart:130`), because today only `ChatBloc` sets them, so a live tool round has no id. Ollama output is unchanged, because its mapper ignores the field.
- **L7 - Connection test.** `testConnection({url, backendType})` in Stage 2, extended by L10. The change reaches `TestServerConnection`, `ServersBloc._runTest`, `ServersView.testConnection` and the dialog's `onTest`. For LM Studio it calls `GET /api/v1/models`. `ConnectionTest.version` becomes optional, and the UI shows `LM Studio · 12 ms`. A pass never claims the token is valid, because an auth-off server accepts anything. **Client construction:** `ServerRepositoryImpl` keeps `OllamaClientFactory`, which stays named as it is under L11, and gains an injectable `LmStudioClientFactory` (`url`, `tokenProvider`) plus an `unreachableHint` constructor parameter, which `AppDependencies.create` supplies on web. That is how the connection test shows the CORS hint. `servers_data`, `chat_data`, `models_data` and `apps/alpaca_app` all gain `lm_studio_client`. `OllamaClient.getVersion` turns a 200 without a usable version, including a non-JSON or non-map body, into `OllamaApiException`, with copy saying the server did not answer like Ollama and may be LM Studio. `listModelNames` also switches on type. Discovery and `testServerReachability` stay Ollama-only.
- **L8 - Capabilities and loading.** `ModelCapabilities {canPull, canDelete, canManageLoad}` is a getter on `ModelRepository`, implemented in each data class. Methods a backend does not support throw `UnsupportedError`, because capabilities make them unreachable: `pullModel` and `deleteModel` on LM Studio, `loadModel` and `unloadModel` on Ollama. `models_domain` gains `ModelInstance {id, contextLength}`, annotated `@JsonSerializable` because `OllamaModel` is. Its `OllamaModel` gains `instances` (defaulting to empty when the key is missing) and a nullable `maxContextLength`, using `Patch` in `copyWith`. New repository methods: `loadModel(name, contextLength)` and `unloadModel(instanceId)`. A `ChangeModelContext` use case calls them in order and stops if the unload fails. `ModelsScreen` passes `repository.capabilities` to `ModelsBloc`, which seeds `ModelsState.capabilities`, and `ModelsView` reads state. The bloc re-lists before and after every action and holds a per-model busy state, which reduces the risk of retrying a timed-out load into `key:2` but does not rule it out. External instances such as `key:2` get their own row and an Unload action.
- **L9 - Web hint.** `AppDependencies` passes `unreachableHint` on web only. The client appends "Turn on Enable CORS in LM Studio, then check the address." to both `message` and `guidance`, so the connection test, chat and models screen all show it.
- **L10 - Token.**
  - **Storage:** `ServerTokenStore` lives in `servers_data/lib/src/data_sources/`, implemented with `flutter_secure_storage` (11.2.0 on pub.dev, lists web support) and keyed by profile id. Nothing in the domain uses it. The token is never in the profile JSON.
  - **Reading:** the store is read per request through `tokenProvider`, and only when `backendType.usesAuthToken` is true, so Ollama profiles never touch it. `AppDependencies.create` and `ServerRepositoryImpl` pass a closure over the store and profile id. `AppDependencies.create` itself reads nothing, so token storage cannot stop the app from starting, and `ServersScreen._activeProfile` does not change. `listModelNames` uses the same closure.
  - **Connection test:** `testConnection` gains optional `serverId` and `token`. A typed token wins, otherwise the stored token for `serverId` is used, so the card Test (`ServerTestRequested`) and the edit dialog with a blank field both test what chat will use. If the dialog's URL differs from the saved one, the stored token is not sent: only a typed token goes to a host the user has not saved, and the dialog says so. Saving the new URL keeps the stored token.
  - **A failed read counts as no token.** An auth-off server keeps working even where secure storage is unavailable, and an auth-on server reports its own rejection.
  - **Writing:** `addServer` gains `backendType`, defaulting to `ollama` so the discovery callers stay unchanged, and an optional `String? token`. It mints the id, writes the token under it, then persists the profile, so a failed write stores nothing. `updateServer(profile, {Patch<String?> token = const Unchanged()})` uses the `patch` package: `Unchanged` keeps the token, `Value` replaces it, `Clear` removes it. `servers_data` adds `patch`. Existing `updateServer` callers, such as system prompt saves, keep the default.
  - **Deleting:** `deleteServer` removes the profile first, then the token, on every path including the last-profile re-seed. A failed token delete does not fail the server delete.
  - **Events:** `ServerSubmitted` splits into `ServerAddSubmitted` (name, URL, `backendType`, optional token) and `ServerEditSubmitted` (id, name, URL, token `Patch`), with one handler each. `AddServer` takes `String? token`, and `UpdateServer` carries the `Patch`.
  - **Dialog:** the field is obscured; a saved token is never shown; blank keeps it; Remove clears it. On web the dialog says the token stays in this browser. A failed write shows an error and leaves the previous token.
  - **Prerequisites:** Android `minSdk` of at least 23 (the app uses `flutter.minSdkVersion`; the value is unconfirmed) and web served from HTTPS or localhost, the package's web support being experimental. On iOS, whether the app needs an entitlement is UNCONFIRMED: it has no entitlements file, and the README is ambiguous: its `keychain-access-groups` steps name `ios/Runner` entitlements files, but the text around them says macOS runner, and its provisioning note is under macOS. Stage 4 checks this with a save, restart and read on a real iOS build.
- **L11 - No renames.** The `ollama_*` keys stay, because renaming stored keys adds migration risk and no user value. `OllamaModel` also stays for now: `modifiedAt` and `digest` become nullable in `chat_domain` and `models_domain`, because LM Studio has neither. Both `OllamaModel.copyWith` methods move those fields to `Patch`, per `AGENTS.md`, and `ModelCard` drops "updated" when there is no date. A rename is a separate mechanical change whenever wanted.

---

## Implementation Phases

Each stage ends green on `./scripts/verify.sh` and can ship alone. Run `grade-loop` once per stage.

### Stage 0: Neutral foundation (no new features; one bug fix)
1. `shared/utils`: `BackendException` types, `describeBackendError`, tests. Add `utils` to `ollama_client`, `chat_presentation`, `models_presentation`, `servers_presentation` and `servers_data`.
2. `ollama_client`: exceptions implement the neutral types; the `getVersion` fix.
3. Replace `describeOllamaError`, `ModelsBloc._describe` and `ServersBloc._describe`. Move `ollama_client` to `dev_dependencies` in the chat and models presentation pubspecs. `servers_presentation` has no such dependency.
4. Make `modifiedAt` and `digest` nullable on both `OllamaModel` classes, with `Patch` in `copyWith`, run codegen, update `ModelCard`, mappers and tests, including existing `copyWith` tests. Delete `ModelMapper.toApiModel` in `chat_data` and its tests: nothing in `lib/` calls it, and the DTO requires both fields.
5. `BackendType` on `ServerProfile`, codegen, migration test on stored JSON.
6. Neutralize copy: `server_edit_dialog.dart`, `server_card.dart`, `server_delete_confirmation.dart`, `servers_view.dart`, `chat_view.dart`, `home_view.dart`.

**Exit:** verify passes, and existing Ollama tests change only for the moved error helper, the nullable fields, the `getVersion` fix, neutralized copy, and removing the `toApiModel` tests.

### Stage 1: `shared/lm_studio_client`
1. Scaffold the package with the same pubspec shape as `ollama_client` and add it to `scripts/verify.sh`, which has a hardcoded list, and to the root `pubspec.yaml` `dependency_overrides`, which lists every package. Copy `docs/alignment/fixtures/lm-studio/` into `test/fixtures/`.
2. DTOs from `native_models.json`. `explicit_to_json: true`.
3. `SseParser`, driven by the captures, plus chunks split across reads and CRLF.
4. `LmStudioClient`: three error shapes, bearer header when a token is set, cancel, timeouts. `loadModel` and `unloadModel` are tested against the `load_*`, `unload_*` and `no_models_loaded` fixtures.

**Exit:** verify passes. Nothing in the app uses the package yet.

### Stage 2: Chat, listing and connection
1. `chat_domain`: set `toolResults` in `SendMessage`. `chat_data`: `ChatBackend`, move the Ollama path, add `LmStudioChatBackend` and its mappers, per-URL selected model.
2. `chat_domain`, `chat_presentation`: `ChatUpdate.servedBy`, fallback note.  Sent system prompts follow the existing rule: a leading `system` message, none when blank.
3. `models_data`: `LmStudioModelRepository` (list only), tested in `lm_studio_model_listing_test.dart`, so the Stage 3 test file stays new. `ModelCapabilities`. `ModelsView` gates the pull bar, delete and empty copy.
4. `servers_data`, `servers_domain`: `testConnection` signature, `listModelNames`, `addServer(backendType)`, `ConnectionTest`.
5. `ServerEditDialog`, `ServersBloc`: split `ServerSubmitted` into `ServerAddSubmitted` and `ServerEditSubmitted` (L10). Backend selector, read-only on edit. Switching type replaces the URL only when it is empty or the other backend's default. Strip a pasted `/v1` with a pure function in `servers_domain`'s `server_url.dart`.
6. `AppDependencies`: the `switch` (L2), web hint (L9). Replace the public `ollamaClient` field, which nothing outside the class reads; `app_test.dart:238` passes it to the constructor and changes with it.

**Exit:** verify passes, then the manual chat pass and the manual web pass.

### Stage 3: Load, unload and context
1. `models_domain`: `ModelInstance`, repository methods, `ChangeModelContext` and the other use cases. Update every fake (below).
2. `models_data`: implementation.
3. `models_presentation`: bloc events, busy state, a `ModelLoadDialog` widget capped at `maxContextLength`, instance rows showing "Loaded · 8,192 of 262,144".

**Exit:** verify passes, then the manual load pass with the user's approval.

### Stage 4: Token
1. `ServerTokenStore`, `flutter_secure_storage`, Android `minSdk` check, iOS setup check (L10). Stage 4 is independent: skipping it leaves a working app for servers with auth off, which is the default.
2. Dialog field, the token on `ServerAddSubmitted` and `ServerEditSubmitted`, `AddServer`, `UpdateServer`, and the store closures in `testConnection` and `listModelNames` (L10).
3. `AppDependencies` passes the store closure to the client. A rejected token shows "LM Studio rejected the token", once the real status is known.

**Exit:** verify passes, then the manual auth pass, with the user turning on Require Authentication.

---

## Implementers and Fakes to Update

Interface changes land with their fakes in the same phase:

- `ChatRepository` and `ChatUpdate`: `chat_repository_impl.dart`, `chat_presentation/test/support/fake_chat_repository.dart`, `chat_domain/test/use_cases_test.dart`, `chat_domain/test/send_message_tools_test.dart`, `apps/alpaca_app/test/app_test.dart`.
- `ModelRepository`: `model_repository_impl.dart`, `models_presentation/test/support/fake_model_repository.dart`, `models_domain/test/use_cases_test.dart`, `models_data/test/model_repository_impl_test.dart`, `apps/alpaca_app/test/app_test.dart`.
- `ServerRepository`: `server_repository_impl.dart`, `servers_data/test/support/fake_server_repository.dart`, `servers_presentation/test/support/fake_server_repository.dart`, `servers_domain/test/use_cases_test.dart`, `apps/alpaca_app/test/app_test.dart`, `apps/alpaca_app/test/system_prompt_resolver_test.dart`.

---

## Accepted Behaviour

- **Overflow retry:** a failed turn stays in history and replays. Loading the model with more context and resending is the fix, and the server's message says so. No new navigation is added.
- **Sessions stay scoped by URL.** A port change hides old chats, as it does today.
- **Choosing an unloaded model in chat uses JIT,** at the server's default context, and may evict another model. To pick the context, load it from the models screen first.
- **Cold loads show the existing spinner.** Chat has no signal that a model is unloaded, and no new one is added.
- **No Stop button.** Leaving the screen is the only cancel, as with Ollama.
- **An instance unloaded mid-stream:** the behaviour is UNCONFIRMED. If the server ends the stream with an error, it uses the normal chat error path; no special handling is planned.
- **A loaded model can go away.** JIT instances unload after an idle period, 60 minutes by default per the docs. An explicitly loaded instance with no timeout was also found unloaded on the test server, for an unknown reason. So a chosen context is not guaranteed to last. The models screen shows the true state after each re-list, and the next chat may JIT load at the default context. Stage 3's manual pass checks this.

---

## Risks

| Risk | Mitigation |
|------|------------|
| Stage 0 collides with other work | It runs alone, before anything parallel |
| Wrong model answers silently | L5, three layers |
| Cold load outlasts the deadline | 5 minutes; 14.2 s was measured for 8.5 GB, larger models UNCONFIRMED |
| Failure between unload and load leaves the model unloaded | Re-list, show the error, keep Load available with the same value |
| `shared/utils` gains a dependent shared package | Run `ffca-audit` after Stage 0 |
| Secure storage fails on web, or needs iOS setup we have not confirmed | L10 prerequisites; save, restart and read on a real iOS build; an HTTPS page also cannot reach a plain-HTTP server (mixed content), so web auth needs a localhost or HTTPS setup |
| Native API changes across LM Studio versions | DTO fields optional except `key` and `type`; server version not recorded in spikes |
| Rejected-token shape unknown | Treat 401 and 403 as rejection; confirm in Stage 4 |

---

## Testing

- **`lm_studio_client`:** fixtures for parser and DTOs; embedding filter and loaded-first order; provider called per request; three error shapes; header present and absent; cancel closes the request; a failure after a 200.
- **`chat_data`:** a `key:2` instance id is normalized in `servedBy`; leading system message, none when blank; string arguments, `tool_call_id`, `reasoning_content` to thinking, selected model isolation by URL, and the old key fallback.
- **`chat_domain`:** `SendMessage` sets `toolResults` on tool turns and passes `servedBy` through on the tool path.
- **`chat_presentation`:** a `servedBy` mismatch sets the note.
- **`servers_domain`:** stored JSON with no `backendType` reads as `ollama`.
- **`servers_data`:** connection test per type; `getVersion` failure is readable; token excluded from JSON; delete removes the token; a test with only `serverId` and `listModelNames` both send the stored token; a new profile's token is under its minted id; `Clear` removes the token; a failed write leaves the previous one; a failed read sends no token; Ollama profiles never read the store; a changed URL with a blank field sends no token; a failed token delete still removes the profile, including on the re-seed path.
- **`servers_presentation`:** add and edit events each reach the right use case.
- **`models_domain`:** `ChangeModelContext` unloads before loading and does not load after a failed unload.
- **`models_data`:** capabilities per repository, and unsupported methods throw `UnsupportedError`. Stage 2 uses `lm_studio_model_listing_test.dart`.
- **`models_presentation`:** capability gates; load, unload and change; failure mid-change; no duplicate action while busy; unknown maximum still allows input.
- **`apps/alpaca_app`:** each backend type builds the right repositories.

---

## Documentation

After the last shipped stage: update `AGENTS.md` (feature table, `shared/lm_studio_client`, endpoint list, HTTP rules, verify list, and the System prompts paragraph, which names `ChatRepositoryImpl.sendMessage`) and the design doc. After Stage 3: revise the model-context plan: `num_ctx` stays Ollama-only, and LM Studio context is the load-time setting built here. Discovery and download get a follow-up plan.

---

## PR Map

Six PRs, one plan. `./scripts/verify.sh` must pass on each.

| PR | Content | Base | Owns |
|----|---------|------|------|
| 1 | Stage 0 | `main` | Stage 0 criteria |
| 2 | Stage 1 | PR 1, because L3, L4 and L9 use the neutral types | Stage 1 criteria |
| 3a | Stage 2 items 1-2: chat backend, plus `app_dependencies.dart` passing `OllamaChatBackend(client)` so the required `backend:` compiles | PR 2 | Tool ids, `servedBy` |
| 3b | Stage 2 items 3-6: models, servers, wiring | PR 3a | Capabilities; manual chat and web passes |
| 4 | Stage 3 | PR 3b | Stage 3 criterion; manual load pass |
| 5 | Stage 4 | PR 4 | Stage 4 criteria; manual auth pass |

All six stack, each in its own isolated worktree, on branches named `feat/lm-studio-pr-<n>`. PR 1 targets `main`. `feat/lm-studio-support` carries this plan and its fixtures, so commit it and merge it to `main` before PR 1 branches. PR 3a is the first with LM Studio chat code, but nothing reaches it until PR 3b switches it on. PR 5 depends on PR 3b in code and stacks on PR 4 only because both change shared fakes.

---

## Open Review Advisories

The plan passed review with no blocking items. The builder should handle these, and item 1 first in Stage 4:

1. Enforce "a failed read counts as no token" inside `ServerTokenStore.read`, and export the store from `servers_data.dart`, because `AppDependencies` builds its own closure for chat. A catch only in `ServerRepositoryImpl` would let a failed read throw on the chat path.
2. `LmStudioClient` must treat a 200 one-shot body that carries `error`, or lacks the expected shape, as `BackendApiException`. The spike saw 200 with `{"error":...}` on unknown `/api/...` routes. Add a client test.
3. Add the iOS save, restart and read step to Stage 4's Exit.
4. Stage 3.2 has no named test for `LmStudioModelRepository` load and unload mapping, and the "stays new" note in Stage 2.3 is out of date. Name one test.
5. Add the `getVersion` output to the bugs section, because `.planning/` is gitignored: `_TypeError: type 'Null' is not a subtype of type 'String' in type cast`.
6. PR 3b also owns the Stage 2 connection and backend selection criterion.
7. `sse_content.txt` is a complete stream, but its reasoning deltas are trimmed to two.
8. Add tests for the `/v1` strip function and the URL swap rule.
9. Bearer tokens travel over plain HTTP on a LAN address such as `http://bigmac.local:1234`. Record this as a known trade-off.

---

## Open Questions

These defaults are in the plan. Say so if you want any changed.

1. **Lock the backend type after creation?** Yes (L1).
2. **Wrong model served: warn or block?** Warn (L5).
3. **Unloaded model in chat: JIT or pre-load?** JIT.
4. **Instances created outside Alpaca: manageable?** Yes, Unload is shown.
5. **Stop button?** Out of scope.
6. **Sessions keyed by URL or profile id?** URL, unchanged.
7. **Keep `shared/utils` for the error types, or add a small package?** `utils`, unless `ffca-audit` objects. Both packages already depend on Flutter, so this adds no new violation of the "no Flutter in data layers" rule, which `ollama_client` already breaks. L10's secure storage plugin in `servers_data` is the same kind of exception as its existing `shared_preferences`.
8. **Does this solve setup pain?** Unresolved. Alpaca only connects, so LM Studio still has to be installed on a machine. The test server runs the desktop app with Serve on Local Network on, which you confirmed, and that works for remote use. Per the docs, headless use needs the separate `llmster` daemon (`lms daemon up`, `lms server start`), which this plan neither requires nor documents in the app. Tell me if you want setup help in scope.
9. **Keep Stage 4 now?** Kept as you chose. It has the least immediate payoff because auth is off on your server, and it needs a settings change plus a real iOS check.
10. **Is web a target you use with LM Studio?** If not, the CORS hint and manual pass can go.
11. **Time budget?** Unknown. It decides whether Stage 3's context change or Stage 4 slips first.

---

## Technical Review Changes (2026-11-06)

**Decided with the user:** `tokenProvider` read per request, replacing `tokenUpdatedAt`, the bloc re-list and the startup read; a failed read counts as no token; a required `backend:` parameter; split add and edit events; no stored token sent to an unsaved URL; `servedBy`, the old `selected_model` fallback and the URL swap rule stay.

**Applied:** `ServerTokenStore` in `servers_data`; `:n` normalized in the backend; a JSON-annotated `ModelInstance`; capabilities through bloc state; a `ChangeModelContext` use case; `abstract interface class` for neutral types; one long timeout; the `/v1` helper in `server_url.dart`; a complete `sse_content.txt` capture; the PR map.

**Rejected:** dropping the per-test clauses from the verification command, because `verify.sh` passes while the named files do not exist; moving `describeBackendError` to `ui_kit`, which would add three dependencies for no behaviour.

---

## Build Notes (2026-11-06, Stages 0-2)

**Delivery:** there is no git remote, so all stages are commits on `feat/lm-studio-support`, not the six stacked PRs in the PR Map.

**Deviations:** `LmStudioClientFactory` is `(Uri, {String? unreachableHint})`. Stage 4 adds `tokenProvider`. The dialog strips a pasted `/v1` for both backends, so the widget has no backend check.

**Added behaviour:** a chat stream that closes with no `finish_reason` and no `[DONE]` fails with "ended early", and a 200 stream with no events fails as an unexpected shape. Tool calls that never reach a `finish_reason` are dropped. A served-by note is set once per send and clears on the next submit and on model selection; the restore note is unchanged. A 404 on `GET /api/v1/models`, which is also the connection test, reports that the server did not answer like LM Studio, in place of the server's error text.

**Tidy-ups:** `SseParser` is no longer exported from the `lm_studio_client` barrel, and that package uses `flutter_lints` in place of `very_good_analysis`.

**Known limitation:** the served-by and restore notes share `modelFallbackNote`, so a mismatch replaces a visible restore note, and the next submit clears it.

**Deferred to Stage 3:** aborting a timed-out `loadModel`, because a late finish raises the `key:2` risk; closing transient `LmStudioClient` instances. Both are done in Stage 3.

---

## Build Notes (2026-11-06, Stage 3)

**Delivery:** three commits on `feat/lm-studio-support`: the client abort and `close()`, closing transient clients in `ServerRepositoryImpl`, and the models domain, data and presentation work. Graded 62, then 86 with the gate failing on the then-unrun live pass.

**Live load pass (user approved, 2026-11-06, `bigmac.local:1234`, nothing was loaded beforehand):** `loadModel('qwen/qwen3.5-9b', 8192)` returned an instance at 8,192 and the re-list agreed. A context change to 16,384 left one instance at 16,384. Unload left none. This confirms that `context_length` on load is honoured. Not run: the idle check (step 4).

**Deviations:** `loadModel` returns `ModelInstance`, with the context from the re-list, and `ModelInstance.contextLength` is nullable. Stage 3's bloc tests are in `models_bloc_test.dart` ("load management"), not `models_load_test.dart`, so the Success Criteria command names a file that does not exist. `LoadModelResponseDto.instanceId` is required.

**Added behaviour:** each bloc action re-lists first and skips with a message when the list shows it no longer applies (a load of an already-loaded model, an unload of a gone instance). The bloc remembers the last context asked for per model so the dialog reopens at it after a failed load or change. The fresh-load default is 4,096, below the 8,192 JIT default.

**Known limitation:** one load lists three times (bloc pre-list, repository re-list, bloc post-list). The repository re-list stays because it supplies the returned context; it is documented on `ModelRepository.loadModel`.

---

## Stress-Test Changes (2026-11-06)

**Added:** `toolResults` set in `SendMessage`; `ollama_client` as a dev dependency for presentation tests; a defined rule for the old `selected_model` key; Android, web and iOS checks for the token.

**Cut:** the `OllamaModel` rename, which removes about 25 files of review from Stage 0.

**Decided:** the operator proposed deferring neutral errors too, but they stay, because LM Studio errors would otherwise show raw exception text.

**Accepted:** Stage 4 and four manual passes stay as chosen; CORS and rejected-token behaviour remain unconfirmed until those passes; no automated gate covers them.
