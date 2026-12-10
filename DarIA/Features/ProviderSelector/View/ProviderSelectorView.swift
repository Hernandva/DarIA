import DarIAUI
import SwiftUI

struct ProviderSelectorView: View {
    @State private var viewModel: ProviderSelectorViewModel
    @Environment(\.dismiss) private var dismiss

    /// Receives only the container and resolves the view model from it.
    init(dependencies: ProviderSelectorDependencies) {
        _viewModel = State(initialValue: dependencies.resolveViewModel())
    }

    var body: some View {
        DSScreen {
            DSText(style: .largeTitle).localized("providerSelector.title")

            switch viewModel.state {
            case .idle, .loading:
                ProgressView()
            case .loaded:
                providerList
            case .failed:
                DSText(style: .footnote, color: DSColor.destructive).localized("providerSelector.error.load")
            }
        }
        .task { await viewModel.load() }
    }
}

private extension ProviderSelectorView {
    var providerList: some View {
        VStack(alignment: .leading, spacing: DSSpacing.small) {
            DSSectionHeader().localized("providerSelector.section")
            VStack(spacing: 0) {
                ForEach(viewModel.options) { provider in
                    Button {
                        Task { await choose(provider) }
                    } label: {
                        DSListRow(
                            provider.name,
                            subtitle: Self.locationText(for: provider.location),
                            isSelected: viewModel.isSelected(provider)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(selectionText(for: provider))
                }
            }
            if viewModel.saveFailed {
                DSText(style: .footnote, color: DSColor.destructive).localized("providerSelector.error.save")
            }
        }
    }

    /// Saves the choice and goes back to the conversation, which now uses this provider.
    func choose(_ provider: ProviderSelectorViewData.Provider) async {
        if await viewModel.select(provider) {
            dismiss()
        }
    }

    /// Tells VoiceOver which row is the selected provider, since the checkmark is hidden from it.
    func selectionText(for provider: ProviderSelectorViewData.Provider) -> String {
        viewModel.isSelected(provider) ? String(localized: "providerSelector.selected") : ""
    }

    static func locationText(for location: ProviderSelectorViewData.Location) -> String {
        switch location {
        case .device: String(localized: "providerSelector.location.device")
        case .local: String(localized: "providerSelector.location.local")
        case .cloud: String(localized: "providerSelector.location.cloud")
        }
    }
}

#Preview {
    NavigationStack {
        ProviderSelectorCoordinator().start()
    }
}
