import DarIAData
import Foundation

/// Dependency injection container of Chat: the only place where its concrete types are built.
/// View, ViewModel and UseCase receive it in their `init(dependencies:)` and call the `resolve` functions they need.
@MainActor
final class ChatDependencies {
    private let repository: any ChatRepositoryProtocol
    private let providersRepository: any ProvidersRepositoryProtocol

    init(
        repository: any ChatRepositoryProtocol = ChatRepository(),
        providersRepository: any ProvidersRepositoryProtocol = ProvidersRepository()
    ) {
        self.repository = repository
        self.providersRepository = providersRepository
    }

    func resolveRepository() -> any ChatRepositoryProtocol {
        repository
    }

    /// Where the provider chosen in ProviderSelector is saved.
    func resolveProvidersRepository() -> any ProvidersRepositoryProtocol {
        providersRepository
    }

    func resolveUseCase() -> any ChatUseCaseProtocol {
        ChatUseCase(dependencies: self)
    }

    func resolveViewModel() -> ChatViewModel {
        ChatViewModel(dependencies: self)
    }
}
