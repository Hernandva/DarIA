import DarIAUI
import PhotosUI
import SwiftUI

struct ChatView: View {
    @State private var viewModel: ChatViewModel
    @State private var isPickingPhoto = false
    @State private var pickedPhoto: PhotosPickerItem?
    @State private var isComposerFocused = false

    /// Receives only the container and resolves the view model from it.
    init(dependencies: ChatDependencies) {
        _viewModel = State(initialValue: dependencies.resolveViewModel())
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DSColor.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                DSChatComposer(
                    message: $viewModel.draft,
                    texts: composerTexts,
                    isSendEnabled: viewModel.canSend,
                    onAttach: { isPickingPhoto = true },
                    onSend: { viewModel.send() }
                )
                .attachment(draftAttachment)
                .accessory(providerPicker)
                .focus($isComposerFocused)
            }
            .photosPicker(isPresented: $isPickingPhoto, selection: $pickedPhoto, matching: .images)
            .task(id: pickedPhoto) { await loadPickedPhoto() }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .task { await viewModel.load() }
    }
}

private extension ChatView {
    @ViewBuilder
    var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView()
        case .loaded:
            conversation
        case .failed(let message):
            DSText(message, style: .footnote, color: DSColor.destructive)
                .padding(DSSpacing.medium)
        }
    }

    var conversation: some View {
        ScrollView {
            LazyVStack(spacing: DSSpacing.xSmall) {
                DSChatTimestamp(day: dayText, time: viewModel.startedAt.formatted(date: .omitted, time: .shortened))
                ForEach(viewModel.messages) { message in
                    row(for: message)
                        .padding(.top, viewModel.startsGroup(message) ? DSSpacing.small : 0)
                }
                if let failure = viewModel.attachmentFailure {
                    DSChatNotice(Self.text(for: failure))
                        .padding(.top, DSSpacing.small)
                }
                if viewModel.isReplying {
                    DSChatTypingIndicator().localized("chat.typing")
                        .padding(.top, DSSpacing.small)
                }
            }
            .padding(.horizontal, DSSpacing.space3)
            .padding(.vertical, DSSpacing.medium)
        }
        .defaultScrollAnchor(.bottom)
        .defaultScrollAnchor(.bottom, for: .sizeChanges)
        .scrollDismissesKeyboard(.interactively)
    }

    @ViewBuilder
    func row(for message: ChatViewData.Message) -> some View {
        let role: DSChatRole = message.sender == .user ? .outgoing : .incoming
        VStack(spacing: DSSpacing.xSmall) {
            if let image = message.imageData.flatMap(Self.image(from:)) {
                DSChatAttachment(image: image, role: role)
                    .localized("chat.attachment.image")
            }
            if let failure = message.failure {
                DSChatNotice(Self.text(for: failure))
            } else if !message.text.isEmpty {
                DSChatBubble(message.text, role: role)
            }
            if message.id == viewModel.lastUserMessageID, message.isDelivered {
                DSChatStatus().localized("chat.status.delivered")
            }
            if let provider = message.answeredBy {
                DSChatStatus(Self.answeredByText(provider), role: .incoming)
            }
        }
    }

    @ToolbarContentBuilder
    var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            DSIconButton(systemImage: "line.3.horizontal", value: ChatCoordinator.Route.historic)
                .localized("chat.history")
                // Closes the keyboard before Historic opens, so it does not stay up over the history.
                .simultaneousGesture(TapGesture().onEnded { isComposerFocused = false })
        }
        .sharedBackgroundVisibility(.hidden)
        ToolbarItem(placement: .principal) {
            DSText(style: .navTitle).localized("chat.title")
        }
        ToolbarItem(placement: .topBarTrailing) {
            DSIconButton(systemImage: "square.and.pencil") { viewModel.startNewChat() }
                .localized("chat.newChat")
        }
        .sharedBackgroundVisibility(.hidden)
    }

    /// Badge of the selected provider, to the right of the message field. It opens ProviderSelector.
    @ViewBuilder
    var providerPicker: some View {
        if let connection = viewModel.connection {
            DSBadgePicker(
                Self.badge(for: connection),
                accessibilityLabel: connectionAccessibilityText,
                value: ChatCoordinator.Route.providerSelector
            )
        }
    }

    static func badge(for connection: ChatViewData.Connection) -> DSBadge {
        guard connection.kind != .automatic else { return DSBadge(systemImage: "sparkles", tint: .cobalt) }
        return DSBadge(connection.initial, tint: tint(for: connection.badgeColor))
    }

    static func answeredByText(_ provider: ChatViewData.Connection) -> String {
        String(format: String(localized: "chat.answeredBy"), provider.name)
    }

    static func tint(for color: ChatViewData.BadgeColor) -> DSBadge.Tint {
        switch color {
        case .mustard: .mustard
        case .cobalt: .cobalt
        case .moss: .moss
        case .mahogany: .mahogany
        }
    }

    var draftAttachment: DSChatComposerAttachment? {
        guard let image = viewModel.draftImage.flatMap(Self.image(from:)) else { return nil }
        return DSChatComposerAttachment(
            image: image,
            removeLabel: String(localized: "chat.composer.removeImage"),
            onRemove: { viewModel.removeDraftImage() }
        )
    }

    /// Loads the photo picked in the photo picker and hands it to the view model.
    func loadPickedPhoto() async {
        guard let pickedPhoto else { return }
        if let data = try? await pickedPhoto.loadTransferable(type: Data.self) {
            await viewModel.attachImage(data)
        } else {
            viewModel.reportUnreadableImage()
        }
        self.pickedPhoto = nil
    }

    static func image(from data: Data) -> Image? {
        UIImage(data: data).map(Image.init(uiImage:))
    }

    var composerTexts: DSChatComposerTexts {
        DSChatComposerTexts(
            placeholder: String(localized: "chat.composer.placeholder"),
            attachLabel: String(localized: "chat.composer.attach"),
            sendLabel: String(localized: "chat.composer.send")
        )
    }

    var dayText: String {
        let date = viewModel.startedAt
        guard !Calendar.current.isDateInToday(date) else { return String(localized: "chat.today") }
        return date.formatted(date: .abbreviated, time: .omitted)
    }

    var connectionText: String {
        guard let connection = viewModel.connection else { return "" }
        let kind = switch connection.kind {
        case .cloud: String(localized: "chat.connection.cloud")
        case .local: String(localized: "chat.connection.local")
        case .device: String(localized: "chat.connection.device")
        case .automatic: ""
        }
        guard connection.kind != .automatic else { return String(localized: "chat.connection.automatic") }
        return "\(connection.name) · \(kind)"
    }

    var connectionAccessibilityText: String {
        let format = String(localized: "chat.connection.accessibility")
        return String(format: format, connectionText)
    }

    static func text(for failure: ChatViewData.ReplyFailure) -> String {
        String(localized: String.LocalizationValue(key(for: failure)))
    }

    static func key(for failure: ChatViewData.ReplyFailure) -> String {
        switch failure {
        case .modelUnavailable(let unavailability): key(for: unavailability)
        case .contentRejected: "chat.error.contentRejected"
        case .conversationTooLong: "chat.error.conversationTooLong"
        case .unsupportedLanguage: "chat.error.unsupportedLanguage"
        case .imagesNotSupported: "chat.error.imagesNotSupported"
        case .imageUnreadable: "chat.error.imageUnreadable"
        case .missingAPIKey, .authenticationFailed, .invalidAPIKey, .quotaExceeded, .insufficientCredit,
             .connectionFailed, .modelOverloaded:
            accessKey(for: failure)
        case .unknown: "chat.error.unknown"
        }
    }

    /// Texts of the failures of providers reached over the network with an API key.
    static func accessKey(for failure: ChatViewData.ReplyFailure) -> String {
        switch failure {
        case .missingAPIKey: "chat.error.missingAPIKey"
        case .authenticationFailed: "chat.error.authenticationFailed"
        case .invalidAPIKey: "chat.error.invalidAPIKey"
        case .quotaExceeded: "chat.error.quotaExceeded"
        case .insufficientCredit: "chat.error.insufficientCredit"
        case .modelOverloaded: "chat.error.modelOverloaded"
        default: "chat.error.connectionFailed"
        }
    }

    static func key(for unavailability: ChatViewData.ModelUnavailability) -> String {
        switch unavailability {
        case .deviceNotEligible: "chat.error.deviceNotEligible"
        case .modelDisabled: "chat.error.modelDisabled"
        case .modelNotReady: "chat.error.modelNotReady"
        }
    }
}

#Preview {
    NavigationStack {
        ChatCoordinator().start()
    }
}
