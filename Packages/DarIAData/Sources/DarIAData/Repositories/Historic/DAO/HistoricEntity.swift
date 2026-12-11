import Foundation
import SwiftData

/// SwiftData model of a stored conversation. Internal to DarIAData: it never leaves HistoricStore.
/// New attributes get a default value, so stores written by earlier versions migrate by themselves.
@Model
final class HistoricEntity {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var summary: String = ""
    var updatedAt: Date
    /// Messages of the conversation, a JSON list of `HistoricMessageDAO`.
    var messagesData = Data()

    init(_ request: HistoricRequestDAO) {
        id = request.id
        createdAt = .now
        summary = request.summary
        updatedAt = request.updatedAt
        messagesData = HistoricMessageDAO.encoded(request.messages)
    }
}
