import XCTest
@testable import Notice

@MainActor
final class WalkEngineTests: XCTestCase {
    private func makeEngine(
        behavior: MockDiscoveryAPIClient.Behavior = .alwaysFound
    ) -> (WalkEngine, MockLocationProvider, PersistenceStore) {
        let location = MockLocationProvider(initialAuthorization: .whenInUseAuthorized)
        let store = PersistenceStore.inMemory()
        let api = MockDiscoveryAPIClient(behavior: behavior, artificialDelaySeconds: 0)
        let engine = WalkEngine(locationProvider: location, apiClient: api, persistenceStore: store)
        return (engine, location, store)
    }

    /// Polls `engine.state` until `predicate` is true or the timeout elapses.
    private func waitForState(
        _ engine: WalkEngine,
        timeout: TimeInterval = 2,
        _ predicate: @escaping (WalkState) -> Bool
    ) async {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if predicate(engine.state) { return }
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }

    func testIdleToDiscoveryHappyPath() async {
        let (engine, location, _) = makeEngine(behavior: .alwaysFound)
        XCTAssertEqual(engine.state, .idle)

        engine.startWalk(interests: [.history])
        await waitForState(engine) { if case .locating = $0 { return true }; return false }

        location.simulate(latitude: MockLocationProvider.defaultStart.latitude, longitude: MockLocationProvider.defaultStart.longitude)

        await waitForState(engine) { if case .discovery = $0 { return true }; return false }
        guard case .discovery(let discovery) = engine.state else {
            return XCTFail("Expected .discovery state, got \(engine.state)")
        }
        XCTAssertEqual(discovery.id, MockDiscoveryAPIClient.allDiscoveries.first?.id)
    }

    /// Starts the walk and waits until the engine has subscribed to location
    /// updates (state == .locating) before publishing a simulated fix, to
    /// avoid a race between the async subscription and the simulated event.
    private func startWalkAndSimulateStart(
        _ engine: WalkEngine,
        _ location: MockLocationProvider,
        interests: Set<Interest>
    ) async {
        engine.startWalk(interests: interests)
        await waitForState(engine) { if case .locating = $0 { return true }; return false }
        location.simulate(latitude: MockLocationProvider.defaultStart.latitude, longitude: MockLocationProvider.defaultStart.longitude)
    }

    func testEmptyBranchWhenNoDiscoveryFound() async {
        let (engine, location, _) = makeEngine(behavior: .alwaysNone)
        await startWalkAndSimulateStart(engine, location, interests: [.history])

        await waitForState(engine) { if case .empty = $0 { return true }; return false }
        guard case .empty(let message, let retryAfterMeters, let areaFact) = engine.state else {
            return XCTFail("Expected .empty state, got \(engine.state)")
        }
        XCTAssertFalse(message.isEmpty)
        XCTAssertEqual(retryAfterMeters, 120)
        XCTAssertEqual(areaFact, MockDiscoveryAPIClient.sampleAreaFact)
    }

    func testErrorBranchOnServerFailure() async {
        let (engine, location, _) = makeEngine(behavior: .alwaysError(.offline))
        await startWalkAndSimulateStart(engine, location, interests: [.history])

        await waitForState(engine) { if case .error = $0 { return true }; return false }
        guard case .error(let error) = engine.state else {
            return XCTFail("Expected .error state, got \(engine.state)")
        }
        XCTAssertEqual(error, .offline)
    }

    func testStopWalkReturnsToIdle() async {
        let (engine, location, _) = makeEngine(behavior: .alwaysFound)
        await startWalkAndSimulateStart(engine, location, interests: [.history])
        await waitForState(engine) { if case .discovery = $0 { return true }; return false }

        engine.stopWalk()
        XCTAssertEqual(engine.state, .idle)
    }

    func testNotForMeFeedbackExcludesDiscoveryFromFutureRequests() async {
        let (engine, location, store) = makeEngine(behavior: .alwaysFound)
        await startWalkAndSimulateStart(engine, location, interests: [.history])
        await waitForState(engine) { if case .discovery = $0 { return true }; return false }

        guard case .discovery(let discovery) = engine.state else {
            return XCTFail("Expected .discovery state")
        }

        engine.submitFeedback(.notForMe, for: discovery)

        XCTAssertTrue(store.hasSeen(discoveryId: discovery.id))
        XCTAssertTrue(store.excludedDiscoveryIds().contains(discovery.id))
        XCTAssertEqual(engine.state, .idle)
    }

    func testCycleThroughAllExcludesPreviouslySeenDiscoveries() async {
        let (engine, location, store) = makeEngine(behavior: .cycleThroughAll)
        store.recordSeen(discoveryId: MockDiscoveryAPIClient.allDiscoveries[0].id, feedback: .notForMe)

        await startWalkAndSimulateStart(engine, location, interests: [.history, .architecture, .strange, .dark])

        await waitForState(engine) { if case .discovery = $0 { return true }; return false }
        guard case .discovery(let discovery) = engine.state else {
            return XCTFail("Expected .discovery state")
        }
        XCTAssertNotEqual(discovery.id, MockDiscoveryAPIClient.allDiscoveries[0].id)
    }
}
