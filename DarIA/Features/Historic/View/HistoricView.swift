import DarIAUI
import SwiftUI

struct HistoricView: View {
    @State private var viewModel: HistoricViewModel
    @Environment(\.dismiss) private var dismiss

    /// Receives only the container and resolves the view model from it.
    init(dependencies: HistoricDependencies) {
        _viewModel = State(initialValue: dependencies.resolveViewModel())
    }

    var body: some View {
        DSScreen {
            DSText(style: .largeTitle).localized("historic.title")
            DSSearchField(query: $viewModel.query).localized("historic.search")

            switch viewModel.state {
            case .idle, .loading:
                ProgressView()
            case .loaded:
                history
            case .failed:
                DSText(style: .footnote, color: DSColor.destructive).localized("historic.error.load")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .animation(.default, value: viewModel.isEditing)
        .animation(.default, value: viewModel.viewData)
        .task { await viewModel.load() }
    }
}

private extension HistoricView {
    @ViewBuilder
    var history: some View {
        if viewModel.deleteFailed {
            DSText(style: .footnote, color: DSColor.destructive).localized("historic.error.delete")
        }
        if !viewModel.hasConversations {
            DSText(style: .footnote).localized("historic.empty")
        } else if viewModel.sections.isEmpty {
            DSText(style: .footnote).localized("historic.noResults")
        } else {
            sections
        }
    }

    var sections: some View {
        VStack(alignment: .leading, spacing: DSSpacing.xLarge) {
            ForEach(viewModel.sections) { section in
                VStack(alignment: .leading, spacing: DSSpacing.small) {
                    DSSectionHeader().localized(Self.headerKey(for: section.period))
                    DSListGroup(section.conversations, separatorInset: .badge) { conversation in
                        row(for: conversation)
                    }
                }
            }
        }
    }

    @ViewBuilder
    func row(for conversation: HistoricViewData.Conversation) -> some View {
        let row = DSConversationRow(
            title: conversation.title,
            snippet: conversation.snippet,
            badge: DSBadge(conversation.initial, tint: Self.tint(for: conversation.badgeColor)),
            time: Self.timeText(for: conversation),
            detail: conversation.providerName
        )
        Group {
            if viewModel.isEditing {
                row.deleteButton(String(localized: "historic.delete")) { delete(conversation) }
            } else {
                Button { open(conversation) } label: { row }
                    .buttonStyle(.plain)
            }
        }
        .contextMenu {
            Button(String(localized: "historic.delete"), systemImage: "trash", role: .destructive) {
                delete(conversation)
            }
        }
    }

    /// Goes back to Chat, which opens the conversation.
    func open(_ conversation: HistoricViewData.Conversation) {
        viewModel.open(conversation)
        dismiss()
    }

    func delete(_ conversation: HistoricViewData.Conversation) {
        Task { await viewModel.delete(conversation) }
    }

    @ToolbarContentBuilder
    var toolbar: some ToolbarContent {
        if viewModel.hasConversations {
            ToolbarItem(placement: .topBarTrailing) {
                DSBarButton { viewModel.toggleEditing() }
                    .localized(viewModel.isEditing ? "historic.done" : "historic.edit")
            }
            .sharedBackgroundVisibility(.hidden)
        }
    }

    static func headerKey(for period: HistoricViewData.Period) -> String {
        switch period {
        case .today: "historic.section.today"
        case .yesterday: "historic.section.yesterday"
        case .thisWeek: "historic.section.thisWeek"
        case .earlier: "historic.section.earlier"
        }
    }

    /// The time for today and yesterday, the weekday for this week and the date before.
    static func timeText(for conversation: HistoricViewData.Conversation) -> String {
        let date = conversation.updatedAt
        return switch conversation.period {
        case .today, .yesterday: date.formatted(date: .omitted, time: .shortened)
        case .thisWeek: date.formatted(.dateTime.weekday(.abbreviated))
        case .earlier: date.formatted(.dateTime.day().month(.abbreviated))
        }
    }

    static func tint(for color: HistoricViewData.BadgeColor) -> DSBadge.Tint {
        switch color {
        case .mustard: .mustard
        case .cobalt: .cobalt
        case .moss: .moss
        case .mahogany: .mahogany
        }
    }
}

#Preview {
    NavigationStack {
        HistoricCoordinator().start()
    }
}
