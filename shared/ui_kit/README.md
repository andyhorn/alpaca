# UI Kit - Alpaca Design System

A comprehensive design system package for the Alpaca Ollama Client Flutter application.

## Overview

This package provides a complete design system based on Material Design 3, with custom colors, typography, spacing, and component styles tailored for the Alpaca app.

## Features

- **Color System**: Primary, secondary, tertiary, surface, and status colors with light/dark variants
- **Typography**: Complete type scale with Figtree and Geist Mono fonts
- **Spacing**: 4px base grid with convenience helpers
- **Shapes**: Border radius presets for all UI components
- **Shadows**: Elevation levels with light/dark variants
- **Animations**: Duration, easing, and animation presets
- **Theme**: Complete Material 3 theme configuration

## Installation

Add this package to your `pubspec.yaml`:

```yaml
dependencies:
  ui_kit:
    path: ../../shared/ui_kit
```

Then run:

```bash
flutter pub get
```

## Usage

### Import the package

```dart
import 'package:ui_kit/ui_kit.dart';
```

### Colors

```dart
// Primary colors
Container(
  color: AppColors.primary,
  child: Text(
    'Hello',
    style: TextStyle(color: AppColors.onPrimary),
  ),
)

// Surface colors
Container(
  color: AppColors.surface,
  child: Text(
    'Content',
    style: TextStyle(color: AppColors.textPrimary),
  ),
)

// Status colors
Icon(
  Icons.check_circle,
  color: AppColors.success,
)
```

### Typography

```dart
// Headings
Text('Display Large', style: AppTypography.displayLarge)
Text('Headline Medium', style: AppTypography.headlineMedium)
Text('Title Large', style: AppTypography.titleLarge)

// Body text
Text('Body Medium', style: AppTypography.bodyMedium)
Text('Body Small', style: AppTypography.bodySmall)

// Labels
Text('Label Medium', style: AppTypography.labelMedium)

// Code
Text('code', style: AppTypography.code)

// Chat messages
Text('User message', style: AppTypography.chatMessageUser)
Text('Assistant message', style: AppTypography.chatMessageAssistant)
```

### Spacing

```dart
// SizedBox helpers
SizedBox(height: AppSpacing.md)
SizedBox(width: AppSpacing.xl)

// EdgeInsets
Padding(
  padding: AppSpacing.mdInsets,
  child: Text('Content'),
)

// Horizontal/Vertical
Padding(
  padding: AppSpacing.mdHorizontal,
  child: Text('Content'),
)

// Predefined padding
Padding(
  padding: AppSpacing.buttonPadding,
  child: Text('Button'),
)
```

### Shapes

```dart
// BorderRadius
Container(
  decoration: BoxDecoration(
    borderRadius: AppShapes.radiusMdBorder,
  ),
)

// Chat bubbles
Container(
  decoration: BoxDecoration(
    borderRadius: AppShapes.userMessageBorder,
  ),
)

// Buttons
Container(
  decoration: BoxDecoration(
    borderRadius: AppShapes.buttonBorder,
  ),
)

// Cards
Container(
  decoration: BoxDecoration(
    borderRadius: AppShapes.cardBorder,
  ),
)
```

### Shadows

```dart
// Elevation levels
Container(
  decoration: BoxDecoration(
    boxShadow: AppShadows.elevation1,
  ),
)

Container(
  decoration: BoxDecoration(
    boxShadow: AppShadows.elevation3,
  ),
)

// Theme-aware shadows
Container(
  decoration: BoxDecoration(
    boxShadow: AppThemeShadows.cardShadow,
  ),
)
```

### Animations

```dart
// Duration
AnimationController(
  duration: AppDurations.normal,
  vsync: this,
)

// Easing
CurvedAnimation(
  parent: controller,
  curve: AppEasing.easeInOut,
)

// Predefined animations
Animation<Offset> slideUp = AppComponentAnimations.slideUp(controller);
Animation<double> fadeIn = AppComponentAnimations.fadeIn(controller);

// Animation builders
FadeTransition(
  opacity: AppComponentAnimations.fadeIn(controller),
  child: child,
)
```

### Theme

```dart
// Apply theme to MaterialApp
MaterialApp(
  theme: AppTheme.lightTheme,
  darkTheme: AppTheme.darkTheme,
  themeMode: ThemeMode.system,
  home: MyHomePage(),
)

// Access theme colors
final color = Theme.of(context).colorScheme.primary;

// Access theme text styles
final textStyle = Theme.of(context).textTheme.bodyMedium;
```

## Design System Specification

For complete design system documentation, see:
- `docs/design-system/DESIGN_SYSTEM.md` - Full specification
- `docs/design-system/OPENPENCIL_IMPLEMENTATION.md` - OpenPencil design file guide (`PENPOT_IMPLEMENTATION.md` is archived)

## Design File Integration

The design file is built in OpenPencil from `design/ref/tokens.json`, which `python3 design/verify/parity.py` checks against these Dart constants. See `docs/design-system/OPENPENCIL_IMPLEMENTATION.md`. Token names in the file use slashes (`color/primary`, `spacing/md`).

### Color Tokens

All colors are available as OpenPencil color variables:
- `color.primary` / `color.primary_dark`
- `color.secondary` / `color.secondary_dark`
- `color.surface` / `color.surface_dark`
- etc.

### Typography Tokens

All typography styles are available as OpenPencil typography variables (size, letter spacing and line height):
- `text.displayLarge`
- `text.headlineMedium`
- `text.bodyMedium`
- etc.

### Spacing Tokens

All spacing values are available as OpenPencil spacing variables:
- `spacing.xs` (4px)
- `spacing.sm` (8px)
- `spacing.md` (12px)
- etc.

### Radius Tokens

All border radius values are available as OpenPencil radius variables:
- `radius.none` (0px)
- `radius.sm` (6px)
- `radius.md` (12px)
- etc.

## Customization

To customize the design system:

1. **Colors**: Edit `lib/src/colors/app_colors.dart`
2. **Typography**: Edit `lib/src/typography/app_typography.dart`
3. **Spacing**: Edit `lib/src/spacing/app_spacing.dart`
4. **Shapes**: Edit `lib/src/shapes/app_shapes.dart`
5. **Theme**: Edit `lib/src/theme/app_theme.dart`

After making changes, run `flutter pub get` to update dependencies.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run `flutter analyze` to ensure no issues
5. Submit a pull request

## License

This package is part of the Alpaca Ollama Client project and is licensed under the same terms.

## Maintainers

- Andrew (@andrew)

## Version

1.0.0 - Initial release
