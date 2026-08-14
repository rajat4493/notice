import SwiftUI

/// How `SearchingView` sources its copy: a single fixed line for the brief,
/// transient pre-states (waiting for permission, locating), or a slowly
/// rotating set of lines for the true "searching" anticipation moment.
enum SearchingCopyMode: Equatable {
    case fixed(String)
    case rotating([String])
}

/// Anticipation state — not a spinner or determinate progress. A slow
/// scanning-horizon illustration plus calm copy that either stays fixed
/// (brief pre-states) or rotates every few seconds (the true searching
/// moment), never implying a promise about how long it will take.
struct SearchingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let mode: SearchingCopyMode

    @State private var rotatingIndex = 0
    @State private var rotationTask: Task<Void, Never>?

    init(mode: SearchingCopyMode) {
        self.mode = mode
    }

    /// Convenience for the brief, fixed-copy pre-states.
    init(copy: String) {
        self.mode = .fixed(copy)
    }

    private var currentCopy: String {
        switch mode {
        case .fixed(let text): return text
        case .rotating(let phrases): return phrases.isEmpty ? "" : phrases[rotatingIndex % phrases.count]
        }
    }

    var body: some View {
        VStack(spacing: NoticeSpacing.lg) {
            Spacer()

            ScanningHorizonView(height: NoticeSpacing.illustrationHeight)

            Text(currentCopy)
                .font(NoticeFont.bodySecondary())
                .foregroundStyle(Color.inkSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, NoticeSpacing.pageHorizontal)
                .accessibilityLabel(currentCopy)
                .transition(.opacity)
                .id(currentCopy)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { startRotationIfNeeded() }
        .onDisappear {
            rotationTask?.cancel()
            rotationTask = nil
        }
    }

    private func startRotationIfNeeded() {
        guard case .rotating(let phrases) = mode, phrases.count > 1 else { return }
        rotationTask?.cancel()
        rotationTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 2_800_000_000)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    if reduceMotion {
                        rotatingIndex = (rotatingIndex + 1) % phrases.count
                    } else {
                        withAnimation(.easeInOut(duration: 0.4)) {
                            rotatingIndex = (rotatingIndex + 1) % phrases.count
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    SearchingView(mode: .rotating([
        "Looking beyond the obvious…",
        "Finding something worth your attention…",
        "Checking the stories around you…",
    ]))
    .background(Color.canvas)
}
