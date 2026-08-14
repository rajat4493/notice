import SwiftUI

/// A delicate dotted trail, curving gently — the Empty state's illustration,
/// replacing the previous literal "figure.walk" symbol. Suggests "still
/// walking, still looking" rather than a dead end. The dash phase drifts
/// slowly to feel quietly alive; static under Reduce Motion.
struct WalkingPathShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY * 0.85))
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.15),
            control1: CGPoint(x: rect.minX + rect.width * 0.25, y: rect.maxY * 0.3),
            control2: CGPoint(x: rect.midX - rect.width * 0.15, y: rect.minY + rect.height * 0.5)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY * 0.7),
            control1: CGPoint(x: rect.midX + rect.width * 0.2, y: rect.minY),
            control2: CGPoint(x: rect.maxX - rect.width * 0.2, y: rect.maxY * 0.55)
        )
        return path
    }
}

struct WalkingPathView: View {
    var height: CGFloat = NoticeSpacing.illustrationHeight

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dashPhase: CGFloat = 0

    var body: some View {
        WalkingPathShape()
            .stroke(
                Color.accent.opacity(0.55),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [1, 10], dashPhase: dashPhase)
            )
            .frame(height: height)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                    dashPhase = -22
                }
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    WalkingPathView(height: 80)
        .padding()
        .background(Color.canvas)
}
