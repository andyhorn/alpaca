---
description: Flutter focus loss on pointer-down and snackbar teardown in widget dispose
last_verified: 2026-11-12
---
- With a mouse or on web, pointer-down on a button beside a `TextField` unfocuses the field before `onPressed` runs, so a popup that closes on focus loss (the slash picker) is already gone; wrap the button in `TextFieldTapRegion`, as `ChatInput`'s Send button does. (1edd91, stated, verified)
- Don't call `ScaffoldMessenger.hideCurrentSnackBar()` from `dispose()`: it calls `setState` on the messenger during teardown and asserts in widget tests with `accessibleNavigation` on. Keep the controller `showSnackBar` returned and `close()` it in a post-frame callback if the messenger is still mounted, as `_ClearedSnackBarListener` in `chat_view.dart` does. (bde3f8, stated, verified)
