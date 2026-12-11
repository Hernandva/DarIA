import SwiftUI

/// Entry point of the Historic feature.
/// Builds the view through `HistoricDependencies` and resolves the routes to the features opened from it.
@MainActor
final class HistoricCoordinator: Coordinator {
    /// One case per feature that can be opened from Historic.
    enum Route: Hashable {
        // @codegen:routes
    }

    private let dependencies: HistoricDependencies

    init(dependencies: HistoricDependencies = HistoricDependencies()) {
        self.dependencies = dependencies
    }

    func start() -> some View {
        HistoricView(dependencies: dependencies)
            .navigationDestination(for: Route.self) { route in
                self.destination(for: route)
            }
    }

    func destination(for route: Route) -> AnyView {
        switch route {
        // @codegen:destinations
        }
    }
}
