import Foundation

/// Body of a `generateContent` call of the Gemini API. Internal to DarIAData.
struct GeminiRequestDTO: Encodable, Sendable, Equatable {
    struct Content: Encodable, Sendable, Equatable {
        /// "user" or "model". The system instruction has none.
        var role: String?
        var parts: [Part]
    }

    /// Text or an inline image. Only one of the two is set.
    struct Part: Encodable, Sendable, Equatable {
        var text: String?
        var inlineData: InlineData?
    }

    struct InlineData: Encodable, Sendable, Equatable {
        let mimeType: String
        /// Base64 of the image.
        let data: String
    }

    let systemInstruction: Content
    let contents: [Content]
}

/// Reply of a `generateContent` call. Internal to DarIAData.
struct GeminiResponseDTO: Decodable, Sendable {
    struct Candidate: Decodable, Sendable {
        let content: Content?
        /// "STOP" when the model finished. "SAFETY", "PROHIBITED_CONTENT" and similar when it was blocked.
        let finishReason: String?
    }

    struct Content: Decodable, Sendable {
        let parts: [Part]?
    }

    struct Part: Decodable, Sendable {
        let text: String?
        /// True for a summary of the model's reasoning, which is not part of the answer.
        let thought: Bool?
    }

    struct PromptFeedback: Decodable, Sendable {
        /// Set when the question itself was blocked.
        let blockReason: String?
    }

    let candidates: [Candidate]?
    let promptFeedback: PromptFeedback?
}

/// Body of an error response of the Gemini API. Internal to DarIAData.
struct GeminiErrorDTO: Decodable, Sendable {
    struct Detail: Decodable, Sendable {
        let code: Int?
        let message: String?
        /// e.g. "INVALID_ARGUMENT", "PERMISSION_DENIED", "RESOURCE_EXHAUSTED".
        let status: String?
    }

    let error: Detail
}
