import Foundation
import FoundationModels

/// Summarises a conversation with the on-device model of Apple Intelligence, so it never leaves the device to be
/// described in the history. It asks for a guided answer (`@Generable`) and keeps no state between calls.
struct AppleConversationSummarizer<Source: AppleChatModelSource>: ChatConversationSummarizer {
    let source: Source

    func summarize(_ messages: [ChatRequestDAO.Message]) async throws -> String {
        let model = try source.availableModel()
        let session = LanguageModelSession(model: model, instructions: Self.instructions)
        do {
            let response = try await session.respond(
                to: Self.prompt(for: messages),
                generating: ConversationSummary.self,
                options: GenerationOptions(samplingMode: .greedy)
            )
            return response.content.summary.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            throw source.repositoryError(from: error) ?? error
        }
    }
}

/// Guided answer of the summarizer. Internal to DarIAData.
@Generable
struct ConversationSummary {
    @Guide(description: "What the conversation is about, in at most eight words, in the language of the user.")
    let summary: String
}

extension AppleConversationSummarizer {
    /// Messages of the conversation sent to the summarizer: the first ones, where the topic is set.
    static var messageLimit: Int { 6 }
    /// Longest part of each message sent to the summarizer, in characters.
    static var maxMessageLength: Int { 400 }

    static var instructions: String {
        """
        You write the titles of the conversations in the history of a chat app. Read the conversation and describe \
        what it is about in at most eight words, in the language the user writes in. Do not answer the \
        conversation, do not quote it and do not end with a full stop.
        """
    }

    static func prompt(for messages: [ChatRequestDAO.Message]) -> String {
        let lines = messages.prefix(messageLimit).map { message in
            let speaker = message.role == .user ? "User" : "Assistant"
            return "\(speaker): \(message.text.prefix(maxMessageLength))"
        }
        return "Conversation:\n" + lines.joined(separator: "\n")
    }
}
