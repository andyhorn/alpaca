# WP1.4 progress

Historical: the Penpot extraction log from Phase 1. The Penpot file is retired (2026-11-07); these dumps remain as the audit baseline.

Dumped 2026-11-07 from Penpot file 'Alpaca Design System' (read-only). Files: `design/ref/boards/<page>__<board>.json` plus `_labels.json`.

## Counts

| Page | Boards dumped | Icon boards skipped | Labels | Penpot top-level boards |
|---|---|---|---|---|
| Design System | 35 | 29 | 4 | 64 |
| Screens | 34 | 0 | 7 | 34 |
| Cover | 1 | 0 | 0 | 1 |

Total: 70 boards dumped + 29 icon boards skipped = 99 Penpot boards; 11 labels in `_labels.json`; 71 JSON files.

Skipped icon boards (covered by `design/ref/icons.json`): 
ic_add, ic_add_comment_outlined, ic_arrow_back, ic_arrow_drop_down, ic_bolt_outlined, ic_chat_outlined, ic_check_circle, ic_check_circle_outline, ic_chevron_right, ic_close, ic_delete_outline, ic_download_outlined, ic_edit_outlined, ic_eject_outlined, ic_error_outline, ic_expand_more, ic_forum_outlined, ic_info_outline, ic_memory_outlined, ic_more_vert, ic_psychology_outlined, ic_refresh, ic_search, ic_send, ic_settings_outlined, ic_tune, ic_dns_outlined, ic_chat_bubble_outline, ic_search_off


Last finished board: none pending; run complete, no stops.

## Boards dumped

### Cover
- Cover

### Design System
- App bar
- Banner
- Button
- Card
- Chat input
- Chat session card
- Chip
- Colors (Dark)
- Colors
- Components (Dark)
- Dialog confirm delete
- Dialog model load
- Dialog server edit
- Dialog system prompt
- Discovered server card
- Empty state
- FAB
- Field
- Home tile
- Icon button filled
- Message
- Model card
- Model selector
- Proxy editor
- Pull bar
- Pull progress
- Search Bar
- Search field
- Segmented backend
- Server card
- Spacing, Radius & Elevation
- Spinner
- Status line
- Text Field
- Typography

### Screens
- Chat (Dark)
- Chat (empty) (Dark)
- Chat (empty)
- Chat (no models) (Dark)
- Chat (no models)
- Chat sessions (Dark)
- Chat sessions (empty) (Dark)
- Chat sessions (empty)
- Chat sessions (error) (Dark)
- Chat sessions (error)
- Chat sessions
- Chat
- Dialog: add server (Dark)
- Dialog: add server
- Dialog: delete chat (Dark)
- Dialog: delete chat
- Dialog: load model (Dark)
- Dialog: load model
- Dialog: system prompt (Dark)
- Dialog: system prompt
- Home (Dark)
- Home
- Models (Dark)
- Models (empty) (Dark)
- Models (empty)
- Models (pulling) (Dark)
- Models (pulling)
- Models
- Servers (Dark)
- Servers (discovered) (Dark)
- Servers (discovered)
- Servers (empty) (Dark)
- Servers (empty)
- Servers

## WP1.3

Baseline PNG export of the 70 non-icon top-level boards is complete (image files only, no Penpot edits). 70 PNGs in design/baseline/ (gitignored): cover 1, design-system 35, screens 34. No export failures, no board under 1 KB. Pages opened in the editor during the run: Screens, then Cover (the editor now sits on Cover).
