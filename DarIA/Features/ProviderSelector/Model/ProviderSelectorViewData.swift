import Foundation

/// Display-ready data of ProviderSelector. The view model owns it as a variable and adds each use case result
/// to its own field, so a new result never erases the rest of the data.
struct ProviderSelectorViewData: Equatable, Sendable {
    /// Where the model of a provider runs.
    enum Location: Equatable, Sendable {
        case device
        case local
        case cloud
    }

    /// One provider the user can choose.
    struct Provider: Identifiable, Equatable, Sendable {
        /// Identifier of the provider, which the use case passes back to the repository.
        let id: String
        var name: String
        var location: Location
    }

    /// Providers returned by `ProviderSelectorUseCase`, with the one the conversation is held with.
    struct Providers: Equatable, Sendable {
        var options: [Provider]
        var selectedID: String
    }

    /// Result of `ProviderSelectorUseCase`, or `nil` until it loads. Choosing a provider updates it.
    var providers: Providers?
}
