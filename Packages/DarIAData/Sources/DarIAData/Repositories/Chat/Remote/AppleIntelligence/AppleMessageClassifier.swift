import Foundation
import FoundationModels

/// Classifies the last message of the user with the on-device model of Apple Intelligence, so the conversation
/// never leaves the device to choose who answers. It asks for a guided answer (`@Generable`), which can only be
/// one of the kinds, and keeps no state between calls.
struct AppleMessageClassifier<Source: AppleChatModelSource>: ChatMessageClassifier {
    let source: Source

    func classify(_ request: ChatRequestDAO) async throws -> ChatMessageKind {
        let model = try source.availableModel()
        let session = LanguageModelSession(model: model, instructions: Self.instructions)
        do {
            let response = try await session.respond(
                to: Self.prompt(for: request),
                generating: MessageClassification.self,
                options: GenerationOptions(samplingMode: .greedy)
            )
            return response.content.kind.messageKind
        } catch {
            throw source.repositoryError(from: error) ?? error
        }
    }
}

/// Guided answer of the classifier. Internal to DarIAData.
@Generable
struct MessageClassification {
    @Generable
    enum Kind {
        case smallTalk
        case simple
        case needsWeb
        case complex

        var messageKind: ChatMessageKind {
            switch self {
            case .smallTalk: .smallTalk
            case .simple: .simple
            case .needsWeb: .needsWeb
            case .complex: .complex
            }
        }
    }

    @Guide(description: "What the last message of the user needs.")
    let kind: Kind
}

extension AppleMessageClassifier {
    /// Earlier messages sent with the last one, so a short follow-up such as "and tomorrow?" is understood.
    static var contextLimit: Int { 4 }
    /// Longest part of each message sent to the classifier, in characters.
    static var maxMessageLength: Int { 600 }

    static var instructions: String {
        """
        You route the messages of a chat app. Read the conversation and classify only the LAST message of the user \
        into one kind. Do not answer it.
        - smallTalk: greetings, goodbyes, thanks, small talk, jokes, how are you.
        - simple: a short question or task that general knowledge answers in a few sentences: a definition, a \
        well-known fact, a translation, a short rewrite, a quick tip.
        - needsWeb: needs current or live information from the internet: news, weather, prices, exchange rates, \
        sports results, schedules, opening hours, recent events, the latest version of something, or the user asks \
        to search or look something up.
        - complex: needs careful reasoning or a long answer: code, maths, step-by-step analysis, comparisons, long \
        writing, planning, detailed explanations.
        If it fits more than one kind, choose needsWeb over complex, and complex over simple.
        """
    }

    static func prompt(for request: ChatRequestDAO) -> String {
        let context = request.history.suffix(contextLimit).map(line(for:)).joined(separator: "\n")
        let last = line(for: request.question)
        return context.isEmpty ? "Last message:\n\(last)" : "Conversation:\n\(context)\n\nLast message:\n\(last)"
    }

    static func line(for message: ChatRequestDAO.Message) -> String {
        let speaker = message.role == .user ? "User" : "Assistant"
        let image = message.imageData == nil ? "" : "[image] "
        return "\(speaker): \(image)\(message.text.prefix(maxMessageLength))"
    }
}
