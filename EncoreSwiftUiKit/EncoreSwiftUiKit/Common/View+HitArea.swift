import SwiftUI

extension View {
    /// Grows the tap target of a small glyph to `minSide` × `minSide` around its centre
    /// without changing layout or visuals: the view is padded out to the hit size, made
    /// hit-testable edge to edge, then pulled back to `visualSize` with negative padding.
    /// Apply to a view that is exactly `visualSize` square (a button label, typically).
    func expandedHitArea(visualSize: CGFloat, minSide: CGFloat = 44) -> some View {
        frame(width: minSide, height: minSide)
            .contentShape(Rectangle())
            .padding(-max(0, minSide - visualSize) / 2)
    }
}
