import Observation
import SwiftUI
import UIKit

/// Abstraction over image fetching so `NoticeAsyncImage` is unit-testable
/// without a real network call, matching the pattern already used for
/// location/notifications/discovery (`LocationProviding`, `NotificationScheduling`,
/// `DiscoveryAPIClient`).
protocol ImageLoading: Sendable {
    func loadImage(from url: URL) async -> UIImage?
}

/// Real loader: fetches via `URLSession` and caches successful results in a
/// small in-memory `NSCache` for the process's lifetime — "cache successful
/// media" from the performance constraint — so re-viewing the same
/// discovery loads instantly on the second look. A failed/slow load is
/// never cached and never retried automatically; the view above decides
/// what "permanently fall back to the placeholder" means for that view's
/// lifetime.
final class URLSessionImageLoader: ImageLoading {
    private static let cache = NSCache<NSURL, UIImage>()

    func loadImage(from url: URL) async -> UIImage? {
        if let cached = Self.cache.object(forKey: url as NSURL) {
            return cached
        }
        guard
            let (data, response) = try? await URLSession.shared.data(from: url),
            let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200,
            let image = UIImage(data: data)
        else {
            return nil
        }
        Self.cache.setObject(image, forKey: url as NSURL)
        return image
    }
}

/// The loading/failure state behind `NoticeAsyncImage`, split out into a
/// plain `@Observable` class (rather than inline `@State` on the view) so
/// it's directly unit-testable the same way the rest of the app's services
/// are (`WalkEngine`, `BackgroundDiscoveryMonitor`) — no SwiftUI view
/// hosting required to verify "placeholder-first" and "permanent fallback
/// on failure."
@MainActor
@Observable
final class NoticeImageLoadState {
    private(set) var image: UIImage?
    private(set) var didFail = false
    private let loader: ImageLoading

    init(loader: ImageLoading) {
        self.loader = loader
    }

    /// A no-op if a load already succeeded or permanently failed for this
    /// instance — `NoticeAsyncImage` creates a fresh instance per `url`
    /// (via `.task(id: url)`), so a genuinely new URL always gets a fresh
    /// attempt.
    func load(from url: URL) async {
        guard image == nil, !didFail else { return }
        guard let loaded = await loader.loadImage(from: url) else {
            didFail = true
            return
        }
        image = loaded
    }
}

/// A discovery image slot that renders its placeholder immediately at a
/// **fixed, reserved height** (so nothing ever jumps when a real image
/// arrives), attempts to load a real sourced image in the background, and
/// falls back to — and stays on — `ImagePlaceholderView` on any failure or
/// timeout. Never blocks the rest of the card: the caller renders text and
/// controls immediately regardless of this view's load state.
struct NoticeAsyncImage: View {
    let url: URL
    var height: CGFloat = 148
    @State private var state: NoticeImageLoadState

    init(url: URL, height: CGFloat = 148, imageLoader: ImageLoading = URLSessionImageLoader()) {
        self.url = url
        self.height = height
        _state = State(initialValue: NoticeImageLoadState(loader: imageLoader))
    }

    var body: some View {
        Group {
            if let image = state.image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(maxWidth: .infinity)
                    .frame(height: height)
                    .clipShape(RoundedRectangle(cornerRadius: NoticeSpacing.buttonCornerRadius, style: .continuous))
                    .clipped()
            } else {
                ImagePlaceholderView(height: height)
            }
        }
        .frame(height: height)
        .task(id: url) {
            await state.load(from: url)
        }
    }
}

/// Deterministic loader for previews/tests — no real network.
final class MockImageLoader: ImageLoading, @unchecked Sendable {
    private let lock = NSLock()
    private(set) var requestedURLs: [URL] = []
    var result: UIImage?

    init(result: UIImage? = nil) {
        self.result = result
    }

    func loadImage(from url: URL) async -> UIImage? {
        lock.lock()
        requestedURLs.append(url)
        lock.unlock()
        return result
    }
}
