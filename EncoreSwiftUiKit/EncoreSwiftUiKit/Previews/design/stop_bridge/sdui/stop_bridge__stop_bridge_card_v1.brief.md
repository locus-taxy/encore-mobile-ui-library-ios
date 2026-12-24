# stop_bridge_card_v1 card brief

**Feature:** Stop bridge (`stop_bridge`), DP-12076
**Screen:** Stop bridge (new, not in the screen map yet) · role: full
**Slot:** NEW (needs app work before any driver can see it). A native bridge sheet host draws this card as its body, the same way the clock-out sheet hosts `clock_out_sheet_card_v1`.
**Place and data from:** Tasks at a stop, Stop detail header card (`stop_detail_header_card_v1`): the same stop. The card was started as "An empty layout with its data", so it carries that card's expression unchanged; only `stop_id` is used.
**Status:** draft, built by Claude from Figma 60:6612, not yet opened in the configurator
**For developers, arguments the app passes:** today the copied ones (`stop`, `tasks`, `interactive`, `trip`). The bridge values (title, outcome line, seal, tone, reduce motion) are card values with sample text; binding them needs a new argument, proposed below as `bridge`.

## What the card is

The body of the stop bridge sheet only: seal, stop ID line, title, outcome pill, and the tint wash with stripes behind them. The native host draws:
- the sheet itself, the backdrop and the sheet's rise and exit
- the footer: the timed primary (`EncoreProgressButton` on iOS, `MaterialProgressButton` on Android) and the "Go to stop list" text button
- the timer, pausing and the hand-off
- the loading skeleton (the host shows it until the data is ready, then swaps the card in)
- the haptic

The card never shows a stop number.

## Changes to make in the configurator

Already made in `stop_bridge__stop_bridge_card_v1.card.json`. Listed so a reviewer can check them there.

1. New card `stop_bridge_card_v1` (cardId `stop-bridge-card-my1qxh0a`, `isNew: true`), from Stop detail header card, "An empty layout with its data".
2. Root: an `overlap` container, transparent. The host moves the card up by 86 so the seal box sits above the sheet edge.
3. Sheet layer (`sbr_sheet`): 86 from the card top, top corners rounded 16, white with a tone wash from top to bottom (tone at 20% fading to clear, five even stops 0.2 / 0.1375 / 0.075 / 0.0125 / 0, which is the prototype's "20% fading to white by 80%"). Inside it, a stripes image fills the layer: `disco-mobile-icon://LIllustrationBridgeStripes`, `tint_color` = tone, alpha 0.05. The asset already fades from opaque at the top to clear.
4. Content column inside the sheet layer: padding top 96, start/end 16, bottom 32, centred.
   - ID line: `label2`. It is hidden when `stop_id` is empty.
   - Title: 8 below the ID, Bold 28/36 #000000, centred, up to 3 lines, max width 312.
   - Outcome pill: 20 below the title, 28 tall (5 + 18 + 5), capsule, tone at 10%, text Medium 12/18 #141414, tracking 0.16, side padding 16. It is hidden when the outcome line is empty.
   - The block ends 32 above the native footer.
5. Seal (`sbr_seal`): a 160 × 160 image at the card top, centred, `disco-mobile-icon://@{seal_icon}`. The art is about 140, so it sticks out about 76 above the sheet edge.
6. Reveal motion: a root `visibility_actions` entry sets `revealed = true`. Each animated element goes from `invisible` to `visible` with a `transition_in`:
   - Seal: scale 0.6 → 1 (spring) plus fade, 320 ms, starting at 100 ms.
   - ID line, title and pill: rise 8 plus fade, 220 ms each, starting at 220, 280 and 340 ms.
   - When `reduce_motion` is true, every duration and delay is 0.
7. Accessibility: the root merges and reads "`<title>`. `<outcome line>`". The seal and stripes are left out.

## Fields (sample values typed into the card as fixed text)

The configurator cannot add an argument to a card, so each bridge value is a card value (`card.variables`) holding its sample, the same way the designer would type it. Tone colours are worked out in the card from `tone` (`setColorAlpha`), so one value drives the wash, stripes and pill.

| Part | Field name | Sample value | Comes from (designer's note, optional) |
|------|------------|--------------|----------------------------------------|
| ID line | Stop ID (`stop_id`) | STOP-12343242342 | Already bound: the copied `stop_id` entry (`stop.id`). Keep it. |
| Title | Title (`title`) | Customer stop\ncompleted | The host builds "`<Type>` stop `<outcome>`" (localised) and puts a line break after "stop" only when the title does not fit 312 at SemiBold 28 |
| Pill | Outcome line (`outcome_line`) | You delivered 3 orders in 12 minutes | The host builds it from task statuses and minutes since `actualArrivalTime`. No full stop at the end. |
| Seal | Seal icon (`seal_icon`) | LIllustrationBridgeSealSuccess | From the outcome: Success / Warning / Error / Info |
| Wash, stripes, pill | Tone (`tone`, colour) | #00C75E | From the outcome: success #00C75E, warning #FF6E1E, error #E32E2E, info #0FAFFF |
| Motion | Reduce motion (`reduce_motion`, boolean) | false | OS setting |

`revealed` (boolean, starts `false`) is card-local and stays in `card.variables`. `card_background` came with the copy and is unused.

Developers replace every sample value with a binding before publishing: move each of `title`, `outcome_line`, `seal_icon`, `tone`, `reduce_motion` from `card.variables` to an expression entry of the same name and type (add it to `entryTypes`), reading the new argument below. The card's `@{…}` names do not change.

## Proposed argument contract (developer step)

The host passes **final, localised strings** for `title` and `outcomeLine`; the card only lays them out. Copy depends on counts, plurals and verbs ("delivered", "picked up", "dropped off"), which the app already has in its string tables.

| `bridge.` path | Type | Required | Values / example | Card value it feeds |
|---|---|---|---|---|
| `outcome` | String | yes | `completed`, `partial`, `failed_tasks`, `failed_unreachable`, `deferred` | `seal_icon`, `tone` (via a Switch) |
| `stopTypeLabel` | String | yes | Customer, Hub, Partner | fallback title only |
| `stopId` | String | yes | STOP-12343242342 | `stop_id` (or keep `stop.id`) |
| `title` | String | yes | Customer stop completed | `title` |
| `outcomeLine` | String | yes | You delivered 3 orders in 12 minutes | `outcome_line` |
| `sealIcon` | String | no | `LIllustrationBridgeSealSuccess` | overrides `seal_icon` |
| `tint` | String | no | `success`, `error`, `warning`, `info` | overrides `tone` |
| `reduceMotion` | Boolean | yes | OS setting | `reduce_motion` |

Outcome → seal and tone: completed → `LIllustrationBridgeSealSuccess` #00C75E; partial → `LIllustrationBridgeSealWarning` #FF6E1E; failed_tasks, failed_unreachable → `LIllustrationBridgeSealError` #E32E2E; deferred → `LIllustrationBridgeSealInfo` #0FAFFF. Hub stops use the same outcomes; only the title type and the verb change.

## States

One preview file per state, next to the card file (each is the configurator's resolved card with that state's sample values):

| State | Preview file | What changes |
|-------|--------------|--------------|
| completed (customer / partner) | `stop_bridge__stop_bridge_card_v1.card.preview.json` | Success seal, #00C75E. Title "Customer stop / completed" (two lines: 346 > 312). Pill "You delivered 3 orders in 12 minutes". |
| partial | `…card_v1.partial.card.preview.json` | Warning seal, #FF6E1E. Title "Customer stop / partly completed". Pill "You delivered 1 of 2 orders in 10 minutes". |
| failed_tasks | `…card_v1.failed_tasks.card.preview.json` | Error seal, #E32E2E. Title "Customer stop failed" (one line). Pill "None of the 3 orders could be delivered" (one order: "The order couldn't be delivered"). |
| failed_unreachable | `…card_v1.failed_unreachable.card.preview.json` | Error seal. Title "Customer stop failed". Pill "You reported that the address couldn't be reached". |
| deferred | `…card_v1.deferred.card.preview.json` | Info seal, #0FAFFF. Title "Customer stop / moved to later". Pill "You'll come back to it later in this trip". |
| completed (hub pickup) | `…card_v1.hub_pickup.card.preview.json` | Success seal. Title "Hub stop completed" (one line). Pill "You picked up 4 orders in 9 minutes". |
| completed (hub return / handback) | `…card_v1.hub_return.card.preview.json` | Success seal. Title "Hub stop completed". Pill "You dropped off 2 orders in 6 minutes". |
| long title / large text | n/a | The title wraps (max width 312, up to 3 lines). The sheet grows; the footer stays native and pinned. |
| reduce motion | n/a | Everything shows at once and no transitions run. The host starts the timer at once. |
| loading | n/a | Not a card state. The native host draws the skeleton, then shows the card. |

## Templates to reuse

| Part | Template | Values |
|------|----------|--------|
| ID line | `label2` | `text`: `@{stop_id}` |

`tintChip` was checked for the pill and is not used: it sets 13/16 type, 6/8 side padding and an icon slot, and Figma calls for 12/18 with 16 side padding. The pill is built from plain elements.

## Templates to add

None.

## Templates to change

None.

## Actions

None: nothing on this card can be tapped.

The native host owns both footer buttons. The card only fires `div-action://set_variable` for its own reveal.

## Open items

1. **Icons.** The four seals and the stripes are in the iOS library (`Assets.xcassets`: `LIllustrationBridgeSealSuccess`, `…Warning`, `…Error`, `…Info`, `LIllustrationBridgeStripes`) and as Android drawables. The iOS resolver uses the name as-is. **The Android app needs a registry entry** for each name before the card can draw them; see `dev-reference/stop-bridge-card-assets.md`.
2. **Title style.** A `displayTitle` template (Bold 28/36, #000000, centred, max width 312, one param `text`) is a candidate if other cards need it. Until then the title is a plain `text`. DivKit "bold" renders as Inter SemiBold in both apps, which matches the prototype.
3. **Title line break.** The sample titles carry the break ("Customer stop\ncompleted"). In production the host applies the rule: break after "`<Type>` stop" only when the one-line title is wider than 312 at SemiBold 28.
4. **Device checks, both platforms** (iOS DivKit 32.35.0, Android 32.28.0). No live card uses these yet: `transition_in` with `visibility_actions` (the reveal), `wrap_content.max_size`, expression-valued `duration` / `start_delay`, `setColorAlpha` inside gradient `colors`, whether the visibility action fires while the host sheet animates in, and `tint_color` on a full-bleed `disco-mobile-icon` image (`scale: fill`).
5. **New slot.** `stop_bridge_card_v1` is not in the configurator's screen map. A "Stop bridge" screen entry (role `full`, arguments including `bridge`) is needed for the configurator to place it and bind the argument. The app needs the bridge sheet host plus `uiPresentation.bridgeCardId`.
6. **Pill template.** Built inline. If other cards adopt this pill, promote it to an `outcomePill` template.
