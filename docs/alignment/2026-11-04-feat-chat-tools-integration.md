---
title: "feat: Alpaca Chat Sprint 3 - Tools Integration (Prep)"
type: feat
date: 2026-11-04
status: done
---

# Alpaca Chat Sprint 3 - Tools Integration (Prep)

**Parent Plan:** [Chat Feature Implementation](./2026-11-04-feat-ollama-client-chat.md) (Sprint 3, §7)
**Decisions confirmed with Andrew (2026-11-04):**

1. The **agent loop lives in `chat_domain`** — a tool-execution use case wraps the repository stream; the repository stays a dumb pipe over Ollama.
2. **Scope is plumbing + `web_fetch`** — a generic `ChatTool` abstraction with `web_fetch` as the first concrete tool, so later tools plug in without rework.

---

## Current State (verified 2026-11-04)

| Layer | Status | Gap for tools |
|------|--------|---------------|
| `shared/ollama_client` | ✅ Done | None — `chat()` accepts `tools`, `ChatChunkDto` parses `message.toolCalls`, DTO round-trip tests exist |
| `chat_domain` models | ✅ Done | `ToolCall {id, name, arguments}`, `ToolResult`, `Role.tool` exist (no `type` field — see decision D3) |
| `chat_domain` use cases | ⚠️ Half | `SendMessageRequest` has no tools param; no tool abstraction or loop |
| `ChatUpdate` | ⚠️ Half | `ChatUpdateType.tool` and `toolName/toolArguments/toolResult` are declared but never produced or consumed |
| `chat_data` impl | ❌ Gap | Drops the `toolCalls` param, never passes `tools` to the client, never inspects `chunk.message.toolCalls`, replays history as flat role+content (tool payloads lost) |
| `chat_data` dead code | ⚠️ Debt | `lib/src/data_sources/ollama_api.dart` duplicates the DTO layer (camelCase `tool_calls`) and is imported by nothing — delete after verifying |
| `chat_presentation` | ❌ Gap | `_applyUpdate` falls through on `tool`/`start`/`partial`; no tool bubbles; `MessageBubble` already labels `Role.tool` as "Tool" |

Today a model that responds with a tool call delivers silent empty-text content updates — the call is parsed by the client DTO but dropped by the repository.

---

## Design Decisions

**D1 — Agent loop in `chat_domain`.** The loop (model issues tool call → execute → feed result back → repeat) is business logic: implemented as a use case wrapping the repository stream. The repository gains only the ability to *state* tools and *report* tool calls; it does not execute anything or own the loop. No Flutter in domain (the loop is pure Dart + streams).

**D2 — Generic `ChatTool`, first implementation `web_fetch`.** Domain defines the tool interface + registry. Concrete tools are I/O, so they live in `chat_data` and are assembled in the app composition root (`AppDependencies`), injected into the use case in `ChatScreen` like the repository is.

**D3 — Domain `ToolCall` stays `{id, name, arguments}`.** The DTO's `type` is always `'function'` for our purposes; we send only function tools and note the constraint in a doc comment rather than widen the domain model. `FunctionCallDto.arguments` is a JSON-encoded string — decoding happens once in the domain loop.

**D4 — History keeps tool payloads.** Replay must serialize assistant `toolCalls` and `Role.tool` result messages, otherwise Ollama rejects a follow-up turn whose tool results reference an assistant call it never saw. `Message`/`ToolResult` already carry what's needed; only the mapping is missing.

**D5 — Loop bound.** Max 3 tool rounds per submitted message; exceeding it yields a `ChatUpdateType.error` ("stopped after N tool calls") instead of looping forever.

---

## Layer-by-Layer Changes

### chat_domain

New files under `lib/src/tools/`:

- `chat_tool.dart` — `abstract interface class ChatTool`:
  ```dart
  abstract interface class ChatTool {
    String get name;
    String get description;
    /// JSON-schema map for the tool's parameters (sent verbatim to Ollama).
    Map<String, Object?> get parameters;
    Future<ToolResult> execute(Map<String, Object?> arguments);
  }
  ```
- `tool_registry.dart` — lookup by name, cheap immutable value.
- `tool_call.dart` result types for the loop's decode step (`ToolArgumentsDecoded` / decode failure) — arguments are JSON strings; invalid JSON becomes a `ToolResult.error` fed back to the model, not a crash.

`use_cases/chat/send_message.dart` becomes the agent loop:

- `SendMessageRequest` gains `List<ChatTool> tools` (default `const []`).
- `SendMessage` takes the repository + requested tools, and drives: forward the request (assistant turn may end in `ChatUpdateType.tool`) → on tool update: decode args, execute the matching `ChatTool`, emit a tool-result update, append assistant-tool-call + tool-result `Message`s to history, re-invoke the repository — up to 3 rounds, then the final assistant response.
- Emitted stream values are the existing `ChatUpdate`s; `toolName/toolArguments/toolResult` get real producers for the first time.
- Preserve the repository's error semantics: stream errors surface as `OllamaException` subtypes.

`ChatUpdate` stays as declared (no interface change).

### chat_data

- `chat_repository_impl.dart`:
  - `sendMessage` gains `List<ToolSpec> tools` (new small domain value: `ToolSpec {name, description, parameters}` — the wire shape without behavior) and passes them mapped to `ToolDto`.
  - Inspect `chunk.message.toolCalls`: a chunk carrying tool calls emits `ChatUpdate(type: tool, toolName:, toolArguments:, toolCallId:)` instead of an empty `response`.
  - History replay maps `Role.tool`/`toolCalls`/`toolResults` into `ChatMessageDto` (assistant messages with `toolCalls`, `tool`-role messages with `content`) so multi-round context survives.
- **Delete** `lib/src/data_sources/ollama_api.dart` (dead duplicate DTO layer) — after `grep` confirms no imports. Check whether `message_mapper.dart` is likewise bypassed before touching it.
- Tool *implementations*: `lib/src/tools/web_fetch_tool.dart` — GET, extract readable text (plain/HTML → text), map failures to `ToolResult.error`. Uses `http` only; pure Dart, testable with a fake HTTP client.

### apps/alpaca_app (composition root)

- `AppDependencies` builds the `ChatToolRegistry` with `WebFetchTool` and hands it to `ChatScreen`, which constructs `SendMessage` with the tools just like it does for the other use cases. No new routes.

### chat_presentation

- `_applyUpdate` handles `ChatUpdateType.tool`: append the assistant `Message` carrying its `toolCalls` and the `Role.tool` result message; status stays `sending` while a round executes (no new state field needed; optionally a `isWaitingForTool` getter later).
- `MessageBubble` renders tool rows: tool name + arguments summary on the assistant bubble; result bubble shows success/error styling (reuse the existing error banner colors).
- `ChatInput` unchanged. Bloc tests cover the tool round through `FakeChatRepository` (which must learn to yield tool updates).

---

## Implementation Order

1. [ ] **Domain plumbing** — `ChatTool`, `ToolRegistry`, `ToolSpec`; `SendMessageRequest.tools`; decode-error → `ToolResult.error`
2. [ ] **Domain loop** — rewrite `SendMessage` as the bounded agent loop; unit tests (no tools / happy tool round / tool error fed back / max rounds / invalid JSON args)
3. [ ] **Repository** — pass tools, emit tool updates, replay tool payloads; repo tests (tool-call chunk → `ChatUpdateType.tool`, tools on the wire, history replay preserves tool payloads, error propagation retained)
4. [ ] **Dead code removal** — grep for imports, delete `chat_data` `ollama_api.dart`
5. [ ] **web_fetch tool** — implementation + fake-client tests (success, non-200, network error, HTML text extraction)
6. [ ] **Presentation** — bloc folds tool updates; bubbles render calls + results; widget tests
7. [ ] **Wiring** — registry in `AppDependencies` → `ChatScreen`; run against a real Ollama model with tool-calling support (manual check on web + simulator)
8. [ ] **Plan upkeep** — update Sprint 3 checklist + acceptance item "Web fetch tool works" in the parent chat plan; note the OS-checked-URL/CORS caveat

Run `flutter analyze && flutter test` per package at each step (zero-tolerance on issues), `./scripts/verify.sh` before commit.

## Suggested commit sequence

- `feat(chat_domain): add tool abstraction and bounded agent loop to SendMessage`
- `feat(chat_data): surface tool calls and replay tool payloads; drop dead DTO layer`
- `feat(chat_data): add web_fetch tool`
- `feat(chat_presentation): render tool calls and results in the chat stream`
- `feat(app): register web_fetch in the composition root`
- `docs(plan): mark chat sprint 3 complete`

---

## Acceptance Criteria (Sprint 3)

- [ ] A tools-capable model asked "fetch https://… and summarize" executes web_fetch and answers using the result
- [ ] Tool call and tool result are visible in the transcript as distinct messages
- [ ] A tool failure is reported back to the model (model can recover / acknowledge), not surfaced as a chat error
- [ ] More than one tool round per message works and stops at the bound with a readable error
- [ ] Without tools requested, behavior is byte-for-byte today's flow (no tools on the wire)
- [ ] `flutter analyze` and `flutter test` clean for domain, data, presentation, and app

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| Model calls a tool that isn't registered | Loop responds with `ToolResult.error("unknown tool")` so the model self-corrects |
| Invalid JSON in `FunctionCallDto.arguments` | Decode step maps to `ToolResult.error`, one round consumed |
| Runaway loop | Hard 3-round bound (D5), tested |
| CORS on web: `web_fetch` from the browser can only reach CORS-permitting endpoints | `WebFetchTool` accepts a proxy template; web builds route through the relay stored under the `web_fetch_proxy` preference (set it in Server settings; `scripts/cors_proxy.dart` ships for local development). Native builds are unaffected. |
| Stream cancellation mid-round | Cancelling the loop subscription must cancel the in-flight repository stream; assert in a domain test |
| Deleting `ollama_api.dart` breaks something unreferenced in tests | Grep first, then rely on `flutter analyze` across the workspace |

---

*Prepared from a verified codebase survey (ollama_client, chat_domain, chat_data, chat_presentation). Parent plan: `2026-11-04-feat-ollama-client-chat.md`.*
