import Foundation
import Observation

@MainActor
@Observable
final class HistoricViewModel {
    enum State: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    /// Conversations of one period of the history.
    struct Section: Identifiable, Equatable {
        let period: HistoricViewData.Period
        let conversations: [HistoricViewData.Conversation]

        var id: HistoricViewData.Period { period }
    }

    private(set) var state: State = .idle
    /// Data of the screen. Each use case result updates only its own field.
    private(set) var viewData = HistoricViewData()
    /// Text of the search field. Only the conversations whose title or last message contain it are listed.
    var query = ""
    /// True while the list shows a delete button on every row.
    private(set) var isEditing = false
    /// True when the last conversation the user deleted could not be removed.
    private(set) var deleteFailed = false

    private let useCase: any HistoricUseCaseProtocol
    private let onSelect: @MainActor (UUID) -> Void

    /// Receives only the container and resolves what it needs from it.
    init(dependencies: HistoricDependencies) {
        self.useCase = dependencies.resolveUseCase()
        self.onSelect = dependencies.resolveSelectionHandler()
    }

    var hasConversations: Bool {
        !(viewData.conversations ?? []).isEmpty
    }

    /// The conversations that match the search, grouped by period, without empty periods.
    var sections: [Section] {
        let matches = (viewData.conversations ?? []).filter(matchesQuery)
        return HistoricViewData.Period.allCases.compactMap { period in
            let conversations = matches.filter { $0.period == period }
            return conversations.isEmpty ? nil : Section(period: period, conversations: conversations)
        }
    }

    func load() async {
        state = .loading
        do {
            viewData.conversations = try await useCase.execute()
            state = .loaded
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// Hands the conversation to the screen that opened Historic, which shows it when Historic closes.
    func open(_ conversation: HistoricViewData.Conversation) {
        onSelect(conversation.id)
    }

    func toggleEditing() {
        isEditing.toggle()
    }

    func delete(_ conversation: HistoricViewData.Conversation) async {
        do {
            try await useCase.delete(id: conversation.id)
            viewData.conversations?.removeAll { $0.id == conversation.id }
            deleteFailed = false
            if !hasConversations {
                isEditing = false
            }
        } catch {
            deleteFailed = true
        }
    }
}

private extension HistoricViewModel {
    func matchesQuery(_ conversation: HistoricViewData.Conversation) -> Bool {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return true }
        return conversation.title.localizedStandardContains(text)
            || conversation.snippet.localizedStandardContains(text)
    }
}
