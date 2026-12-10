import Foundation
@testable import DarIAData
import Testing

struct ProvidersRepositoryTests {
    @Test func fetchReturnsEveryProviderWithTheDefaultSelectedWhenNothingIsSaved() async throws {
        let repository = makeRepository()
        let response = try await repository.fetch()
        #expect(response.providers == ChatProvider.Kind.allCases)
        #expect(response.selected == ChatProvider.appleIntelligence.kind)
    }

    @Test func savedSelectionIsReadBack() async throws {
        let repository = makeRepository()
        try await repository.save(ProvidersTestRequest(providers: [.gemini], selected: .gemini))
        let response = try await repository.fetch()
        #expect(response.providers == [.gemini, .appleIntelligence, .claude])
        #expect(response.selected == .gemini)
    }

    @Test func savedProvidersKeepTheirOrderAndGetTheNewOnesAtTheEnd() async throws {
        let repository = makeRepository()
        let request = ProvidersTestRequest(providers: [.appleIntelligence], selected: .appleIntelligence)
        try await repository.save(request)
        let response = try await repository.fetch()
        #expect(response.providers == [.appleIntelligence, .gemini, .claude])
        #expect(response.selected == .appleIntelligence)
    }

    @Test func unknownStoredProvidersAreDroppedAndTheSelectionFallsBack() async throws {
        let store = MemoryStore()
        let stored = Data(#"{"providers":["retired","appleIntelligence"],"selected":"retired"}"#.utf8)
        try await store.write(stored, key: ProvidersStorage.key)
        let repository = ProvidersRepository(storage: ProvidersStorage(store: store), keys: MemoryKeyStore())
        let response = try await repository.fetch()
        #expect(response.providers == ChatProvider.Kind.allCases)
        #expect(response.selected == ChatProvider.appleIntelligence.kind)
    }

    @Test func savesAndDeletesAnAPIKey() async throws {
        let repository = makeRepository()
        #expect(try await repository.hasAPIKey(for: .gemini) == false)

        try await repository.saveAPIKey("  secret  ", for: .gemini)
        #expect(try await repository.hasAPIKey(for: .gemini))

        try await repository.deleteAPIKey(for: .gemini)
        #expect(try await repository.hasAPIKey(for: .gemini) == false)
    }

    @Test func deletingTheKeyOfTheSelectedProviderSelectsTheDefaultOne() async throws {
        let repository = makeRepository()
        try await repository.saveAPIKey("secret", for: .gemini)
        try await repository.save(ProvidersTestRequest(providers: ChatProvider.Kind.allCases, selected: .gemini))

        try await repository.deleteAPIKey(for: .gemini)

        #expect(try await repository.fetch().selected == ChatProvider.appleIntelligence.kind)
    }

    @Test func automaticChoiceIsReadBackAndKeptWhenAKeyIsDeleted() async throws {
        let repository = makeRepository()
        #expect(try await repository.fetch().isAutomatic == false)
        try await repository.save(ProvidersTestRequest(
            providers: ChatProvider.Kind.allCases,
            selected: .gemini,
            isAutomatic: true
        ))

        try await repository.deleteAPIKey(for: .gemini)

        let response = try await repository.fetch()
        #expect(response.isAutomatic)
        #expect(response.selected == ChatProvider.appleIntelligence.kind)
    }

    @Test func valuesSavedBeforeTheAutomaticChoiceReadItAsOff() async throws {
        let store = MemoryStore()
        let stored = Data(#"{"providers":["claude"],"selected":"claude"}"#.utf8)
        try await store.write(stored, key: ProvidersStorage.key)
        let repository = ProvidersRepository(storage: ProvidersStorage(store: store), keys: MemoryKeyStore())

        let response = try await repository.fetch()

        #expect(response.selected == .claude)
        #expect(response.isAutomatic == false)
    }

    @Test func deleteRestoresTheInitialValue() async throws {
        let repository = makeRepository()
        try await repository.save(ProvidersTestRequest(providers: [.appleIntelligence], selected: .appleIntelligence))
        try await repository.delete()
        #expect(try await repository.fetch().providers == ChatProvider.Kind.allCases)
    }
}

private func makeRepository() -> ProvidersRepository {
    ProvidersRepository(storage: ProvidersStorage(store: MemoryStore()), keys: MemoryKeyStore())
}

private struct ProvidersTestRequest: ProvidersRequestProtocol {
    let providers: [ChatProvider.Kind]
    let selected: ChatProvider.Kind
    var isAutomatic = false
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
