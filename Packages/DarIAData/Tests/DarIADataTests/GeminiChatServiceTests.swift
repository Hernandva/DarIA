@testable import DarIAData
import Foundation
import Testing

struct GeminiChatServiceTests {
    static let overloaded = #"{"error":{"code":503,"message":"High demand.","status":"UNAVAILABLE"}}"#
    static let reply = #"{"candidates":[{"content":{"role":"model","parts":[{"text":"Plan B. "},"#
        + #"{"text":"Obviously."}]},"finishReason":"STOP"}]}"#

    @Test func sendsTheConversationWithTheKeyAndReturnsTheReply() async throws {
        let transport = TransportStub(json: Self.reply)
        let service = GeminiChatService(transport: transport, keys: MemoryKeyStore(keys: [.gemini: "secret"]))

        let response = try await service.send(try Self.request(["Hi", "Hello.", "What now?"]))

        #expect(response.text == "Plan B. Obviously.")
        #expect(await transport.lastHeaders["x-goog-api-key"] == "secret")
        #expect(await transport.lastURL?.absoluteString
            == "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:generateContent")
        let body = try #require(await transport.lastBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        let contents = try #require(json["contents"] as? [[String: Any]])
        #expect(contents.map { $0["role"] as? String } == ["user", "model", "user"])
        #expect(json["systemInstruction"] != nil)
    }

    @Test func sendsOnlyTheLatestImage() throws {
        let image = Data([0xFF, 0xD8, 0xFF])
        let request = try ChatRequestDAO(ChatRequestStub(messages: [
            ChatMessageStub(role: .user, text: "Old", imageData: image),
            ChatMessageStub(role: .assistant, text: "A cat."),
            ChatMessageStub(role: .user, text: "", imageData: image)
        ]))

        let body = GeminiChatService.body(for: request)

        #expect(body.contents[0].parts.first?.text == GeminiChatService.omittedImageNote)
        #expect(body.contents[2].parts.first?.inlineData?.mimeType == "image/jpeg")
        #expect(body.contents[2].parts.first?.inlineData?.data == image.base64EncodedString())
        #expect(body.contents[2].parts.last?.text == ChatPersona.imageOnlyPrompt(language: request.replyLanguage))
    }

    @Test func throwsWhenThereIsNoKey() async throws {
        let service = GeminiChatService(transport: TransportStub(json: Self.reply), keys: MemoryKeyStore())

        await #expect(throws: ChatRepositoryError.missingAPIKey) {
            try await service.send(try Self.request(["Hi"]))
        }
    }

    @Test func throwsWhenFaceIDFails() async throws {
        let keys = MemoryKeyStore(keys: [.gemini: "secret"], failsAuthentication: true)
        let service = GeminiChatService(transport: TransportStub(json: Self.reply), keys: keys)

        await #expect(throws: ChatRepositoryError.authenticationFailed) {
            try await service.send(try Self.request(["Hi"]))
        }
    }

    @Test(arguments: [
        (400, #"{"error":{"code":400,"message":"API key not valid.","status":"INVALID_ARGUMENT"}}"#,
         ChatRepositoryError.invalidAPIKey),
        (403, #"{"error":{"code":403,"message":"Your API key was reported as leaked.","status":"PERMISSION_DENIED"}}"#,
         ChatRepositoryError.invalidAPIKey),
        (429, #"{"error":{"code":429,"message":"Quota exceeded.","status":"RESOURCE_EXHAUSTED"}}"#,
         ChatRepositoryError.quotaExceeded),
        (400, #"{"error":{"code":400,"message":"Input token count exceeds the limit.","status":"INVALID_ARGUMENT"}}"#,
         ChatRepositoryError.conversationTooLong),
        (503, Self.overloaded, ChatRepositoryError.providerOverloaded),
        (500, #"{"error":{"code":500,"message":"Internal error.","status":"INTERNAL"}}"#,
         ChatRepositoryError.connectionFailed)
    ])
    func mapsErrorResponses(statusCode: Int, json: String, expected: ChatRepositoryError) async throws {
        let transport = TransportStub(statusCode: statusCode, json: json)
        let service = GeminiChatService(
            transport: transport,
            keys: MemoryKeyStore(keys: [.gemini: "secret"]),
            retryDelays: []
        )

        await #expect(throws: expected) {
            try await service.send(try Self.request(["Hi"]))
        }
    }

    @Test func triesAgainWhileTheModelIsOverloaded() async throws {
        let transport = TransportStub(responses: [(503, Self.overloaded), (503, Self.overloaded), (200, Self.reply)])
        let service = GeminiChatService(
            transport: transport,
            keys: MemoryKeyStore(keys: [.gemini: "secret"]),
            retryDelays: [.zero, .zero]
        )

        let response = try await service.send(try Self.request(["Hi"]))

        #expect(response.text == "Plan B. Obviously.")
        #expect(await transport.callCount == 3)
    }

    @Test func givesUpWhenTheModelStaysOverloaded() async throws {
        let transport = TransportStub(statusCode: 503, json: Self.overloaded)
        let service = GeminiChatService(
            transport: transport,
            keys: MemoryKeyStore(keys: [.gemini: "secret"]),
            retryDelays: [.zero, .zero]
        )

        await #expect(throws: ChatRepositoryError.providerOverloaded) {
            try await service.send(try Self.request(["Hi"]))
        }
        #expect(await transport.callCount == 3)
    }

    @Test func throwsContentRejectedWhenTheQuestionIsBlocked() async throws {
        let json = #"{"promptFeedback":{"blockReason":"SAFETY"}}"#
        let service = GeminiChatService(
            transport: TransportStub(json: json),
            keys: MemoryKeyStore(keys: [.gemini: "secret"])
        )

        await #expect(throws: ChatRepositoryError.contentRejected) {
            try await service.send(try Self.request(["Hi"]))
        }
    }

    @Test func throwsConnectionFailedWithoutAResponse() async throws {
        let service = GeminiChatService(
            transport: TransportStub(error: URLError(.notConnectedToInternet)),
            keys: MemoryKeyStore(keys: [.gemini: "secret"])
        )

        await #expect(throws: ChatRepositoryError.connectionFailed) {
            try await service.send(try Self.request(["Hi"]))
        }
    }
}

private extension GeminiChatServiceTests {
    /// Alternates user and assistant messages, starting and ending with the user.
    static func request(_ texts: [String]) throws -> ChatRequestDAO {
        let messages = texts.enumerated().map { index, text in
            ChatMessageStub(role: index.isMultiple(of: 2) ? .user : .assistant, text: text)
        }
        return try ChatRequestDAO(ChatRequestStub(provider: .gemini, messages: messages))
    }
}
