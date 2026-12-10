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
}

/// Keeps on the device, in the Keychain, the providers the user can choose from and the selected one, which
/// the app passes as the `ChatProvider` of each Chat request. It goes through `Local/ProvidersStorage`.
/// Flow: ProvidersRequestProtocol -> ProvidersRequestDAO -> ProvidersStorage
///       -> ProvidersResponseDAO -> ProvidersResponseProtocol.
public final class ProvidersRepository: ProvidersRepositoryProtocol {
    private let storage: any ProvidersStorageProtocol

    public init() {
        storage = ProvidersStorage()
    }

    /// Lets tests inject another storage.
    init(storage: any ProvidersStorageProtocol) {
        self.storage = storage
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
}
