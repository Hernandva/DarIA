import Foundation
import DarIAData

/// Dependency injection container of Historic: the only place where its concrete types are built.
/// View, ViewModel and UseCase receive it in their `init(dependencies:)` and call the `resolve` functions they need.
@MainActor
final class HistoricDependencies {
    private let repository: any HistoricRepositoryProtocol

    init(repository: any HistoricRepositoryProtocol = HistoricRepository()) {
        self.repository = repository
    }

    func resolveRepository() -> any HistoricRepositoryProtocol {
        repository
    }

    func resolveUseCase() -> any HistoricUseCaseProtocol {
        HistoricUseCase(dependencies: self)
    }

    func resolveViewModel() -> HistoricViewModel {
        HistoricViewModel(dependencies: self)
    }
}
