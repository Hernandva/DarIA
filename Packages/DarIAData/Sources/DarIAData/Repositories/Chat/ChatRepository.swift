import Foundation

/// Public API of the Chat repository. Features depend on this protocol, never on the concrete class.
public protocol ChatRepositoryProtocol: Sendable {
    /// Returns the reply of `request.provider` to the last message of the conversation.
    /// Throws `ChatRepositoryError` when the provider is unknown, unavailable or cannot answer.
    func send(_ request: some ChatRequestProtocol) async throws -> any ChatResponseProtocol
    /// Reads what the last message of `messages` asks for, with the on-device model of Apple Intelligence, so the
    /// conversation never leaves the device. Throws `ChatRepositoryError.providerUnavailable` when the model cannot
    /// run, and `missingQuestion` when the last message is not a message of the user.
    func classify(_ messages: [any ChatMessageProtocol]) async throws -> ChatMessageKind
    /// Describes in a few words what the conversation is about, with the on-device model of Apple Intelligence, so
    /// the conversation never leaves the device. Throws `ChatRepositoryError.providerUnavailable` when the model
    /// cannot run, and `missingQuestion` when no message has text.
    func summarize(_ messages: [any ChatMessageProtocol]) async throws -> String
}

/// Gets replies from language models. It holds no model code: it forwards each request to the service of its
/// provider, in `Remote/<Provider>/`, and every service answers with the same persona (`ChatPersona`).
/// Flow: ChatRequestProtocol -> ChatRequestDAO -> provider service -> ChatResponseDAO -> ChatResponseProtocol.
public final class ChatRepository: ChatRepositoryProtocol {
    private let services: [ChatProvider.Kind: any ChatProviderService]
    private let classifier: any ChatMessageClassifier
    private let summarizer: any ChatConversationSummarizer

    /// Registers the service of every provider.
    public convenience init() {
        self.init(services: Self.defaultServices)
    }

    /// Lets tests inject their own services, classifier and summarizer.
    init(
        services: [ChatProvider.Kind: any ChatProviderService],
        classifier: any ChatMessageClassifier = AppleMessageClassifier(source: OnDeviceModelSource()),
        summarizer: any ChatConversationSummarizer = AppleConversationSummarizer(source: OnDeviceModelSource())
    ) {
        self.services = services
        self.classifier = classifier
        self.summarizer = summarizer
    }

    public func send(_ request: some ChatRequestProtocol) async throws -> any ChatResponseProtocol {
        let start = ContinuousClock.now
        let provider = request.provider.kind.rawValue
        do {
            let requestDAO = try ChatRequestDAO(request)
            guard let service = services[requestDAO.provider.kind] else {
                throw ChatRepositoryError.unsupportedProvider(requestDAO.provider)
            }
            let response = try await service.send(requestDAO)
            Self.log.success("\(provider) replied in \(Self.elapsed(since: start)) · \(Self.summary(of: requestDAO))"
                + " · reply of \(response.text.count) characters")
            return response
        } catch {
            Self.log.failure("\(provider) failed after \(Self.elapsed(since: start))"
                + " · \(request.messages.count) messages", error: error)
            throw error
        }
    }

    public func classify(_ messages: [any ChatMessageProtocol]) async throws -> ChatMessageKind {
        let start = ContinuousClock.now
        do {
            let request = try ChatRequestDAO(ClassificationRequest(messages: messages))
            let kind = try await classifier.classify(request)
            Self.log.success("classified as \(kind.rawValue) in \(Self.elapsed(since: start))")
            return kind
        } catch {
            Self.log.failure("classification failed after \(Self.elapsed(since: start))", error: error)
            throw error
        }
    }

    public func summarize(_ messages: [any ChatMessageProtocol]) async throws -> String {
        let start = ContinuousClock.now
        let textMessages = messages
            .map { message in
                let text = message.text.trimmingCharacters(in: .whitespacesAndNewlines)
                return ChatRequestDAO.Message(role: message.role, text: text)
            }
            .filter { !$0.text.isEmpty }
        do {
            guard !textMessages.isEmpty else { throw ChatRepositoryError.missingQuestion }
            let summary = try await summarizer.summarize(textMessages)
            Self.log.success("summarized \(textMessages.count) messages in \(Self.elapsed(since: start))")
            return summary
        } catch {
            Self.log.failure("summary failed after \(Self.elapsed(since: start))", error: error)
            throw error
        }
    }
}

/// Conversation sent to the classifier, which uses its own model whatever the provider.
private struct ClassificationRequest: ChatRequestProtocol {
    let provider = ChatProvider.appleIntelligence
    let messages: [any ChatMessageProtocol]
}

private extension ChatRepository {
    static let log = DataLogger(category: "chat")

    static func elapsed(since start: ContinuousClock.Instant) -> String {
        let duration = start.duration(to: .now)
        return duration.formatted(.units(allowed: [.seconds, .milliseconds], width: .narrow))
    }

    /// What was sent, without its content: the user's words never reach the log.
    static func summary(of request: ChatRequestDAO) -> String {
        "\(request.history.count + 1) messages" + (request.hasImages ? " with image" : "")
    }
}

extension ChatRepository {
    /// Add here the service of each new provider. Internal so tests can check every provider has one.
    static var defaultServices: [ChatProvider.Kind: any ChatProviderService] {
        [
            .appleIntelligence: AppleChatService(source: OnDeviceModelSource()),
            .gemini: GeminiChatService(transport: NetworkClient.shared, keys: ProviderKeyStore.shared),
            .claude: ClaudeChatService(transport: NetworkClient.shared, keys: ProviderKeyStore.shared)
        ]
    }
}
