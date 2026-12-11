import Foundation
@testable import DarIAData
import Testing

struct HistoricRepositoryTests {
    @Test func savedConversationIsReadBackWithItsMessages() async throws {
        let repository = HistoricRepository(inMemory: true)
        let request = HistoricTestRequest(summary: "Plants")
        try await repository.save(request)
        let stored = try #require(try await repository.fetch(id: request.id))
        #expect(stored.summary == "Plants")
        #expect(stored.updatedAt == request.updatedAt)
        #expect(stored.messages.map(\.text) == ["What plant is this?", "A pothos."])
        #expect(stored.messages.map(\.role) == [.user, .assistant])
        #expect(stored.messages.map(\.providerID) == [nil, ChatProvider.Kind.claude.rawValue])
        #expect(stored.messages.map(\.date) == request.messages.map(\.date))
    }

    @Test func fetchReturnsNilForAnUnknownID() async throws {
        let repository = HistoricRepository(inMemory: true)
        #expect(try await repository.fetch(id: UUID()) == nil)
    }

    @Test func savingTheSameIDReplacesTheConversation() async throws {
        let repository = HistoricRepository(inMemory: true)
        let first = HistoricTestRequest(summary: "Draft")
        try await repository.save(first)
        try await repository.save(HistoricTestRequest(id: first.id, summary: "Final"))
        let stored = try await repository.fetchAll()
        #expect(stored.count == 1)
        #expect(stored.first?.summary == "Final")
    }

    @Test func deleteRemovesOnlyThatConversation() async throws {
        let repository = HistoricRepository(inMemory: true)
        let kept = HistoricTestRequest(summary: "Kept")
        let removed = HistoricTestRequest(summary: "Removed")
        try await repository.save(kept)
        try await repository.save(removed)
        try await repository.delete(id: removed.id)
        #expect(try await repository.fetchAll().map(\.id) == [kept.id])
    }
}

struct HistoricTestRequest: HistoricRequestProtocol {
    var id = UUID()
    var summary: String
    var updatedAt = Date(timeIntervalSince1970: 1_800_000_060)
    var messages: [any HistoricMessageProtocol] = [
        HistoricTestMessage(role: .user, text: "What plant is this?", date: Date(timeIntervalSince1970: 1_800_000_000)),
        HistoricTestMessage(
            role: .assistant,
            text: "A pothos.",
            date: Date(timeIntervalSince1970: 1_800_000_060),
            providerID: ChatProvider.Kind.claude.rawValue
        )
    ]
}

struct HistoricTestMessage: HistoricMessageProtocol {
    var role: ChatRole
    var text: String
    var date: Date
    var providerID: String?
}
