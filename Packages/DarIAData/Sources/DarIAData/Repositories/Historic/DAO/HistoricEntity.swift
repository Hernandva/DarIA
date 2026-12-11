import Foundation
import SwiftData

/// SwiftData model of a stored Historic record. Internal to DarIAData: it never leaves HistoricStore.
@Model
final class HistoricEntity {
    var createdAt: Date

    init(_ request: HistoricRequestDAO) {
        createdAt = .now
        // Copy the fields of the request DAO into stored properties.
    }
}
