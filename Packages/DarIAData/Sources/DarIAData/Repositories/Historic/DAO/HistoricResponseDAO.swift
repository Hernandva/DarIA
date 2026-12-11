import Foundation

/// Sendable copy of a stored record, built from HistoricEntity. Internal to DarIAData:
/// the app only sees HistoricResponseProtocol.
struct HistoricResponseDAO: Sendable, HistoricResponseProtocol {
    let id: UUID
    let summary: String
    let updatedAt: Date
    let storedMessages: [HistoricMessageDAO]

    var messages: [any HistoricMessageProtocol] {
        storedMessages
    }

    init(_ entity: HistoricEntity) {
        id = entity.id
        summary = entity.summary
        updatedAt = entity.updatedAt
        storedMessages = HistoricMessageDAO.decoded(entity.messagesData)
    }
}
