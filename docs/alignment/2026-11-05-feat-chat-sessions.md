---
title: "feat: Alpaca - Chat Sessions (Multi-Chat) (Phase 4)"
type: feat
date: 2026-11-05
status: done
---

# Alpaca - Chat Sessions (Multi-Chat) Feature (Phase 4)

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)
**Brainstorm:** [2026-11-05-chat-sessions-brainstorm-doc](../brainstorm/2026-11-05-chat-sessions-brainstorm-doc.md)

```
success-criteria:
  verify: flutter analyze (root + every package, zero issues)
  verify: flutter test (root + every package, all green)
  verify: manual (web) - chats list shows saved conversations for the active
         server (title, model, relative time); New chat opens a conversation
         at /chat/:sessionId; the per-session model is remembered across
         opens; deleting a session confirms and removes it; switching the
         active server swaps the list without leaving the app
VERIFICATION COMMAND: ./scripts/verify.sh
```

---

## Overview

This plan implements **multiple concurrent chat conversations** (the Phase 4
"multiple concurrent chats" + "chat history persistence" items from the design
doc). It turns the single persistent conversation into a proper chat manager:
a session list at `/chat` (the route the design doc blueprinted in 2026-11-04
but never built), conversations at `/chat/:sessionId`, per-session model
selection, per-server history scoping (now that Phase 3 ships multiple
servers), and confirm-first deletion.

"Concurrent" means multiple **persisted** conversations — leaving a
streaming conversation cancels the stream and keeps the partial answer
(brainstorm decision 2). No background generation.

**Architecture:** Feature-First Clean Architecture (FFCA)

---

## Current State (verified 2026-11-05)

| Piece | Status |
|-------|--------|
| `LocalStorage` (chat_data) | Already stores **multiple** sessions (JSON array under `chat_sessions`, upsert by id, single-object legacy migration) |
| `ChatSession` (chat_domain) | Has `model`/`title`/`status` — `model` is **never used** (selection is app-global), no `serverUrl` |
| `ChatRepository` | `getChatHistory`/`saveChatSession`/`deleteChatSession` exist and are wired; `selectModel`/`getSelectedModel` persist one global model |
| `ChatBloc` | Single in-memory conversation; on `ChatStarted` restores the *latest* non-empty session; `ChatCleared` deletes the stored session and mints a new id; closing mid-send cancels the stream and the handler continuation already reaches `_persist()` (partial survives today — C3 makes that explicit) |
| Routes | `chat` only (the design doc's `chat/:sessionId` blueprint was never built) |
| Servers (Phase 3) | Active server URL available via the repository's `baseUrl` (`ChatRepositoryImpl` carries it) |
| `AppDependencies` | Unchanged by this plan — the chat repository already exists |

---

## Feature Scope

### In Scope

1. **Session list at `/chat`** — rows: title (or "New chat"), model name,
   relative time; scoped to the active server; "New chat" action; delete
   with confirmation; empty state
2. **Conversation at `/chat/:sessionId`** — the design doc's blueprint,
   finally built (flat simple_routes data route, see C1)
3. **New chat** — id minted at creation; persisted only on first message
   (an abandoned empty conversation saves nothing)
4. **Per-server history scoping** — `ChatSession` gains `serverUrl`; the
   list shows the active server's sessions (legacy sessions without
   `serverUrl` are treated as the current server's); switching servers
   swaps the list, sessions follow you back
5. **Per-session model** — `ChatSession.model` becomes the conversation's
   model, restored on open; when the model no longer exists on the server,
   fall back to the first available model with a one-line note
6. **Auto-titles** — title = first user message, truncated to 60 chars
   (the existing `_onSubmitted` behavior, kept as-is); no manual rename
   (deferred)
7. **Mid-stream navigation cancels, keeps the partial** — leaving a
   streaming conversation aborts the stream; the partial answer is kept
   and persisted (existing close behavior, made explicit and tested — C3)
8. **"Clear" → "New chat"** — conversation app-bar action starts a fresh
   conversation instead of destroying the current one

### Behavior change to flag

Phase 1's acceptance included "chat history cleared on demand". "Clear" is
superseded by New chat + delete-from-list (a cleared conversation is exactly
a deleted conversation in a session world). This plan updates that
acceptance item accordingly.

---

## Architecture Decisions

- **C1 — Flat list + data detail route.** `/chat` renders the session list;
  `/chat/:sessionId` renders the conversation. The blueprint is flat:
  `@Route('chat/:sessionId')` with **no** `parent:` — verified against
  simple_routes 3.0.0: a `ChildRoute`'s template is
  `join(parent.fullPath, child.annotatedPath)`, so
  `@Route('chat/:sessionId', parent: Chat)` would navigate to
  `/chat/chat/:sessionId`. Flat matches this repo's existing four routes
  and keeps the GoRouter wiring identical to today.
  Data routes cannot use the app's `go(context, route)` helper (its
  `route.go(context)` takes no data): navigate with
  `ChatSessionRoute().go(context, data: ChatSessionRouteData(id: ...))`
  directly. Feature screens do not import app routes, so the router
  supplies this navigation as callbacks (`onOpenSession` on the list
  screen, `onNewChat` on the conversation screen).
- **C2 — Two blocs.** A new minimal `ChatSessionsBloc` (load + delete)
  owns the list; the existing `ChatBloc` becomes *session-scoped* and keeps
  owning one conversation at a time. One conversation is live in memory —
  "multiple concurrent chats" is multiple *persisted* conversations
  (brainstorm decision 2).
- **C3 — Cancel-on-leave, keep partial.** Today, closing the bloc mid-send
  already cancels the stream and the `_onSubmitted` continuation reaches
  `await _persist()` (partial content survives; empty assistant
  placeholders are dropped by `_persist`). C3 makes that order explicit —
  `close()` saves the current state when a send is in flight — and pins it
  with a test, rather than inventing new persistence. No background
  generation, no app-level bloc registry.
- **C4 — Per-session model, global default preserved.** Selecting a model
  in a conversation updates that session *and* the app-wide default (today's
  global behavior, now additive). New sessions start from the global
  default when it still exists, else the first available model.
- **C5 — Server scoping lives in the data layer.** `ChatRepositoryImpl`
  already carries `baseUrl`; `getChatHistory()` returns only sessions whose
  `serverUrl` matches (null = legacy, counts as belonging), most-recent
  first. `saveChatSession` backfills a null `serverUrl` with `baseUrl`.
  `LocalStorage` stays server-agnostic (stores everything).
- **C6 — Auto-title on first message.** The bloc already derives the title
  from the first user message (60-char truncation, guarded by the default
  title); that behavior moves with the session-scoped refactor and is
  pinned by a test. No rename UI.
- **C7 — Unknown session id = new conversation, resolved unfiltered.**
  `ChatScreen` takes a `sessionId`; the bloc resolves it through a new
  *unfiltered* `getChatSession(id)` repository call (wrapping
  `LocalStorage.loadChatSession`) before falling back to "new conversation".
  Resolving through the filtered history would treat a session that belongs
  to another server as new, and the first save would upsert over it.
  "New chat" = navigate to `/chat/<uuid>` — no create API, no create event.
- **C8 — Delete from the list only.** Confirm-first dialog (same pattern as
  models/servers). The conversation screen no longer destroys its own
  history (that's what "New chat" replaces); `ChatCleared` is removed from
  the UI and bloc (`clearChatHistory` stays on the repository, unused).

---

## Layer-by-Layer Implementation

### chat_domain (change)

- `ChatSession` gains `final String? serverUrl;` (json_serializable;
  `copyWith` via `Patch<String?>`). Regenerate `chat_session.g.dart`.
- `ChatRepository` gains one method (C7):
  ```dart
  /// The session with [sessionId], regardless of which server it belongs
  /// to; null when unknown. Open-by-id must not use the filtered
  /// [ChatRepository.getChatHistory] or a foreign-server session could be
  /// mistaken for a new one and overwritten on first save.
  Future<ChatSession?> getChatSession(String sessionId);
  ```
- `getChatHistory()`'s contract becomes "active sessions for *this*
  server's URL, most recent first".
- New use case `GetChatSession` (same shape as the siblings).
- `ChatSession.summary` / `ChatStatus` untouched.

```dart
@JsonSerializable()
class ChatSession {
  // ... existing fields ...
  /// The Ollama server this conversation belongs to; null on legacy
  /// sessions (treated as belonging to the current server).
  final String? serverUrl;
}
```

### chat_data (change)

- `ChatRepositoryImpl.getChatHistory()`: load all, keep
  `serverUrl == null || serverUrl == baseUrl`, sort by
  `(updatedAt ?? createdAt)` descending.
- `ChatRepositoryImpl.getChatSession(id)`: delegate to the existing
  `LocalStorage.loadChatSession(id)` (already present, unfiltered).
- `ChatRepositoryImpl.saveChatSession()`: backfill
  `serverUrl: baseUrl` when null before persisting.
- Tests: filtering (matching/foreign/null-legacy), sort order, backfill,
  unfiltered `getChatSession` (found on any server / null when unknown),
  delete unaffected.

### chat_presentation — new list layer

```
features/chat/chat_presentation/lib/src/
├── chat/                          # (changed, see below)
├── chat_sessions/                 # (new)
│   ├── bloc/
│   │   ├── chat_sessions_bloc.dart
│   │   ├── chat_sessions_event.dart
│   │   └── chat_sessions_state.dart
│   └── views/
│       ├── chat_sessions_screen.dart   # composition root (repository)
│       ├── chat_sessions_view.dart     # Scaffold + FAB + list
│       ├── chat_session_card.dart      # title, model · relative time, menu
│       ├── chat_session_delete.dart    # confirmation dialog
│       ├── relative_time.dart          # pure helper + tests
│       └── views.dart
└── model_selection/               # unchanged
```

**`ChatSessionsBloc`** — events: `ChatSessionsLoadRequested`,
`ChatSessionDeleteConfirmed(id)`. State: `isLoading`, `error`,
`sessions`, `deletingId`. Use cases: `GetChatHistory`, `DeleteChatSession`.

**`relative_time.dart`** — pure `String relativeTime(DateTime, {DateTime? now})`:
"just now" / "5m ago" / "2h ago" / "3d ago" / "Nov 2". Unit-tested.

**Card:** `ListTile` — title (session title or "New chat"), subtitle
`"{model} · {relative time}"`, trailing `PopupMenuButton` (Delete) →
`ChatSessionDelete.show(context, session)` → dispatch. `onTap` →
`ChatSessionRoute().go(context, data: ChatSessionRouteData(id: session.id))`
(C1: data routes navigate directly; the app's `go()` helper takes no data).

**Screen:** `BlocProvider` (models pattern) + `..add(ChatSessionsLoadRequested())`;
FAB "New chat" →
`ChatSessionRoute().go(context, data: ChatSessionRouteData(id: const Uuid().v4()))`.

**Barrel:** `chat_presentation.dart` gains
`export 'src/chat_sessions/...'` (the package-level barrel is what the app
imports; the tree above shows only the inner barrels).

### chat_presentation — conversation (change)

- `ChatScreen` gains `this.sessionId` — **optional** (defaulting to a
  minted uuid when null) so the app keeps compiling through Phase 2;
  Phase 3 passes `data.id` from the router, and the minted-uuid default is
  exactly the new-chat path.
- `ChatBloc` changes:
  - constructor takes `sessionId` (String, from the screen) plus a new
    `getChatSession` use case; the internal mint-on-clear logic is
    replaced by it
  - `_onStarted`: after models load, resolve the id through the
    **unfiltered** `getChatSession` (C7); restore its messages + model;
    else start a new conversation (title "New chat", model = global
    default if present in `models`, else `models.first`)
  - `ChatModelSelected`: update state, persist the session (with the new
    model) **and** `selectModel` (C4); on a not-yet-saved conversation,
    just track it for the first save
  - title derivation: keep the existing 60-char first-user-message rule
    (C6), pinned by a test
  - **new state field** `modelFallbackNote` (String? — set when the
    session's stored model was unavailable and a fallback was applied;
    a `String?` in state with a dismiss event, rendered as a small banner)
  - `close()`: make the save-before-cancel order explicit when a send is
    in flight (C3 — today's continuation already reaches `_persist()`;
    this pins the behavior), then cancel and super.close()
  - **removed:** `ChatCleared` event + handler (C8); the `loadSessions`
    use case drops out of this bloc (the sessions bloc owns
    `GetChatHistory`); `getChatSession` is added
- `ChatView` changes:
  - app-bar title = session title (state carries it now — add
    `title` to `ChatState`)
  - "Clear" icon → "New chat" icon (`Icons.add_comment_outlined`) →
    `ChatSessionRoute().go(context, data: ChatSessionRouteData(id: uuid))`
  - model-fallback note banner (when `modelFallbackNote != null`)
- Existing chat tests updated for the new constructor/events; the
  `ChatCleared` tests are replaced by close-save tests.

### App wiring (change)

- `routes/route_names.dart`: add a **flat** data blueprint (C1):
  ```dart
  @Route('chat')
  abstract class Chat {}

  @Route('chat/:sessionId')
  abstract class ChatSession({
    @Path('sessionId') required final String id,
  }) {}
  ```
  then `dart run build_runner build` — first data-route use in this repo;
  verify the generated `ChatSessionRoute`/`ChatSessionRouteData` shape
  (const constructor, `fromState`, `parameters`) before writing call sites.
- `router.dart`: two flat `GoRoute`s, same pattern as today:
  `chat` → `ChatSessionsScreen(repository: value.chatRepository)`;
  `chat/:sessionId` →
  `ChatScreen(key: ValueKey(value), repository: value.chatRepository,
  tools: value.chatTools, sessionId: ChatSessionRouteData.fromState(state).id)`.
- `home_view.dart`: "Chat" tile unchanged (still `/chat`).

---

## Dependencies (pubspec deltas)

```yaml
# No new external dependencies.
# chat_domain: uuid, json_annotation, patch already present
# chat_presentation: flutter_bloc, uuid, patch, chat_domain, ollama_client already present
# apps/alpaca_app: go_router, simple_routes already present
```

Regenerate `chat_domain` codegen (`chat_session.g.dart`) and the app's
`route_names.g.dart`.

---

## Implementation Phases

### Phase 0: chat_domain + chat_data
**Status:** Done
**Scope:** `ChatSession.serverUrl` (+ codegen), `getChatSession` +
`GetChatSession` use case, `getChatHistory` filtering + sort,
`saveChatSession` backfill, data tests.
**Files touched:** `features/chat/chat_domain/**`, `features/chat/chat_data/**`
**Acceptance:** unit tests green (filtering matching/foreign/legacy-null,
sort descending, backfill-once, unfiltered getChatSession, JSON round-trip
with/without `serverUrl`).
**Validation:** `cd features/chat/chat_domain && flutter analyze && flutter test` and same for `chat_data`

### Phase 1: chat_sessions presentation (list)
**Status:** Done
**Scope:** `relative_time` + tests, `ChatSessionsBloc` + tests,
screen/view/card/delete-dialog + widget tests (list renders, empty state,
delete flow, FAB), package barrel export.
**Files touched:** `features/chat/chat_presentation/**`
**Acceptance:** analyze + tests green for the new units; app still green
(list not routed yet).
**Validation:** `cd features/chat/chat_presentation && flutter analyze && flutter test` + `cd apps/alpaca_app && flutter test`

### Phase 2: session-scoped ChatBloc + ChatView
**Status:** Done
**Scope:** bloc refactor (optional sessionId — C7 unfiltered resolve,
per-session model C4, title C6, fallback note, close-save C3, remove
`ChatCleared`), view changes, test updates + new tests. Repo stays green:
the app's `/chat` route still renders the (now session-scoped)
conversation with a minted id.
**Files touched:** `features/chat/chat_presentation/**`
**Acceptance:** all chat_presentation tests green — surviving old behaviors
still pass; new behaviors (restore-by-id, unknown-id new session,
foreign-server session not overwritten, close-save order, fallback note,
title derivation) covered; `apps/alpaca_app` analyze + test green.
**Validation:** `cd features/chat/chat_presentation && flutter analyze && flutter test` + `cd apps/alpaca_app && flutter analyze && flutter test`

### Phase 3: app wiring
**Status:** Done
**Scope:** route blueprint + codegen (flat data route, C1), router entries,
app tests — including updating the existing
"starts at the home view and navigates to the chat screen" test, which
asserts the conversation empty state at `/chat` and will now see the list.
**Files touched:** `apps/alpaca_app/**`
**Acceptance:** app analyze + tests green (list renders via app, tap opens
the conversation with its messages, New chat from list and from
conversation navigates to `/chat/<id>`, server switch remounts the list);
generated route shape verified.
**Validation:** `cd apps/alpaca_app && flutter analyze && dart run build_runner build && flutter test`

### Phase 4: verification & docs
**Status:** Done (automated verify green + web build compiles, 2026-11-05; interactive browser pass is the standing deferral, same as chat/models/servers)
**Scope:** `./scripts/verify.sh`; live manual pass on web against a running
`ollama serve` (two conversations with different models, switch between
them, new chat, delete, server switch if a second server is available,
missing-model fallback by pulling one model, deleting it, and reopening);
design doc Phase 4 items marked (multiple concurrent chats, chat history
persistence); AGENTS.md feature table (Phase 1 row gains multi-chat; Phase 4
stays Future for discovery/auth/custom instructions); chat feature doc
acceptance updated for the Clear→New chat supersession.
**Files touched:** `docs/alignment/**`, `AGENTS.md`
**Acceptance:** success-criteria block green.

**Deferrals (2026-11-05):**
- Interactive manual web pass (standing deferral, same as chat/models/servers — the automated suite plus a live-server smoke cover the flows).
- Multi-platform smoke (web build compiles; iOS/Android runs remain the standing deferral).
- `shared/ui_kit` extraction (delete confirmation, error banner, empty state now exist in chat ×2, models, servers) — open question #1, decided deferred.
- Low-value review suggestions from the 2026-11-05 build review: banner consolidation, `displayTitle`/`lastActivity` getters, rendering the in-flight `deletingId`, `selectModel`/delete-failure error-branch tests, app-fake stream shape, and sort-tie order.
- Low-value review suggestions from the 2026-11-05 build review: banner consolidation, `displayTitle`/`lastActivity` getters, rendering the in-flight `deletingId`, `selectModel`/delete-failure error-branch tests, app-fake stream shape, and sort-tie order.
**Validation:** the `VERIFICATION COMMAND` above

Suggested commits: `feat(chat_domain): per-server sessions and ordered history`
→ `feat(chat_presentation): chat sessions list with delete` →
`feat(chat_presentation): session-scoped chat with per-session model` →
`feat(app): wire the chat session routes` → `docs(plan): mark chat sessions complete`.

---

## Test Plan

- **Domain:** `ChatSession` JSON round-trip with/without `serverUrl`;
  copyWith.
- **Data:** history filtered by server URL (matching / foreign / legacy
  null), sorted most-recent-first, `serverUrl` backfilled on save (and not
  overwritten), unfiltered `getChatSession` (found on any server / null
  when unknown), delete unaffected by filtering.
- **Presentation (list):** `relative_time` unit tests (minutes/hours/days/
  far past); `ChatSessionsBloc` load + delete (incl. in-flight state);
  widget: rows render title/model/time, empty state, delete confirmation
  flow, error banner.
- **Presentation (conversation):** restore-by-id (messages + model),
  unknown id → fresh conversation (global default model, else first model),
  **opening a foreign-server session id restores it and does not upsert**
  (C7), model selection persists to session **and** global default, title
  derived on first user message only, missing-model fallback sets the note
  and uses the first model, close during a send saves the partial (close
  without a send is a no-op save), `ChatCleared` removed cleanly.
- **App:** home → chats list renders stored sessions; tap opens the
  conversation with its messages; New chat (FAB and conversation icon)
  navigates to `/chat/<id>`; switching the active server (deps reload)
  remounts the list with the new server's sessions.

---

## Acceptance Criteria

**Phase 4 (chat sessions) complete when:**
- [x] `/chat` shows the active server's conversations (title, model, relative time), most recent first, with an empty state
- [x] New chat (list FAB and conversation icon) opens a conversation at `/chat/:sessionId`
- [x] Opening a session restores its conversation **and** its model
- [x] Model selection is remembered per session (and updates the new-chat default)
- [x] A session whose model disappeared falls back to the first available model with a visible note
- [x] Titles are auto-derived from the first user message
- [x] Deleting a session from the list is confirm-first and removes it
- [x] Leaving a streaming conversation stops generation and keeps the partial answer (pinned by a close-save bloc test; the session is also persisted as soon as a send starts, so the list can never lose an in-flight conversation)
- [x] Switching the active server swaps the chat list (existing S10 reload)
- [x] `flutter analyze` + tests green for every package
- [ ] Works on web, iOS, and Android platforms (web build compiles — verified 2026-11-05; multi-platform smoke remains the standing deferral)

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| ChatBloc refactor touches the working Phase 1 chat | 39 existing presentation tests guard it; Phases 1–2 validate with the app still green; each phase is one commit |
| First data-route use of simple_routes in this repo | C1 verified against simple_routes 3.0.0 source (flat blueprint, `SimpleDataRoute.go(context, data:)`); Phase 3 pins the generated shape in codegen before call sites |
| Open-by-id via filtered history could corrupt a foreign-server session | C7: unfiltered `getChatSession` resolution; pinned by a dedicated bloc + data test |
| Close-during-send save order (cancel vs. save) | Today's continuation already persists after the cancel; C3 makes the order explicit in `close()` and pins it with a test; save failures stay best-effort |
| Legacy sessions (no `serverUrl`) claimed by the wrong server on first save | They render in the current server's list immediately (C5 treats null as belonging); the first save then pins them — acceptable for a personal app, documented in the data test |
| "Clear" removal is a behavior change (Phase 1 acceptance) | Explicitly flagged in the plan; the chat doc's acceptance is updated in Phase 4 |

---

## Open Questions (for plan review)

1. **ui_kit extraction at the 4th use.** Delete-confirmation, error banner,
   and empty state now exist in chat (×2 after this), models, and servers.
   Promote them to `shared/ui_kit` in this phase or keep deferring?
   *Recommendation: keep deferring — this phase is already large; the
   extraction is a clean standalone follow-up.*
   *Decision (2026-11-05): deferred — extraction is a clean standalone
   follow-up; see Phase 4 deferrals below.*
2. **Selection updates both session and global default (C4).** Alternative:
   per-session only, with the global default set exclusively on new-chat
   creation. *Recommendation: keep C4 (matches today's global behavior,
   fewer surprises).*
   *Decision (2026-11-05): kept C4 as shipped.*
