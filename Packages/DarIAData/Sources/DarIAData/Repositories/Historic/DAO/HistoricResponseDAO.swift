import Foundation

/// Sendable copy of a stored record, built from HistoricEntity. Internal to DarIAData:
/// the app only sees HistoricResponseProtocol.
struct HistoricResponseDAO: Sendable, HistoricResponseProtocol {
    init(_ entity: HistoricEntity) {
        // Copy the fields of the entity.
    }
}
