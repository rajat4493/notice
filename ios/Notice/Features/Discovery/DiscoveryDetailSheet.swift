import SwiftUI

/// "Tell me more" opens this dedicated, scrollable detail sheet rather than
/// expanding the already-full Discovery card inline. Organizes the
/// discovery's existing fields into three labeled sections — no new
/// backend fields were added for this: "What happened" reuses `story`,
/// "Why it matters" reuses `whyItMatters`, and "What to notice" reuses
/// `more` (hidden entirely when the backend didn't supply one, rather than
/// fabricating content).
struct DiscoveryDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let discovery: Discovery

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NoticeSpacing.lg) {
                    ImagePlaceholderView(height: 180, category: discovery.category)

                    VStack(alignment: .leading, spacing: NoticeSpacing.xs) {
                        CategoryEyebrowRow(category: discovery.category, truthLabel: discovery.truthLabel)
                        Text(discovery.title)
                            .font(NoticeFont.editorialTitle(size: 30))
                            .foregroundStyle(Color.inkPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    detailSection(label: "What happened", body: discovery.story)
                    detailSection(label: "Why it matters", body: discovery.whyItMatters)
                    if let more = discovery.more, !more.isEmpty {
                        detailSection(label: "What to notice", body: more)
                    }

                    Button {
                        discovery.place.openInMaps()
                    } label: {
                        Label("Show in Maps", systemImage: "map")
                    }
                    .buttonStyle(.noticePrimary)

                    Divider().overlay(Color.divider)

                    Link(destination: discovery.source.url) {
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
                    }
                    .accessibilityLabel("Source: \(discovery.source.title), \(discovery.source.publisher)")
                }
                .padding(.horizontal, NoticeSpacing.pageHorizontal)
                .padding(.top, NoticeSpacing.md)
                .padding(.bottom, NoticeSpacing.xl)
            }
            .background(Color.canvas.ignoresSafeArea())
            .navigationTitle("More about this")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func detailSection(label: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: NoticeSpacing.xxs) {
            Text(label)
                .eyebrowStyle()
                .foregroundStyle(Color.inkSecondary)
            Text(body)
                .font(NoticeFont.body())
                .foregroundStyle(Color.inkPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#Preview {
    DiscoveryDetailSheet(discovery: MockDiscoveryAPIClient.allDiscoveries[0])
}
