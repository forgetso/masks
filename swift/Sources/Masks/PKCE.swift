import CryptoKit
import Foundation
import Security

public struct PKCE: Sendable, Equatable, Codable {
    public let verifier: String

    public init() {
        verifier = Random.base64url(bytes: 32)
    }

    public init(verifier: String) {
        self.verifier = verifier
    }

    public var challenge: String {
        Data(SHA256.hash(data: Data(verifier.utf8))).base64url
    }
}

public enum Random {
    public static func base64url(bytes count: Int) -> String {
        var bytes = [UInt8](repeating: 0, count: count)
        let status = SecRandomCopyBytes(kSecRandomDefault, count, &bytes)

        precondition(status == errSecSuccess, "the system has no random bytes")

        return Data(bytes).base64url
    }
}

public extension Data {
    var base64url: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    init?(base64url text: String) {
        var padded = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while padded.count % 4 != 0 { padded.append("=") }
        self.init(base64Encoded: padded)
    }
}
