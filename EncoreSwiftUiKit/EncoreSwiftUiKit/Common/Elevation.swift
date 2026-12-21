import SwiftUI

/// Encore drop shadows (Figma `elevation/E1`, `elevation/E2`), in `Elevation/Shadow` (#111318 at 16%).
///
/// - `e1`: tab bar, footers and bottom action bars.
/// - `e2`: menus and other surfaces that float over content.
public enum EncoreElevation {
    case e1
    case e2

    /// Figma's blur. SwiftUI's shadow radius is half of it.
    public var blur: CGFloat {
        switch self {
        case .e1: return 4
        case .e2: return 8
        }
    }

    public var offsetY: CGFloat {
        switch self {
        case .e1: return 0
        case .e2: return 4
        }
    }
}

public extension View {
    /// Draws the Encore E1 or E2 drop shadow behind the view.
    func encoreElevation(_ level: EncoreElevation) -> some View {
        shadow(color: Color.encore("Elevation/Shadow"), radius: level.blur / 2, x: 0, y: level.offsetY)
    }
}
