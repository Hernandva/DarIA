import DarIAData
import Foundation

/// Dependency injection container of ProviderSelector: the only place where its concrete types are built.
/// View, ViewModel and UseCase receive it in their `init(dependencies:)` and call the `resolve` functions they need.
@MainActor
final class ProviderSelectorDependencies {
    private let repository: any ProvidersRepositoryProtocol

    init(repository: any ProvidersRepositoryProtocol = ProvidersRepository()) {
        self.repository = repository
    }

    func resolveRepository() -> any ProvidersRepositoryProtocol {
        repository
    }

    func resolveUseCase() -> any ProviderSelectorUseCaseProtocol {
        ProviderSelectorUseCase(dependencies: self)
    }

    func resolveViewModel() -> ProviderSelectorViewModel {
        ProviderSelectorViewModel(dependencies: self)
    }
}
