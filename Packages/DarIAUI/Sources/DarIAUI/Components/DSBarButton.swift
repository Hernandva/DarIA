import SwiftUI

/// Text button of a navigation bar, such as «Save», tinted with `accent`. `.localized(_:)` localises its text.
public struct DSBarButton: View, DSLocalizableText {
    public var text: String
    private let action: @MainActor () -> Void

    public init(_ text: String = "", action: @escaping @MainActor () -> Void) {
        self.text = text
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(text)
                .font(DSFont.bodyStrong)
                .frame(minWidth: DSSpacing.tapMin, minHeight: DSSpacing.tapMin)
                .contentShape(Rectangle())
        }
        .buttonStyle(DSBarButtonStyle())
    }
}

/// Accent text that fades while pressed and turns secondary when the button is disabled.
struct DSBarButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? DSColor.accent : DSColor.textSecondary)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

#Preview {
    HStack {
        DSBarButton("Save") {}
        DSBarButton("Save") {}.disabled(true)
    }
    .padding()
    .background(DSColor.background)
}
