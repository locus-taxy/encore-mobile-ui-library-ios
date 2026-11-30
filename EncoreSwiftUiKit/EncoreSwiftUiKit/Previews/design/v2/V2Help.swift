import SwiftUI

// MARK: - Help while a trip is in transit
//
// Figma: `Incidents (trip in transit)` — Report Incident, SOS, Offline, Touchpoints, Placement of FAB.
//
//   Help FAB  → `Need help?` sheet → Report Incident  → checklist workflow → "Incident reported"
//                                  → SOS Emergency    → confirm dialog (swipe) → "SOS alert sent at …"
//                                                       offline: no dialog, a toast points at Contact us
//                                  → Contact us       → call support (the board draws no next frame)
//
// The FAB is one control on every in-transit surface (Home, Trip list, Trip, Stop, Task, Map, Profile,
// Scan). Surfaces don't decide whether it shows: the flow injects `v2Help` only while the trip is in
// transit (Placement of FAB 01 has no FAB before the trip starts), and the FAB reads it. A surface
// only says WHERE it sits — `.v2HelpFab()` on the region above its footer or tab bar.

// MARK: Environment

private struct V2HelpKey: EnvironmentKey { static let defaultValue: (() -> Void)? = nil }
private struct V2OfflineKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// Opens the `Need help?` sheet. `nil` ⇒ no Help FAB anywhere (trip not in transit).
    var v2Help: (() -> Void)? {
        get { self[V2HelpKey.self] }
        set { self[V2HelpKey.self] = newValue }
    }
    /// The device has no connection (Incidents → Offline).
    var v2Offline: Bool {
        get { self[V2OfflineKey.self] }
        set { self[V2OfflineKey.self] = newValue }
    }
}

// MARK: FAB

/// The Help pill on its own — for a surface that stacks it under its own FAB (Scan).
struct V2HelpFabButton: View {
    @Environment(\.v2Help) private var help

    var body: some View {
        if let help {
            V2Fab(label: "Help", icon: "LGppMaybe", role: .neutral, action: help)
        }
    }
}

extension View {
    /// Pins the Help FAB to the bottom-trailing corner of this region, 16 in from the edge and 12
    /// above whatever ends the region (footer, tab bar). It rides up out of a toast's way (Placement
    /// of FAB 02). `bottomInset` adds room when the region runs under the home indicator (Profile).
    func v2HelpFab(bottomInset: CGFloat = 0) -> some View {
        overlay(alignment: .bottomTrailing) {
            V2FabSlot { V2HelpFabButton() }
                .padding(.trailing, V2Space.pageMargin)
                .padding(.bottom, V2Space.contentToActions + bottomInset)
        }
    }
}

extension V2Layout {
    /// End-of-list room on a surface that may float the Help FAB, so the last card can scroll clear
    /// of it (Placement of FAB 04).
    static func listClearance(help: Bool) -> CGFloat { help ? fabClearance : footerClearance }
}

// MARK: Need help? sheet — frames Need help? (online + offline)

enum V2HelpOption: CaseIterable, Identifiable {
    case reportIncident, sos, contactUs

    var id: Self { self }

    var title: String {
        switch self {
        case .reportIncident: return "Report Incident"
        case .sos:            return "SOS Emergency"
        case .contactUs:      return "Contact us"
        }
    }

    var subtitle: String {
        switch self {
        case .reportIncident: return "Vehicle trouble, delays, or other help"
        case .sos:            return "We'll notify the dispatcher with your current location"
        case .contactUs:      return "Call our support team directly"
        }
    }

    var icon: String {
        switch self {
        case .reportIncident: return "LHelpOutline"
        case .sos:            return "LEmergencySiren"
        case .contactUs:      return "LCall"
        }
    }

    /// The SOS row is the only one in `error/main`; the rest are `action/active` chrome.
    var tint: Color { self == .sos ? Color.encore("Error/Main") : V2Token.actionActive }
    /// `Call` is a 20pt glyph centred in the 24 box; the others fill it.
    var iconSize: CGFloat { self == .contactUs ? V2Icon.action : V2Icon.field }
}

struct V2NeedHelpSheet: View {
    var onPick: (V2HelpOption) -> Void = { _ in }
    var onClose: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            HFSheetTitle(title: "Need help?", onClose: onClose)
            // Rows sit on the grey with a 1pt seam between them — the seam IS the divider.
            VStack(spacing: V2Space.sectionSeam) {
                ForEach(V2HelpOption.allCases) { option in
                    row(option)
                }
            }
            .padding(.top, V2Space.sectionSeam)
            .background(HFColor.screen)
            HFSheetBottomInset()
        }
        .background(HFColor.surface)
    }

    /// 16 · icon 24 · 12 · title label1 / subtitle body1 · 16, 12 top and bottom.
    private func row(_ option: V2HelpOption) -> some View {
        Button { onPick(option) } label: {
            HStack(alignment: .center, spacing: V2Space.cardInset) {
                EncoreIcon(iconName: option.icon, size: option.iconSize)
                    .foregroundColor(option.tint)
                    .frame(width: V2Icon.field, height: V2Icon.field)
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.title)
                        .v2Label(V2Font.label1)
                        .foregroundColor(HFColor.textPrimary)
                    Text(option.subtitle)
                        .v2Text(V2Font.body1)
                        .foregroundColor(HFColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, V2Space.pageMargin)
            .padding(.vertical, V2Space.cardInset)
            .background(HFColor.surface)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: SOS confirm dialog — frame SOS Popup

/// Centred dialog over the 50% backdrop. Sending an SOS is irreversible and alarming for the
/// dispatcher, so it is a SWIPE (the app's confirm gesture), never a tap.
struct V2SOSDialog: View {
    var onSend: () -> Void = {}
    var onCancel: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.spacing16) {
                // 52 × 36 pill — `error/_states/hover` (#B500000A, i.e. error at 4%) in Figma.
                EncoreIcon(iconName: "LEmergencySiren", size: V2Icon.field)
                    .foregroundColor(Color.encore("Error/Main"))
                    .frame(width: 52, height: 36)
                    .background(Capsule().fill(Color.encore("Error/Main").opacity(0.04)))
                VStack(alignment: .leading, spacing: Spacing.spacing4) {
                    Text("Send an SOS alert?")
                        .v2Label(V2Font.h5)
                        .foregroundColor(HFColor.textPrimary)
                    Text("Your dispatcher will be notified with your current location")
                        .v2Text(V2Font.body1)
                        .foregroundColor(HFColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(Spacing.spacing16)
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle().fill(HFColor.divider).frame(height: V2Space.hairline)

            // <DialogActions> 136: 16 · swipe 48 · 8 · Cancel 48 · 16.
            VStack(spacing: V2Space.cardGap) {
                V2SwipeCTA(label: "Send SOS alert", role: .danger, action: onSend)
                V2Button(label: "Cancel", role: .text, action: onCancel)
            }
            .padding(Spacing.spacing16)
        }
        .background(HFColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: V2Metrics.footerRadius))
        .padding(.horizontal, V2Space.pageMargin)
    }
}

/// Backdrop + centred card. Tapping the backdrop is Cancel.
struct V2DialogLayer<Content: View>: View {
    let isPresented: Bool
    var onDismiss: () -> Void = {}
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            if isPresented {
                Color.encore("Backdrop/Fill").opacity(0.5)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { onDismiss() }
                    .transition(.opacity)
                content
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(V2Motion.standard, value: isPresented)
    }
}

// MARK: Offline band — frame Offline / Feedback

/// The connectivity band: `warning/main` across the status bar and a 40pt strip under it. It sits
/// ABOVE the page, pushing the nav down, rather than over it (Incidents → Offline).
struct V2OfflineBand: View {
    var lastSynced: String = "16:35"

    var body: some View {
        HFBanner(role: .network,
                 title: "Offline · Last synced \(lastSynced)",
                 icon: "LAlertTri",
                 fill: HFColor.warning)
            .background(HFColor.warning.ignoresSafeArea(edges: .top))
    }
}

// MARK: Copy

enum V2HelpCopy {
    static let incidentReported = "Incident reported"
    static let sosOffline = "Connect to the internet to send SOS alert. Call directly using Contact us."

    /// "SOS alert sent at 09:30 AM" — stamped with the time it was sent.
    static func sosSent(at date: Date = Date()) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "hh:mm a"
        return "SOS alert sent at \(f.string(from: date))"
    }
}
