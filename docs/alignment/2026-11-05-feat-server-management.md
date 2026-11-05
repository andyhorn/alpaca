---
title: "feat: Alpaca - Server Management Feature (Phase 3)"
type: feat
date: 2026-11-05
status: done
---

# Alpaca - Server Management Feature (Phase 3)

**Related Design:** [Alpaca Overall Design](./2026-11-04-design-alpaca-overall.md)

```
success-criteria:
  verify: flutter analyze (root + every package, zero issues)
  verify: flutter test (root + every package, all green)
  verify: manual (web) - servers screen lists the seeded profile; add/edit/
         delete profiles; test shows the Ollama version or a readable error;
         switching the active server retargets chat + models WITHOUT leaving
         the servers route; a legacy `ollama_server_url` pref migrates once
VERIFICATION COMMAND: ./scripts/verify.sh
```

---

## Overview

Phase 3 replaces the single-URL server setting with **multiple server
profiles**: add/edit/delete servers, test a connection (Ollama version +
latency), see per-server status, and quickly switch which server chat and
models talk to.

Today the "server" is one `SharedPreferences` string (`ollama_server_url`)
edited from a dialog on Home; `AppDependencies.create()` builds one
`OllamaClient` from it and saving rebuilds the whole app. This plan grows
that into a `servers` feature (the `features/servers/*` packages already
exist as pubspec skeletons) while keeping the rebuild-on-change mechanism —
fixed so switching no longer drops the user back to Home.

---

## Feature Scope

### In Scope

1. **Server profiles** — name + URL, persisted as a JSON list in
   `SharedPreferences`; at least one profile always exists.
2. **Active server** — exactly one profile is active; chat and models use
   its URL. Quick switch from the servers list.
3. **Connection testing** — `GET /api/version` via `shared/ollama_client`;
   shows Ollama version + latency, or a readable failure. Runs for every
   profile on screen load (in parallel) and on demand per row.
4. **Migration** — first run seeds one profile from the legacy
   `ollama_server_url` pref (falling back to `http://localhost:11434`).
5. **In-place dependency reload** — switching the active server rebuilds
   `AppDependencies` without recreating the `GoRouter`, so the current route
   survives.
6. **Web-fetch proxy setting keeps a home** — the proxy field from today's
   settings dialog moves into the servers screen via an app-injected footer
   slot (web only).

### Out of Scope

- LAN server discovery/scanning (design doc marks it optional; Phase 4)
- Per-server chat history scoping and multiple concurrent chats (Phase 4)
- Authentication support (Phase 4)
- Persisting connection-status results across app launches (status is
  in-memory per screen session)
- The design doc's nested `chat/:sessionId` route (chat stays single-route)

---

## Current State (verified 2026-11-05)

| Piece | Status |
|-------|--------|
| `features/servers/*` | Pubspec skeletons only — no `lib/`, no tests. Deps need correcting (see D-5) |
| Server URL today | `serverUrlKey`/`defaultServerUrl` in `app_dependencies.dart`; `ServerSettingsDialog` edits URL + (web) proxy, saves to prefs, calls `onDependenciesChanged` |
| Dependency rebuild | `AlpacaApp._reloadDependencies()` → `setState` → **builds a new `GoRouter`** → navigation resets to `/`. Invisible today (dialog opens from Home) but fatal to "quick switch" from a servers route |
| `OllamaClient` | No version/ping endpoint. Constructor already supports `client:` injection and `requestTimeout:` (default 15s — too slow for UX-facing tests) |
| Chat/models coupling | Only via `AppDependencies` (one shared client). `ChatRepositoryImpl.baseUrl` is a fallback, not live state. Feature code needs **no changes** for switching |
| Root pubspec | Overrides for all three `servers_*` packages already present |
| `scripts/verify.sh` | Does not include the servers packages yet |

---

## Architecture Decisions

- **S1 — Prefs-backed JSON storage.** Profiles live in `ollama_servers`
  (JSON array) and the active id in `ollama_active_server_id`, mirroring how
  chat sessions are stored (dedicated keys; never `prefs.clear()`).
  `ServerProfile {id, name, url, addedAt}` is `json_serializable` with
  `patch`-style `copyWith`; ids are `uuid` v4 minted in the data layer.
- **S2 — Seed once from the legacy key.** When `ollama_servers` is absent,
  the repository seeds one profile from `ollama_server_url` (name = URL
  host, e.g. "localhost"), or from `http://localhost:11434` when the legacy
  value is missing/invalid. The legacy key is never written again; the
  constant moves to `servers_data`.
- **S3 — One shared client per active server.** `AppDependencies.create()`
  resolves the active profile through `ServerRepository` and builds the
  single `OllamaClient` from its URL (keeps model-management D1 true).
  Chat and models are untouched; switching = dependency rebuild.
- **S4 — Connection test = `getVersion()`.** `shared/ollama_client` gains
  `getVersion()` (`GET /api/version` → `OllamaVersionDto{version}`) with
  tests. `servers_data` runs tests on a **transient** client with a short
  `requestTimeout` (5s) so an unreachable host fails fast. All Ollama HTTP
  stays in the shared client — the skeleton's raw `http` dependency is
  dropped (AGENTS.md rule).
- **S5 — Layering corrected in the skeletons.** `servers_presentation`
  depends on `servers_domain` + `flutter_bloc` only (drop `servers_data` and
  `simple_routes`); the app injects the repository and owns routes, exactly
  like models/chat. `servers_data` keeps `shared_preferences`, gains
  `ollama_client` + `uuid`, drops `http`.
- **S6 — There is always one profile.** Deleting the active profile
  activates the first remaining one; deleting the last re-seeds the
  localhost default. Delete is confirm-first, mirroring models D-5.
- **S7 — Test is offered, not enforced.** The edit dialog has a Test button
  showing version/latency or the failure inline. Saving an unreachable
  server is allowed (you may add it before starting it). URL validation
  keeps today's rules (absolute http(s), non-empty host).
- **S8 — Status is per-screen-session.** On load the bloc tests all
  profiles concurrently (5s timeout each) into an in-memory
  `Map<String, ConnectionStatus>` (checking → result); rows have a manual
  retest. Results are not persisted.
- **S9 — Failure copy comes from the client's own messages.**
  `ConnectionTest {reachable, version?, latency?, error?}` carries the raw
  `OllamaException.message` (already readable: "Failed to reach Ollama
  server at …"); the UI shows it as-is, like models does for API errors. No
  third `_describe` copy is created.
- **S10 — Switching stays on the route.** `AlpacaApp` holds dependencies in
  a `ValueNotifier<AppDependencies>`; the `GoRouter` is built once and its
  route builders read the notifier (`ValueListenableBuilder`), so a reload
  swaps repositories under the current screen instead of resetting
  navigation. `HomeView.onDependenciesChanged` and `ServerSettingsDialog`
  are removed; the Home app-bar action navigates to the servers route.
- **S11 — Proxy setting rides along in a footer slot.** `ServersScreen`
  takes an optional `footer` widget; the app injects a small web-only proxy
  editor (same key/validation as today, save triggers the dependency
  reload). The servers feature stays free of chat-tool concerns.

---

## Layer-by-Layer Implementation

### shared/ollama_client (addition)

- `lib/src/dto/version_dto.dart` — `OllamaVersionDto {String version}`
  (json_serializable, exported via `dtos.dart`).
- `OllamaClient.getVersion()` — `GET /api/version`, `_guard` + `_ensureSuccess`,
  same timeout handling as `listModels`. Tests: success, HTTP error,
  transport failure.

### servers_domain

```
features/servers/servers_domain/
├── lib/
│   ├── servers_domain.dart            # Barrel
│   └── src/
│       ├── models/
│       │   ├── server_profile.dart    # ServerProfile (json + copyWith)
│       │   ├── connection_test.dart   # ConnectionTest
│       │   └── models.dart
│       ├── repositories/
│       │   ├── server_repository.dart
│       │   └── repositories.dart
│       └── use_cases/                 # ListServers, AddServer, UpdateServer,
│           └── ...                    # DeleteServer, GetActiveServer,
│                                      # SetActiveServer, TestServerConnection
├── build.yaml                         # explicit_to_json: true
└── pubspec.yaml                       # + json_annotation, patch
```

```dart
abstract interface class ServerRepository {
  Future<List<ServerProfile>> listServers();
  Future<ServerProfile> addServer({required String name, required String url});
  Future<void> updateServer(ServerProfile profile);
  Future<void> deleteServer(String id);
  /// Never null: at least one profile always exists (S6).
  Future<ServerProfile> getActiveServer();
  Future<void> setActiveServer(String id);
  Future<ConnectionTest> testConnection(String url);
}
```

### servers_data

```
features/servers/servers_data/
├── lib/
│   ├── servers_data.dart
│   └── src/repositories/
│       ├── server_repository_impl.dart
│       └── repositories.dart
└── pubspec.yaml   # servers_domain, ollama_client, shared_preferences, uuid
```

- `ServerRepositoryImpl(SharedPreferences prefs, {clientFactory, idGenerator})`
  — injectable transient-client factory and id generator for tests.
- Storage keys: `ollama_servers`, `ollama_active_server_id`, legacy
  `ollama_server_url` (read-only, S2). Seeding validates the legacy URL and
  falls back to `http://localhost:11434`.
- `testConnection(url)` builds a transient `OllamaClient`
  (`requestTimeout: 5s`) → `getVersion()`; maps success to
  `ConnectionTest(reachable: true, version, latency)` and
  `OllamaException`/`TimeoutException` to
  `ConnectionTest(reachable: false, error: e.message)`.
- Tests: `SharedPreferences.setMockInitialValues` + `MockClient` — CRUD,
  active switching, seeding/migration (missing, valid, invalid legacy URL),
  delete-active fallback, delete-last re-seed, testConnection
  success/network/API/timeout.

### servers_presentation

```
features/servers/servers_presentation/
├── lib/
│   ├── servers_presentation.dart
│   └── src/servers/
│       ├── bloc/                      # ServersBloc + events + state
│       └── views/
│           ├── servers_screen.dart    # composition root (repository,
│           │                          #   onActiveChanged, footer slot)
│           ├── servers_view.dart      # list + app bar + add action
│           ├── server_card.dart       # name, url, status line, actions
│           ├── server_edit_dialog.dart# name/url + inline Test (S7)
│           ├── server_delete_confirmation.dart
│           └── views.dart
└── pubspec.yaml   # flutter_bloc, servers_domain, patch
```

**Events:** `ServersLoadRequested`, `ServerTestRequested(id)`,
`ServerSubmitted({id?, name, url})`, `ServerDeleteConfirmed(id)`,
`ServerActivateRequested(id)`

**State:** `isLoading`, `error`, `servers`, `activeId`,
`statuses: Map<String, ConnectionStatus>` (checking/success/failure, S8),
`testingId`, `deletingId`, `isSaving` — `copyWith` via `patch`.

**UI flow:** load → list profiles, auto-test all (S8) → each card shows
name, URL, an "Active" marker, and a status line ("Ollama 0.40.11 · 23 ms" /
error / spinner); actions: activate (disabled when active), retest, edit,
delete. Add/edit via dialog with inline Test. Activating calls
`SetActiveServer`, then a `BlocListener` fires `onActiveChanged` so the app
reloads dependencies in place (S10).

### App wiring

- `route_names.dart`: `@Route('servers') abstract class Servers {}` +
  `dart run build_runner build`.
- `app.dart` / `router.dart`: `ValueNotifier<AppDependencies>` holder,
  router built once, route builders wrapped in `ValueListenableBuilder`
  (S10). `AlpacaApp.deps` seeds the notifier.
- `AppDependencies`: gains `serverRepository`; `create()` builds
  `ServerRepositoryImpl(prefs)`, resolves `serverUrl` from
  `getActiveServer()`, keeps one shared `OllamaClient` for chat + models
  (S3). `serverUrlKey`/`defaultServerUrl` move to `servers_data`.
- `home_view.dart`: "Servers — Manage Ollama connections" tile; app-bar
  action navigates to the servers route; `onDependenciesChanged` removed.
- `server_settings_dialog.dart`: deleted; its proxy half becomes an
  app-level `WebProxyEditor` injected as the servers-screen footer (web
  only, S11); its URL validation moves into `ServerEditDialog`.
- `app_test.dart`: settings-dialog tests are replaced — navigate to servers,
  switch active server with a fake repository and assert the route survives
  the dependency reload; URL-validation tests move to servers_presentation.
- `scripts/verify.sh`: add the three servers packages.

---

## Dependencies (pubspec deltas)

```yaml
# servers_domain: + json_annotation ^4.9.0, patch ^1.0.1
#                 dev: + build_runner, json_serializable, flutter_lints
# servers_data:   + ollama_client (path), uuid ^4.6.0, patch ^1.0.1
#                 - http
# servers_presentation: + patch ^1.0.1
#                 - servers_data, - simple_routes
# apps/alpaca_app: + servers_* already present; no new external deps
```

Root `pubspec.yaml` overrides already cover the servers packages.

---

## Implementation Phases

### Phase 0: ollama_client getVersion
**Status:** Done
**Scope:** `OllamaVersionDto`, `getVersion()`, tests.
**Validation:** `cd shared/ollama_client && flutter analyze && flutter test`

### Phase 1: servers_domain (+ skeleton pubspec fixes)
**Status:** Done
**Scope:** profile/connection models, repository interface, 7 use cases,
unit tests; corrected pubspecs for all three packages; root overrides verified.
**Validation:** `cd features/servers/servers_domain && flutter analyze && flutter test`

### Phase 2: servers_data
**Status:** Done
**Scope:** prefs-backed repository, seeding/migration, transient-client
connection test, tests.
**Validation:** `cd features/servers/servers_data && flutter analyze && flutter test`

### Phase 3: servers_presentation
**Status:** Done
**Scope:** bloc (load/test-all/add/edit/delete/activate), views, widget
tests with a fake repository (controllable test results, error injection).
**Validation:** `cd features/servers/servers_presentation && flutter analyze && flutter test`

### Phase 4: app wiring
**Status:** Done
**Scope:** dependency-holder refactor (S10), route + codegen, Home tile,
dialog removal + proxy footer, `AppDependencies` via active profile, app
tests, verify.sh.

Implementation notes:
- `AlpacaApp` gained an optional `depsFactory` test seam so the reload path
  stays hermetic in widget tests (the plan's "switch with a fake
  repository" app test); production uses `AppDependencies.create`.
- Feature screens are keyed on the `AppDependencies` instance in the
  router's `ValueListenableBuilder`s so a reload remounts them with fresh
  repositories; the router itself is built and disposed once.
**Validation:** `cd apps/alpaca_app && flutter analyze && dart run build_runner build && flutter test`

### Phase 5: verification & docs
**Status:** Done (automated verify green; live smoke run headless on 2026-11-05 against Ollama 0.40.11 — `getVersion` answered live and a closed port surfaced a readable `OllamaNetworkException`; `flutter build web` compiles; interactive browser pass and multi-platform smoke deferred, same as chat/models)
**Scope:** `./scripts/verify.sh`; live manual pass (`ollama serve` —
seeded migration, add a second profile pointing at a closed port, test both,
switch active, confirm chat/models retarget); design-doc phase statuses
de-staled (Phases 1–2 say "Planned" today); AGENTS.md feature table.
**Validation:** the `VERIFICATION COMMAND` above.

Suggested commits: `feat(ollama_client): add getVersion for connection checks`
→ `feat(servers_domain): profiles, repository contract, and use cases` →
`feat(servers_data): prefs-backed profiles with seeding and connection tests`
→ `feat(servers_presentation): servers screen with status, edit, and switching`
→ `feat(app): wire the servers route and in-place dependency reload` →
`docs(plan): mark server management complete`.

---

## Test Plan

- **Client:** getVersion success / HTTP error / transport failure.
- **Domain:** profile JSON round-trip + copyWith; use cases over a fake repository.
- **Data:** CRUD; seeding (missing/valid/invalid legacy URL); delete-active
  fallback; delete-last re-seed; active-id fallback when it points nowhere;
  testConnection success (version + latency) / network / API / timeout.
- **Bloc:** load + auto-test-all statuses; retest; add/edit validation
  pass-through; delete confirm; activate emits and exposes the change.
- **Widget:** list renders profiles with active marker + status lines;
  unreachable shows the client's message; edit dialog tests inline and saves;
  delete confirmation; activate fires `onActiveChanged`.
- **App:** navigate to servers; switching active server keeps the route and
  swaps repositories (fake repository + prefs mock).

---

## Acceptance Criteria

**Phase 3 complete when:**
- [x] Multiple server profiles: add, edit, delete (confirm-first)
- [x] Exactly one active server; quick switch retargets chat + models
- [x] Connection test shows Ollama version + latency, or a readable error
- [x] Status indicator per profile on screen load, manual retest per row
- [x] Legacy `ollama_server_url` migrates once; localhost default always exists
- [x] Switching preserves the current route (no reset to Home)
- [x] Web-fetch proxy setting still editable (web builds)
- [x] `flutter analyze` + tests green for every package incl. servers_*
- [ ] Works on web, iOS, and Android platforms (web build compiles; multi-platform smoke remains the standing deferral, same as chat/models)

---

## Risks & Mitigations

| Risk | Mitigation |
|------|------------|
| S10 holder refactor touches working chat/models wiring | Behavior-preserving; app tests cover navigation + reload before/after; small diff confined to `app.dart`/`router.dart` |
| Migration corrupts or strands a legacy URL | Seed validates (absolute http(s)); invalid → localhost default; legacy key left untouched as fallback evidence |
| Unreachable hosts stall the status sweep | Transient clients with a 5s `requestTimeout`; tests run concurrently; failures render as status, never block the list |
| Switching mid-pull/mid-chat orphans streams | Dependency reload disposes screens; blocs' `close()` cancels subscriptions (already tested in models/chat). Document: switching aborts in-flight pulls |
| Web CORS to LAN servers | Same as models: `ollama serve` allows `*` by default; `OLLAMA_ORIGINS` documented |
| Skeleton pubspecs drift from conventions | Phase 1 rewrites all three to match chat/models (patch, json_serializable, barrel + `src/` layout, no Flutter in domain/data) |

---

## Open Questions (for plan review)

1. **Shared widgets at the third use.** Delete-confirmation dialog, error
   banner, and empty state now appear in chat, models, and (soon) servers.
   Promote them to `shared/ui_kit` in this phase, or keep per-feature copies
   and promote later? *Recommendation: later — keep Phase 3 focused; note it
   as a ui_kit follow-up.*
2. **Auto-test every profile on load** (S8) pings all servers each time the
   screen opens. Fine for a handful of profiles; if that ever feels slow we
   can test only the active profile + on-demand. *Recommendation: keep
   test-all, 5s timeout bounds it.*
