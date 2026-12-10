import SwiftUI

/// Entry point of the ProviderSelector feature.
/// Builds the view through `ProviderSelectorDependencies` and resolves the routes to the features opened from it.
@MainActor
final class ProviderSelectorCoordinator: Coordinator {
    /// One case per feature that can be opened from ProviderSelector.
    enum Route: Hashable {
        // @codegen:routes
    }

    private let dependencies: ProviderSelectorDependencies

    init(dependencies: ProviderSelectorDependencies = ProviderSelectorDependencies()) {
        self.dependencies = dependencies
    }

    func start() -> some View {
        ProviderSelectorView(dependencies: dependencies)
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
