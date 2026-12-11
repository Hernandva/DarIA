import Foundation
import SwiftData

/// Runs the SwiftData work on its own actor. Only Sendable DAOs cross its boundary, never the @Model entities.
@ModelActor
actor HistoricStore {
    func fetchAll() throws -> [HistoricResponseDAO] {
        let descriptor = FetchDescriptor<HistoricEntity>(sortBy: [SortDescriptor(\.createdAt)])
        return try modelContext.fetch(descriptor).map(HistoricResponseDAO.init)
    }

    func insert(_ request: HistoricRequestDAO) throws {
        modelContext.insert(HistoricEntity(request))
        try modelContext.save()
    }

    func deleteAll() throws {
        try modelContext.delete(model: HistoricEntity.self)
        try modelContext.save()
    }
}
