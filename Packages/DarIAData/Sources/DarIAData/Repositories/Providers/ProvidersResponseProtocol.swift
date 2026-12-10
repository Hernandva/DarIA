import Foundation

/// Public data the Providers repository returns when it reads.
public protocol ProvidersResponseProtocol: Sendable {
    /// Providers shown to the user, in display order. Always holds every provider the app supports.
    var providers: [ChatProvider.Kind] { get }
    /// Provider the app passes in each `ChatRequestProtocol`. Always one of `providers`.
    var selected: ChatProvider.Kind { get }
}
