import Foundation

/// Public data the Historic repository returns for each stored conversation.
public protocol HistoricResponseProtocol: Sendable {
    var id: UUID { get }
    /// Short description of what the conversation is about.
    var summary: String { get }
    /// Date of the last message.
    var updatedAt: Date { get }
    /// Messages of the conversation, oldest first.
    var messages: [any HistoricMessageProtocol] { get }
}
