# Curation log

One line per processed inbox entry, appended by the curator. The curator checks this before
accepting an entry so rejected ideas don't come back. Prune occasionally.

Format: `- <date> | <entry id> | <disposition> | <target file or -> | <short reason>`
- 2026-11-10 | 0a47ff | merged | gotchas/ollama-api.md | verified against ollama_client.dart:28 and b48fde9
- 2026-11-10 | 27bbe4 | merged | gotchas/lm-studio-api.md | verified loadModel re-list and ModelsBloc refresh
- 2026-11-10 | 4c5bce | merged | gotchas/ollama-api.md | verified chat_dto.dart nullable fields and a43b94e
- 2026-11-10 | 6deae8 | merged | gotchas/ui-kit-fonts.md | verified app_typography.dart and 68b8872
- 2026-11-10 | 829c26 | merged | gotchas/chat-persistence.md | verified local_storage.dart and 0995862
- 2026-11-10 | dda3af | merged | gotchas/ollama-api.md | verified ollama_client.dart deleteModel and 5cddcf8

- 2026-11-12 | 1edd91 | merged | gotchas/flutter-focus-and-teardown.md | verified chat_input.dart:256-271, c52c9c2, mouse Send test
- 2026-11-12 | bde3f8 | merged | gotchas/flutter-focus-and-teardown.md | verified chat_view.dart:161-175 and accessibleNavigation test
- 2026-11-12 | d84f29 | merged | gotchas/bloc-close.md | ChatBloc queue and lockfile bloc 9.2.1 checked; bloc internals not read
- 2026-11-12 | 6311fc | rejected | - | general Flutter rule; already a code comment at its only call site
