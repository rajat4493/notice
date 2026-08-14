import Foundation
import MapKit

/// A place referenced by a discovery, used to open Apple Maps.
struct DiscoveryPlace: Codable, Equatable, Sendable {
    let name: String
    let latitude: Double
    let longitude: Double

    /// Opens Apple Maps centered on this place with walking directions.
    /// Shared by `DiscoveryCardView` and `DiscoveryDetailSheet` so the
    /// `MKMapItem` construction lives in exactly one place.
    @MainActor
    func openInMaps() {
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = name
        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}

/// A cited source for a discovery's factual claims.
struct DiscoverySource: Codable, Equatable, Sendable {
    let title: String
    let url: URL
    let publisher: String
}

/// A quiet, sourced aside about the surrounding area, shown alongside the
/// empty state when nothing nearby cleared the bar for a full discovery.
struct AreaFact: Codable, Equatable, Sendable {
    let text: String
    let source: DiscoverySource
}

/// A real, sourced thumbnail — never fabricated, never AI-generated, and
/// never written by the model server-side (see `backend/src/discoverService.ts`).
/// Optional: most discoveries won't have one. `PresentationStyle.resolve`
/// treats its presence/size as one of the (local, free) signals for
/// choosing a discovery's presentation style.
struct DiscoveryMedia: Codable, Equatable, Sendable {
    let url: URL
    let width: Int
    let height: Int
}

/// The app's strict domain model for a discovery, distinct from the API DTO.
/// Constructed only via a validating conversion from `DiscoveryDTO` so the
/// rest of the app can rely on well-formed data.
struct Discovery: Codable, Identifiable, Equatable, Sendable {
    let id: String
    let category: DiscoveryCategory
    let truthLabel: TruthLabel
    let lookInstruction: String
    let title: String
    let story: String
    let whyItMatters: String
    let more: String?
    let distanceMeters: Int
    let bearingDegrees: Double
    let place: DiscoveryPlace
    let source: DiscoverySource
    let confidence: Confidence
    let media: DiscoveryMedia?
}
