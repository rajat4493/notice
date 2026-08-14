import SwiftUI

/// A delicate, abstract line-art skyline silhouette — stepped gables and a
/// spire, evoking Gdańsk's Hanseatic townhouses and church towers without
/// literal detail. Drawn as a single open stroked path (never filled), so it
/// reads as fine line art rather than an icon or illustration cutout.
struct GdanskHorizonShape: Shape {
    func path(in rect: CGRect) -> Path {
        // Points as fractions of (width, height), baseline at 1.0.
        let points: [(CGFloat, CGFloat)] = [
            (0.00, 1.00),
            (0.06, 1.00), (0.06, 0.62), (0.11, 0.62), (0.11, 0.50), (0.16, 0.62), (0.21, 0.62), (0.21, 1.00),
            (0.30, 1.00), (0.30, 0.45), (0.34, 0.30), (0.38, 0.45), (0.38, 1.00),
            (0.47, 1.00), (0.47, 0.70), (0.52, 0.70), (0.52, 1.00),
            (0.60, 1.00), (0.60, 0.55), (0.63, 0.18), (0.63, 0.10), (0.66, 0.18), (0.66, 0.55), (0.71, 1.00),
            (0.80, 1.00), (0.80, 0.66), (0.85, 0.66), (0.85, 0.80), (0.90, 0.80), (0.90, 0.66), (0.94, 0.66), (0.94, 1.00),
            (1.00, 1.00),
        ]

        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: CGPoint(x: first.0 * rect.width, y: first.1 * rect.height))
        for point in points.dropFirst() {
            path.addLine(to: CGPoint(x: point.0 * rect.width, y: point.1 * rect.height))
        }
        return path
    }
}

/// The horizon shape with the app's standard stroke treatment, plus an
/// optional small compass-star riding above it (used on Welcome, the app's
/// strongest brand moment).
struct GdanskHorizonView: View {
    var height: CGFloat = NoticeSpacing.illustrationHeight
    var showStar: Bool = false
    var lineColor: Color = .inkSecondary
    var lineOpacity: Double = 0.5

    var body: some View {
        ZStack(alignment: .top) {
            if showStar {
                CompassStarMark(size: height * 0.28, color: .highlight)
                    .offset(y: -height * 0.18)
            }
            GdanskHorizonShape()
                .stroke(lineColor.opacity(lineOpacity), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .frame(height: height)
        }
        .frame(height: showStar ? height * 1.35 : height)
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 40) {
        GdanskHorizonView(height: 128, showStar: true)
        GdanskHorizonView(height: 72)
    }
    .padding()
    .background(Color.canvas)
}
