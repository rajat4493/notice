import SwiftUI

/// Soft, blurred color glow behind glass surfaces — the backdrop that makes
/// translucent materials elsewhere in the app actually read as "glass"
/// rather than plain grey. Two heavily blurred blobs (accent teal,
/// highlight amber) anchored toward opposite corners, low opacity, over the
/// base `canvas` fill. Static, not animated — the depth comes from the
/// material blur of whatever sits in front of it, not motion here, so
/// Reduce Motion has nothing to disable.
struct AmbientBackground: View {
    var body: some View {
        ZStack {
            Color.canvas

            GeometryReader { proxy in
                Circle()
                    .fill(Color.accent.opacity(0.20))
                    .frame(width: proxy.size.width * 0.95)
                    .blur(radius: 110)
                    .offset(x: -proxy.size.width * 0.4, y: -proxy.size.height * 0.32)

                Circle()
                    .fill(Color.highlight.opacity(0.16))
                    .frame(width: proxy.size.width * 0.8)
                    .blur(radius: 110)
                    .offset(x: proxy.size.width * 0.48, y: proxy.size.height * 0.6)
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    AmbientBackground().ignoresSafeArea()
}
