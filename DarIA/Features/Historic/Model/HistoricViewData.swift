import Foundation

/// Display-ready data of Historic. The view model owns it as a variable and adds each use case result
/// to its own field, so a new result never erases the rest of the data.
struct HistoricViewData: Equatable, Sendable {
    /// Identity color of the badge of the provider that answered, the same one Chat shows.
    enum BadgeColor: Equatable, Sendable {
        case mustard
        case cobalt
        case moss
        case mahogany
    }

    /// Group of the history a conversation falls in, from when it was last written. In display order.
    enum Period: CaseIterable, Equatable, Sendable {
        case today
        case yesterday
        case thisWeek
        case earlier
    }

    /// One past conversation.
    struct Conversation: Identifiable, Equatable, Sendable {
        let id: UUID
        var title: String
        /// Last message of the conversation.
        var snippet: String
        /// Name of the provider that answered last.
        var providerName: String
        var initial: String
        var badgeColor: BadgeColor
        var updatedAt: Date
        var period: Period
    }

    /// Result of `HistoricUseCase.execute()`, most recent first, or `nil` until it loads.
    var conversations: [Conversation]?
}
