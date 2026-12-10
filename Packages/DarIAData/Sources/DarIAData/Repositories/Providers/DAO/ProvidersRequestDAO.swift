import Foundation

/// Stored format of the Providers data, written by the repository. Internal to DarIAData.
/// Keep its coding keys equal to ProvidersResponseDAO's, so what is saved can be read back.
/// Providers are stored by raw value, so a provider removed from the app does not break the stored data.
struct ProvidersRequestDAO: Encodable, Sendable {
    let providers: [String]
    let selected: String
    let isAutomatic: Bool

    init(_ request: some ProvidersRequestProtocol) {
        providers = request.providers.map(\.rawValue)
        selected = request.selected.rawValue
        isAutomatic = request.isAutomatic
    }
}
