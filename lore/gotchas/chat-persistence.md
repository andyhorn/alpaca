---
description: Chat session storage in SharedPreferences
last_verified: 2026-11-10
---
- Chat sessions share `SharedPreferences` with the server URL and selected model. Clear history by removing only the sessions key (`LocalStorage.clearChatSessions`), never with `SharedPreferences.clear()`. (829c26, inferred, verified)
