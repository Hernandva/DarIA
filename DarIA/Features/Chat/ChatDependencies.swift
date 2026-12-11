import DarIAData
import Foundation

/// Dependency injection container of Chat: the only place where its concrete types are built.
/// View, ViewModel and UseCase receive it in their `init(dependencies:)` and call the `resolve` functions they need.
@MainActor
final class ChatDependencies {
    private let repository: any ChatRepositoryProtocol
    private let providersRepository: any ProvidersRepositoryProtocol
    private let historicRepository: any HistoricRepositoryProtocol
    private let conversationSelection = ChatConversationSelection()

    init(
        repository: any ChatRepositoryProtocol = ChatRepository(),
        providersRepository: any ProvidersRepositoryProtocol = ProvidersRepository(),
        historicRepository: any HistoricRepositoryProtocol = HistoricRepository()
    ) {
        self.repository = repository
        self.providersRepository = providersRepository
        self.historicRepository = historicRepository
    }

    func resolveRepository() -> any ChatRepositoryProtocol {
        repository
    }

    /// Where the provider chosen in ProviderSelector is saved.
    func resolveProvidersRepository() -> any ProvidersRepositoryProtocol {
        providersRepository
    }

    /// Where the conversations are saved, so Historic lists them and Chat can open them again.
    func resolveHistoricRepository() -> any HistoricRepositoryProtocol {
        historicRepository
    }

    /// Conversation picked in Historic that Chat opens when it shows again.
    func resolveConversationSelection() -> ChatConversationSelection {
        conversationSelection
    }

    func resolveUseCase() -> any ChatUseCaseProtocol {
        ChatUseCase(dependencies: self)
    }

    func resolveHistoryUseCase() -> any ChatHistoryUseCaseProtocol {
        ChatHistoryUseCase(dependencies: self)
    }

    func resolveViewModel() -> ChatViewModel {
        ChatViewModel(dependencies: self)
    }
}
