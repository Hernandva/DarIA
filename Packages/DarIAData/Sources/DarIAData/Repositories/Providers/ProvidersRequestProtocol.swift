import Foundation

/// Public data the app saves with the Providers repository: the providers the user can choose from and the
/// one the conversation is held with.
public protocol ProvidersRequestProtocol: Sendable {
    /// Providers shown to the user, in display order.
    var providers: [ChatProvider.Kind] { get }
    /// Provider the app passes in each `ChatRequestProtocol`.
    var selected: ChatProvider.Kind { get }
}
