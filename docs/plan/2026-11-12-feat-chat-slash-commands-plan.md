---
title: "feat: slash commands in the chat input"
type: feat
date: 2026-11-12
brainstorm: docs/brainstorm/2026-11-12-slash-commands-brainstorm-doc.md
---

## feat: slash commands in the chat input - Standard

## Overview

Typing `/` as the first character of the chat input opens a command picker. The picker filters by prefix. v1 ships eight built-in commands of three kinds:

| Command | Kind | Behavior |
|---|---|---|
| `/summarize` | Template | Replaces the input with `Summarize the following concisely:\n\n` |
| `/explain` | Template | Replaces the input with `Explain this step by step, assuming little background:\n\n` |
| `/translate` | Template | Replaces the input with `Translate the following into English (or name a language):\n\n` |
| `/fix` | Template | Replaces the input with `Fix grammar and spelling, keep the meaning and tone:\n\n` |
| `/rename <title>` | Argument | Sets the conversation title to `<title>` |
| `/new` | Action | Calls `onNewChat`; hidden when `onNewChat` is null |
| `/status` | Action | Opens a dialog with conversation details (PR B) |
| `/clear` | Action | Empties the messages; "Conversation cleared · Undo" snackbar |

The work ships as two stacked PRs.

1. **PR A, design + picker and commands** (`feat/slash-commands`, base `main`): the OpenPencil design commits land first (D11), then every command except `/status`.
2. **PR B, `/status`** (`feat/slash-status`, base PR A): token usage, context window, and the dialog.

Manual checks run on the web build, deployed with `firebase hosting:channel:deploy slash-commands --expires 7d` (project `alpaca-app-ajh`, `firebase.json` serves `apps/alpaca_app/build/web`). The user tests from a browser while away from the desk. The user said deploying to live is acceptable because they are the only user, but a preview channel leaves the live app alone at no extra cost. Every deploy needs the user's go-ahead at the time.

## Problem Statement / Motivation

The chat input has no shortcuts. Common prompt framings must be typed by hand, and clearing or renaming a conversation is impossible: the only options are a new chat or deleting the session from the history list. Nothing shows how much of the model's context a conversation uses.

## Decision log

These rulings came from the brainstorm and this planning session. `/build` must not reopen them.

| # | Decision | Source |
|---|---|---|
| D1 | Commands are a presentation-layer registry in `chat_presentation`. No domain objects. | Brainstorm, approach A |
| D2 | The picker opens only when `/` is the first character of the input. | Brainstorm |
| D3 | Keys: Up/Down move the highlight, Enter or Tab selects, Esc closes. A tap selects on touch. | Planning, 2026-11-12 |
| D4 | The picker closes when nothing matches, so Enter sends the text as a normal message (`/etc/hosts`, `/foo`). | Planning |
| D5 | `/clear` deletes the stored record through `DeleteChatSession`. The next message re-creates it under the same ID with the original `createdAt`. | Planning |
| D6 | `/clear` changes storage immediately. Undo saves the snapshot back. | Planning |
| D7 | `/clear` resets the title to "New chat". Undo restores the old title. This overrides the brainstorm's "keeps title". | Planning |
| D8 | `/clear` is hidden while a reply streams, while the chat starts, and when there are no messages. | Planning + flow analysis |
| D9 | Snackbar: "Conversation cleared" with an Undo action, 5 seconds. It must set `persist: false`: a `SnackBar` with an action defaults to `persist: true` and never times out (Flutter 3.47.8 `material/snack_bar.dart:303`, `material/scaffold.dart:622`). | Planning + stress test |
| D10 | `/rename` takes an inline argument: `/rename My title` + Enter. | Planning |
| D11 | Design pass first: OpenPencil boards land before any Flutter code. | Planning |
| D12 | `/status` token counts persist on `Message` as an optional `usage` field. | Planning |
| D13 | `/status` tool usage = calls by tool name plus a failure count. | Planning |
| D14 | Context used = the last request's prompt + completion tokens, over the loaded context window. When the window or the usage is unknown, show the tokens that are known and label the window "Unknown (model not loaded)" or "Not reported by server". | Planning |
| D15 | `/status` is a dialog, not a chat bubble. | Brainstorm |
| D16 | The picker is a custom `OverlayPortal`, not `RawAutocomplete`. It needs control over Enter, Tab, Esc, soft-keyboard send, and focus on a multiline field that already owns its controller and `onSubmitted`. `RawAutocomplete`'s own field-submit and key bindings would compete for those. | Planning |

## Proposed Solution

### PR A, part 1: design (`design/build/*.js`)

Every existing screen board in `design/verify/boards.json` has a `(Dark)` twin, so the dark twins below are required.

Add these components and boards. Every one uses bound variables only, so the audit passes.

- [ ] `design/build/31-controls.js`: a `Slash command picker` component set with the variants `Filter=All` (eight rows, first highlighted) and `Filter=Rename` (one row, `/rename` with an argument hint `<title>`). Reuse the model selector's menu surface: `color/surface`, `radius/md`, `elevation/level2`, row padding `spacing/mdLg` × `spacing/sm`. Each row shows the command name (`text/bodyMedium`, `color/textPrimary`) and a one-line description (`text/labelSmall`, `color/textTertiary`). The highlighted row uses the selected-row fill the theme already defines; if none exists, stop and ask.
- [ ] `design/build/33-messages-dialogs.js`: a `Snackbar` component ("Conversation cleared" + an `Undo` text button) and a `Dialog status` component built on `dialogShell`, with rows for Model, Server, Messages, Tool calls, Created, Updated, Tokens, and Context, and a progress bar for context.
- [ ] `design/build/40-screens.js`: screen boards `Chat (picker)`, `Chat (cleared)`, and `Dialog: status`.
- [ ] `design/build/50-dark-and-labels.js`: dark twins `Chat (picker) (Dark)`, `Chat (cleared) (Dark)`, and `Dialog: status (Dark)`.
- [ ] `design/verify/boards.json`: add the nine new board names.
- [ ] Rebuild `design/out/alpaca.fig` with `design/build/run.sh`, then run the audit.

### PR A, part 2: picker and commands

#### Command registry: `features/chat/chat_presentation/lib/src/chat/commands/`

- [ ] `slash_command.dart`: a sealed `SlashCommand` with `name` and `description`, and three subclasses:
  - `TemplateCommand(prompt)`
  - `ArgumentCommand(argumentHint)`, used only by `/rename`
  - `ActionCommand(action)`, where `action` is an enum: `newChat`, `status`, `clear`
- [ ] `slash_commands.dart`: the ordered built-in list in this order: templates, `/rename`, `/new`, `/status`, `/clear`. A destructive command is never first, so `/` + Enter never clears (flow finding 6). Also add `matchSlashCommands(String input, {required SlashCommandContext context})`:
  - The input must start with `/`. Otherwise return no matches.
  - The query is the text after `/` up to the first space, matched case-insensitively as a prefix.
  - If the input contains a space, the picker is closed: return no matches. Enter then runs the argument rule below.
  - `SlashCommandContext` carries `canNewChat`, `canClear`, `canRename`, and `canStatus`. A command whose flag is false is left out.
- [ ] `commands.dart`: the barrel file.
- [ ] Do not ship `/status` in PR A. PR B adds it to the list.

#### Picker: `features/chat/chat_presentation/lib/src/chat/views/`

- [ ] **Do this first, before the rest of PR A:** build a stub picker (two hard-coded rows) with the key interception below. Run `flutter build web` in `apps/alpaca_app`, deploy it to the preview channel after the user approves, and have the user run M1 in desktop Chrome. If Enter still inserts a newline or sends, switch to the Shortcuts/Actions fallback before building anything else.
- [ ] `slash_command_picker.dart`: a `SlashCommandPicker` `StatelessWidget` that lists the matches with a highlighted index.
  - Wrap the whole picker in `TextFieldTapRegion`. The picker lives in an `OverlayPortal`, outside the field's subtree. Without the region, EditableText's tap-outside action (`editable_text.dart:5681`) unfocuses the field on pointer-down, the picker closes, and the click never selects.
  - Also wrap rows in `ExcludeFocus`, so rows never take focus. Hovering moves the highlight. Each row is a button with `Semantics(selected:)`. The picker announces "N commands" through `SemanticsService.sendAnnouncement` when it opens (`announce` is deprecated in Flutter 3.47.8, and `flutter analyze` would flag it).
- [ ] `chat_input.dart`: make `ChatInput` own the picker.
  - Add `SlashCommandContext commandContext`, `onAction(ActionCommand)`, and `onRename(String title)`. Templates need no callback; the input applies them itself.
  - Use `OverlayPortal` + `CompositedTransformTarget`/`Follower` to anchor the picker above the field.
  - Give the `TextField` a `FocusNode` (owned and disposed by the state) whose `onKeyEvent` intercepts Up, Down, Enter, Tab, and Esc **only while the picker is open** and returns `KeyEventResult.handled`. Act on `KeyDownEvent`, and on `KeyRepeatEvent` for arrows only. Let `KeyUpEvent` pass.
  - In `onSubmitted` (the soft keyboard's send action), select the highlighted command when the picker is open (flow finding 9).
  - The send action unfocuses the field before it calls `onSubmitted` (`editable_text.dart:3752, 3934-3963`). While the picker is open, set `onEditingComplete` to a no-op so the field keeps focus. When the picker is closed, pass null, so an ordinary send keeps today's behavior (keyboard dismissed, composing cleared, `editable_text.dart:3914-3933`). After every picker selection, by key, tap or send action, call `requestFocus()` on the field's focus node, so a template picked with the send key does not leave the keyboard dismissed.
  - Update the matches from a controller listener. Skip the update while `value.composing` is not collapsed (IME, flow finding 10).
  - Esc closes the picker and sets `_dismissed = true`. While `_dismissed` is true the picker stays closed, whatever is typed. `_dismissed` resets to false only when the input no longer starts with `/`, for example when it is emptied (flow finding 8).
  - Close the picker on focus loss. Reopen it on the next edit.
- [ ] Selecting a template sets the controller to the prompt, with the selection collapsed at the end. The registry's invariant is that the picker is only open while the whole input is `/` plus a prefix of one command name, so "replace the input" and "replace the `/command` text" are the same thing.
- [ ] Selecting `/rename` sets the input to `/rename ` with the cursor at the end. The picker closes because the input contains a space.
- [ ] Selecting an action clears the input and calls `onAction`.
- [ ] Submit rule for `/rename` (D10): test the **untrimmed** input, so a leading space does not count, as with D2. Use `RegExp(r'^/rename\s+([\s\S]+)$', caseSensitive: false)`. When it matches and `canRename` is true, Enter calls `onRename` with group 1, newlines collapsed to single spaces and trimmed. It then clears the input. It does not send anything. The regex also matches `/rename` followed only by whitespace, so check that the cleaned group 1 is not empty. If it is empty, do nothing and keep the input. With `canRename` false, Enter behaves as today.
- [ ] Known collision: a message that really starts with `/rename ` cannot be sent. This is accepted for v1.

#### Bloc: `features/chat/chat_presentation/lib/src/chat/bloc/`

- [ ] `chat_bloc.dart`: inject `DeleteChatSession deleteSession` (required), and add `bloc_concurrency` to `chat_presentation/pubspec.yaml`.
- [ ] Serialize every event that writes storage: `ChatMessageSubmitted`, `ChatCleared`, `ChatClearUndone`, `ChatRenamed`, and `ChatModelSelected`. `LocalStorage` read-modify-writes the whole session list (`local_storage.dart:17-26, 49-57`), so a concurrent save and delete lose writes (flow finding 1).
  - A separate `on<E>(…, transformer: sequential())` per type serializes only within that type. Bloc filters each handler's stream by `e is E` (bloc 9.2.1 `bloc.dart:195-196`).
  - Do **not** use `on<ChatEvent>`. Every event is a `ChatEvent`, so it would double-handle `ChatStarted` and the rest.
  - Instead, add `sealed class ChatPersistingEvent extends ChatEvent` in `chat_event.dart` and make the five events extend it. Register one `on<ChatPersistingEvent>(_onPersisting, transformer: sequential())` that switches on the subtype.
  - `sequential()` queues events, so a guard inside the handler runs only after an in-flight send finishes, when the chat is no longer sending. A clear or rename that arrives mid-stream must be **dropped at arrival**, not deferred. A deferred clear would wipe the reply that just finished.
  - So override `ChatBloc.add` to drop a `ChatCleared` or `ChatRenamed` while `state.isSending`, and forward every other event to `super.add`. A `where` placed before `sequential()` does not work. `sequential()` is `asyncExpand` (bloc_concurrency 0.3.0 `sequential.dart:9`), and `asyncExpand` pauses its source while the inner handler runs (Dart SDK `async/stream.dart:894-895`). The filter would therefore see the event only after the send finished, when `isSending` is already false.
  - Accepted side effect: a second `ChatMessageSubmitted` that arrives during a stream is queued and runs after the stream ends instead of being dropped. The UI disables sending while a reply streams, so users cannot trigger it.
  - Accepted gap: a `ChatCleared` added after a `ChatMessageSubmitted` but before that handler emits `sending` (`chat_bloc.dart:162-164`) passes the `add` guard. The UI cannot produce both events in one frame.  - The race test must fail without this.
- [ ] `ChatCleared`:
  - Ignore it unless the chat has messages and is neither starting nor sending. The error status is allowed, so the chat can be cleared after a failed reply. This is the same condition as `canClear`. A clear from the error status sets the status to `ready`.
  - Set `_clearedSnapshot = (messages, title)`.
  - Emit an empty message list, title "New chat", and a cleared error.
  - Call `deleteSession(sessionId)` best-effort, swallowing errors like `_persist`.
  - Emit a `clearedAt` marker (a counter or timestamp in state) so the view shows the snackbar exactly once per clear.
- [ ] `ChatClearUndone`:
  - Ignore it unless `_clearedSnapshot` is set, the messages are empty, and the chat is not sending (flow finding 2).
  - Restore the snapshot's messages and title, then `_persist()` with the currently selected model and the original `_sessionCreatedAt`.
  - Set `_clearedSnapshot` to null.
- [ ] `_onSubmitted`: set `_clearedSnapshot` to null at the start of a send.
- [ ] `ChatRenamed(title)`:
  - Trim the title and truncate it to 60 characters plus `…`, the same rule as the auto-title at `chat_bloc.dart:146`. Ignore empty titles.
  - Emit the title. Persist it when the chat has messages; otherwise the first save carries it.
  - Ignore the event while the chat is starting. A rename that arrives mid-stream is dropped by the `ChatBloc.add` override above.
  - Set `_clearedSnapshot` to null, the same as a send does. Otherwise a later Undo would overwrite the new title with the snapshot's title. The view hides the snackbar on rename.
  - Edge case, accepted: renaming to exactly "New chat" lets the first message's auto-title replace it.
- [ ] `chat_event.dart`: add `ChatCleared`, `ChatClearUndone`, and `ChatRenamed`.
- [ ] `chat_state.dart`: add `clearedCount` (an int, starting at 0) or an equivalent one-shot marker, plus `canClear` (not starting, not sending, messages not empty; the error status counts) and `canRename` (not starting, not sending).

#### View and wiring

- [ ] `chat_view.dart`:
  - Pass `commandContext` (`canNewChat: onNewChat != null`, `canClear`, `canRename`) and the callbacks to `ChatInput`.
  - Wrap the view in a `BlocListener` on `clearedCount` that shows the snackbar: "Conversation cleared", an `Undo` `SnackBarAction`, `duration: Duration(seconds: 5)`, `persist: false` (D9).
  - The Undo callback checks `bloc.isClosed` before calling `add`.
  - Hide the current snackbar on submit and when the view is disposed (flow finding 3). `ChatView` becomes a `StatefulWidget` for the dispose hook, or a small `_ClearedSnackBarListener` `StatefulWidget` child owns it. Prefer the child widget (CLAUDE.md: widgets over helpers).
- [ ] `chat_screen.dart`: pass `deleteSession: DeleteChatSession(repository)` into `ChatBloc`.
- [ ] Update every `ChatBloc(` constructor call to pass `deleteSession`. As of 2026-11-12 these are `chat_screen.dart:38`, `test/chat/bloc/chat_bloc_test.dart:44` and `:695`, and `test/chat/bloc/chat_bloc_served_by_test.dart:19`. Re-run `rg "ChatBloc\(" -g '*.dart'` at build time to catch any new ones.

#### Tests (PR A)

- [ ] `features/chat/chat_presentation/test/chat/commands/slash_commands_test.dart` covers:
  - Prefix and case matching.
  - No matches when `/` is not the first character.
  - No matches once the input contains a space.
  - Ordering.
  - Each context flag hiding its command.
- [ ] `features/chat/chat_presentation/test/chat/views/chat_input_test.dart`, extended:
  - Opens on `/`.
  - Arrow keys and Enter select.
  - Tab selects.
  - Esc closes and stays closed while typing.
  - No-match Enter sends.
  - A template replaces the text and leaves the cursor at the end.
  - An action clears the input and calls `onAction`.
  - `/rename x` + Enter calls `onRename('x')` and sends nothing.
  - `/rename ` alone does nothing.
  - Tapping a row selects it, and the field still has focus afterwards. Assert `focusNode.hasFocus` explicitly; also send a mouse-kind pointer, to cover the desktop click path.
  - The soft keyboard's `TextInputAction.send` selects when the picker is open (`tester.testTextInput.receiveAction`), and the field keeps focus.
  - `/rename a\nb` renames to "a b". ` /rename x` (leading space) sends as a message.
  - Composing text does not update the picker.
- [ ] `features/chat/chat_presentation/test/chat/bloc/chat_bloc_clear_test.dart` covers:
  - Clear empties the messages, resets the title, and deletes the record.
  - Undo restores and re-saves with the current model and the original `createdAt`.
  - Undo after a send is ignored.
  - Undo after a rename is ignored.
  - A clear added mid-stream is dropped: once the stream completes, the reply is still there and nothing was deleted.
  - Clear works after a failed reply (error status with messages).
  - Clear then an immediate submit leaves the new message in storage. Use a fake repository whose delete completes after the save starts; the test must fail without serialization.
  - A delete failure leaves the UI cleared.
- [ ] `features/chat/chat_presentation/test/chat/bloc/chat_bloc_rename_test.dart` covers:
  - Rename sets and persists the title when there are messages.
  - A renamed empty chat keeps its title through the first send.
  - Truncation.
  - Empty input is ignored.
  - A rename added mid-stream is dropped: the title is unchanged after the stream completes.
- [ ] `features/chat/chat_presentation/test/chat/views/chat_view_test.dart`, extended:
  - The snackbar shows on clear, and Undo dispatches `ChatClearUndone`.
  - The snackbar times out (guards D9's `persist: false`): after the clear, `pumpAndSettle()` so the entrance animation completes and arms the timer. Then assert the snackbar is still shown after `pump(const Duration(seconds: 4))`. Then `pump(const Duration(seconds: 2))` and `pumpAndSettle()`, and assert "Conversation cleared" is gone. With `persist: true` the last assertion fails.
  - The snackbar is hidden on rename.
  - `/new` is hidden when `onNewChat` is null.
  - `/clear` is hidden while sending.
  - The snackbar is hidden on submit.
- [ ] `features/chat/chat_presentation/test/support/fake_chat_repository.dart`: add an optional delay hook to the existing `deleteChatSession` (`fake_chat_repository.dart:168`) for the race test.

### PR B: `/status`

Research (2026-11-12, verified against the code and the official docs listed under References):

- Ollama's final `done: true` chunk carries `prompt_eval_count` and `eval_count`, and both are `omitempty`. `/api/ps` reports `context_length` for loaded models.
- LM Studio's `/v1/chat/completions` returns usage when the request sets `stream_options.include_usage` (0.3.18+). `/api/v1/models` reports `loaded_instances[].config.context_length`.

Usage is lost in three places today. Each one must be fixed:

| Where | What drops usage |
|---|---|
| `lm_studio_client.dart:451` | Returns `[]` for chunks with empty `choices`, so a usage-only chunk is discarded. |
| `lm_studio_chat_backend.dart:64-66` | `break`s on `finishReason` before a trailing usage chunk can arrive. |
| `send_message.dart:75-78, :97` | The tool loop swallows each round's `complete` and yields a fresh one. |

**Order:** build the Ollama path end to end first, then LM Studio, so a half-finished PR B still works on one backend. Ollama's path covers its client, backend, domain, bloc, and dialog. The LM Studio parts are the items that name `lm_studio`.

#### Client packages

- [ ] `shared/ollama_client/lib/src/dto/chat_dto.dart`: add the nullable fields `promptEvalCount` and `evalCount` to `ChatChunkDto`, then regenerate `.g.dart` (`dart run build_runner build -d`).
- [ ] `shared/ollama_client/lib/src/client/ollama_client.dart`: add `ps()` returning a new `RunningModelDto` list (`name`, `model`, `contextLength`), and export the DTO from `dtos.dart`.
- [ ] `shared/lm_studio_client/lib/src/dto/chat_dto.dart`:
  - Add `streamOptions` (`{include_usage: true}`) to `ChatRequestDto`.
  - Add a nullable `usage` (`promptTokens`, `completionTokens`) to `LmStudioChatEvent`.
  - Regenerate.
- [ ] `shared/lm_studio_client/lib/src/client/lm_studio_client.dart`: read `usage` before the empty-`choices` return, and emit a usage-only event. Handle usage arriving on either the finish chunk or a trailing chunk; which one LM Studio sends is unconfirmed.

#### Chat domain and data

- [ ] `features/chat/chat_domain/lib/src/models/message.dart`:
  - Add a `TokenUsage` model (`promptTokens`, `completionTokens`, both `int?`).
  - Add an optional `usage` on `Message` and in `copyWith`.
  - Regenerate. Old stored JSON must still load; this needs a test.
- [ ] `features/chat/chat_domain/lib/src/repositories/chat_repository.dart`: add `TokenUsage? usage` to `ChatUpdate`. Add `Future<int?> contextLength(String modelName)` to `ChatRepository`, returning null when the model is unknown or not loaded.
- [ ] `features/chat/chat_domain/lib/src/use_cases/send_message.dart`: forward the **last** round's usage on the final `complete`, both with and without tools.
- [ ] `features/chat/chat_domain/lib/src/use_cases/get_context_length.dart`: a new `GetContextLength` use case, exported.
- [ ] `features/chat/chat_data/lib/src/data_sources/chat_backend.dart`: add `contextLength(modelName)` to the backend interface.
- [ ] `features/chat/chat_data/lib/src/data_sources/ollama_chat_backend.dart`: put usage on `complete`, and implement `contextLength` through `ps()`.
- [ ] `features/chat/chat_data/lib/src/data_sources/lm_studio_chat_backend.dart`:
  - Stop breaking on `finishReason`. Finish when the stream ends, and yield `complete` with any usage seen.
  - Implement `contextLength` through the models list. Match the loaded instance by `servedBy`, with any `:n` suffix stripped.
  - Chat stays independent of the models feature (FFCA): `chat_data` already depends on both clients.
- [ ] `features/chat/chat_data/lib/src/repositories/chat_repository_impl.dart`: delegate `contextLength`.
- [ ] `features/chat/chat_data/lib/src/mappers/message_mapper.dart`, `lm_studio_message_mapper.dart`: never send `usage` to the server.

#### Presentation

- [ ] `chat_bloc.dart`: in `_applyUpdate`, attach `update.usage` to the last assistant message on `complete`. Inject `GetContextLength`.
- [ ] `slash_commands.dart`: add `/status` (`canStatus`: not starting).
- [ ] `features/chat/chat_presentation/lib/src/chat/views/status_dialog.dart`:
  - A `StatusDialog` `StatefulWidget` opened with `showDialog`. It loads the context length once on open and shows a spinner in that row while it loads.
  - **Model, Server:** `state.selectedModel` and the session's `serverUrl`. Expose `serverUrl` in `ChatState`. `serverUrl` is null for a session that was never stored (`chat_bloc.dart:100`) and for legacy sessions. In that case show the active server's URL through the repository's base URL, or "Current server" if none is exposed.
  - **Messages:** the raw count of messages with role `user` and the raw count with role `assistant`, for example "4 sent · 4 replies". Tool messages are not counted, and this is not a count of `_Transcript` turns.
  - **Tool calls:** grouped by name, with "N failed" from `toolResults.success == false`.
  - **Created, Updated:** `createdAt` and the last message's `createdAt`. Expose `createdAt` in `ChatState`.
  - **Tokens:** the sums of `usage.promptTokens` and `usage.completionTokens` across messages, labeled "processed". Show "Not reported" when no message has usage.
  - **Context:** the last assistant message's prompt + completion over `contextLength`, with a `LinearProgressIndicator`. Use the D14 labels when either value is unknown.
- [ ] `chat_screen.dart`: wire `GetContextLength(repository)`.

#### Tests (PR B)

- [ ] `shared/ollama_client/test/dto_test.dart`: the done chunk with and without counts; the `ps` DTO.
- [ ] `shared/ollama_client/test/ollama_client_test.dart`: `ps()` against a mocked HTTP client. No real server.
- [ ] `shared/lm_studio_client/test/dto_test.dart`, `lm_studio_client_test.dart`:
  - `stream_options` is serialized.
  - A usage-only chunk becomes an event.
  - Usage on the finish chunk becomes an event.
- [ ] `features/chat/chat_domain/test/models_test.dart`: a `Message` with and without `usage` round-trips, and a legacy JSON map without `usage` loads.
- [ ] `features/chat/chat_domain/test/send_message_tools_test.dart`: the final `complete` carries the last round's usage.
- [ ] `features/chat/chat_data/test/data_sources/ollama_chat_backend_test.dart`, `features/chat/chat_data/test/lm_studio_chat_backend_test.dart`:
  - Usage is forwarded.
  - A trailing usage chunk after `finish_reason` is read.
  - `contextLength` is found or null.
- [ ] `features/chat/chat_domain/test/use_cases_test.dart`: `GetContextLength` delegates to the repository.
- [ ] `features/chat/chat_data/test/repositories/chat_repository_impl_test.dart`: `contextLength` delegates to the backend.
- [ ] `features/chat/chat_data/test/mappers/message_mapper_test.dart`, `lm_studio_message_mapper_test.dart`: a message carrying `usage` maps to a request with no usage field.
- [ ] `features/chat/chat_presentation/test/chat/views/status_dialog_test.dart`:
  - Every row renders.
  - Unknown window.
  - No usage.
  - Tool failures counted.
- [ ] `features/chat/chat_presentation/test/chat/bloc/chat_bloc_test.dart`: usage lands on the last assistant message and persists.

## Technical Considerations

- **Architecture:** commands stay in presentation (D1). PR B crosses all three chat layers and both clients, and never imports the models feature, so the FFCA cross-feature rules hold. Run the `ffca-layer-auditor` agent before opening PR B.
- **Persistence:** `Message.usage` changes the stored JSON. The new field is optional, so sessions saved before PR B load unchanged. `/clear` must never call `SharedPreferences.clear()` (`lore/gotchas/chat-persistence.md`).
- **Concurrency:** the serialized event path also serializes model selection. A model change during a stream then waits for the send to finish before it persists. The selector is already disabled while sending (`chat_view.dart:30`), so users never see the difference.
- **Key handling:** whether `FocusNode.onKeyEvent` returning `handled` stops the multiline field's Enter on web is **unconfirmed**. The app ships as web only; there are no desktop app targets. Widget tests use `sendKeyEvent` and do not exercise the platform text-input path, so manual criterion M1 covers that path. If it fails, fall back to a `Shortcuts`/`Actions` override of `ActivateIntent` and `DoNothingAndStopPropagationTextIntent` scoped to the open picker. Report the fallback before using it.
- **Security:** none. No new network endpoints beyond the user's own model server.
- **Workers:** builder briefs must forbid contacting real model servers (memory: no live server from workers). All client tests use mocked HTTP.

## Success Criteria

```success-criteria
GOAL: Typing "/" at the start of the chat input offers eight commands (four templates, /rename, /new, /clear, /status) that behave as in the decision log, across two stacked PRs: PR A (design commits first, then the picker and seven commands) and PR B (/status).

SUCCESS CRITERIA:
- PR A (design): the nine new boards exist and the OpenPencil audit passes | verify: design/verify/run-verify.sh audit design/out/alpaca.fig
- PR A (design): token parity with the Dart constants still holds | verify: python3 -I design/verify/parity.py
- PR A: the registry matches by prefix only at position 0, closes on a space, orders /clear last, and honours every context flag | verify: cd features/chat/chat_presentation && flutter test test/chat/commands/slash_commands_test.dart
- PR A: the picker opens, filters, and selects by Up/Down/Enter/Tab/tap/soft-send; Esc closes it until the "/" is gone; no-match Enter sends; IME composing is ignored; templates replace the input with the cursor at the end; "/rename x" renames without sending | verify: cd features/chat/chat_presentation && flutter test test/chat/views/chat_input_test.dart
- PR A: /clear empties the messages, resets the title, deletes the record; Undo restores and re-saves; Undo after a send is ignored; a mid-stream clear is dropped; clear works after a failed reply; clear followed by an immediate send keeps the new message in storage | verify: cd features/chat/chat_presentation && flutter test test/chat/bloc/chat_bloc_clear_test.dart
- PR A: /rename sets, truncates and persists the title, ignores empty input and drops a rename that arrives mid-stream, and survives the first message of an empty chat | verify: cd features/chat/chat_presentation && flutter test test/chat/bloc/chat_bloc_rename_test.dart
- PR A: the snackbar shows once per clear, Undo dispatches the event, the snackbar hides on submit, /new is hidden without onNewChat, /clear is hidden while sending | verify: cd features/chat/chat_presentation && flutter test test/chat/views/chat_view_test.dart
- PR B: both clients parse token usage (Ollama done chunk; LM Studio finish or trailing chunk) and Ollama lists running models' context length | verify: (cd shared/ollama_client && flutter test) && (cd shared/lm_studio_client && flutter test)
- PR B: Message.usage round-trips, legacy JSON without usage loads, and the final complete carries the last round's usage with and without tools | verify: cd features/chat/chat_domain && flutter test
- PR B: both chat backends forward usage and resolve context length or null | verify: cd features/chat/chat_data && flutter test
- PR B: the status dialog renders every row, including the unknown-window and no-usage labels and tool failure counts | verify: cd features/chat/chat_presentation && flutter test test/chat/views/status_dialog_test.dart
- PR B: chat imports nothing from the models feature | verify: rg -q "models_(domain|data|presentation)" features/chat; test $? -eq 1
- Every PR: the whole workspace analyzes and tests clean | verify: scripts/verify.sh
- M1: in desktop Chrome, Enter with the picker open selects a command and inserts no newline and sends nothing | verify: manual 1. Open the preview-channel URL in desktop Chrome. 2. Type "/su" and press Enter. 3. Confirm the input reads the summarize prompt with no newline and no message was sent. 4. Type "/" and click "/fix" with the mouse; confirm the prompt is inserted and the field keeps focus.
- M2: on a phone browser the picker is usable | verify: manual 1. Open the preview-channel URL on a phone. 2. Type "/" and tap "/fix"; confirm the prompt is inserted and the keyboard stays up. 3. Send a message, type "/cl", and tap the keyboard's send key; confirm the chat clears and the Undo snackbar appears. 4. Tap Undo; confirm the messages come back. 5. Run /clear again and wait about 6 seconds; confirm the snackbar disappears on its own.
- M3 (optional): Undo is reachable with a screen reader | verify: manual 1. Turn on VoiceOver on the phone. 2. Send a message, then run /clear. 3. Confirm the snackbar is announced and Undo can be activated.
- M4: /status shows real numbers against both backends | verify: manual 1. Load a model in Ollama on the server, send two messages from the preview URL, open /status, and confirm the token and context rows show numbers and the bar fills. 2. Load a model in LM Studio 0.4.0 or newer (the app's `/api/v1` client already requires it; usage streaming needs 0.3.18+), switch to that server, and repeat. 3. Unload the model by hand and reopen /status; confirm the context row reads "Unknown (model not loaded)".

NON-GOALS:
- User-defined commands, /help, /model, /system, regenerate, export, temperature.
- Renaming from the chat history list or by tapping the app bar title.
- Sending a message that literally starts with "/rename " (accepted collision).
- Estimating tokens when the server does not report them.

VERIFICATION COMMAND: design/verify/run-verify.sh audit design/out/alpaca.fig && python3 -I design/verify/parity.py && { rg -q "models_(domain|data|presentation)" features/chat; test $? -eq 1; } && scripts/verify.sh
```

## Success Metrics

- Every automated criterion is green on each PR. M1 and M2 pass before PR A merges, and M4 passes before PR B merges. M3 is optional.
- No regression in the existing chat tests (`scripts/verify.sh`).

## Dependencies & Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Enter interception does not stop the multiline field on web with a hardware keyboard (unconfirmed) | The picker inserts newlines or sends `/su` | M1 manual check early in PR A; Shortcuts/Actions fallback described under Technical Considerations |
| Cross-event serialization done per-type by mistake | Clear + send loses the new message | The race test in `chat_bloc_clear_test.dart` must fail without serialization |
| LM Studio sends usage on a chunk shape we did not expect | Tokens show "Not reported" on LM Studio | Parse both shapes; M4 against a real 0.4.0+ server |
| Ollama omits `prompt_eval_count` on a fully cached prompt (unconfirmed) | Prompt tokens read as null for that turn | Counts are nullable; the context row uses what is known |
| OpenPencil renderer limits (emoji, text measurement) | Board geometry drifts | Follow `design/README.md` renderer notes; run `determinism.sh` if geometry changes unexpectedly |
| `bloc_concurrency` is a new dependency | Version drift | Check the current version on pub.dev at build time and record it |

The PRs are stacked: PR B (`/status`) depends on PR A's registry and picker. Manual checks run on the web build, the app's only target. M1 needs a hardware keyboard, so it runs in a computer browser when the user is back at a computer. M2 covers the phone browser in the meantime.

## References & Research

- Brainstorm: `docs/brainstorm/2026-11-12-slash-commands-brainstorm-doc.md`
- Input today: `features/chat/chat_presentation/lib/src/chat/views/chat_input.dart:54-65` (`textInputAction: send`, `onSubmitted`)
- New-chat wiring: `features/chat/chat_presentation/lib/src/chat/views/chat_view.dart:33-38`, `apps/alpaca_app/lib/src/router.dart:98-112`
- Persist guard: `features/chat/chat_presentation/lib/src/chat/bloc/chat_bloc.dart:221-242`; empty-chat model change: `:356-360`; auto-title: `:144-147`
- Storage read-modify-write: `features/chat/chat_data/lib/src/data_sources/local_storage.dart:17-26, 49-57`
- History sort: `features/chat/chat_data/lib/src/repositories/chat_repository_impl.dart:58-60`
- Usage loss points: `shared/lm_studio_client/lib/src/client/lm_studio_client.dart:451`, `features/chat/chat_data/lib/src/data_sources/lm_studio_chat_backend.dart:64-66`, `features/chat/chat_domain/lib/src/use_cases/send_message.dart:75-78, 97`
- Model selector menu (design reference): `design/build/31-controls.js:374-440`
- Gotcha: `lore/gotchas/chat-persistence.md`
- Ollama API: https://raw.githubusercontent.com/ollama/ollama/main/docs/api.md, https://raw.githubusercontent.com/ollama/ollama/main/api/types.go, https://docs.ollama.com/api/ps
- LM Studio API: https://lmstudio.ai/docs/developer/api-changelog (0.3.18 `stream_options.include_usage`), https://lmstudio.ai/docs/developer/rest/list
