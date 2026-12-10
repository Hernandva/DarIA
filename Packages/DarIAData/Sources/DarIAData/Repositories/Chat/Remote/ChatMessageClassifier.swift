import Foundation

/// Reads what the last message of a conversation asks for. `ChatRepository` holds one and forwards
/// `classify(_:)` to it. The request goes to it with no provider: the classifier uses its own model.
protocol ChatMessageClassifier: Sendable {
    func classify(_ request: ChatRequestDAO) async throws -> ChatMessageKind
}
