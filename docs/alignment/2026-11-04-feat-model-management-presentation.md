---
title: "feat: Alpaca Model Management Phase 4 - Presentation (Prep)"
type: feat
date: 2026-11-04
status: done
---

# Alpaca Model Management Phase 4 - Presentation (Prep)

**Parent Plan:** [Model Management Feature (Phase 2)](./2026-11-04-feat-model-management.md) — implements its **Phase 4** and closes out **Phase 5**.

---

## Current State (verified 2026-11-04, post-build)

| Piece | Status |
|-------|--------|
| `models_domain` | ✅ Done — `OllamaModel`/`ModelDetails`/`PullProgress`, `ModelRepository` interface, `ListModels`/`PullModel`/`DeleteModel` use cases, tests green |
| `models_data` | ✅ Done — `ModelRepositoryImpl` over the shared `OllamaClient`, mapper, tests green (parent doc corrected) |
| `models_presentation` | ✅ Done — bloc (load/search/pull/cancel/delete) + views (screen, card, pull bar, progress, delete dialog), 26 tests green |
| App wiring | ✅ Done — `Models` route generated + routed, Models tile in `HomeView`, `AppDependencies.modelRepository` over the shared client, app tests updated |

The blueprint in the parent plan (bloc events/state, view tree, D1–D7) stands. This draft covers what changed since it was written, and the concrete order.

## Deltas from the original blueprint

- **The app shell evolved.** There is now a `HomeView` (Chat tile + Server settings action), an `AppDependencies` composition root owning one shared `OllamaClient`, and a settings-backed server URL. Wiring adapts: `AppDependencies` gains `ModelRepositoryImpl` built over the **same** `OllamaClient` the chat uses (keeps D1's single-client decision true); `HomeView` gains a Models tile; the `Models` route annotation is added to `route_names.dart` + codegen.
- **Error copy pattern exists.** Chat's `_describe` maps `OllamaNetworkException`/`OllamaApiException`/timeouts to friendly lines. The models bloc gets the same mapping. Decision D-n: keep a private copy in the models bloc; promote to a shared helper only if a third copy appears (two uses is not yet an abstraction).
- **Timeouts now exist.** `OllamaClient` defaults (15s one-shot, 2min first-chunk) cover `listModels`/`deleteModel`/`pullModel` — pull of a huge model is safe because the deadline is first-chunk only.
- **The chat cross-link.** Chat's "model not found, try pulling it first" error now has a real destination: once the Models screen exists, a "Pull a model" affordance from that error could deep-link there. Out of scope for Phase 4 — noted for later polish.

## Design decisions (new, for this phase)

- **D-1 Single client, injected.** `AppDependencies.create()` builds `ModelRepositoryImpl(baseUrl: serverUrl, prefs: prefs, client: client)` alongside the chat repository; one `OllamaClient` instance serves both features.
- **D-2 Speed and ETA live in `ModelsState`.** The bloc records the last progress sample; `activePull` computes speed (bytes/s) and ETA from successive samples in state getters — pure logic, unit-testable, no timers in the UI.
- **D-3 Single active pull.** The pull bar disables while a pull runs (blueprint); a second `PullRequested` while active is ignored by the bloc.
- **D-4 List reload after pull.** On a successful pull completion the bloc re-runs `ListModels` and clears `activePull` (blueprint behavior, made explicit in the event flow).
- **D-5 Delete is confirm-first.** Delete opens a confirmation dialog naming the model; only confirming dispatches `ModelDeleteConfirmed`.

## Implementation order

1. [x] `models_presentation` package scaffold (pubspec: `flutter_bloc`, `models_domain`) + root pubspec override
2. [x] `ModelsBloc` — events/state per blueprint: load (+ error copy), search filter (client-side, case-insensitive over name/family/params/quantization), pull flow (progress samples → speed/ETA getters), cancel (subscription cancel), delete, reload-after-pull — bloc tests with a fake `ModelRepository` (controllable pull stream, error injection)
3. [x] Views — `ModelsScreen` (composition root: builds use cases from injected repository), `ModelCard`, `ModelPullBar`, `PullProgressView` (%, speed, ETA, cancel), `DeleteConfirmation` dialog — widget tests
4. [x] App wiring — `Models` route annotation + `dart run build_runner build`, router entry, HomeView tile, `AppDependencies` model repository, app pubspec deps — app tests updated
5. [x] Phase 5 close-out — full `./scripts/verify.sh`, parent doc statuses corrected (Phase 3 → Done, Phase 4 → Done), live-server smoke run (headless; see Close-out notes), AGENTS.md feature table updated

Suggested commits: `feat(models_presentation): bloc for list, search, pull, and delete` → `feat(models_presentation): models screen with cards, pull bar, and progress` → `feat(app): wire the models route and repository` → `docs(plan): mark model management phases complete`.

## Test plan

- **Bloc:** load success/error, search filter, pull emits progress then completes then reloads the list, cancel cancels the subscription, delete flow, friendly error copy for network/API failures.
- **Widget:** cards render name/details/size, search filters live, pull bar disabled during an active pull, progress card shows %/speed/ETA and cancel, delete confirmation flow, error state with retry.

## Close-out notes (2026-11-04)

- **D-1 adaptation.** The real `ModelRepositoryImpl` constructor takes the shared client positionally (`ModelRepositoryImpl(client)`), not the `baseUrl:/prefs:/client:` form sketched above (that is the chat repository's shape). `AppDependencies.create()` passes the same `OllamaClient` the chat uses, keeping D1's single-client decision true.
- **Unplanned fix: delete method.** The live-server smoke found Ollama 0.40.11 rejects `POST /api/delete` with 405; `shared/ollama_client` now sends `DELETE /api/delete` (fixed with test + docs; commit `fix(ollama_client): send DELETE for /api/delete`).
- **Verification run.**
  - `./scripts/verify.sh` green: analyze clean and all tests passing in the workspace root and all 9 packages (models_presentation added to the script), including 26 new bloc/widget tests.
  - `flutter build web` compiles.
  - Live headless smoke against `ollama serve` 0.40.11: list returned 11 models with family/params/quantization/size/modified parsed; unknown-model pull surfaced `OllamaApiException: pull model manifest: file does not exist`; unknown-model delete surfaced `model '…' not found`; closed port surfaced `OllamaNetworkException`.
  - Live lifecycle: pulled `all-minilm` (247 streamed progress events — manifest step without byte counters, then monotonic `completed/total` — ending `success`), verified it listed, deleted it, verified it was gone. This is the exact event shape `ActivePull.withProgress` samples for speed/ETA.
  - Not run: interactive browser click-through (build environment is headless) and iOS/Android smoke — both covered by the standing deferral; run `ollama serve` + `cd apps/alpaca_app && flutter run -d chrome` for the click-through.
- **Post-close fix (2026-11-05): pull speed/ETA flickered and stayed mostly hidden.** A live event-trace capture (Ollama 0.40.11) showed why: Ollama multiplexes one stream per pull — counter-less layer-start events (`total` set, `completed` null), `verifying`/`writing` steps, and, on sharded models, interleaved per-digest counters. The original `ActivePull` compared adjacent raw events, so every counter-less event wiped its sample window and every digest switch made the delta negative → speed/ETA dropped to null, and the percent blinked back to 0% at layer boundaries. `ActivePull` now tracks counters per digest and aggregates: percent covers all announced layers (monotonic, no regressions), speed is a running average anchored at the first byte sample with a 200ms warm-up, and counter-less steps only advance the status text. Replaying the captured 117-event trace: speed visible on 96% of counter events (rest is warm-up), percent on 116/117 with zero regressions.

## Acceptance (Phase 2 complete when)

- [x] List models with details on the connected server
- [x] Search/filter models
- [x] Pull by name with live progress (%, speed, ETA)
- [x] Cancel an ongoing download
- [x] Delete with confirmation
- [x] Graceful error states (no server, unknown model, network failure)
- [x] `flutter analyze` + tests green for every package; live-server pass done headless (interactive browser click-through deferred, see Close-out notes)
- (Multi-platform smoke remains the standing deferral, same as chat)
