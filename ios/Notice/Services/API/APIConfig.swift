import Foundation

/// Central, obvious place for the backend base URL.
///
/// The value is read from the `API_BASE_URL` Info.plist key, which in turn
/// is populated per build configuration from `Config/Debug.xcconfig` and
/// `Config/Release.xcconfig` (see project.yml). This keeps the URL out of
/// source so switching environments never means editing Swift.
///
/// This app never contains, requests, logs, or stores an OpenAI API key or
/// any other backend secret. It only ever calls `baseURL + /v1/discover`
/// and `baseURL + /health` over HTTP(S), authenticated purely by a random,
/// non-personal installation UUID (see `InstallationIdentity`).
enum APIConfig {
    static var baseURL: URL {
        guard
            let raw = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
            let url = URL(string: raw)
        else {
            // Never crash on missing/malformed config — fall back quietly.
            // A misconfigured build should show the app's own offline/error
            // state on first network call, not terminate the process.
            #if DEBUG
            print("⚠️ API_BASE_URL missing or invalid in Info.plist — check Debug/Release.xcconfig. Falling back to a placeholder URL.")
            #endif
            return URL(string: "https://notice-backend.example.com")!
        }
        return url
    }

    static let requestTimeout: TimeInterval = 20
    static let deviceIdHeaderName = "X-Notice-Device-Id"
}
