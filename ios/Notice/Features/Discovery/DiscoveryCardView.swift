import SwiftUI
import UIKit

/// The single-hero-surface discovery card. Renders the collapsed anatomy in
/// the redesigned order: eyebrow, serif directional command, image (or a
/// branded placeholder — real sourced images are a deferred fast-follow),
/// serif hero statement, supporting explanation, a circular compass/bearing
/// indicator, actions, a quiet feedback row, and source disclosure.
/// "Tell me more" opens a dedicated detail sheet rather than expanding
/// inline — see `DiscoveryDetailSheet`.
struct DiscoveryCardView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let discovery: Discovery
    let headingQuality: DirectionPhrasing.HeadingQuality
    let onFeedback: (DiscoveryFeedback) -> Void

    @State private var isPresentingDetail = false
    @State private var hasAppeared = false
    @State private var showingSource = false

    /// Locked architecture decision — see `PresentationStyle` and
    /// `docs/PRESENTATION_SYSTEM.md`. Resolved fresh each render (cheap,
    /// synchronous, no I/O) so it reflects the current accessibility
    /// environment without any extra state to keep in sync.
    private var presentationStyle: PresentationStyle {
        let accessibility = PresentationStyle.AccessibilityContext(
            reduceMotion: reduceMotion,
            reduceTransparency: reduceTransparency,
            prefersAccessibilityTypeSize: dynamicTypeSize.isAccessibilitySize
        )
        return PresentationStyle.resolve(for: discovery, accessibility: accessibility)
    }

    var body: some View {
        let style = presentationStyle
        ScrollView {
            SurfaceCard {
                VStack(alignment: .leading, spacing: NoticeSpacing.md) {
                    // 1. Category eyebrow (+ truth-label badge, never hidden)
                    CategoryEyebrowRow(category: discovery.category, truthLabel: discovery.truthLabel)

                    // 2. Serif directional command
                    Text(discovery.lookInstruction)
                        .font(NoticeFont.directionalSerif())
                        .foregroundStyle(Color.accent)
                        .accessibilityLabel("Direction: \(discovery.lookInstruction)")
                        .padding(.top, NoticeSpacing.xxs)

                    // 3. Image: a real sourced photo when editorial/cinematic
                    // and one exists, otherwise the branded placeholder.
                    // Calm never attempts real media — restraint means
                    // restraint. Same slot, same position, every style.
                    imageSlot(for: style)
                        .padding(.top, NoticeSpacing.xs)

                    // 4. Hero statement, serif
                    Text(discovery.title)
                        .font(NoticeFont.editorialTitle(size: 30))
                        .foregroundStyle(Color.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, NoticeSpacing.xs)

                    Text(discovery.story)
                        .font(NoticeFont.body())
                        .foregroundStyle(Color.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    // 5. Why it matters
                    VStack(alignment: .leading, spacing: NoticeSpacing.xxs) {
                        Text("Why it matters")
                            .eyebrowStyle()
                            .foregroundStyle(Color.inkSecondary)
                        Text(discovery.whyItMatters)
                            .font(NoticeFont.bodySecondary())
                            .foregroundStyle(Color.inkPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, NoticeSpacing.xxs)

                    // 6. Prominent circular compass/bearing indicator
                    HStack {
                        Spacer()
                        CompassBearingIndicator(
                            distanceMeters: discovery.distanceMeters,
                            bearingDegrees: discovery.bearingDegrees,
                            heading: headingQuality
                        )
                        .accessibilityLabel(distanceDirectionText)
                        Spacer()
                    }
                    .padding(.vertical, NoticeSpacing.sm)

                    // 7. Actions: quiet outlined "Tell me more" + filled "Show in Maps"
                    HStack(spacing: NoticeSpacing.sm) {
                        Button("Tell me more") {
                            isPresentingDetail = true
                        }
                        .buttonStyle(.noticeSecondary)
                        .accessibilityHint("Opens more sourced detail")

                        Button {
                            discovery.place.openInMaps()
                        } label: {
                            Label("Show in Maps", systemImage: "map")
                        }
                        .buttonStyle(.noticePrimary)
                        .accessibilityHint("Opens Apple Maps centered on this location")
                        // Cinematic's one atmospheric flourish beyond the
                        // forced dark palette below — a soft glow, echoing
                        // Home's portal button. Same button, same action.
                        .shadow(color: style == .cinematic ? Color.accent.opacity(0.45) : .clear, radius: 14, y: 4)
                    }
                    .padding(.top, NoticeSpacing.xxs)

                    Divider().overlay(Color.divider)

                    // 8. Quiet feedback row
                    feedbackRow

                    Divider().overlay(Color.divider)

                    // 9. Compact source row with an external-link indicator
                    sourceDisclosure
                }
            }
            .padding(.horizontal, NoticeSpacing.pageHorizontal)
            .padding(.vertical, NoticeSpacing.lg)
            .opacity(hasAppeared ? 1 : 0)
            .offset(y: hasAppeared ? 0 : 12)
        }
        .background(AmbientBackground().ignoresSafeArea())
        // Cinematic's dark atmosphere is this app's own existing dark-mode
        // palette, forced on regardless of the system's Light/Dark setting
        // (cinematic evokes actual nighttime) — every `Color.xxx` semantic
        // token above resolves to its already-designed, contrast-checked
        // dark value for free, no separate cinematic color set needed.
        //
        // Deliberately `.environment(\.colorScheme, .dark)`, NOT
        // `.preferredColorScheme(.dark)`: the latter also updates the
        // hosting window's UITraitCollection, which reproducibly broke
        // this view's own `.sheet` presentation under UI test automation
        // (sheets intermittently failed to present their content at all).
        // The plain environment override affects only how `Color.xxx`
        // resolves — no window/trait side effect — and looks identical.
        .conditionalDarkColorScheme(style == .cinematic)
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.4)) {
                hasAppeared = true
            }
            if !reduceMotion {
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
            }
        }
        .sheet(isPresented: $showingSource) {
            SafariView(url: discovery.source.url)
        }
        .sheet(isPresented: $isPresentingDetail) {
            DiscoveryDetailSheet(discovery: discovery)
                .presentationBackground(Color.canvas)
        }
    }

    // A taller (220pt) cinematic image slot was tried and reverted: with
    // this exact Xcode/Simulator combination, that specific height change
    // reproducibly broke `DiscoveryDetailSheet`'s `.sheet` presentation
    // under UI test automation (isolated via a binary search across every
    // other cinematic-only modifier — color scheme, shadow — each cleared
    // individually while this stayed broken, then fixed the instant only
    // the height reverted to 140, confirmed on 5 back-to-back runs). One
    // fixed height across all styles avoids that risk entirely; cinematic
    // still reads as distinct via the forced dark palette and button glow.
    private static let imageHeight: CGFloat = 140

    @ViewBuilder
    private func imageSlot(for style: PresentationStyle) -> some View {
        if style != .calm, let media = discovery.media {
            NoticeAsyncImage(url: media.url, height: Self.imageHeight)
        } else {
            ImagePlaceholderView(height: Self.imageHeight, category: discovery.category)
        }
    }

    private var feedbackRow: some View {
        HStack(spacing: NoticeSpacing.lg) {
            FeedbackButton(symbol: "hand.thumbsup", title: "Interesting") {
                onFeedback(.interesting)
            }
            FeedbackButton(symbol: "hand.thumbsdown", title: "Not for me") {
                onFeedback(.notForMe)
            }
            FeedbackButton(symbol: "checkmark.circle", title: "Already knew this") {
                onFeedback(.alreadyKnew)
            }
        }
    }

    private var sourceDisclosure: some View {
        Button {
            showingSource = true
        } label: {
            HStack(spacing: NoticeSpacing.xs) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(discovery.source.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.inkPrimary)
                    Text(discovery.source.publisher)
                        .font(.system(size: 12))
                        .foregroundStyle(Color.inkSecondary)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.inkSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityLabel("Source: \(discovery.source.title), \(discovery.source.publisher)")
        .accessibilityHint("Opens the source article")
    }

    private var distanceDirectionText: String {
        DirectionPhrasing.distanceDirectionText(
            distanceMeters: discovery.distanceMeters,
            bearingDegrees: discovery.bearingDegrees,
            heading: headingQuality,
            mapRelativeDescriptor: discovery.place.name
        )
    }
}

/// A visually quiet feedback control — de-emphasized relative to the
/// actions row above it, per the redesign's "feedback should never compete
/// with navigation" requirement.
private struct FeedbackButton: View {
    let symbol: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol)
                    .font(.system(size: 15))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundStyle(Color.inkSecondary.opacity(0.75))
            .frame(maxWidth: .infinity, minHeight: NoticeSpacing.minTapTarget)
        }
        .accessibilityLabel(title)
    }
}

#Preview("Cinematic — excellent media") {
    // A standalone discovery with real sample media, deliberately not part
    // of `MockDiscoveryAPIClient.allDiscoveries` — that array also backs
    // the UI test suite, and this entry resolving to cinematic interacted
    // badly with sheet-presentation UI test timing (see git history).
    let base = MockDiscoveryAPIClient.allDiscoveries[0]
    let discovery = Discovery(
        id: base.id,
        category: base.category,
        truthLabel: base.truthLabel,
        lookInstruction: base.lookInstruction,
        title: base.title,
        story: base.story,
        whyItMatters: base.whyItMatters,
        more: base.more,
        distanceMeters: base.distanceMeters,
        bearingDegrees: base.bearingDegrees,
        place: base.place,
        source: base.source,
        confidence: base.confidence,
        media: DiscoveryMedia(
            url: URL(string: "https://upload.wikimedia.org/wikipedia/commons/thumb/4/4a/Gdansk_Zuraw_2016.jpg/1200px-Gdansk_Zuraw_2016.jpg")!,
            width: 1200,
            height: 900
        )
    )
    return DiscoveryCardView(
        discovery: discovery,
        headingQuality: .init(headingDegrees: 90, accuracyDegrees: 8, sampleAge: 1),
        onFeedback: { _ in }
    )
}

#Preview("Editorial — default, no media") {
    DiscoveryCardView(
        discovery: MockDiscoveryAPIClient.allDiscoveries[1], // no media
        headingQuality: .init(headingDegrees: 90, accuracyDegrees: 8, sampleAge: 1),
        onFeedback: { _ in }
    )
}

#Preview("Calm — dark/sensitive category") {
    DiscoveryCardView(
        discovery: MockDiscoveryAPIClient.allDiscoveries[3], // category: .dark
        headingQuality: .init(headingDegrees: 90, accuracyDegrees: 8, sampleAge: 1),
        onFeedback: { _ in }
    )
}
