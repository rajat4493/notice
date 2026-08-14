import Foundation

/// Pure logic for turning a discovery's distance/bearing into human copy.
/// Kept free of SwiftUI/CoreLocation so it's trivially unit-testable.
enum DirectionPhrasing {
    /// Heading accuracy (degrees) below which we trust the device's compass
    /// enough to phrase directions as left/right/ahead/behind. Above this,
    /// or when heading data is stale/absent, always use map-relative
    /// phrasing (e.g. "toward the river") instead.
    static let goodAccuracyThresholdDegrees: Double = 20

    /// Maximum age of a heading sample before it's considered stale.
    static let maxHeadingAgeSeconds: TimeInterval = 5

    struct HeadingQuality {
        let headingDegrees: Double?
        let accuracyDegrees: Double?
        let sampleAge: TimeInterval?

        var isGood: Bool {
            guard let accuracyDegrees, accuracyDegrees >= 0, accuracyDegrees < goodAccuracyThresholdDegrees else {
                return false
            }
            guard let sampleAge, sampleAge <= maxHeadingAgeSeconds else {
                return false
            }
            return headingDegrees != nil
        }
    }

    /// Builds the "distance and direction" line for a discovery card.
    /// - Parameters:
    ///   - distanceMeters: distance to the discovery from `discovery.distanceMeters`.
    ///   - bearingDegrees: absolute bearing to the discovery from `discovery.bearingDegrees`.
    ///   - heading: current device heading quality/value, if any.
    ///   - placeName: fallback place-ish descriptor for map-relative phrasing (e.g. "the river").
    static func distanceDirectionText(
        distanceMeters: Int,
        bearingDegrees: Double,
        heading: HeadingQuality,
        mapRelativeDescriptor: String?
    ) -> String {
        let distanceText = formattedDistance(distanceMeters)

        if heading.isGood, let headingDegrees = heading.headingDegrees {
            let relative = relativeDirection(bearingDegrees: bearingDegrees, headingDegrees: headingDegrees)
            return "\(distanceText) \(relative)"
        }

        if let mapRelativeDescriptor, !mapRelativeDescriptor.isEmpty {
            return "About \(distanceText) toward \(mapRelativeDescriptor)"
        }
        return "About \(distanceText) away"
    }

    static func formattedDistance(_ meters: Int) -> String {
        if meters < 1000 {
            return "\(meters) m"
        }
        let km = Double(meters) / 1000
        return String(format: "%.1f km", km)
    }

    /// Converts an absolute bearing + current heading into left/right/ahead/behind phrasing.
    static func relativeDirection(bearingDegrees: Double, headingDegrees: Double) -> String {
        var delta = bearingDegrees - headingDegrees
        delta = delta.truncatingRemainder(dividingBy: 360)
        if delta < -180 { delta += 360 }
        if delta > 180 { delta -= 360 }

        switch delta {
        case -22.5...22.5:
            return "ahead"
        case 22.5..<67.5:
            return "slightly to the right"
        case 67.5..<112.5:
            return "to the right"
        case 112.5..<157.5:
            return "behind, to the right"
        case -67.5 ..< -22.5:
            return "slightly to the left"
        case -112.5 ..< -67.5:
            return "to the left"
        case -157.5 ..< -112.5:
            return "behind, to the left"
        default:
            return "behind you"
        }
    }
}
