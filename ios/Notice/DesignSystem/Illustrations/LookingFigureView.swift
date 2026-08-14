import SwiftUI

/// A minimal line-art figure looking outward/upward — a head and a single
/// curved shoulder line, nothing more literal than that. Used alongside
/// `GdanskHorizonView` on Welcome to suggest "look up" without illustrating
/// a literal scene.
struct LookingFigureShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let headRadius = rect.width * 0.16
        let headCenter = CGPoint(x: rect.midX, y: rect.minY + headRadius)
        path.addEllipse(in: CGRect(
            x: headCenter.x - headRadius, y: headCenter.y - headRadius,
            width: headRadius * 2, height: headRadius * 2
        ))

        // Shoulders/body: a single gentle curve widening toward the base.
        let shoulderY = headCenter.y + headRadius * 1.4
        path.move(to: CGPoint(x: rect.midX - rect.width * 0.02, y: shoulderY))
        path.addCurve(
            to: CGPoint(x: rect.midX - rect.width * 0.34, y: rect.maxY),
            control1: CGPoint(x: rect.midX - rect.width * 0.10, y: shoulderY + rect.height * 0.15),
            control2: CGPoint(x: rect.midX - rect.width * 0.30, y: rect.maxY - rect.height * 0.2)
        )
        path.move(to: CGPoint(x: rect.midX + rect.width * 0.02, y: shoulderY))
        path.addCurve(
            to: CGPoint(x: rect.midX + rect.width * 0.34, y: rect.maxY),
            control1: CGPoint(x: rect.midX + rect.width * 0.10, y: shoulderY + rect.height * 0.15),
            control2: CGPoint(x: rect.midX + rect.width * 0.30, y: rect.maxY - rect.height * 0.2)
        )
        return path
    }
}

struct LookingFigureView: View {
    var size: CGFloat = 44
    var color: Color = .inkSecondary

    var body: some View {
        LookingFigureShape()
            .stroke(color.opacity(0.55), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

#Preview {
    LookingFigureView(size: 60)
        .padding()
        .background(Color.canvas)
}
