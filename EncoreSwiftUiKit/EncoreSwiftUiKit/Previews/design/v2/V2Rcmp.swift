import SwiftUI

// MARK: - DP-9877 · Call support before failing
//
// Support (a supervisor or warehouse manager — whoever the client configures) resolves a blocked
// delivery with the customer OUTSIDE the app and tells the rider what to do: deliver, or mark failed.
// The app never records support's decision; it only puts the call in the rider's path.
//
// Naming: the pattern says "support". When shipping for IKEA, rename it to "RCMP" in every string
// (Call RCMP, Spoke to RCMP?, …). Type names keep the Rcmp prefix from the ticket.
//
// Option 4 (two sheets) is final. Options 1–3 stay as variants for comparison (see V2Variant).

/// Who the rider is calling. One contact in the prototype; the client config could list several.
/// `contactPhone == nil` means no number is configured: no sheets, the fail action goes straight on.
enum V2Rcmp {
    static let contactName = "Support desk"
    static let contactPhone: String? = ProcessInfo.processInfo.environment["POC_NO_SUPPORT"] == nil
        ? "+44 20 7946 0123" : nil
    static var isConfigured: Bool { contactPhone != nil }
    /// The call sheets are on (RCMP variant, support number configured). Checklist first (IKEA, 4 Dec):
    /// fail action → failure checklist → call sheet → fail straight away, or continue.
    static var callFirst: Bool { V2Variant.isOn(.rcmpNudge) && isConfigured }
}

// MARK: Option 1 — banner on the failure checklist

struct V2RcmpBanner: View {
    var onCall: () -> Void = {}

    var body: some View {
        HStack(alignment: .center, spacing: Spacing.spacing12) {
            Text("Call RCMP before marking this task failed")
                .v2Text(V2Font.body1)
                .foregroundColor(HFColor.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
            V2Button(label: "Call", size: .compact, leadingIcon: "LCall", hug: true, action: onCall)
        }
        .padding(.leading, Spacing.spacing16)
        .padding(.trailing, Spacing.spacing12)
        .padding(.vertical, Spacing.spacing4)
        .background(HFColor.infoBg)
    }
}

// MARK: Option 3 — "Facing issues?" menu (same shape as the stop-level frame 70 sheet)

struct V2RcmpMenuSheet: View {
    var onClose: () -> Void = {}
    var onCall: () -> Void = {}
    var onFail: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            HFSheetTitle(title: "Facing issues?", onClose: onClose)
            HFSeam()
            V2RcmpRow(title: "Call RCMP",
                      subtitle: "Talk to support about missing, damaged or refused items",
                      action: onCall)
            HFSeam()
            V2RcmpRow(title: "Mark as failed",
                      subtitle: "Report the issue and fail this task",
                      action: onFail)
            HFSheetBottomInset()
        }
        .background(HFColor.surface)
    }
}

// MARK: DP-10784 — task page "Facing issues?" → the configured fail actions

struct V2FailActionSheet: View {
    let actions: [V2FailAction]
    var onClose: () -> Void = {}
    var onPick: (V2FailAction) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 0) {
            HFSheetTitle(title: "Facing issues?", onClose: onClose)
            HFSeam()
            ForEach(Array(actions.enumerated()), id: \.offset) { i, a in
                V2RcmpRow(title: a.label, subtitle: a.subtitle) { onPick(a) }
                if i < actions.count - 1 { HFSeam() }
            }
            HFSheetBottomInset()
        }
        .background(HFColor.surface)
    }
}

// MARK: Option 4 — call-RCMP step between "Mark failed" and the checklist


/// Final design (Himadri's flows). Opens after the failure checklist, and at Next in Scan HUs with an
/// HU exception; no remembered state.
///   Sheet 1 "Mark order as failed?"  By task type (Figma One App, Delivery Task 7972:664230 behind it):
///                                    delivery/default: Call support primary · Mark the order as failed tertiary red
///                                    external return: Mark the order as failed primary red · Call support tertiary
///                                    Call support → dialer, then sheet 2 on return; fail → order fails straight away
///   Sheet 2 "Spoke to support?"      Continue delivery (outlined) · Mark the order as failed (outlined red), equal
///                                    weight · Call support again (tertiary)
/// The app can't see the call, so sheet 2 shows on return whether or not it connected.
enum V2RcmpPhase: Equatable { case prompt, returned }

/// Where the rider started failing from. Same two sheets, copy follows the action they tapped.
enum V2RcmpContext: Equatable {
    case task       // Delivery task page → Mark failed
    case scan       // Proposal 1: HU ⋮ → Raise an exception
    case scanOrder  // Final (Himadri): on Next from Scan HUs when an HU has an exception; once per order
}

/// The task type sheet 1 renders for. Delivery and every other type lead with Call support;
/// an external return leads with the fail action (red) and keeps Call support as a blue text button.
enum V2RcmpTaskType: Equatable { case delivery, externalReturn }

/// What support needs to find the order.
struct V2RcmpBrief: Equatable {
    let orderRef: String
    let customer: String
}

struct V2RcmpNudgeSheet: View {
    var phase: V2RcmpPhase = .prompt
    var context: V2RcmpContext = .task
    let brief: V2RcmpBrief?
    var onClose: () -> Void = {}
    var onCall: () -> Void = {}
    var onMarkFailed: () -> Void = {}
    var onContinue: () -> Void = {}
    var taskType: V2RcmpTaskType = .delivery
    /// DP-10784: the sheets name the action tapped, "failed" or "refused" (Himadri's flows 2–7).
    var verb: String = "failed"

    private var failLabel: String {
        if context == .scan { return "Raise an exception" }
        return "Mark the order as \(verb)"
    }

    var body: some View {
        switch (phase, context) {
        case (.prompt, .task), (.prompt, .scanOrder):
            // Same sheet for Service failed, Service refused and an HU exception at Next.
            sheet(title: verb == "failed" ? "Mark order as failed?" : "Mark the order as \(verb)?",
                  description: "Contact support before marking the order as \(verb)") {
                promptButtons
            }
        case (.prompt, .scan):
            sheet(title: "Raise an exception?",
                  description: "An HU exception fails the order. Contact support before raising it") {
                promptButtons
            }
        case (.returned, _):
            sheet(title: "Spoke to support?",
                  description: returnedDescription) {
                // Equal weight: Continue outlined blue, fail outlined red; Call support again tertiary blue.
                V2Button(label: continueLabel, role: .outlined, action: onContinue)
                V2Button(label: failLabel, role: .outlinedDanger, action: onMarkFailed)
                V2Button(label: "Call support again", role: .tertiary, action: onCall)
            }
        }
    }

    /// Sheet 1 buttons by task type. Delivery (default): Call support primary blue, fail tertiary red.
    /// External return: fail primary red on top, Call support tertiary blue below.
    @ViewBuilder private var promptButtons: some View {
        switch taskType {
        case .externalReturn:
            V2Button(label: failLabel, role: .danger, action: onMarkFailed)
            V2Button(label: "Call support", role: .tertiary, action: onCall)
        case .delivery:
            V2Button(label: "Call support", action: onCall)
            V2Button(label: failLabel, role: .tertiaryDanger, action: onMarkFailed)
        }
    }

    private var continueLabel: String {
        switch context {
        case .task:      return "Continue delivery"
        case .scan:      return "Continue scanning"
        case .scanOrder: return "Complete task"
        }
    }

    private var returnedDescription: String {
        switch context {
        case .task:      return "Continue the delivery, or mark it \(verb) if the issue stands."
        case .scan:      return "Continue scanning, or raise the exception if the issue stands."
        case .scanOrder: return "Complete the task, or mark the order failed if the issue stands."
        }
    }

    private func sheet<Actions: View>(title: String, description: String,
                                      @ViewBuilder actions: () -> Actions) -> some View {
        VStack(spacing: 0) {
            HFSheetTitle(title: title, onClose: onClose)
            HFSeam()
            VStack(alignment: .leading, spacing: Spacing.spacing12) {
                Text(description)
                    .v2Text(V2Font.body1)
                    .foregroundColor(HFColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let brief {
                    HStack(alignment: .top, spacing: Spacing.spacing16) {
                        gridField("Order ID", brief.orderRef)
                        gridField("Customer", brief.customer)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.spacing16)
            .padding(.vertical, Spacing.spacing12)
            HFSheetFooter(caption: nil) {
                VStack(spacing: Spacing.spacing8) { actions() }
            }
        }
        .background(HFColor.surface)
    }

    private func gridField(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: Spacing.spacing2) {
            Text(label).v2Label(V2Font.label2).foregroundColor(HFColor.textSecondary)
            Text(value).v2Label(V2Font.label2).foregroundColor(HFColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Frame-70 row: label1 title over body1 subtitle, chevron in a 48 target.
struct V2RcmpRow: View {
    let title: String
    let subtitle: String
    var icon: String? = nil
    var danger: Bool = false
    var action: () -> Void = {}

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: Spacing.spacing16) {
                if let icon {
                    EncoreIcon(iconName: icon, size: V2Icon.banner)
                        .foregroundColor(HFColor.infoText)
                }
                VStack(alignment: .leading, spacing: Spacing.spacing2) {
                    Text(title)
                        .v2Label(V2Font.label1)
                        .foregroundColor(danger ? Color.encore("Error/Main") : HFColor.textPrimary)
                    Text(subtitle)
                        .v2Text(V2Font.body1)
                        .foregroundColor(HFColor.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                EncoreIcon(iconName: "LChevronRight", size: V2Icon.chevron)
                    .foregroundColor(V2Token.actionActive)
                    .frame(width: V2Metrics.touchTarget, height: V2Metrics.touchTarget)
            }
            .padding(.leading, Spacing.spacing16)
            .padding(.trailing, Spacing.spacing4)
            .padding(.vertical, Spacing.spacing8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: Flow state

struct V2RcmpTarget: Equatable { let stop: Int; let task: Int }

struct V2RcmpNudge: Equatable {
    /// Legacy option 1–4 demos only: a reason typed before the call.
    /// The Remarks answer from the failure checklist, shown under the action on the task (dummy).
    static let checklistRemark = "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor."
    static let placeholderReason = "[Reason] Lorem ipsum dolor sit amet, adipiscing elit. Sed do eiusmod tempor."
    /// The second line of a delivered task's remark: the rider's choice after the call.
    static let continuedLine = "Continued delivery after the call"
    /// Himadri's flows 2, 5, 7, 9: the action and any HU exceptions, then the rider's choice after the call.
    /// Banner line 1 is everything before `continuedLine` ("Service failed. HU exception (1)").
    static func continuedRemark(_ action: String?, exceptions: Int = 0) -> String {
        let head = [action, exceptions > 0 ? "HU exception (\(exceptions))" : nil].compactMap { $0 }
        return (head + [continuedLine]).map { $0 + "." }.joined(separator: " ")
    }
    let target: V2RcmpTarget
    var phase: V2RcmpPhase = .prompt
    var context: V2RcmpContext = .task
    var reason: String? = nil
    /// The fail action that opened it; Mark the order as … opens the failure checklist with it preselected.
    var action: V2FailAction? = nil
    /// Sheet 1's button order and colour follow the task type.
    var taskType: V2RcmpTaskType = .delivery
}
