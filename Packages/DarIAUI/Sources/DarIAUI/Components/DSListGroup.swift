import SwiftUI

/// Rounded surface that groups rows of a list, with a separator between them aligned with the text of the rows.
public struct DSListGroup<Data: RandomAccessCollection, Row: View>: View where Data.Element: Identifiable {
    /// Where the separators start: under the text of rows with a `DSBadge`, or under the text of plain rows.
    public enum SeparatorInset: Sendable {
        case text
        case badge
    }

    private let data: Data
    private let separatorInset: SeparatorInset
    private let row: (Data.Element) -> Row

    public init(
        _ data: Data,
        separatorInset: SeparatorInset = .text,
        @ViewBuilder row: @escaping (Data.Element) -> Row
    ) {
        self.data = data
        self.separatorInset = separatorInset
        self.row = row
    }

    public var body: some View {
        VStack(spacing: 0) {
            ForEach(data) { element in
                row(element)
                if element.id != data.last?.id {
                    Rectangle()
                        .fill(DSColor.separator)
                        .frame(height: Self.separatorHeight)
                        .padding(.leading, leadingInset)
                }
            }
        }
        .background(DSColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: DSRadius.radiusList, style: .continuous))
    }
}

private extension DSListGroup {
    static var separatorHeight: CGFloat { 0.5 }

    var leadingInset: CGFloat {
        switch separatorInset {
        case .text: DSSpacing.medium
        case .badge: DSSpacing.medium + DSBadge.size + DSSpacing.space3
        }
    }
}

#Preview {
    struct Item: Identifiable {
        let id: String
    }
    return DSListGroup([Item(id: "Claude"), Item(id: "Gemini")], separatorInset: .badge) { item in
        DSListRow(item.id, badge: DSBadge(String(item.id.prefix(1)), tint: .moss))
    }
    .padding()
    .background(DSColor.background)
}
