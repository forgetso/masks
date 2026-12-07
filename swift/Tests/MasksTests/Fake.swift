import Foundation
@testable import Masks

final class Fake: Transport, @unchecked Sendable {
    typealias Answer = (URLRequest) throws -> (Int, Any)

    private let lock = NSLock()
    private var answers: [String: Answer] = [:]
    private(set) var seen: [URLRequest] = []

    let issuer = URL(string: "https://masks.example.com")!

    var metadata: [String: Any] {
        [
            "issuer": issuer.absoluteString,
            "authorization_endpoint": "\(issuer)/authorize",
            "token_endpoint": "\(issuer)/token",
            "registration_endpoint": "\(issuer)/register",
            "revocation_endpoint": "\(issuer)/revoke",
            "jwks_uri": "\(issuer)/.well-known/jwks.json",
            "authorization_response_iss_parameter_supported": true,
            "code_challenge_methods_supported": ["S256"],
        ]
    }

    init() {
        on("GET", "/.well-known/openid-configuration") { [metadata] _ in (200, metadata) }
        on("GET", "/.well-known/jwks.json") { _ in (200, Contract.jwks) }
    }

    func on(_ method: String, _ path: String, host: String? = nil, _ answer: @escaping Answer) {
        lock.withLock { answers["\(method) \(host ?? "masks.example.com")\(path)"] = answer }
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url!
        let key = "\(request.httpMethod ?? "GET") \(url.host ?? "")\(url.path)"
        let answer = lock.withLock { () -> Answer? in
            seen.append(request)
            return answers[key]
        }

        guard let answer else { return (Data(), HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!) }

        let (status, body) = try answer(request)
        let data: Data
        if let raw = body as? Data {
            data = raw
        } else {
            data = try JSONSerialization.data(withJSONObject: body)
        }
        return (data, HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!)
    }

    func requests(to path: String) -> [URLRequest] {
        lock.withLock { seen.filter { $0.url?.path == path } }
    }

    static func form(_ request: URLRequest) -> [String: String] {
        Form.decode(request.httpBody ?? Data())
    }

    static func json(_ request: URLRequest) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: request.httpBody ?? Data())) as? [String: Any] ?? [:]
    }

    static func idToken(_ claims: [String: Any], key: String = "signing") -> String {
        let now = Int(Date.now.timeIntervalSince1970)
        let defaults: [String: Any] = ["iss": "https://masks.example.com", "aud": "client-1", "iat": now, "exp": now + 3600]
        let kid = Contract.keys[key]!["kid"]!
        let alg = Contract.keys[key]!["alg"]!

        return Contract.sign(header: ["alg": alg, "kid": kid, "typ": "JWT"], claims: defaults.merging(claims) { _, given in given }, key: key)
    }
}

extension Issuer {
    static let example = Issuer(
        issuer: URL(string: "https://masks.example.com")!,
        authorizationEndpoint: URL(string: "https://masks.example.com/authorize")!,
        tokenEndpoint: URL(string: "https://masks.example.com/token")!,
        registrationEndpoint: URL(string: "https://masks.example.com/register")!,
        revocationEndpoint: URL(string: "https://masks.example.com/revoke")!,
        jwksUri: URL(string: "https://masks.example.com/.well-known/jwks.json")!,
        authorizationResponseIssParameterSupported: true
    )
}

extension Account {
    static func example(expiresIn: TimeInterval = 3600, refreshToken: String? = "refresh-1") -> Account {
        Account(
            issuer: .example,
            client: Client(clientId: "client-1", registrationAccessToken: "reg-1",
                           registrationClientUri: URL(string: "https://masks.example.com/register/client-1")),
            scopes: ["openid", "offline_access", "app:read"],
            resource: URL(string: "https://app.example.com/api"),
            tokens: Tokens(accessToken: "access-1", refreshToken: refreshToken, expiresAt: Date(timeIntervalSinceNow: expiresIn))
        )
    }
}
