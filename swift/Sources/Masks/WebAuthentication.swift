#if canImport(AuthenticationServices)
import AuthenticationServices
import Foundation

@MainActor
public enum WebAuthentication {
    public static func signIn(at url: URL, callbackScheme: String, ephemeral: Bool = false) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: url, callback: .customScheme(callbackScheme)) { callback, error in
                if let callback {
                    continuation.resume(returning: callback)
                } else if let failure = error as? ASWebAuthenticationSessionError, failure.code == .canceledLogin {
                    continuation.resume(throwing: MasksError.signInCancelled)
                } else {
                    continuation.resume(throwing: error ?? MasksError.signInCancelled)
                }
            }

            session.presentationContextProvider = Anchor.shared
            session.prefersEphemeralWebBrowserSession = ephemeral
            session.start()
        }
    }
}

final class Anchor: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = Anchor()

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            #if canImport(UIKit)
            UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap(\.windows)
                .first { $0.isKeyWindow } ?? ASPresentationAnchor()
            #else
            NSApplication.shared.keyWindow ?? ASPresentationAnchor()
            #endif
        }
    }
}
#endif
