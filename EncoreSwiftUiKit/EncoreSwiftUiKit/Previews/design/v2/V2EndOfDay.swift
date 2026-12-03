import SwiftUI

// MARK: - DP-10473 End-of-day checklist (Story 4.1.12)
//
// One new step before clock-out. Clock-out itself is unchanged; it simply stays locked until this
// checklist is submitted.
//
//   Last work done (trip completed, trip summary closed)
//     → nudge: important-alert dialog over a scrim (One App 6722:338259, the takeover shape) in the
//       info tone — blue accent, info icon in place of the error one. "Start checklist" / "Remind me in R min"
//     → Later (or leaving the checklist half way) puts the step on Home as a card under the shift card
//     → checklist submitted → card goes, Clock out unlocks, the existing clock-out flow runs
//   Forced clock-out → Home's info banner "Your shift ended automatically because you didn't clock
//   out" (existing pattern, One App 3458:152792).
//
// Outsourced drivers (`required == false`) never see the nudge or the card.
// Reminder pushes are out of this pass (notification solution parked).

struct V2EndOfDay {
    enum Nudge { case hidden, showing, dismissed }

    /// Insourced driver. Outsourced → false: no checklist, clock-out as today.
    var required = true
    var done = false
    var nudge: Nudge = .hidden
    /// Answers kept when the driver leaves the checklist half way.
    var draft: V2ChecklistModel? = nil
    /// The system clocked the driver out; Home shows the info banner until it is closed.
    var forcedNotice = false

    var started: Bool { draft?.items.contains { $0.isDone } == true }
    var actionLabel: String { started ? "Continue checklist" : "Start checklist" }

    static let title = "End-of-day checklist"
    /// Dialog title: the action, not the object's name. Non-breaking hyphens so it wraps by word.
    static let dialogTitle = "Finish the end\u{2011}of\u{2011}day checklist"
    static let message = "Complete the checklist before clocking out"
    static let resumeMessage = "Complete the remaining items to clock out"
    /// R — the reminder interval, set by the system per client (spec example: 10 min). The dialog comes
    /// back every R minutes until the checklist is submitted or the forced clock-out (T) happens.
    static let reminderMinutes = 10
    static var remindLabel: String { "Remind me in \(reminderMinutes) min" }
    /// Prototype only: R is compressed to a few seconds so the repeat can be seen.
    static let demoReminderSeconds: Double = 8
    static let clockOutReason = "Submit the end-of-day checklist to clock out"
    static let submitted = "End-of-day checklist submitted"
    static let forcedMessage = "Your shift ended automatically because you didn't clock out"
}

// MARK: Nudge banner — rides the banner slot under every app bar

/// What the slot needs to draw a nudge. Nil → nothing.
struct V2NudgeBanner {
    var icon: String
    var tone: Color
    var title: String?
    var message: String
    var link: String?
    var onLink: () -> Void = {}
    var onDismiss: () -> Void
}

private struct V2NudgeKey: EnvironmentKey { static let defaultValue: V2NudgeBanner? = nil }
extension EnvironmentValues {
    var v2Nudge: V2NudgeBanner? {
        get { self[V2NudgeKey.self] }
        set { self[V2NudgeKey.self] = newValue }
    }
}

/// Drawn above any notification banner in `V2BannerSlot`, with the same reflow.
struct V2NudgeSlot: View {
    @Environment(\.v2Nudge) private var nudge
    var body: some View {
        VStack(spacing: 0) {
            if let nudge {
                V2NotificationBanner(icon: nudge.icon, tone: nudge.tone,
                                     title: nudge.title, message: nudge.message,
                                     link: nudge.link, onLink: nudge.onLink, onDismiss: nudge.onDismiss)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity)
        .clipped()
        .animation(V2Motion.reflow, value: nudge?.message)
    }
}

// MARK: Nudge dialog — the important-alert shape, info tone

/// Same build as `V2NotificationTakeover` (tinted capsule icon, h5 title, body, divider-shadowed action
/// block, r12, 328 max) so a nudge and an urgent notification read as one family; only the tone differs.
/// The scrim swallows taps: the driver answers it, Start or Later.
struct V2NudgeDialog: View {
    let actionLabel: String
    /// The checklist has answers saved: the line says what's left instead of starting over.
    var started = false
    /// Defaults are the end-of-day copy; the vehicle inspection (DP-8746) passes its own.
    var title: String = V2EndOfDay.dialogTitle
    var message: String? = nil
    /// Nil → one button (a result the driver only acknowledges, e.g. a failed inspection).
    var laterLabel: String? = V2EndOfDay.remindLabel
    var icon: String = V2Severity.medium.icon
    var tone: Color = V2Severity.medium.tone
    var onStart: () -> Void
    var onLater: () -> Void

    @State private var armed = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea().onTapGesture {}
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: Spacing.spacing16) {
                    EncoreIcon(iconName: icon, size: 20)
                        .foregroundColor(tone)
                        .frame(width: 52, height: 36)
                        .background(Capsule().fill(tone.opacity(0.08)))
                    VStack(alignment: .leading, spacing: Spacing.spacing4) {
                        Text(title)
                            .v2Text(V2Font.h5)
                            .foregroundColor(HFColor.textPrimary)
                        Text(message ?? (started ? V2EndOfDay.resumeMessage : V2EndOfDay.message))
                            .v2Text(V2Font.body1)
                            .foregroundColor(HFColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.spacing16)

                VStack(spacing: Spacing.spacing8) {
                    V2Button(label: actionLabel, action: onStart)
                    if let laterLabel {
                        V2Button(label: laterLabel, role: .text, action: onLater)
                    }
                }
                .padding(Spacing.spacing16)
                .frame(maxWidth: .infinity)
                .background(
                    Rectangle()
                        .fill(HFColor.surface)
                        .shadow(color: Color(.sRGB, red: 17/255, green: 19/255, blue: 24/255, opacity: 0.16),
                                radius: 2, x: 0, y: 0)
                )
                .allowsHitTesting(armed)
            }
            .background(HFColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .frame(maxWidth: 328)
            .padding(.horizontal, Spacing.spacing16)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .transition(.opacity.combined(with: .scale(scale: 0.96)))
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + V2NotificationTakeover.armDelay) { armed = true }
        }
    }
}

// MARK: Home card — under the shift card, in an "Action required" section

/// One thing the driver still has to do. Layout from Home's promo cards: title, one sentence, a text
/// action with a chevron. No eyebrow, no status chip, no filled button — the whole card is the target
/// (≥ 48 pt for gloved thumbs), the link just names what a tap does. No ✕: it goes when it's done.
struct V2NudgeItem: Identifiable {
    let id: String
    var title: String
    var message: String
    var action: String
    var onTap: () -> Void
    /// Pending state (DP-8746: the vehicle failed, waiting for SFO): the link slot shows this status
    /// label with a clock, in the warning tone, and the card isn't tappable — nothing to do yet.
    var pending: String? = nil
    /// Pending state: the outcome's tone next to the title (the fail dialog's warning icon).
    var titleIcon: String? = nil
}

struct V2NudgeCard: View {
    let item: V2NudgeItem

    var body: some View {
        Button(action: item.onTap) {
            VStack(alignment: .leading, spacing: Spacing.spacing12) {
                VStack(alignment: .leading, spacing: Spacing.spacing4) {
                    HStack(alignment: .center, spacing: Spacing.spacing8) {
                        if let titleIcon = item.titleIcon {
                            EncoreIcon(iconName: titleIcon, size: 20)
                                .foregroundColor(Color.encore("Warning/Main"))
                        }
                        Text(item.title)
                            .v2Label(V2Font.sheetHeadline)
                            .foregroundColor(HFColor.textPrimary)
                    }
                    Text(item.message)
                        .v2Text(V2Font.body1)
                        .foregroundColor(HFColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let pending = item.pending {
                    HStack(spacing: Spacing.spacing4) {
                        EncoreIcon(iconName: "LClock", size: 20)
                        Text(pending).v2Label(V2Font.buttonMedium)
                    }
                    .foregroundColor(Color.encore("Warning/Main"))
                } else {
                    HStack(spacing: Spacing.spacing4) {
                        Text(item.action).v2Label(V2Font.buttonMedium)
                        EncoreIcon(iconName: "LChevronRight", size: 20)
                    }
                    .foregroundColor(HFColor.primary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(Spacing.spacing16)
            .background(HFColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(HFColor.divider, lineWidth: V2Space.hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .allowsHitTesting(item.pending == nil)
    }
}

/// Action required — how the section scales.
///
///   1 action   → one full-width card. Heading "Action required" (singular).
///   2+ actions → heading "Actions required (n)"; a swipeable row that runs to the screen edge, the next card
///                peeking 24 pt so there is visibly more; dots under it; every card the height of the
///                tallest, so the row doesn't jump while swiping. The last card sits flush with the right
///                margin (no empty peek after it).
///   Order      → the action that blocks what the driver is trying to do next comes first (clock-out is
///                blocked by the checklist), then the rest by how soon they're due.
///   Done       → the card leaves, the count drops, the row closes up; at one left it is a plain card again.
struct V2NudgeCarousel: View {
    let items: [V2NudgeItem]
    @State private var page = 0
    @State private var width: CGFloat = 0
    @GestureState private var drag: CGFloat = 0

    static let peek: CGFloat = 24
    static let gap: CGFloat = 8
    private var margin: CGFloat { V2Space.pageMargin }

    var body: some View {
        if items.count == 1, let only = items.first {
            V2NudgeCard(item: only)
        } else {
            VStack(spacing: 0) {
                probe
                row
                HStack(spacing: 6) {
                    ForEach(items.indices, id: \.self) { i in
                        Capsule()
                            .fill(i == page ? HFColor.textPrimary : HFColor.divider)
                            .frame(width: i == page ? 16 : 6, height: 6)
                    }
                }
                .padding(.top, Spacing.spacing12)
                .animation(V2Motion.standard, value: page)
            }
            .onChange(of: items.count) { n in page = min(page, max(0, n - 1)) }
        }
    }

    private var row: some View {
        let cw = max(0, width - margin - Self.gap - Self.peek)
        let step = cw + Self.gap
        let lastOffset = max(0, CGFloat(items.count - 1) * step + cw + 2 * margin - width)
        let offset = min(CGFloat(page) * step, lastOffset)
        return HStack(alignment: .top, spacing: Self.gap) {
            ForEach(items) { item in
                V2NudgeCard(item: item).frame(width: cw)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, margin)
        .offset(x: -offset + drag)
        .frame(width: width == 0 ? nil : width, alignment: .leading)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 12)
                .updating($drag) { v, s, _ in s = v.translation.width }
                .onEnded { v in
                    let t = v.predictedEndTranslation.width
                    withAnimation(V2Motion.standard) {
                        if t < -cw / 3 { page = min(page + 1, items.count - 1) }
                        else if t > cw / 3 { page = max(page - 1, 0) }
                    }
                }
        )
        .animation(V2Motion.standard, value: page)
        // Bleeds into the page margins so the peeking card runs to the screen edge.
        .padding(.horizontal, -margin)
    }

    /// Zero-height probe for the column width (the row itself is wider than the column).
    private var probe: some View {
        GeometryReader { g in
            Color.clear
                .onAppear { width = g.size.width + 2 * margin }
                .onChange(of: g.size.width) { w in width = w + 2 * margin }
        }
        .frame(height: 0)
    }
}

extension V2EndOfDay {
    static func nudge(started: Bool, onTap: @escaping () -> Void) -> V2NudgeItem {
        V2NudgeItem(id: "eod", title: title,
                    message: started ? resumeMessage : message,
                    action: started ? "Continue checklist" : "Start checklist",
                    onTap: onTap)
    }
}
