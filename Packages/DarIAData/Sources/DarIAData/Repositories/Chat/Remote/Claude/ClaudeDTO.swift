import Foundation

/// Body of a Messages API call of the Claude API. Internal to DarIAData.
struct ClaudeRequestDTO: Encodable, Sendable, Equatable {
    struct Message: Encodable, Sendable, Equatable {
        /// "user" or "assistant".
        let role: String
        var content: [Block]
    }

    /// A text block or a base64 image block.
    struct Block: Encodable, Sendable, Equatable {
        let type: String
        var text: String?
        var source: ImageSource?

        static func text(_ text: String) -> Block {
            Block(type: "text", text: text)
        }

        static func image(_ source: ImageSource) -> Block {
            Block(type: "image", source: source)
        }
    }

    struct ImageSource: Encodable, Sendable, Equatable {
        let type: String
        let mediaType: String
        /// Base64 of the image.
        let data: String

        init(mediaType: String, data: String) {
            self.type = "base64"
            self.mediaType = mediaType
            self.data = data
        }
    }

    /// How much the model thinks before answering: "low" keeps chat replies quick and cheap.
    struct OutputConfig: Encodable, Sendable, Equatable {
        let effort: String
    }

    let model: String
    let maxTokens: Int
    /// The persona of DarIA.
    let system: String
    let messages: [Message]
    let outputConfig: OutputConfig

    enum CodingKeys: String, CodingKey {
        case model
        case maxTokens = "max_tokens"
        case system
        case messages
        case outputConfig = "output_config"
    }
}

extension ClaudeRequestDTO.ImageSource {
    enum CodingKeys: String, CodingKey {
        case type
        case mediaType = "media_type"
        case data
    }
}

/// Reply of a Messages API call. Internal to DarIAData.
struct ClaudeResponseDTO: Decodable, Sendable {
    /// Blocks of the reply. Only "text" blocks are the answer: "thinking" blocks are skipped.
    struct Block: Decodable, Sendable {
        let type: String
        let text: String?
    }

    let content: [Block]
    /// "end_turn" when the model finished, "refusal" when it declined, "max_tokens" when it was cut off.
    let stopReason: String?

    enum CodingKeys: String, CodingKey {
        case content
        case stopReason = "stop_reason"
    }
}

/// Body of an error response of the Claude API. Internal to DarIAData.
struct ClaudeErrorDTO: Decodable, Sendable {
    struct Detail: Decodable, Sendable {
        /// e.g. "authentication_error", "billing_error", "rate_limit_error", "overloaded_error".
        let type: String?
        let message: String?
    }

    let error: Detail
}
