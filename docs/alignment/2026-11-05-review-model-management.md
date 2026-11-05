---
title: "Review: Alpaca Model Management Feature (Phase 2) & Prep for Phase 3"
type: review
date: 2026-11-05
status: done
---

# Summary of Current Plan

The **Model Management** feature is organized into five implementation phases:

| Phase | Description | Status |
|------|-------------|--------|
| 0 | Shared `ollama_client` package (HTTP client, DTOs, streaming, tests) | **Done** |
| 1 | Minimal app shell (root view, routes, chat stub) | **Done** |
| 2 | `models_domain` – domain entities, repository interface, use‑cases, unit tests | **Done** |
| 3 | `models_data` – mapper + concrete `ModelRepositoryImpl` over `OllamaClient`, tests | **Not started** |
| 4 | `models_presentation` – BLoC, UI, widget tests, wiring into app router | **Not started** |
| 5 | Verification & documentation | **Not started** |

All acceptance criteria for Phase 2 have been satisfied (list, search, pull, cancel, delete – unit‑test coverage). The architecture decisions (single shared client, client‑side filtering, stream‑based cancellation) are clearly documented.

# Open Items / Risks Identified

1. **Dependency Overrides** – The root `pubspec.yaml` must contain overrides for the three model packages (`models_domain`, `models_data`, `models_presentation`). Verify they are present and point to the correct relative paths before Phase 3 begins.
2. **Code‑gen for Routes** – The `Models` route blueprint is defined but not yet generated. Running `dart run build_runner build` after Phase 4 will be required; ensure the blueprint stays in sync.
3. **Error‑Propagation Tests** – Phase 0 tests cover client errors; Phase 3 should also assert that `ModelRepositoryImpl` forwards `OllamaApiException` and `OllamaNetworkException` correctly.
4. **Mapper Completeness** – The DTOs contain fields like `family`, `parameterSize`, `quantization`. Confirm the mapper copies every field and handles nullable values gracefully.
5. **Cancellation Token** – The repository’s `pullModel` stream must expose a `cancel()` method via the subscription. A small integration test that cancels after the first chunk will catch regressions.
6. **Platform Compatibility** – The `ModelRepositoryImpl` must not import any Flutter UI packages. Verify `import 'package:flutter/...';` is absent.

# Next Phase – Phase 3: `models_data`

## Primary Goals
1. Implement `ModelMapper` to translate `OllamaModelDto` → `OllamaModel` and `PullProgressDto` → `PullProgress`.
2. Implement `ModelRepositoryImpl` using `OllamaClient`:
   - `listModels()` → `client.listModels()` + mapping.
   - `pullModel(name)` → `client.pullModel(name)` streaming through mapper.
   - `deleteModel(name)` → `client.deleteModel(name)`.
3. Add comprehensive unit tests:
   - Happy‑path for each method.
   - Error propagation (API error, network error).
   - Stream cancellation test for `pullModel`.
4. Update root `pubspec.yaml` overrides if necessary.
5. Run `flutter analyze` and `flutter test` for the new package.

## Suggested Checklist (add to `docs/alignment/2026-11-05-review-model-management.md`)

- [ ] Create folder `features/models/models_data` with `lib/` and `test/`.
- [ ] Add `model_mapper.dart` implementing mapping functions with null‑safety.
- [ ] Add `model_repository_impl.dart` implementing `ModelRepository`.
- [ ] Write unit tests in `test/model_repository_impl_test.dart` using a fake `OllamaClient` (mock the NDJSON streams).
- [ ] Ensure no Flutter imports in `models_data`.
- [ ] Update root `pubspec.yaml` `dependency_overrides` for `models_data`.
- [ ] Run `flutter analyze && flutter test` locally.
- [ ] Document any new public APIs in `docs/alignment/2026-11-04-feat-model-management.md` under a **Phase 3 Changes** section.

## Immediate Action Items for the Team
1. **Create the package scaffolding** – run `flutter create --template=package features/models/models_data` (or manually add the directory).
2. **Add the mapper stub** – copy the field list from the DTO definitions in `shared/ollama_client/src/dto/model_dto.dart`.
3. **Write a minimal fake `OllamaClient`** for tests (can be a class implementing the same public methods returning predefined streams).
4. **Run the CI lint** – `flutter analyze` should report zero issues before committing.
5. **Schedule a short sync meeting** to agree on test data (sample `ModelDto` JSON) and cancellation behavior.

# Risks & Mitigations for Phase 3

| Risk | Mitigation |
|------|------------|
| Mapper missing a new DTO field introduced in Phase 0 future updates | Add a unit test that asserts all DTO fields are mapped; run a static analysis script that compares DTO vs domain field lists. |
| Fake client does not accurately simulate NDJSON stream errors | Include both successful chunks and a final error chunk in the test stream; verify the repository forwards the exception. |
| Overriding dependencies may cause version conflicts | Keep overrides minimal; run `flutter pub get --dry-run` after changes. |

---

**Prepared by:** Assistant
**Date:** 2026‑11‑05
