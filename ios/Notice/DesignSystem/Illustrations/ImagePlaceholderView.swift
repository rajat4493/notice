import SwiftUI

/// Branded fallback for Discovery's image slot when no sourced lead image is
/// available (calm never attempts one; editorial/cinematic fall back here on
/// failure — see `PresentationStyle`). Deliberately quiet: a single thin-line
/// glyph on a neutral surface, not a saturated color block — see
/// `docs/PRESENTATION_SYSTEM.md`'s note on the minimalist visual pass this
/// replaced a busier accent-tinted illustration with.
struct ImagePlaceholderView: View {
    var height: CGFloat = 148
    var category: DiscoveryCategory?

    var body: some View {
        RoundedRectangle(cornerRadius: NoticeSpacing.buttonCornerRadius, style: .continuous)
            .strokeBorder(Color.divider, lineWidth: 1)
            .background(
                RoundedRectangle(cornerRadius: NoticeSpacing.buttonCornerRadius, style: .continuous)
                    .fill(Color.surface)
            )
            .overlay {
                Group {
                    if let category {
                        Image(systemName: category.symbolName)
                            .font(.system(size: 22, weight: .ultraLight))
                    } else {
                        CompassStarMark(size: 20, color: .inkSecondary.opacity(0.5))
                    }
                }
                .foregroundStyle(Color.inkSecondary.opacity(0.5))
            }
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: 16) {
        ImagePlaceholderView()
        ImagePlaceholderView(category: .architecture)
        ImagePlaceholderView(category: .dark)
    }
    .padding()
    .background(Color.canvas)
}
