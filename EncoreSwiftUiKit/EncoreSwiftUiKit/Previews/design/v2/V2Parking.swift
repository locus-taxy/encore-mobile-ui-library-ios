import SwiftUI

// MARK: - DP-11663 Navigate: parking point or home address
//
// A stop can carry a parking point (DP-11218: the stop sits at parking, its tasks stay at the
// rooftop). Tapping Navigate then depends on the client setting:
//   • choose      → a drop-down (MenuList, Figma 5429:41939) offers both points; the pick opens maps.
//   • fixed       → no drop-down, straight to the point the system prefers.
//   • off / no parking point → straight to the home address, as today.
// The rider never stores a preference; the drop-down shows on every tap.
//
// Three drop-down variants are explored (POC_NAV_MENU=a|b|c, or the Prototype panel):
//   A  label only — the MenuList as drawn.
//   B  label + where it is (street) on a caption line.
//   C  B plus a leading glyph and, for parking, the walk to the door.

struct V2ParkingPoint {
    /// Place name / street from the parking lookup. Can be missing: the row then reads
    /// "Parking" + "220 m from the door" (Himadri, DP-11663, 16 Dec).
    var name: String?
    /// Straight-line distance from parking to the door, not a walking route.
    var metersFromDoor: Int

    var distanceLine: String { "\(metersFromDoor) m from the door" }
}

enum V2NavTarget { case parking, home }

/// Client setting (DP-11232): driver chooses (default), always parking, always home address.
/// There is no off; fixed modes go to the point the setting names.
enum V2NavMode: String, CaseIterable {
    case choose, fixedParking, fixedHome
}

enum V2NavMenuStyle: String, CaseIterable {
    /// `sheet` (default): bottom sheet, the "Facing issues?" pattern (Figma 4421:235264). Long or
    /// titled addresses fit, and it matches the two-numbers call sheet (Santhosh, 16 Dec).
    case sheet, a, b, c

    var width: CGFloat {
        switch self {
        case .sheet, .a: return 160
        case .b: return 248
        case .c: return 280
        }
    }
}

/// Client setting + labels. Labels are per-client parameters; these are the defaults.
final class V2NavConfig: ObservableObject {
    static let shared = V2NavConfig()

    @Published var mode: V2NavMode
    @Published var style: V2NavMenuStyle
    /// Anchor key of the control whose drop-down is open — that control shows held.
    @Published var openKey: String? = nil
    /// The point the driver navigated to, saved against the stop (DP-11232). A record for the
    /// platform, not a preselect: the drop-down still opens on every tap.
    @Published var savedPick: [Int: V2NavTarget] = [:]
    /// Defaults. Clients rename them; a renamed label is shown exactly as the client wrote it.
    static let defaultParkingLabel = "Parking"
    /// Neutral on purpose: "Home address" read wrong at partner, hub and pickup stops.
    static let defaultHomeLabel = "Stop address"
    var parkingLabel = V2NavConfig.defaultParkingLabel
    var homeLabel = V2NavConfig.defaultHomeLabel
    var mapsApp = "Google Maps"

    private init() {
        let env = ProcessInfo.processInfo.environment
        mode = V2NavMode(rawValue: env["POC_NAV_MODE"] ?? "") ?? .choose
        style = V2NavMenuStyle(rawValue: env["POC_NAV_MENU"] ?? "") ?? .sheet
    }

    func label(_ t: V2NavTarget) -> String { t == .parking ? parkingLabel : homeLabel }

    /// nil → offer the choice. Otherwise Navigate goes straight to the returned point.
    func directTarget(for stop: V2Stop) -> V2NavTarget? {
        guard stop.parking != nil else { return .home }
        switch mode {
        case .choose:       return nil
        case .fixedParking: return .parking
        case .fixedHome:    return .home
        }
    }

    /// Default labels read as part of the sentence ("stop address"); a client's own label keeps
    /// its casing ("Main Gate"), since lowercasing a proper name would break it.
    private func toastName(_ t: V2NavTarget) -> String {
        let l = label(t)
        let isDefault = l == (t == .parking ? Self.defaultParkingLabel : Self.defaultHomeLabel)
        return isDefault ? l.lowercased() : l
    }

    /// Several customers at one parking stop: the toast names the customer picked.
    func toast(for t: V2NavTarget, customer: String?) -> String {
        if t == .home, let customer { return "Navigating to \(customer)" }
        return toast(for: t)
    }

    func toast(for t: V2NavTarget) -> String {
        "Navigating to \(toastName(t))"
    }
}

extension V2Stop {
    /// The address without city and PIN — enough to tell two nearby points apart.
    var shortAddress: String {
        let parts = address.components(separatedBy: ", ")
        return parts.count > 2 ? parts.dropLast(2).joined(separator: ", ") : address
    }
}

// MARK: Menu

struct V2NavMenu: View {
    let stop: V2Stop
    let style: V2NavMenuStyle
    let config: V2NavConfig
    let onPick: (V2NavTarget) -> Void

    var body: some View {
        switch style {
        case .sheet:
            EmptyView()
        case .a:
            V2PopoverMenu(items: [
                V2MenuItem(id: "home", title: config.homeLabel) { onPick(.home) },
                V2MenuItem(id: "parking", title: config.parkingLabel) { onPick(.parking) },
            ], width: style.width)
        case .b:
            V2PopoverMenu(items: [
                V2MenuItem(id: "home", title: config.homeLabel,
                           caption: stop.shortAddress) { onPick(.home) },
                V2MenuItem(id: "parking", title: config.parkingLabel,
                           caption: stop.parking?.name ?? stop.parking?.distanceLine) { onPick(.parking) },
            ], width: style.width)
        case .c:
            VStack(alignment: .leading, spacing: 0) {
                // Home address is the default point, so it leads; parking is the secondary option.
                row(icon: "LHomeOutlined", title: config.homeLabel,
                    caption: stop.shortAddress, meta: nil) { onPick(.home) }
                row(icon: "LOrchestratorParked", title: config.parkingLabel,
                    caption: stop.parking?.name,
                    meta: stop.parking?.distanceLine) { onPick(.parking) }
            }
            .padding(.vertical, Spacing.spacing4)
            .frame(width: style.width)
            .background(RoundedRectangle(cornerRadius: 12).fill(HFColor.surface))
            .shadow(color: Color(.sRGB, red: 17/255, green: 19/255, blue: 24/255, opacity: 0.16), radius: 2)
        }
    }

    private func row(icon: String, title: String, caption: String?, meta: String?,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: Spacing.spacing12) {
                EncoreIcon(iconName: icon, size: 20)
                    .foregroundColor(HFColor.primary)
                    .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title)
                        .v2Label(V2Font.menuItem)
                        .foregroundColor(HFColor.textPrimary)
                    if let caption {
                        Text(caption)
                            .v2Text(V2Font.body2)
                            .foregroundColor(HFColor.textSecondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let meta {
                        Text(meta)
                            .v2Label(V2Font.body2)
                            .foregroundColor(HFColor.primary)
                    }
                }
            }
            .padding(.horizontal, Spacing.spacing16)
            .padding(.vertical, Spacing.spacing12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: Anchoring
//
// Global frames rather than an anchor preference: the trip page and the stop sheet don't share a
// preference path with the flow root, so each Navigate control records where it is on screen.

final class V2NavAnchors {
    static let shared = V2NavAnchors()
    var frames: [String: CGRect] = [:]
}

extension View {
    @ViewBuilder func v2NavAnchor(_ key: String?) -> some View {
        if let key {
            background(GeometryReader { g in
                Color.clear
                    .onAppear { V2NavAnchors.shared.frames[key] = g.frame(in: .global) }
                    .onChange(of: g.frame(in: .global)) { V2NavAnchors.shared.frames[key] = $0 }
            })
        } else {
            self
        }
    }
}

enum V2NavAnchor {
    static func card(_ stopId: Int) -> String { "nav-card-\(stopId)" }
    static func header(_ stopId: Int) -> String { "nav-header-\(stopId)" }
}

struct V2NavMenuOpen: Equatable {
    var key: String
    var stopId: Int
}

/// Draws the open drop-down over everything, hanging off the control that opened it. Right-aligned
/// when the control sits in the right half (the card's disc), left-aligned otherwise (the header
/// pill). Flips above the control when there is no room below.
struct V2NavMenuHost: ViewModifier {
    let open: V2NavMenuOpen?
    let stop: V2Stop?
    @ObservedObject var config: V2NavConfig
    let onPick: (V2Stop, V2NavTarget) -> Void
    let onDismiss: () -> Void

    func body(content: Content) -> some View {
        content.overlay(
            GeometryReader { geo in
                if config.style != .sheet, let open, let stop, let g = V2NavAnchors.shared.frames[open.key] {
                    let o = geo.frame(in: .global).origin
                    let r = g.offsetBy(dx: -o.x, dy: -o.y)
                    let w = config.style.width
                    let h: CGFloat = config.style == .a ? 104 : (config.style == .b ? 160 : 196)
                    let x = r.midX > geo.size.width / 2 ? r.maxX - w : r.minX
                    let below = r.maxY + Spacing.spacing4
                    let y = below + h > geo.size.height - 24 ? r.minY - Spacing.spacing4 - h : below
                    ZStack(alignment: .topLeading) {
                        Color.clear.contentShape(Rectangle()).onTapGesture(perform: onDismiss)
                        V2NavMenu(stop: stop, style: config.style, config: config) { onPick(stop, $0) }
                            .fixedSize(horizontal: false, vertical: true)
                            .offset(x: x, y: y)
                            .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .top)))
                    }
                }
            }
            .ignoresSafeArea()
        )
    }
}

// MARK: Held state

/// How a Navigate control looks while its drop-down is open. Explored: POC_NAV_HELD=
///   tint   — the resting fill one step deeper (pill 8% → 16% primary; disc grey → 12% primary)
///   ring   — resting fill, plus a 1.5 pt primary outline
///   invert — solid primary, white icon/label
///   none   — no held state; the drop-down alone shows what's open
enum V2NavHeld: String {
    case tint, ring, invert, none
    static var style: V2NavHeld = V2NavHeld(rawValue: ProcessInfo.processInfo.environment["POC_NAV_HELD"] ?? "") ?? .ring

    static func pillFill(_ base: Color, held: Bool) -> Color {
        guard held else { return base.opacity(0.08) }
        switch style {
        case .tint:   return base.opacity(0.16)
        case .invert: return base
        default:      return base.opacity(0.08)
        }
    }
    static func discFill(held: Bool) -> Color {
        guard held else { return HFColor.screen }
        switch style {
        case .tint:   return HFColor.primary.opacity(0.12)
        case .invert: return HFColor.primary
        default:      return HFColor.screen
        }
    }
    static func content(_ base: Color, held: Bool) -> Color {
        held && style == .invert ? HFColor.onPrimary : base
    }
    static func ring(held: Bool) -> CGFloat { held && style == .ring ? 1.5 : 0 }
}

/// Hands its content `held = true` while the drop-down this control opened is showing.
struct V2NavHeldReader<Content: View>: View {
    let key: String?
    @ObservedObject private var config = V2NavConfig.shared
    @ViewBuilder let content: (Bool) -> Content

    init(key: String?, @ViewBuilder content: @escaping (Bool) -> Content) {
        self.key = key
        self.content = content
    }

    var body: some View { content(key != nil && config.openKey == key) }
}

// MARK: Bottom sheet — "Facing issues?" pattern (Figma 4421:235264)

/// Title = the CTA that opened it. Rows: label1 title over body1 lines, chevron in a 48 target,
/// hairline between. Home address first (default, primary), parking second.
struct V2NavSheet: View {
    let stop: V2Stop
    let config: V2NavConfig
    var onClose: () -> Void = {}
    /// Target, plus the customer's name when the stop serves several customers.
    let onPick: (V2NavTarget, String?) -> Void

    /// Product case, not only IKEA's: a stop can carry several customers (other clients plan 1:n;
    /// IKEA plans one customer per stop, which shows the single "Stop address" row). Each
    /// customer's address gets its own row, named by the customer; parking shows once, last.
    private var customers: [(name: String, address: String)] {
        var out: [(name: String, address: String)] = []
        for t in stop.tasks {
            guard let name = t.contactName, !out.contains(where: { $0.name == name }) else { continue }
            out.append((name, [t.contactSub, stop.address].compactMap { $0 }.joined(separator: ", ")))
        }
        return out
    }

    var body: some View {
        VStack(spacing: 0) {
            HFSheetTitle(title: "Navigate to stop", onClose: onClose)
            HFSeam()
            if stop.parking != nil, customers.count > 1 {
                ForEach(customers, id: \.name) { c in
                    row(icon: "LHomeOutlined", title: c.name, lines: [c.address], accent: nil) { onPick(.home, c.name) }
                    HFSeam()
                }
            } else {
                row(icon: "LHomeOutlined", title: config.homeLabel, lines: [stop.address], accent: nil) { onPick(.home, nil) }
                HFSeam()
            }
            row(icon: "LOrchestratorParked", title: config.parkingLabel,
                lines: stop.parking?.name.map { [$0] } ?? [],
                accent: stop.parking?.distanceLine) { onPick(.parking, nil) }
            HFSheetBottomInset()
        }
        .background(HFColor.surface)
    }

    /// Leading glyph is stroked: the row is tappable.
    private func row(icon: String, title: String, lines: [String], accent: String?,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: Spacing.spacing16) {
                EncoreIcon(iconName: icon, size: 24)
                    .foregroundColor(HFColor.primary)
                    .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: Spacing.spacing2) {
                    Text(title)
                        .v2Label(V2Font.label1)
                        .foregroundColor(HFColor.textPrimary)
                    ForEach(lines, id: \.self) { line in
                        Text(line)
                            .v2Text(V2Font.body1)
                            .foregroundColor(HFColor.textSecondary)
                            .multilineTextAlignment(.leading)
                    }
                    if let accent {
                        Text(accent)
                            .v2Text(V2Font.body1)
                            .foregroundColor(HFColor.primary)
                    }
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
