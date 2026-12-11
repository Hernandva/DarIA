import SwiftUI

/// Row of a past conversation in a list: the `DSBadge` of who answered, the title and the last message on one line
/// each, and when it was written and by whom at the end. `.deleteButton(_:action:)` shows a destructive button at
/// the end of the row, as when the list is being edited. The texts are passed already localised.
public struct DSConversationRow: View {
    private let title: String
    private let snippet: String
    private let badge: DSBadge
    private let time: String
    private let detail: String
    private var delete: (label: String, action: @MainActor () -> Void)?

    public init(title: String, snippet: String, badge: DSBadge, time: String, detail: String) {
        self.title = title
        self.snippet = snippet
        self.badge = badge
        self.time = time
        self.detail = detail
    }

    public var body: some View {
        HStack(spacing: 0) {
            content
            if let delete {
                Button(action: delete.action) {
                    Text(delete.label)
                        .font(DSFont.bodyStrong)
                        .foregroundStyle(DSColor.onDestructive)
                        .padding(.horizontal, DSSpacing.medium)
                        .frame(maxHeight: .infinity)
                        .background(DSColor.destructive)
                }
                .buttonStyle(.plain)
                .transition(.move(edge: .trailing))
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(DSColor.surface)
    }

    /// Shows a destructive button with `label` at the end of the row.
    public func deleteButton(_ label: String, action: @escaping @MainActor () -> Void) -> Self {
        var copy = self
        copy.delete = (label, action)
        return copy
    }
}

private extension DSConversationRow {
    var content: some View {
        HStack(spacing: DSSpacing.space3) {
            badge
            VStack(alignment: .leading, spacing: DSSpacing.xSmall) {
                Text(title)
                    .font(DSFont.bodyStrong)
                    .foregroundStyle(DSColor.textPrimary)
                Text(snippet)
                    .font(DSFont.footnote)
                    .foregroundStyle(DSColor.textSecondary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: DSSpacing.xSmall) {
                Text(time)
                Text(detail)
            }
            .font(DSFont.caption)
            .foregroundStyle(DSColor.textSecondary)
        }
        .padding(.horizontal, DSSpacing.medium)
        .padding(.vertical, DSSpacing.space3)
        .frame(minHeight: DSSpacing.tapMin)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    VStack(spacing: 0) {
        DSConversationRow(
            title: "What plant is this?",
            snippet: "A pothos. It survives almost anything.",
            badge: DSBadge("C", tint: .mustard),
            time: "12:52",
            detail: "Claude"
        )
        DSConversationRow(
            title: "Rename photos script",
            snippet: "Here is the script.",
            badge: DSBadge("G", tint: .moss),
            time: "18:05",
            detail: "Gemini"
        )
        .deleteButton("Delete") {}
    }
    .background(DSColor.background)
}
