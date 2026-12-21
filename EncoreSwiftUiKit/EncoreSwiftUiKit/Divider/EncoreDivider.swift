import SwiftUI

/// The one Encore divider: a 1pt seam in the page background (#F5F5F5) between white rows, as if the
/// rows sat 1pt apart. Use it instead of `Divider()`, which draws the system separator grey.
public struct EncoreDivider: View {
    public init() {}

    public var body: some View {
        Rectangle()
            .fill(Color.encore("Background/ColumnHeading"))
            .frame(height: 1)
    }
}

#Preview("EncoreDivider and elevation") {
    VStack(spacing: 24) {
        VStack(spacing: 0) {
            ForEach(["Shift details", "Trip history", "Settings"], id: \.self) { label in
                if label != "Shift details" { EncoreDivider() }
                Text(label)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
            }
        }
        .background(Color.encore("Background/Default"))

        Color.encore("Background/Default")
            .frame(height: 64)
            .encoreElevation(.e1)

        Color.encore("Background/Default")
            .frame(width: 188, height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .encoreElevation(.e2)
    }
    .padding(16)
    .background(Color.encore("Background/ColumnHeading"))
}
