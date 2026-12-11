import Foundation
import SwiftData

/// SwiftData model of a stored Historic record. Internal to DarIAData: it never leaves HistoricStore.
@Model
final class HistoricEntity {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var title: String
    var snippet: String
    var providerID: String
    var updatedAt: Date

    init(_ request: HistoricRequestDAO) {
        id = request.id
        createdAt = .now
        title = request.title
        snippet = request.snippet
        providerID = request.providerID
        updatedAt = request.updatedAt
    }
}
