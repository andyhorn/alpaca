---
description: Ollama server quirks the ollama_client must accommodate
last_verified: 2026-11-10
---
- The streaming first-chunk timeout (`OllamaClient.defaultFirstChunkTimeout`) is 2 minutes on purpose: Ollama sends nothing until a cold model finishes loading. Don't shorten it toward the 15s one-shot timeout or cold-start chats fail. (0a47ff, inferred, verified)
- Native Ollama tool calls carry no `id` or `type`, so `ToolCallDto.id` and `type` must stay nullable; making them required threw a `TypeError` and killed the turn mid-stream. (4c5bce, inferred, verified)
- Current Ollama servers reject `POST /api/delete` with 405; the client must send `DELETE /api/delete`. (dda3af, inferred, verified)
