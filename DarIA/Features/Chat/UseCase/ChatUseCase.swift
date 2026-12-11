import DarIAData
import Foundation
import ImageIO
import UniformTypeIdentifiers

protocol ChatUseCaseProtocol: Sendable {
    /// Returns a new, empty conversation with the selected provider.
    func execute() async throws -> ChatViewData.Conversation
    /// Returns the connection of the selected provider, which may have changed in ProviderSelector, or the
    /// automatic connection when the user lets the app choose.
    func connection() async throws -> ChatViewData.Connection
    /// Returns the reply of the connection to the last message of `messages`. With the automatic connection it
    /// first chooses the provider from what the message asks for, and sets it in `answeredBy`.
    /// Throws `ChatViewData.ReplyFailure` when the model cannot answer.
    func reply(
        to messages: [ChatViewData.Message],
        connection: ChatViewData.Connection
    ) async throws -> ChatViewData.Message
    /// Turns a picked image into the scaled-down JPEG the chat shows and sends.
    /// Throws `ChatViewData.ReplyFailure.imageUnreadable` when the data is not an image.
    func prepareImage(_ data: Data) async throws -> Data
}

/// Request sent to the Chat repository.
struct ChatRequest: ChatRequestProtocol {
    let provider: ChatProvider
    let messages: [any ChatMessageProtocol]
}

/// One message of `ChatRequest`.
struct ChatRequestMessage: ChatMessageProtocol {
    let role: ChatRole
    let text: String
    let imageData: Data?
}

/// Business logic of Chat: talks to the Chat repository through its public API. The screen never knows which
/// model answers: it only holds the connection, and this use case turns it into the provider of the request.
struct ChatUseCase: ChatUseCaseProtocol {
    private let repository: any ChatRepositoryProtocol
    private let providersRepository: any ProvidersRepositoryProtocol

    /// Receives only the container and resolves what it needs from it.
    /// `ChatDependencies` lives on the main actor, so this init does too.
    @MainActor
    init(dependencies: ChatDependencies) {
        self.repository = dependencies.resolveRepository()
        self.providersRepository = dependencies.resolveProvidersRepository()
    }

    func execute() async throws -> ChatViewData.Conversation {
        try await ChatViewData.Conversation(connection: connection(), startedAt: Date(), messages: [])
    }

    func connection() async throws -> ChatViewData.Connection {
        let response = try await providersRepository.fetch()
        guard !response.isAutomatic else { return Self.automaticConnection }
        return Self.connection(for: ChatProvider(kind: response.selected))
    }

    func reply(
        to messages: [ChatViewData.Message],
        connection: ChatViewData.Connection
    ) async throws -> ChatViewData.Message {
        let requestMessages = Self.requestMessages(from: messages)
        let isAutomatic = connection.kind == .automatic
        let kind = isAutomatic
            ? await route(requestMessages)
            : ChatProvider.Kind(rawValue: connection.providerID)
        guard let kind else { throw ChatViewData.ReplyFailure.unknown }
        let request = ChatRequest(provider: ChatProvider(kind: kind), messages: requestMessages)
        do {
            let response = try await repository.send(request)
            return ChatViewData.Message(
                id: UUID(),
                sender: .assistant,
                text: response.text,
                isDelivered: true,
                answeredBy: isAutomatic ? Self.connection(for: ChatProvider(kind: kind)) : nil,
                providerID: kind.rawValue
            )
        } catch let error as ChatRepositoryError {
            throw Self.failure(from: error)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw ChatViewData.ReplyFailure.unknown
        }
    }

    func prepareImage(_ data: Data) async throws -> Data {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, Self.thumbnailOptions as CFDictionary),
              let jpeg = Self.jpegData(from: image) else {
            throw ChatViewData.ReplyFailure.imageUnreadable
        }
        return jpeg
    }
}

extension ChatUseCase {
    /// Connection of a provider, with the name and badge Chat shows. ChatHistoryUseCase uses it too.
    static func connection(for provider: ChatProvider) -> ChatViewData.Connection {
        switch provider.kind {
        case .appleIntelligence:
            ChatViewData.Connection(
                providerID: provider.kind.rawValue,
                name: "Apple Intelligence",
                kind: .device,
                initial: "A",
                badgeColor: .mahogany
            )
        case .gemini:
            ChatViewData.Connection(
                providerID: provider.kind.rawValue,
                name: "Gemini",
                kind: .cloud,
                initial: "G",
                badgeColor: .moss
            )
        case .claude:
            ChatViewData.Connection(
                providerID: provider.kind.rawValue,
                name: "Claude",
                kind: .cloud,
                initial: "C",
                badgeColor: .mustard
            )
        }
    }
}

private extension ChatUseCase {
    static let automaticConnection = ChatViewData.Connection(
        providerID: ChatViewData.Connection.automaticID,
        name: "",
        kind: .automatic,
        initial: "",
        badgeColor: .cobalt
    )

    /// Provider for the last message, when the connection is automatic:
    /// - small talk and simple questions go to Apple Intelligence, on the device;
    /// - questions that need the internet or careful reasoning, and images, go to the cloud: Claude, which can
    ///   search the web, or Gemini when only Gemini has an API key.
    /// When the message cannot be classified (Apple Intelligence off or not supported), the cloud answers.
    /// With no API key saved, Apple Intelligence answers everything.
    func route(_ messages: [any ChatMessageProtocol]) async -> ChatProvider.Kind {
        let cloud = await cloudProviderWithKey()
        let fallback = cloud ?? .appleIntelligence
        if messages.last?.imageData != nil { return fallback }
        guard let kind = try? await repository.classify(messages) else { return fallback }
        return switch kind {
        case .smallTalk, .simple: .appleIntelligence
        case .needsWeb, .complex: fallback
        }
    }

    /// First cloud provider, in order of preference, whose API key the user saved. Never asks for Face ID.
    func cloudProviderWithKey() async -> ChatProvider.Kind? {
        for kind in Self.cloudPreference where (try? await providersRepository.hasAPIKey(for: kind)) == true {
            return kind
        }
        return nil
    }

    /// Claude first: it searches the web, Gemini does not.
    static let cloudPreference: [ChatProvider.Kind] = [.claude, .gemini]

    /// Longest side of the images kept in the conversation, in pixels.
    static let maxImageSide = 1024
    static let jpegQuality = 0.8

    static var thumbnailOptions: [CFString: Any] {
        [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxImageSide
        ]
    }

    static func jpegData(from image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        let options = [kCGImageDestinationLossyCompressionQuality: jpegQuality] as CFDictionary
        CGImageDestinationAddImage(destination, image, options)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    /// Messages of the conversation with text or an image, without failures.
    static func requestMessages(from messages: [ChatViewData.Message]) -> [any ChatMessageProtocol] {
        messages
            .filter { $0.failure == nil && (!$0.text.isEmpty || $0.imageData != nil) }
            .map {
                ChatRequestMessage(
                    role: $0.sender == .user ? .user : .assistant,
                    text: $0.text,
                    imageData: $0.imageData
                )
            }
    }

    static func failure(from error: ChatRepositoryError) -> ChatViewData.ReplyFailure {
        switch error {
        case .providerUnavailable(let reason): .modelUnavailable(unavailability(from: reason))
        case .contentRejected: .contentRejected
        case .conversationTooLong: .conversationTooLong
        case .unsupportedLanguage: .unsupportedLanguage
        case .imagesNotSupported: .imagesNotSupported
        case .missingAPIKey, .authenticationFailed, .invalidAPIKey, .quotaExceeded, .insufficientCredit,
             .connectionFailed, .providerOverloaded:
            accessFailure(from: error)
        case .unsupportedProvider, .missingQuestion: .unknown
        }
    }

    /// Failures of providers reached over the network with an API key.
    static func accessFailure(from error: ChatRepositoryError) -> ChatViewData.ReplyFailure {
        switch error {
        case .missingAPIKey: .missingAPIKey
        case .authenticationFailed: .authenticationFailed
        case .invalidAPIKey: .invalidAPIKey
        case .quotaExceeded: .quotaExceeded
        case .insufficientCredit: .insufficientCredit
        case .providerOverloaded: .modelOverloaded
        default: .connectionFailed
        }
    }

    static func unavailability(from reason: ChatUnavailableReason) -> ChatViewData.ModelUnavailability {
        switch reason {
        case .deviceNotEligible: .deviceNotEligible
        case .notEnabled: .modelDisabled
        case .modelNotReady: .modelNotReady
        }
    }
}
