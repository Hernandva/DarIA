import Foundation

/// Stored format of the Providers data, read by the repository. Internal to DarIAData:
/// the app only sees ProvidersResponseProtocol. Keep its coding keys equal to ProvidersRequestDAO's.
struct ProvidersResponseDAO: Decodable, Sendable, ProvidersResponseProtocol {
    let providers: [ChatProvider.Kind]
    let selected: ChatProvider.Kind

    init(providers: [ChatProvider.Kind], selected: ChatProvider.Kind) {
        self.providers = providers
        self.selected = selected
    }

    /// Drops the providers the app no longer supports, adds the new ones at the end and falls back to the
    /// default provider when the stored selection is gone.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let stored = try container.decode([String].self, forKey: .providers).compactMap(ChatProvider.Kind.init)
        let missing = ChatProvider.Kind.allCases.filter { !stored.contains($0) }
        providers = stored + missing
        let selectedValue = try container.decode(String.self, forKey: .selected)
        selected = ChatProvider.Kind(rawValue: selectedValue) ?? Self.initial.selected
    }

    /// Value read when nothing has been saved yet: every provider, with the default one selected.
    static let initial = ProvidersResponseDAO(
        providers: ChatProvider.Kind.allCases,
        selected: ChatProvider.appleIntelligence.kind
    )
}

private extension ProvidersResponseDAO {
    enum CodingKeys: String, CodingKey {
        case providers
        case selected
    }
}

/// Lets the repository save a value it read, after changing it.
extension ProvidersResponseDAO: ProvidersRequestProtocol {}
