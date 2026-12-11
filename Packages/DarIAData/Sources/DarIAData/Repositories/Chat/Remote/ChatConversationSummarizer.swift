import Foundation

/// Describes in a few words what a conversation is about. `ChatRepository` holds one and forwards
/// `summarize(_:)` to it. It uses its own model, whatever the provider of the conversation.
protocol ChatConversationSummarizer: Sendable {
    func summarize(_ messages: [ChatRequestDAO.Message]) async throws -> String
}
