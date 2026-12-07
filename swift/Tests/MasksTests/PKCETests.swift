import Foundation
import Testing
@testable import Masks

@Suite struct PKCETests {
    @Test func theChallengeIsTheS256OfTheVerifier() {
        let pkce = PKCE(verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")

        #expect(pkce.challenge == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
    }

    @Test func aFreshVerifierIsLongEnoughAndUrlSafe() {
        let pkce = PKCE()
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_")

        #expect(pkce.verifier.count == 43)
        #expect(pkce.verifier.unicodeScalars.allSatisfy { allowed.contains($0) })
        #expect(PKCE().verifier != pkce.verifier)
    }

    @Test func base64urlRoundTrips() {
        let bytes = Data([0, 255, 254, 1, 62, 63])

        #expect(Data(base64url: bytes.base64url) == bytes)
        #expect(!bytes.base64url.contains("="))
    }

    @Test func aJwtPayloadIsReadWithoutVerifying() {
        let token = Fake.idToken(["sub": "ada", "name": "Ada", "nonce": "n-1"])

        #expect(JWT.payload(token)?["sub"] as? String == "ada")
        #expect(JWT.payload("not.a.jwt") == nil)
        #expect(JWT.payload("x") == nil)
    }
}
