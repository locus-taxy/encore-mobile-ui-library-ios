import SwiftUI

/// The scrim behind bottom sheets and dialogs (Figma `Backdrop`, #00000080).
public enum EncoreBackdrop {
    public static let opacity: Double = 0.5

    public static var scrim: Color {
        Color.encore("Backdrop/Fill").opacity(opacity)
    }
}
