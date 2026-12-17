# Design Tokens — EncoreSwiftUiKit (iOS)

Source files:
- **Typography:** `EncoreSwiftUiKit/EncoreSwiftUiKit/Common/Typography.swift`
- **Spacing:** `EncoreSwiftUiKit/EncoreSwiftUiKit/Common/Spacing.swift`
- **Colours:** `EncoreSwiftUiKit/EncoreSwiftUiKit/Assets/Assets.xcassets/Color/`

---

## Colours

Colours are defined as named color assets in `Assets.xcassets/Color/`. Each asset supports **light and dark appearance** variants.

### Brand

| Token | Light |
|-------|-------|
| `brand_purple` | `#B066FF` |
| `brand_green` | `#00D273` |
| `brand_blue` | `#14B4EF` |
| `brand_red` | `#FF6429` |

### Greyscale

| Token | Hex |
|-------|-----|
| `white` | `#FFFFFF` |
| `black` | `#000000` |
| `grey/50` | `#F4F4F5` (Tailwind `zinc-100`, *needs sign-off*) |
| `grey/100` | `#E0E0E0` (disco-ui `status-grey-subtle`) |
| `grey/200` | `#C1C1C8` (generated, *needs sign-off*) |
| `grey/300` | `#9F9FA9` (Tailwind `zinc-400`, *needs sign-off*) |
| `grey/400` | `#8E8E98` (generated, *needs sign-off*) |
| `grey/500` | `#757575` (disco-ui `status-grey-bold`) |
| `grey/600` | `#65656F` (generated, *needs sign-off*) |
| `grey/700` | `#52525C` (Tailwind `zinc-600`, *needs sign-off*) |
| `grey/800` | `#323232` (disco-ui `status-grey-on-subtle`) |
| `grey/900` | `#18181B` (Tailwind `zinc-900`, *needs sign-off*) |

### Colour Palette

Each hue has steps 50–900 plus accent variants A100/A200/A400/A700/A900 and B100/B200/B400/B700/B900. The table below lists the main 50–900 scale for each hue.

#### Purple

| Step | Hex |
|------|-----|
| 50 | `#FAF5FF` (Tailwind `purple-50`, *needs sign-off*) |
| 100 | `#E9D4FF` (Tailwind `purple-200`, *needs sign-off*) |
| 200 | `#DAB2FF` (Tailwind `purple-300`, *needs sign-off*) |
| 300 | `#C58BFF` (generated, *needs sign-off*) |
| 400 | `#B363FF` (generated, *needs sign-off*) |
| 500 | `#A02BFF` (generated, *needs sign-off*) |
| 600 | `#8200DB` (Tailwind `purple-700`, *needs sign-off*) |
| 700 | `#63149C` (generated, *needs sign-off*) |
| 800 | `#3C0366` (Tailwind `purple-950`, *needs sign-off*) |
| 900 | `#23013F` (generated, *needs sign-off*) |

#### Blue

| Step | Hex |
|------|-----|
| 50 | `#EFF6FF` (Tailwind `blue-50`, *needs sign-off*) |
| 100 | `#C8DCFF` (disco-ui `status-blue-subtle`) |
| 200 | `#8EC5FF` (Tailwind `blue-300`, *needs sign-off*) |
| 300 | `#65ABFF` (generated, *needs sign-off*) |
| 400 | `#3E8DFF` (generated, *needs sign-off*) |
| 500 | `#266EF1` (disco-ui `status-blue-bold`) |
| 600 | `#1447E6` (Tailwind `blue-700`, *needs sign-off*) |
| 700 | `#1A3BA4` (generated, *needs sign-off*) |
| 800 | `#00266E` (disco-ui `status-blue-on-subtle`) |
| 900 | `#0B1536` (generated, *needs sign-off*) |

#### Light Blue

| Step | Hex |
|------|-----|
| 50 | `#F0F9FF` (Tailwind `sky-50`, *needs sign-off*) |
| 100 | `#BDE2FF` (disco-ui `status-cyan-subtle`) |
| 200 | `#74D4FF` (Tailwind `sky-300`, *needs sign-off*) |
| 300 | `#00BCFF` (Tailwind `sky-400`, *needs sign-off*) |
| 400 | `#00A6F4` (Tailwind `sky-500`, *needs sign-off*) |
| 500 | `#0188CC` (disco-ui `status-cyan-bold`) |
| 600 | `#0070AB` (generated, *needs sign-off*) |
| 700 | `#00517B` (generated, *needs sign-off*) |
| 800 | `#052F4A` (Tailwind `sky-950`, *needs sign-off*) |
| 900 | `#021A2C` (generated, *needs sign-off*) |

#### Green

| Step | Hex |
|------|-----|
| 50 | `#DCFCE7` (Tailwind `green-100`, *needs sign-off*) |
| 100 | `#A9EFCA` (disco-ui `status-green-subtle`) |
| 200 | `#42E584` (generated, *needs sign-off*) |
| 300 | `#00C950` (Tailwind `green-500`, *needs sign-off*) |
| 400 | `#00A63E` (Tailwind `green-600`, *needs sign-off*) |
| 500 | `#0E8345` (disco-ui `status-green-bold`) |
| 600 | `#006E33` (generated, *needs sign-off*) |
| 700 | `#0D542B` (Tailwind `green-900`, *needs sign-off*) |
| 800 | `#003619` (disco-ui `status-green-on-subtle`) |
| 900 | `#021F0C` (generated, *needs sign-off*) |

#### Yellow

| Step | Hex |
|------|-----|
| 50 | `#FEF9C2` (Tailwind `yellow-100`, *needs sign-off*) |
| 100 | `#FFE9BE` (disco-ui `status-amber-subtle`) |
| 200 | `#FFDF20` (Tailwind `yellow-300`, *needs sign-off*) |
| 300 | `#FDD600` (generated, *needs sign-off*) |
| 400 | `#FDC700` (Tailwind `yellow-400`, *needs sign-off*) |
| 500 | `#F6BC2E` (disco-ui `status-amber-bold`) |
| 600 | `#D19100` (generated, *needs sign-off*) |
| 700 | `#A65F00` (Tailwind `yellow-700`, *needs sign-off*) |
| 800 | `#5E3108` (generated, *needs sign-off*) |
| 900 | `#291102` (generated, *needs sign-off*) |

#### Orange

| Step | Hex |
|------|-----|
| 50 | `#FFF7ED` (Tailwind `orange-50`, *needs sign-off*) |
| 100 | `#FFD4C5` (disco-ui `status-orange-subtle`) |
| 200 | `#FFB86A` (Tailwind `orange-300`, *needs sign-off*) |
| 300 | `#FF8904` (Tailwind `orange-400`, *needs sign-off*) |
| 400 | `#FF6900` (Tailwind `orange-500`, *needs sign-off*) |
| 500 | `#E65301` (disco-ui `status-orange-bold`) |
| 600 | `#CA3500` (Tailwind `orange-700`, *needs sign-off*) |
| 700 | `#8C2C07` (generated, *needs sign-off*) |
| 800 | `#581B08` (generated, *needs sign-off*) |
| 900 | `#2E0A03` (generated, *needs sign-off*) |

#### Red

| Step | Hex |
|------|-----|
| 50 | `#FFE2E2` (Tailwind `red-100`, *needs sign-off*) |
| 100 | `#FFB6AB` (disco-ui `status-red-subtle`) |
| 200 | `#FF8585` (generated, *needs sign-off*) |
| 300 | `#FD474C` (generated, *needs sign-off*) |
| 400 | `#E7000B` (Tailwind `red-600`, *needs sign-off*) |
| 500 | `#B50000` (disco-ui `status-red-bold`) |
| 600 | `#82181A` (Tailwind `red-900`, *needs sign-off*) |
| 700 | `#5C0E0F` (generated, *needs sign-off*) |
| 800 | `#3A0000` (disco-ui `status-red-on-subtle`) |
| 900 | `#160101` (generated, *needs sign-off*) |

### Semantic Colours

Every colour below except White, Black and Brand is generated from disco-ui by `tools/disco-tokens/` (its README says how each value was chosen). Never edit them here or in the kit's colour files: change `tools/disco-tokens/mapping.json` and rerun the generator. *Needs sign-off* marks values design has not approved yet.

Semantic colours map the palette to roles. They are applied directly in components.

#### Text

| Token | Hex |
|-------|-----|
| `text/primary` | `#09090B` (disco-ui `foreground`) |
| `text/secondary` | `#71717B` (disco-ui `muted-foreground`) |
| `text/disabled` | `#C1C1C8` (follows Grey/200) |

#### Action

| Token | Hex |
|-------|-----|
| `action/active` | `#71717B` (disco-ui `muted-foreground`, *needs sign-off*) |
| `action/hover` | `#F4F4F5` (disco-ui `accent`) |
| `action/selected` | `#F4F4F5` (disco-ui `accent`, *needs sign-off*) |
| `action/focus` | `#757575` (follows Grey/500) |
| `action/disabled` | `#C1C1C8` (follows Grey/200) |
| `action/disabled_background` | `#F4F4F5` (disco-ui `muted`, *needs sign-off*) |

#### Primary

| Token | Hex |
|-------|-----|
| `primary/main` | `#432DD7` (disco-ui `primary`) |
| `primary/dark` | `#372AAC` (disco-ui `link-hover`, *needs sign-off*) |
| `primary/light` | `#A3B3FF` (Tailwind `indigo-300`, *needs sign-off*) |
| `primary/contrast_text` | `#EEF2FF` (disco-ui `primary-foreground`) |
| `primary/focus_visible` | `#C6D2FF` (Tailwind `indigo-200`, *needs sign-off*) |
| `primary/outlined_border` | `#432DD7` (disco-ui `primary`) |

#### Secondary (Purple)

| Token | Hex |
|-------|-----|
| `secondary/main` | `#A02BFF` (follows Purple/500) |
| `secondary/dark` | `#8200DB` (follows Purple/600) |
| `secondary/light` | `#DAB2FF` (follows Purple/200) |
| `secondary/contrast_text` | `#FFFFFF` |
| `secondary/focus_visible` | `#E9D4FF` (follows Purple/100) |
| `secondary/outlined_border` | `#A02BFF` (follows Purple/500) |

#### Semantic States

| Role | main | dark | light | focus_visible |
|------|------|------|-------|---------------|
| Error | `#E7000B` (disco-ui `destructive`) | `#82181A` (follows Red/600) | `#FF8585` (follows Red/200) | `#FFB6AB` (follows Red/100) |
| Warning | `#FE9A00` (disco-ui `warning`) | `#BB4D00` (Tailwind `amber-700`, *needs sign-off*) | `#FFB900` (Tailwind `amber-400`, *needs sign-off*) | `#FEE685` (Tailwind `amber-200`, *needs sign-off*) |
| Highlight | `#F6BC2E` (follows Yellow/500) | `#D19100` (follows Yellow/600) | `#FFDF20` (follows Yellow/200) | `#FFE9BE` (follows Yellow/100) |
| Info | `#0188CC` (disco-ui `status-cyan-bold`) | `#0070AB` (follows LightBlue/600) | `#74D4FF` (follows LightBlue/200) | `#BDE2FF` (follows LightBlue/100) |
| Success | `#0E8345` (disco-ui `status-green-bold`, *needs sign-off*) | `#006E33` (follows Green/600) | `#42E584` (follows Green/200) | `#A9EFCA` (follows Green/100) |

All semantic states have `contrast_text: #FFFFFF`.

#### Background

| Token | Hex |
|-------|-----|
| `background/default` | `#FFFFFF` (disco-ui `background`) |
| `background/column_heading` | `#F4F4F5` (disco-ui `muted`, *needs sign-off*) |

#### Component Colours

| Token | Hex | Usage |
|-------|-----|-------|
| `divider` | `#E4E4E7` (disco-ui `border`) | Divider lines |
| `elevation/outlined` | `#E4E4E7` (disco-ui `border`) | Outlined elevation |
| `avatar/fill` | `#9F9FA9` (follows Grey/300) | Avatar background |
| `snackbar/fill` | `#323232` (follows Grey/800) | Snackbar background |
| `tooltip/fill` | `#323232` (follows Grey/800) | Tooltip background |
| `backdrop/fill` | `#000000` | Backdrop overlay |
| `app_bar/default_fill` | `#E0E0E0` (follows Grey/100) | App bar |
| `rating/enabled_border` | `#8E8E98` (follows Grey/400) | Star border |
| `rating/active_fill` | `#F6BC2E` (follows Yellow/500) | Active star fill |
| `switch/knob_fill_enabled` | `#F4F4F5` (follows Grey/50) | Switch knob |
| `switch/slide_fill` | `#000000` | Switch track |

#### Input

| Token | Hex |
|-------|-----|
| `input/standard_enabled_border` | `#757575` (follows Grey/500) |
| `input/standard_hover_border` | `#000000` |
| `input/filled_enabled_fill` | `#E0E0E0` (follows Grey/100) |
| `input/filled_hover_fill` | `#C1C1C8` (follows Grey/200) |
| `input/outlined_enabled_border` | `#E4E4E7` (disco-ui `input`) |
| `input/outlined_hover_border` | `#18181B` (follows Grey/900) |
| `input/outlined_read_only_fill` | `#F4F4F5` (disco-ui `muted`, *needs sign-off*) |

#### Chip

| Token | Hex |
|-------|-----|
| `chip/default_close_fill` | `#000000` |
| `chip/default_hover_fill` | `#C1C1C8` (follows Grey/200) |
| `chip/default_enabled_border` | `#9F9FA9` (follows Grey/300) |
| `chip/default_focus_fill` | `#C1C1C8` (follows Grey/200) |

#### Alert Colours

| Variant | Color | Background |
|---------|-------|------------|
| Error | `#160101` (follows Red/900) | `#B50000` (disco-ui `status-red-bold`) |
| Warning | `#2E0A03` (follows Orange/900) | `#E65301` (disco-ui `status-orange-bold`) |
| Info | `#021A2C` (follows LightBlue/900) | `#0188CC` (disco-ui `status-cyan-bold`) |
| Success | `#021F0C` (follows Green/900) | `#0E8345` (disco-ui `status-green-bold`) |

#### Status Chip Colours

| Variant | Background | Bold/Text |
|---------|------------|-----------|
| Grey | `#E0E0E0` (disco-ui `status-grey-subtle`) | `#757575` (disco-ui `status-grey-bold`) |
| Purple | `#E9D4FF` (follows Purple/100) | `#A02BFF` (follows Purple/500) |
| Blue | `#C8DCFF` (disco-ui `status-blue-subtle`) | `#266EF1` (disco-ui `status-blue-bold`) |
| Light Blue | `#BDE2FF` (disco-ui `status-cyan-subtle`) | `#0188CC` (disco-ui `status-cyan-bold`) |
| Green | `#A9EFCA` (disco-ui `status-green-subtle`) | `#0E8345` (disco-ui `status-green-bold`) |
| Yellow | `#FFE9BE` (disco-ui `status-amber-subtle`) | `#F6BC2E` (disco-ui `status-amber-bold`) |
| Orange | `#FFD4C5` (disco-ui `status-orange-subtle`) | `#E65301` (disco-ui `status-orange-bold`) |
| Red | `#FFB6AB` (disco-ui `status-red-subtle`) | `#B50000` (disco-ui `status-red-bold`) |

---

## Typography

**Font family:** Inter (Regular, Medium, MediumItalic, SemiBold)  
**PostScript name prefix:** `Inter18pt-` (e.g. `Inter18pt-Medium`)  
**Usage:** `Text("…").typography(Typography.h1)`

> `link*` styles require `.underline()` modifier. `overline*` styles require `.textCase(.uppercase)`. `Status.label` requires `.textCase(.uppercase)`.

### Base Type Scale

| Token | Weight | Size | Tracking |
|-------|--------|------|----------|
| `h1` | Medium | 42pt | — |
| `h2` | Medium | 36pt | — |
| `h3` | Medium | 32pt | — |
| `h4` | Medium | 24pt | — |
| `h5` | SemiBold | 20pt | — |
| `h6` | SemiBold | 16pt | — |
| `label0` | Medium | 16pt | — |
| `label1` | Medium | 14pt | — |
| `label2` | Medium | 12pt | — |
| `label3` | Medium | 10pt | 0.46 |
| `body0` | Regular | 16pt | — |
| `body1` | Regular | 14pt | — |
| `body2` | Regular | 12pt | — |
| `body3` | Regular | 10pt | 0.46 |
| `italics0` | MediumItalic | 16pt | — |
| `italics1` | MediumItalic | 14pt | — |
| `italics2` | MediumItalic | 12pt | — |
| `italics3` | MediumItalic | 10pt | 0.46 |
| `link0` | Medium | 16pt | — |
| `link1` | Medium | 14pt | — |
| `link2` | Medium | 12pt | — |
| `subtitle1` | Regular | 14pt | 0.15 |
| `subtitle2` | Medium | 12pt | 0.17 |
| `overline0` | SemiBold | 16pt | — |
| `overline1` | SemiBold | 14pt | — |
| `overline2` | SemiBold | 12pt | — |
| `overline3` | SemiBold | 10pt | 0.46 |
| `caption` | Regular | 10pt | 0.4 |

### Component Styles

| Token | Weight | Size | Tracking |
|-------|--------|------|----------|
| `Alert.title` | Medium | 16pt | 0.15 |
| `Alert.description` | Regular | 14pt | 0.15 |
| `Avatar.initialsXLg` | SemiBold | 24pt | 0.14 |
| `Avatar.initialsLg` | SemiBold | 16pt | 0.14 |
| `Avatar.initialsMd` | SemiBold | 12pt | — |
| `Avatar.initialsSm` | SemiBold | 10pt | — |
| `Badge.label` | Medium | 12pt | 0.14 |
| `BottomNavigation.activeLabel` | Regular | 14pt | 0.4 |
| `Button.large` | SemiBold | 16pt | — |
| `Button.medium` | SemiBold | 14pt | — |
| `Button.small` | SemiBold | 12pt | — |
| `Chip.labelSmall` | Medium | 13pt | 0.16 |
| `Chip.label` | Medium | 14pt | 0.16 |
| `Chip.labelLg` | Medium | 16pt | 0.16 |
| `Chip.labelXLg` | Medium | 18pt | 0.16 |
| `Status.label` | Medium | 12pt | 0.4 |
| `DatePicker.currentMonth` | Medium | 16pt | 0.15 |
| `Input.label` | Regular | 12pt | 0.15 |
| `Input.value` | Regular | 16pt | 0.15 |
| `Input.helper` | Regular | 12pt | 0.4 |
| `List.subheader` | Medium | 12pt | 0.1 |
| `Menu.itemLarge` | Regular | 16pt | 0.15 |
| `Menu.itemDefault` | Regular | 14pt | 0.15 |
| `Menu.itemDense` | Regular | 12pt | 0.17 |
| `Table.header` | Medium | 12pt | 0.17 |
| `Tooltip.label` | Medium | 10pt | — |
| `DataGrid.aggregationColumnHeaderLabel` | Medium | 12pt | 0.15 |
| `Nav.sidebarCompact` | Medium | 9pt | 0.04 |
| `Nav.sidebarWide` | Medium | 12pt | 0.05 |

---

## Spacing

**Source:** `Spacing` enum (internal) — values are `CGFloat` in points.

| Token | Value |
|-------|-------|
| `Spacing.spacing2` | 2 |
| `Spacing.spacing4` | 4 |
| `Spacing.spacing6` | 6 |
| `Spacing.spacing8` | 8 |
| `Spacing.spacing12` | 12 |
| `Spacing.spacing16` | 16 |
| `Spacing.spacing20` | 20 |
| `Spacing.spacing24` | 24 |
| `Spacing.spacing32` | 32 |
| `Spacing.spacing40` | 40 |
| `Spacing.spacing48` | 48 |
| `Spacing.spacing56` | 56 |
| `Spacing.spacing60` | 60 |
| `Spacing.spacing64` | 64 |
| `Spacing.spacing72` | 72 |
| `Spacing.spacing80` | 80 |
| `Spacing.spacing88` | 88 |
| `Spacing.spacing96` | 96 |

> `Spacing` is declared `internal` — components use it directly; consumers should not reference it. Use the values above as a reference for understanding component layout.
