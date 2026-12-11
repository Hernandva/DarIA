import Foundation

/// Sendable copy of the data to store, built from HistoricRequestProtocol. Internal to DarIAData.
/// It carries the data into HistoricStore, which turns it into a HistoricEntity.
struct HistoricRequestDAO: Sendable {
    init(_ request: some HistoricRequestProtocol) {
        // Copy the fields of the request protocol.
    }
}
