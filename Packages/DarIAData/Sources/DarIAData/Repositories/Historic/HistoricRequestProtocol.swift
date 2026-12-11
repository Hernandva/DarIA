import Foundation

/// Public data the app saves with the Historic repository: one conversation of the chat.
public protocol HistoricRequestProtocol: Sendable {
    /// Identifier of the conversation. Saving a conversation with an `id` that is already stored replaces it.
    var id: UUID { get }
    /// Short description of what the conversation is about.
    var summary: String { get }
    /// Date of the last message.
    var updatedAt: Date { get }
    /// Messages of the conversation, oldest first.
    var messages: [any HistoricMessageProtocol] { get }
}

/// One message of a stored conversation.
public protocol HistoricMessageProtocol: Sendable {
    var role: ChatRole { get }
    var text: String { get }
    /// When the message was written.
    var date: Date { get }
    /// Raw value of the `ChatProvider.Kind` that wrote it, for the replies of the assistant; `nil` for the user.
    var providerID: String? { get }
}
