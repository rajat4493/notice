import SwiftUI

/// "No strong discovery nearby" — framed as a product-strength signal, not
/// an error. The backend's own `message` (e.g. "Nothing nearby is good
/// enough yet. Keep walking.") is preserved as an accessibility hint, but
/// the visible copy — and the label VoiceOver announces first — uses the
/// redesign's fixed, warmer phrasing. Discoveries are earned by movement,
/// so "Check again" is a quiet affordance, not a prominent button — the
/// toolbar's "Stop" already covers ending the walk.
///
/// When the backend attaches an `areaFact` — a real, sourced aside about
/// the surrounding area that didn't itself clear the "worth interrupting
/// you" bar — it's shown as a quiet secondary card rather than silence, so
/// this state never reads as genuinely empty-handed.
struct EmptyDiscoveryView: View {
    let message: String
    let areaFact: AreaFact?
    let onRetry: () -> Void

    @State private var showingSource = false

    var body: some View {
        VStack(spacing: NoticeSpacing.lg) {
            Spacer()

            WalkingPathView(height: NoticeSpacing.illustrationHeight)

            Text("Nothing worth interrupting you for—yet.")
                .font(NoticeFont.editorialTitle(size: 26))
                .foregroundStyle(Color.inkPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)
                .accessibilityHint(message)

            Text("Keep walking. Notice will let you know.")
                .font(NoticeFont.bodySecondary())
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)

            if let areaFact {
                areaFactCard(areaFact)
                    .padding(.horizontal, NoticeSpacing.pageHorizontal)
            }

            Spacer()

            Button("Check again") { onRetry() }
                .buttonStyle(.noticeQuiet)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .sheet(isPresented: $showingSource) {
            if let areaFact {
                SafariView(url: areaFact.source.url)
            }
        }
    }

    private func areaFactCard(_ fact: AreaFact) -> some View {
        Button {
            showingSource = true
        } label: {
            VStack(alignment: .leading, spacing: NoticeSpacing.xxs) {
                Text("While you're here")
                    .eyebrowStyle()
                    .foregroundStyle(Color.inkSecondary)
                Text(fact.text)
                    .font(NoticeFont.bodySecondary())
                    .foregroundStyle(Color.inkPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(fact.source.publisher)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.inkSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NoticeSpacing.sm)
            .background(Color.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("While you're here: \(fact.text)")
        .accessibilityHint("Opens the source article")
    }
}

#Preview {
    EmptyDiscoveryView(
        message: "Nothing nearby is good enough yet. Keep walking.",
        areaFact: MockDiscoveryAPIClient.sampleAreaFact,
        onRetry: {}
    )
    .background(Color.canvas)
}
