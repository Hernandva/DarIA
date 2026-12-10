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
                sections
            case .failed:
                DSText(style: .footnote, color: DSColor.destructive).localized("providerSelector.error.load")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .sheet(item: keyEntry) { provider in
            ProviderSelectorAPIKeySheet(viewModel: viewModel, provider: provider)
        }
        .alert(
            String(localized: "providerSelector.addUnavailable.title"),
            isPresented: $viewModel.isShowingAddUnavailable
        ) {
            Button(String(localized: "providerSelector.addUnavailable.ok"), role: .cancel) {}
        } message: {
            Text(forKey: "providerSelector.addUnavailable.message", value: "Coming soon.")
        }
        .task { await viewModel.load() }
    }
}

private extension ProviderSelectorView {
    var sections: some View {
        VStack(alignment: .leading, spacing: DSSpacing.xLarge) {
            if viewModel.saveFailed {
                DSText(style: .footnote, color: DSColor.destructive).localized("providerSelector.error.save")
            }
            ForEach(viewModel.sections) { section in
                VStack(alignment: .leading, spacing: DSSpacing.small) {
                    DSSectionHeader().localized(Self.headerKey(for: section.location))
                    if section.location.acceptsNewProviders {
                        DSListGroup(section.providers, separatorInset: .badge) { provider in
                            row(for: provider)
                        } lastRow: {
                            DSListAddRow { viewModel.addProvider(in: section.location) }
                                .localized("providerSelector.addMachine")
                        }
                    } else {
                        DSListGroup(section.providers, separatorInset: .badge) { provider in
                            row(for: provider)
                        }
                    }
                    DSText(style: .caption).localized(Self.footerKey(for: section.location))
                        .padding(.horizontal, DSSpacing.medium)
                }
            }
        }
    }

    func row(for provider: ProviderSelectorViewData.Provider) -> some View {
        Button {
            viewModel.choose(provider)
        } label: {
            DSListRow(
                Self.name(of: provider),
                badge: Self.badge(for: provider),
                value: Self.status(of: provider),
                isSelected: viewModel.isSelected(provider)
            )
        }
        .buttonStyle(.plain)
        .contextMenu {
            if provider.hasAPIKey {
                Button(String(localized: "providerSelector.menu.changeKey"), systemImage: "key") {
                    viewModel.openKeyEntry(for: provider)
                }
                Button(String(localized: "providerSelector.menu.deleteKey"), systemImage: "trash", role: .destructive) {
                    Task { await viewModel.deleteAPIKey(of: provider) }
                }
            }
        }
    }

    /// Opens the API key sheet for `viewModel.keyEntry`; swiping it down closes it.
    var keyEntry: Binding<ProviderSelectorViewData.Provider?> {
        Binding(get: { viewModel.keyEntry }, set: { if $0 == nil { viewModel.closeKeyEntry() } })
    }

    /// «Add» while a provider still needs its API key, «Connected» once it has one.
    static func status(of provider: ProviderSelectorViewData.Provider) -> String? {
        guard provider.requiresAPIKey else { return nil }
        let key = provider.hasAPIKey ? "providerSelector.status.connected" : "providerSelector.status.add"
        return String(localized: String.LocalizationValue(key))
    }

    @ToolbarContentBuilder
    var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            DSBarButton { Task { await save() } }
                .localized("providerSelector.save")
                .disabled(!viewModel.hasChanges || viewModel.isSaving)
        }
        .sharedBackgroundVisibility(.hidden)
    }

    /// Saves the choice and goes back to the conversation, which now uses this provider.
    func save() async {
        if await viewModel.save() {
            dismiss()
        }
    }

    static func headerKey(for location: ProviderSelectorViewData.Location) -> String {
        switch location {
        case .automatic: "providerSelector.section.automatic"
        case .device: "providerSelector.section.device"
        case .cloud: "providerSelector.section.cloud"
        case .local: "providerSelector.section.local"
        }
    }

    static func footerKey(for location: ProviderSelectorViewData.Location) -> String {
        switch location {
        case .automatic: "providerSelector.footer.automatic"
        case .device: "providerSelector.footer.device"
        case .cloud: "providerSelector.footer.cloud"
        case .local: "providerSelector.footer.local"
        }
    }

    static func name(of provider: ProviderSelectorViewData.Provider) -> String {
        provider.isAutomatic ? String(localized: "providerSelector.automatic.name") : provider.name
    }

    static func badge(for provider: ProviderSelectorViewData.Provider) -> DSBadge {
        guard !provider.isAutomatic else { return DSBadge(systemImage: "sparkles", tint: .cobalt) }
        return DSBadge(provider.initial, tint: tint(for: provider.badgeColor))
    }

    static func tint(for color: ProviderSelectorViewData.BadgeColor) -> DSBadge.Tint {
        switch color {
        case .mustard: .mustard
        case .cobalt: .cobalt
        case .moss: .moss
        case .mahogany: .mahogany
        }
    }
}

#Preview {
    NavigationStack {
        ProviderSelectorCoordinator().start()
    }
}
