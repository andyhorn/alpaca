# Alpaca Ollama Client - Design System

## Overview

This document defines the comprehensive design system for the Alpaca Ollama Client Flutter application. The design system ensures consistency across all platforms (Web, iOS, Android) and provides a foundation for building accessible, maintainable UI components.

**Current Theme Seed:** `#6B4F36` (Warm Brown)

---

## 1. Color System

### 1.1 Color Palette

#### Primary Colors
| Token | Light Mode | Dark Mode | Usage |
|-------|-------------|-----------|-------|
| `color.primary` | `#6B4F36` | `#9E7F62` | Primary brand color, buttons, accents |
| `color.primaryContainer` | `#E8D5C4` | `#4A3424` | Primary containers, surfaces |
| `color.onPrimary` | `#FFFFFF` | `#1A120D` | Text/icons on primary (dark text on the lighter dark primary for AA) |
| `color.onPrimaryContainer` | `#2B180C` | `#E8D5C4` | Text/icons on primary container |

#### Secondary Colors
| Token | Light Mode | Dark Mode | Usage |
|-------|-------------|-----------|-------|
| `color.secondary` | `#7C4A38` | `#A67C6A` | Secondary actions, borders |
| `color.secondaryContainer` | `#F5D9D0` | `#5C3D2C` | Secondary surfaces |
| `color.onSecondary` | `#FFFFFF` | `#FFFFFF` | Text/icons on secondary |
| `color.onSecondaryContainer` | `#331308` | `#F5D9D0` | Text/icons on secondary container |

#### Tertiary Colors
| Token | Light Mode | Dark Mode | Usage |
|-------|-------------|-----------|-------|
| `color.tertiary` | `#9E4738` | `#C87562` | Tertiary actions, status |
| `color.tertiaryContainer` | `#FFD9D1` | `#703728` | Tertiary surfaces |
| `color.onTertiary` | `#FFFFFF` | `#FFFFFF` | Text/icons on tertiary |
| `color.onTertiaryContainer` | `#410002` | `#FFD9D1` | Text/icons on tertiary container |

#### Surface Colors
| Token | Light Mode | Dark Mode | Usage |
|-------|-------------|-----------|-------|
| `color.surface` | `#F8F5F2` | `#1A120D` | Primary surface (cards, sheets) |
| `color.surfaceVariant` | `#E8E0D8` | `#4C443D` | Variant surfaces (subtle differentiation) |
| `color.surfaceContainerHighest` | `#E8D5C4` | `#362A20` | Highest elevation surfaces |
| `color.surfaceContainerHigh` | `#E8D5C4` | `#4A3424` | High elevation surfaces |
| `color.surfaceContainer` | `#F5D9D0` | `#5C3D2C` | Medium elevation surfaces |
| `color.surfaceContainerLow` | `#F8F5F2` | `#1A120D` | Low elevation surfaces |
| `color.surfaceContainerLowest` | `#FFFFFF` | `#0B0603` | Lowest elevation surfaces |

#### Neutral Colors (Zinc/Stone Family)
| Token | Light Mode | Dark Mode | Usage |
|-------|-------------|-----------|-------|
| `color.textPrimary` | `#1F1F1F` | `#E8D5C4` | Primary text (body, headings) |
| `color.textSecondary` | `#4A4A4A` | `#C8B8A8` | Secondary text (subtitles, captions) |
| `color.textTertiary` | `#6B6B6B` | `#B8A898` | Tertiary text (hints, placeholders; the Flutter light hint is `color.textSecondary`, see the Text Field notes) |
| `color.textMuted` | `#A0A0A0` | `#847464` | Muted text (disabled, labels) |
| `color.border` | `#E8E0D8` | `#4C443D` | Borders, dividers |
| `color.borderStrong` | `#4A4A4A` | `#7C6C5C` | Strong borders |
| `color.borderSubtle` | `#E8E0D8` | `#4C443D` | Subtle borders |

#### Status Colors
| Token | Light Mode | Dark Mode | Usage |
|-------|-------------|-----------|-------|
| `color.success` | `#2E7D32` | `#4CAF50` | Success states, confirmations |
| `color.successContainer` | `#C8E6C9` | `#1B5E20` | Success surfaces |
| `color.onSuccess` | `#FFFFFF` | `#FFFFFF` | Text/icons on success |
| `color.onSuccessContainer` | `#005005` | `#C8E6C9` | Text/icons on success container |
| `color.warning` | `#FF8F00` | `#FF9800` | Warning states, alerts |
| `color.warningContainer` | `#FFE0B2` | `#E65100` | Warning surfaces |
| `color.onWarning` | `#000000` | `#000000` | Text/icons on warning |
| `color.onWarningContainer` | `#FF6F00` | `#FFE0B2` | Text/icons on warning container |
| `color.error` | `#C62828` | `#EF5350` | Error states, failures |
| `color.errorContainer` | `#FFCDD2` | `#B71C1C` | Error surfaces |
| `color.onError` | `#FFFFFF` | `#FFFFFF` | Text/icons on error |
| `color.onErrorContainer` | `#650000` | `#FFCDD2` | Text/icons on error container |
| `color.info` | `#0288D1` | `#29B6F6` | Information states |
| `color.infoContainer` | `#B3E5FC` | `#0277BD` | Information surfaces |
| `color.onInfo` | `#FFFFFF` | `#FFFFFF` | Text/icons on info |
| `color.onInfoContainer` | `#004C67` | `#B3E5FC` | Text/icons on info container |

#### Background Colors
| Token | Light Mode | Dark Mode | Usage |
|-------|-------------|-----------|-------|
| `color.background` | `#FAFAFA` | `#0B1117` | Page/background color |
| `color.onBackground` | `#1F1F1F` | `#E8D5C4` | Text on background |

### 1.2 Semantic Color Mapping

**For Chat Messages:**
- User messages: `color.primaryContainer` background, `color.onPrimaryContainer` text
- Assistant messages: `color.surfaceContainerHighest` background, `color.onSurfaceVariant` text
- System messages: `color.surfaceVariant` background, `color.textTertiary` text
- Error messages: `color.errorContainer` background, `color.onErrorContainer` text

**For Buttons:**
- Primary: `color.primary` background, `color.onPrimary` text
- Secondary: `color.secondaryContainer` background, `color.onSecondaryContainer` text
- Tertiary: `color.tertiaryContainer` background, `color.onTertiaryContainer` text
- Danger: `color.error` background, `color.onError` text

**For Inputs:**
- Enabled: `color.surface` background, `color.border` border
- Focused: `color.primary` border (2px)
- Error: `color.error` border
- Disabled: `color.surfaceContainerLowest` background, `color.borderSubtle` border

---

## 2. Typography System

### 2.1 Font Families

**Primary Font:** `Figtree` (Friendly geometric sans, excellent for UI; SIL OFL 1.1)
- Weights: 400 (Regular), 500 (Medium), 700 (Bold)
- Styles: Normal

**Secondary Font:** `Geist Mono` (For code, monospace content)
- Weights: 400 (Regular)
- Styles: Normal

**Fallback Stack:**
```
Figtree, -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, sans-serif
```

### 2.2 Type Scale

Weights: `displayLarge` to `headlineSmall` and `titleLarge` use 700; `titleMedium`, `titleSmall` and all labels use 500; body and code use 400. The app registers only Figtree 400, 500 and 700, so there is no 600 style. In the OpenPencil file the line height is a pixel value (ratio x size); in the archived Penpot file it was stored as a ratio (line height / size), for example 1.5 for 16/24.

| Token | Size (px) | Size (sp) | Line Height (px) | Letter Spacing | Usage |
|-------|-----------|-----------|-------------|----------------|-------|
| `text.displayLarge` | 57 | 57 | 64 | -0.25 | Large display headings |
| `text.displayMedium` | 45 | 45 | 52 | 0 | Medium display headings |
| `text.displaySmall` | 36 | 36 | 44 | 0 | Small display headings |
| `text.headlineLarge` | 32 | 32 | 40 | 0 | Primary headings |
| `text.headlineMedium` | 28 | 28 | 36 | 0 | Section headings |
| `text.headlineSmall` | 24 | 24 | 32 | 0 | Subsection headings |
| `text.titleLarge` | 22 | 22 | 28 | 0 | Card titles, dialog titles |
| `text.titleMedium` | 18 | 18 | 24 | 0.15 | Subtitles, secondary titles |
| `text.titleSmall` | 16 | 16 | 24 | 0.1 | Tertiary titles |
| `text.bodyLarge` | 18 | 18 | 28 | 0.5 | Primary body text |
| `text.bodyMedium` | 16 | 16 | 24 | 0.25 | Standard body text |
| `text.bodySmall` | 14 | 14 | 20 | 0.25 | Secondary body text, captions |
| `text.labelLarge` | 16 | 16 | 24 | 0.1 | Large labels, form labels |
| `text.labelMedium` | 14 | 14 | 20 | 0.5 | Medium labels, button text |
| `text.labelSmall` | 12 | 12 | 16 | 0.4 | Small labels, hints, metadata |
| `text.code` | 14 | 14 | 20 | 0 | Code blocks, monospace text |

### 2.3 Typography Styles

**Heading Styles:**
- `heading1`: `text.displayLarge`, `color.textPrimary`, `fontWeight: 700`
- `heading2`: `text.displayMedium`, `color.textPrimary`, `fontWeight: 700`
- `heading3`: `text.displaySmall`, `color.textPrimary`, `fontWeight: 700`
- `heading4`: `text.headlineLarge`, `color.textPrimary`, `fontWeight: 700`
- `heading5`: `text.headlineMedium`, `color.textPrimary`, `fontWeight: 700`
- `heading6`: `text.headlineSmall`, `color.textPrimary`, `fontWeight: 700`

**Body Styles:**
- `body`: `text.bodyMedium`, `color.textPrimary`, `fontWeight: 400`
- `bodySecondary`: `text.bodyMedium`, `color.textSecondary`, `fontWeight: 400`
- `bodySmall`: `text.bodySmall`, `color.textSecondary`, `fontWeight: 400`

**Label Styles:**
- `label`: `text.labelMedium`, `color.textPrimary`, `fontWeight: 500`
- `labelSmall`: `text.labelSmall`, `color.textSecondary`, `fontWeight: 500`

**Code Styles:**
- `code`: `text.code`, `color.textTertiary`, `fontFamily: Geist Mono`, `fontWeight: 400`
- `codeBlock`: `text.bodySmall`, `color.textPrimary`, `fontFamily: Geist Mono`, `background: color.surfaceVariant`

---

## 3. Spacing System

### 3.1 Spacing Scale (4px Base Grid)

| Token | Value (px) | Value (rem) | Usage |
|-------|-------------|-------------|-------|
| `spacing.none` | 0 | 0 | No spacing |
| `spacing.xs` | 4 | 0.25 | Tight spacing (icon padding) |
| `spacing.sm` | 8 | 0.5 | Small spacing (inline elements) |
| `spacing.md` | 12 | 0.75 | Medium spacing (default gap) |
| `spacing.mdLg` | 16 | 1 | Medium-large spacing (standard padding) |
| `spacing.lg` | 20 | 1.25 | Large spacing (card padding) |
| `spacing.xl` | 24 | 1.5 | Extra large spacing (section gaps) |
| `spacing.xl2` | 28 | 1.75 | Section spacing |
| `spacing.xxl` | 32 | 2 | Extra-extra large spacing (page margins) |
| `spacing.xxl2` | 36 | 2.25 | Large section gaps |
| `spacing.xxl3` | 40 | 2.5 | Extra large section gaps |
| `spacing.xxl4` | 44 | 2.75 | Touch target minimum |
| `spacing.xxl5` | 48 | 3 | Large touch targets |

### 3.2 Common Spacing Patterns

**Padding:**
- `padding.xs`: `spacing.sm` (8px)
- `padding.sm`: `spacing.md` (12px)
- `padding.md`: `spacing.mdLg` (16px)
- `padding.lg`: `spacing.lg` (20px)
- `padding.xl`: `spacing.xl` (24px)

**Margin:**
- `margin.xs`: `spacing.sm` (8px)
- `margin.sm`: `spacing.md` (12px)
- `margin.md`: `spacing.mdLg` (16px)
- `margin.lg`: `spacing.xl` (24px)
- `margin.xl`: `spacing.xxl` (32px)

**Gaps:**
- `gap.xs`: `spacing.sm` (8px)
- `gap.sm`: `spacing.md` (12px)
- `gap.md`: `spacing.mdLg` (16px)
- `gap.lg`: `spacing.xl` (24px)

---

## 4. Shape & Radius System

### 4.1 Border Radius Scale

| Token | Value (px) | Usage |
|-------|-------------|-------|
| `radius.none` | 0 | Sharp corners |
| `radius.xs` | 4 | Subtle rounding (dividers, inputs) |
| `radius.sm` | 6 | Small rounding (badges, pills) |
| `radius.sm2` | 8 | Standard rounding (buttons, cards) |
| `radius.md` | 12 | Medium rounding (large buttons, dialogs) |
| `radius.mdLg` | 16 | Medium-large rounding (chat bubbles) |
| `radius.lg` | 20 | Large rounding (large cards) |
| `radius.xl` | 24 | Extra large rounding (hero sections) |
| `radius.xxl` | 28 | Extra-extra large rounding (featured cards) |
| `radius.full` | 9999 | Full circle/pill |

### 4.2 Shape Patterns

**Chat Bubbles:**
- User: `radius.mdLg` (16px) all corners, except bottom-right `radius.sm` (6px)
- Assistant: `radius.mdLg` (16px) all corners, except bottom-left `radius.sm` (6px)
- System: `radius.sm2` (8px) all corners

**Buttons:**
- Primary/Secondary: `radius.sm2` (8px)
- Pill buttons: `radius.full` (9999px)
- Icon buttons: `radius.sm` (6px)

**Cards:**
- Standard: `radius.md` (12px)
- Elevated: `radius.lg` (20px)
- Featured: `radius.xl` (24px)

**Inputs:**
- Text fields: `radius.sm2` (8px)
- Search bars: `radius.full` (9999px)
- Text areas: `radius.sm2` (8px)

**Dialogs & Modals:**
- Dialogs: `radius.lg` (20px)
- Bottom sheets: `radius.xl` top, `radius.none` bottom
- Popovers: `radius.md` (12px)

---

## 5. Elevation & Shadows

### 5.1 Elevation Scale

| Token | Shadow (Light) | Shadow (Dark) | Usage |
|-------|-----------------|---------------|-------|
| `elevation.none` | none | none | Flat surfaces |
| `elevation.level1` | `0 1px 2px rgba(0,0,0,0.06), 0 1px 3px rgba(0,0,0,0.10)` | `0 1px 2px rgba(0,0,0,0.20), 0 1px 3px rgba(0,0,0,0.24)` | Subtle elevation (cards) |
| `elevation.level2` | `0 1px 2px rgba(0,0,0,0.06), 0 4px 8px rgba(0,0,0,0.10)` | `0 1px 2px rgba(0,0,0,0.20), 0 4px 8px rgba(0,0,0,0.24)` | Low elevation (raised cards) |
| `elevation.level3` | `0 2px 4px rgba(0,0,0,0.06), 0 8px 16px rgba(0,0,0,0.10)` | `0 2px 4px rgba(0,0,0,0.20), 0 8px 16px rgba(0,0,0,0.24)` | Medium elevation (dialogs) |
| `elevation.level4` | `0 4px 8px rgba(0,0,0,0.06), 0 16px 24px rgba(0,0,0,0.10)` | same as light | High elevation (modals) |
| `elevation.level5` | `0 8px 16px rgba(0,0,0,0.06), 0 24px 32px rgba(0,0,0,0.10)` | same as light | Maximum elevation (tooltips) |

### 5.2 Shadow Colors

**Light Mode Shadows:**
- Use `rgba(0, 0, 0, opacity)` with opacity values 0.06 (ambient) and 0.10 (direct)
- Ambient layer: Lower offset, softer blur (e.g., `0 1px 2px rgba(0,0,0,0.06)`)
- Direct layer: Higher offset, wider blur (e.g., `0 4px 8px rgba(0,0,0,0.10)`)

**Dark Mode Shadows:**
- Use `rgba(0, 0, 0, opacity)` with higher opacity values (0.20 ambient, 0.24 direct)
- Levels 1 to 3 have dark values (`darkElevation1` to `darkElevation3` in `shared/ui_kit/lib/src/shadows/app_shadows.dart`); `AppShadows.getElevation` returns the light shadows for levels 4 and 5 in dark mode
- Replace drop shadows with inner glows or 1px borders for elevated surfaces
- For cards: Use subtle 1px border with `color.borderSubtle` instead of shadows

---

## 6. Icon System

### 6.1 Icon Library

**Primary Icon Set:** Material Icons (from Flutter's `Icons` class)
- Consistent with Material Design 3
- Full coverage for all UI needs
- Automatically scales and colors

### 6.2 Icon Sizes

| Token | Size (px) | Usage |
|-------|-----------|-------|
| `icon.xs` | 12 | Tiny icons (status indicators) |
| `icon.sm` | 16 | Small icons (list items, badges) |
| `icon.md` | 20 | Medium icons (buttons, toolbars) |
| `icon.mdLg` | 24 | Medium-large icons (primary actions) |
| `icon.lg` | 28 | Large icons (hero sections, empty states) |
| `icon.xl` | 32 | Extra large icons (featured actions) |
| `icon.xxl` | 40 | Extra-extra large icons (app icons, logos) |

### 6.3 Icon Colors

**On Surfaces:**
- Primary: `color.textPrimary`
- Secondary: `color.textSecondary`
- Tertiary: `color.textTertiary`
- Muted: `color.textMuted`

**On Colored Backgrounds:**
- On Primary: `color.onPrimary`
- On Secondary: `color.onSecondary`
- On Tertiary: `color.onTertiary`
- On Error: `color.onError`
- On Success: `color.onSuccess`
- On Warning: `color.onWarning`
- On Info: `color.onInfo`

### 6.4 Icon Buttons

**Sizes:**
- Small: 32px container, 16px icon (`icon.sm`)
- Medium: 40px container, 20px icon (`icon.md`)
- Large: 48px container, 24px icon (`icon.mdLg`)

**Padding:**
- Touch target: Minimum 44px x 44px
- Icon centered within container

---

## 7. Component Specifications

### 7.1 Buttons

**Primary Button:**
- Background: `color.primary`
- Text: `color.onPrimary`
- Border: None
- Radius: `radius.sm2` (8px)
- Padding: `spacing.mdLg` (16px) horizontal, `spacing.sm` (8px) vertical
- Typography: `text.labelLarge` (16px), `fontWeight: 500`
- States:
  - Default: As above
  - Hover: Background `color.primary` darkened by 10%
  - Focus: 2px outline with `color.primary` at 50% opacity
  - Active: Background `color.primary` darkened by 20%
  - Disabled: Background `color.surfaceContainerLowest`, text `color.textMuted`

**Secondary Button:**
- Background: `color.secondaryContainer`
- Text: `color.onSecondaryContainer`
- Border: 1px `color.border`
- Radius: `radius.sm2` (8px)
- Padding: Same as primary
- Typography: Same as primary

**Tertiary Button:**
- Background: Transparent
- Text: `color.primary`
- Border: None
- Radius: `radius.sm2` (8px)
- Padding: Same as primary
- Typography: Same as primary

**Icon Button:**
- Container: 40px x 40px (medium), 48px x 48px (large)
- Icon: Centered, sized appropriately
- Background: Transparent (default), `color.surfaceVariant` (hover)
- Border: None
- Radius: `radius.sm` (6px)
- States: Same hover/focus/active as primary

**Pill Button:**
- Background: `color.primary`
- Text: `color.onPrimary`
- Border: None
- Radius: `radius.full` (9999px)
- Padding: `spacing.md` (12px) horizontal, `spacing.xs` (4px) vertical
- Typography: `text.labelMedium` (14px), `fontWeight: 500`

### 7.2 Inputs

**Text Field:**
- Background: `color.surface`
- Border: 1px `color.border`
- Radius: `radius.sm2` (8px)
- Padding: `spacing.md` (12px) horizontal, `spacing.sm` (8px) vertical
- Typography: `text.bodyMedium` (16px)
- Placeholder: `color.textTertiary` on `color.surface`, `color.textSecondary` in the Search Bar (on `color.surfaceVariant`). The Flutter input theme fills inputs with `color.surfaceContainerHighest` and sets the hint to `color.textSecondary` in light (tertiary is 3.74:1 there) and `color.textTertiary` in dark (6.03:1)
- States:
  - Default: As above
  - Focus: Border 2px `color.primary`, no background change
  - Error: Border 1px `color.error`
  - Disabled: Background `color.surfaceContainerLowest`, border `color.borderSubtle`

**Text Area:**
- Same as text field but with:
- Min height: 100px
- Vertical padding: `spacing.md` (12px)
- Resizable: Vertical only

**Search Bar:**
- Background: `color.surfaceVariant`
- Border: None
- Radius: `radius.full` (9999px)
- Padding: `spacing.mdLg` (16px) horizontal, `spacing.md` (12px) vertical
- Icon: Leading search icon (`color.textMuted`)
- Typography: `text.bodyMedium` (16px)

### 7.3 Cards

**Standard Card:**
- Background: `color.surface`
- Border: None (or 1px `color.borderSubtle` if needed)
- Radius: `radius.md` (12px)
- Elevation: `elevation.level1`
- Padding: `spacing.lg` (20px)
- Shadow: As per elevation level

**Elevated Card:**
- Background: `color.surfaceContainer`
- Border: None
- Radius: `radius.lg` (20px)
- Elevation: `elevation.level2`
- Padding: `spacing.xl` (24px)

**Chat Message Card:**
- Background: Varies by role (see semantic color mapping)
- Border: None
- Radius: Custom per role (see shape patterns)
- Padding: `spacing.mdLg` (16px) horizontal, `spacing.sm` (8px) vertical
- Max width: 560px
- Margin: `spacing.sm` (8px) vertical

### 7.4 Dialogs & Modals

**Dialog:**
- Background: `color.surface`
- Border: None
- Radius: `radius.lg` (20px)
- Elevation: `elevation.level3`
- Padding: `spacing.xl` (24px)
- Max width: 560px
- Actions: Right-aligned button row with `spacing.md` (12px) gap

**Bottom Sheet:**
- Background: `color.surface`
- Border: None
- Radius: `radius.xl` (24px) top-left and top-right, `radius.none` bottom
- Elevation: `elevation.level3`
- Padding: `spacing.xl` (24px)
- Drag handle: 4px x 32px bar at top with `color.border`

**Full-Screen Modal:**
- Background: `color.surface`
- Border: None
- Radius: `radius.none`
- Elevation: None (full screen)
- Padding: `spacing.xxl` (32px) or system default

### 7.5 Navigation

**Bottom Navigation Bar:**
- Background: `color.surface`
- Border: 1px `color.borderSubtle` at top
- Height: 64px (standard), 80px (with labels)
- Icon size: `icon.md` (20px)
- Icon color: `color.textMuted` (inactive), `color.primary` (active)
- Label: `text.labelSmall` (12px), `color.textMuted` (inactive), `color.primary` (active)

**Tab Bar:**
- Background: `color.surface`
- Border: None
- Height: 48px
- Tab padding: `spacing.mdLg` (16px) horizontal, `spacing.sm` (8px) vertical
- Tab indicator: 2px bottom border with `color.primary`
- Typography: `text.labelMedium` (14px), `fontWeight: 500`
- States:
  - Default: Text `color.textSecondary`
  - Selected: Text `color.primary`, indicator visible
  - Hover: Text `color.textPrimary`

**Sidebar:**
- Width: 240px (collapsed: 64px)
- Background: `color.surface`
- Border: 1px `color.borderSubtle` at right
- Item padding: `spacing.md` (12px) horizontal, `spacing.sm` (8px) vertical
- Icon: `icon.md` (20px)
- Typography: `text.labelMedium` (14px)
- States:
  - Default: Text `color.textSecondary`, icon `color.textMuted`
  - Hover: Background `color.surfaceVariant`, text `color.textPrimary`
  - Selected: Background `color.primaryContainer`, text `color.primary`, icon `color.primary`

### 7.6 Lists

**List Item:**
- Background: `color.surface`
- Border: None
- Padding: `spacing.mdLg` (16px) horizontal, `spacing.md` (12px) vertical
- Height: 56px (single line), 72px (two lines)
- Typography: `text.bodyMedium` (16px) primary, `text.bodySmall` (14px) secondary
- States:
  - Default: As above
  - Hover: Background `color.surfaceVariant`
  - Active: Background `color.surfaceContainerLow`
  - Selected: Background `color.primaryContainer`

**Section Header:**
- Background: `color.surface`
- Border: None
- Padding: `spacing.mdLg` (16px) horizontal, `spacing.sm` (8px) vertical
- Typography: `text.labelSmall` (12px), `color.textMuted`, uppercase
- Stick to top: Yes

**Divider:**
- Height: 1px
- Color: `color.borderSubtle`
- Margin: `spacing.sm` (8px) vertical
- Indent: `spacing.mdLg` (16px) horizontal (for inset dividers)

### 7.7 Chips & Badges

**Filter Chip:**
- Background: `color.surfaceVariant`
- Border: None
- Radius: `radius.full` (9999px)
- Padding: `spacing.sm` (8px) horizontal, `spacing.xs` (4px) vertical
- Typography: `text.labelSmall` (12px), `fontWeight: 500`
- Icon: Trailing close icon (`icon.xs` (12px))
- States:
  - Default: As above
  - Selected: Background `color.primaryContainer`, text `color.primary`
  - Hover: Background `color.surfaceContainerLow`

**Choice Chip:**
- Background: `color.surfaceVariant`
- Border: None
- Radius: `radius.full` (9999px)
- Padding: `spacing.md` (12px) horizontal, `spacing.xs` (4px) vertical
- Typography: `text.labelMedium` (14px)
- States:
  - Default: As above
  - Selected: Background `color.primaryContainer`, text `color.primary`

**Badge:**
- Background: `color.primary` (or semantic color)
- Border: None
- Radius: `radius.full` (9999px)
- Padding: `spacing.xs` (4px) horizontal, `spacing.xs` (4px) vertical
- Typography: `text.labelSmall` (12px), `fontWeight: 500`, `color.onPrimary`

**Status Badge:**
- Background: Semantic color (`color.success`, `color.warning`, `color.error`, etc.)
- Border: None
- Radius: `radius.sm` (6px)
- Padding: `spacing.xs` (4px) horizontal, `spacing.xs` (4px) vertical
- Typography: `text.labelSmall` (12px), `fontWeight: 500`, appropriate on-color

### 7.8 Progress Indicators

**Linear Progress Bar:**
- Background: `color.surfaceVariant`
- Bar: `color.primary`
- Radius: `radius.full` (9999px)
- Height: 4px
- Animation: Smooth transition (300ms ease-in-out)

**Circular Progress Indicator:**
- Color: `color.primary`
- Stroke width: 4px
- Size: 24px (small), 40px (medium), 48px (large)
- Animation: Continuous rotation (1.5s linear)

**Spinner:**
- Same as circular progress indicator
- Used for loading states

### 7.9 Tooltips

**Tooltip:**
- Background: `color.textPrimary` (light) or `color.surface` (dark)
- Text: `color.surface` (light) or `color.textPrimary` (dark)
- Border: None
- Radius: `radius.sm` (6px)
- Padding: `spacing.sm` (8px) horizontal, `spacing.xs` (4px) vertical
- Typography: `text.labelSmall` (12px)
- Elevation: `elevation.level5`
- Arrow: 8px triangle pointing to source
- Animation: Fade in (200ms ease-out)
- Delay: 500ms on hover

### 7.10 Empty States

**Empty State:**
- Icon: `icon.xl` (32px) or `icon.xxl` (40px)
- Icon color: `color.textMuted`
- Title: `text.titleLarge` (22px), `color.textSecondary`, centered
- Subtitle: `text.bodyMedium` (16px), `color.textTertiary`, centered, max width 360px
- Action button: Primary button, centered below text
- Padding: `spacing.xxl` (32px) all sides

---

## 8. Animation & Motion

### 8.1 Duration Scale

| Token | Duration (ms) | Usage |
|-------|---------------|-------|
| `duration.instant` | 0 | Immediate feedback |
| `duration.fast` | 100 | Small UI changes (button press) |
| `duration.normal` | 200 | Standard transitions (hover, focus) |
| `duration.medium` | 300 | Modal open/close, page transitions |
| `duration.slow` | 400 | Complex animations, large movements |
| `duration.slower` | 500 | Dramatic transitions, hero animations |

### 8.2 Easing Curves

| Token | CSS Easing | Usage |
|-------|------------|-------|
| `easing.linear` | `linear` | Continuous animations (spinners) |
| `easing.easeOut` | `cubic-bezier(0.25, 0.1, 0.25, 1)` | Exit animations |
| `easing.easeIn` | `cubic-bezier(0.42, 0, 1, 1)` | Entrance animations |
| `easing.easeInOut` | `cubic-bezier(0.42, 0, 0.58, 1)` | Standard transitions |
| `easing.ease` | `ease` | Default easing |
| `easing.emphasized` | `cubic-bezier(0.2, 0, 0, 1)` | Emphasized actions |
| `easing.standard` | `cubic-bezier(0.4, 0, 0.2, 1)` | Standard Material easing |

### 8.3 Animation Patterns

**Page Transitions:**
- Duration: `duration.medium` (300ms)
- Easing: `easing.easeInOut`
- Type: Slide from right (forward), slide from left (backward)

**Modal Transitions:**
- Duration: `duration.medium` (300ms)
- Easing: `easing.easeOut`
- Type: Fade + scale from center

**Dialog Transitions:**
- Duration: `duration.normal` (200ms)
- Easing: `easing.easeOut`
- Type: Fade + slide from bottom

**Bottom Sheet Transitions:**
- Duration: `duration.medium` (300ms)
- Easing: `easing.easeOut`
- Type: Slide from bottom

**Button Press:**
- Duration: `duration.fast` (100ms)
- Easing: `easing.easeOut`
- Type: Scale down to 0.95

**Hover States:**
- Duration: `duration.normal` (200ms)
- Easing: `easing.easeInOut`
- Type: Opacity/color change

**Focus States:**
- Duration: `duration.instant` (0ms) or `duration.fast` (100ms)
- Type: Immediate outline appearance

**Loading States:**
- Duration: `duration.slow` (400ms)
- Easing: `easing.linear`
- Type: Fade in/out of skeleton

---

## 9. Accessibility

### 9.1 Color Contrast

**Minimum Ratios:**
- Body text: 4.5:1 (WCAG AA)
- Large text (≥ 24px): 3:1 (WCAG AA)
- UI Components: 3:1 (WCAG AA)
- Target: 7:1 (WCAG AAA) where possible

**Contrast Pairs** (measured from `design/ref/tokens.json`, WCAG relative luminance, on `color.surface`; asserted by `shared/ui_kit/test/contrast_test.dart`):

| Pair | Light | Dark | AA body text (4.5:1) |
|------|-------|------|----------------------|
| `color.textPrimary` | 15.18:1 | 12.98:1 | pass |
| `color.textSecondary` | 8.16:1 | 9.57:1 | pass |
| `color.textTertiary` | 4.91:1 | 8.00:1 | pass |
| `color.textMuted` | 2.41:1 | 4.10:1 | fails: disabled text only, never hints or placeholders |
| `color.onPrimary` on `color.primary` | 7.51:1 | 4.99:1 | pass |

Remaining known gaps:
- Rule: do not place `color.textTertiary` on `color.surfaceContainer` in dark mode (4.21:1, `#5C3D2C`). The Flutter app and the design file do not, and lightening the token enough to pass would make it nearly the same as `color.textSecondary`, so the pair is avoided, not asserted.
- Light `color.textTertiary` is 4.08:1 on `color.surfaceVariant`, so placeholders on `surfaceVariant` (the Search Bar) use `color.textSecondary` (6.79:1 light, 4.94:1 dark).
- `color.textMuted` is for disabled content, which WCAG exempts.
- The design file's accessibility lint (`openpencil lint design/out/alpaca.fig --preset accessibility`) reports no `color-contrast` findings; results are in `design/README.md`.

### 9.2 Touch Targets

**Minimum Sizes:**
- Interactive elements: 44px x 44px minimum
- Icon buttons: 44px x 44px (icon can be smaller, but touch area must be 44px)
- List items: 44px height minimum
- Buttons: 44px height minimum

In the Flutter theme `IconButton` keeps a 40px visual size with a 48px hit area (`tapTargetSize: padded`), text and filled buttons have a 48px minimum, and the Thought process toggle is at least 44px tall. The design file models the 48px hit area on the Server card and Model card actions and the Banner close button; the remaining lint hits are listed in `design/README.md`.

**Spacing:**
- Touch targets must have at least 8px spacing between them
- Exceptions allowed for dense tables with clear visual separation

### 9.3 Keyboard Navigation

**Focus Indicators:**
- Width: 2px
- Color: `color.primary` at 50% opacity (or system default)
- Offset: 2px from element edge
- Radius: Matches element radius + 2px

**Focus Order:**
- Follows visual layout (left-to-right, top-to-bottom)
- Modal/dialog content traps focus
- Skip links for decorative elements

**Keyboard Shortcuts:**
- Enter/Space: Activate buttons, links, checkboxes
- Escape: Close modals, dialogs, dropdowns
- Tab: Navigate forward
- Shift+Tab: Navigate backward
- Arrow keys: Navigate within components (menus, tabs)

### 9.4 Screen Reader Support

**Semantic HTML:**
- Use proper heading hierarchy (h1 > h2 > h3 > ...)
- Label all form inputs with `<label>` or `aria-label`
- Use `aria-live` regions for dynamic content
- Provide `alt` text for images

**ARIA Attributes:**
- `aria-label`: Override text for screen readers
- `aria-labelledby`: Reference existing text as label
- `aria-describedby`: Reference existing text as description
- `aria-hidden`: Hide decorative elements
- `aria-expanded`: State for expandable elements
- `aria-selected`: State for selected items
- `aria-pressed`: State for toggle buttons
- `aria-checked`: State for checkboxes, radio buttons

### 9.5 Reduced Motion

**Media Query:**
```css
@media (prefers-reduced-motion: reduce) {
  /* Replace animations with static states */
  animation: none;
  transition: none;
}
```

**Fallbacks:**
- Loading states: Show static skeleton instead of animation
- Progress indicators: Show static bar instead of animation
- Transitions: Instant state changes

---

## 10. Implementation Guidelines

### 10.1 Flutter Implementation

**Color Scheme:**
```dart
ColorScheme.fromSeed(
  seedColor: const Color(0xFF6B4F36),
  brightness: Brightness.light,
)
```

**Theme Data:**
```dart
ThemeData(
  colorScheme: colorScheme,
  useMaterial3: true,
  fontFamily: 'Figtree',
  textTheme: TextTheme(
    displayLarge: TextStyle(...),
    // ... all text styles
  ),
)
```

**Dark Theme:**
```dart
ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF6B4F36),
    brightness: Brightness.dark,
  ),
  useMaterial3: true,
  fontFamily: 'Figtree',
)
```

### 10.2 Design File Implementation

The design file is built in OpenPencil; see `OPENPENCIL_IMPLEMENTATION.md` and `design/README.md`. The tree below is the original Penpot token plan, kept as historical.

**Token Structure (historical, Penpot):**
```
Design System/
├── Colors/
│   ├── Primary/
│   │   ├── primary
│   │   ├── primaryContainer
│   │   ├── onPrimary
│   │   └── onPrimaryContainer
│   ├── Secondary/
│   ├── Tertiary/
│   ├── Surface/
│   ├── Text/
│   ├── Border/
│   ├── Status/
│   └── Background/
├── Typography/
│   ├── Font Families/
│   │   ├── Figtree
│   │   └── Geist Mono
│   ├── Font Sizes/
│   │   ├── displayLarge
│   │   ├── displayMedium
│   │   ├── ...
│   ├── Font Weights/
│   │   ├── 400
│   │   ├── 500
│   │   └── 700
│   └── Line Heights/
│       ├── 24
│       ├── 28
│       └── ...
├── Spacing/
│   ├── xs
│   ├── sm
│   ├── md
│   ├── lg
│   └── xl
├── Radius/
│   ├── none
│   ├── xs
│   ├── sm
│   ├── md
│   └── lg
├── Shadows/
│   ├── level1
│   ├── level2
│   ├── level3
│   └── level4
└── Components/
    ├── Buttons/
    │   ├── Primary
    │   ├── Secondary
    │   └── Icon
    ├── Inputs/
    │   ├── Text Field
    │   └── Text Area
    └── ...
```

### 10.3 Shared UI Kit Package

The `shared/ui_kit` package should contain:

```
ui_kit/
├── lib/
│   ├── src/
│   │   ├── colors/
│   │   │   ├── app_colors.dart
│   │   │   └── color_tokens.dart
│   │   ├── typography/
│   │   │   ├── app_typography.dart
│   │   │   └── text_styles.dart
│   │   ├── spacing/
│   │   │   └── app_spacing.dart
│   │   ├── shapes/
│   │   │   └── app_shapes.dart
│   │   ├── shadows/
│   │   │   └── app_shadows.dart
│   │   ├── animations/
│   │   │   └── app_animations.dart
│   │   ├── components/
│   │   │   ├── buttons/
│   │   │   │   ├── primary_button.dart
│   │   │   │   ├── secondary_button.dart
│   │   │   │   └── icon_button.dart
│   │   │   ├── inputs/
│   │   │   │   ├── text_field.dart
│   │   │   │   └── text_area.dart
│   │   │   ├── cards/
│   │   │   │   └── card.dart
│   │   │   └── ...
│   │   └── theme/
│   │       ├── app_theme.dart
│   │       └── dark_theme.dart
│   └── ui_kit.dart
└── pubspec.yaml
```

---

## 11. Design File Structure

The current file is `design/out/alpaca.fig`, generated by `design/build/` (see `OPENPENCIL_IMPLEMENTATION.md`). It is a single page holding:

- Variable collections: `Color` (modes `Light` and `Dark`), `Spacing`, `Radius`, `Typography`, `Border`
- 33 icon components and 30 components
- Foundations boards: `Colors`, `Typography`, `Spacing, Radius & Elevation`, `Colors (Dark)`
- 17 light screens and 17 dark clones named `<name> (Dark)`, plus `Components (Dark)`
- `Cover` and `Section: <label>` header strips

The outline below is the original planned Penpot structure, kept as historical.

### 11.1 Page Structure (historical)

```
Alpaca Design System.pen
├── Cover (Status, Version, Links)
├── Design System/
│   ├── Colors/
│   │   ├── Color Palette
│   │   ├── Semantic Colors
│   │   └── Usage Guidelines
│   ├── Typography/
│   │   ├── Type Scale
│   │   ├── Font Specimens
│   │   └── Text Styles
│   ├── Spacing & Layout/
│   │   ├── Spacing Scale
│   │   ├── Grid System
│   │   └── Breakpoints
│   ├── Shapes & Elevation/
│   │   ├── Border Radius
│   │   ├── Shadows
│   │   └── Elevation
│   └── Icons/
│       ├── Icon Library
│       ├── Icon Sizes
│       └── Usage
├── Components/
│   ├── Buttons/
│   │   ├── Primary Button
│   │   ├── Secondary Button
│   │   ├── Tertiary Button
│   │   └── Icon Button
│   ├── Inputs/
│   │   ├── Text Field
│   │   ├── Text Area
│   │   └── Search Bar
│   ├── Cards/
│   │   ├── Standard Card
│   │   ├── Elevated Card
│   │   └── Chat Message
│   ├── Navigation/
│   │   ├── Bottom Navigation
│   │   ├── Tab Bar
│   │   └── Sidebar
│   ├── Lists/
│   │   ├── List Item
│   │   ├── Section Header
│   │   └── Divider
│   ├── Chips & Badges/
│   │   ├── Filter Chip
│   │   ├── Choice Chip
│   │   ├── Badge
│   │   └── Status Badge
│   ├── Progress/
│   │   ├── Linear Progress
│   │   ├── Circular Progress
│   │   └── Spinner
│   ├── Tooltips/
│   │   └── Tooltip
│   └── Empty States/
│       └── Empty State
├── Screens/
│   ├── Chat/
│   │   ├── Chat Screen
│   │   ├── Chat Input
│   │   └── Message Bubble
│   ├── Models/
│   │   ├── Models Screen
│   │   └── Model Card
│   └── Servers/
│       ├── Servers Screen
│       └── Server Card
└── States/
    ├── Button States
    ├── Input States
    ├── Card States
    └── Loading States
```

### 11.2 Library Structure (historical)

**Local Library (Alpaca Design System):**
- Colors: All color tokens
- Typography: All typography tokens
- Components: All reusable components
- Design Tokens: All tokens (colors, spacing, radius, shadows)

**Connected Libraries:**
- Material Icons (for icon library)

---

## 12. Maintenance & Updates

### 12.1 Versioning

**Semantic Versioning:**
- Major (X.0.0): Breaking changes to design system
- Minor (0.X.0): New components or significant updates
- Patch (0.0.X): Bug fixes and minor improvements

### 12.2 Change Log

Maintain a `CHANGELOG.md` in the design system folder:

```markdown
## [1.0.0] - 2026-11-06
### Added
- Initial design system with complete token set
- All component specifications
- Accessibility guidelines

### Changed
- Updated primary color from #6B4F36 to match brand

### Fixed
- Contrast ratios for dark mode
```

### 12.3 Review Process

1. **Design Review:** All changes reviewed by design lead
2. **Accessibility Check:** Verify contrast ratios and touch targets
3. **Implementation Review:** Verify Flutter implementation matches design
4. **Testing:** Test on all platforms (Web, iOS, Android)
5. **Documentation:** Update documentation and changelog

---

## 13. Resources

### 13.1 Tools

- **OpenPencil:** Design file (the earlier Penpot file is archived)
- **Flutter:** Cross-platform development
- **Material Design 3:** Design guidelines
- **WCAG 2.1:** Accessibility standards

### 13.2 References

- [Material Design 3 Guidelines](https://m3.material.io/)
- [WCAG 2.1 Guidelines](https://www.w3.org/WAI/WCAG21/quickref/)
- [Flutter Documentation](https://docs.flutter.dev/)
- [OpenPencil](https://openpencil.dev/)

### 13.3 Assets

- **Fonts:** Figtree, Geist Mono
- **Icons:** Material Icons
- **Colors:** Custom palette based on #6B4F36

---

*Last Updated: 2026-11-06*
*Version: 1.0.0*
