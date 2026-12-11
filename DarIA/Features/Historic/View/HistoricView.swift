import DarIAUI
import SwiftUI

struct HistoricView: View {
    @State private var viewModel: HistoricViewModel

    /// Receives only the container and resolves the view model from it.
    init(dependencies: HistoricDependencies) {
        _viewModel = State(initialValue: dependencies.resolveViewModel())
    }

    var body: some View {
        DSScreen {
            DSText(style: .largeTitle).localized("historic.title")

            switch viewModel.state {
            case .idle, .loading:
                ProgressView()
            case .loaded:
                // Compose the screen with DarIAUI components fed by `viewModel.viewData`.
                EmptyView()
            case .failed(let message):
                DSText(message, style: .footnote, color: DSColor.destructive)
            }
        }
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack {
        HistoricCoordinator().start()
    }
}
