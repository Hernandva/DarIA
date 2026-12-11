import Foundation
import SwiftData

/// Runs the SwiftData work on its own actor. Only Sendable DAOs cross its boundary, never the @Model entities.
@ModelActor
actor HistoricStore {
    func fetchAll() throws -> [HistoricResponseDAO] {
        let descriptor = FetchDescriptor<HistoricEntity>(sortBy: [SortDescriptor(\.createdAt)])
        return try modelContext.fetch(descriptor).map(HistoricResponseDAO.init)
    }

    func fetch(id: UUID) throws -> HistoricResponseDAO? {
        var descriptor = FetchDescriptor<HistoricEntity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first.map(HistoricResponseDAO.init)
    }

    /// Inserts the record, or replaces the stored one with the same `id` (it is a unique attribute).
    func insert(_ request: HistoricRequestDAO) throws {
        modelContext.insert(HistoricEntity(request))
        try modelContext.save()
    }

    func delete(id: UUID) throws {
        try modelContext.delete(model: HistoricEntity.self, where: #Predicate { $0.id == id })
        try modelContext.save()
    }

    func deleteAll() throws {
        try modelContext.delete(model: HistoricEntity.self)
        try modelContext.save()
    }
}
