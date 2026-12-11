import Foundation

/// Public data the Historic repository returns for each stored conversation.
public protocol HistoricResponseProtocol: Sendable {
    var id: UUID { get }
    var title: String { get }
    /// Last message of the conversation, shown under its title.
    var snippet: String { get }
    /// Raw value of the `ChatProvider.Kind` that answered last.
    var providerID: String { get }
    /// When the last message was written.
    var updatedAt: Date { get }
}
