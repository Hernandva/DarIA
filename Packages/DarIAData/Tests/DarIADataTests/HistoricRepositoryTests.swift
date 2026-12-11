import Foundation
@testable import DarIAData
import Testing

struct HistoricRepositoryTests {
    @Test func savedConversationIsReadBack() async throws {
        let repository = HistoricRepository(inMemory: true)
        let request = HistoricTestRequest(title: "Plants")
        try await repository.save(request)
        let stored = try await repository.fetchAll()
        #expect(stored.map(\.id) == [request.id])
        #expect(stored.first?.title == "Plants")
        #expect(stored.first?.providerID == request.providerID)
    }

    @Test func savingTheSameIDReplacesTheConversation() async throws {
        let repository = HistoricRepository(inMemory: true)
        let first = HistoricTestRequest(title: "Draft")
        try await repository.save(first)
        try await repository.save(HistoricTestRequest(id: first.id, title: "Final"))
        let stored = try await repository.fetchAll()
        #expect(stored.count == 1)
        #expect(stored.first?.title == "Final")
    }

    @Test func deleteRemovesOnlyThatConversation() async throws {
        let repository = HistoricRepository(inMemory: true)
        let kept = HistoricTestRequest(title: "Kept")
        let removed = HistoricTestRequest(title: "Removed")
        try await repository.save(kept)
        try await repository.save(removed)
        try await repository.delete(id: removed.id)
        #expect(try await repository.fetchAll().map(\.id) == [kept.id])
    }
}

struct HistoricTestRequest: HistoricRequestProtocol {
    var id = UUID()
    var title: String
    var snippet = "Last message"
    var providerID = ChatProvider.Kind.claude.rawValue
    var updatedAt = Date()
}
