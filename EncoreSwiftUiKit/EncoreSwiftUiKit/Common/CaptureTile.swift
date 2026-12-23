import SwiftUI

/// Shared pieces of the photo and signature capture tiles (Figma Checklist Item:
/// empty 2161:348979 / 2161:349938, filled 2161:349939).
enum CaptureTile {
    static let size: CGFloat = 80
    static let cornerRadius: CGFloat = 8
}

/// Empty "Add" tile: 80×80, 8pt radius, Primary/Main @ 4% fill, 1pt Primary/Main @ 50%
/// inside border, with a 24pt icon above the label (both Primary/Main) centred in it.
struct CaptureAddTileLabel: View {
    let iconName: String
    let label: Text

    var body: some View {
        VStack(spacing: 0) {
            EncoreIcon(iconName: iconName, size: 24)
                .foregroundColor(Color.encore("Primary/Main"))
            label
                .typography(Typography.Button.medium)
                .foregroundColor(Color.encore("Primary/Main"))
        }
        .frame(width: CaptureTile.size, height: CaptureTile.size)
        .background(
            RoundedRectangle(cornerRadius: CaptureTile.cornerRadius)
                .fill(Color.encore("Primary/Main").opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: CaptureTile.cornerRadius)
                .strokeBorder(Color.encore("Primary/Main").opacity(0.5), lineWidth: 1)
        )
    }
}

/// Remove badge for a filled capture tile: a 20pt Action/Active circle with a 12pt white
/// close glyph. The visual stays 20pt; the tap target is 44pt around its centre.
struct RemoveCaptureBadge: View {
    static let diameter: CGFloat = 20

    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Color.encore("Action/Active"))
                EncoreIcon(iconName: "LClose", size: 12)
                    .foregroundColor(Color.encore("White/white"))
            }
            .frame(width: Self.diameter, height: Self.diameter)
            .expandedHitArea(visualSize: Self.diameter)
        }
        .buttonStyle(.plain)
        // The glyph is an asset image, so VoiceOver would otherwise read its name ("LClose").
        .accessibilityLabel(Text("Close", bundle: BundleToken.bundle))
    }
}

extension View {
    /// Overlays a `RemoveCaptureBadge` whose centre sits on this tile's top-trailing corner.
    func removeCaptureBadge(action: @escaping () -> Void) -> some View {
        overlay(alignment: .topTrailing) {
            RemoveCaptureBadge(action: action)
                // Aligned top-trailing, the centre is half a diameter inside the corner on
                // each axis; shift it out by that much so it lands on the corner.
                .offset(x: RemoveCaptureBadge.diameter / 2, y: -RemoveCaptureBadge.diameter / 2)
        }
    }
}
