import Foundation
import DarIAData

/// Dependency injection container of Historic: the only place where its concrete types are built.
/// View, ViewModel and UseCase receive it in their `init(dependencies:)` and call the `resolve` functions they need.
@MainActor
final class HistoricDependencies {
    private let repository: any HistoricRepositoryProtocol
    private let onSelect: @MainActor (UUID) -> Void

    /// - Parameter onSelect: Opens the conversation the user picks. Chat passes it when it opens Historic.
    init(
        repository: any HistoricRepositoryProtocol = HistoricRepository(),
        onSelect: @escaping @MainActor (UUID) -> Void = { _ in }
    ) {
        self.repository = repository
        self.onSelect = onSelect
    }

    func resolveRepository() -> any HistoricRepositoryProtocol {
        repository
    }

    /// Opens a conversation of the history in the screen that opened Historic.
    func resolveSelectionHandler() -> @MainActor (UUID) -> Void {
        onSelect
    }

    func resolveUseCase() -> any HistoricUseCaseProtocol {
        HistoricUseCase(dependencies: self)
    }

    func resolveViewModel() -> HistoricViewModel {
        HistoricViewModel(dependencies: self)
    }
}
