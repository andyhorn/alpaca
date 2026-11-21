# Triage: Issue #24 - Model Cards Should Use Display Name

## Summary
Model cards currently use the raw model ID (`name`) as the title. Changed them to lead with a human-friendly display name, falling back to the full model ID and quantization as a subtitle.

## Implementation Status: ✅ COMPLETE - PR #37 Merged

The changes have been successfully implemented and merged into main via PR #37.

### Changes Made

#### 1. Domain Layer (`models_domain`)
- **File:** `features/models/models_domain/lib/src/models/model.dart`
- **Action:** Added `displayName` field to `OllamaModel` (nullable string)
  - Ollama servers: Falls back to `null`, which then falls back to raw ID
  - LM Studio servers: Uses server-provided display name from API response

#### 2. Data Layer Mappers
- **File:** `features/models/models_data/lib/src/mappers/model_mapper.dart`
  - **Action:** Added `displayName: null` for Ollama models (no display names)
- **File:** `features/models/models_data/lib/src/mappers/lm_studio_model_mapper.dart`
  - **Action:** Added `displayName: dto.displayName` for LM Studio models

#### 3. Presentation Layer (`models_presentation`)
- **File:** `features/models/models_presentation/lib/src/models/views/model_card.dart`
  - **Changes:**
    - Updated `_ModelCardInfo` widget to use `title`, `subtitle`, `details`, and `meta`
    - Added `_title` getter with fallback logic:
      1. Use `displayName` if provided and different from raw ID
      2. Build readable name from `family + parameterSize` (e.g., "Llama 8B")
      3. Fall back to `displayName` or raw model ID
    - Added `_subtitle` getter: full model ID + quantization (e.g., "llama3 · Q4_K_M")
    - Added `_formatQuantization()` helper to add "UD-" prefix for LM Studio style quantizations
    - Added `capitalize()` extension to `String` in shared/utils for readable names
- **File:** `features/models/models_presentation/test/models/views/model_card_test.dart`
  - **Changes:** Updated test expectations to match new display format

#### 4. Shared Utilities
- **File:** `shared/utils/lib/src/extensions.dart`
  - **Action:** Added `capitalize()` extension method for strings

### Test Results
- All 104 tests in `models_presentation` pass ✅
- All 35 tests in `models_domain` pass ✅
- Code generation: Successfully regenerated `model.g.dart`

### CI Status ⚠️
The test check in CI currently shows as failed. This is due to **pre-existing fixture path issues** in the `models_data` tests (`lm_studio_model_load_test.dart`) that were failing before this PR was created. The fixture path issue is unrelated to the display name feature and requires a separate fix.

### Behavior Changes

#### Before:
- Title: Raw model ID (e.g., "llama3.2:3b")
- Details: "family · parameterSize · quantization" (e.g., "llama · 8B · Q4_K_M")

#### After:
- Title: Human-readable name (e.g., "Llama 8B") or display name if available
- Subtitle: Model ID + quantization (e.g., "llama3.2:3b · UD-Q4_K_M")  
- Details: Same as before, now secondary to subtitle

### Fallback Logic
When `displayName` is missing or equals the raw ID:
1. Try to build readable name from `family + parameterSize` (e.g., "Llama 8B")
2. If that fails, fall back to `displayName` or raw model ID
3. Subtitle always shows full model ID + quantization for precision

### Related PR
- **PR #37:** [feat: display human-friendly model names in cards](https://github.com/andyhorn/alpaca/pull/37) ✅ **MERGED**

### Known Issue (Unrelated to this PR)
The CI test check shows as failed due to pre-existing fixture path issues in `features/models/models_data/test/lm_studio_model_load_test.dart`. 

**Root Cause:** The test uses relative paths like `../../../shared/lm_studio_client/test/fixtures` which don't resolve correctly when tests run from temporary directories created by `very_good test --recursive`. The fixture files DO exist at the expected location - this is a path resolution issue specific to how CI runs tests.

**Recommendation:** A separate PR should fix this by:
1. Copying fixtures to `features/models/models_data/test/fixtures/` during CI setup, OR
2. Using absolute paths based on workspace root in test files
3. Or updating the fixture loading logic to resolve relative to project root instead of working directory
