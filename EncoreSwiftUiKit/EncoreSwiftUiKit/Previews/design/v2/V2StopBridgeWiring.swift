// DP-12076 — Stop bridge wiring: builds a `V2BridgeModel` from the engine for a stop that has just
// finished (or been deferred). The view is in V2StopBridge.swift; the flow hosts it in V2Flow.swift.
//
// The engine carries no timestamps, so the minutes and the STOP id are stable fakes. The real app reads
// them from the stop (actualArrivalTime → completedAt).

import SwiftUI

/// Prototype-only overrides for the cases the seeded plan can't produce on its own.
struct V2BridgeDemoOverrides {
    /// SOFT/FLEXIBLE sequencing or an earlier deferred stop is due: no auto-move.
    var noAutoMove = false
    /// The plan has no break stop; pretend the next stop is a scheduled break.
    var nextIsBreak = false
}

extension V2BridgeModel {
    /// The bridge for `stopId`, or nil if the stop is unknown or not finished.
    /// - unreachable: the stop failed through Report stop failure (no task attempted).
    /// - deferred: the stop was just deferred (it is PENDING again, re-queued later).
    static func make(engine: V2Engine, stopId: Int,
                     unreachable: Bool = false, deferred: Bool = false,
                     demo: V2BridgeDemoOverrides = V2BridgeDemoOverrides()) -> V2BridgeModel? {
        let trip = engine.trip
        guard let stop = engine.stop(stopId) else { return nil }

        let outcome: V2BridgeOutcome
        if deferred {
            outcome = .deferred
        } else {
            switch stop.status {
            case .completed: outcome = .completed
            case .partial:   outcome = .partial
            case .failed:
                let attempted = stop.tasks.contains { $0.status.isFailure }
                outcome = (unreachable || !attempted) ? .failedUnreachable : .failedTasks
            default:
                return nil
            }
        }

        // Counts and copy.
        let n = stop.tasks.count
        let done = stop.tasks.filter { $0.status.isSuccess }.count
        let minutes = 8 + (stop.id % 9)
        // Pickups only → "picked up". A hub that takes orders back (handbacks, return deliveries) →
        // "dropped off". Everything else is a customer / partner delivery.
        let pickups = !stop.tasks.isEmpty && stop.tasks.allSatisfy { $0.kind == .pickup }
        let atHub = stop.kind == .hub || stop.kind == .handback || stop.isReturnLeg
        let verb: String
        if pickups { verb = "picked up" }
        else if atHub { verb = "dropped off" }
        else { verb = "delivered" }
        let orders = n == 1 ? "order" : "orders"
        let line: String
        switch outcome {
        case .completed:
            line = "You \(verb) \(n) \(orders) in \(minutes) minutes."
        case .partial:
            line = "You \(verb) \(done) of \(n) \(orders) in \(minutes) minutes."
        case .failedTasks:
            line = n == 1 ? "The order couldn't be \(verb)." : "None of the \(n) orders could be \(verb)."
        case .failedUnreachable:
            line = "You reported that the address couldn't be reached."
        case .deferred:
            // No stop numbers: drivers only see stop IDs, so the line stays generic.
            line = "You'll come back to it later in this trip."
        }

        // What comes next: the first open stop after resequencing, never the one just finished.
        let open = trip.stops.filter { !$0.status.isTerminal && $0.id != stopId }
        let next: V2BridgeNext
        if demo.noAutoMove, !open.isEmpty {
            next = .noAutoMove
        } else if demo.nextIsBreak {
            next = .breakStop(window: "12:30 PM - 01:00 PM")
        } else if let first = open.first {
            next = .stop(first)
        } else {
            next = .lastStop
        }

        // The primary is always timed: whatever comes next, the rider goes there.
        return V2BridgeModel(outcome: outcome,
                             stopKind: stop.kind,
                             stopId: "STOP-1234324234\(stop.id)",
                             outcomeLine: line,
                             next: next,
                             autoAdvance: demoTimerSeconds)
    }
}

/// 3 s. Demo only: `SIMCTL_CHILD_POC_BRIDGE_TIMER_S` stretches it (screen captures of the paused fill).
private var demoTimerSeconds: Double {
    Double(ProcessInfo.processInfo.environment["POC_BRIDGE_TIMER_S"] ?? "").map { max(1, $0) } ?? 3.0
}

extension V2ChecklistModel {
    /// Demo only (`sb-flow`): every mandatory item already answered, so the swipe is live on open.
    func demoFilled(_ on: Bool) -> V2ChecklistModel {
        guard on else { return self }
        var m = self
        for i in m.items.indices where m.items[i].mandatory {
            switch m.items[i].field {
            case .signature:        m.items[i].value = .signed
            case .otp(let digits):  m.items[i].value = .otp(String("4821".prefix(digits)))
            case .photo:            m.items[i].value = .photo(1)
            case .choice:           m.items[i].value = .choice(0)
            case .rating:           m.items[i].value = .rating(5)
            }
        }
        return m
    }
}
