import SwiftUI

// MARK: - DP-12078 · Trip list: what is being actioned now, then next, then completed
//
// The trip list mixes days (Today, Tomorrow). Completed trips sink, but only to the bottom of their
// OWN day — a finished trip never drops below tomorrow's work. Same behaviour as completed stops on
// the trip page (DP-9393), and the same card: a completed trip keeps its full card and green chip.
//
// Order inside a day (stable; ties keep planned start order):
//   group 0  being actioned now   — the IN_TRANSIT trip
//   group 1  to be actioned next  — every other open trip, by planned start
//   group 2  completed            — user-terminal trips, by planned start
//
// So three trips planned 1, 2, 3 read:  1 done → 2, 3, 1   2 done → 3, 1, 2   3 done → 1, 2, 3.
// The list always lands on Today; Tomorrow stays Tomorrow.
//
// Not here, on purpose:
//   • CLOSED (system terminal) leaves the list for trip history — the list never shows it.
//   • Search results are a flat list and do NOT sink.
//   • No strict-sequence gate: trips are always sequenced.
//   • Motion and the success moment when a trip completes are the next piece of work (DP-12076).
//
// Production mapping: this ordering is native host code (Android `TripListViewModel.sectionsFor()`,
// iOS `TripListViewModel` grouping/sort). Proposed wiring mirrors DP-9393's `stopSortGroup`: a
// `tripSortGroup` expression on the trip-cards action's `uiPresentation`, evaluated per trip, then a
// stable sort by (group, plannedStartTime). Absent or failing → group 0 for all → today's order.

enum V2TripDay: String, CaseIterable, Identifiable {
    case today = "Today", tomorrow = "Tomorrow"
    var id: String { rawValue }
}

/// One row on the trip list: the trip, the day it is planned for, and its planned start (minutes
/// after midnight) — the only inputs the order needs.
struct V2ListedTrip: Identifiable {
    var trip: V2Trip
    var day: V2TripDay
    var start: Int
    var id: Int { trip.seq }
}

enum V2TripListOrder {
    /// The sort group. This is the whole rule; everything else is a stable sort.
    static func group(_ t: V2Trip) -> Int {
        switch t.status {
        case .inTransit:       return 0      // being actioned now
        case .pendingDispatch: return 1      // to be actioned next
        case .completed:       return 2      // completed (user terminal) sinks within its day
        }
    }

    /// One day's trips in list order.
    static func sorted(_ rows: [V2ListedTrip]) -> [V2ListedTrip] {
        rows.enumerated()
            .sorted { (a: (offset: Int, element: V2ListedTrip), b: (offset: Int, element: V2ListedTrip)) -> Bool in
                let ga = group(a.element.trip), gb = group(b.element.trip)
                if ga != gb { return ga < gb }
                if a.element.start != b.element.start { return a.element.start < b.element.start }
                return a.offset < b.offset
            }
            .map(\.element)
    }

    /// The trip that gets the raised card: the one being actioned now, otherwise the next one to
    /// action, across all days. None once everything is completed.
    static func dueNext(_ rows: [V2ListedTrip]) -> Int? {
        let byDay = V2TripDay.allCases.flatMap { d in sorted(rows.filter { $0.day == d }) }
        return byDay.first { $0.trip.status == .inTransit }?.id
            ?? byDay.first { $0.trip.status == .pendingDispatch }?.id
    }
}

// MARK: - Page

struct V2TripListBoard: View {
    @Binding var rows: [V2ListedTrip]
    var shiftSubtitle: String? = nil
    /// Prototype only: tapping the raised card moves that trip one step (start → complete), so the
    /// review can watch the order settle. The real tap opens the trip.
    var advancesOnTap: Bool = false
    var onOpenTrip: () -> Void = {}
    var onAvatar: () -> Void = {}
    var onTab: (V2AppTab) -> Void = { _ in }

    @State private var tab = V2TripDay.today.rawValue

    private func rows(_ day: V2TripDay) -> [V2ListedTrip] {
        V2TripListOrder.sorted(rows.filter { $0.day == day })
    }

    var body: some View {
        let next = V2TripListOrder.dueNext(rows)
        VStack(spacing: 0) {
            V2AppBar(title: "Delivery", subtitle: shiftSubtitle, onAvatar: onAvatar)
            V2Tabs(tabs: V2TripDay.allCases.map { V2Tab(id: $0.rawValue, label: $0.rawValue,
                                                         count: rows($0).count) },
                   selection: $tab)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(V2TripDay.allCases) { day in
                            let list = rows(day)
                            if !list.isEmpty || day == .today {
                                V2SectionHeader(text: "\(day.rawValue) (\(list.count))")
                                    .id(day.rawValue)
                                VStack(spacing: V2Space.cardGap) {
                                    ForEach(list) { row in
                                        V2TripCard(trip: row.trip, raised: row.id == next) { tap(row) }
                                            // Figma 15455:527305 is 336 wide in a 328 column: it
                                            // bleeds 4pt each side so its 16 inset lines up with
                                            // the flat cards' 12.
                                            .padding(.horizontal, row.id == next ? -4 : 0)
                                    }
                                }
                                .padding(.horizontal, V2Space.pageMargin)
                                .padding(.top, V2Space.sectionToCard)
                                .padding(.bottom, V2Space.cardGap)
                            }
                        }
                    }
                    .padding(.bottom, Spacing.spacing16)
                }
                .onChange(of: tab) { t in V2Motion.tx { proxy.scrollTo(t, anchor: .top) } }
            }
            .frame(maxHeight: .infinity)
            .background(HFColor.screen)
            HFToastAnchor(height: 0)
            V2TabBar(active: .delivery, onSelect: onTab)
        }
    }

    private func tap(_ row: V2ListedTrip) {
        guard advancesOnTap, row.id == V2TripListOrder.dueNext(rows),
              let i = rows.firstIndex(where: { $0.id == row.id }) else { return onOpenTrip() }
        withAnimation(V2Motion.reflow) {
            switch rows[i].trip.status {
            case .pendingDispatch: rows[i].trip.status = .inTransit
            case .inTransit:       rows[i].trip = V2TripListSamples.finished(rows[i].trip)
            case .completed:       break
            }
        }
    }
}

// MARK: - Due-next treatment
//
// Prominence comes from the card itself (`V2CardChrome.raised`, Figma node 15455:527305):
//   flat   328 wide · 12 inset · 0.5 `divider` #C2C2C2 stroke · no shadow
//   raised 336 wide (−4 each side) · 16 inset · 2pt `action/active` #666666 stroke · `elevation/5`
// Same 12 radius, same 8 gap to the next card, same content.

// MARK: - Samples

enum V2TripListSamples {
    /// Three trips today (09:00, 13:00, 17:00) and one tomorrow, in the state named by `key`.
    static func rows(_ key: String) -> [V2ListedTrip] {
        var today: [V2ListedTrip] = [
            listed(1, .today, "09:00 AM - 12:00 PM", "~37 km", 9 * 60),
            listed(2, .today, "01:00 PM - 04:00 PM", "~11 km", 13 * 60),
            listed(3, .today, "05:00 PM - 08:00 PM", "~24 km", 17 * 60),
        ]
        let tomorrow = [listed(4, .tomorrow, "08:00 AM - 02:00 PM", "~17 km", 8 * 60)]

        func set(_ seq: Int, _ s: V2TripStatus) {
            guard let i = today.firstIndex(where: { $0.trip.seq == seq }) else { return }
            today[i].trip = s == .completed ? finished(today[i].trip) : {
                var t = today[i].trip; t.status = s
                if s == .inTransit { t.stops[0].status = .completed }   // under way: 1 stop done
                return t
            }()
        }

        switch key {
        case "triplist-start":                       // 1 in transit → 1, 2, 3
            set(1, .inTransit)
        case "triplist-one-done":                    // 1 done, 2 not started → 2, 3, 1
            set(1, .completed)
        case "triplist-two-active":                  // 1 done, 2 in transit → 2, 3, 1
            set(1, .completed); set(2, .inTransit)
        case "triplist-two-done":                    // 1, 2 done → 3, 1, 2
            set(1, .completed); set(2, .completed)
        case "triplist-all-done":                    // all done → 1, 2, 3; still on Today
            set(1, .completed); set(2, .completed); set(3, .completed)
        case "triplist-late-start":                  // 13:00 started before 09:00 → 2, 1, 3
            set(2, .inTransit)
        default:                                     // nothing started → 1, 2, 3
            break
        }
        return today + tomorrow
    }

    static func finished(_ t: V2Trip) -> V2Trip {
        var t = t
        t.status = .completed
        for i in t.stops.indices { t.stops[i].status = .completed }
        return t
    }

    private static func listed(_ seq: Int, _ day: V2TripDay, _ window: String, _ distance: String,
                               _ start: Int) -> V2ListedTrip {
        var t = V2Seed.trip()
        t.seq = seq; t.window = window; t.distance = distance; t.status = .pendingDispatch
        return V2ListedTrip(trip: t, day: day, start: start)
    }

    static let states: [(key: String, title: String)] = [
        ("triplist-plan", "Nothing started yet"),
        ("triplist-start", "Trip 1 in transit"),
        ("triplist-one-done", "Trip 1 done → sinks"),
        ("triplist-two-active", "Trip 2 in transit"),
        ("triplist-two-done", "Trips 1 and 2 done"),
        ("triplist-all-done", "All of today done"),
        ("triplist-late-start", "Later trip started first"),
        ("triplist-live", "Tap the raised card to play it"),
    ]
}
