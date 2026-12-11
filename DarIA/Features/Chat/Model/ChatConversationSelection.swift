import Foundation

/// Conversation the user picked in Historic, waiting for Chat to open it when it shows again.
/// `ChatDependencies` holds the only instance; ChatCoordinator hands Historic a closure that sets it.
@MainActor
final class ChatConversationSelection {
    private(set) var pendingID: UUID?

    func select(_ id: UUID) {
        pendingID = id
    }

    /// Returns the picked conversation once and clears it.
    func take() -> UUID? {
        defer { pendingID = nil }
        return pendingID
    }
}
