import Foundation

/// On-device storage of Providers: one value in the Keychain under `ProvidersStorage.key`.
protocol ProvidersStorageProtocol: Sendable {
    /// The stored value, or `nil` when nothing has been saved yet.
    func load() async throws -> ProvidersResponseDAO?
    /// Saves the value, replacing the previous one.
    func save(_ value: ProvidersRequestDAO) async throws
    /// Removes the stored value.
    func remove() async throws
}

/// Writes the DAOs as JSON through a `LocalStore`. `ProvidersRequestDAO` and `ProvidersResponseDAO` must use the same
/// coding keys, so what is saved can be read back.
struct ProvidersStorage: ProvidersStorageProtocol {
    /// Do not change it once the app ships: the data saved under the old key would be lost.
    static let key = "darIAData.providers"

    private let store: any LocalStore

    init(store: any LocalStore = KeychainStore()) {
        self.store = store
    }

    func load() async throws -> ProvidersResponseDAO? {
        guard let data = try await store.read(key: Self.key) else { return nil }
        return try JSONDecoder().decode(ProvidersResponseDAO.self, from: data)
    }

    func save(_ value: ProvidersRequestDAO) async throws {
        try await store.write(JSONEncoder().encode(value), key: Self.key)
    }

    func remove() async throws {
        try await store.remove(key: Self.key)
    }
}
