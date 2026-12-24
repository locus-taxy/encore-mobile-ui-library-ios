# Progress Button (stop bridge) — Developer Reference

**Ticket:** [DP-12076](https://locussh.atlassian.net/browse/DP-12076)
**iOS:** `EncoreSwiftUiKit/EncoreSwiftUiKit/Button/EncoreProgressButton.swift` (`EncoreProgressButton`)
**Android:** `AndroidUIKit/app/src/main/java/sh/locus/androiduikit/button/MaterialProgressButton.kt` + `ProgressButtonTimer.kt` (`MaterialProgressButton`)
**This file:** `dev-reference/stop-bridge-progress-button-dev-ref.md` (same file in both library repos)
**Last updated:** 2026-12-24

---

## Where it is used

After a stop ends, a bottom sheet confirms the outcome. Its footer primary is this button: it fills over 3 s, then acts by itself, once.

Labels are fixed copy. Never put stop names or numbers in the label.

| Next step | Label |
|-----------|-------|
| Another stop is next | `Go to next stop` |
| A break is next | `View break` |
| Nothing left / back to list | `Go to stop list` |

## Rules

- **Fires exactly once:** when the fill reaches 100 %, or on tap, whichever comes first. Later taps and a late timer end do nothing.
- **Look:** elapsed part = solid button colour; remaining part = same colour with a white 20 % overlay. Label stays centred.
- **Size:** full width, 48 tall, radius 4, `Button.large` label, one line, tail ellipsis, 16 horizontal padding.
- **Colours:** reuses the contained button colours (`EncoreButtonColor` / `ButtonColor`). Existing buttons are not changed.

## API

### iOS

```swift
public init(
    label: String,
    duration: TimeInterval = 3,
    autoStart: Bool = true,
    isPaused: Bool = false,
    isLoading: Bool = false,
    color: EncoreButtonColor = .primary,
    action: @escaping () -> Void
)
```

Disabled = `.disabled(true)` in the environment (no parameter).

### Android

```kotlin
@Composable
fun MaterialProgressButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    durationMillis: Long = ProgressButtonTimer.DEFAULT_DURATION_MILLIS, // 3_000
    autoStart: Boolean = true,
    isPaused: Boolean = false,
    isLoading: Boolean = false,
    enabled: Boolean = true,
    color: ButtonColor = ButtonColor.Primary,
)
```

| Param (iOS / Android) | Default | Meaning |
|-----------------------|---------|---------|
| `label` / `text` | — | Button label. One line, ellipsised. |
| `action` / `onClick` | — | Fired once, on tap or timer end. |
| `duration` / `durationMillis` | 3 s / 3000 | Fill time. Zero or less fires as soon as the timer would start. |
| `autoStart` | `true` | `false` waits at 0 %; only a tap fires it. |
| `isPaused` | `false` | Host pause (e.g. user touching the sheet). Resumes from the same point. |
| `isLoading` | `false` | Shows the skeleton instead of the button. |
| `.disabled(_:)` / `enabled` | enabled | Disabled colours, timer held, not tappable. |
| `color` | primary | Button colour theme. |
| — / `modifier` | `Modifier` | Android only. Button always fills the width. |

## States

| State | Drawn | Timer | Tappable |
|-------|-------|-------|----------|
| `idle` | 0 % fill (whole button under overlay) | Not started | Yes, fires |
| `running` | Fill grows left to right | Runs | Yes, fires |
| `paused` | Frozen at current fill | Stopped, keeps progress | Yes, fires |
| `completed` | 100 % solid | Done, action has fired | No effect |
| `loading` | Grey skeleton + shimmer, no label | Held | No |
| `disabled` | Disabled button colours, no overlay | Held (keeps progress) | No |

When loading or disabled ends, the button returns to where it was and resumes if it can run.

## Host responsibilities

| Do this | How |
|---------|-----|
| Start the fill once the sheet is in | Keep `isPaused = true` for the first 500 ms after the sheet starts to slide up, so the fill starts as the text lands (motion A; see `stop-bridge-card-assets.md`, Sheet motion). |
| Pause while the user touches the sheet | Pass `isPaused = true` during the touch/drag; `false` after. |
| Re-arm for each stop | New identity per stop: iOS `.id(stopId)`, Android `key(stopId) { ... }`. Without it the button stays completed. |
| Show loading until bridge data is ready | `isLoading = true` until the next-step data (and label) is known. |
| Background / lifecycle | Nothing. Handled inside: iOS pauses on resign active and when off screen; Android pauses when the lifecycle leaves RESUMED. |
| Screen readers | Nothing. VoiceOver / TalkBack on = no timer, solid fill, plain button. |
| Reduce motion | Nothing. Fill still moves (it carries meaning); the loading shimmer is static. |

## Snippets

### iOS (SwiftUI)

```swift
EncoreProgressButton(
    label: "Go to next stop",
    isPaused: isTouchingSheet,
    isLoading: bridge.nextStep == nil,
    action: { router.goToNextStop() }
)
.id(stop.id) // re-arm per stop
```

### Android (Compose)

```kotlin
key(stop.id) { // re-arm per stop
    MaterialProgressButton(
        text = "Go to next stop",
        onClick = { router.goToNextStop() },
        isPaused = isTouchingSheet,
        isLoading = bridge.nextStep == null,
    )
}
```

## Known issues

- **Contrast:** white label on the remaining part is about 3.3:1 at 20 % overlay, below 4.5:1 AA for a 16 pt label. Accepted by design.
- **Android Paparazzi:** 2.0.0-alpha04 HTML report crashes on Gradle 9.4.1. Tests pass. Workaround: disable the HTML report. Tracked as a separate fix.
- **Android snapshot test location:** `app/src/test/java/com/example/androiduikit/snapshot/MaterialProgressButtonSnapshotTest.kt` sits in a git-ignored path, like the other snapshot tests.

## Tests

The timer logic lives in a UI-free core (`EncoreProgressTimer` / `ProgressButtonTimer`) and is unit tested with injected time.

Covered: starts idle at 0; proportional progress; completes at duration; overshoot clamps; fire-once (timer then tap, tap then timer, double tap, tap while idle); pause / resume / reset; zero and negative duration; loading and disabled hold and resume; VoiceOver / TalkBack pauses and never auto-fires but tap still fires; host pause and background / lifecycle pause; `autoStart = false`; completed ignores later changes; preview freeze. Android also: 16 ms frame ticks reach 3000 ms exactly, not complete one frame early, `onChanged` notifications.

| Platform | File | Run |
|----------|------|-----|
| iOS | `EncoreSwiftUiKit/EncoreSwiftUiKitTests/EncoreProgressButtonTests.swift` | `cd EncoreSwiftUiKit && xcodebuild test -project EncoreSwiftUiKit.xcodeproj -scheme EncoreSwiftUiKitTests -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:EncoreSwiftUiKitTests/EncoreProgressButtonTests` |
| Android | `AndroidUIKit/app/src/test/java/sh/locus/androiduikit/button/ProgressButtonTimerTest.kt` | `cd AndroidUIKit && ./gradlew :app:testDebugUnitTest --tests "sh.locus.androiduikit.button.*"` |

## Previews

| Platform | File | Previews |
|----------|------|----------|
| iOS | `EncoreSwiftUiKit/EncoreSwiftUiKit/Button/EncoreProgressButtonPreview.swift` | `EncoreProgressButton-States`, `EncoreProgressButton-SheetFooter`, `EncoreProgressButton-Live` |
| Android | `AndroidUIKit/app/src/main/java/sh/locus/androiduikit/previews/ProgressButtonPreview.kt` | `Progress Button - States`, `Progress Button - Sheet footer` |

State previews use an internal static initialiser (`previewProgress` / `previewState`); no timer runs in them.
