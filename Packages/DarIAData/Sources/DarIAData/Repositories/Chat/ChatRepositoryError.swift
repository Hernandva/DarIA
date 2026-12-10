import Foundation

/// Why a provider cannot answer right now.
public enum ChatUnavailableReason: Equatable, Sendable {
    /// The device cannot run the model.
    case deviceNotEligible
    /// The model is turned off in the settings of the device (e.g. Apple Intelligence).
    case notEnabled
    /// The model is still downloading or getting ready.
    case modelNotReady
}

public enum ChatRepositoryError: Error, Equatable, Sendable {
    /// No service is registered for the provider.
    case unsupportedProvider(ChatProvider)
    /// The provider exists but cannot answer on this device right now.
    case providerUnavailable(ChatUnavailableReason)
    /// The request has no question: its last message is not a message of the user with text or an image.
    case missingQuestion
    /// The conversation has an image, but the model of the provider cannot read images.
    case imagesNotSupported
    /// The model refused the question or its answer, for safety reasons.
    case contentRejected
    /// The conversation no longer fits in the context of the model.
    case conversationTooLong
    /// The model does not support the language of the conversation.
    case unsupportedLanguage
    /// The provider needs an API key and none has been saved.
    case missingAPIKey
    /// The user cancelled or failed Face ID / Touch ID, so the API key could not be read.
    case authenticationFailed
    /// The provider rejected the API key: it is wrong, revoked or has no access to the model.
    case invalidAPIKey
    /// The API key ran out of quota or sent too many requests. Free keys have daily limits.
    case quotaExceeded
    /// The account of the API key has no credit left to pay for the request.
    case insufficientCredit
    /// The provider could not be reached or did not answer: no connection or a server error.
    case connectionFailed
    /// The provider is answering but its model is overloaded right now. Trying again later usually works.
    case providerOverloaded
}
