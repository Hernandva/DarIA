import Foundation

/// Display-ready data of Chat. The view model owns it as a variable and adds each use case result
/// to its own field, so a new result never erases the rest of the data.
struct ChatViewData: Equatable, Sendable {
    /// Where the model of a connection runs. `automatic` lets the use case choose the provider of each message.
    enum ConnectionKind: Equatable, Sendable {
        case cloud
        case local
        case device
        case automatic
    }

    /// Identity color of the badge of a connection, the same one ProviderSelector shows.
    enum BadgeColor: Equatable, Sendable {
        case mustard
        case cobalt
        case moss
        case mahogany
    }

    /// Who wrote a message.
    enum Sender: Equatable, Sendable {
        case assistant
        case user
    }

    /// Why the model of the connection cannot answer right now, whatever the question.
    enum ModelUnavailability: Equatable, Sendable {
        case deviceNotEligible
        case modelDisabled
        case modelNotReady
    }

    /// Why the assistant could not answer. Shown in the conversation instead of a reply.
    enum ReplyFailure: Error, Equatable, Sendable {
        case modelUnavailable(ModelUnavailability)
        case contentRejected
        case conversationTooLong
        case unsupportedLanguage
        case imagesNotSupported
        case imageUnreadable
        /// The provider needs an API key and none is saved.
        case missingAPIKey
        /// Face ID / Touch ID was cancelled or failed, so the API key stayed locked.
        case authenticationFailed
        /// The provider rejected the API key.
        case invalidAPIKey
        /// The API key ran out of quota.
        case quotaExceeded
        /// The account of the API key has no credit left.
        case insufficientCredit
        /// The provider could not be reached.
        case connectionFailed
        /// The model of the provider is overloaded right now.
        case modelOverloaded
        case unknown
    }

    /// Model the conversation is held with. The view shows its badge and, to VoiceOver, its name.
    /// The automatic connection has no name of its own: the view shows a localised one.
    struct Connection: Equatable, Sendable {
        static let automaticID = "automatic"

        /// Identifier of the provider, which the use case passes back to the repository.
        var providerID: String
        var name: String
        var kind: ConnectionKind
        var initial: String
        var badgeColor: BadgeColor
    }

    /// One message of the conversation.
    struct Message: Identifiable, Equatable, Sendable {
        let id: UUID
        var sender: Sender
        var text: String
        /// Attached image (JPEG, already scaled down), if any.
        var imageData: Data?
        var isDelivered: Bool
        /// Set when the assistant could not answer: the message shows the failure instead of `text`.
        var failure: ReplyFailure?
        /// Provider shown under this reply: the one the use case chose when the connection is automatic, or the one
        /// that wrote it in a reopened conversation, when it is not the current connection.
        var answeredBy: Connection?
        /// Raw value of the provider that wrote this reply, saved with the conversation. `nil` for the user.
        var providerID: String?
        /// When the message was written.
        var date = Date()
    }

    /// Conversation returned by `ChatUseCase`.
    struct Conversation: Equatable, Sendable {
        /// Identifier the conversation is saved with in the history. A new chat gets a new one.
        var id = UUID()
        var connection: Connection
        var startedAt: Date
        var messages: [Message]
    }

    /// Result of `ChatUseCase.execute()`, or `nil` until it loads. Replies are added to its messages.
    var conversation: Conversation?
}
