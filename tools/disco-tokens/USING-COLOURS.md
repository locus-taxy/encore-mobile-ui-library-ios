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
| Input border | `Input/OutlinedEnabledBorder` | `#E4E4E7` | white at 15% |
| Button fill, link, active tab, selected control | `Primary/Main` | `#432DD7` | `#7C86FF` |
| Text or icon **on** a primary fill | `Primary/ContrastText` | `#EEF2FF` | `#09090B` |
| Destructive button, error text | `Error/Main` | `#E7000B` | `#FF6467` |
| Text on it | `Error/ContrastText` | `#FFFFFF` | `#09090B` |
| Success | `Success/Main` | `#0E8345` | `#05DF72` |
| Text on it | `Success/ContrastText` | `#FFFFFF` | `#09090B` |
| Warning fill | `Warning/Main` | `#FE9A00` | `#FFB900` |
| Text on it | `Warning/ContrastText` | `#4C1C00` | `#3C1905` |
| Warning **text** on a card | `Warning/Dark` | `#BB4D00` | `#FFD230` |
| Toast, tooltip (white text in both modes) | `Snackbar/Fill`, `Tooltip/Fill` | `#323232` | `#3F3F46` |

## Rules

1. **Primary is indigo.** Buttons, links and active states use `Primary/Main`. Blue is for status and
   information only.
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

disco-ui has no dark values for status chips, so they look the same in both modes. Take the fill and its
text as a pair from `DiscoStatus` (Android) or `DiscoTokens.Status` (iOS):

| Chip | Fill | Text |
|---|---|---|
| Bold | `blueBold` | `blueOnBold` |
| Subtle | `blueSubtle` | `blueOnSubtle` |

The same pairs exist for `grey`, `cyan`, `green`, `amber`, `orange` and `red`. Do not put `Text/Primary` or a
ramp step on them: those flip and the chip does not.

Purple is the exception. disco-ui has no purple status, so `Status/Purple` and `Status/PurpleBold` follow the
purple ramp and do flip. Use `Purple/100` with `Purple/800`.

## Cards sent by the server

The kit cannot restyle colours written inside a server-driven card. Card files carry **light** hex values:
use `#432DD7` for buttons and links, and keep `#266EF1` for status. Converting them for dark mode is the
app's job.

## Changing a colour

Edit `mapping.json`, never the generated files, then follow [`README.md`](README.md). Make the same change in
both kits.

**The dark values still need design sign-off**, and both apps are locked to light for now. Known gap: the
input border is below the 3:1 contrast target in both modes, which is disco-ui's own value.
