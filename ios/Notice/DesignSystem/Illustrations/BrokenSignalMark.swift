import SwiftUI

/// A small broken-connection mark for the offline/error state — two short
/// horizontal strokes with a deliberate gap between them, plus a faint
/// disconnected dot. Reads as "signal interrupted," deliberately distinct
/// from any location/compass motif so it never implies location itself has
/// failed.
struct BrokenSignalShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midY = rect.midY
        let gap = rect.width * 0.18

        path.move(to: CGPoint(x: rect.minX, y: midY))
        path.addLine(to: CGPoint(x: rect.midX - gap / 2, y: midY))

        path.move(to: CGPoint(x: rect.midX + gap / 2, y: midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: midY))

        return path
    }
}

struct BrokenSignalMark: View {
    var size: CGFloat = 44
    var color: Color = .inkSecondary

    var body: some View {
        ZStack {
            BrokenSignalShape()
                .stroke(color.opacity(0.6), style: StrokeStyle(lineWidth: 2, lineCap: .round))
            Circle()
                .fill(Color.destructive.opacity(0.7))
                .frame(width: size * 0.08, height: size * 0.08)
        }
        .frame(width: size, height: size * 0.4)
        .accessibilityHidden(true)
    }
}

#Preview {
    BrokenSignalMark(size: 60)
        .padding()
        .background(Color.canvas)
}
