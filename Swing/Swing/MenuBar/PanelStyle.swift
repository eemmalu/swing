import SwiftUI

enum PanelColor {
    static let background = Color(hex: "#F6F1E6")
    static let border = Color(hex: "#E4DBCA")
    static let text = Color(hex: "#26211C")
    static let icon = Color(hex: "#6E655C")
    static let mutedTimer = Color(hex: "#9C9184")
    static let accent = Color(hex: "#6E7A36")
    static let onAccent = Color(hex: "#F5F2E6")
    static let secondaryFill = Color(hex: "#EDE4D2")
}

/// A full-width, 36-point button: filled with the accent color when `prominent`, otherwise a soft fill
struct PanelButtonStyle: ButtonStyle {
    var prominent = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(prominent ? PanelColor.onAccent : PanelColor.text)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(prominent ? PanelColor.accent : PanelColor.secondaryFill, in: .rect(cornerRadius: 10))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .contentShape(.rect(cornerRadius: 10))
    }
}

/// A button with a thin outline in the text color
struct OutlinedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14))
            .foregroundStyle(PanelColor.text)
            .padding(.vertical, 5)
            .padding(.leading, 12)
            .padding(.trailing, 10)
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(PanelColor.text, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(.rect(cornerRadius: 8))
    }
}
