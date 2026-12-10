import SwiftUI

/// Single-line text input. `text` is the placeholder, so `.localized(_:)` localises it. `isSecure` hides what is
/// typed and turns off autocorrection, for passwords and API keys.
public struct DSTextField: View, DSLocalizableText {
    public var text: String
    @Binding private var value: String
    private let isSecure: Bool

    public init(_ placeholder: String = "", value: Binding<String>, isSecure: Bool = false) {
        self.text = placeholder
        self._value = value
        self.isSecure = isSecure
    }

    public var body: some View {
        field
            .textFieldStyle(.plain)
            .font(DSFont.body)
            .foregroundStyle(DSColor.textPrimary)
            .padding(.horizontal, DSSpacing.medium)
            .frame(minHeight: DSSpacing.tapMin)
            .background(DSColor.surface, in: RoundedRectangle(cornerRadius: DSRadius.control, style: .continuous))
    }
}

private extension DSTextField {
    @ViewBuilder
    var field: some View {
        if isSecure {
            SecureField(text, text: $value)
                .autocorrectionDisabled()
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
        } else {
            TextField(text, text: $value)
        }
    }
}

#Preview {
    VStack {
        DSTextField("Email", value: .constant(""))
        DSTextField("API key", value: .constant("secret"), isSecure: true)
    }
    .padding()
}
