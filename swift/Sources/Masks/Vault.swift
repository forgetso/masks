import Foundation
import Security

public protocol Vault: Sendable {
    func read() throws -> Data?
    func write(_ data: Data) throws
    func erase() throws
}

public struct Keychain: Vault {
    let service: String
    let account: String

    public init(service: String = Bundle.main.bundleIdentifier ?? "masks", account: String = "masks") {
        self.service = service
        self.account = account
    }

    var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    public func read() throws -> Data? {
        var asked = query
        asked[kSecReturnData as String] = true
        asked[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(asked as CFDictionary, &item)

        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw MasksError.keychain(status) }

        return item as? Data
    }

    public func write(_ data: Data) throws {
        let changes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        var status = SecItemUpdate(query as CFDictionary, changes as CFDictionary)

        if status == errSecItemNotFound {
            status = SecItemAdd(query.merging(changes) { _, new in new } as CFDictionary, nil)
        }

        guard status == errSecSuccess else { throw MasksError.keychain(status) }
    }

    public func erase() throws {
        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess || status == errSecItemNotFound else { throw MasksError.keychain(status) }
    }
}

public final class MemoryVault: Vault, @unchecked Sendable {
    private let lock = NSLock()
    private var held: Data?

    public init(_ held: Data? = nil) {
        self.held = held
    }

    public func read() throws -> Data? {
        lock.withLock { held }
    }

    public func write(_ data: Data) throws {
        lock.withLock { held = data }
    }

    public func erase() throws {
        lock.withLock { held = nil }
    }
}
