import Foundation

/// Sendable copy of the data to store, built from HistoricRequestProtocol. Internal to DarIAData.
/// It carries the data into HistoricStore, which turns it into a HistoricEntity.
struct HistoricRequestDAO: Sendable {
    let id: UUID
    let summary: String
    let updatedAt: Date
    let messages: [HistoricMessageDAO]

    init(_ request: some HistoricRequestProtocol) {
        id = request.id
        summary = request.summary
        updatedAt = request.updatedAt
        messages = request.messages.map(HistoricMessageDAO.init)
    }
}
