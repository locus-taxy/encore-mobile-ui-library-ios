# Using the colours, in light and dark

Pick a colour by its **role** and the kit supplies the right value for each mode. If you find yourself
writing `if dark`, or typing a hex value, the role is probably wrong.

- iOS: `Color.encore("Primary/Main")`
- Android: `colorResource(R.color.primary_main)` (same name, snake_case)

The full list is [`mapping.json`](mapping.json): `semantic`, `follows` and `palette` say where the light
value comes from, and `dark` says what changes in dark mode. The hex values below are for reference only.

## Which colour to use

| For | Role | Light | Dark |
|---|---|---|---|
| Screen behind the cards | `Background/ColumnHeading` | `#F4F4F5` | `#09090B` |
| Card, sheet, app bar | `Background/Default` | `#FFFFFF` | `#18181B` |
| Main text | `Text/Primary` | `#09090B` | `#FAFAFA` |
| Supporting text | `Text/Secondary` | `#71717B` | `#9F9FA9` |
| Resting icon | `Action/Active` | `#71717B` | `#9F9FA9` |
| Divider, card border | `Divider`, `Elevation/Outlined` | `#E4E4E7` | white at 10% |
| Input border | `Input/OutlinedEnabledBorder` | `#8E8E98` | `#71717B` |
| Button with a label, slider, floating button | `Primary/Fill` | `#432DD7` | `#372AAC` |
| Label or icon on it | `Primary/OnFill` | `#EEF2FF` | `#EEF2FF` |
| Link, icon, active tab, selected control | `Primary/Main` | `#432DD7` | `#7C86FF` |
| Checkmark **on** a selected control | `Primary/ContrastText` | `#EEF2FF` | `#09090B` |
| Label on a disabled button or slider | `Text/Secondary` | `#71717B` | `#9F9FA9` |
| Destructive button, error text | `Error/Main` | `#E7000B` | `#FF6467` |
| Text on it | `Error/ContrastText` | `#FFFFFF` | `#09090B` |
| Success | `Success/Main` | `#0E8345` | `#05DF72` |
| Text on it | `Success/ContrastText` | `#FFFFFF` | `#09090B` |
| Warning fill | `Warning/Main` | `#FE9A00` | `#FFB900` |
| Text on it | `Warning/ContrastText` | `#4C1C00` | `#3C1905` |
| Warning **text** on a card | `Warning/Dark` | `#BB4D00` | `#FFD230` |
| Toast, tooltip (white text in both modes) | `Snackbar/Fill`, `Tooltip/Fill` | `#323232` | `#3F3F46` |

## Rules

1. **Primary is indigo.** Buttons with a label use `Primary/Fill` with `Primary/OnFill`, the same as the web.
   Links, icons and active states use `Primary/Main`. Blue is for status and information only.
2. **Never put a fixed white on a fill.** Fills get lighter in dark mode, so white stops being readable.
   Use the fill's own `ContrastText`.
3. **Ramp steps flip.** In dark mode `50` becomes the deepest step and `900` the palest, so a pale tint
   with deep text turns into a deep tint with pale text. Use both from the same ramp: `Green/100` with
   `Green/800`, never `Green/100` with a fixed colour.
4. **Do not use a ramp step for something that must look the same in both modes.** `Purple/800` behind a
   white logo turns pale lilac in dark mode. Use a fixed colour there; `Brand/*`, `White/*` and `Black/*`
   never change.
5. **Icons take their colour from a role.** A colour baked into the picture cannot follow the mode.

## Status chips

Chips follow the mode, with disco-ui's own dark values. Take the fill and its text as a pair: on iOS from
`DiscoTokens.Status`, on Android from `R.color.disco_status_*` (`disco_status_blue_subtle` with
`disco_status_blue_on_subtle`). `DiscoStatus` on Android holds the light values only, for code outside Compose
and resources; `DiscoStatusDark` holds the dark ones.

| Chip | Fill | Text |
|---|---|---|
| Bold | `blueBold` | `blueOnBold` |
| Subtle | `blueSubtle` | `blueOnSubtle` |

The same pairs exist for `grey`, `cyan`, `green`, `amber`, `orange` and `red`. Do not put `Text/Primary` or a
ramp step on them: the pair is what keeps the text readable.

Purple is the exception. disco-ui has no purple status, so `Status/Purple` and `Status/PurpleBold` follow the
purple ramp instead. Use `Purple/100` with `Purple/800`.

## Cards sent by the server

The kit cannot restyle colours written inside a server-driven card. Card files carry **light** hex values:
use `#432DD7` for buttons and links, and keep `#266EF1` for status. Converting them for dark mode is the
app's job.

## Changing a colour

Edit `mapping.json`, never the generated files, then follow [`README.md`](README.md). Make the same change in
both kits.

**The dark values still need design sign-off**, and both apps are locked to light for now. `Input/OutlinedEnabledBorder` is
darker than disco-ui's own input border on purpose, so a field outline reaches 3:1.
