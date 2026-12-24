// DP-12076 — Stop bridge: the confirmation shown between finishing a stop and opening the next one.
// Design: Figma file cJqoduTBpaClZrY8WjfqwG, section 40:6288. Spec + copy: docs/dp-12076-success-state/research.md.
//
// CONTRACT (shared by the view and the flow wiring — keep the names stable):
//   V2BridgeOutcome  — how the stop ended (sets seal, band colour, title verb, outcome line)
//   V2BridgeNext     — what comes after (sets the bottom block and the buttons)
//   V2BridgeModel    — everything the view needs; built by `V2BridgeModel.make(...)` from the engine
//   V2StopBridge     — the bottom sheet (frame 46); calls `onPrimary` (timer end or tap) and `onStopList`
//   V2StopBridgeLayer — backdrop + sheet + entrance/exit motion; the flow hosts this

import SwiftUI
import Combine

/// How the stop ended. Drives the seal, the band tint and the title verb.
enum V2BridgeOutcome: Equatable {
    case completed            // every task completed
    case partial              // a mix of completed and failed tasks
    case failedTasks          // every task failed
    case failedUnreachable    // Report stop failure before any task started
    case deferred             // Defer stop — the stop goes back into the queue
}

/// What comes after the bridge. Drives the buttons. The primary is always timed and never names a
/// stop (riders see stop IDs, not names or numbers).
enum V2BridgeNext {
    case stop(V2Stop)                 // next stop (customer, partner or hub) — "Go to next stop" + "Go to stop list"
    case breakStop(window: String)    // next is a scheduled break — "View break" + "Go to stop list"
    case lastStop                     // no next stop — "Go to stop list" alone (the trip ends from there)
    case noAutoMove                   // SOFT/FLEXIBLE or an earlier deferred stop is due — "Go to stop list" alone
}

/// The bridge sheet rises at once; its data may arrive a beat later. `loading` shows the shimmer
/// skeleton (no seal, no timer); `ready` carries the model and runs the entrance.
/// The loading phase carries the shape the ready sheet will have, so nothing shifts on reveal:
/// `hasSecondary` — the footer has the "Go to stop list" link (depends only on whether a next stop /
/// break exists); `title` — the title the sheet will show (the outcome is known on the device the
/// moment the rider acts), used only to size the title skeleton to the same number of lines.
enum V2BridgePhase {
    case loading(hasSecondary: Bool, title: String? = nil)
    case ready(V2BridgeModel)

    /// Does the footer carry the secondary "Go to stop list" link?
    var hasSecondary: Bool {
        switch self {
        case .loading(let s, _): return s
        case .ready(let m): return m.showsStopListLink
        }
    }

    /// The loading skeleton for the sheet `model` will become.
    static func loading(for model: V2BridgeModel) -> V2BridgePhase {
        .loading(hasSecondary: model.showsStopListLink, title: model.title)
    }

    fileprivate var expectedTitle: String? {
        switch self {
        case .loading(_, let t): return t
        case .ready(let m): return m.title
        }
    }

    var model: V2BridgeModel? {
        if case .ready(let m) = self { return m }
        return nil
    }
    var isReady: Bool { model != nil }
}

struct V2BridgeModel {
    var outcome: V2BridgeOutcome
    var stopKind: V2StopKind
    var stopId: String          // the ID line, e.g. "LMT-12343242342"
    var outcomeLine: String     // one sentence, e.g. "You delivered 3 orders in 12 minutes."
    var next: V2BridgeNext
    /// Seconds before the primary fires by itself. Always timed (3 s); nil renders a plain button.
    var autoAdvance: Double? = 3.0

    /// "Customer stop completed", "Hub stop partly completed", ...
    var title: String {
        let type: String
        switch stopKind {
        case .customer: type = "Customer"
        case .hub, .handback: type = "Hub"
        case .partner: type = "Partner"
        }
        switch outcome {
        case .completed: return "\(type) stop completed"
        case .partial: return "\(type) stop partly completed"
        case .failedTasks, .failedUnreachable: return "\(type) stop failed"
        case .deferred: return "\(type) stop moved to later"
        }
    }

    var primaryLabel: String {
        switch next {
        case .stop: return "Go to next stop"
        case .breakStop: return "View break"
        case .lastStop, .noAutoMove: return "Go to stop list"
        }
    }

    /// The secondary "Go to stop list" only shows when the primary goes somewhere else.
    var showsStopListLink: Bool {
        switch next {
        case .stop, .breakStop: return true
        case .lastStop, .noAutoMove: return false
        }
    }
}

// MARK: - Outcome styling

extension V2BridgeOutcome {
    /// The seal's own colour: Success #00C75E, Error #E32E2E, Warning #FF6E1E, Info #0FAFFF. It tints
    /// the top wash, the stripes and (lightly) the outcome pill.
    var bridgeTint: Color {
        switch self {
        case .completed:                       return V2BridgeColor.success
        case .partial:                         return V2BridgeColor.warning
        case .failedTasks, .failedUnreachable: return V2BridgeColor.error
        case .deferred:                        return V2BridgeColor.info
        }
    }

    /// The seal asset (160pt box, ~140pt art).
    var bridgeSeal: String {
        switch self {
        case .completed:                       return "V2BridgeSealSuccess"
        case .partial:                         return "V2BridgeSealWarning"
        case .failedTasks, .failedUnreachable: return "V2BridgeSealError"
        case .deferred:                        return "V2BridgeSealInfo"
        }
    }
}

private enum V2BridgeColor {
    static let success = Color(red: 0x00 / 255, green: 0xC7 / 255, blue: 0x5E / 255) // #00C75E
    static let error = Color(red: 0xE3 / 255, green: 0x2E / 255, blue: 0x2E / 255)   // #E32E2E
    static let warning = Color(red: 0xFF / 255, green: 0x6E / 255, blue: 0x1E / 255) // #FF6E1E
    static let info = Color(red: 0x0F / 255, green: 0xAF / 255, blue: 0xFF / 255)    // #0FAFFF
    static let ink = Color(red: 0x14 / 255, green: 0x14 / 255, blue: 0x14 / 255)        // #141414
    static let footerRule = Color(red: 0xF5 / 255, green: 0xF5 / 255, blue: 0xF5 / 255) // #F5F5F5
    static let action = Color(red: 0x26 / 255, green: 0x6E / 255, blue: 0xF1 / 255)     // #266EF1
    /// Loading skeleton base (#EEEEEE) and the highlight band that sweeps across it.
    static let skeleton = Color(red: 0xEE / 255, green: 0xEE / 255, blue: 0xEE / 255)
    static let shimmer = Color.white.opacity(0.75)
}

/// Bridge-only type styles (frame 46). The kit ships no Inter Bold, so the 28/36 title uses
/// SemiBold — the same substitution DivKit "bold" makes in both apps.
private enum V2BridgeFont {
    static let stopId = V2TextStyle(fontName: "Inter18pt-Medium", size: 12, lineHeight: 18, tracking: 0)
    static let title = V2TextStyle(fontName: "Inter18pt-SemiBold", size: 28, lineHeight: 36, tracking: 0)
    static let pill = V2TextStyle(fontName: "Inter18pt-Medium", size: 12, lineHeight: 18, tracking: 0.16)
}

/// Title line breaks. "<Type> stop <outcome>" stays on one line when it fits the 312pt column;
/// otherwise it breaks between "<Type> stop" and the outcome, so the two lines balance
/// ("Customer stop / moved to later", not "Customer stop moved / to later"). The real title and the
/// loading skeleton both lay out this same string, so the reveal never shifts.
enum V2BridgeTitle {
    static func laidOut(_ title: String) -> String {
        guard let r = title.range(of: " stop ") else { return title }
        let style = V2BridgeFont.title
        let font = UIFont(name: style.fontName, size: style.size) ?? .systemFont(ofSize: style.size, weight: .semibold)
        let width = (title as NSString).size(withAttributes: [.font: font]).width
        if ceil(width) <= V2BridgeMetrics.textMaxWidth { return title }
        return title.replacingCharacters(in: r, with: " stop\n")
    }
}

/// Figma 61:10931 (auto-layout): the sheet hugs its content; nothing has a fixed height.
private enum V2BridgeMetrics {
    static let sheetRadius: CGFloat = 16
    /// The seal's box; the art inside it is ~140pt.
    static let sealBox: CGFloat = 160
    /// Box top relative to the sheet top (the art overlaps the edge by ~76pt).
    static let sealTop: CGFloat = -86
    /// Sheet top edge → ID line.
    static let idTop: CGFloat = 96
    static let idToTitle: CGFloat = 8
    static let titleToPill: CGFloat = 20
    static let pillToFooter: CGFloat = 32
    static let textMaxWidth: CGFloat = 312
    /// Pill: 12/18 label + 5pt above and below = 28pt (Figma: 28).
    static let pillVPad: CGFloat = 5
    static let pillHeight: CGFloat = 28
    static let stripePitch: CGFloat = 4
    static let stripeOpacity: Double = 0.05
    static let washOpacity: Double = 0.2
    /// The wash fades to white by the pill (fraction of the content block's height).
    static let washEnd: CGFloat = 0.8
    /// One App DialogActions.
    static let buttonHeight: CGFloat = 48
    static let buttonRadius: CGFloat = 4
    /// White wash over the part of the timed button that has not elapsed yet.
    static let timerWashOpacity: Double = 0.20
}

/// Bridge motion (DP-12076). All of it collapses to "appears at once" under Reduce Motion.
enum V2BridgeMotion {
    static let backdropIn: Animation = .easeOut(duration: 0.2)
    static let sheetIn: Animation = .timingCurve(0.05, 0.7, 0.1, 1, duration: 0.3)
    static let sheetOut: Animation = .easeIn(duration: 0.2)
    static let sealIn: Animation = .spring(response: 0.35, dampingFraction: 0.65)
    static let textIn: Animation = .easeOut(duration: 0.22)
    static let sealDelay = 0.10
    static let textDelays = [0.22, 0.28, 0.34]
    static let timerDelay = 0.50
    /// How long the exit takes before the stop sheet underneath may swap.
    static let exitDuration = 0.2
    /// Loading → ready: the skeleton fades out, then the seal + text run as on a fresh entrance
    /// (minus the wait for the sheet to land, which already happened).
    static let skeletonOut = 0.15
    static let skeletonFade: Animation = .easeOut(duration: skeletonOut)
    /// One left → right sweep of the shimmer highlight.
    static let shimmerPeriod = 1.2

    /// Motion B (`POC_VARIANT=bridge-b`): strictly sequential. Sheet 0–300ms; seal spirals in
    /// 300–800ms (−180° → 0°, scale 0.4 → 1, fade); text 800 / 860 / 920ms, 220ms each; timer 1.2s.
    enum B {
        static let sealDelay = 0.30
        static let sealIn: Animation = .spring(response: 0.5, dampingFraction: 0.86)
        static let sealFade: Animation = .easeOut(duration: 0.3)
        static let sealLand = 0.75
        /// The tint wash + stripes fade in as the seal lands, never before it.
        static let washIn: Animation = .easeOut(duration: 0.3)
        static let textDelays = [0.80, 0.86, 0.92]
        static let timerDelay = 1.20
    }

    static var isB: Bool { V2Variant.isOn(.bridgeMotionB) }
    static var currentTimerDelay: Double { isB ? B.timerDelay : timerDelay }
    static var currentSealDelay: Double { isB ? B.sealDelay : sealDelay }
    /// Timer start measured from the moment the data arrives on an already-raised sheet.
    static var timerDelayAfterLoading: Double { skeletonOut + currentTimerDelay - currentSealDelay }
}

// MARK: - Layer (backdrop + sheet)

/// Hosts the bridge over whatever is on screen: a 50% backdrop fades in while the sheet rises from
/// the bottom; removing the phase reverses both. The backdrop never dismisses — touching it only
/// pauses the countdown. The sheet rises at once, even while its data is still loading.
struct V2StopBridgeLayer: View {
    let phase: V2BridgePhase?
    var onPrimary: (V2BridgeModel) -> Void
    var onStopList: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var paused = false
    /// Touches only pause once the timer runs: the finger that swiped the checklist is often still
    /// on the glass while the sheet rises, and must not freeze the countdown.
    @State private var armed = false

    private var backdropTransition: AnyTransition {
        .asymmetric(insertion: .opacity.animation(reduceMotion ? nil : V2BridgeMotion.backdropIn),
                    removal: .opacity.animation(reduceMotion ? nil : V2BridgeMotion.sheetOut))
    }

    private var sheetTransition: AnyTransition {
        if reduceMotion { return .identity }
        return .asymmetric(insertion: .move(edge: .bottom).animation(V2BridgeMotion.sheetIn),
                           removal: .move(edge: .bottom).animation(V2BridgeMotion.sheetOut))
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            if let phase {
                Color.clear
                    .background(Color.black.opacity(0.5).ignoresSafeArea())
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 0).onChanged { _ in if armed { paused = true } })
                    .transition(backdropTransition)

                V2StopBridge(phase: phase, paused: $paused,
                             onPrimary: { if let m = phase.model { onPrimary(m) } },
                             onStopList: onStopList)
                    .transition(sheetTransition)
                    .onAppear {
                        paused = false; armed = false
                        if phase.isReady { arm(after: V2BridgeMotion.currentTimerDelay) }
                    }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .ignoresSafeArea(.container, edges: .bottom)
        .onChange(of: phase?.isReady ?? false) { ready in
            if ready { arm(after: V2BridgeMotion.timerDelayAfterLoading) }
        }
    }

    private func arm(after delay: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0 : delay)) { armed = true }
    }
}

// MARK: - Stop bridge sheet (frame 46)

/// Bottom sheet: seal overlapping the top edge, ID, title, outcome pill, DialogActions footer.
/// While `phase` is `.loading`, every element is a grey shimmering block of the same size and place;
/// the seal stays hidden and the timer does not run.
struct V2StopBridge: View {
    let phase: V2BridgePhase
    /// Set by any touch outside the primary button — the countdown stops and waits for a tap.
    @Binding var paused: Bool
    var onPrimary: () -> Void
    var onStopList: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sealIn = false        // drives scale (and rotation in motion B)
    @State private var sealVisible = false   // drives opacity
    @State private var textIn = [false, false, false]
    @State private var timerStarted = false
    /// Motion B holds the tint wash + stripes back until the seal lands; motion A shows them at once.
    @State private var washIn = !V2BridgeMotion.isB
    /// The skeleton is on screen (loading, or fading out).
    @State private var skeletonShown: Bool
    /// The sheet opened in loading: the buttons fade in with the text instead of being there at once.
    @State private var fromLoading: Bool

    init(phase: V2BridgePhase, paused: Binding<Bool>,
         onPrimary: @escaping () -> Void, onStopList: @escaping () -> Void) {
        self.phase = phase
        self._paused = paused
        self.onPrimary = onPrimary
        self.onStopList = onStopList
        _skeletonShown = State(initialValue: !phase.isReady)
        _fromLoading = State(initialValue: !phase.isReady)
    }

    private var model: V2BridgeModel? { phase.model }

    var body: some View {
        VStack(spacing: 0) {
            // The wash + stripes sit behind the content block only and end where the footer begins.
            content.background(background)
            footer
        }
        // Content defines the height: the layer offers the whole screen, the sheet takes what it needs.
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .clipShape(UnevenTopRect(radius: V2BridgeMetrics.sheetRadius))
        .overlay(alignment: .top) { seal }
        .onAppear { if phase.isReady { stage() } }
        .onChange(of: phase.isReady) { ready in if ready { reveal() } }
    }

    private var pauseGesture: some Gesture {
        DragGesture(minimumDistance: 0).onChanged { _ in if timerStarted { paused = true } }
    }

    // MARK: Entrance

    /// Data arrived on a raised sheet: the skeleton fades out, then the seal and text come in with
    /// the active motion (without its wait for the sheet to land), then the timer.
    private func reveal() {
        guard !reduceMotion else {
            skeletonShown = false
            stage()
            return
        }
        withAnimation(V2BridgeMotion.skeletonFade) { skeletonShown = false }
        stage(shift: V2BridgeMotion.skeletonOut - V2BridgeMotion.currentSealDelay)
    }

    /// `shift` moves every step of the entrance (negative = earlier) relative to now.
    private func stage(shift: Double = 0) {
        guard !reduceMotion else {
            sealIn = true; sealVisible = true; textIn = [true, true, true]; timerStarted = true
            washIn = true
            return
        }
        if V2BridgeMotion.isB { stageB(shift); return }
        after(shift + V2BridgeMotion.sealDelay) {
            withAnimation(V2BridgeMotion.sealIn) { sealIn = true; sealVisible = true }
        }
        // The spring settles ~250ms after it starts: that is when the seal "lands".
        after(shift + V2BridgeMotion.sealDelay + 0.25) {
            // No haptic (DP decision, 2026-12-24)
        }
        for (i, delay) in V2BridgeMotion.textDelays.enumerated() {
            after(shift + delay) { withAnimation(V2BridgeMotion.textIn) { textIn[i] = true } }
        }
        after(shift + V2BridgeMotion.timerDelay) { timerStarted = true }
    }

    /// Motion B: nothing on the sheet until it lands; then the seal spirals in; then the text.
    private func stageB(_ shift: Double) {
        after(shift + V2BridgeMotion.B.sealDelay) {
            withAnimation(V2BridgeMotion.B.sealIn) { sealIn = true }
            withAnimation(V2BridgeMotion.B.sealFade) { sealVisible = true }
        }
        after(shift + V2BridgeMotion.B.sealLand) {
            // No haptic (DP decision, 2026-12-24)
            withAnimation(V2BridgeMotion.B.washIn) { washIn = true }
        }
        for (i, delay) in V2BridgeMotion.B.textDelays.enumerated() {
            after(shift + delay) { withAnimation(V2BridgeMotion.textIn) { textIn[i] = true } }
        }
        after(shift + V2BridgeMotion.B.timerDelay) { timerStarted = true }
    }

    private func after(_ seconds: Double, _ body: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0, seconds), execute: body)
    }

    private func rise(_ i: Int) -> some ViewModifier { V2BridgeRise(shown: textIn[i]) }

    // MARK: Content

    private var content: some View {
        ZStack(alignment: .top) {
            if let model {
                contentColumn {
                    Text(model.stopId)
                        .v2Label(V2BridgeFont.stopId)
                        .foregroundColor(V2BridgeColor.ink)
                        .modifier(rise(0))
                    Text(V2BridgeTitle.laidOut(model.title))
                        .v2Text(V2BridgeFont.title)
                        .foregroundColor(.black)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: V2BridgeMetrics.textMaxWidth)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, V2BridgeMetrics.idToTitle)
                        .modifier(rise(1))
                    pill(model)
                        .padding(.top, V2BridgeMetrics.titleToPill)
                        .modifier(rise(2))
                }
            }
            if skeletonShown {
                contentColumn {
                    // ID line (12/18).
                    V2SkeletonBlock(width: 120, height: 12)
                        .frame(height: V2BridgeFont.stopId.lineHeight)
                    // Title: the expected title laid out invisibly sets the height (1 or 2 lines of
                    // 28/36), with one grey bar per line on top. Unknown title → two lines.
                    titleSkeleton
                        .padding(.top, V2BridgeMetrics.idToTitle)
                    // Outcome pill (28).
                    V2SkeletonBlock(width: 248, height: V2BridgeMetrics.pillHeight,
                                    radius: V2BridgeMetrics.pillHeight / 2)
                        .padding(.top, V2BridgeMetrics.titleToPill)
                }
                .modifier(V2Shimmer(active: !reduceMotion))
                .transition(.opacity)
                .accessibilityLabel("Loading")
            }
        }
        .contentShape(Rectangle())
        .simultaneousGesture(pauseGesture)
    }

    private var titleSkeleton: some View {
        Text(V2BridgeTitle.laidOut(phase.expectedTitle ?? "Customer stop moved to later"))
            .v2Text(V2BridgeFont.title)
            .multilineTextAlignment(.center)
            .frame(maxWidth: V2BridgeMetrics.textMaxWidth)
            .fixedSize(horizontal: false, vertical: true)
            .hidden()
            .overlay(
                GeometryReader { geo in
                    let line = V2BridgeFont.title.lineHeight
                    let lines = max(1, Int((geo.size.height / line).rounded()))
                    VStack(spacing: 0) {
                        ForEach(0..<lines, id: \.self) { i in
                            V2SkeletonBlock(width: lines == 1 ? 260 : (i == 0 ? 200 : 280), height: 26)
                                .frame(height: line)
                        }
                    }
                    .frame(width: geo.size.width)
                }
            )
    }

    /// The content's frame: shared by the real content and its skeleton so they line up exactly.
    private func contentColumn<C: View>(@ViewBuilder _ rows: () -> C) -> some View {
        VStack(spacing: 0, content: rows)
            .padding(.top, V2BridgeMetrics.idTop)
            .padding(.bottom, V2BridgeMetrics.pillToFooter)
            .padding(.horizontal, Spacing.spacing16)
            .frame(maxWidth: .infinity)
    }

    private func pill(_ model: V2BridgeModel) -> some View {
        Text(pillText(model))
            .v2Label(V2BridgeFont.pill)
            .foregroundColor(V2BridgeColor.ink)
            .multilineTextAlignment(.center)
            .padding(.vertical, V2BridgeMetrics.pillVPad)
            .padding(.horizontal, Spacing.spacing16)
            .background(Capsule().fill(model.outcome.bridgeTint.opacity(0.1)))
    }

    /// The outcome line as a label: no trailing full stop.
    private func pillText(_ model: V2BridgeModel) -> String {
        model.outcomeLine.hasSuffix(".") ? String(model.outcomeLine.dropLast()) : model.outcomeLine
    }

    @ViewBuilder
    private var seal: some View {
        if let model {
            let b = V2BridgeMotion.isB
            V2BridgeSeal(outcome: model.outcome)
                .rotationEffect(.degrees(b && !sealIn && !reduceMotion ? -180 : 0))
                .scaleEffect(sealIn || reduceMotion ? 1 : (b ? 0.4 : 0.6))
                .opacity(sealVisible ? 1 : 0)
                .offset(y: V2BridgeMetrics.sealTop)
                .allowsHitTesting(false)
        }
    }

    // MARK: Background — white, a tint wash, faint stripes

    private var background: some View {
        let tint = (model?.outcome ?? .completed).bridgeTint
        return ZStack(alignment: .top) {
            Color.white
            // The outcome tint is unknown while loading: plain white until the data lands.
            Group {
                LinearGradient(colors: [tint, .white],
                               startPoint: .top, endPoint: UnitPoint(x: 0.5, y: V2BridgeMetrics.washEnd))
                    .opacity(V2BridgeMetrics.washOpacity)
                V2BridgeStripes(color: tint)
                    .opacity(V2BridgeMetrics.stripeOpacity)
            }
            .opacity(skeletonShown || !washIn ? 0 : 1)
        }
    }

    // MARK: Footer — One App DialogActions

    private var footer: some View {
        ZStack(alignment: .top) {
            if let model {
                VStack(spacing: Spacing.spacing8) {
                    V2BridgeTimedButton(label: model.primaryLabel,
                                        duration: model.autoAdvance,
                                        started: timerStarted,
                                        paused: paused,
                                        action: onPrimary)
                    if model.showsStopListLink {
                        Button(action: onStopList) {
                            Text("Go to stop list")
                                .v2Label(V2Font.buttonLarge)
                                .foregroundColor(V2BridgeColor.action)
                                .frame(maxWidth: .infinity)
                                .frame(height: V2BridgeMetrics.buttonHeight)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                // After loading the buttons come in with the pill.
                .opacity(!fromLoading || textIn[2] ? 1 : 0)
                .allowsHitTesting(!skeletonShown)
            }
            if skeletonShown {
                // Same shape as the footer that will land: the link block only when there is a link.
                VStack(spacing: Spacing.spacing8) {
                    V2SkeletonBlock(height: V2BridgeMetrics.buttonHeight, radius: V2BridgeMetrics.buttonRadius)
                    if phase.hasSecondary {
                        V2SkeletonBlock(width: 130, height: 20)
                            .frame(height: V2BridgeMetrics.buttonHeight)
                    }
                }
                .modifier(V2Shimmer(active: !reduceMotion))
                .transition(.opacity)
            }
        }
        .padding(.top, Spacing.spacing16)
        .padding(.horizontal, Spacing.spacing16)
        .padding(.bottom, HFLayout.barBottom(16))
        .background(Color.white)
        .overlay(alignment: .top) {
            Rectangle().fill(V2BridgeColor.footerRule).frame(height: 1)
        }
    }
}

// MARK: - Loading skeleton

/// A grey placeholder block. `width == nil` fills the row.
private struct V2SkeletonBlock: View {
    var width: CGFloat? = nil
    let height: CGFloat
    var radius: CGFloat = 4

    var body: some View {
        RoundedRectangle(cornerRadius: radius)
            .fill(V2BridgeColor.skeleton)
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil)
    }
}

/// A lighter band sweeping left → right across the skeleton blocks, once every `shimmerPeriod`
/// (linear, repeating), clipped to the blocks. Inactive (Reduce Motion) = static grey blocks.
private struct V2Shimmer: ViewModifier {
    let active: Bool

    func body(content: Content) -> some View {
        if active {
            content
                .overlay(
                    TimelineView(.animation) { timeline in
                        GeometryReader { geo in
                            let period = V2BridgeMotion.shimmerPeriod
                            let t = timeline.date.timeIntervalSinceReferenceDate
                                .truncatingRemainder(dividingBy: period) / period
                            let band = max(geo.size.width * 0.4, 120)
                            LinearGradient(colors: [V2BridgeColor.shimmer.opacity(0),
                                                    V2BridgeColor.shimmer,
                                                    V2BridgeColor.shimmer.opacity(0)],
                                           startPoint: .leading, endPoint: .trailing)
                                .frame(width: band, height: geo.size.height)
                                .offset(x: -band + (geo.size.width + band) * CGFloat(t))
                        }
                    }
                    .mask(content)
                    .allowsHitTesting(false)
                )
        } else {
            content
        }
    }
}

/// Fade in + rise 8pt.
private struct V2BridgeRise: ViewModifier {
    let shown: Bool
    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 8)
    }
}

/// 1pt vertical bars every 4pt, each fading from the colour at the top to clear at the bottom.
private struct V2BridgeStripes: View {
    let color: Color

    var body: some View {
        Canvas { ctx, size in
            var bars = Path()
            var x: CGFloat = 0
            while x < size.width {
                bars.addRect(CGRect(x: x, y: 0, width: 1, height: size.height))
                x += V2BridgeMetrics.stripePitch
            }
            ctx.fill(bars, with: .linearGradient(Gradient(colors: [color, color.opacity(0)]),
                                                 startPoint: .zero,
                                                 endPoint: CGPoint(x: 0, y: size.height)))
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Seal

/// 160pt seal box; the art inside is ~140pt. One asset per outcome (Success / Warning / Error / Info).
private struct V2BridgeSeal: View {
    let outcome: V2BridgeOutcome

    var body: some View {
        Image.withName(outcome.bridgeSeal)
            .resizable()
            .scaledToFit()
            .frame(width: V2BridgeMetrics.sealBox, height: V2BridgeMetrics.sealBox)
            .accessibilityHidden(true)
    }
}

// MARK: - Timed primary button

/// Primary button that fires by itself `duration` seconds after `started`. The part of the fill that
/// has not elapsed yet is washed white from the right and shrinks to nothing; at zero it calls
/// `action` once. A tap fires immediately. `paused` freezes the countdown for good (the rider touched
/// the screen). `duration == nil` renders a plain primary button.
private struct V2BridgeTimedButton: View {
    let label: String
    let duration: Double?
    var started: Bool = true
    var paused: Bool = false
    var action: () -> Void

    @State private var elapsed: Double = 0
    @State private var lastTick: Date? = nil
    @State private var fired = false

    private let tick = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()

    /// 0 before the timer starts → 1 when it completes.
    private var progress: CGFloat {
        guard let duration, duration > 0 else { return 1 }
        return CGFloat(min(1, elapsed / duration))
    }

    var body: some View {
        Button(action: fire) {
            Text(label)
                .v2Label(V2Font.buttonLarge)
                .foregroundColor(.white)
                .padding(.horizontal, Spacing.spacing16)
                .frame(maxWidth: .infinity)
                .frame(height: V2BridgeMetrics.buttonHeight)
                .background(
                    GeometryReader { geo in
                        ZStack(alignment: .trailing) {
                            V2BridgeColor.action
                            if duration != nil {
                                Color.white
                                    .opacity(V2BridgeMetrics.timerWashOpacity)
                                    .frame(width: geo.size.width * (1 - progress))
                            }
                        }
                    }
                )
                .clipShape(RoundedRectangle(cornerRadius: V2BridgeMetrics.buttonRadius))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onReceive(tick) { now in advance(now) }
    }

    private func advance(_ now: Date) {
        guard let duration, started, !fired else { return }
        guard !paused else { lastTick = nil; return }
        if let lastTick { elapsed += now.timeIntervalSince(lastTick) }
        lastTick = now
        if elapsed >= duration { fire() }
    }

    private func fire() {
        guard !fired else { return }
        fired = true
        action()
    }
}

// MARK: - Previews

#if DEBUG
struct V2StopBridge_Previews: PreviewProvider {
    private static let stops = V2Seed.trip().stops
    private static let done = V2BridgeModel(
        outcome: .completed, stopKind: .customer, stopId: "STOP-12343242342",
        outcomeLine: "You delivered 3 orders in 12 minutes.", next: .stop(stops[2]))

    static var previews: some View {
        Group {
            V2StopBridgeLayer(phase: .ready(done), onPrimary: { _ in }, onStopList: {})
                .background(Color.gray)
                .previewDisplayName("Completed → next stop")

            V2StopBridgeLayer(phase: .loading(hasSecondary: true), onPrimary: { _ in }, onStopList: {})
                .background(Color.gray)
                .previewDisplayName("Loading")

            V2StopBridgeLayer(phase: .ready(V2BridgeModel(
                outcome: .partial, stopKind: .customer, stopId: "STOP-12343242343",
                outcomeLine: "1 of 2 orders delivered.", next: .noAutoMove)),
                onPrimary: { _ in }, onStopList: {})
                .background(Color.gray)
                .previewDisplayName("Partial → no auto move")
        }
    }
}
#endif
