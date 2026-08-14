import CoreLocation
import Foundation

/// Resolves a location fix to a short, human "neighbourhood, city" label
/// (e.g. "Śródmieście, Gdańsk") for display on the Home screen.
protocol AreaNameResolver: Sendable {
    func resolveAreaName(for fix: LocationFix) async -> String?
}

/// Real implementation, backed by Apple's reverse-geocoding service. This is
/// a separate request from Notice's own backend calls — the resolved name is
/// only ever shown on-device, never sent to Notice's server, which continues
/// to receive only coarse, rounded coordinates for discovery search.
final class CLGeocoderAreaNameResolver: AreaNameResolver {
    func resolveAreaName(for fix: LocationFix) async -> String? {
        let location = CLLocation(latitude: fix.latitude, longitude: fix.longitude)
        guard let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first else {
            return nil
        }
        let parts = [placemark.subLocality, placemark.locality].compactMap { $0 }
        guard !parts.isEmpty else { return nil }
        return parts.joined(separator: ", ")
    }
}

/// Deterministic, no-network resolver for previews and tests.
final class MockAreaNameResolver: AreaNameResolver {
    private let fixedName: String?

    init(fixedName: String? = "Śródmieście, Gdańsk") {
        self.fixedName = fixedName
    }

    func resolveAreaName(for fix: LocationFix) async -> String? { fixedName }
}
