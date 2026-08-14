import Foundation
import Observation

/// Drives the app's core state machine:
/// `idle -> requestingPermission -> locating -> searching -> discovery | empty | error -> cooldown`
///
/// This is the single source of truth for the active walk. Views observe it
/// via the Observation framework (`@Observable`) and never talk to
/// `LocationProviding`/`DiscoveryAPIClient` directly.
@Observable
@MainActor
final class WalkEngine {
    private(set) var state: WalkState = .idle
    private(set) var currentHeadingQuality = DirectionPhrasing.HeadingQuality(headingDegrees: nil, accuracyDegrees: nil, sampleAge: nil)

    private let locationProvider: LocationProviding
    private let apiClient: DiscoveryAPIClient
    private let persistenceStore: PersistenceStore
    private let areaNameResolver: AreaNameResolver

    private var lastRequestLocation: LocationFix?
    private var lastManualRefresh: Date?
    private var latestLocation: LocationFix?
    private var headingSmoother = HeadingSmoother()

    private var locationTask: Task<Void, Never>?
    private var headingTask: Task<Void, Never>?
    private var cooldownTask: Task<Void, Never>?

    init(
        locationProvider: LocationProviding,
        apiClient: DiscoveryAPIClient,
        persistenceStore: PersistenceStore,
        areaNameResolver: AreaNameResolver = MockAreaNameResolver()
    ) {
        self.locationProvider = locationProvider
        self.apiClient = apiClient
        self.persistenceStore = persistenceStore
        self.areaNameResolver = areaNameResolver
    }

    // MARK: - Lifecycle

    /// Begins a walk: requests permission if needed, then starts locating
    /// and searching. Safe to call from the Home screen's "Start Noticing".
    func startWalk(interests: Set<Interest>) {
        switch locationProvider.authorizationStatus {
        case .whenInUseAuthorized:
            beginLocating(interests: interests)
        case .notDetermined:
            state = .requestingPermission
            locationProvider.requestWhenInUseAuthorization()
            // Poll briefly for the authorization callback; a real app could
            // instead observe an authorization-changed stream. Kept simple
            // and mechanical here since CLLocationManager's delegate callback
            // is bridged synchronously into `authorizationStatus`.
            Task { [weak self] in
                guard let self else { return }
                for _ in 0..<50 {
                    try? await Task.sleep(nanoseconds: 100_000_000)
                    if self.locationProvider.authorizationStatus != .notDetermined { break }
                }
                switch self.locationProvider.authorizationStatus {
                case .whenInUseAuthorized:
                    self.beginLocating(interests: interests)
                case .denied:
                    self.state = .error(.permissionDenied)
                case .restricted:
                    self.state = .error(.permissionRestricted)
                case .notDetermined:
                    self.state = .idle
                }
            }
        case .denied:
            state = .error(.permissionDenied)
        case .restricted:
            state = .error(.permissionRestricted)
        }
    }

    func stopWalk() {
        locationTask?.cancel()
        headingTask?.cancel()
        cooldownTask?.cancel()
        locationProvider.stopUpdating()
        state = .idle
        lastRequestLocation = nil
    }

    /// Explicit user-triggered refresh, subject to a friendly client-side
    /// cooldown independent of the backend's own rate limiter.
    func manualRefresh(interests: Set<Interest>) {
        if RefreshCooldown.isActive(since: lastManualRefresh) {
            let remaining = RefreshCooldown.secondsRemaining(since: lastManualRefresh)
            state = .cooldown(secondsRemaining: remaining)
            scheduleCooldownCountdown(interests: interests)
            return
        }
        lastManualRefresh = .now
        guard let latestLocation else {
            state = .locating
            return
        }
        Task { await self.requestDiscovery(at: latestLocation, interests: interests) }
    }

    // MARK: - Feedback

    func submitFeedback(_ feedback: DiscoveryFeedback, for discovery: Discovery) {
        persistenceStore.recordSeen(discoveryId: discovery.id, feedback: feedback)
        // All feedback types (interesting, not for me, already knew) remove
        // this discovery from future results and return the user to idle so
        // they aren't interrupted again immediately.
        state = .idle
    }

    // MARK: - Private

    private func beginLocating(interests: Set<Interest>) {
        state = .locating
        locationProvider.startUpdating()

        locationTask?.cancel()
        locationTask = Task { [weak self] in
            guard let self else { return }
            for await fix in self.locationProvider.locationUpdates() {
                if Task.isCancelled { break }
                await self.handleLocationUpdate(fix, interests: interests)
            }
        }

        headingTask?.cancel()
        headingTask = Task { [weak self] in
            guard let self else { return }
            for await heading in self.locationProvider.headingUpdates() {
                if Task.isCancelled { break }
                await self.handleHeadingUpdate(heading)
            }
        }
    }

    private func handleLocationUpdate(_ fix: LocationFix, interests: Set<Interest>) async {
        latestLocation = fix

        switch state {
        case .locating:
            await requestDiscovery(at: fix, interests: interests)
        case .discovery, .empty:
            if MovementGate.shouldRequestForMovement(lastRequestLocation: lastRequestLocation, current: fix) {
                await requestDiscovery(at: fix, interests: interests)
            }
        default:
            break
        }
    }

    private func handleHeadingUpdate(_ heading: HeadingFix) async {
        headingSmoother.ingest(heading)
        currentHeadingQuality = headingSmoother.quality()
    }

    private func requestDiscovery(at fix: LocationFix, interests: Set<Interest>) async {
        guard !interests.isEmpty else { return }
        state = .searching
        lastRequestLocation = fix

        let excluded = persistenceStore.excludedDiscoveryIds()
        let query = DiscoverQuery(
            latitude: fix.latitude,
            longitude: fix.longitude,
            headingDegrees: headingSmoother.smoothedHeadingDegrees,
            locale: Locale.current.identifier,
            interests: Array(interests),
            excludedDiscoveryIds: excluded,
            desiredReadingSeconds: 25
        )

        let outcome = await apiClient.discover(query)
        switch outcome {
        case .found(let discovery):
            state = .discovery(discovery)
        case .none(let message, let retryAfterMeters, let areaFact):
            state = .empty(message: message, retryAfterMeters: retryAfterMeters, areaFact: areaFact)
        case .failure(let error):
            state = .error(error)
        }

        resolveAndPersistAreaName(for: fix)
    }

    /// Best-effort, fire-and-forget: resolves a human-readable area label for
    /// the Home screen from this walk's location, separate from and after
    /// the discovery request above. Never blocks or affects the walk state —
    /// if it fails or is slow, Home just keeps showing whatever it last knew.
    private func resolveAndPersistAreaName(for fix: LocationFix) {
        Task { [weak self] in
            guard let self else { return }
            guard let name = await self.areaNameResolver.resolveAreaName(for: fix) else { return }
            self.persistenceStore.updateSettings { $0.lastKnownAreaName = name }
        }
    }

    private func scheduleCooldownCountdown(interests: Set<Interest>) {
        cooldownTask?.cancel()
        cooldownTask = Task { [weak self] in
            guard let self else { return }
            while true {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                let remaining = RefreshCooldown.secondsRemaining(since: self.lastManualRefresh)
                if remaining <= 0 {
                    if case .cooldown = self.state {
                        self.state = .locating
                    }
                    return
                }
                if case .cooldown = self.state {
                    self.state = .cooldown(secondsRemaining: remaining)
                } else {
                    return
                }
            }
        }
    }
}
