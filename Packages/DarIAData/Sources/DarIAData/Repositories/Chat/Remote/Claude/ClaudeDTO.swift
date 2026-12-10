import Foundation

/// Body of a Messages API call of the Claude API. Internal to DarIAData.
struct ClaudeRequestDTO: Encodable, Sendable, Equatable {
    struct Message: Encodable, Sendable, Equatable {
        /// "user" or "assistant".
        let role: String
        var content: [Block]
    }

    /// A text block, a base64 image block, or a block of a paused turn sent back as it came (`raw`).
    struct Block: Encodable, Sendable, Equatable {
        let type: String
        var text: String?
        var source: ImageSource?
        /// Block of a reply sent back unchanged, such as a web search and its results.
        var raw: ClaudeJSONValue?

        static func text(_ text: String) -> Block {
            Block(type: "text", text: text)
        }

        static func image(_ source: ImageSource) -> Block {
            Block(type: "image", source: source)
        }

        static func raw(_ value: ClaudeJSONValue) -> Block {
            Block(type: "raw", raw: value)
        }

        func encode(to encoder: any Encoder) throws {
            if let raw {
                try raw.encode(to: encoder)
                return
            }
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(type, forKey: .type)
            try container.encodeIfPresent(text, forKey: .text)
            try container.encodeIfPresent(source, forKey: .source)
        }
    }

    /// Server tool the model may use, run by Anthropic. Today only web search.
    struct Tool: Encodable, Sendable, Equatable {
        let type: String
        let name: String
        /// Most searches the model may run for one reply.
        let maxUses: Int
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
    var messages: [Message]
    let outputConfig: OutputConfig
    let tools: [Tool]
    /// Container of the web search filtering, sent back when a paused turn resumes.
    var container: String?

    enum CodingKeys: String, CodingKey {
        case model
        case maxTokens = "max_tokens"
        case system
        case messages
        case outputConfig = "output_config"
        case tools
        case container
    }
}

extension ClaudeRequestDTO.Block {
    enum CodingKeys: String, CodingKey {
        case type
        case text
        case source
    }
}

extension ClaudeRequestDTO.Tool {
    enum CodingKeys: String, CodingKey {
        case type
        case name
        case maxUses = "max_uses"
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
    /// Blocks of the reply. Only "text" blocks are the answer: "thinking", "server_tool_use" and
    /// "web_search_tool_result" blocks are skipped.
    struct Block: Decodable, Sendable {
        let type: String
        let text: String?
    }

    struct Container: Decodable, Sendable {
        let id: String
    }

    let content: [Block]
    /// The same blocks as they came, to send them back when the turn is paused.
    let rawContent: [ClaudeJSONValue]
    /// "end_turn" when the model finished, "refusal" when it declined, "max_tokens" when it was cut off,
    /// "pause_turn" when a long web search paused the turn and it must be sent again to go on.
    let stopReason: String?
    let container: Container?

    enum CodingKeys: String, CodingKey {
        case content
        case stopReason = "stop_reason"
        case container
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        content = try container.decode([Block].self, forKey: .content)
        rawContent = try container.decode([ClaudeJSONValue].self, forKey: .content)
        stopReason = try container.decodeIfPresent(String.self, forKey: .stopReason)
        self.container = try container.decodeIfPresent(Container.self, forKey: .container)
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
