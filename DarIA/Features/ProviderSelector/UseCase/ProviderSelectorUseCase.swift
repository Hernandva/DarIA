import DarIAData
import Foundation

protocol ProviderSelectorUseCaseProtocol: Sendable {
    /// Returns the providers the user can choose, whether each one has its API key, and the selected one.
    func execute() async throws -> ProviderSelectorViewData.Providers
    /// Saves `providerID` as the selected provider, or turns on the automatic choice when it is
    /// `Provider.automaticID`, and returns the providers with the new selection.
    func select(
        _ providerID: String,
        in providers: ProviderSelectorViewData.Providers
    ) async throws -> ProviderSelectorViewData.Providers
    /// Saves the API key of the provider and returns the providers with it marked as connected.
    func saveAPIKey(
        _ key: String,
        for providerID: String,
        in providers: ProviderSelectorViewData.Providers
    ) async throws -> ProviderSelectorViewData.Providers
    /// Removes the API key of the provider and returns the providers as they are now saved.
    func deleteAPIKey(for providerID: String) async throws -> ProviderSelectorViewData.Providers
}

/// Request sent to the Providers repository.
struct ProviderSelectorRequest: ProvidersRequestProtocol {
    let providers: [ChatProvider.Kind]
    let selected: ChatProvider.Kind
    let isAutomatic: Bool
}

/// Thrown when the screen asks for a provider the app does not know.
struct UnknownProviderError: Error {}

/// Business logic of ProviderSelector: reads and saves the selected provider and the API keys with the Providers
/// repository, and maps them out of the DarIAData types.
struct ProviderSelectorUseCase: ProviderSelectorUseCaseProtocol {
    private let repository: any ProvidersRepositoryProtocol

    /// Receives only the container and resolves what it needs from it.
    /// `ProviderSelectorDependencies` lives on the main actor, so this init does too.
    @MainActor
    init(dependencies: ProviderSelectorDependencies) {
        self.repository = dependencies.resolveRepository()
    }

    func execute() async throws -> ProviderSelectorViewData.Providers {
        let response = try await repository.fetch()
        var options = [Self.automaticOption]
        for kind in response.providers {
            let hasAPIKey = kind.requiresAPIKey ? try await repository.hasAPIKey(for: kind) : false
            options.append(Self.provider(for: kind, hasAPIKey: hasAPIKey))
        }
        let selectedID = response.isAutomatic
            ? ProviderSelectorViewData.Provider.automaticID
            : response.selected.rawValue
        return ProviderSelectorViewData.Providers(options: options, selectedID: selectedID)
    }

    func select(
        _ providerID: String,
        in providers: ProviderSelectorViewData.Providers
    ) async throws -> ProviderSelectorViewData.Providers {
        let isAutomatic = providerID == ProviderSelectorViewData.Provider.automaticID
        // The automatic choice keeps the saved provider, which stays selected if it is turned off later.
        let selected = isAutomatic ? try await repository.fetch().selected : try Self.kind(for: providerID)
        let kinds = providers.options.compactMap { ChatProvider.Kind(rawValue: $0.id) }
        try await repository.save(
            ProviderSelectorRequest(providers: kinds, selected: selected, isAutomatic: isAutomatic)
        )
        var updated = providers
        updated.selectedID = providerID
        return updated
    }

    func saveAPIKey(
        _ key: String,
        for providerID: String,
        in providers: ProviderSelectorViewData.Providers
    ) async throws -> ProviderSelectorViewData.Providers {
        try await repository.saveAPIKey(key, for: Self.kind(for: providerID))
        var updated = providers
        if let index = updated.options.firstIndex(where: { $0.id == providerID }) {
            updated.options[index].hasAPIKey = true
        }
        return updated
    }

    func deleteAPIKey(for providerID: String) async throws -> ProviderSelectorViewData.Providers {
        try await repository.deleteAPIKey(for: Self.kind(for: providerID))
        return try await execute()
    }
}

private extension ProviderSelectorUseCase {
    static let automaticOption = ProviderSelectorViewData.Provider(
        id: ProviderSelectorViewData.Provider.automaticID,
        name: "",
        location: .automatic,
        initial: "",
        badgeColor: .cobalt,
        requiresAPIKey: false,
        hasAPIKey: false
    )

    static func kind(for providerID: String) throws -> ChatProvider.Kind {
        guard let kind = ChatProvider.Kind(rawValue: providerID) else { throw UnknownProviderError() }
        return kind
    }

    static func provider(for kind: ChatProvider.Kind, hasAPIKey: Bool) -> ProviderSelectorViewData.Provider {
        switch kind {
        case .appleIntelligence:
            ProviderSelectorViewData.Provider(
                id: kind.rawValue,
                name: "Apple Intelligence",
                location: .device,
                initial: "A",
                badgeColor: .mahogany,
                requiresAPIKey: false,
                hasAPIKey: false
            )
        case .gemini:
            ProviderSelectorViewData.Provider(
                id: kind.rawValue,
                name: "Gemini",
                location: .cloud,
                initial: "G",
                badgeColor: .moss,
                requiresAPIKey: true,
                hasAPIKey: hasAPIKey,
                apiKeyURL: URL(string: "https://aistudio.google.com/apikey"),
                apiKeySite: "Google AI Studio"
            )
        case .claude:
            ProviderSelectorViewData.Provider(
                id: kind.rawValue,
                name: "Claude",
                location: .cloud,
                initial: "C",
                badgeColor: .mustard,
                requiresAPIKey: true,
                hasAPIKey: hasAPIKey,
                apiKeyURL: URL(string: "https://platform.claude.com/settings/keys"),
                apiKeySite: "Claude Console"
            )
        }
    }
}
