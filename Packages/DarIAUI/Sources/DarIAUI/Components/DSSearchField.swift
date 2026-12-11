import SwiftUI

/// Search field of a list: magnifying glass and a single-line field on a quiet fill. `text` is the placeholder, so
/// `.localized(_:)` localises it, and it is also the accessibility label of the field.
public struct DSSearchField: View, DSLocalizableText {
    public var text: String
    @Binding private var query: String

    public init(_ placeholder: String = "", query: Binding<String>) {
        self.text = placeholder
        self._query = query
    }

    public var body: some View {
        HStack(spacing: DSSpacing.small) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(DSColor.textSecondary)
                .accessibilityHidden(true)
            TextField(text, text: $query)
                .textFieldStyle(.plain)
                .font(DSFont.body)
                .foregroundStyle(DSColor.textPrimary)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .accessibilityLabel(text)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(DSColor.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, DSSpacing.space3)
        .frame(minHeight: DSSpacing.tapMin)
        .background(DSColor.fillSecondary, in: RoundedRectangle(cornerRadius: DSRadius.radiusList, style: .continuous))
    }
}

#Preview {
    VStack {
        DSSearchField("Search conversations", query: .constant(""))
        DSSearchField("Search conversations", query: .constant("plant"))
    }
    .padding()
    .background(DSColor.background)
}
