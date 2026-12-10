import Foundation

/// Answers with Google's Gemini through the `generateContent` call of the Gemini API, including questions about
/// images. The API key of the user is read from `ProviderKeyStore`, behind Face ID / Touch ID.
/// It keeps no state: every call sends the persona and the conversation.
struct GeminiChatService: ChatProviderService {
    static let configuration = RepositoryConfiguration(
        baseURL: "https://generativelanguage.googleapis.com/v1beta",
        serviceNames: ["models/gemini-3.8-flash:generateContent"]
    )

    let transport: any HTTPTransport
    let keys: any ProviderKeyStoring
    /// Waits before each new attempt when the model is overloaded or fails on Google's side.
    var retryDelays: [Duration] = [.seconds(1), .seconds(3)]

    func send(_ request: ChatRequestDAO) async throws -> ChatResponseDAO {
        let key = try await apiKey()
        let url = try Self.configuration.url(for: Self.configuration.serviceNames[0])
        let body = Self.body(for: request)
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
        return try ChatResponseDAO(modelText: Self.reply(from: response.data))
    }
}

extension GeminiChatService {
    static let log = DataLogger(category: "gemini")
    /// Errors on Google's side that often go away on their own: internal error and model overloaded.
    static let retryableStatusCodes: Set = [500, 503]

    /// Status and message of an error response of the API. They describe the request, never the conversation.
    static func errorSummary(of data: Data) -> String {
        guard let detail = try? JSONDecoder().decode(GeminiErrorDTO.self, from: data).error else {
            return String(data: data.prefix(300), encoding: .utf8) ?? "\(data.count) bytes"
        }
        return "\(detail.status ?? "-"): \(detail.message ?? "-")"
    }

    /// Number of earlier messages sent with each question.
    static let historyLimit = 40
    /// Takes the place of an older image, so the model knows there was one. Only the latest image is sent.
    static let omittedImageNote = "[The user attached an image here.]"
    /// Finish reasons of an answer the model stopped for safety or policy reasons.
    static let blockedReasons: Set = ["SAFETY", "RECITATION", "PROHIBITED_CONTENT", "BLOCKLIST", "SPII", "IMAGE_SAFETY"]

    static func body(for request: ChatRequestDAO) -> GeminiRequestDTO {
        let history = Array(request.history.suffix(historyLimit))
        // When the question has no image, the latest image of the history is the one the user is talking about.
        let imageIndex = request.question.imageData == nil ? history.lastIndex { $0.imageData != nil } : nil
        var contents = history.enumerated().map { index, message in
            content(for: message, includesImage: index == imageIndex)
        }
        var question = content(for: request.question, includesImage: true)
        if request.question.text.isEmpty {
            let prompt = ChatPersona.imageOnlyPrompt(language: request.replyLanguage)
            question.parts.append(GeminiRequestDTO.Part(text: prompt))
        }
        contents.append(question)
        let instructions = ChatPersona.instructions(replyLanguage: request.replyLanguage)
        return GeminiRequestDTO(
            systemInstruction: GeminiRequestDTO.Content(parts: [GeminiRequestDTO.Part(text: instructions)]),
            contents: contents
        )
    }

    static func reply(from data: Data) throws -> String {
        let response = try JSONDecoder().decode(GeminiResponseDTO.self, from: data)
        if response.promptFeedback?.blockReason != nil { throw ChatRepositoryError.contentRejected }
        let candidate = response.candidates?.first
        let text = (candidate?.content?.parts ?? [])
            .filter { $0.thought != true }
            .compactMap(\.text)
            .joined()
        guard text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return text }
        if let reason = candidate?.finishReason, blockedReasons.contains(reason) {
            throw ChatRepositoryError.contentRejected
        }
        throw GeminiServiceError.emptyReply
    }

    static func error(statusCode: Int, data: Data) -> any Error {
        let detail = (try? JSONDecoder().decode(GeminiErrorDTO.self, from: data))?.error
        let message = detail?.message?.lowercased() ?? ""
        switch statusCode {
        case 401, 403:
            return ChatRepositoryError.invalidAPIKey
        case 429:
            return ChatRepositoryError.quotaExceeded
        case 400 where message.contains("api key"):
            return ChatRepositoryError.invalidAPIKey
        case 400 where message.contains("token") && message.contains("exceed"):
            return ChatRepositoryError.conversationTooLong
        case 503:
            return ChatRepositoryError.providerOverloaded
        case 500...:
            return ChatRepositoryError.connectionFailed
        default:
            return GeminiServiceError.http(statusCode, detail?.status)
        }
    }
}

/// Failures of the Gemini API with no meaning for the app, which shows them as an unknown error.
enum GeminiServiceError: Error, Equatable {
    case http(Int, String?)
    case emptyReply
    /// Google's status and message of an error response, only for the log.
    case response(String)
}

private extension GeminiChatService {
    func post(_ body: GeminiRequestDTO, to url: URL, key: String) async throws -> HTTPResponse {
        do {
            return try await transport.send(url, method: .post, body: body, headers: ["x-goog-api-key": key])
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            Self.log.failure("no response from the Gemini API", error: error)
            throw ChatRepositoryError.connectionFailed
        }
    }

    static func summary(_ response: HTTPResponse) -> GeminiServiceError {
        .response(errorSummary(of: response.data))
    }

    func apiKey() async throws -> String {
        let key: String?
        do {
            key = try await keys.key(for: .gemini)
        } catch LocalStoreError.authenticationFailed {
            throw ChatRepositoryError.authenticationFailed
        }
        guard let key, !key.isEmpty else { throw ChatRepositoryError.missingAPIKey }
        return key
    }

    static func content(for message: ChatRequestDAO.Message, includesImage: Bool) -> GeminiRequestDTO.Content {
        var parts: [GeminiRequestDTO.Part] = []
        if let imageData = message.imageData {
            parts.append(includesImage ? imagePart(for: imageData) : GeminiRequestDTO.Part(text: omittedImageNote))
        }
        if !message.text.isEmpty {
            parts.append(GeminiRequestDTO.Part(text: message.text))
        }
        return GeminiRequestDTO.Content(role: message.role == .user ? "user" : "model", parts: parts)
    }

    static func imagePart(for data: Data) -> GeminiRequestDTO.Part {
        let inlineData = GeminiRequestDTO.InlineData(mimeType: mimeType(of: data), data: data.base64EncodedString())
        return GeminiRequestDTO.Part(inlineData: inlineData)
    }

    /// The app sends JPEG, but a PNG is recognised too by its signature.
    static func mimeType(of data: Data) -> String {
        data.starts(with: [0x89, 0x50, 0x4E, 0x47]) ? "image/png" : "image/jpeg"
    }
}
