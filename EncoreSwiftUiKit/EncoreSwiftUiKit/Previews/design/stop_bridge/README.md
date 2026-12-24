# StopBridgeSheet — Design Preview (DP-12076)

**File:** `StopBridgeSheetView.swift` (module `DesignPreviews`, built by `disco-mobile-design-workspace/sdui-preview/ios`)
**Design:** Figma cJqoduTBpaClZrY8WjfqwG, section 40:6288
**Card:** `sdui/stop_bridge__stop_bridge_card_v1.*` (SDUI body; see the brief)

## What is native, what is SDUI
- SDUI card `stop_bridge_card_v1`: seal, stop ID, title, outcome pill, tint wash, stripes. Drawn by `SduiCardPreview`, lifted 86pt so its sheet layer is the sheet top.
- Native: 50% backdrop, sheet, footer (`EncoreProgressButton` + "Go to stop list" `EncoreButton` text), loading skeleton.

## Screens covered (each over a dimmed stop sheet, 402×874)
- Completed, partly completed, failed tasks, unreachable, moved to later, hub pickup → "Go to next stop" + "Go to stop list"
- Completed → break: "View break" + "Go to stop list"
- Last stop (hub return), no auto move: "Go to stop list" alone
- Loading (two buttons, single button, one-line title): grey blocks, no seal, no tint
- Live timer: the button fills over 3 s

## Motion (motion A)
- Sheet slides up from the bottom edge (300 ms), fully opaque, no sheet fade; the scrim fades in separately (200 ms). Exit: sheet slides down, scrim fades out (200 ms).
- Card: seal pops in (scale 0.6 → 1 + fade, from 100 ms), then stop ID, title and pill slide up and fade in at 220 / 280 / 340 ms. Button fill starts at 500 ms.
- Reduce motion: everything appears at once (`reduce_motion = true` on the card).
- Full timings: `dev-reference/stop-bridge-card-assets.md`, Sheet motion.

## How to preview (Xcode)
1. In `disco-mobile-design-workspace/sdui-preview/ios`, run `xcodegen generate` and open `SduiPreview.xcodeproj`.
2. Open `StopBridgeSheetView.swift` and press ⌘⌥↩ for the canvas.
3. Card edits in `sdui/` show within a second, no rebuild.

## Iteration
Describe the change in plain English in the Claude session.
