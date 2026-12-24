import QuartzCore
import SwiftUI
import UIKit

/// Timer states of `EncoreProgressButton`. See the button's doc comment for what each one draws.
public enum EncoreProgressButtonState: Equatable {
    case idle
    case running
    case paused
    case completed
    case loading
    case disabled
}

/// UI-free timer core behind `EncoreProgressButton`.
///
/// Progress is advanced through `tick(elapsed:)`. A live driver calls it every frame when
/// `usesLiveDriver` is true; tests drive it by calling `tick(elapsed:)` directly.
@MainActor
public final class EncoreProgressTimer: ObservableObject {
    public let duration: TimeInterval
    @Published public private(set) var progress: Double = 0
    @Published public private(set) var state: EncoreProgressButtonState = .idle

    /// Called exactly once, on completion by timer or by `fireNow()`.
    public var onComplete: (() -> Void)?

    public var hasFired: Bool {
        didFire
    }

    private var elapsed: TimeInterval = 0
    private var didFire = false
    /// State to return to when a `loading` / `disabled` hold ends.
    private var stateBeforeHold: EncoreProgressButtonState?

    private let usesLiveDriver: Bool
    private let now: () -> TimeInterval
    private var driver: Timer?
    private var lastTimestamp: TimeInterval = 0

    public convenience init(duration: TimeInterval = 3, onComplete: (() -> Void)? = nil) {
        self.init(duration: duration, usesLiveDriver: true, now: { CACurrentMediaTime() }, onComplete: onComplete)
    }

    init(
        duration: TimeInterval,
        usesLiveDriver: Bool,
        now: @escaping () -> TimeInterval = { CACurrentMediaTime() },
        onComplete: (() -> Void)? = nil
    ) {
        self.duration = duration
        self.usesLiveDriver = usesLiveDriver
        self.now = now
        self.onComplete = onComplete
    }

    // MARK: - Commands

    /// Starts filling from `idle`. A `duration` of zero or less fires immediately.
    public func start() {
        guard state == .idle else { return }
        guard duration > 0 else {
            fireNow()
            return
        }
        setState(.running)
    }

    public func pause() {
        guard state == .running else { return }
        setState(.paused)
    }

    public func resume() {
        guard state == .paused else { return }
        setState(.running)
    }

    /// Back to `idle` at 0 % and re-arms the fire-once guard.
    public func reset() {
        elapsed = 0
        progress = 0
        didFire = false
        stateBeforeHold = nil
        setState(.idle)
    }

    /// Completes now and fires `onComplete` if it has not fired yet. Ignored while loading or disabled.
    public func fireNow() {
        guard !didFire, state != .loading, state != .disabled else { return }
        didFire = true
        elapsed = max(duration, 0)
        progress = 1
        setState(.completed)
        onComplete?()
    }

    /// Advances the fill by `delta` seconds while running.
    public func tick(elapsed delta: TimeInterval) {
        guard state == .running, delta > 0 else { return }
        elapsed += delta
        progress = min(1, elapsed / duration)
        // Tolerance absorbs floating-point drift from summing many frame deltas.
        if elapsed >= duration - 1e-9 {
            fireNow()
        }
    }

    // MARK: - Holds (loading / disabled)

    func setHold(_ hold: EncoreProgressButtonState?) {
        guard state != .completed else { return }
        if let hold {
            if stateBeforeHold == nil {
                // A running timer comes back paused; `apply` resumes it if conditions allow.
                stateBeforeHold = state == .running ? .paused : state
            }
            setState(hold)
        } else if let previous = stateBeforeHold {
            stateBeforeHold = nil
            setState(previous)
        }
    }

    // MARK: - View conditions

    struct Conditions: Equatable {
        var autoStart = true
        var isPaused = false
        var isLoading = false
        var isEnabled = true
        var isVoiceOverRunning = false
        var isAppActive = true
        var isVisible = true

        var canRun: Bool {
            autoStart && !isPaused && !isVoiceOverRunning && isAppActive && isVisible
        }
    }

    /// Maps the view's environment onto timer commands. Single place where the view drives the timer.
    func apply(_ conditions: Conditions) {
        guard state != .completed else { return }
        if conditions.isLoading {
            setHold(.loading)
            return
        }
        if !conditions.isEnabled {
            setHold(.disabled)
            return
        }
        setHold(nil)
        if conditions.canRun {
            if state == .idle {
                start()
            } else if state == .paused {
                resume()
            }
        } else {
            pause()
        }
    }

    /// Fixes progress and state without a driver. Used by previews.
    func freeze(progress: Double, state: EncoreProgressButtonState) {
        self.progress = max(0, min(1, progress))
        elapsed = self.progress * max(duration, 0)
        didFire = state == .completed
        setState(state)
    }

    // MARK: - Live driver

    private func setState(_ newState: EncoreProgressButtonState) {
        state = newState
        if newState == .running {
            startDriver()
        } else {
            stopDriver()
        }
    }

    private func startDriver() {
        guard usesLiveDriver, driver == nil else { return }
        lastTimestamp = now()
        let timer = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] timer in
            MainActor.assumeIsolated {
                guard let self else {
                    timer.invalidate()
                    return
                }
                let current = self.now()
                let delta = current - self.lastTimestamp
                self.lastTimestamp = current
                self.tick(elapsed: delta)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        driver = timer
    }

    private func stopDriver() {
        driver?.invalidate()
        driver = nil
    }
}

/// Timed primary button that fills left → right over `duration` and then fires its action by itself.
///
/// Used in bottom-sheet footers where the next step should happen automatically unless the user
/// acts first (e.g. "Go to next stop" after a stop ends). Visually it is a contained `EncoreButton`
/// (48 pt tall, 4 pt radius, `Typography.Button.large`, full width): the elapsed part is the solid
/// button colour and the remaining part carries a white 20 % overlay. The label stays centred.
///
/// States (`EncoreProgressButtonState`):
/// - `idle` – armed but not started (0 %).
/// - `running` – filling; fires when it reaches 100 %.
/// - `paused` – frozen at its current progress (host `isPaused`, app in background, view off screen).
/// - `completed` – 100 %, action has fired.
/// - `loading` – grey skeleton with a shimmer; no label, not tappable, no timer.
/// - `disabled` – `.disabled(true)` in the environment; disabled button colours, no timer.
///
/// Fire-once rule: the action fires **exactly once** – either when the fill completes or when the
/// user taps, whichever comes first. Further taps, or the timer ending after a tap, do nothing.
/// Give the view a new `.id(_:)` to arm it again for a new context.
///
/// Accessibility: while VoiceOver is running the timer never runs and the view behaves as a plain
/// button. With Reduce Motion the fill still progresses linearly (it carries meaning) and the
/// loading skeleton is static.
///
/// `duration` is read once per view identity: changing it on a re-render does not restart or
/// re-time a running fill. Use a new `.id(_:)` for a new duration.
public struct EncoreProgressButton: View {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverRunning
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @StateObject private var timer: EncoreProgressTimer
    @State private var isAppActive = true
    @State private var isVisible = false

    private let label: String
    private let autoStart: Bool
    private let isPaused: Bool
    private let isLoading: Bool
    private let color: EncoreButtonColor
    private let isFrozen: Bool
    private let action: () -> Void

    public init(
        label: String,
        duration: TimeInterval = 3,
        autoStart: Bool = true,
        isPaused: Bool = false,
        isLoading: Bool = false,
        color: EncoreButtonColor = .primary,
        action: @escaping () -> Void
    ) {
        self.label = label
        self.autoStart = autoStart
        self.isPaused = isPaused
        self.isLoading = isLoading
        self.color = color
        self.isFrozen = false
        self.action = action
        _timer = StateObject(wrappedValue: EncoreProgressTimer(duration: duration))
    }

    /// Static rendering at a fixed progress, for previews and snapshots. No timer runs.
    init(
        label: String,
        previewProgress: Double,
        previewState: EncoreProgressButtonState = .paused,
        color: EncoreButtonColor = .primary
    ) {
        self.label = label
        self.autoStart = false
        self.isPaused = true
        self.isLoading = previewState == .loading
        self.color = color
        self.isFrozen = true
        self.action = {}
        let timer = EncoreProgressTimer(duration: 3, usesLiveDriver: false)
        timer.freeze(progress: previewProgress, state: previewState)
        _timer = StateObject(wrappedValue: timer)
    }

    public var body: some View {
        // Every body evaluation hands the timer the latest closure, so a parent re-render with a new
        // action (same `.id`) is honoured by both tap and completion. Progress and fire-once are untouched.
        let _ = refreshAction()
        content
            .frame(maxWidth: .infinity)
            .frame(height: Spacing.spacing48)
            .onAppear {
                // Read the real app state: the button can appear behind a system alert or while the
                // app is in the background, and must not run (or fire) until the app is active.
                isAppActive = UIApplication.shared.applicationState == .active
                isVisible = true
                sync()
            }
            .onDisappear {
                isVisible = false
                sync()
            }
            .onChange(of: conditions) { sync() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
                isAppActive = false
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                isAppActive = true
            }
    }

    @ViewBuilder
    private var content: some View {
        if isLoading || timer.state == .loading {
            EncoreProgressButtonSkeleton(animated: !reduceMotion && !isFrozen)
                .accessibilityElement()
                .accessibilityLabel(label)
                .accessibilityValue(Text("Loading", bundle: BundleToken.bundle))
        } else {
            button
        }
    }

    private var button: some View {
        let showsProgress = isEnabled && !isVoiceOverRunning
        let progress = showsProgress ? timer.progress : 1
        return Button(action: { timer.fireNow() }) {
            Text(label)
                .typography(Typography.Button.large)
                .foregroundColor(encoreButtonContentColor(color: color, variant: .contained, isEnabled: isEnabled))
                .lineLimit(1)
                .truncationMode(.tail)
                .padding(.horizontal, Spacing.spacing16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(EncoreProgressButtonFill(
                    background: encoreButtonBackgroundColor(color: color, variant: .contained, isEnabled: isEnabled),
                    progress: progress
                ))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .clipShape(RoundedRectangle(cornerRadius: Spacing.spacing4))
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
    }

    private var conditions: EncoreProgressTimer.Conditions {
        EncoreProgressTimer.Conditions(
            autoStart: autoStart,
            isPaused: isPaused,
            isLoading: isLoading,
            isEnabled: isEnabled,
            isVoiceOverRunning: isVoiceOverRunning,
            isAppActive: isAppActive,
            isVisible: isVisible
        )
    }

    private func refreshAction() {
        guard !isFrozen else { return }
        timer.onComplete = action
    }

    private func sync() {
        guard !isFrozen else { return }
        timer.onComplete = action
        timer.apply(conditions)
    }
}

/// Solid fill for the elapsed part; white 20 % overlay over the remaining part.
private struct EncoreProgressButtonFill: View {
    let background: Color
    let progress: Double

    var body: some View {
        GeometryReader { geometry in
            let elapsedWidth = geometry.size.width * CGFloat(max(0, min(1, progress)))
            ZStack(alignment: .leading) {
                Rectangle().fill(background)
                Rectangle()
                    .fill(Color.encore("White/white").opacity(0.20))
                    .frame(width: geometry.size.width - elapsedWidth)
                    .offset(x: elapsedWidth)
            }
        }
    }
}

/// Grey placeholder with a left → right shimmer sweep (1.2 s, linear, repeating).
private struct EncoreProgressButtonSkeleton: View {
    let animated: Bool

    @State private var phase: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let bandWidth = width * 0.4
            ZStack(alignment: .leading) {
                Rectangle().fill(Color.encore("Grey/100"))
                if animated {
                    LinearGradient(
                        colors: [
                            Color.encore("White/white").opacity(0),
                            Color.encore("White/white").opacity(0.6),
                            Color.encore("White/white").opacity(0),
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: bandWidth)
                    .offset(x: -bandWidth + phase * (width + bandWidth))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Spacing.spacing4))
            .onAppear {
                if animated { startShimmer() }
            }
            .onChange(of: animated) { _, isAnimated in
                // Reduce Motion can change while loading: start or stop the sweep to match.
                if isAnimated {
                    startShimmer()
                } else {
                    var transaction = Transaction()
                    transaction.disablesAnimations = true
                    withTransaction(transaction) { phase = 0 }
                }
            }
        }
    }

    private func startShimmer() {
        phase = 0
        withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
            phase = 1
        }
    }
}
