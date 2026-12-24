# Stop bridge card assets (DP-12076)

The SDUI card loads its seal and stripes with `disco-mobile-icon://<name>`. The name is the registry key, used as is (no snake_case mapping).

| Card URL | Use | Tint |
|---|---|---|
| `disco-mobile-icon://LIllustrationBridgeSealSuccess` | seal, completed | none (full colour) |
| `disco-mobile-icon://LIllustrationBridgeSealWarning` | seal, partial | none |
| `disco-mobile-icon://LIllustrationBridgeSealError` | seal, failed | none |
| `disco-mobile-icon://LIllustrationBridgeSealInfo` | seal, deferred | none |
| `disco-mobile-icon://LIllustrationBridgeStripes` | texture behind content | `tint_color` = outcome colour, `alpha` 0.05 |

Seals: 160x160, art about 140. Stripes: 360x240, 1-unit bars every 4 units, alpha 100% at the top to 0% at the bottom, authored black.

## Where the name resolves

- **iOS (dashboard app):** `WebEntities/Common/Ui/DivKitAssetImageHolderFactory.swift` → `UIImage.encoreAsset(named:)` (this library, `Image/Image+Extensions.swift`) → EncoreSwiftUiKit `Assets.xcassets`. The imagesets are in this library (`LIllustrationBridge*.imageset`, vector kept; seals `original`, stripes `template`). The app only needs the library bump.
- **Android (dashboard app):** `WebEntities/.../divkit/DiscoMobileIconImageLoader.kt` → `Icon.resolveDrawableResId(name)` → `drawableIconNames` in the **app's** `ui/common/Icon.kt` → the **app's** `R.drawable`. The app does not read this library's resources, so the app needs the change below. (The library's mirror `Icon.kt` and `res/drawable` have the same entries.)

## Android app change

1. Copy `dev-reference/assets/stop_bridge/illustration_bridge_*.xml` (5 files) to `WebEntities/app/src/main/res/drawable/`.
2. In `WebEntities/app/src/main/java/sh/locus/apps/webentities/ui/common/Icon.kt`, add to `drawableIconNames` (next to `LIllustrationAllDone`):

```kotlin
"LIllustrationBridgeSealSuccess" to R.drawable.illustration_bridge_seal_success,
"LIllustrationBridgeSealError" to R.drawable.illustration_bridge_seal_error,
"LIllustrationBridgeSealInfo" to R.drawable.illustration_bridge_seal_info,
"LIllustrationBridgeSealWarning" to R.drawable.illustration_bridge_seal_warning,
"LIllustrationBridgeStripes" to R.drawable.illustration_bridge_stripes,
```

## Notes

- The stripes fade is a VectorDrawable `aapt:attr` gradient (#FF000000 → #00000000). It survives conversion (minSdk 34) and `tint_color` (SRC_IN) keeps the alpha, so the card needs no extra gradient.
- The loader rasterises with `drawable.toBitmap()` at the intrinsic size (seal 160dp, stripes 360x240dp). Scale the stripes with `scale: "fill"` and `content_alignment_vertical: "top"`; bars widen slightly on screens wider than 360dp.
- Sources: `dev-reference/assets/stop_bridge/*.svg` (seal SVGs are the prototype's `V2BridgeSeal*` files, unchanged).

## Sheet motion (native host + card, motion A)

The host owns the sheet and scrim; the card owns the seal and text.

| Part | Motion | Timing |
|---|---|---|
| Scrim (50% black) | fades in, on its own | 200 ms, ease-out |
| Sheet | slides up from the bottom edge, fully opaque (no sheet fade) | 300 ms, cubic-bezier(0.05, 0.7, 0.1, 1) |
| Seal (card) | pops in: scale 0.6 → 1 + fade | starts 100 ms, 320 ms, spring (fade ease-out) |
| Stop ID (card) | slides up 8 dp + fade | starts 220 ms, 220 ms, ease-out |
| Title (card) | slides up 8 dp + fade | starts 280 ms, 220 ms, ease-out |
| Outcome pill (card) | slides up 8 dp + fade | starts 340 ms, 220 ms, ease-out |
| Primary button timer | starts filling | 500 ms after the sheet starts to rise (3 s fill) |
| Exit | sheet slides down, scrim fades out | 200 ms, ease-in |

- Times are from the moment the sheet starts to rise. Wash and stripes show with the sheet (no separate motion).
- Loading → ready on a sheet that is already up: the skeleton fades out (150 ms), then the seal and text run as above, without the wait for the sheet.
- The card starts its own motion when it becomes visible (`revealed`), so the host only has to slide the sheet in.
- Reduce motion: everything appears at once. No slide, no fade, no pop; pass `reduce_motion = true` to the card (all its durations and delays become 0). The button fill still runs.
