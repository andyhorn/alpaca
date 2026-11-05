---
title: "feat: Alpaca Chat Sprint 5 - Persistence & Error Copy (Prep)"
type: feat
date: 2026-11-04
status: done
---

# Alpaca Chat Sprint 5 - Persistence & Error Copy (Prep)

**Parent Plan:** [Chat Feature Implementation](./2026-11-04-feat-ollama-client-chat.md)
**Decisions (2026-11-04):** tackle conversation persistence + user-friendly error copy now; device smoke tests postponed.

## Scope

1. **The active conversation survives restarts.** Restored on `ChatStarted`, saved at turn end, deleted on clear. Multi-chat UI stays deferred (Phase 3), but storage becomes list-based so it can carry it.
2. **The error banner speaks human.** Network failures, server errors, and timeouts map to short actionable copy instead of raw exception text.

## Current state (verified)

- `LocalStorage` stores **one** session as a single JSON object under `chat_sessions`; `saveChatSession` overwrites; `clear()` calls `SharedPreferences.clear()` — wiping `ollama_server_url` and `selected_model` with the chat (a real bug once persistence lands).
- `ChatRepositoryImpl.deleteChatSession` is an empty stub; the bloc never calls `saveChatSession` (Sprint 2 deferred this).
- The bloc holds `_sessionId` (final) and messages in memory only; `ChatSession` already has `updatedAt`/`status`.
- `ChatBloc._describe` shows raw `error.toString()`; AGENTS.md documents `OllamaException` subtypes as the error contract across layers.

## Design decisions

**D1 — List-based storage, upsert by id.** `chat_sessions` holds a JSON array; save = upsert; delete = remove by id. Old single-object payloads never existed in the wild (nothing was ever saved), but decode tolerates both shapes.

**D2 — One active session.** The bloc adopts the most recent session with a non-empty transcript on start (including its id and title) and re-saves it at the end of every turn. Clear deletes the session and mints a fresh id.

**D3 — Thinking stays display-only.** Saved transcripts keep it; replay to Ollama never includes it (per Ollama guidance for reasoning models).

**D4 — Save is best-effort.** A persistence failure must not break the visible conversation: swallow + comment (the conversation remains in memory and in the UI).

**D5 — Error copy maps the `OllamaException` contract in the bloc.** Network → "check the server and the URL in settings"; API errors → the server's own message (usually actionable, e.g. "model not found, try pulling it first"); timeout → "took too long to respond"; fallback unchanged.

## Changes

- `chat_data`: `LocalStorage` list storage + upsert + delete + targeted clear (`clearChatSessions`, no longer wipes other prefs); repository `deleteChatSession` becomes real, `clearChatHistory` stops nuking prefs.
- `chat_presentation`: bloc persists the active session (saves at turn end, restores on start, deletes on clear) via the existing `SaveChatSession`/`GetChatHistory`/`DeleteChatSession` use cases; `_describe` maps `OllamaException` subtypes to friendly copy (presentation imports `ollama_client`, per the documented error contract).
- Empty assistant placeholders are dropped from saved/restored transcripts; thinking-only messages are kept.

## Order

1. [x] `LocalStorage` list storage + tests
2. [x] Repository delete/clear fixes + tests
3. [x] Bloc persistence + restore + tests
4. [x] Error copy + tests
5. [x] Verify all packages; docs upkeep

## Sprint changes (2026-11-04)

- `LocalStorage`: sessions live in a JSON array upserted by id; `deleteChatSession` removes by id; `clearChatSessions` removes only the session key (previously `SharedPreferences.clear()` wiped the server URL and model selection too). Legacy single-object payloads still decode.
- `ChatRepositoryImpl`: `deleteChatSession` is implemented (was an empty stub); `clearChatHistory` no longer wipes unrelated preferences.
- `ChatBloc`: restores the most recent non-empty session on start (adopting its id, title, createdAt), saves at the end of every turn, deletes on clear and mints a fresh session; persistence is best-effort and never disturbs the visible conversation. Empty assistant placeholders are excluded from saved transcripts.
- `ChatBloc._describe`: network failures → "Could not reach the Ollama server…", server API errors → the server's own message, timeouts → "The server took too long to respond."; chat_presentation now depends on `ollama_client` per the documented `OllamaException` error contract.
- Session titles derive from the first user message (60-char cap).
