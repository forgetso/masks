import Foundation
import Testing
@testable import Masks

@Suite struct DiscoveryTests {
    @Test func anIssuerIsReadFromItsOpenIdConfiguration() async throws {
        let fake = Fake()
        let issuer = try await Discovery(transport: fake).issuer(fake.issuer)

        #expect(issuer.tokenEndpoint.absoluteString == "https://masks.example.com/token")
        #expect(issuer.registrationEndpoint?.absoluteString == "https://masks.example.com/register")
        #expect(issuer.codeChallengeMethodsSupported == ["S256"])
    }

    @Test func anIssuerFallsBackToTheOAuthMetadata() async throws {
        let fake = Fake()
        var metadata = fake.metadata
        metadata["registration_endpoint"] = nil
        fake.on("GET", "/.well-known/openid-configuration") { _ in (404, ["error": "not_found"]) }
        fake.on("GET", "/.well-known/oauth-authorization-server") { _ in (200, metadata) }

        let issuer = try await Discovery(transport: fake).issuer(fake.issuer)

        #expect(issuer.registrationEndpoint == nil)
    }

    @Test func anIssuerWhoseMetadataNamesAnotherIssuerIsRefused() async {
        let fake = Fake()
        var metadata = fake.metadata
        metadata["issuer"] = "https://evil.example.com"
        fake.on("GET", "/.well-known/openid-configuration") { _ in (200, metadata) }

        await #expect(throws: MasksError.otherIssuer(expected: fake.issuer, found: "https://evil.example.com")) {
            try await Discovery(transport: fake).issuer(fake.issuer)
        }
    }

    @Test func anIssuerThatAnswersNeitherIsUnreachable() async {
        let fake = Fake()
        fake.on("GET", "/.well-known/openid-configuration") { _ in (500, Data()) }

        await #expect(throws: MasksError.issuerUnreachable(fake.issuer)) {
            try await Discovery(transport: fake).issuer(fake.issuer)
        }
    }

    @Test func aProtectedResourceNamesItsAuthorizationServer() async throws {
        let fake = Fake()
        let origin = URL(string: "https://app.example.com")!
        fake.on("GET", "/.well-known/oauth-protected-resource", host: "app.example.com") { _ in
            (200, ["resource": "https://app.example.com/api", "authorization_servers": ["https://masks.example.com"],
                   "scopes_supported": ["app:read", "openid"]])
        }

        let found = try await Discovery(transport: fake).resource(at: origin)

        #expect(found.authorizationServers == [fake.issuer])
        #expect(Discovery.scopes(for: found) == ["openid", "profile", "email", "offline_access", "app:read"])
    }

    @Test func aProtectedResourcePathIsAppended() async throws {
        let fake = Fake()
        fake.on("GET", "/.well-known/oauth-protected-resource/mcp", host: "app.example.com") { _ in
            (200, ["resource": "https://app.example.com/mcp", "authorization_servers": ["https://masks.example.com"]])
        }

        let found = try await Discovery(transport: fake).resource(at: URL(string: "https://app.example.com")!, path: "/mcp")

        #expect(found.resource.absoluteString == "https://app.example.com/mcp")
        #expect(found.scopesSupported == nil)
    }

    @Test func somethingThatIsNotAProtectedResourceIsUnreachable() async {
        let fake = Fake()
        let origin = URL(string: "https://nothing.example.com")!
        fake.on("GET", "/.well-known/oauth-protected-resource", host: "nothing.example.com") { _ in (200, Data("<html>".utf8)) }

        await #expect(throws: MasksError.resourceUnreachable(origin)) {
            try await Discovery(transport: fake).resource(at: origin)
        }
    }
}
