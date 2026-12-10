@testable import DarIAData
import Foundation

/// Keeps the API keys in memory, so the tests never touch the Keychain or ask for Face ID.
actor MemoryKeyStore: ProviderKeyStoring {
    private var keys: [ChatProvider.Kind: String]
    private let failsAuthentication: Bool

    init(keys: [ChatProvider.Kind: String] = [:], failsAuthentication: Bool = false) {
        self.keys = keys
        self.failsAuthentication = failsAuthentication
    }

    func key(for kind: ChatProvider.Kind) throws -> String? {
        if failsAuthentication { throw LocalStoreError.authenticationFailed }
        return keys[kind]
    }

    func hasKey(for kind: ChatProvider.Kind) -> Bool {
        keys[kind] != nil
    }

    func save(_ key: String, for kind: ChatProvider.Kind) {
        keys[kind] = key
    }

    func remove(for kind: ChatProvider.Kind) {
        keys[kind] = nil
    }
}

/// Returns a canned response and keeps the last request, so the tests never reach the network.
actor TransportStub: HTTPTransport {
    private let result: Result<HTTPResponse, any Error>
    private(set) var lastURL: URL?
    private(set) var lastHeaders: [String: String] = [:]
    private(set) var lastBody: Data?

    init(statusCode: Int = 200, json: String) {
        result = .success(HTTPResponse(statusCode: statusCode, data: Data(json.utf8)))
    }

    init(error: any Error) {
        result = .failure(error)
    }

    func send<Body: Encodable & Sendable>(
        _ url: URL,
        method: RequestMethod,
        body: Body,
        headers: [String: String]
    ) throws -> HTTPResponse {
        lastURL = url
        lastHeaders = headers
        lastBody = try JSONEncoder().encode(body)
        return try result.get()
    }
}

struct ChatMessageStub: ChatMessageProtocol {
    let role: ChatRole
    let text: String
    var imageData: Data?
}

struct ChatRequestStub: ChatRequestProtocol {
    var provider = ChatProvider.appleIntelligence
    let messages: [any ChatMessageProtocol]
}
