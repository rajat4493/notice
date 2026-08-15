import Foundation
import Observation

/// Simple dependency-injection container assembled once at app launch.
/// Views reach services through this rather than constructing them inline,
/// which keeps previews/tests able to substitute mocks trivially.
@Observable
@MainActor
final class AppEnvironment {
    let persistenceStore: PersistenceStore
    let locationProvider: LocationProviding
    let apiClient: DiscoveryAPIClient
    let walkEngine: WalkEngine
    let backgroundDiscoveryMonitor: BackgroundDiscoveryMonitor
    private let notificationScheduler: NotificationScheduling

    private(set) var settings: UserSettingsRecord

    init(
        persistenceStore: PersistenceStore,
        locationProvider: LocationProviding,
        apiClient: DiscoveryAPIClient,
        areaNameResolver: AreaNameResolver = MockAreaNameResolver(),
        notificationScheduler: NotificationScheduling = MockNotificationScheduler(),
        backgroundTaskManager: BackgroundTaskManaging = MockBackgroundTaskManager()
    ) {
        self.persistenceStore = persistenceStore
        self.locationProvider = locationProvider
        self.apiClient = apiClient
        self.notificationScheduler = notificationScheduler
        self.settings = persistenceStore.fetchOrCreateSettings()
        self.walkEngine = WalkEngine(
            locationProvider: locationProvider,
            apiClient: apiClient,
            persistenceStore: persistenceStore,
            areaNameResolver: areaNameResolver,
            notificationScheduler: notificationScheduler,
            backgroundTaskManager: backgroundTaskManager
        )
        self.backgroundDiscoveryMonitor = BackgroundDiscoveryMonitor(
            locationProvider: locationProvider,
            apiClient: apiClient,
            persistenceStore: persistenceStore,
            notificationScheduler: notificationScheduler
        )
        // Resumes automatically on relaunch (including a background relaunch
        // triggered by a Significant Location Change wake) if the user had
        // already opted in and granted permission in a previous session —
        // permissions are never re-requested here, only the monitoring loop
        // is restarted.
        if self.settings.backgroundNoticingEnabled {
            self.backgroundDiscoveryMonitor.start()
        }
    }

    /// Builds a real, production-configured environment: on-disk SwiftData
    /// store, real CoreLocation, real network client using the persisted
    /// installation id.
    static func live() -> AppEnvironment {
        let store = PersistenceStore()
        let settings = store.fetchOrCreateSettings()
        let deviceId = settings.installationId.isEmpty
            ? InstallationIdentity.currentOrCreate()
            : settings.installationId
        let locationProvider = CoreLocationProvider()
        let apiClient = URLSessionDiscoveryAPIClient(deviceId: deviceId)
        return AppEnvironment(
            persistenceStore: store,
            locationProvider: locationProvider,
            apiClient: apiClient,
            areaNameResolver: CLGeocoderAreaNameResolver(),
            notificationScheduler: UNNotificationScheduler(),
            backgroundTaskManager: UIKitBackgroundTaskManager()
        )
    }

    /// Builds an in-memory, mock-backed environment for previews/UI tests.
    /// `autoSimulateLocation: true` makes the mock location provider publish
    /// a Gdańsk fix shortly after `startUpdating()`, so a UI test or demo
    /// build can drive the full walk flow without touching internals.
    static func preview(
        behavior: MockDiscoveryAPIClient.Behavior = .cycleThroughAll,
        autoSimulateLocation: Bool = false,
        notificationScheduler: NotificationScheduling = MockNotificationScheduler()
    ) -> AppEnvironment {
        let store = PersistenceStore.inMemory()
        let locationProvider = MockLocationProvider(autoSimulateFromStart: autoSimulateLocation)
        let apiClient = MockDiscoveryAPIClient(behavior: behavior)
        return AppEnvironment(
            persistenceStore: store,
            locationProvider: locationProvider,
            apiClient: apiClient,
            notificationScheduler: notificationScheduler
        )
    }

    func refreshSettings() {
        settings = persistenceStore.fetchOrCreateSettings()
    }

    var selectedInterests: Set<Interest> {
        settings.selectedInterests
    }

    func updateInterests(_ interests: Set<Interest>) {
        persistenceStore.updateSettings { $0.selectedInterests = interests }
        refreshSettings()
    }

    func completeOnboarding() {
        persistenceStore.updateSettings { $0.hasCompletedOnboarding = true }
        refreshSettings()
    }

    /// Requests Always location + notification permission and, only if both
    /// are granted, turns Background Noticing on and starts monitoring.
    /// Returns whether it actually ended up enabled, so the Settings toggle
    /// can snap back off if the user declined either permission.
    @discardableResult
    func enableBackgroundNoticing() async -> Bool {
        let granted = await backgroundDiscoveryMonitor.requestPermissionsAndStart()
        persistenceStore.updateSettings { $0.backgroundNoticingEnabled = granted }
        refreshSettings()
        return granted
    }

    func disableBackgroundNoticing() {
        backgroundDiscoveryMonitor.stop()
        persistenceStore.updateSettings { $0.backgroundNoticingEnabled = false }
        refreshSettings()
    }

    /// Debug-only: exercises the exact notification pipeline
    /// (`NotificationScheduling`) that `WalkEngine`/`BackgroundDiscoveryMonitor`
    /// use, with no location/search/backend involved — isolates "is
    /// notification delivery itself working" from "was anything actually
    /// found nearby." Requests authorization if needed (shows the system
    /// prompt the first time), then schedules an immediate local
    /// notification. See `SettingsView`'s DEBUG-only section.
    func sendTestNotification() {
        Task {
            let granted = await notificationScheduler.requestAuthorization()
            guard granted else { return }
            await notificationScheduler.scheduleDiscoveryNotification(
                identifier: "debug-test-notification-\(UUID().uuidString)",
                title: "Notice: Test notification",
                body: "If you can see this, notification delivery is working correctly."
            )
        }
    }
}
