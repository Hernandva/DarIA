import DarIAData
import Foundation

protocol ProviderSelectorUseCaseProtocol: Sendable {
    /// Returns the providers the user can choose and the selected one.
    func execute() async throws -> ProviderSelectorViewData.Providers
    /// Saves `providerID` as the selected provider and returns the providers with the new selection.
    func select(
        _ providerID: String,
        in providers: ProviderSelectorViewData.Providers
    ) async throws -> ProviderSelectorViewData.Providers
}

/// Request sent to the Providers repository.
struct ProviderSelectorRequest: ProvidersRequestProtocol {
    let providers: [ChatProvider.Kind]
    let selected: ChatProvider.Kind
}

/// Thrown when the screen asks to select a provider the app does not know.
struct UnknownProviderError: Error {}

/// Business logic of ProviderSelector: reads and saves the selected provider with the Providers repository,
/// and maps it out of the DarIAData types.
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
        return Self.providers(from: response)
    }

    func select(
        _ providerID: String,
        in providers: ProviderSelectorViewData.Providers
    ) async throws -> ProviderSelectorViewData.Providers {
        guard let selected = ChatProvider.Kind(rawValue: providerID) else { throw UnknownProviderError() }
        let kinds = providers.options.compactMap { ChatProvider.Kind(rawValue: $0.id) }
        try await repository.save(ProviderSelectorRequest(providers: kinds, selected: selected))
        var updated = providers
        updated.selectedID = providerID
        return updated
    }
}

private extension ProviderSelectorUseCase {
    static func providers(from response: any ProvidersResponseProtocol) -> ProviderSelectorViewData.Providers {
        ProviderSelectorViewData.Providers(
            options: response.providers.map(provider(for:)),
            selectedID: response.selected.rawValue
        )
    }

    static func provider(for kind: ChatProvider.Kind) -> ProviderSelectorViewData.Provider {
        switch kind {
        case .appleIntelligence:
            ProviderSelectorViewData.Provider(
                id: kind.rawValue,
                name: "Apple Intelligence",
                location: .device,
                initial: "A",
                badgeColor: .mahogany
            )
        }
    }
}
