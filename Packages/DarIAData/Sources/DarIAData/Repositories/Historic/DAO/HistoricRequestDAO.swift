import Foundation

/// Sendable copy of the data to store, built from HistoricRequestProtocol. Internal to DarIAData.
/// It carries the data into HistoricStore, which turns it into a HistoricEntity.
struct HistoricRequestDAO: Sendable {
    let id: UUID
    let title: String
    let snippet: String
    let providerID: String
    let updatedAt: Date

    init(_ request: some HistoricRequestProtocol) {
        id = request.id
        title = request.title
        snippet = request.snippet
        providerID = request.providerID
        updatedAt = request.updatedAt
    }
}
