import SwiftUI

/// A single rounded surface used as the app's one recurring "card" shape.
/// Avoid nesting `SurfaceCard` inside another `SurfaceCard` — the design
/// system intentionally discourages card-in-card layouts.
struct SurfaceCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(NoticeSpacing.lg)
            .background(
                RoundedRectangle(cornerRadius: NoticeSpacing.surfaceCornerRadius, style: .continuous)
                    .fill(Color.surface)
            )
    }
}

/// A text badge (never color-only) used for truth-label disclosure such as
/// "LEGEND" or "DISPUTED". Meaning is always conveyed via text, per the
/// accessibility requirement that color alone never carries meaning.
struct TruthLabelBadge: View {
    let label: TruthLabel

    var body: some View {
        if label != .verified {
            Text(label.displayName)
                .font(.system(size: 12, weight: .bold, design: .default))
                .tracking(0.8)
                .textCase(.uppercase)
                .padding(.horizontal, NoticeSpacing.sm)
                .padding(.vertical, 4)
                .background(
                    Capsule().stroke(Color.highlight, lineWidth: 1.5)
                )
                .foregroundStyle(Color.highlight)
                .accessibilityLabel(label.accessibilityDescription)
        }
    }
}

/// Category eyebrow row, showing the category name and, when relevant, the
/// truth-label badge alongside it (never hidden, never color-only).
struct CategoryEyebrowRow: View {
    let category: DiscoveryCategory
    let truthLabel: TruthLabel

    var body: some View {
        HStack(spacing: NoticeSpacing.sm) {
            Label {
                Text(category.displayName)
                    .eyebrowStyle()
            } icon: {
                Image(systemName: category.symbolName)
            }
            .foregroundStyle(Color.accent)

            TruthLabelBadge(label: truthLabel)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Small dot-separated divider row used sparingly for metadata lines.
struct DotSeparator: View {
    var body: some View {
        Circle()
            .fill(Color.inkSecondary)
            .frame(width: 3, height: 3)
    }
}
