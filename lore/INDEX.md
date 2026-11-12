# Project knowledge

Curated, reviewed knowledge about this project. One line per file: path, then what it covers.
Read this at the start of a task and open only the files relevant to what you're touching.
Do not read `inbox/`; it holds unreviewed proposals.

<!-- The curator keeps this list in sync. Example:
- gotchas/ios-signing.md — iOS signing, fastlane match, provisioning profiles on CI
- conventions/state-management.md — Bloc/Cubit conventions, naming, where state lives
-->
- gotchas/ollama-api.md — Ollama server quirks: first-chunk timeout, native tool calls, DELETE /api/delete
- gotchas/lm-studio-api.md — LM Studio load response lacks context length, so loads re-list
- gotchas/ui-kit-fonts.md — ui_kit fonts need the `packages/ui_kit/` prefix via AppFonts
- gotchas/chat-persistence.md — chat sessions share SharedPreferences; never clear() it
- gotchas/flutter-focus-and-teardown.md — TextFieldTapRegion for buttons beside a focus-driven popup; closing snackbars from dispose
- gotchas/bloc-close.md — sequential() makes Bloc.close() wait for long handlers; use an in-handler future queue
