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
    let discovery: Discovery
    let headingQuality: DirectionPhrasing.HeadingQuality
    let onFeedback: (DiscoveryFeedback) -> Void

    @State private var isPresentingDetail = false
    @State private var hasAppeared = false
    @State private var showingSource = false

    var body: some View {
        ScrollView {
            SurfaceCard {
                VStack(alignment: .leading, spacing: NoticeSpacing.sm) {
                    // 1. Category eyebrow (+ truth-label badge, never hidden)
                    CategoryEyebrowRow(category: discovery.category, truthLabel: discovery.truthLabel)

                    // 2. Serif directional command
                    Text(discovery.lookInstruction)
                        .font(NoticeFont.directionalSerif())
                        .foregroundStyle(Color.accent)
                        .accessibilityLabel("Direction: \(discovery.lookInstruction)")
                        .padding(.top, NoticeSpacing.xxs)

                    // 3. Image, or a graceful branded placeholder.
                    ImagePlaceholderView(height: 140)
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
                    .padding(.vertical, NoticeSpacing.xs)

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
        .background(Color.canvas.ignoresSafeArea())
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

#Preview {
    DiscoveryCardView(
        discovery: MockDiscoveryAPIClient.allDiscoveries[0],
        headingQuality: .init(headingDegrees: 90, accuracyDegrees: 8, sampleAge: 1),
        onFeedback: { _ in }
    )
}
