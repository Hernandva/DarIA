import Foundation
import Observation

@MainActor
@Observable
final class HistoricViewModel {
    enum State: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    private(set) var state: State = .idle
    /// Data of the screen. Each use case result updates only its own field.
    private(set) var viewData = HistoricViewData()

    private let useCase: any HistoricUseCaseProtocol

    /// Receives only the container and resolves what it needs from it.
    init(dependencies: HistoricDependencies) {
        self.useCase = dependencies.resolveUseCase()
    }

    func load() async {
        state = .loading
        do {
            viewData.content = try await useCase.execute()
            state = .loaded
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
