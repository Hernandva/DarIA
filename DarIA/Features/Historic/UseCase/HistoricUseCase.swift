import DarIAData
import Foundation

protocol HistoricUseCaseProtocol: Sendable {
    /// Returns the saved conversations, most recent first, each in the period of the history it falls in.
    func execute() async throws -> [HistoricViewData.Conversation]
    /// Removes a conversation from the history.
    func delete(id: UUID) async throws
}

/// Business logic of Historic: reads the past conversations stored on the device with the Historic repository and
/// maps them out of the DarIAData types.
struct HistoricUseCase: HistoricUseCaseProtocol {
    private let repository: any HistoricRepositoryProtocol

    /// Receives only the container and resolves what it needs from it.
    /// `HistoricDependencies` lives on the main actor, so this init does too.
    @MainActor
    init(dependencies: HistoricDependencies) {
        self.repository = dependencies.resolveRepository()
    }

    func execute() async throws -> [HistoricViewData.Conversation] {
        let response = try await repository.fetchAll()
        let now = Date()
        return response
            .sorted { $0.updatedAt > $1.updatedAt }
            .map { Self.conversation(from: $0, now: now) }
    }

    func delete(id: UUID) async throws {
        try await repository.delete(id: id)
    }
}

private extension HistoricUseCase {
    /// How the history shows the provider that answered.
    struct Provider {
        let name: String
        let initial: String
        let color: HistoricViewData.BadgeColor
    }

    static func conversation(from response: any HistoricResponseProtocol, now: Date) -> HistoricViewData.Conversation {
        let provider = provider(for: response.providerID)
        return HistoricViewData.Conversation(
            id: response.id,
            title: response.title,
            snippet: response.snippet,
            providerName: provider.name,
            initial: provider.initial,
            badgeColor: provider.color,
            updatedAt: response.updatedAt,
            period: period(of: response.updatedAt, now: now)
        )
    }

    /// Name, initial and badge color of a provider, the same ones Chat shows. A provider the app no longer knows
    /// keeps its stored identifier as its name.
    static func provider(for providerID: String) -> Provider {
        switch ChatProvider.Kind(rawValue: providerID) {
        case .appleIntelligence: Provider(name: "Apple Intelligence", initial: "A", color: .mahogany)
        case .gemini: Provider(name: "Gemini", initial: "G", color: .moss)
        case .claude: Provider(name: "Claude", initial: "C", color: .mustard)
        case nil: Provider(name: providerID, initial: String(providerID.prefix(1)).uppercased(), color: .cobalt)
        }
    }

    static func period(of date: Date, now: Date) -> HistoricViewData.Period {
        let calendar = Calendar.current
        if calendar.isDate(date, inSameDayAs: now) { return .today }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return .yesterday
        }
        if calendar.isDate(date, equalTo: now, toGranularity: .weekOfYear) { return .thisWeek }
        return .earlier
    }
}
