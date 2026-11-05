---
title: "feat: Alpaca Model Management Phase 4 - Presentation (Prep)"
type: feat
date: 2026-11-04
status: planned
---

# Alpaca Model Management Phase 4 - Presentation (Prep)

**Parent Plan:** [Model Management Feature (Phase 2)](./2026-11-04-feat-model-management.md) — implements its **Phase 4** and closes out **Phase 5**.

---

## Current State (verified 2026-11-04)

| Piece | Status |
|-------|--------|
| `models_domain` | ✅ Done — `OllamaModel`/`ModelDetails`/`PullProgress`, `ModelRepository` interface, `ListModels`/`PullModel`/`DeleteModel` use cases, tests green |
| `models_data` | ✅ Done — `ModelRepositoryImpl` over the shared `OllamaClient`, mapper, tests green (**parent doc still says "Not started" — housekeeping**) |
| `models_presentation` | ❌ Not started — no package |
| App wiring | ❌ No `Models` route in `route_names.dart`, no models tile in `HomeView`, `AppDependencies` builds no `ModelRepository` |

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

1. [ ] `models_presentation` package scaffold (pubspec: `flutter_bloc`, `models_domain`) + root pubspec override
2. [ ] `ModelsBloc` — events/state per blueprint: load (+ error copy), search filter (client-side, case-insensitive over name/family/params/quantization), pull flow (progress samples → speed/ETA getters), cancel (subscription cancel), delete, reload-after-pull — bloc tests with a fake `ModelRepository` (controllable pull stream, error injection)
3. [ ] Views — `ModelsScreen` (composition root: builds use cases from injected repository), `ModelCard`, `ModelPullBar`, `PullProgressView` (%, speed, ETA, cancel), `DeleteConfirmation` dialog — widget tests
4. [ ] App wiring — `Models` route annotation + `dart run build_runner build`, router entry, HomeView tile, `AppDependencies` model repository, app pubspec deps — app tests updated
5. [ ] Phase 5 close-out — full `./scripts/verify.sh`, parent doc statuses corrected (Phase 3 → Done, Phase 4 → Done), manual web pass checklist run (list, search, pull with progress + cancel, delete, no-server error state), AGENTS.md feature table updated

Suggested commits: `feat(models_presentation): bloc for list, search, pull, and delete` → `feat(models_presentation): models screen with cards, pull bar, and progress` → `feat(app): wire the models route and repository` → `docs(plan): mark model management phases complete`.

## Test plan

- **Bloc:** load success/error, search filter, pull emits progress then completes then reloads the list, cancel cancels the subscription, delete flow, friendly error copy for network/API failures.
- **Widget:** cards render name/details/size, search filters live, pull bar disabled during an active pull, progress card shows %/speed/ETA and cancel, delete confirmation flow, error state with retry.

## Acceptance (Phase 2 complete when)

- [ ] List models with details on the connected server
- [ ] Search/filter models
- [ ] Pull by name with live progress (%, speed, ETA)
- [ ] Cancel an ongoing download
- [ ] Delete with confirmation
- [ ] Graceful error states (no server, unknown model, network failure)
- [ ] `flutter analyze` + tests green for every package; manual web pass done
- (Multi-platform smoke remains the standing deferral, same as chat)
