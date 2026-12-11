import Foundation
import SwiftData

/// Public API of the Historic local repository. Features depend on this protocol, never on the concrete class.
public protocol HistoricRepositoryProtocol: Sendable {
    /// Every stored conversation, oldest first.
    func fetchAll() async throws -> [any HistoricResponseProtocol]
    /// The stored conversation with this `id`, or `nil` when there is none.
    func fetch(id: UUID) async throws -> (any HistoricResponseProtocol)?
    /// Inserts a new record, or replaces the stored one with the same `id`.
    func save(_ request: some HistoricRequestProtocol) async throws
    /// Removes the record with this `id`. Does nothing when there is none.
    func delete(id: UUID) async throws
    /// Removes every record.
    func deleteAll() async throws
}

/// Keeps Historic records on the device with SwiftData, through `Local/HistoricStore`.
/// Flow: HistoricRequestProtocol -> HistoricRequestDAO -> HistoricEntity (@Model)
///       -> HistoricResponseDAO -> HistoricResponseProtocol.
public final class HistoricRepository: HistoricRepositoryProtocol {
    private static let sharedContainer = newContainer(inMemory: false)

    private let container: ModelContainer

    /// - Parameter inMemory: `true` keeps the records in memory only, for previews and tests.
    public init(inMemory: Bool = false) {
        container = inMemory ? Self.newContainer(inMemory: true) : Self.sharedContainer
    }

    public func fetchAll() async throws -> [any HistoricResponseProtocol] {
        try await HistoricStore(modelContainer: container).fetchAll()
    }

    public func fetch(id: UUID) async throws -> (any HistoricResponseProtocol)? {
        try await HistoricStore(modelContainer: container).fetch(id: id)
    }

    public func save(_ request: some HistoricRequestProtocol) async throws {
        try await HistoricStore(modelContainer: container).insert(HistoricRequestDAO(request))
    }

    public func delete(id: UUID) async throws {
        try await HistoricStore(modelContainer: container).delete(id: id)
    }

    public func deleteAll() async throws {
        try await HistoricStore(modelContainer: container).deleteAll()
    }
}

private extension HistoricRepository {
    /// Each repository has its own store file, named after it.
    static func newContainer(inMemory: Bool) -> ModelContainer {
        let configuration = ModelConfiguration("Historic", isStoredInMemoryOnly: inMemory)
        do {
            return try ModelContainer(for: HistoricEntity.self, configurations: configuration)
        } catch {
            fatalError("Could not create the Historic SwiftData container: \(error)")
        }
    }
}
