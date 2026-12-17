---
title: "refactor: LM Studio-only iPhone app (foundation)"
type: refactor
date: 2026-12-17
brainstorm: docs/brainstorm/2026-12-16-lm-studio-manager-brainstorm-doc.md
---

## refactor: LM Studio-only iPhone app (foundation)

## Overview

This plan covers steps 1-4 of the brainstorm's sequencing: retarget to iOS, delete chat, delete Ollama and discovery, and add the API token. It ships them as five PRs with three device checks on the iPhone. Steps 5 (redesign) and 6 (host companion) get their own plans after this one lands. Step 5 starts in OpenPencil, and step 6 starts with an ADR.

When this plan is done, Alpaca is an iPhone app that manages LM Studio servers through the REST API. It can list servers and models, load a model (with a context length, through the existing load dialog `models_presentation/lib/src/models/views/model_load_dialog.dart`), unload a model, browse the Hugging Face catalog, download models, and authenticate with a bearer token. The screens are the existing Models and Servers screens, with the chat and Ollama parts removed.

## Decision log

Decided by the user on 2026-12-16 and 2026-12-17 (see the brainstorm):

- D1: LM Studio only. Ollama is removed.
- D2: Chat is deleted entirely. That covers sessions, tools, slash commands, `/status`, system prompts, and the web search and proxy settings.
- D3: The target is an iPhone, installed from Xcode under the user's paid account. Web, Firebase and Android are removed.
- D4: Stored Ollama profiles are dropped, not converted.
- D5: A per-server API token is included.
- D6: Subnet discovery is removed. New servers default to LM Studio settings.
- D7: The app keeps the name "Alpaca".

Proposed here; the user can veto any of these at plan review:

- **P1: No seeded server.** Today the repository seeds a `localhost` profile when the list is empty, and re-seeds it after the last delete (`_seed` and `_reseedDefault` in `servers_data/lib/src/repositories/server_repository_impl.dart`). On an iPhone, `localhost` is the phone itself. This plan removes seeding, which means:
  - An empty server list is a valid state.
  - `getActiveServer()` returns `ServerProfile?`.
  - The Models screen shows an empty state that links to Servers.
  - Adding a server when none is active makes it the active one.
- **P2: Address input.** `normalizeServerUrl(input)` applies these rules:
  - Trim the input.
  - If the input has no `://`, prepend `http://` before parsing anything. Do it this early because Dart's `Uri.tryParse` misreads a host with a port. Checked on 2026-12-17 with Dart from Flutter 3.47.8:
    - `bigmac.local:1234` parses with scheme `bigmac.local` and path `1234`.
    - `192.168.1.20:1234` returns `null`.
  - Lower-case the scheme.
  - An `http` address with no explicit port gets `:1234`.
  - An `https` address with no port is left unchanged, because it may sit behind a reverse proxy.
  - An explicit port is always kept.
  - The existing `stripV1Suffix` still runs.

  The URL field shows the hint `bigmac.local or 192.168.1.20`, instead of pre-filling a localhost URL.
- **P3: Keep the stored preference key strings.** Server profiles are stored under `ollama_servers` and `ollama_active_server_id` (`server_repository_impl.dart:13,16`). Renaming those strings would orphan saved servers. The Dart constants get neutral names; the strings stay.
- **P4: No cleanup code for orphaned keys.** The user confirmed on 2026-12-17 that this is the first time the app targets iOS, so no earlier iOS build saved data and there is nothing to clean up. The rest of this entry is kept as the reasoning. The iPhone build has its own storage; web storage does not carry over to iOS. The chat keys (`chat_sessions`, `selected_model`, `selected_model:<url>`, `web_fetch_proxy`, `web_search_provider`, `web_search_exa_key`, `web_search_brave_key`) and `ollama_server_url` only exist if an earlier iOS build saved them. The user is asked about this before PR 3. If such a build did save data, PR 3 adds a one-time removal of those keys by name. It never calls `clear()`; see `lore/gotchas/chat-persistence.md`. This departs on purpose from the brainstorm's "delete them by name" decision: that was written before the move to iOS, when the web build's storage held these keys.
- **P5: Remove `ModelCapabilities`.** With one backend, the flags are constant: no delete, no cancel on pull, and pull and load are supported. The UI stops branching on them. Delete returns with the companion (step 6) as a new, explicit feature.
- **P6: Remove the `unreachableHint` plumbing.** Its only value was the web CORS hint (`apps/alpaca_app/lib/src/app_dependencies.dart:50,121`).
- **P7: Delete the Settings screen and route.** After chat is gone, the screen holds only the web search and web proxy editors (`apps/alpaca_app/lib/src/views/settings_screen.dart`). The token is set per server, in the server edit dialog.

## Proposed Solution

Delivery is five sequential PRs. They touch the same files (`app_dependencies.dart`, the app pubspec, AGENTS.md), so they run one at a time. Each PR's branch is cut from `main` after the previous PR squash-merges. That avoids rebasing a stack after each squash merge.

Device checks: the user deferred all of them on 2026-12-17 to one final pass after PR 5. No LM Studio server is running yet. The final pass runs checks A, B and C in that order. The PRs proceed on automated checks alone.

The deferral has an accepted risk. If iOS blocks plain HTTP to the LAN, that is found only at the end. The fix is an `NSExceptionDomains` entry in `Info.plist` (see check A), which does not touch PRs 2-5's code.

Every PR must pass `./scripts/verify.sh` (`flutter pub get`, `flutter analyze`, `very_good test --recursive`) before review. CI runs on Ubuntu and does not build iOS. Any PR that touches `ios/` also runs `flutter build ios --no-codesign` from `apps/alpaca_app` locally.

### PR 1: `build: retarget the app to iOS only` (then device check A)

Platform:
- Edit `apps/alpaca_app/ios/Runner/Info.plist`:
  - Add `NSLocalNetworkUsageDescription`, for example: "Alpaca connects to LM Studio servers on your local network."
  - Add `NSAppTransportSecurity` → `NSAllowsLocalNetworking = true`. This is insurance only. The app's `package:http` client uses dart:io on iOS, so whether ATS applies is unconfirmed (see the brainstorm).
- Delete `apps/alpaca_app/web/` and `apps/alpaca_app/android/`.
- Delete `firebase.json`, `.firebaserc`, `.github/workflows/deploy-web.yml` and `.github/workflows/preview.yml`. `.firebase/` is untracked (it is ignored at `.gitignore:60`).
- Remove the Android lines in `.gitignore`. Keep `.firebase/` (line 60): a local, untracked `.firebase/` cache exists in the main worktree. The main session deletes that directory after PR 1 merges, and a later PR removes the ignore line. Remove the `android/` and `web/` excludes in the root `analysis_options.yaml` and in `features/models/models_data/analysis_options.yaml`.
- Update the "Deploy web" comment in `release-please.yml`.
- `ci.yml` has no web steps. On 2026-12-17, `gh api repos/andyhorn/alpaca/branches/main/protection` exited 1 with HTTP 403 "Upgrade to GitHub Pro or make this repository public to enable this feature." Branch protection isn't available on this private repo, so no required check can block once these workflows are removed.
- Remove `lmStudioCorsHint` and all `unreachableHint` plumbing (P6):
  - `shared/lm_studio_client/lib/src/client/lm_studio_client.dart` (lines 23, 45, 273, 285), plus the `hint` on `errors/lm_studio_exception.dart`.
  - `features/servers/servers_data/lib/src/repositories/server_repository_impl.dart` (lines 34-38, 53, 74-85, 172).
  - `apps/alpaca_app/lib/src/app_dependencies.dart` (lines 46-65, 121, 153-158).
  - The tests that pass it: `apps/alpaca_app/test/backend_selection_test.dart`, `servers_data/test/lm_studio_connection_test.dart`, and `lm_studio_client_test.dart`. Delete that file's "no hint text without unreachableHint" case.
- Leave the remaining `kIsWeb` uses in chat code. PR 2 deletes them.

Docs:
- Write `docs/adr/2026-12-16-lm-studio-only-ios-manager.md`, a short first ADR covering D1-D7 in the format `docs/agents/domain.md` asks for (Context, Decision, Consequences).
- AGENTS.md:
  - In Quick Start, replace `flutter run -d chrome` with `flutter run` on a connected iPhone.
  - In the architecture section, the platform-shell mentions become `ios/` only.
  - Remove the LM Studio "Web" bullet and the Hugging Face "web builds call it directly" note.
  - "Target platforms" becomes "iOS".
- README.md:
  - Update the "targeting web, iOS, and Android" line and the `flutter run -d chrome` line.
  - Delete the "Preview deployments" section.

**Device check A** (the user, on the iPhone):
1. Install from Xcode.
2. Open Servers. A fresh iOS install already has the seeded `localhost` profile (seeding is removed in PR 4). It is an Ollama profile, and a profile's backend cannot be changed after creation (AGENTS.md "Backend choice"). So add a new **LM Studio** server at `http://bigmac.local:1234` and make it active.
3. The Local Network prompt appears. Allow it.
4. If the first request fails right after the prompt, retry once before drawing conclusions.
5. Models should list the server's models. Load one with a context length, then unload it.

This settles the ATS question. If a retry still fails with an insecure-HTTP error, add an `NSExceptionDomains` entry for `bigmac.local` (with `NSExceptionAllowsInsecureHTTPLoads`), then re-check before PR 2 starts.

### PR 2: `refactor: remove the chat feature`

Packages:
- Delete `features/chat/chat_domain`, `chat_data` and `chat_presentation`.
- Remove them from the root `pubspec.yaml` workspace list and from `apps/alpaca_app/pubspec.yaml`. Also remove `path_provider` from the root `pubspec.yaml` (line 20) if nothing else imports it; `chat_data` was its only user.

App:
- Remove the `Chat` and `ChatSession` routes in `routes/route_names.dart`, then regenerate with `dart run build_runner build --delete-conflicting-outputs`.
- In `router.dart`, remove the Chat route builders and the `onOpenPrompts` wiring (around line 151).
- Remove the Chat tile in `home_view.dart`.
- In `app_dependencies.dart`, remove the chat repository, chat backends and tools.
- Delete `system_prompt_resolver.dart`.

Settings (P7):
- Delete `settings_screen.dart`, `web_search_editor.dart` and `web_proxy_editor.dart`.
- Delete the `Settings` route and the home Settings button.
- Delete the web search and proxy key constants.
- Delete `scripts/cors_proxy.dart`, the web CORS dev proxy for `web_fetch`.

System prompts (these live outside `features/chat`):
- In `servers_domain`, delete:
  - `SystemPromptConfiguration`
  - `get_system_prompt_configuration.dart`
  - `get_system_prompt_for_model.dart`
  - `update_system_prompt_configuration.dart`
- In `servers_domain`, remove `ServerProfile.prompts` and regenerate `server_profile.g.dart`.
- In `servers_presentation`, delete `system_prompt_settings_dialog.dart` and the `system_prompt_settings_*` bloc files.
- Remove the `onOpenPrompts` parameter from `ServersScreen` (`servers_screen.dart:19,31`) and `ServersView`, and the entry point on `server_card.dart`. Update `servers_presentation/test/servers/views/servers_view_test.dart` (the `onOpenPrompts` cases, around lines 377-397).
- Stored JSON that still has a `prompts` key decodes fine: `servers_domain/build.yaml` sets only `explicit_to_json`, so unknown keys are ignored. Add a test that decodes a profile JSON containing `prompts`.

Tests:
- Delete `apps/alpaca_app/test/web_proxy_editor_test.dart`, `web_search_editor_test.dart`, `settings_screen_test.dart` and `system_prompt_resolver_test.dart`.
- Remove the chat and settings cases from `app_test.dart` and `screenshots/screenshots_test.dart`.

Docs:
- In AGENTS.md, remove the system-prompt paragraph in "Ollama HTTP" and the Chat row in the Features table.
- Leave the chat boards in `design/`; step 5's redesign removes them.
- Leave `docs/alignment/*chat*` and `docs/plan/2026-11-12-*` as history.

Checks:
- `./scripts/verify.sh` passes.
- `flutter build ios --no-codesign` passes. Removing plugins changes `ios/Runner/GeneratedPluginRegistrant.m`.
- The `ffca-layer-auditor` agent reports no violations.

### PR 3: `refactor: remove Ollama and server discovery`

P4 is settled: no earlier iOS build exists (user, 2026-12-17), so this PR adds no key cleanup.

Ollama:
- Delete `shared/ollama_client`. Remove it from the workspace and from the pubspecs of the app, `models_data`, `models_presentation` and `servers_data`. `flutter analyze` must show no dangling imports.
- Remove the LM Studio chat code, which lost its only consumer in PR 2 (D2):
  - `LmStudioClient.chat`, `_streamChat`, `_runChat` and `SseParser`
  - the chat DTOs and their tests and fixtures
  - the `chat` mention in AGENTS.md "LM Studio HTTP"
- Remove the `.firebase/` line from `.gitignore`. The local cache was deleted after PR 1.
- In `models_data`:
  - Delete the Ollama `model_repository_impl.dart` and the Ollama paths in `model_mapper.dart`.
  - Drop the Ollama branch of `pullFromHuggingFace` (`hf.co/{repo}:{quant}`).
- Remove `ModelCapabilities` (P5) from `models_domain`, `models_data` and `models_presentation` (`models_bloc.dart`, `models_state.dart` and the views). The UI no longer offers Delete or a pull Cancel, and keeps **Stop watching**.
- In `servers_domain`, delete `backend_type.dart`, `ServerProfile.backendType` and `urlAfterBackendSwitch`.
- In `servers_presentation`, delete `backend_selector.dart` and the backend label on `server_card.dart` and `connection_summary.dart`. Delete these tests, which become obsolete once `BackendType` is gone:
  - `server_backend_test.dart`
  - `servers_domain/test/backend_type_test.dart`
  - `apps/alpaca_app/test/backend_selection_test.dart`
  - the backend cases in the other tests
- Interim defaults until PR 4. Seeding (`defaultServerUrl` in `server_repository_impl.dart`, used by `_seed` and `_reseedDefault`) and the edit dialog's error text and hint (`server_edit_dialog.dart:90,198`, plus the `_backendType = .ollama` field at :65) read `BackendType.*.defaultUrl` today. Replace those reads with one constant, `lmStudioDefaultUrl = 'http://localhost:1234'`, in `server_url.dart`. PR 4 then removes the seeding and the hint's use of the constant.
- **Stored Ollama profiles (D4).** `_load()` reads each raw JSON map *before* `ServerProfile.fromJson`, and skips an item only when `backendType` is explicitly `"ollama"`. An item with no `backendType` is kept: it was written by the new code, which no longer writes the key.
  - Do not skip on a missing key. After this PR, every `_persist` writes profiles without it, so skipping on a missing key would delete every saved server on the next launch.
  - Tests:
    - An explicit `ollama` item is dropped.
    - An `lmStudio` item is kept.
    - A keyless item is kept.
    - Round trip: load a store holding one `lmStudio` and one `ollama` item, then `addServer`, then load again. Exactly the two LM Studio profiles survive.
    - The existing corrupt-store healing still works.
  - A keyless profile from an Ollama-era iOS build cannot exist, because no earlier iOS build exists (P4).
- In `servers_data`:
  - The connection test uses only `LmStudioClient`. Delete its backend `switch` in `server_repository_impl.dart`. PR 2 already removed `listModelNames`.
  - Rename `serverListKey`, `activeServerIdKey` and the client factory away from "Ollama", keeping the stored strings (P3).
- In `app_dependencies.dart`, delete the backend `switch` and `_ollamaRepository`.

Discovery (D6):
- Delete, along with their exports and tests:
  - `network_discovery_service.dart`
  - `discovered_server.dart` and its `.g.dart`
  - `discovery_use_cases.dart`
  - the `server_discovery_*` bloc files
  - `server_discovery_screen.dart`
  - the entry point in `servers_view.dart`
- Delete `testServerReachability` from the repository interface and the fakes.
- Remove `lan_scanner` and `network_info_plus` from `servers_data/pubspec.yaml` (lines 23-24). `network_info_plus` is a native iOS plugin, so this changes `GeneratedPluginRegistrant.m`.

Docs:
- AGENTS.md:
  - Retitle it from "Alpaca Ollama Client".
  - Delete the "Ollama HTTP" and "Ollama API Endpoints Used" sections.
  - Remove "Backend choice" from "LM Studio HTTP".
  - Remove the Ollama sentence from "Pulling a catalog model".
- README.md: rewrite the intro and the Run section for LM Studio.

Checks:
- `./scripts/verify.sh` passes.
- `flutter build ios --no-codesign` passes.
- `ffca-layer-auditor` is clean.

### PR 4: `feat(servers): default new servers to LM Studio` (then device check B)

Address input (P2):
- Add `normalizeServerUrl` to `servers_domain/lib/src/models/server_url.dart`.
- Unit-test every case below. A naive implementation can produce garbage like `http://bigmac.local:1234:1234`, so test each case for it.

| Input | Saved as |
|---|---|
| `bigmac.local` | `http://bigmac.local:1234` |
| `bigmac.local:5000` | `http://bigmac.local:5000` |
| `192.168.1.20` | `http://192.168.1.20:1234` |
| `192.168.1.20:1234` | `http://192.168.1.20:1234` |
| `http://bigmac.local` | `http://bigmac.local:1234` |
| `HTTP://bigmac.local` | `http://bigmac.local:1234` |
| `https://lm.example.com` | `https://lm.example.com` |
| `http://bigmac.local:1234/v1` | `http://bigmac.local:1234` |
| `  bigmac.local  ` | `http://bigmac.local:1234` |
| `[fe80::1]` | `http://[fe80::1]:1234` |
| empty, or `http://` | rejected by `isValidServerUrl` |

- In the edit dialog, normalize the address before validating and saving.
- The hint (`server_edit_dialog.dart:198`) becomes `bigmac.local or 192.168.1.20`.
- The validation error example (`:90`) becomes "Enter a host name or address, e.g. bigmac.local". No `localhost` example remains.

No seeded server (P1):
- Remove `_seed`, `_reseedDefault`, `legacyServerUrlKey` and the interim seed constant from PR 3.
- Rewrite the tests in `servers_data/test/.../server_repository_impl_test.dart` that depend on seeding: the corrupt-store tests (around lines 109-128) and the seeding tests (around lines 256-328). After this PR, "healing" a corrupt store means `listServers()` returns an empty list. The next write then replaces the corrupt value.
- Make `getActiveServer()` return `ServerProfile?`. Update the repository interface, `GetActiveServer`, `servers_bloc.dart:45,231`, `app_dependencies.dart`, and every fake:
  - `servers_domain/test/use_cases_test.dart`
  - `servers_data/test/support/fake_server_repository.dart`
  - `servers_presentation/test/support/fake_server_repository.dart`
  - `apps/alpaca_app/test/app_test.dart`
  - `apps/alpaca_app/test/screenshots/screenshots_test.dart`
- Deleting the last server leaves the list empty, with no active ID.
- `addServer` in the repository sets the new profile as active when no active profile exists.
- `ServersBloc._onAddSubmitted` (`servers_bloc.dart:151-169`) appends the new server but never sets `activeId`. When `state.activeId` is null, it must set `activeId` to the new server's id in the same `emit`.
- The `ServersScreen` `listenWhen` (`servers_screen.dart:47-50`) must also fire when the active profile goes from none to some. Today it requires `previous.activeId != null`, so adding the first server would never rebuild `AppDependencies`. It must still not fire on the initial load: `servers_view_test.dart` asserts `changed == 0` after loading.
- Tests:
  - A bloc test: start empty, submit an add, and check that `activeId` equals the new id.
  - A widget test: start empty, add a server, and check that `onActiveChanged` fires exactly once and the Active marker shows.
- `AppDependencies.modelRepository` becomes nullable. The Models route shows an empty state, "Add an LM Studio server to manage its models", with a button to Servers.

Checks:
- `./scripts/verify.sh` passes.

**Device check B** (the user, after PRs 2-4 merge):
1. The app launches to Home with only Models and Servers.
2. Delete every server. Models shows the empty state.
3. Add `bigmac.local`. It saves as `http://bigmac.local:1234`, and Models lists the models without restarting the app.
4. Force-quit and relaunch. The server is still there.

### PR 5: `feat(servers): LM Studio API token` (then device check C)

Turning on Require Authentication locks out any client that has no token. The user confirmed on 2026-12-17 that no LM Studio server is currently running anywhere, so no other client depends on one.

Setup:
- Add `flutter_secure_storage` to `servers_data`. The latest version is 11.2.0 (pub.dev, checked by the adversary on 2026-12-17). Confirm it supports the project's iOS 15.0 deployment target (`project.pbxproj:462`).
- Its README asks for `keychain-access-groups` in the entitlements. No `.entitlements` files exist in `apps/alpaca_app/ios/Runner`, so create `Runner.entitlements`, wire it through `CODE_SIGN_ENTITLEMENTS` for each build configuration in `project.pbxproj`, and run `flutter build ios --no-codesign`.
- Call `WidgetsFlutterBinding.ensureInitialized()` before the first read.

Storage:
- Store each server's token in the Keychain under a key derived from the profile ID, never in the `ServerProfile` JSON.
- Deleting a server deletes its token. If that delete throws, log it and continue.
- A failed Keychain read means "no token", not a crash.
- iOS Keychain items are widely reported to survive an app uninstall (unconfirmed against Apple's docs). If so, new installs use new profile IDs and old items go unused. That is accepted; there is no cleanup.

UI and wiring:
- The edit dialog gets an optional token field on both add and edit: obscured, with a show toggle. An empty field removes the token.
- Wire the token into `LmStudioClient.tokenProvider` (the parameter already exists, `lm_studio_client.dart:41`, used at `:234`).
- How the token travels:
  - The add and edit events (`ServerAddSubmitted` and the edit event) carry the typed token.
  - On add, the token is stored after `addServer` returns the new profile's ID.
  - `testConnection` takes an optional `token`. Today it takes only `{url, backendType}` (`ServerRepositoryImpl.testConnection`). The add dialog's test passes the typed token, since no ID exists yet.
  - The Servers screen's status checks (`_runTest`, `servers_bloc.dart:103-106`) look up the stored token by profile ID.
- Never log the `Authorization` header or the token.

Errors:
- An authentication failure shows: "LM Studio rejected the token. Check it in Developers → Server Settings → Manage Tokens." The menu path is from lmstudio.ai/docs/developer/core/authentication (fetched 2026-12-17). That page does not say which HTTP status LM Studio returns, so mapping both 401 and 403 is unconfirmed. Device check C step 2 settles it; adjust the mapping and the fixture if the status differs.
- Add a client test for the 401 mapping, using a fixture.

Checks:
- `./scripts/verify.sh` passes.
- `flutter build ios --no-codesign` passes.

**Device check C** (the user):
1. Turn on Require Authentication in LM Studio. Create a token, and give it permission to list, load, unload and download. Tokens carry per-token permissions, so a narrow token would make step 3 fail for the wrong reason.
2. With no token in the app, listing models fails with the auth message.
3. Enter the token. The Servers screen shows the server as reachable, and list, load, unload and download all work.
4. Force-quit and relaunch. The token is still used.
5. Enter a wrong token. The auth message shows.

### Closing step (main session)

Use `/lore:propose` for three lore changes:
- Retire `lore/gotchas/ollama-api.md`.
- Reword `lore/gotchas/chat-persistence.md` into a general rule: never call `clear()` on the shared SharedPreferences store. The rule still protects the server profiles.
- Retire `lore/gotchas/flutter-focus-and-teardown.md`, if it is chat-only.

Batch these into one step instead of spreading them across the PRs.

## Delegation

- **One builder per PR.** Each PR goes to one `builder` agent, in its own isolated worktree. PRs run in order, one at a time, and each PR's branch is cut from `main` after the previous PR merges (see "Delivery" above).
- **Every brief states:**
  - Flutter resolves to `/Users/andrew/fvm/default/bin/flutter` (3.47.8, the version CI pins). `command -v flutter` found it in the agent shell on 2026-12-17. If `flutter` or `very_good` is not found, put `/Users/andrew/fvm/default/bin` on `PATH` and report it, rather than improvising.
  - Do not contact any real model server. bigmac.local and any other LAN host are off limits.
  - Stop and report on ambiguity.
  - Report the actual output of `./scripts/verify.sh`, and of `flutter build ios --no-codesign` when `ios/` changed.
- **Review.** The main session reviews each diff and summarizes it for the user. The user reviews summaries and runs the device checks; they do not have to read the large deletion diffs line by line.

## Rollback

Each PR is a normal squash merge, and `git revert` undoes it. Only PR 3 and PR 4 change how stored data is read:
- PR 3 can drop explicit-Ollama profiles. That is intended.
- PR 4 removes seeding.

Neither deletes LM Studio profiles, and the round-trip test guards this. If saved servers are lost anyway, the recovery is to re-add them by hand: there are one or two, and they are typed in seconds.

## Technical Considerations

- **FFCA.** PR 3 removes the shared-to-shared `ollama_client → utils` edge. The open Rule 2 question still applies to `lm_studio_client → utils`. That is out of scope here.
- **Generated code.** PRs 2-4 change `@JsonSerializable` models and routes. Run `dart run build_runner build --delete-conflicting-outputs` in each affected package, and commit the `.g.dart` files.
- **No iOS build in CI.** Info.plist and entitlements mistakes pass CI. The local `flutter build ios --no-codesign` in PRs 1, 2, 3 and 5, plus device checks A, B and C, cover this.

## Success Criteria

- **S1. Removed code is gone.** The repo has no `web/`, `android/`, `firebase.json`, `.firebaserc`, `scripts/cors_proxy.dart`, `features/chat/`, `shared/ollama_client/` or discovery code. `flutter analyze` is clean, so no dangling imports remain. `grep -ri ollama` over `features/`, `shared/` and `apps/` matches only the kept preference key strings, the explicit-Ollama filter and comments explaining them.
- **S2. Each PR verifies.** `./scripts/verify.sh` passes on each PR.
- **S3. Device check A passes.** The app manages bigmac.local over plain HTTP: list, load with a context length, and unload. Catalog search and download are covered in device check C.
- **S4. Device check B passes.** A bare host adds a working server on port 1234 with no restart. Deleting every server leaves a usable empty state. Servers survive a relaunch.
- **S5. Device check C passes.** A stored token authenticates every call and survives a relaunch, and a bad token gets a clear message.
- **S6. The docs match the app.** The ADR exists, and AGENTS.md and README.md describe an LM Studio-only iOS app.

## Dependencies & Risks

- **No LM Studio server exists yet.** On 2026-12-17 the user said LM Studio is not running anywhere. Every device check needs one: LM Studio with Serve on Local Network turned on. Enable CORS no longer matters, because the app is native. In this plan, `bigmac.local` stands for whichever machine runs it. All device checks wait for one final pass after PR 5 (see "Delivery").
- **ATS or Local Network blocks LAN HTTP (PR 1).** Device check A comes before anything builds on it, and the `NSExceptionDomains` fallback is written down in advance.
- **Xcode signing or device pairing problems** could stall device check A. The project already has a bundle ID and development team set (`project.pbxproj:479,486`). The user confirmed on 2026-12-17 that signing to their iPhone works.
- **Stored-data loss.** This is guarded by the explicit-Ollama-only filter and the round-trip test (PR 3).
- **First-server dead end.** This is guarded by the active-on-first-add rule and the `listenWhen` test (PR 4).
- **Keychain entitlements.** These are planned explicitly in PR 5. A silent "not saved" would show up as a 401 in device check C.
- **User time.** There are three device checks. PR 5 needs the user at the Mac to turn on authentication, and it can wait without blocking anything else. After PR 5, the app does less than before (no chat). The new value comes in steps 5-6.

## References & Research

- Brainstorm: `docs/brainstorm/2026-12-16-lm-studio-manager-brainstorm-doc.md`
- Earlier LM Studio plan (Stage 4, token): `docs/alignment/2026-11-06-feat-lm-studio-support.md`
- LM Studio REST docs: https://lmstudio.ai/docs/developer/rest (fetched 2026-12-16)
- Apple `NSAllowsLocalNetworking`: https://developer.apple.com/documentation/bundleresources/information-property-list/nsapptransportsecurity/nsallowslocalnetworking
- Flutter network policy: https://docs.flutter.dev/release/breaking-changes/network-policy-ios-android
- flutter_secure_storage: https://pub.dev/packages/flutter_secure_storage
