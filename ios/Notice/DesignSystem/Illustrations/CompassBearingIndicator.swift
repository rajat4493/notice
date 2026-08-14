import SwiftUI

/// A thin needle shape used inside `CompassBearingIndicator` — an elongated
/// kite pointing "up" before rotation is applied.
private struct CompassNeedleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY * 0.68))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY * 0.5))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY * 0.68))
        path.closeSubpath()
        return path
    }
}

/// Discovery's prominent circular distance/bearing indicator. Shows a
/// confident rotated needle only when device heading is reliable (mirroring
/// the same trust rule `DirectionPhrasing` already applies to text — never
/// imply precision the app doesn't have); otherwise shows a neutral,
/// unrotated compass-star and lets the distance/map-relative text nearby
/// carry the meaning instead.
struct CompassBearingIndicator: View {
    let distanceMeters: Int
    let bearingDegrees: Double
    let heading: DirectionPhrasing.HeadingQuality

    /// Pure, testable: the needle's rotation in degrees relative to "up" on
    /// the dial, or `nil` when heading isn't reliable enough to show one.
    static func needleRotationDegrees(bearingDegrees: Double, heading: DirectionPhrasing.HeadingQuality) -> Double? {
        guard heading.isGood, let headingDegrees = heading.headingDegrees else { return nil }
        var delta = bearingDegrees - headingDegrees
        delta = delta.truncatingRemainder(dividingBy: 360)
        if delta < 0 { delta += 360 }
        return delta
    }

    private var needleRotation: Double? {
        Self.needleRotationDegrees(bearingDegrees: bearingDegrees, heading: heading)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.divider, lineWidth: 1.5)

            if let needleRotation {
                CompassNeedleShape()
                    .fill(Color.accent)
                    .frame(width: 16, height: NoticeSpacing.compassIndicatorDiameter * 0.34)
                    .offset(y: -NoticeSpacing.compassIndicatorDiameter * 0.2)
                    .rotationEffect(.degrees(needleRotation))
            } else {
                CompassStarMark(size: 18, color: .inkSecondary.opacity(0.6))
            }

            Text(DirectionPhrasing.formattedDistance(distanceMeters))
                .font(NoticeFont.bodySecondary())
                .foregroundStyle(Color.inkPrimary)
                .offset(y: NoticeSpacing.compassIndicatorDiameter * 0.28)
        }
        .frame(width: NoticeSpacing.compassIndicatorDiameter, height: NoticeSpacing.compassIndicatorDiameter)
        .accessibilityElement(children: .ignore)
    }
}

#Preview {
    HStack(spacing: 32) {
        CompassBearingIndicator(
            distanceMeters: 170,
            bearingDegrees: 82,
            heading: .init(headingDegrees: 20, accuracyDegrees: 8, sampleAge: 1)
        )
        CompassBearingIndicator(
            distanceMeters: 420,
            bearingDegrees: 82,
            heading: .init(headingDegrees: nil, accuracyDegrees: nil, sampleAge: nil)
        )
    }
    .padding()
    .background(Color.canvas)
}
