import XCTest
@testable import Notice

@MainActor
final class NoticeAsyncImageTests: XCTestCase {
    private let url = URL(string: "https://example.com/photo.jpg")!

    func testStartsWithNoImageAndNoFailure() {
        let state = NoticeImageLoadState(loader: MockImageLoader())
        XCTAssertNil(state.image)
        XCTAssertFalse(state.didFail)
    }

    func testSuccessfulLoadSetsImage() async {
        let image = UIImage()
        let loader = MockImageLoader(result: image)
        let state = NoticeImageLoadState(loader: loader)

        await state.load(from: url)

        XCTAssertNotNil(state.image)
        XCTAssertFalse(state.didFail)
        XCTAssertEqual(loader.requestedURLs, [url])
    }

    func testFailedLoadFallsBackPermanently() async {
        let loader = MockImageLoader(result: nil)
        let state = NoticeImageLoadState(loader: loader)

        await state.load(from: url)
        XCTAssertNil(state.image)
        XCTAssertTrue(state.didFail)

        // A second attempt against the same instance must not retry —
        // "permanent" fallback for this view's lifetime, not a retry loop.
        await state.load(from: url)
        XCTAssertEqual(loader.requestedURLs, [url], "should not have requested the URL a second time")
    }

    func testDoesNotReloadOnceSucceeded() async {
        let loader = MockImageLoader(result: UIImage())
        let state = NoticeImageLoadState(loader: loader)

        await state.load(from: url)
        await state.load(from: url)

        XCTAssertEqual(loader.requestedURLs, [url], "should not re-fetch an already-loaded image")
    }
}
