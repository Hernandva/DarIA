import DarIAData
import Foundation

protocol ChatHistoryUseCaseProtocol: Sendable {
    /// Saves the conversation in the history, described by Apple Intelligence, or replaces it if it is already
    /// there. Messages without text and failures are left out; a conversation with none of them is not saved.
    func save(_ conversation: ChatViewData.Conversation) async throws
    /// Returns the saved conversation with this `id`, to go on with `connection`, or `nil` when it is not saved.
    func conversation(id: UUID, connection: ChatViewData.Connection) async throws -> ChatViewData.Conversation?
}

/// Conversation saved with the Historic repository.
struct HistoricRequest: HistoricRequestProtocol {
    let id: UUID
    let summary: String
    let updatedAt: Date
    let messages: [any HistoricMessageProtocol]
}

/// One message of `HistoricRequest`.
struct HistoricRequestMessage: HistoricMessageProtocol {
    let role: ChatRole
    let text: String
    let date: Date
    let providerID: String?
}

/// Keeps the conversations of Chat in the history: saves them with the Historic repository, with a description that
/// the Chat repository writes with Apple Intelligence, and reads them back to go on with them.
struct ChatHistoryUseCase: ChatHistoryUseCaseProtocol {
    private let repository: any ChatRepositoryProtocol
    private let historicRepository: any HistoricRepositoryProtocol

    /// Receives only the container and resolves what it needs from it.
    /// `ChatDependencies` lives on the main actor, so this init does too.
    @MainActor
    init(dependencies: ChatDependencies) {
        self.repository = dependencies.resolveRepository()
        self.historicRepository = dependencies.resolveHistoricRepository()
    }

    func save(_ conversation: ChatViewData.Conversation) async throws {
        let messages = Self.savedMessages(of: conversation)
        guard let last = messages.last else { return }
        let request = HistoricRequest(
            id: conversation.id,
            summary: await summary(of: messages),
            updatedAt: last.date,
            messages: messages
        )
        try await historicRepository.save(request)
    }

    func conversation(id: UUID, connection: ChatViewData.Connection) async throws -> ChatViewData.Conversation? {
        guard let response = try await historicRepository.fetch(id: id) else { return nil }
        let messages = response.messages.map { Self.message(from: $0, connection: connection) }
        return ChatViewData.Conversation(
            id: response.id,
            connection: connection,
            startedAt: messages.first?.date ?? response.updatedAt,
            messages: messages
        )
    }
}

private extension ChatHistoryUseCase {
    /// Longest description taken from the first message when Apple Intelligence cannot write one, in characters.
    static let fallbackSummaryLength = 60

    /// What the conversation is about, written by Apple Intelligence on the device. When it cannot run (not
    /// supported, turned off or still downloading), the start of the first message of the user.
    func summary(of messages: [HistoricRequestMessage]) async -> String {
        if let summary = try? await repository.summarize(messages.map(Self.chatMessage(from:))), !summary.isEmpty {
            return summary
        }
        let first = messages.first { $0.role == .user } ?? messages[0]
        return String(first.text.prefix(Self.fallbackSummaryLength))
    }

    static func savedMessages(of conversation: ChatViewData.Conversation) -> [HistoricRequestMessage] {
        conversation.messages
            .filter { $0.failure == nil && !$0.text.isEmpty }
            .map { message in
                let isUser = message.sender == .user
                return HistoricRequestMessage(
                    role: isUser ? .user : .assistant,
                    text: message.text,
                    date: message.date,
                    providerID: isUser ? nil : message.providerID ?? conversation.connection.providerID
                )
            }
    }

    static func chatMessage(from message: HistoricRequestMessage) -> ChatRequestMessage {
        ChatRequestMessage(role: message.role, text: message.text, imageData: nil)
    }

    /// A saved message as Chat shows it. A reply of a provider that is not the current connection shows who wrote it.
    static func message(
        from message: any HistoricMessageProtocol,
        connection: ChatViewData.Connection
    ) -> ChatViewData.Message {
        let isUser = message.role == .user
        let provider = message.providerID.flatMap(ChatProvider.Kind.init(rawValue:))
        let answeredBy = provider.map { ChatUseCase.connection(for: ChatProvider(kind: $0)) }
        return ChatViewData.Message(
            id: UUID(),
            sender: isUser ? .user : .assistant,
            text: message.text,
            isDelivered: true,
            answeredBy: answeredBy?.providerID == connection.providerID ? nil : answeredBy,
            providerID: message.providerID,
            date: message.date
        )
    }
}
