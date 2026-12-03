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
//   Fail → told once, on the spot: a result dialog in the warning tone (amber — the inspection worked,
//          nobody erred), Got it. Then the card stays in its place in a pending state — "Waiting for a
//          vehicle", not tappable — so a mis-tapped Got it still leaves the wait visible; the
//          trip keeps its Pending dispatch chip (the platform sends no "on hold" status) and its Start
//          stays locked with the on-hold reason. SFO is alerted by the server, not the app.
//   Vehicle fixed or changed → the same centre nudge again, naming the new vehicle ("Inspect the new
//          vehicle"). Not now → the card. Repeats until a pass.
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
    /// The result dialog after a failed submit, until Got it.
    var failNotice = false
    /// The dispatcher swapped the vehicle after a fail: the nudge says so.
    var changed = false

    var started: Bool { draft?.items.contains { $0.isDone } == true }
    var actionLabel: String { started ? "Continue inspection" : "Start inspection" }

    static let title = "Vehicle inspection"
    static let dialogTitle = "Inspect the vehicle"
    static func message(_ vehicle: String) -> String { "Inspect \(vehicle) before loading" }
    static let resumeMessage = "Answer the remaining items to start loading"
    static let laterLabel = "Not now"
    /// Under the locked Start on the trip page — the twin of the end-of-day clock-out reason.
    static let startReason = "Inspect the vehicle to load this trip"
    static func failedTitle(_ vehicle: String) -> String { "\(vehicle) failed inspection" }
    static let failedMessage = "The SFO team has been told and will fix or change the vehicle"
    static let failedReason = "On hold until the vehicle is fixed or changed"
    static let gotIt = "Got it"
    /// The card after a fail, until the vehicle is fixed or changed — the lasting place for the wait.
    /// Header, subtext, status label (agreed layout). Copy option B swaps "SFO team" for "hub team" —
    /// pending Himadri on whether drivers know SFO.
    static func waitingMessage(_ vehicle: String) -> String { "\(vehicle) failed and the SFO team will fix or change it" }
    static func waitingMessagePlain(_ vehicle: String) -> String { "\(vehicle) failed and the hub team will fix or replace it" }
    static let waitingStatus = "Waiting for a vehicle"
    static let waitingTitle = "Vehicle inspection failed"
    static let passed = "Vehicle passed inspection"
    static let changedTitle = "Inspect the new vehicle"
    static func changedMessage(_ vehicle: String) -> String { "Vehicle changed to \(vehicle), inspect it before loading" }

    /// Any "No" fails the vehicle. In production the server decides; the app shows what it gets back.
    static func passes(_ model: V2ChecklistModel) -> Bool {
        !model.items.contains { $0.value == .choice(1) }
    }

    static func waiting(vehicle: String, plain: Bool = false) -> V2NudgeItem {
        V2NudgeItem(id: "inspection", title: waitingTitle,
                    message: plain ? waitingMessagePlain(vehicle) : waitingMessage(vehicle),
                    action: "", onTap: {}, pending: waitingStatus)
    }

    static func nudge(vehicle: String, started: Bool, onTap: @escaping () -> Void) -> V2NudgeItem {
        V2NudgeItem(id: "inspection", title: title,
                    message: started ? resumeMessage : message(vehicle),
                    action: started ? "Continue inspection" : "Start inspection",
                    onTap: onTap)
    }
}
