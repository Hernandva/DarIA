import Foundation
import DarIAData

protocol HistoricUseCaseProtocol: Sendable {
    /// Returns only the data of the response. The view model adds it to its `HistoricViewData`.
    func execute() async throws -> HistoricViewData.Content
}

/// Business logic of Historic: reads the Historic repository, stored on the device, and returns only the data of
/// its response, mapped out of the DarIAData types. If the screen also writes data, add a use case that calls
/// `repository.save(_:)` with a type that conforms to HistoricRequestProtocol.
struct HistoricUseCase: HistoricUseCaseProtocol {
    private let repository: any HistoricRepositoryProtocol

    /// Receives only the container and resolves what it needs from it.
    /// `HistoricDependencies` lives on the main actor, so this init does too.
    @MainActor
    init(dependencies: HistoricDependencies) {
        self.repository = dependencies.resolveRepository()
    }

    func execute() async throws -> HistoricViewData.Content {
        let response = try await repository.fetchAll()
        return Self.content(from: response)
    }
}

private extension HistoricUseCase {
    /// Maps the fields of the Historic response into the data the view model adds to its ViewData.
    static func content(from response: [any HistoricResponseProtocol]) -> HistoricViewData.Content {
        HistoricViewData.Content()
    }
}
