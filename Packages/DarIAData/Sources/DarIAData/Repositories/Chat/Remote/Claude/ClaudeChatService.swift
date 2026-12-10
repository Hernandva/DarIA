import Foundation

/// Answers with Anthropic's Claude Haiku 5.5 through the Messages API of the Claude API, including questions about
/// images. The model can search the web (Anthropic's web search tool) when a question needs current information.
/// The API key of the user is read from `ProviderKeyStore`, behind Face ID / Touch ID.
/// It keeps no state: every call sends the persona and the conversation.
struct ClaudeChatService: ChatProviderService {
    static let configuration = RepositoryConfiguration(
        baseURL: "https://api.anthropic.com/v1",
        serviceNames: ["messages"]
    )

    let transport: any HTTPTransport
    let keys: any ProviderKeyStoring
    /// Waits before each new attempt when the API is overloaded or fails on Anthropic's side.
    var retryDelays: [Duration] = [.seconds(1), .seconds(3)]

    func send(_ request: ChatRequestDAO) async throws -> ChatResponseDAO {
        let key = try await apiKey()
        let url = try Self.configuration.url(for: Self.configuration.serviceNames[0])
        var body = Self.body(for: request)
        var reply = try await complete(body, url: url, key: key)
        // A long web search pauses the turn: sending it back unchanged lets the model go on where it stopped.
        for _ in 0..<Self.maxResumes where reply.stopReason == Self.pauseTurn {
            body = Self.resuming(body, after: reply)
            reply = try await complete(body, url: url, key: key)
        }
        return try ChatResponseDAO(modelText: Self.text(of: reply))
    }
}

extension ClaudeChatService {
    static let model = "claude-haiku-5-5"
    static let apiVersion = "2026-10-21"
    /// Room for the reply and the model's thinking. Chat replies are short, so this is rarely reached.
    static let maxTokens = 16_000
    static let effort = "low"
    /// Number of earlier messages sent with each question.
    static let historyLimit = 40
    /// Takes the place of an older image, so the model knows there was one. Only the latest image is sent.
    static let omittedImageNote = "[The user attached an image here.]"
    /// Lets the model search the web, at most `maxUses` times per reply. The 2026-03-18 version filters the results
    /// before reading them, which keeps replies cheaper; it runs in a container the API creates by itself.
    static let webSearch = ClaudeRequestDTO.Tool(type: "web_search_20260318", name: "web_search", maxUses: 3)
    /// Most times a paused turn is sent back before giving up.
    static let maxResumes = 3
    static let pauseTurn = "pause_turn"
    /// Errors on Anthropic's side that often go away on their own: internal error and API overloaded.
    static let retryableStatusCodes: Set = [500, 529]
    static let log = DataLogger(category: "claude")

    static func body(for request: ChatRequestDAO) -> ClaudeRequestDTO {
        let history = Array(request.history.suffix(historyLimit))
        // When the question has no image, the latest image of the history is the one the user is talking about.
        let imageIndex = request.question.imageData == nil ? history.lastIndex { $0.imageData != nil } : nil
        var messages = history.enumerated().map { index, message in
            self.message(for: message, includesImage: index == imageIndex)
        }
        var question = message(for: request.question, includesImage: true)
        if request.question.text.isEmpty {
            question.content.append(.text(ChatPersona.imageOnlyPrompt(language: request.replyLanguage)))
        }
        messages.append(question)
        return ClaudeRequestDTO(
            model: model,
            maxTokens: maxTokens,
            system: ChatPersona.instructions(replyLanguage: request.replyLanguage),
            messages: mergingConsecutiveRoles(messages),
            outputConfig: ClaudeRequestDTO.OutputConfig(effort: effort),
            tools: [webSearch]
        )
    }

    /// The same request with the paused reply added, unchanged, as a message of the assistant, and the container
    /// of the search, so the API resumes the turn.
    static func resuming(_ body: ClaudeRequestDTO, after reply: ClaudeResponseDTO) -> ClaudeRequestDTO {
        var resumed = body
        resumed.messages = mergingConsecutiveRoles(resumed.messages + [ClaudeRequestDTO.Message(
            role: "assistant",
            content: reply.rawContent.map(ClaudeRequestDTO.Block.raw)
        )])
        resumed.container = reply.container?.id ?? body.container
        return resumed
    }

    /// Text of the reply. The blocks of the web search and of the thinking are left out.
    static func text(of response: ClaudeResponseDTO) throws -> String {
        if response.stopReason == "refusal" { throw ChatRepositoryError.contentRejected }
        let text = response.content.filter { $0.type == "text" }.compactMap(\.text).joined()
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ClaudeServiceError.emptyReply
        }
        return text
    }

    static func error(statusCode: Int, data: Data) -> any Error {
        let detail = (try? JSONDecoder().decode(ClaudeErrorDTO.self, from: data))?.error
        let message = detail?.message?.lowercased() ?? ""
        switch statusCode {
        case 401, 403: return ChatRepositoryError.invalidAPIKey
        case 402: return ChatRepositoryError.insufficientCredit
        case 413: return ChatRepositoryError.conversationTooLong
        case 429: return ChatRepositoryError.quotaExceeded
        case 529: return ChatRepositoryError.providerOverloaded
        case 400 where message.contains("too long"): return ChatRepositoryError.conversationTooLong
        case 500...: return ChatRepositoryError.connectionFailed
        default: return ClaudeServiceError.http(statusCode, detail?.type)
        }
    }

    /// Type and message of an error response of the API. They describe the request, never the conversation.
    static func errorSummary(of data: Data) -> String {
        guard let detail = try? JSONDecoder().decode(ClaudeErrorDTO.self, from: data).error else {
            return String(data: data.prefix(300), encoding: .utf8) ?? "\(data.count) bytes"
        }
        return "\(detail.type ?? "-"): \(detail.message ?? "-")"
    }
}

/// Failures of the Claude API with no meaning for the app, which shows them as an unknown error.
enum ClaudeServiceError: Error, Equatable {
    case http(Int, String?)
    case emptyReply
    /// Anthropic's type and message of an error response, only for the log.
    case response(String)
}

private extension ClaudeChatService {
    func apiKey() async throws -> String {
        let key: String?
        do {
            key = try await keys.key(for: .claude)
        } catch LocalStoreError.authenticationFailed {
            throw ChatRepositoryError.authenticationFailed
        }
        guard let key, !key.isEmpty else { throw ChatRepositoryError.missingAPIKey }
        return key
    }

    /// Sends the body, trying again while the API is overloaded, and decodes the reply.
    func complete(_ body: ClaudeRequestDTO, url: URL, key: String) async throws -> ClaudeResponseDTO {
        var response = try await post(body, to: url, key: key)
        for delay in retryDelays where Self.retryableStatusCodes.contains(response.statusCode) {
            Self.log.failure("HTTP \(response.statusCode), trying again in \(delay)", error: Self.summary(response))
            try await Task.sleep(for: delay)
            response = try await post(body, to: url, key: key)
        }
        guard (200..<300).contains(response.statusCode) else {
            let error = Self.error(statusCode: response.statusCode, data: response.data)
            Self.log.failure("HTTP \(response.statusCode) · \(Self.errorSummary(of: response.data))", error: error)
            throw error
        }
        return try JSONDecoder().decode(ClaudeResponseDTO.self, from: response.data)
    }

    func post(_ body: ClaudeRequestDTO, to url: URL, key: String) async throws -> HTTPResponse {
        let headers = ["x-api-key": key, "anthropic-version": Self.apiVersion]
        do {
            return try await transport.send(url, method: .post, body: body, headers: headers)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            Self.log.failure("no response from the Claude API", error: error)
            throw ChatRepositoryError.connectionFailed
        }
    }

    static func summary(_ response: HTTPResponse) -> ClaudeServiceError {
        .response(errorSummary(of: response.data))
    }

    static func message(for message: ChatRequestDAO.Message, includesImage: Bool) -> ClaudeRequestDTO.Message {
        var blocks: [ClaudeRequestDTO.Block] = []
        if let imageData = message.imageData {
            blocks.append(includesImage ? imageBlock(for: imageData) : .text(omittedImageNote))
        }
        if !message.text.isEmpty {
            blocks.append(.text(message.text))
        }
        return ClaudeRequestDTO.Message(role: message.role == .user ? "user" : "assistant", content: blocks)
    }

    static func imageBlock(for data: Data) -> ClaudeRequestDTO.Block {
        let mediaType = data.starts(with: [0x89, 0x50, 0x4E, 0x47]) ? "image/png" : "image/jpeg"
        return .image(ClaudeRequestDTO.ImageSource(mediaType: mediaType, data: data.base64EncodedString()))
    }

    /// A reply that failed is left out of the conversation, so two messages of the user can follow each other.
    /// They are joined into one, so roles always alternate.
    static func mergingConsecutiveRoles(_ messages: [ClaudeRequestDTO.Message]) -> [ClaudeRequestDTO.Message] {
        var merged: [ClaudeRequestDTO.Message] = []
        for message in messages {
            if let last = merged.last, last.role == message.role {
                merged[merged.count - 1].content += message.content
            } else {
                merged.append(message)
            }
        }
        return merged
    }
}
