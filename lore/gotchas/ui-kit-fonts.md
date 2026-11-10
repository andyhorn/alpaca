---
description: How ui_kit's bundled fonts must be requested by the app
last_verified: 2026-11-10
---
- Fonts declared in `ui_kit`'s pubspec register under the `packages/ui_kit/` prefix, so the app must request them through `AppFonts.primary` and `AppFonts.mono`, not bare family names. (6deae8, inferred, verified)
