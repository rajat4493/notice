import SwiftUI

/// The Searching state's anticipation illustration: the same horizon line
/// as elsewhere in the app, with a small light sweeping slowly across it —
/// suggesting active looking, not a determinate progress bar. Under Reduce
/// Motion, the sweep is replaced with a gentle, motionless-feeling opacity
/// pulse on a static compass-star instead of any horizontal movement.
struct ScanningHorizonView: View {
    var height: CGFloat = NoticeSpacing.illustrationHeight

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sweepProgress: CGFloat = 0
    @State private var pulse = false

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                GdanskHorizonShape()
                    .stroke(Color.inkSecondary.opacity(0.4), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))

                if reduceMotion {
                    CompassStarMark(size: height * 0.3, color: .highlight)
                        .position(x: geometry.size.width / 2, y: geometry.size.height * 0.3)
                        .opacity(pulse ? 0.5 : 1)
                } else {
                    Circle()
                        .fill(Color.highlight)
                        .frame(width: 6, height: 6)
                        .shadow(color: .highlight.opacity(0.6), radius: 6)
                        .position(
                            x: geometry.size.width * sweepProgress,
                            y: geometry.size.height * (0.35 + 0.25 * sin(sweepProgress * .pi * 2))
                        )
                }
            }
        }
        .frame(height: height)
        .onAppear {
            if reduceMotion {
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            } else {
                withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                    sweepProgress = 1
                }
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    ScanningHorizonView(height: 96)
        .padding()
        .background(Color.canvas)
}
