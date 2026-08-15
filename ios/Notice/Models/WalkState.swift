import Foundation

/// States of the walk/discovery flow, driven by `WalkEngine`.
enum WalkState: Equatable, Sendable {
    case idle
    case requestingPermission
    case locating
    case searching
    case discovery(Discovery)
    case empty(message: String, retryAfterMeters: Int, areaFact: AreaFact?)
    case error(WalkError)
    case cooldown(secondsRemaining: Int)

    /// Just the case name, for logging — never a discovery's contents.
    var debugKind: String {
        switch self {
        case .idle: "idle"
        case .requestingPermission: "requestingPermission"
        case .locating: "locating"
        case .searching: "searching"
        case .discovery: "discovery"
        case .empty: "empty"
        case .error: "error"
        case .cooldown: "cooldown"
        }
    }
}

/// Typed error states so the UI never has to guess at failure meaning.
enum WalkError: Error, Equatable, Sendable {
    case permissionDenied
    case permissionRestricted
    case offline
    case server(message: String)
    case decodingFailed
    case unknown

    var userFacingMessage: String {
        switch self {
        case .permissionDenied, .permissionRestricted:
            "Notice needs location access to find what's nearby."
        case .offline:
            "Notice can't reach the server right now."
        case .server(let message):
            message
        case .decodingFailed:
            "Something unexpected came back from the server."
        case .unknown:
            "Something went wrong. Please try again."
        }
    }
}
