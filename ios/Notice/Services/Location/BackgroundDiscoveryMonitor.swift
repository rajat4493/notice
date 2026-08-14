import Foundation
import Observation

/// Drives opt-in background noticing: while enabled, listens for
/// Significant Location Change wake-ups and checks the backend for a nearby
/// discovery, notifying the user if one clears the bar.
///
/// Deliberately separate from `WalkEngine` — different concerns entirely.
/// `WalkEngine` drives the moment-to-moment foreground walk experience
/// (heading, movement-gated requests, the full `WalkState` machine); this
/// only ever does one thing: wake up occasionally, ask the backend once,
/// and either notify or stay silent. No heading, no UI state, no continuous
/// GPS — see `LocationProviding.startMonitoringSignificantLocationChanges`
/// for why SLC specifically was chosen over continuous background tracking.
@Observable
@MainActor
final class BackgroundDiscoveryMonitor {
    private(set) var isRunning = false

    private let locationProvider: LocationProviding
    private let apiClient: DiscoveryAPIClient
    private let persistenceStore: PersistenceStore
    private let notificationScheduler: NotificationScheduling

    private var monitoringTask: Task<Void, Never>?
    /// The most recent discoveries this monitor has notified about, keyed by
    /// id, so a tapped notification can be resolved back to the full
    /// `Discovery` to deep-link into — the notification itself only carries
    /// a title/body/identifier, not the full payload.
    private(set) var recentlyNotified: [String: Discovery] = [:]

    init(
        locationProvider: LocationProviding,
        apiClient: DiscoveryAPIClient,
        persistenceStore: PersistenceStore,
        notificationScheduler: NotificationScheduling
    ) {
        self.locationProvider = locationProvider
        self.apiClient = apiClient
        self.persistenceStore = persistenceStore
        self.notificationScheduler = notificationScheduler
    }

    /// Requests Always location + notification authorization, then starts
    /// monitoring if both were granted. Returns whether it actually started
    /// — the caller (the Settings toggle) uses this to know whether to
    /// reflect the toggle as on or snap it back off.
    @discardableResult
    func requestPermissionsAndStart() async -> Bool {
        locationProvider.requestAlwaysAuthorization()
        let notificationsGranted = await notificationScheduler.requestAuthorization()
        guard notificationsGranted else { return false }
        start()
        return true
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        locationProvider.startMonitoringSignificantLocationChanges()
        monitoringTask?.cancel()
        monitoringTask = Task { [weak self] in
            guard let self else { return }
            for await fix in self.locationProvider.locationUpdates() {
                if Task.isCancelled { break }
                await self.handleLocationUpdate(fix)
            }
        }
    }

    func stop() {
        isRunning = false
        monitoringTask?.cancel()
        monitoringTask = nil
        locationProvider.stopMonitoringSignificantLocationChanges()
    }

    /// Resolves a tapped notification's identifier (the discovery's own id)
    /// back to the full `Discovery`, for deep-linking. `nil` if the app was
    /// relaunched since (the cache is in-memory only) or the id is unknown.
    func discovery(forNotificationId id: String) -> Discovery? {
        recentlyNotified[id]
    }

    private func handleLocationUpdate(_ fix: LocationFix) async {
        let settings = persistenceStore.fetchOrCreateSettings()
        let interests = settings.selectedInterests
        guard !interests.isEmpty else { return }

        let excluded = persistenceStore.excludedDiscoveryIds()
        let query = DiscoverQuery(
            latitude: fix.latitude,
            longitude: fix.longitude,
            interests: Array(interests),
            excludedDiscoveryIds: excluded
        )

        let outcome = await apiClient.discover(query)
        guard case .found(let discovery) = outcome else {
            // "none" (honest silence, matching the foreground principle) or
            // a network failure — either way, nothing to notify about.
            return
        }

        // Recorded as seen immediately, not just on feedback: unlike the
        // foreground flow (where a shown-but-unreacted-to discovery can
        // still resurface), a background notification has no interaction
        // loop to rely on for dedup — without this, the next SLC wake near
        // the same spot would notify about it again.
        persistenceStore.recordSeen(discoveryId: discovery.id, feedback: nil)
        recentlyNotified[discovery.id] = discovery

        await notificationScheduler.scheduleDiscoveryNotification(
            identifier: discovery.id,
            title: "Notice: \(discovery.title)",
            body: discovery.lookInstruction
        )
    }
}
