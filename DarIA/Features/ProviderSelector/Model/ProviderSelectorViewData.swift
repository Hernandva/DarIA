import Foundation

/// Display-ready data of ProviderSelector. The view model owns it as a variable and adds each use case result
/// to its own field, so a new result never erases the rest of the data.
struct ProviderSelectorViewData: Equatable, Sendable {
    /// Where the model of a provider runs. The screen shows one section per location, in this order.
    enum Location: Equatable, Sendable, CaseIterable {
        /// The automatic choice, which is not a provider: the app chooses one for each message.
        case automatic
        case device
        case cloud
        case local

        /// Whether the user can add providers of this location. Its section shows even when it is empty.
        var acceptsNewProviders: Bool {
            self == .local
        }
    }

    /// Identity color of a provider's badge.
    enum BadgeColor: Equatable, Sendable {
        case mustard
        case cobalt
        case moss
        case mahogany
    }

    /// One provider the user can choose.
    struct Provider: Identifiable, Equatable, Sendable {
        /// Identifier of the automatic choice, which is not a provider.
        static let automaticID = "automatic"

        /// Identifier of the provider, which the use case passes back to the repository.
        let id: String
        var name: String
        var location: Location
        /// Letter shown in the badge of the provider.
        var initial: String
        var badgeColor: BadgeColor
        /// Whether the provider needs an API key of the user before it can be chosen.
        var requiresAPIKey: Bool
        /// Whether the user saved an API key for it. Always false when it needs none.
        var hasAPIKey: Bool
        /// Page where the user creates an API key, if the provider needs one.
        var apiKeyURL: URL?
        /// Name of the site of `apiKeyURL`, shown in the API key sheet.
        var apiKeySite: String?

        /// Whether this is the automatic choice. The view shows its localised name and a symbol badge.
        var isAutomatic: Bool {
            id == Self.automaticID
        }

        /// Whether choosing it first asks for an API key.
        var needsAPIKey: Bool {
            requiresAPIKey && !hasAPIKey
        }
    }

    /// Providers returned by `ProviderSelectorUseCase`, with the one the conversation is held with.
    struct Providers: Equatable, Sendable {
        var options: [Provider]
        var selectedID: String
    }

    /// Providers of one location, as the screen groups them.
    struct Section: Identifiable, Equatable, Sendable {
        var location: Location
        var providers: [Provider]

        var id: Location { location }
    }

    /// Result of `ProviderSelectorUseCase`, or `nil` until it loads. Saving a choice updates it.
    var providers: Providers?
}
