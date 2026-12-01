import SwiftUI

// MARK: - DP-8746 Vehicle inspection before loading (Story 1.2.5, DP-8745 / DP-8214)
//
// The same nudge pattern as the end-of-day checklist (DP-10473), at the other end of the day:
//
//   Clocked in, trip waiting for loading, the server says this vehicle + driver + date has no pass yet
//     → nudge: the important-alert dialog in the info tone. "Start inspection" / "Not now"
//     → Not now (or leaving the checklist half way) puts the step on Home under "Action required"
//     → the trip's Start is locked with a reason line, the way Clock out is locked by the checklist
//   Pass → the card goes, the trip is back to the normal pending-dispatch state (hub ops can load)
//   Fail → the card goes (nothing left for the driver to do); the trip carries a "Vehicle failed" notice
//          and stays locked. SFO is alerted by the server, not the app.
//   Vehicle fixed or changed → the existing vehicle-change notification, then the card comes back for
//          the new vehicle. Repeats until a pass.
//
// No reminder after "Not now": the driver can't load without it, so the locked trip is the reminder.
// The app never decides whether an inspection is needed (captive vs third-party, same vehicle today,
// client switch) — the server sends the trip's inspection status (DP-10909: PENDING / PASSED / FAILED).

struct V2Inspection {
    enum Status { case notNeeded, pending, passed, failed }

    var status: Status = .notNeeded
    var nudge: V2EndOfDay.Nudge = .hidden
    var vehicle = "MA26 KLD"   // the trip card's Vehicle field
    /// Answers kept when the driver leaves the checklist half way.
    var draft: V2ChecklistModel? = nil

    var started: Bool { draft?.items.contains { $0.isDone } == true }
    var actionLabel: String { started ? "Continue inspection" : "Start inspection" }

    static let title = "Vehicle inspection"
    static let dialogTitle = "Inspect the vehicle"
    static func message(_ vehicle: String) -> String { "Inspect \(vehicle) before loading" }
    static let resumeMessage = "Answer the remaining items to start loading"
    static let laterLabel = "Not now"
    /// Under the locked Start on the trip page — the twin of the end-of-day clock-out reason.
    static let startReason = "Inspect the vehicle to load this trip"
    static let failedTitle = "Vehicle failed inspection"
    static let failedMessage = "The SFO team has been told and will fix or change the vehicle"
    static let failedReason = "Trip on hold until the vehicle is fixed or changed"
    static let passed = "Vehicle passed inspection"
    static let failedToast = "Inspection submitted"
    static func changed(_ vehicle: String) -> String { "Vehicle changed to \(vehicle)" }

    /// Any "No" fails the vehicle. In production the server decides; the app shows what it gets back.
    static func passes(_ model: V2ChecklistModel) -> Bool {
        !model.items.contains { $0.value == .choice(1) }
    }

    static func nudge(vehicle: String, started: Bool, onTap: @escaping () -> Void) -> V2NudgeItem {
        V2NudgeItem(id: "inspection", title: title,
                    message: started ? resumeMessage : message(vehicle),
                    action: started ? "Continue inspection" : "Start inspection",
                    onTap: onTap)
    }
}

// MARK: Failed notice — the trip's own state, not an action

/// Sits on top of the trip card in "Trips for the day" and above the stops on the trip page. Error tone,
/// no button and no ✕: there is nothing for the driver to do and it goes when the server unblocks the trip.
struct V2TripHoldNotice: View {
    var title: String = V2Inspection.failedTitle
    var message: String = V2Inspection.failedMessage

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.spacing12) {
            EncoreIcon(iconName: "LError", size: 20)
                .foregroundColor(V2Severity.high.tone)
            VStack(alignment: .leading, spacing: Spacing.spacing4) {
                Text(title)
                    .v2Label(V2Font.label1)
                    .foregroundColor(HFColor.textPrimary)
                Text(message)
                    .v2Text(V2Font.body1)
                    .foregroundColor(HFColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.spacing16)
        .background(V2Severity.high.tone.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(V2Severity.high.tone.opacity(0.24), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
