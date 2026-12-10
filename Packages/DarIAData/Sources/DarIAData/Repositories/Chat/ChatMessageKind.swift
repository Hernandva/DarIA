import Foundation

/// What the last message of the user asks for, as `ChatRepositoryProtocol.classify(_:)` reads it. The app uses it
/// to choose the provider that answers when the user lets it choose.
public enum ChatMessageKind: String, Hashable, Sendable, CaseIterable {
    /// Greetings, thanks, small talk or a joke.
    case smallTalk
    /// A short question or task that general knowledge answers, such as a definition or a translation.
    case simple
    /// Needs current information from the internet: news, weather, prices, results, recent events.
    case needsWeb
    /// Needs careful reasoning or a long answer: code, maths, analysis, long writing, detailed explanations.
    case complex
}
