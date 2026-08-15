import XCTest
@testable import Notice

@MainActor
final class WalkEngineTests: XCTestCase {
    private func makeEngine(
        behavior: MockDiscoveryAPIClient.Behavior = .alwaysFound
    ) -> (WalkEngine, MockLocationProvider, PersistenceStore) {
        let (engine, location, store, _, _) = makeEngineWithMocks(behavior: behavior)
        return (engine, location, store)
    }

    private func makeEngineWithMocks(
        behavior: MockDiscoveryAPIClient.Behavior = .alwaysFound,
        artificialDelaySeconds: Double = 0
    ) -> (WalkEngine, MockLocationProvider, PersistenceStore, MockNotificationScheduler, MockBackgroundTaskManager) {
        let location = MockLocationProvider(initialAuthorization: .whenInUseAuthorized)
        let store = PersistenceStore.inMemory()
        let api = MockDiscoveryAPIClient(behavior: behavior, artificialDelaySeconds: artificialDelaySeconds)
        let scheduler = MockNotificationScheduler()
        let backgroundTaskManager = MockBackgroundTaskManager()
        let engine = WalkEngine(
            locationProvider: location,
            apiClient: api,
            persistenceStore: store,
            notificationScheduler: scheduler,
            backgroundTaskManager: backgroundTaskManager
        )
        return (engine, location, store, scheduler, backgroundTaskManager)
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

    // MARK: - Backgrounded mid-search

    func testBackgroundingDuringSearchBeginsABackgroundTask() async {
        // A small artificial delay so there's a real window to observe
        // `.searching` before it resolves — the background-task extension
        // is deliberately gated on `.searching` specifically (a network
        // call in flight), not `.locating` (waiting on a GPS fix, which
        // regular non-background-mode CoreLocation won't deliver once
        // actually backgrounded) — see `WalkEngine.handleScenePhaseChange`.
        let (engine, location, _, _, backgroundTaskManager) = makeEngineWithMocks(
            behavior: .alwaysFound,
            artificialDelaySeconds: 0.3
        )
        engine.startWalk(interests: [.history])
        await waitForState(engine) { if case .locating = $0 { return true }; return false }
        location.simulate(latitude: MockLocationProvider.defaultStart.latitude, longitude: MockLocationProvider.defaultStart.longitude)
        await waitForState(engine) { if case .searching = $0 { return true }; return false }

        engine.handleScenePhaseChange(isBackground: true)

        XCTAssertEqual(backgroundTaskManager.beginCount, 1)
    }

    func testDoesNotBeginBackgroundTaskWhileOnlyLocating() async {
        // `.locating` (no fix simulated yet, so it never progresses to
        // `.searching`) deliberately does not begin a background task —
        // see the doc comment on `WalkEngine.handleScenePhaseChange`.
        let (engine, _, _, _, backgroundTaskManager) = makeEngineWithMocks(behavior: .alwaysFound)
        engine.startWalk(interests: [.history])
        await waitForState(engine) { if case .locating = $0 { return true }; return false }

        engine.handleScenePhaseChange(isBackground: true)

        XCTAssertEqual(backgroundTaskManager.beginCount, 0)
    }

    func testDoesNotBeginBackgroundTaskWhenNotActivelySearching() {
        let (engine, _, _, _, backgroundTaskManager) = makeEngineWithMocks(behavior: .alwaysFound)
        // Still .idle — no walk started.
        engine.handleScenePhaseChange(isBackground: true)
        XCTAssertEqual(backgroundTaskManager.beginCount, 0)
    }

    func testFoundWhileBackgroundedSchedulesNotificationAndEndsBackgroundTask() async {
        let (engine, location, _, scheduler, backgroundTaskManager) = makeEngineWithMocks(behavior: .alwaysFound)
        await startWalkAndSimulateStart(engine, location, interests: [.history])
        // The mock resolves near-instantly; flip to backgrounded before it
        // lands isn't reliably raceable in a test, so instead assert the
        // steady-state outcome: once found, if we'd been backgrounded a
        // notification would have fired. Simulate that ordering directly.
        engine.handleScenePhaseChange(isBackground: true)
        await waitForState(engine) { if case .discovery = $0 { return true }; return false }

        guard case .discovery(let discovery) = engine.state else {
            return XCTFail("Expected .discovery state")
        }
        await waitForCondition { !scheduler.scheduledIdentifiers.isEmpty }
        XCTAssertEqual(scheduler.scheduledIdentifiers, [discovery.id])
        XCTAssertEqual(backgroundTaskManager.beginCount, backgroundTaskManager.endCount)
    }

    func testEmptyWhileBackgroundedSchedulesClosureNotification() async {
        let (engine, location, _, scheduler, _) = makeEngineWithMocks(behavior: .alwaysNone)
        await startWalkAndSimulateStart(engine, location, interests: [.history])
        engine.handleScenePhaseChange(isBackground: true)
        await waitForState(engine) { if case .empty = $0 { return true }; return false }

        await waitForCondition { !scheduler.scheduledIdentifiers.isEmpty }
        XCTAssertEqual(scheduler.scheduledIdentifiers.count, 1)
    }

    func testEmptyWhileForegroundedDoesNotScheduleNotification() async {
        let (engine, location, _, scheduler, _) = makeEngineWithMocks(behavior: .alwaysNone)
        await startWalkAndSimulateStart(engine, location, interests: [.history])
        await waitForState(engine) { if case .empty = $0 { return true }; return false }

        try? await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertTrue(scheduler.scheduledIdentifiers.isEmpty)
    }

    func testFoundWhileForegroundedDoesNotScheduleNotification() async {
        let (engine, location, _, scheduler, _) = makeEngineWithMocks(behavior: .alwaysFound)
        await startWalkAndSimulateStart(engine, location, interests: [.history])
        await waitForState(engine) { if case .discovery = $0 { return true }; return false }

        try? await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertTrue(scheduler.scheduledIdentifiers.isEmpty)
    }

    func testReturningToForegroundEndsAPendingBackgroundTask() async {
        let (engine, location, _, _, backgroundTaskManager) = makeEngineWithMocks(
            behavior: .alwaysFound,
            artificialDelaySeconds: 0.3
        )
        engine.startWalk(interests: [.history])
        await waitForState(engine) { if case .locating = $0 { return true }; return false }
        location.simulate(latitude: MockLocationProvider.defaultStart.latitude, longitude: MockLocationProvider.defaultStart.longitude)
        await waitForState(engine) { if case .searching = $0 { return true }; return false }

        engine.handleScenePhaseChange(isBackground: true)
        XCTAssertEqual(backgroundTaskManager.beginCount, 1)

        engine.handleScenePhaseChange(isBackground: false)
        XCTAssertEqual(backgroundTaskManager.endCount, 1)
    }

    private func waitForCondition(
        timeout: TimeInterval = 2,
        _ predicate: @escaping () -> Bool
    ) async {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if predicate() { return }
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }
}
