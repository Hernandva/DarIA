import DarIAUI
import SwiftUI

/// Bottom sheet where the user pastes the API key of a provider before choosing it.
struct ProviderSelectorAPIKeySheet: View {
    @Bindable var viewModel: ProviderSelectorViewModel
    let provider: ProviderSelectorViewData.Provider
    @Environment(\.openURL) private var openURL

    var body: some View {
        DSScreen {
            DSText(title, style: .title)
            if let site = provider.apiKeySite {
                DSText(message(site: site), style: .body)
            }
            DSTextField(value: $viewModel.apiKeyDraft, isSecure: true)
                .localized("providerSelector.keySheet.placeholder")
            DSText(style: .caption).localized("providerSelector.keySheet.footer")
            if viewModel.keySaveFailed {
                DSText(style: .footnote, color: DSColor.destructive).localized("providerSelector.keySheet.error")
            }
            DSButton { Task { await viewModel.saveAPIKey() } }
                .localized("providerSelector.keySheet.save")
                .disabled(!viewModel.canSaveAPIKey)
            if let url = provider.apiKeyURL {
                DSButton(style: .secondary) { openURL(url) }
                    .localized("providerSelector.keySheet.getKey")
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DSColor.background)
    }
}

private extension ProviderSelectorAPIKeySheet {
    var title: String {
        String(format: String(localized: "providerSelector.keySheet.title"), provider.name)
    }

    func message(site: String) -> String {
        String(format: String(localized: "providerSelector.keySheet.message"), site)
    }
}
