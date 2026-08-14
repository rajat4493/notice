import XCTest
@testable import Notice

@MainActor
final class BackgroundDiscoveryMonitorTests: XCTestCase {
    private func makeMonitor(
        behavior: MockDiscoveryAPIClient.Behavior = .alwaysFound,
        notificationsGranted: Bool = true
    ) -> (BackgroundDiscoveryMonitor, MockLocationProvider, PersistenceStore, MockNotificationScheduler) {
        let location = MockLocationProvider(initialAuthorization: .whenInUseAuthorized)
        let store = PersistenceStore.inMemory()
        let api = MockDiscoveryAPIClient(behavior: behavior, artificialDelaySeconds: 0)
        let scheduler = MockNotificationScheduler()
        scheduler.authorizationResult = notificationsGranted
        let monitor = BackgroundDiscoveryMonitor(
            locationProvider: location,
            apiClient: api,
            persistenceStore: store,
            notificationScheduler: scheduler
        )
        return (monitor, location, store, scheduler)
    }

    private func waitUntil(
        timeout: TimeInterval = 2,
        _ predicate: @escaping () -> Bool
    ) async {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if predicate() { return }
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }

    func testStartBeginsSignificantLocationChangeMonitoring() {
        let (monitor, location, _, _) = makeMonitor()
        XCTAssertFalse(monitor.isRunning)
        XCTAssertFalse(location.isMonitoringSignificantLocationChanges)

        monitor.start()

        XCTAssertTrue(monitor.isRunning)
        XCTAssertTrue(location.isMonitoringSignificantLocationChanges)
    }

    func testStopEndsMonitoring() {
        let (monitor, location, _, _) = makeMonitor()
        monitor.start()
        monitor.stop()

        XCTAssertFalse(monitor.isRunning)
        XCTAssertFalse(location.isMonitoringSignificantLocationChanges)
    }

    func testFoundDiscoverySchedulesNotificationAndRecordsSeen() async {
        let (monitor, location, store, scheduler) = makeMonitor(behavior: .alwaysFound)
        monitor.start()

        location.simulate(latitude: MockLocationProvider.defaultStart.latitude, longitude: MockLocationProvider.defaultStart.longitude)

        await waitUntil { !scheduler.scheduledIdentifiers.isEmpty }

        let expectedId = MockDiscoveryAPIClient.allDiscoveries.first!.id
        XCTAssertEqual(scheduler.scheduledIdentifiers, [expectedId])
        XCTAssertTrue(store.hasSeen(discoveryId: expectedId))
        XCTAssertEqual(monitor.discovery(forNotificationId: expectedId)?.id, expectedId)
    }

    func testNoneResultSchedulesNoNotification() async {
        let (monitor, location, _, scheduler) = makeMonitor(behavior: .alwaysNone)
        monitor.start()

        location.simulate(latitude: MockLocationProvider.defaultStart.latitude, longitude: MockLocationProvider.defaultStart.longitude)

        // Give the async handler a moment to run, then confirm nothing fired
        // — asserting an absence needs a real wait, not a polling predicate.
        try? await Task.sleep(nanoseconds: 200_000_000)
        XCTAssertTrue(scheduler.scheduledIdentifiers.isEmpty)
    }

    func testNoNotificationWhenNoInterestsSelected() async {
        let (monitor, location, store, scheduler) = makeMonitor(behavior: .alwaysFound)
        store.updateSettings { $0.selectedInterests = [] }
        monitor.start()

        location.simulate(latitude: MockLocationProvider.defaultStart.latitude, longitude: MockLocationProvider.defaultStart.longitude)

        try? await Task.sleep(nanoseconds: 200_000_000)
        XCTAssertTrue(scheduler.scheduledIdentifiers.isEmpty)
    }

    func testRequestPermissionsAndStartFailsWithoutNotificationAuthorization() async {
        let (monitor, location, _, _) = makeMonitor(notificationsGranted: false)

        let started = await monitor.requestPermissionsAndStart()

        XCTAssertFalse(started)
        XCTAssertFalse(monitor.isRunning)
        XCTAssertFalse(location.isMonitoringSignificantLocationChanges)
    }

    func testRequestPermissionsAndStartSucceedsWhenGranted() async {
        let (monitor, location, _, _) = makeMonitor(notificationsGranted: true)

        let started = await monitor.requestPermissionsAndStart()

        XCTAssertTrue(started)
        XCTAssertTrue(monitor.isRunning)
        XCTAssertTrue(location.isMonitoringSignificantLocationChanges)
    }
}
