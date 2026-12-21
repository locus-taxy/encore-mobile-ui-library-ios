import SwiftUI

public struct EncoreIcon: View {
    var iconName: String
    var size: CGFloat

    public init(iconName: String, size: CGFloat) {
        self.iconName = iconName
        self.size = size
    }

    public var body: some View {
        Image.withName(iconName)
            .renderingMode(.template)
            .resizable()
            // Keep the asset's proportions inside the size×size box: a non-square glyph (the
            // keyboard is 20×14) was stretched to a square before.
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
    }
}

#Preview {
    EncoreIcon(iconName: "Schedule", size: 26)
}
