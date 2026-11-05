---
title: "brainstorm: Alpaca - Chat Sessions (multi-chat)"
type: brainstorm
date: 2026-11-05
status: done
---

# Brainstorm — Chat Sessions (Phase 4, multi-chat)

**Companion plan:** `docs/alignment/2026-11-05-feat-chat-sessions.md`

## Problem

Alpaca's chat is a single persistent conversation. `LocalStorage` already
stores *multiple* sessions (JSON array under `chat_sessions`, upsert by id —
Sprint 5), and `ChatSession` already carries `model`/`title`/`status` fields
nothing uses, but the UI only ever restores the latest session. There is no
way to start a new conversation, switch between old ones, or delete them.
Now that multiple Ollama servers exist (Phase 3), a global history would mix
conversations addressed to different backends.

## Decisions (agreed 2026-11-05)

1. **List + detail route.** `/chat` becomes the session list; conversations
   live at `/chat/:sessionId` — the route the overall design doc blueprinted
   but never built. The Home tile keeps pointing at `/chat`.
2. **Streaming + navigation: cancel, keep partial.** Leaving a streaming
   conversation aborts the stream (existing bloc-close semantics); the
   partial answer is kept and persisted. "Multiple concurrent chats" means
   multiple *persisted* conversations, not parallel generation.
3. **History scoped per server by URL.** `ChatSession` gains `serverUrl`;
   the list shows only the active server's conversations. URL (not profile
   id) stays meaningful if a server profile is later deleted.
4. **Per-session model.** `ChatSession.model` becomes the source of truth for
   a conversation and is restored on open. The app-wide "selected model"
   preference remains as the *default for new sessions*. If the session's
   model no longer exists on the server, fall back to the first available
   model and show a note.
5. **Titles: auto + row meta, no manual rename.** Title = first user message
   (truncated ~40 chars); rows also show model name and relative time.
6. **Session deletion from the list** (confirm-first). The conversation
   screen's "Clear" is superseded by "New chat" (start a fresh conversation;
   the old one stays in history).

## Current-state notes (verified 2026-11-05)

- `LocalStorage`: `saveChatSession` (upsert by id), `loadChatSessions()` (list,
  with single-object legacy migration), `deleteChatSession`, `clearChatSessions`.
- `ChatRepository`: history + selection methods exist; `ChatRepositoryImpl`
  already carries `baseUrl` (the active server) — the natural place to
  filter history by server.
- `ChatBloc`: single in-memory conversation; restores the latest non-empty
  session on `ChatStarted`; mints a session id internally; `ChatCleared`
  deletes the stored session.
- `ChatView`: app-bar model dropdown + clear icon; single conversation.
- `ChatSession.status` enum (active/archived/deleted) — only `active` is
  meaningful; delete stays physical as today.
- The server-management S10 reload (screens keyed on `AppDependencies`)
  already remounts feature screens when the active server changes — the list
  and conversation screens will pick up the new server automatically.

## Deferred (follow-ups, not this phase)

- Manual rename, chat search/filter
- Keeping responses generating in the background (app-level bloc registry)
- ui_kit extraction of the delete-confirmation dialog / error banner /
  empty state (third and fourth use now)
- Phase 4 remainder: LAN discovery, auth, custom instructions
