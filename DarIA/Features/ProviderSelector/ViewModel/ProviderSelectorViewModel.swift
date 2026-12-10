import Foundation
import Observation

@MainActor
@Observable
final class ProviderSelectorViewModel {
    enum State: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    private(set) var state: State = .idle
    /// Data of the screen. Each use case result updates only its own field.
    private(set) var viewData = ProviderSelectorViewData()
    /// True when the last choice could not be saved, so the screen asks the user to try again.
    private(set) var saveFailed = false

    private let useCase: any ProviderSelectorUseCaseProtocol

    /// Receives only the container and resolves what it needs from it.
    init(dependencies: ProviderSelectorDependencies) {
        self.useCase = dependencies.resolveUseCase()
    }

    var options: [ProviderSelectorViewData.Provider] {
        viewData.providers?.options ?? []
    }

    func isSelected(_ provider: ProviderSelectorViewData.Provider) -> Bool {
        viewData.providers?.selectedID == provider.id
    }

    func load() async {
        state = .loading
        do {
            viewData.providers = try await useCase.execute()
            state = .loaded
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// Saves the provider as the selected one. Returns whether it was saved.
    func select(_ provider: ProviderSelectorViewData.Provider) async -> Bool {
        guard let providers = viewData.providers else { return false }
        do {
            viewData.providers = try await useCase.select(provider.id, in: providers)
            saveFailed = false
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}
