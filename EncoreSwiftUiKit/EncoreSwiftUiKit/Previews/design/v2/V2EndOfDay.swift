import SwiftUI

// MARK: - DP-10473 End-of-day checklist (Story 4.1.12)
//
// One new step before clock-out. Clock-out itself is unchanged; it simply stays locked until this
// checklist is submitted.
//
//   Last work done (trip completed, trip summary closed)
//     → nudge: important-alert dialog over a scrim (One App 6722:338259, the takeover shape) in the
//       info tone — blue accent, info icon in place of the error one. "Start checklist" / "Skip for now"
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
    static let resumeMessage = "Finish the remaining items to clock out"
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
    var onStart: () -> Void
    var onLater: () -> Void

    @State private var armed = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea().onTapGesture {}
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: Spacing.spacing16) {
                    EncoreIcon(iconName: V2Severity.medium.icon, size: 20)
                        .foregroundColor(V2Severity.medium.tone)
                        .frame(width: 52, height: 36)
                        .background(Capsule().fill(V2Severity.medium.tone.opacity(0.08)))
                    VStack(alignment: .leading, spacing: Spacing.spacing4) {
                        Text(V2EndOfDay.dialogTitle)
                            .v2Text(V2Font.h5)
                            .foregroundColor(HFColor.textPrimary)
                        Text(V2EndOfDay.message)
                            .v2Text(V2Font.body1)
                            .foregroundColor(HFColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.spacing16)

                VStack(spacing: Spacing.spacing8) {
                    V2Button(label: actionLabel, action: onStart)
                    V2Button(label: "Skip for now", role: .text, action: onLater)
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

// MARK: Home card — under the shift card, in an "Action needed" section

/// One thing the driver still has to do. Layout from Home's promo cards: title, one sentence, a text
/// action with a chevron. No eyebrow, no status chip, no filled button — the whole card is the target
/// (≥ 48 pt for gloved thumbs), the link just names what a tap does. No ✕: it goes when it's done.
struct V2NudgeItem: Identifiable {
    let id: String
    var title: String
    var message: String
    var action: String
    var onTap: () -> Void
}

struct V2NudgeCard: View {
    let item: V2NudgeItem

    var body: some View {
        Button(action: item.onTap) {
            VStack(alignment: .leading, spacing: Spacing.spacing12) {
                VStack(alignment: .leading, spacing: Spacing.spacing4) {
                    Text(item.title)
                        .v2Label(V2Font.sheetHeadline)
                        .foregroundColor(HFColor.textPrimary)
                    Text(item.message)
                        .v2Text(V2Font.body1)
                        .foregroundColor(HFColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: Spacing.spacing4) {
                    Text(item.action).v2Label(V2Font.buttonMedium)
                    EncoreIcon(iconName: "LChevronRight", size: 20)
                }
                .foregroundColor(HFColor.primary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.spacing16)
            .background(HFColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(HFColor.divider, lineWidth: V2Space.hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// One card, or a paged carousel with dots when more than one thing is waiting.
struct V2NudgeCarousel: View {
    let items: [V2NudgeItem]
    @State private var page = 0

    var body: some View {
        if items.count == 1, let only = items.first {
            V2NudgeCard(item: only)
        } else {
            VStack(spacing: Spacing.spacing12) {
                TabView(selection: $page) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { i, item in
                        V2NudgeCard(item: item).tag(i).padding(.horizontal, 1)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: 132)
                HStack(spacing: 6) {
                    ForEach(items.indices, id: \.self) { i in
                        Circle()
                            .fill(i == page ? HFColor.textPrimary : HFColor.divider)
                            .frame(width: 6, height: 6)
                    }
                }
                .animation(V2Motion.standard, value: page)
            }
        }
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
