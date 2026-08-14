import SwiftUI

/// The app's small recurring brand mark: a four-point compass star. Pure
/// vector (no bundled image asset), so it always renders crisply and tints
/// with the semantic palette. Reused on Welcome, Home's portal, and as the
/// neutral pointer on `CompassBearingIndicator` when heading isn't reliable.
struct CompassStarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerRadius = min(rect.width, rect.height) / 2
        let innerRadius = outerRadius * 0.32

        var points: [CGPoint] = []
        for i in 0..<8 {
            let angle = Angle.degrees(Double(i) * 45 - 90).radians
            let radius = i.isMultiple(of: 2) ? outerRadius : innerRadius
            points.append(CGPoint(x: center.x + CGFloat(cos(angle)) * radius, y: center.y + CGFloat(sin(angle)) * radius))
        }

        var path = Path()
        path.move(to: points[0])
        for point in points.dropFirst() {
            path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }
}

/// Convenience wrapper applying the star's usual fill + optional slow spin.
struct CompassStarMark: View {
    var size: CGFloat = 22
    var color: Color = .highlight
    var animated: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rotation: Double = 0

    var body: some View {
        Group {
            if animated {
                CompassStarShape()
                    .fill(color)
                    .frame(width: size, height: size)
                    // Only attached when actually animating: applying
                    // `.rotationEffect` unconditionally (even at a
                    // permanent 0°) forces this shape onto its own
                    // transform layer, which produced a visible seam where
                    // it composited against a sibling view's shadow in
                    // Simulator — confirmed by removing it entirely.
                    .rotationEffect(.degrees(rotation))
                    .onAppear {
                        guard !reduceMotion else { return }
                        withAnimation(.linear(duration: 40).repeatForever(autoreverses: false)) {
                            rotation = 360
                        }
                    }
            } else {
                CompassStarShape()
                    .fill(color)
                    .frame(width: size, height: size)
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 24) {
        CompassStarMark(size: 40, color: .highlight)
        CompassStarMark(size: 28, color: .accent, animated: true)
    }
    .padding()
    .background(Color.canvas)
}
