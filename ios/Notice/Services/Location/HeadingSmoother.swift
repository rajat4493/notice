import Foundation

/// A simple low-pass filter for compass headings so the direction UI doesn't
/// jitter on every raw CoreLocation update. Handles the 0/360 wraparound
/// correctly by averaging via unit vectors.
struct HeadingSmoother {
    /// Smoothing factor in [0, 1]. Higher = more responsive/less smoothed.
    var alpha: Double = 0.2

    private var smoothedX: Double?
    private var smoothedY: Double?

    private(set) var lastAccuracyDegrees: Double?
    private(set) var lastUpdateAt: Date?

    var smoothedHeadingDegrees: Double? {
        guard let smoothedX, let smoothedY else { return nil }
        var degrees = atan2(smoothedY, smoothedX) * 180 / .pi
        if degrees < 0 { degrees += 360 }
        return degrees
    }

    mutating func ingest(_ fix: HeadingFix) {
        let radians = fix.trueHeadingDegrees * .pi / 180
        let x = cos(radians)
        let y = sin(radians)

        if let smoothedX, let smoothedY {
            self.smoothedX = smoothedX + alpha * (x - smoothedX)
            self.smoothedY = smoothedY + alpha * (y - smoothedY)
        } else {
            smoothedX = x
            smoothedY = y
        }

        lastAccuracyDegrees = fix.headingAccuracyDegrees
        lastUpdateAt = fix.timestamp
    }

    func quality(now: Date = .now) -> DirectionPhrasing.HeadingQuality {
        let age = lastUpdateAt.map { now.timeIntervalSince($0) }
        return DirectionPhrasing.HeadingQuality(
            headingDegrees: smoothedHeadingDegrees,
            accuracyDegrees: lastAccuracyDegrees,
            sampleAge: age
        )
    }
}
