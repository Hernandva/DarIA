import Foundation
@testable import DarIAData
import Testing

struct ProvidersRepositoryTests {
    @Test func fetchReturnsEveryProviderWithTheDefaultSelectedWhenNothingIsSaved() async throws {
        let repository = ProvidersRepository(storage: ProvidersStorage(store: MemoryStore()))
        let response = try await repository.fetch()
        #expect(response.providers == ChatProvider.Kind.allCases)
        #expect(response.selected == ChatProvider.appleIntelligence.kind)
    }

    @Test func savedSelectionIsReadBack() async throws {
        let repository = ProvidersRepository(storage: ProvidersStorage(store: MemoryStore()))
        try await repository.save(ProvidersTestRequest(providers: [.appleIntelligence], selected: .appleIntelligence))
        let response = try await repository.fetch()
        #expect(response.providers == [.appleIntelligence])
        #expect(response.selected == .appleIntelligence)
    }

    @Test func unknownStoredProvidersAreDroppedAndTheSelectionFallsBack() async throws {
        let store = MemoryStore()
        let stored = Data(#"{"providers":["retired","appleIntelligence"],"selected":"retired"}"#.utf8)
        try await store.write(stored, key: ProvidersStorage.key)
        let response = try await ProvidersRepository(storage: ProvidersStorage(store: store)).fetch()
        #expect(response.providers == ChatProvider.Kind.allCases)
        #expect(response.selected == ChatProvider.appleIntelligence.kind)
    }

    @Test func deleteRestoresTheInitialValue() async throws {
        let repository = ProvidersRepository(storage: ProvidersStorage(store: MemoryStore()))
        try await repository.save(ProvidersTestRequest(providers: [.appleIntelligence], selected: .appleIntelligence))
        try await repository.delete()
        #expect(try await repository.fetch().providers == ChatProvider.Kind.allCases)
    }
}

private struct ProvidersTestRequest: ProvidersRequestProtocol {
    let providers: [ChatProvider.Kind]
    let selected: ChatProvider.Kind
}

/// Keeps the values in memory, so the tests never touch the Keychain.
private actor MemoryStore: LocalStore {
    private var values: [String: Data] = [:]

    func read(key: String) -> Data? {
        values[key]
    }

    func write(_ data: Data, key: String) {
        values[key] = data
    }

    func remove(key: String) {
        values[key] = nil
    }
}
