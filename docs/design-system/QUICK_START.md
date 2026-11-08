# Quick Start Guide - Alpaca Design System

## Get Started in 5 Minutes

This guide will help you quickly implement the design system in your app.

---

## Step 1: Review the Design System (1 minute)

Open and skim through:
- `docs/design-system/DESIGN_SYSTEM.md` - Full specification
- `docs/design-system/IMPLEMENTATION_SUMMARY.md` - What was created

Key things to note:
- Primary color: `#6B4F36` (Warm Brown)
- Primary font: Figtree
- Monospace font: Geist Mono
- Spacing: 4px base grid
- Buttons: 8px radius, Primary uses `#6B4F36`
- Chat bubbles: 16px radius with custom corners

---

## Step 2: Apply the Theme to Your App (2 minutes)

### Update `apps/alpaca_app/lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';  // Add this import
import 'src/app.dart';
import 'src/app_dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final deps = await AppDependencies.create();
  runApp(AlpacaApp(deps: deps));
}
```

### Update `apps/alpaca_app/lib/src/app.dart`

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ui_kit/ui_kit.dart';  // Add this import

import 'app_dependencies.dart';
import 'router.dart';

class AlpacaApp extends StatefulWidget {
  const AlpacaApp({super.key, required this.deps, this.depsFactory});

  final AppDependencies deps;
  final Future<AppDependencies> Function()? depsFactory;

  @override
  State<AlpacaApp> createState() => _AlpacaAppState();
}

class _AlpacaAppState extends State<AlpacaApp> {
  late final ValueNotifier<AppDependencies> _deps =
      ValueNotifier(widget.deps);
  late final GoRouter _router = buildAppRouter(_deps, _reloadDependencies);

  int _reloadGeneration = 0;

  @override
  void dispose() {
    _router.dispose();
    _deps.dispose();
    super.dispose();
  }

  Future<void> _reloadDependencies() async {
    final generation = ++_reloadGeneration;
    final factory = widget.depsFactory ?? AppDependencies.create;
    final deps = await factory();
    if (!mounted || generation != _reloadGeneration) return;
    _deps.value = deps;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Alpaca',
      debugShowCheckedModeBanner: false,
      // Replace the existing theme with our design system theme
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
```

---

## Step 3: Update Dependencies (1 minute)

### In `apps/alpaca_app/pubspec.yaml`

Make sure `ui_kit` is in your dependencies (it should already be there):

```yaml
dependencies:
  flutter:
    sdk: flutter
  chat_presentation:
    path: ../../features/chat/chat_presentation
  # ... other dependencies
  ui_kit:
    path: ../../shared/ui_kit
  # ... rest of dependencies
```

### Run pub get

```bash
cd /Users/andrew/Development/alpaca/apps/alpaca_app
flutter pub get
```

---

## Step 4: Quick Test (1 minute)

Run your app to see the new theme:

```bash
flutter run -d chrome
```

You should see the app with the new color scheme and typography!

---

## Step 5: Start Using Design Tokens

### In your chat views

Update `features/chat/chat_presentation/lib/src/chat/views/message_bubble.dart`:

```dart
import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';  // Add this import

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.isStreaming = false,
  });

  final Message message;
  final bool isStreaming;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isUser = message.role == Role.user;
    
    // Use design system colors
    final background = isUser
        ? AppColors.primaryContainer
        : AppColors.surfaceContainerHighest;
    final foreground = isUser
        ? AppColors.onPrimaryContainer
        : AppColors.textSecondary;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        // Use design system shapes
        decoration: BoxDecoration(
          color: background,
          borderRadius: isUser
              ? AppShapes.userMessageBorder
              : AppShapes.assistantMessageBorder,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Use design system typography
            Text(
              _labelFor(message.role),
              style: AppTypography.roleLabel.copyWith(color: foreground),
            ),
            const SizedBox(height: AppSpacing.xs),
            // ... rest of your message bubble code
          ],
        ),
      ),
    );
  }

  static String _labelFor(Role role) {
    return switch (role) {
      Role.user => 'You',
      Role.assistant => 'Assistant',
      Role.system => 'System',
      Role.tool => 'Tool',
    };
  }
}
```

### In your buttons

```dart
import 'package:ui_kit/ui_kit.dart';

ElevatedButton(
  onPressed: () {},
  style: ElevatedButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: AppColors.onPrimary,
    padding: AppSpacing.buttonPadding,
    shape: RoundedRectangleBorder(
      borderRadius: AppShapes.buttonBorder,
    ),
    textStyle: AppTypography.labelLarge,
  ),
  child: Text('Send'),
)
```

### In your inputs

```dart
import 'package:ui_kit/ui_kit.dart';

TextField(
  decoration: InputDecoration(
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: AppSpacing.inputPadding,
    border: OutlineInputBorder(
      borderRadius: AppShapes.textFieldBorder,
      borderSide: BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: AppShapes.textFieldBorder,
      borderSide: BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: AppShapes.textFieldBorder,
      borderSide: BorderSide(color: AppColors.primary, width: 2),
    ),
    hintStyle: AppTypography.bodyMedium.copyWith(
      color: AppColors.textMuted,
    ),
  ),
  style: AppTypography.bodyMedium,
)
```

---

## Optional: Build the OpenPencil design file

The design file is generated from scripts in `design/build/` (OpenPencil 0.16.0 CLI):

1. Install the CLI (`@open-pencil/cli` 0.16.0) and keep network access for the Google fonts
2. `design/build/run.sh design/out/alpaca.fig fresh`
3. `design/build/run.sh design/out/alpaca.fig all`
4. Verify with `design/verify/run-verify.sh file-check|audit design/out/alpaca.fig`
5. Follow `OPENPENCIL_IMPLEMENTATION.md` for the structure, API traps and how to change a token

---

## Common Patterns

### Spacing

```dart
// Vertical spacing
SizedBox(height: AppSpacing.md)  // 12px
SizedBox(height: AppSpacing.lg)  // 20px

// Horizontal spacing
SizedBox(width: AppSpacing.xl)   // 24px

// Padding
Padding(
  padding: AppSpacing.mdInsets,  // 12px all sides
  child: Text('Content'),
)

Padding(
  padding: AppSpacing.mdHorizontal,  // 12px left/right
  child: Text('Content'),
)

// Predefined padding
Padding(
  padding: AppSpacing.cardPadding,  // 20px all sides
  child: Text('Card Content'),
)
```

### Colors

```dart
// Background colors
Container(color: AppColors.primary)
Container(color: AppColors.surface)
Container(color: AppColors.surfaceVariant)

// Text colors
Text('Text', style: TextStyle(color: AppColors.textPrimary))
Text('Text', style: TextStyle(color: AppColors.textSecondary))
Text('Text', style: TextStyle(color: AppColors.textMuted))

// Status colors
Icon(Icons.check, color: AppColors.success)
Icon(Icons.warning, color: AppColors.warning)
Icon(Icons.error, color: AppColors.error)
```

### Typography

```dart
// Headings
Text('H1', style: AppTypography.displayLarge)
Text('H2', style: AppTypography.headlineLarge)
Text('H3', style: AppTypography.titleLarge)

// Body
Text('Body', style: AppTypography.bodyMedium)
Text('Small', style: AppTypography.bodySmall)

// Labels
Text('Label', style: AppTypography.labelMedium)
Text('Small Label', style: AppTypography.labelSmall)

// Code
Text('code', style: AppTypography.code)
```

---

## Troubleshooting

### 