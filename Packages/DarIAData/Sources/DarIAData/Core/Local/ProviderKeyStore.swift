import Foundation
import LocalAuthentication
import Security

/// API keys of the providers that need one. Shared by the Providers repository, which saves them, and the
/// Chat services, which read them.
protocol ProviderKeyStoring: Sendable {
    /// The key of the provider, or `nil` when none is saved. Reading it may ask for Face ID / Touch ID.
    /// Throws `LocalStoreError.authenticationFailed` when the user cancels or fails it.
    func key(for kind: ChatProvider.Kind) async throws -> String?
    /// Whether a key is saved, without asking for Face ID / Touch ID.
    func hasKey(for kind: ChatProvider.Kind) async throws -> Bool
    /// Saves the key, replacing the previous one.
    func save(_ key: String, for kind: ChatProvider.Kind) async throws
    /// Removes the key. Does nothing when there is none.
    func remove(for kind: ChatProvider.Kind) async throws
}

/// Keeps each key in the Keychain, on this device only, behind Face ID / Touch ID. The key is asked for once per
/// launch: after that it stays in memory, so the user is not asked again for every message.
actor ProviderKeyStore: ProviderKeyStoring {
    /// The one instance of the app, so a key saved in ProviderSelector replaces the one Chat keeps in memory.
    static let shared = ProviderKeyStore()

    private let service: String
    private var unlocked: [ChatProvider.Kind: String] = [:]

    init(service: String = (Bundle.main.bundleIdentifier ?? "app") + ".apiKeys") {
        self.service = service
    }

    func key(for kind: ChatProvider.Kind) throws -> String? {
        if let key = unlocked[kind] { return key }
        var query = baseQuery(for: kind)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        query[kSecUseAuthenticationContext as String] = Self.authenticationContext()
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        try Self.check(status)
        guard let data = item as? Data, let key = String(data: data, encoding: .utf8) else { return nil }
        unlocked[kind] = key
        return key
    }

    func hasKey(for kind: ChatProvider.Kind) throws -> Bool {
        if unlocked[kind] != nil { return true }
        var query = baseQuery(for: kind)
        let context = LAContext()
        context.interactionNotAllowed = true
        query[kSecUseAuthenticationContext as String] = context
        let status = SecItemCopyMatching(query as CFDictionary, nil)
        // The item exists but reading it would need Face ID: that is still a saved key.
        if status == errSecSuccess || status == errSecInteractionNotAllowed { return true }
        if status == errSecItemNotFound { return false }
        throw LocalStoreError.keychain(status)
    }

    func save(_ key: String, for kind: ChatProvider.Kind) throws {
        try remove(for: kind)
        var error: Unmanaged<CFError>?
        guard let access = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly,
            .biometryAny,
            &error
        ) else {
            throw LocalStoreError.authenticationFailed
        }
        var item = baseQuery(for: kind)
        item[kSecValueData as String] = Data(key.utf8)
        item[kSecAttrAccessControl as String] = access
        try Self.check(SecItemAdd(item as CFDictionary, nil))
        unlocked[kind] = key
    }

    func remove(for kind: ChatProvider.Kind) throws {
        unlocked[kind] = nil
        let status = SecItemDelete(baseQuery(for: kind) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw LocalStoreError.keychain(status)
        }
    }
}

private extension ProviderKeyStore {
    func baseQuery(for kind: ChatProvider.Kind) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: kind.rawValue,
            kSecUseDataProtectionKeychain as String: true
        ]
    }

    /// Context that shows Face ID / Touch ID with the reason of the app's String Catalog.
    static func authenticationContext() -> LAContext {
        let context = LAContext()
        context.localizedReason = Bundle.main.localizedString(
            forKey: "security.unlockAPIKey",
            value: "Unlock your API key",
            table: nil
        )
        return context
    }

    static func check(_ status: OSStatus) throws {
        switch status {
        case errSecSuccess: return
        case errSecUserCanceled, errSecAuthFailed, errSecNotAvailable: throw LocalStoreError.authenticationFailed
        default: throw LocalStoreError.keychain(status)
        }
    }
}
