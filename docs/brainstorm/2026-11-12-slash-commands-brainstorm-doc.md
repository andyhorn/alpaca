---
date: 2026-11-12
topic: slash-commands
---

# Slash Commands in the Chat Input

## What We're Building

Typing `/` as the first character of the chat input opens a command picker. The picker filters by prefix as the user types. The user picks a command from the list; the key bindings are a proposed default (see Key Decisions). A `/` anywhere else in the text, such as `src/foo` or `1/2`, never opens it.

v1 ships seven built-in commands of two kinds:

| Command | Kind | Behavior |
|---|---|---|
| `/new` | Action | Starts a new chat through the existing `onNewChat` callback (`chat_view.dart:33-38`). `onNewChat` is nullable, and the app-bar button is hidden when it is null. The picker hides `/new` in the same case. |
| `/clear` | Action | Empties the current session's messages and keeps its ID, model, and title. Clears instantly and shows a "Conversation cleared · Undo" snackbar. The snackbar's wording and duration are proposed defaults. |
| `/status` | Action | Opens a dialog with details about the current conversation: model, server, message count, tool usage (see Open Questions), created and updated times, token counts, and context usage. The dialog adds nothing to the chat and saves nothing. |
| `/summarize` | Template | Inserts `Summarize the following concisely:\n\n` |
| `/explain` | Template | Inserts `Explain this step by step, assuming little background:\n\n` |
| `/translate` | Template | Inserts `Translate the following into English (or name a language):\n\n` |
| `/fix` | Template | Inserts `Fix grammar and spelling, keep the meaning and tone:\n\n` |

`/status` is the only command that needs data the app does not collect today:

- **Token counts:** the Ollama chat DTO parses `doneReason` from the final chunk but not the token count fields (`shared/ollama_client/lib/src/dto/chat_dto.dart:134-145`). Neither `lm_studio_client` nor the chat layers parse token usage.
- **Context window:** LM Studio loaded instances carry `contextLength`, but only in the models feature (`features/models/models_presentation/lib/src/models/views/model_card.dart:291`). Nothing tracks the context size for Ollama.
- **Available today:** model, server, message count, timestamps, and tool calls. `ChatSession` and its messages already hold these.

The user chose the full `/status` for v1, including token counts and context usage, over a phased or estimated version.

A template command replaces the `/command` text in the input with its prompt text and leaves the cursor at the end. The user edits the text and sends it as usual. Nothing goes to the model until the user sends.

## Why This Approach

We considered three approaches:

- **A. Presentation-layer registry with a picker (chosen).** Commands are a UI concern. A fixed list of four templates and three actions does not need domain plumbing.
- **B. Commands as domain objects in `chat_domain`.** Rejected under YAGNI. This approach only pays off with user-defined commands, and those are out of scope for v1.
- **C. Parse on submit with no picker.** Rejected. Users cannot discover the commands, and this approach conflicts with insert-then-edit templates.

The chosen design has these parts:

- A `SlashCommand` list in `features/chat/chat_presentation`, with two variants: action and template.
- `ChatInput` gains a picker. The widget must expose its text as the user types; today it only reports on submit.
- `ChatBloc` gains a `ChatCleared` event and a `ChatClearUndone` event. The existing `SaveChatSession` and `DeleteChatSession` use cases cover storage, so no new use case is needed. The bloc's empty-transcript guard still needs a decision (see Open Questions).

## Key Decisions

- **Both kinds of command:** local actions and prompt templates share one registry, distinguished by kind.
- **Built-in templates only:** user-defined commands need storage and editing UI. Revisit them only if the built-in commands prove useful.
- **Insert, then edit:** the user always sees the exact prompt before it is sent.
- **Trigger only at the start of the input:** this avoids false triggers on paths and fractions.
- **Proposed defaults, not yet decided:** the picker uses arrow keys, Enter, and Esc with prefix filtering. The snackbar reads "Conversation cleared · Undo" and stays for about 5 seconds. Confirm or change these during planning.
- **`/clear` keeps the session; `/new` creates a new session:** `/new` leaves the old chat in history and `/clear` erases its messages in place.
- **`/clear` is instant with Undo rather than a confirm dialog:** a mis-pick in the picker is recoverable without an extra click on every use.
- **Full `/status` in v1:** the user wants real token counts and context usage, not estimates. Recommend delivering it as a separate PR stacked on the picker PR. It touches both client packages, the chat domain, and the chat data layer, plus a dependency on the models feature. The picker and the other commands do not depend on it.
- **`/status` shows a dialog, not a chat bubble:** the user chose "dialog or bottom sheet" over a chat bubble. This avoids a new local-only message type. A dialog rather than a bottom sheet is the recommendation, because it reuses the existing `showDialog` pattern.
- **No `/help`:** the picker already lists every command.
- **No `/model` in v1:** the user did not select it. The existing model menu covers that need.
- **`/system`, regenerate, export, and temperature are out of scope:** a per-server system prompt already exists (`system_prompt_settings_dialog.dart` in `servers_presentation`), but a per-conversation prompt does not. Regenerate, export, and temperature do not exist at all. Each one is a separate feature.
## Open Questions

- **Picker implementation:** decide between `RawAutocomplete` and a custom `OverlayPortal`. Today Enter submits the message, because the `TextField` has `textInputAction: send` and `onSubmitted`. While the picker is open, Enter must select a command instead. It is unconfirmed whether `RawAutocomplete` resolves this conflict cleanly with a multiline field and an externally owned controller.
- **Enter with no matches:** decide what happens when the user types an unknown command such as `/foo` and presses Enter. Options are to send it as a normal message or to do nothing.
- **Clear during a send:** decide whether `/clear` is disabled while a reply is streaming.
- **Saving an empty session:** `/clear` cannot reuse `ChatBloc._persist()` as it is. `_persist()` returns early when the transcript is empty (`chat_bloc.dart:226`), so the old messages would come back on reload. `_onModelSelected` also assumes that a conversation with no messages has no storage record (`chat_bloc.dart:356-358`), so a model change after `/clear` would not be saved. Choose one:
  - Bypass the guard and save a zero-message session.
  - Delete the stored session through the existing `DeleteChatSession` and let the next message re-create it under the same ID. Today only `ChatSessionsBloc` uses `DeleteChatSession`, so this option means injecting it into `ChatBloc` and updating the wiring in `chat_screen.dart`.

  Deleting matches the bloc's existing assumption and removes the cleared chat from the session list. Saving keeps the chat, with its old title, in the list. Decide which list behavior is correct.
- **Undo lifetime:** decide whether storage changes immediately, with Undo saving the messages back, or only after the snackbar expires. The first option is simpler and survives an app kill, but its form depends on the empty-session decision above. In both cases, never call `SharedPreferences.clear()` (see `lore/gotchas/chat-persistence.md`).
- **Design:** OpenPencil is the design truth. Unconfirmed whether `design/` has a picker or snackbar design. A design pass may be needed before the build.
- **`/status` token source:** unconfirmed which fields Ollama's final chat chunk carries (expected: `prompt_eval_count` and `eval_count`, but this has not been checked against the docs). Unconfirmed whether LM Studio's streaming endpoint reports usage at all, or only when the request asks for it. Check both APIs before planning.
- **`/status` storage:** decide whether to store token counts per message on `Message` (persisted, so they survive a restart and can be summed) or to keep them only in bloc state (lost on reload). The choice changes the stored JSON for sessions.
- **`/status` context usage:** define the numerator. The latest prompt plus completion token count is one option; a running sum is another. Also decide how chat gets the context window from the models feature without breaking FFCA cross-feature rules (see the `ffca-cross-feature` skill), and what to show for Ollama when the context size is unknown.
- **`/status` tool usage:** define what to count. Options are calls by tool name, errors, or both.
- **Picker on touch devices:** confirm the picker works when there is no hardware keyboard, where the user taps an item to select it.
