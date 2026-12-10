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
    /// Provider the user tapped, which is saved only when they tap Save. `nil` keeps the saved one.
    private(set) var pendingID: String?
    /// True when the last save failed, so the screen asks the user to try again.
    private(set) var saveFailed = false
    /// True while the choice is being saved.
    private(set) var isSaving = false

    private let useCase: any ProviderSelectorUseCaseProtocol

    /// Receives only the container and resolves what it needs from it.
    init(dependencies: ProviderSelectorDependencies) {
        self.useCase = dependencies.resolveUseCase()
    }

    /// Providers grouped by location, without empty sections.
    var sections: [ProviderSelectorViewData.Section] {
        let options = viewData.providers?.options ?? []
        return ProviderSelectorViewData.Location.allCases.compactMap { location in
            let providers = options.filter { $0.location == location }
            return providers.isEmpty ? nil : ProviderSelectorViewData.Section(location: location, providers: providers)
        }
    }

    var hasChanges: Bool {
        pendingID != nil && pendingID != viewData.providers?.selectedID
    }

    func isSelected(_ provider: ProviderSelectorViewData.Provider) -> Bool {
        (pendingID ?? viewData.providers?.selectedID) == provider.id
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

    func choose(_ provider: ProviderSelectorViewData.Provider) {
        pendingID = provider.id
        saveFailed = false
    }

    /// Saves the chosen provider. Returns whether it was saved.
    func save() async -> Bool {
        guard hasChanges, let pendingID, let providers = viewData.providers else { return false }
        isSaving = true
        defer { isSaving = false }
        do {
            viewData.providers = try await useCase.select(pendingID, in: providers)
            self.pendingID = nil
            saveFailed = false
            return true
        } catch {
            saveFailed = true
            return false
        }
    }
}
