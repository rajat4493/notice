import Foundation

/// A random, non-personal installation identifier sent as the
/// `X-Notice-Device-Id` header purely so the backend can rate-limit abuse.
/// It is generated once with `UUID()` (never derived from IDFA, Apple ID, or
/// any personally identifying value) and persisted in `UserDefaults` so it
/// survives relaunches but resets on reinstall.
enum InstallationIdentity {
    private static let defaultsKey = "com.headsup.notice.installationId"

    static func currentOrCreate(defaults: UserDefaults = .standard) -> String {
        if let existing = defaults.string(forKey: defaultsKey), !existing.isEmpty {
            return existing
        }
        let newId = UUID().uuidString
        defaults.set(newId, forKey: defaultsKey)
        return newId
    }
}
