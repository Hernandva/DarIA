import SwiftUI

/// Last row of a list that adds a new item: a round accent badge with a plus and the action in accent.
/// It lines up with rows that have a `DSBadge`. `.localized(_:)` localises its text.
public struct DSListAddRow: View, DSLocalizableText {
    public var text: String
    private let action: @MainActor () -> Void

    public init(_ text: String = "", action: @escaping @MainActor () -> Void) {
        self.text = text
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: DSSpacing.space3) {
                Image(systemName: "plus")
                    .font(DSFont.bodyStrong)
                    .foregroundStyle(DSColor.onAccent)
                    .frame(width: DSBadge.size, height: DSBadge.size)
                    .background(DSColor.accent, in: Circle())
                    .accessibilityHidden(true)
                Text(text)
                    .font(DSFont.body)
                    .foregroundStyle(DSColor.accent)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, DSSpacing.medium)
            .padding(.vertical, DSSpacing.xSmall)
            .frame(minHeight: DSSpacing.tapMin)
            .background(DSColor.surface)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    DSListAddRow("Add machine") {}
        .padding()
        .background(DSColor.background)
}
