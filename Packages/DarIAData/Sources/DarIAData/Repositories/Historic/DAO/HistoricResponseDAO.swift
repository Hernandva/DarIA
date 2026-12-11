import Foundation

/// Sendable copy of a stored record, built from HistoricEntity. Internal to DarIAData:
/// the app only sees HistoricResponseProtocol.
struct HistoricResponseDAO: Sendable, HistoricResponseProtocol {
    let id: UUID
    let title: String
    let snippet: String
    let providerID: String
    let updatedAt: Date

    init(_ entity: HistoricEntity) {
        id = entity.id
        title = entity.title
        snippet = entity.snippet
        providerID = entity.providerID
        updatedAt = entity.updatedAt
    }
}
