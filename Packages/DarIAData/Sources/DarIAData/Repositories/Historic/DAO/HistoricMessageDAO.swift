import Foundation

/// Stored format of one message of a conversation. Internal to DarIAData: HistoricEntity keeps the messages of a
/// conversation encoded as JSON, so they are read and written with the conversation. The role is stored by name.
struct HistoricMessageDAO: Codable, Equatable, Sendable, HistoricMessageProtocol {
    let isUser: Bool
    let text: String
    let date: Date
    let providerID: String?

    var role: ChatRole {
        isUser ? .user : .assistant
    }

    init(_ message: any HistoricMessageProtocol) {
        isUser = message.role == .user
        text = message.text
        date = message.date
        providerID = message.providerID
    }

    static func encoded(_ messages: [Self]) -> Data {
        (try? JSONEncoder().encode(messages)) ?? Data()
    }

    /// The messages stored in `data`, or none when it holds no valid list.
    static func decoded(_ data: Data) -> [Self] {
        (try? JSONDecoder().decode([Self].self, from: data)) ?? []
    }
}
