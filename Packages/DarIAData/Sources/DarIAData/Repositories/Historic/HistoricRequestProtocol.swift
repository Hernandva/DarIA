import Foundation

/// Public data the app saves with the Historic repository: one past conversation, as the history lists it.
public protocol HistoricRequestProtocol: Sendable {
    /// Identifier of the conversation. Saving a conversation with an `id` that is already stored replaces it.
    var id: UUID { get }
    var title: String { get }
    /// Last message of the conversation, shown under its title.
    var snippet: String { get }
    /// Raw value of the `ChatProvider.Kind` that answered last.
    var providerID: String { get }
    /// When the last message was written.
    var updatedAt: Date { get }
}
