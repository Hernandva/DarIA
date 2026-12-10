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
    /// Provider whose API key sheet is open, or `nil` when it is closed.
    private(set) var keyEntry: ProviderSelectorViewData.Provider?
    /// Key typed in the API key sheet.
    var apiKeyDraft = ""
    /// True when the key could not be saved, so the sheet explains why.
    private(set) var keySaveFailed = false
    /// True while the key is being saved.
    private(set) var isSavingKey = false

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

    var canSaveAPIKey: Bool {
        !isSavingKey && !apiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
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

    /// Marks the provider as chosen or, when it still needs an API key, opens the sheet to enter it.
    func choose(_ provider: ProviderSelectorViewData.Provider) {
        saveFailed = false
        if provider.needsAPIKey {
            openKeyEntry(for: provider)
        } else {
            pendingID = provider.id
        }
    }

    func openKeyEntry(for provider: ProviderSelectorViewData.Provider) {
        apiKeyDraft = ""
        keySaveFailed = false
        keyEntry = provider
    }

    func closeKeyEntry() {
        keyEntry = nil
        apiKeyDraft = ""
    }

    /// Saves the typed key and chooses its provider, which the user then confirms with Save.
    func saveAPIKey() async {
        guard canSaveAPIKey, let provider = keyEntry, let providers = viewData.providers else { return }
        isSavingKey = true
        defer { isSavingKey = false }
        do {
            viewData.providers = try await useCase.saveAPIKey(apiKeyDraft, for: provider.id, in: providers)
            pendingID = provider.id
            closeKeyEntry()
        } catch {
            keySaveFailed = true
        }
    }

    func deleteAPIKey(of provider: ProviderSelectorViewData.Provider) async {
        do {
            viewData.providers = try await useCase.deleteAPIKey(for: provider.id)
            if pendingID == provider.id { pendingID = nil }
            saveFailed = false
        } catch {
            saveFailed = true
        }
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
