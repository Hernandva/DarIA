import Foundation

/// Public data the Providers repository returns when it reads.
public protocol ProvidersResponseProtocol: Sendable {
    /// Providers shown to the user, in display order. Always holds every provider the app supports.
    var providers: [ChatProvider.Kind] { get }
    /// Provider the app passes in each `ChatRequestProtocol`. Always one of `providers`. When `isAutomatic` is
    /// true it is the fallback, used when the app cannot choose.
    var selected: ChatProvider.Kind { get }
    /// Whether the app chooses the provider of each message by itself. False when nothing has been saved yet.
    var isAutomatic: Bool { get }
}
