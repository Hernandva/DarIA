@testable import DarIAData
import Foundation
import Testing

struct ClaudeChatServiceTests {
    static let reply = #"{"content":[{"type":"thinking","thinking":""},{"type":"text","text":"Fine. "},"#
        + #"{"type":"text","text":"Whatever."}],"stop_reason":"end_turn"}"#
    static let overloaded = #"{"type":"error","error":{"type":"overloaded_error","message":"Overloaded"}}"#

    @Test func sendsTheConversationWithTheKeyAndReturnsOnlyTheText() async throws {
        let transport = TransportStub(json: Self.reply)
        let service = Self.service(transport)

        let response = try await service.send(try Self.request(["Hi", "Hello.", "What now?"]))

        #expect(response.text == "Fine. Whatever.")
        #expect(await transport.lastHeaders["x-api-key"] == "secret")
        #expect(await transport.lastHeaders["anthropic-version"] == "2026-10-21")
        #expect(await transport.lastURL?.absoluteString == "https://api.anthropic.com/v1/messages")
        let body = try #require(await transport.lastBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["model"] as? String == "claude-haiku-5-5")
        #expect(json["max_tokens"] as? Int == 16_000)
        #expect((json["output_config"] as? [String: Any])?["effort"] as? String == "low")
        #expect(json["system"] as? String == ChatPersona.instructions(replyLanguage: "English"))
        let messages = try #require(json["messages"] as? [[String: Any]])
        #expect(messages.map { $0["role"] as? String } == ["user", "assistant", "user"])
        let tools = try #require(json["tools"] as? [[String: Any]])
        #expect(tools.first?["type"] as? String == "web_search_20260318")
        #expect(tools.first?["name"] as? String == "web_search")
        #expect(json["container"] == nil)
    }

    @Test func resumesAPausedWebSearchWithTheReplyUnchanged() async throws {
        let paused = #"{"content":[{"type":"server_tool_use","id":"srvtoolu_1","name":"web_search","#
            + #""input":{"query":"weather"}}],"stop_reason":"pause_turn","container":{"id":"container_1"}}"#
        let transport = TransportStub(responses: [(200, paused), (200, Self.reply)])

        let response = try await Self.service(transport).send(try Self.request(["Weather in Madrid?"]))

        #expect(response.text == "Fine. Whatever.")
        #expect(await transport.callCount == 2)
        let body = try #require(await transport.lastBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
        #expect(json["container"] as? String == "container_1")
        let messages = try #require(json["messages"] as? [[String: Any]])
        #expect(messages.map { $0["role"] as? String } == ["user", "assistant"])
        let resumed = try #require((messages[1]["content"] as? [[String: Any]])?.first)
        #expect(resumed["type"] as? String == "server_tool_use")
        #expect(resumed["id"] as? String == "srvtoolu_1")
        #expect((resumed["input"] as? [String: Any])?["query"] as? String == "weather")
    }

    @Test func sendsTheLatestImageAsBase64() throws {
        let image = Data([0xFF, 0xD8, 0xFF])
        let request = try ChatRequestDAO(ChatRequestStub(provider: .claude, messages: [
            ChatMessageStub(role: .user, text: "Old", imageData: image),
            ChatMessageStub(role: .assistant, text: "A cat."),
            ChatMessageStub(role: .user, text: "", imageData: image)
        ]))

        let body = ClaudeChatService.body(for: request)

        #expect(body.messages[0].content.first == .text(ClaudeChatService.omittedImageNote))
        let source = try #require(body.messages[2].content.first?.source)
        #expect(source.mediaType == "image/jpeg")
        #expect(source.data == image.base64EncodedString())
        #expect(body.messages[2].content.last == .text(ChatPersona.imageOnlyPrompt(language: request.replyLanguage)))
    }

    @Test func joinsConsecutiveMessagesOfTheUser() throws {
        let request = try ChatRequestDAO(ChatRequestStub(provider: .claude, messages: [
            ChatMessageStub(role: .user, text: "Hi"),
            ChatMessageStub(role: .user, text: "Anyone?")
        ]))

        let body = ClaudeChatService.body(for: request)

        #expect(body.messages.count == 1)
        #expect(body.messages[0].content == [.text("Hi"), .text("Anyone?")])
    }

    @Test func throwsContentRejectedOnARefusal() async throws {
        let json = #"{"content":[],"stop_reason":"refusal"}"#
        await #expect(throws: ChatRepositoryError.contentRejected) {
            try await Self.service(TransportStub(json: json)).send(try Self.request(["Hi"]))
        }
    }

    @Test func throwsWhenThereIsNoKey() async throws {
        let service = ClaudeChatService(transport: TransportStub(json: Self.reply), keys: MemoryKeyStore())

        await #expect(throws: ChatRepositoryError.missingAPIKey) {
            try await service.send(try Self.request(["Hi"]))
        }
    }

    @Test(arguments: [
        (401, "authentication_error", ChatRepositoryError.invalidAPIKey),
        (402, "billing_error", ChatRepositoryError.insufficientCredit),
        (429, "rate_limit_error", ChatRepositoryError.quotaExceeded),
        (413, "request_too_large", ChatRepositoryError.conversationTooLong),
        (529, "overloaded_error", ChatRepositoryError.providerOverloaded),
        (500, "api_error", ChatRepositoryError.connectionFailed)
    ])
    func mapsErrorResponses(statusCode: Int, type: String, expected: ChatRepositoryError) async throws {
        let json = #"{"type":"error","error":{"type":""# + type + #"","message":"Nope."}}"#

        await #expect(throws: expected) {
            try await Self.service(TransportStub(statusCode: statusCode, json: json)).send(try Self.request(["Hi"]))
        }
    }

    @Test func triesAgainWhileTheAPIIsOverloaded() async throws {
        let transport = TransportStub(responses: [(529, Self.overloaded), (200, Self.reply)])
        let service = ClaudeChatService(
            transport: transport,
            keys: MemoryKeyStore(keys: [.claude: "secret"]),
            retryDelays: [.zero, .zero]
        )

        let response = try await service.send(try Self.request(["Hi"]))

        #expect(response.text == "Fine. Whatever.")
        #expect(await transport.callCount == 2)
    }
}

private extension ClaudeChatServiceTests {
    static func service(_ transport: TransportStub) -> ClaudeChatService {
        ClaudeChatService(transport: transport, keys: MemoryKeyStore(keys: [.claude: "secret"]), retryDelays: [])
    }

    /// Alternates user and assistant messages, starting and ending with the user.
    static func request(_ texts: [String]) throws -> ChatRequestDAO {
        // "What now?" is too short to tell: the language comes from the earlier messages of the user.
        let messages = texts.enumerated().map { index, text in
            ChatMessageStub(role: index.isMultiple(of: 2) ? .user : .assistant, text: text)
        }
        return try ChatRequestDAO(ChatRequestStub(provider: .claude, messages: messages))
    }
}
