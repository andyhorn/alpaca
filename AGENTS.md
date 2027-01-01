# Alpaca - AGENTS.md

## Quick Start

```bash
cd ~/development/alpaca/apps/alpaca_app
flutter pub get           # Install dependencies
flutter run               # Run the app on a connected iPhone
flutter analyze           # Run lints and static analysis
flutter test              # Run app tests
```

The design file (OpenPencil) is built from `design/`; see `docs/design-system/OPENPENCIL_IMPLEMENTATION.md`.

The repo is a Dart pub workspace: one `flutter pub get` anywhere in it resolves every package against the root `pubspec.lock`. Each package under `features/` and `shared/` owns its tests:

```bash
cd features/models/models_presentation && flutter analyze && flutter test
```

Run every package plus the workspace root with `./scripts/verify.sh`.

## Commit messages and PR titles

Commit messages and PR titles must be
[Conventional Commits](https://www.conventionalcommits.org):

```
<type>(<optional scope>)!?: <description>
```

The single source of truth is
[`config/conventional-commits/types.txt`](config/conventional-commits/types.txt),
enforced by [`scripts/check-conventional-commit.sh`](scripts/check-conventional-commit.sh);
see [`CONTRIBUTING.md`](CONTRIBUTING.md) for the full rules. Do not
re-enumerate the type list here or elsewhere. Example:
`feat(chat): stop a generation in progress`.

Breaking changes use `!` before the colon (`feat!: ...` or
`feat(scope)!: ...`), which is accepted by both commit and PR-title
validation, or a `BREAKING CHANGE:` footer, which is a commit-message-only
form (PR titles are single-line and cannot carry a footer) accepted by the
commit check and rejected by the PR-title check. Either form in a commit
message produces a major version bump.

Agents — including the Foundry builder — are not exempt. Author conforming
commit messages and PR titles, and never rely on squash merging to fix
non-conforming commits: every commit in a PR is checked by the
`Commit messages` CI check. The `PR title` and `Commit messages` checks run
on every PR but are deliberately **not required status checks on `main`**
(human decision, 2027-01-01: branch protection is unavailable on this
private repo's free plan — see
[`docs/verification/branch-protection.md`](docs/verification/branch-protection.md));
this is a settled decision, not a pending action. The
required-status-check portion of issue #62 AC-3 is **waived** by that
decision: the PR-title failure behaviour is implemented and tested, but
no evidence of required status checks on `main` is expected or required
while the waiver stands. Never merge with either check failing. Reversing the decision is a human-only step (GitHub Pro
upgrade or making the repo public, then applying
`docs/verification/branch-protection.json` and confirming with
`scripts/verify-branch-protection.sh`); until that is done and recorded,
do not describe the checks as required. Install the local hook with
`scripts/setup-hooks.sh`; `--no-verify` does not bypass CI or
`./scripts/verify.sh`.

If a commit is rejected by the hook or CI, fix it before pushing or opening
a PR: amend the last commit with
`git commit --amend -m '<conforming message>'`, or reword earlier commits
with `git rebase -i <base-commit>`, then push again.

## Architecture

**FFCA (Feature-First Clean Architecture)** - Monorepo structure:

```
alpaca/
├── apps/alpaca_app/      # Flutter app (routing, DI, entrypoint, iOS shell)
├── features/
│   ├── models/           # Model management feature
│   └── servers/          # Server management feature
├── shared/
│   ├── lm_studio_client/ # LM Studio API client
│   ├── hugging_face_client/ # Hugging Face Hub search client (model catalog)
│   ├── ui_kit/           # Shared UI components
│   └── utils/            # Utility functions
└── docs/alignment/       # Plan files
```

**Dependency flow:** `apps → features → shared` (unidirectional)

**Platform shell:** `ios/` lives in `apps/alpaca_app`. Run, build, and test the app from that directory.

## Features

| Phase | Feature | Status | Docs |
|-------|---------|--------|------|
| 2 | Model Management | Done (models screen; device check deferred) | `docs/alignment/2026-11-04-feat-model-management.md` |
| 3 | Server Management | Done (servers screen; device check deferred) | `docs/alignment/2026-11-05-feat-server-management.md` |
| 4 | Advanced Features | Superseded (LM Studio Stages 0-3 built; server discovery was built and later removed) by the LM Studio-only iOS plan: `docs/plan/2026-12-17-feat-lm-studio-manager-foundation-plan.md` | `docs/alignment/2026-11-06-feat-server-discovery.md`, `docs/alignment/2026-11-06-feat-lm-studio-support.md`, `docs/alignment/2026-11-06-feat-model-context.md` (draft) |
| 5 | Analytics | Future | Context in design doc |
| - | Design migration | Steps P to 4 merged; Step 5 (polish, docs, G1 visual sign-off) in review | `docs/alignment/2026-11-09-feat-design-migration.md` |
| - | Model catalog (Hugging Face search and pull) | In progress (implemented; device check deferred; UNVERIFIED behaviours remain) | `docs/plan/2026-12-17-feat-lm-studio-manager-foundation-plan.md` |

## Key Conventions

1. **No code in `lib/` root** - All code belongs in features or shared packages
2. **Barrel exports** - Use `feature_layer.dart` at `lib/` root, import from `lib/src/`
3. **simple_routes code generation** - Define routes with `@Route()` annotations, run `dart run build_runner build`
4. **State management** - Use `flutter_bloc` with `Event` → `Bloc` → `State` pattern
5. **Testing** - Run `flutter analyze` before `flutter test` to catch issues early
6. **Pattern matching** - Use Dart 3.0+ pattern syntax:
   - `if (value case final MyClass())` - Type matching with destructuring
   - `if (obj?.value case final value?)` - Null-aware value extraction
   - `if (object case MyClass(:final value) when value != null)` - Guard clauses
   - `switch (value) { case MyClass(:final x, :final y): ... }` - Record/class destructuring
7. **Nullable map extension** - Use `.map()` extension for nullable objects:
   ```dart
   // In shared/utils/lib/src/extensions.dart
   extension NullableMap<T> on T? {
     R? map<R>(R Function(T) transform) {
       if (this case final value?) return transform(value);
       return null;
     }
   }
   ```
8. **Enum access** - Use dot-notation (`.value`) for enum values, not `MyEnum.value`

## LM Studio HTTP

- **All LM Studio API calls go through `shared/lm_studio_client`.** `LmStudioClient` exposes `listModels`, `loadModel`, `unloadModel`, `downloadModel`, `downloadStatus`, all on the native `/api/v1` API.
- **Loads re-list:** The LM Studio load response doesn't carry the context length, so `LmStudioModelRepository.loadModel` re-lists models to read it; `ModelsBloc` also refreshes its list after a load, so one load lists twice.
- **Downloads (LM Studio 0.4+):** `POST /api/v1/models/download` starts a server-side job and `GET /api/v1/models/download/status/{job_id}` reports it. `LmStudioModelRepository` polls the job and turns it into `PullProgress`. Starting a download waits up to `longTimeout`, because the server may look up a Hugging Face repo before answering. The job id from the start response is kept, since status replies may leave it out. A 404 on a download start shows the server's own error text when the body has one (an unknown quantization, for example); with no body it falls back to "update to 0.4". On a status check a 404 means the job is gone. Status checks that cannot reach the server are retried up to 5 times in a row before the pull fails; server-answered errors fail at once. `paused` and unknown statuses keep polling. There is no cancel endpoint, so the progress card has no cancel or stop control. Leaving the models screen stops watching and leaves the server downloading, and nothing reattaches to a running job on return. After `completed` the repository emits a `finishing` event (the card says it is waiting for LM Studio to list the model) and then polls `GET /api/v1/models` every 500 ms until a model key that was not listed before the download appears, because LM Studio can report `completed` while the list is still stale (on 2026-12-17 the model appeared somewhere between 0 and 24 s later; the exact delay is unknown). The wait is capped at about 30 s, checked between listings, so it can run over by one listing request; on timeout or an unreadable listing it emits success anyway, and a model that is still not listed then needs a manual refresh. A download that adds no new key (a second quantization of a listed model, or an embedding model, which `listModels` drops) always waits the full cap. `already_downloaded` skips the wait. The byte counter field names in `DownloadJobDto` are UNVERIFIED against the docs or a live server; parsing accepts several names and degrades to an indeterminate bar.
- **Errors:** `LmStudioException` subtypes implement the neutral `BackendException` types in `shared/utils`; presentation code uses `describeBackendError` and never imports a client package. A 200 can still be a failure: an error body on a one shot call.
- **API token:** the token is optional and is saved in the iOS Keychain through `flutter_secure_storage` (`SecureTokenStore` in `servers_data`), under the key `lm_studio_token:<profile id>`. It is never written to the `ServerProfile` JSON in SharedPreferences. Keychain writes need the `keychain-access-groups` entitlement in `apps/alpaca_app/ios/Runner/Runner.entitlements`, wired by `CODE_SIGN_ENTITLEMENTS` in all Runner build configurations; whether a write fails loudly or silently without it is unconfirmed until the on-device check. A failed read means no token, and a failed delete on server removal is logged and ignored. `AppDependencies.create` passes the active profile's token to `LmStudioClient.tokenProvider`; status checks read it by profile id. On edit the dialog pre-fills the token and sends it only if the user touched the field (empty removes it, untouched keeps it). 401, 403 and any error body with `"code":"invalid_api_key"` map to `LmStudioAuthException`. 401 for a missing or malformed token was confirmed against a live server on 2026-12-17; a well-formed but invalid or revoked token, and 403 for a permission-limited token, are unverified. The one exception is a download job in a 200 from a download endpoint: no such body has been seen, its error is assumed (unverified) to be about the download rather than the token, and `DownloadJobDto` replaces that error's text with fixed text. LM Studio echoes the first characters of a malformed token in its error message, so the app shows fixed text only: one message when no token was sent, another when a token was rejected. Never log the token or the `Authorization` header.
- **Model ids:** `listModels` drops embedding models, because the app manages language models only, and lists loaded models first. A `key:2` style id is a second loaded instance.

## Hugging Face HTTP

- **All Hugging Face calls go through `shared/hugging_face_client`.** `HuggingFaceClient` exposes `searchModels` (`GET /api/models?filter=gguf`) and `listFiles` (`GET /api/models/{id}/tree/main?recursive=true`). Both are public and need no token.
- **Catalog:** `HuggingFaceCatalogRepository` implements the domain `ModelCatalogRepository`. `CatalogMapper.quantizationsFromFiles` groups GGUF files by the quantization in their names (falling back to the parent folder name), upper-cases labels, sums shards, and skips `mmproj-*`, `mtp-*` and imatrix files as entries. A draft (`mtp-*`) file that shares a quantization's label sets `hasDraftFile` on it and the picker warns, because LM Studio may pick the file from the label alone and download the draft (UNVERIFIED: its selection rule is undocumented; one `Q8_0` pick left an `mtp-*-q8_0.gguf` on disk). `listFiles` follows the Hub's `Link: rel="next"` pagination.
- **Pulling a catalog model:** `ModelRepository.pullFromHuggingFace(repoId, quantization:)`. LM Studio downloads `https://huggingface.co/{repo}` with `quantization`, with any leading `UD-` stripped because LM Studio's labels have none.

## SharedPreferences

- **Never call `SharedPreferences.clear()` on the shared store.** Server profiles and the active profile id live in it, so a blanket clear wipes saved servers. Remove keys by name instead (e.g. `ServerRepositoryImpl.deleteServer` removes only the active id when the last profile is deleted).

## ui_kit Fonts

- Fonts declared in `ui_kit`'s pubspec register under the `packages/ui_kit/` prefix, so the app must request them through `AppFonts.primary` and `AppFonts.mono`, not bare family names.

## Shared Utilities

The `shared/utils` package contains reusable utility functions and extensions:

- **Nullable map extension** - `map()` for safely transforming nullable objects with pattern matching
- Add new utilities here when they're generic enough to share across packages

## Code Generation Preferences

### JSON Serialization
- **Use `json_serializable`** for `toJson()` and `fromJson()` methods
- Add `json_annotation` as a regular dependency and `json_serializable` as a dev dependency
- Install: `dart pub add json_annotation` and `dart pub add --dev json_serializable`
- Run code generation with: `dart run build_runner build`
- Generated files end in `.g.dart` and should never be manually edited
- Use camelCase field names in JSON (default for `json_serializable`)
- Enable `explicit_to_json: true` in each package's `build.yaml` so nested `JsonSerializable` models serialize recursively:
  ```yaml
  targets:
    $default:
      builders:
        json_serializable:
          options:
            explicit_to_json: true
  ```

### copyWith Functions
- **Use the `patch` package only for nullable fields**, where `copyWith` must tell "set to null" from "not provided". Non-nullable fields use plain optional parameters (`field ?? this.field`).
- Install: `dart pub add patch`
- Pattern (`Patch` params default to `const Unchanged()`; pass `Value(x)` to set and `const Clear()` to null a field):
  ```dart
  MyType copyWith({
    String? name,
    Patch<String?> note = const Unchanged(),
  }) {
    return MyType(
      name: name ?? this.name,
      note: note.resolve(this.note),
    );
  }
  ```

### Shared Package Dependencies
- The `shared/utils` package is imported by `servers_data`, `servers_presentation`, `models_presentation` and the shared HTTP clients
- When adding extensions, ensure the path is correct in pubspec.yaml (use `../../../shared/utils`)
- Extensions should be in `shared/utils/lib/src/extensions.dart` and exported via `utils.dart`

## Lint Preferences

### Library Directives
- **Do not use `library` directive** at the top of Dart files
- Remove if present: `library package_name;`

### Analyze Results
- **All issues block the build** - No errors, warnings, or info level issues are acceptable
- Must run `flutter analyze` and fix all issues before committing
- Info level issues to fix:
  - Dangling library doc comments
  - Library names not necessary
- Warning level issues to fix:
  - Fields that could be final
  - Unused imports
  - Unused local variables
  - Unused elements

## Important Constraints

- **Dart SDK:** ^3.13.0
- **Flutter:** >=3.47.0
- **Target platforms:** iOS
- **No Flutter in domain/data layers** - Pure Dart for business logic

## LM Studio API Endpoints Used

- `GET /api/v1/models` - List models (also the connection test; there is no version endpoint)
- `POST /api/v1/models/load` - Load a model (models screen, with `context_length`)
- `POST /api/v1/models/unload` - Unload an instance (models screen)

## Generated Code

Simple routes are code-generated:
```bash
dart run build_runner build
```

Generated files end in `.g.dart` and should never be manually edited.

## Agent skills

### Issue tracker
GitHub issues are tracked in the GitHub repository. See `docs/agents/issue-tracker.md`.

### Domain docs
Single-context layout with GLOSSARY.md at repo root and ADRs in docs/adr/. See `docs/agents/domain.md`.
