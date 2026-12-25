import SwiftUI

func fabBackgroundColor(_ color: FABColor) -> Color {
    switch color {
    case .primary: return Color.encore("Primary/Fill")
    case .secondary: return Color.encore("Secondary/Main")
    case .default: return Color.encore("Grey/300")
    }
}

func fabContentColor(_ color: FABColor) -> Color {
    switch color {
    case .primary: return Color.encore("Primary/OnFill")
    case .secondary: return Color.encore("Secondary/ContrastText")
    case .default: return Color.encore("Text/Primary")
    }
}
