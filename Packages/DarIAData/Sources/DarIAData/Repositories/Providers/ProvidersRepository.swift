import Foundation

/// Public API of the Providers repository. Features depend on this protocol, never on the concrete class.
public protocol ProvidersRepositoryProtocol: Sendable {
    /// Reads the providers and the selected one. Returns every provider with Apple Intelligence selected when
    /// nothing has been saved yet.
    func fetch() async throws -> any ProvidersResponseProtocol
    /// Saves the providers and the selected one, replacing the previous value.
    func save(_ request: some ProvidersRequestProtocol) async throws
    /// Removes the stored value, so the next `fetch()` returns the initial one.
    func delete() async throws
    /// Whether the user saved an API key for the provider. Never asks for Face ID / Touch ID.
    func hasAPIKey(for kind: ChatProvider.Kind) async throws -> Bool
    /// Saves the API key of the provider in the Keychain, behind Face ID / Touch ID, replacing the previous one.
    /// Throws `LocalStoreError.authenticationFailed` when the device has no biometrics or passcode set up.
    func saveAPIKey(_ key: String, for kind: ChatProvider.Kind) async throws
    /// Removes the API key of the provider. If it was the selected provider, the default one is selected, and the
    /// automatic choice is kept as it was.
    func deleteAPIKey(for kind: ChatProvider.Kind) async throws
}

/// Keeps on the device, in the Keychain, the providers the user can choose from and the selected one, which
/// the app passes as the `ChatProvider` of each Chat request. It goes through `Local/ProvidersStorage`.
/// Flow: ProvidersRequestProtocol -> ProvidersRequestDAO -> ProvidersStorage
///       -> ProvidersResponseDAO -> ProvidersResponseProtocol.
public final class ProvidersRepository: ProvidersRepositoryProtocol {
    private let storage: any ProvidersStorageProtocol
    private let keys: any ProviderKeyStoring

    public init() {
        storage = ProvidersStorage()
        keys = ProviderKeyStore.shared
    }

    /// Lets tests inject another storage and key store.
    init(storage: any ProvidersStorageProtocol, keys: any ProviderKeyStoring) {
        self.storage = storage
        self.keys = keys
    }

    public func fetch() async throws -> any ProvidersResponseProtocol {
        try await storage.load() ?? ProvidersResponseDAO.initial
    }

    public func save(_ request: some ProvidersRequestProtocol) async throws {
        try await storage.save(ProvidersRequestDAO(request))
    }

    public func delete() async throws {
        try await storage.remove()
    }

    public func hasAPIKey(for kind: ChatProvider.Kind) async throws -> Bool {
        try await keys.hasKey(for: kind)
    }

    public func saveAPIKey(_ key: String, for kind: ChatProvider.Kind) async throws {
        try await keys.save(key.trimmingCharacters(in: .whitespacesAndNewlines), for: kind)
    }

    public func deleteAPIKey(for kind: ChatProvider.Kind) async throws {
        try await keys.remove(for: kind)
        let current = try await fetch()
        guard current.selected == kind else { return }
        let initial = ProvidersResponseDAO.initial
        try await storage.save(ProvidersRequestDAO(ProvidersResponseDAO(
            providers: current.providers,
            selected: initial.selected,
            isAutomatic: current.isAutomatic
        )))
    }
}
