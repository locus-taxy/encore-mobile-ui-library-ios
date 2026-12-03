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
//          nobody erred), Got it. Then the card stays in its place in a pending state — amber "Wait for
//          further instructions", not tappable — so a mis-tapped Got it still leaves the wait visible; the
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

    // Copy is the default; every line below is client-configurable.
    // The vehicle ID: not yet confirmed that execution sends it. Each line that names it takes an
    // optional and reads without it when nil. Wrapped in <> on screen to mark it as unconfirmed.

    static let title = "Vehicle inspection"
    static let dialogTitle = "Inspect the vehicle"
    /// Card line (its title is the noun "Vehicle inspection", so the verb lives here).
    static func message(_ vehicle: String?) -> String {
        vehicle.map { "Inspect vehicle <\($0)> to start working" } ?? "Inspect the vehicle to start working"
    }
    /// Dialog line: the title already says "Inspect", so the line adds what's at stake.
    static func dialogMessage(_ vehicle: String?) -> String {
        vehicle.map { "Vehicle <\($0)> must pass before you can start working" } ?? "The vehicle must pass before you can start working"
    }
    static let resumeMessage = "Answer the remaining items to start working"
    static let laterLabel = "Not now"
    /// Under the locked Start on the trip page — the twin of the end-of-day clock-out reason.
    static let startReason = "Inspect the vehicle to start working"
    /// Fail alert: same voice as the waiting card it hands over to.
    static let failedTitle = "Vehicle inspection failed"
    static func failedMessage(_ vehicle: String?) -> String {
        "\(waitingMessage(vehicle)). Wait for further instructions."
    }
    static let failedReason = "On hold until the vehicle is fixed or changed"
    static let gotIt = "Got it"
    /// The card after a fail, until the vehicle is fixed or changed — the lasting place for the wait.
    /// Header, subtext, status label (agreed 2026-12-03).
    static func waitingMessage(_ vehicle: String?) -> String {
        vehicle.map { "The issue with your vehicle <\($0)> has been reported to the SFO team" }
            ?? "The issue with your vehicle has been reported to the SFO team"
    }
    static let waitingStatus = "Wait for further instructions"
    static let waitingTitle = "Vehicle inspection failed"
    static let passed = "Vehicle passed inspection"
    static let changedTitle = "Inspect the new vehicle"
    static func changedMessage(_ vehicle: String?) -> String {
        vehicle.map { "Vehicle changed to <\($0)>" } ?? "Your vehicle has been changed"
    }

    /// Any "No" fails the vehicle. In production the server decides; the app shows what it gets back.
    static func passes(_ model: V2ChecklistModel) -> Bool {
        !model.items.contains { $0.value == .choice(1) }
    }

    static func waiting(vehicle: String) -> V2NudgeItem {
        V2NudgeItem(id: "inspection", title: waitingTitle,
                    message: waitingMessage(vehicle),
                    action: "", onTap: {}, pending: waitingStatus)
    }

    static func nudge(vehicle: String, started: Bool, onTap: @escaping () -> Void) -> V2NudgeItem {
        V2NudgeItem(id: "inspection", title: title,
                    message: started ? resumeMessage : message(vehicle),
                    action: started ? "Continue inspection" : "Start inspection",
                    onTap: onTap)
    }
}
