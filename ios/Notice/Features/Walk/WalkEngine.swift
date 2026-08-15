import Foundation
import Observation
import os
import UIKit

private let logger = Logger(subsystem: "com.headsup.notice", category: "WalkEngine")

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
    private let notificationScheduler: NotificationScheduling
    private let backgroundTaskManager: BackgroundTaskManaging

    private var lastRequestLocation: LocationFix?
    private var lastManualRefresh: Date?
    private var latestLocation: LocationFix?
    private var headingSmoother = HeadingSmoother()

    private var locationTask: Task<Void, Never>?
    private var headingTask: Task<Void, Never>?
    private var cooldownTask: Task<Void, Never>?

    /// True while the app is backgrounded. Set from `WalkView` via
    /// `handleScenePhaseChange`. Used only to decide, when the in-flight
    /// search resolves, whether anyone can actually see the discovery card
    /// (foreground) or needs a notification instead (backgrounded).
    private var isBackgrounded = false
    private var backgroundTaskId: UIBackgroundTaskIdentifier = .invalid

    init(
        locationProvider: LocationProviding,
        apiClient: DiscoveryAPIClient,
        persistenceStore: PersistenceStore,
        areaNameResolver: AreaNameResolver = MockAreaNameResolver(),
        notificationScheduler: NotificationScheduling = MockNotificationScheduler(),
        backgroundTaskManager: BackgroundTaskManaging = MockBackgroundTaskManager()
    ) {
        self.locationProvider = locationProvider
        self.apiClient = apiClient
        self.persistenceStore = persistenceStore
        self.areaNameResolver = areaNameResolver
        self.notificationScheduler = notificationScheduler
        self.backgroundTaskManager = backgroundTaskManager
    }

    // MARK: - Lifecycle

    /// Begins a walk: requests permission if needed, then starts locating
    /// and searching. Safe to call from the Home screen's "Start Noticing".
    func startWalk(interests: Set<Interest>) {
        // Best-effort, fire-and-forget: if this is the first walk ever, this
        // is what shows the system notification prompt (must happen while
        // foregrounded — there's no way to ask once already backgrounded).
        // A no-op if already answered. Independent of, and much lighter
        // than, `BackgroundDiscoveryMonitor`'s Always-location opt-in — this
        // only ever notifies about a search *you already started*.
        Task { await notificationScheduler.requestAuthorization() }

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

    // MARK: - Scene phase

    /// Called from `WalkView` on every scene-phase change. Only acts while
    /// a network request is actually in flight (`.searching`) — deliberately
    /// **not** `.locating`: that state is waiting on a GPS fix from a
    /// regular (non-background-mode) `CLLocationManager`, which iOS pauses
    /// almost immediately once backgrounded without a background-location
    /// entitlement this app intentionally doesn't request (see
    /// `docs/PRESENTATION_SYSTEM.md`'s sibling doc on `BackgroundDiscoveryMonitor`
    /// for why). Extending for `.locating` would just burn the ~30s budget
    /// waiting for a fix that likely never arrives. If a discovery/empty/
    /// error card is already on screen, backgrounding just backgrounds it
    /// normally, nothing to extend.
    func handleScenePhaseChange(isBackground: Bool) {
        logger.notice("scenePhaseChange isBackground=\(isBackground, privacy: .public) currentState=\(self.state.debugKind, privacy: .public)")
        isBackgrounded = isBackground
        guard isBackground else {
            endBackgroundTaskIfNeeded()
            return
        }
        guard case .searching = state else {
            logger.notice("not .searching — no background-task extension requested")
            return
        }
        beginBackgroundTaskIfNeeded()
    }

    private func beginBackgroundTaskIfNeeded() {
        guard backgroundTaskId == .invalid else { return }
        backgroundTaskId = backgroundTaskManager.beginTask { [weak self] in
            // Expiration handler: iOS ran out of patience (~30s) and is
            // watching for `endBackgroundTask` to be called essentially
            // immediately — UIKit invokes this on the main thread, so
            // `MainActor.assumeIsolated` ends it synchronously right here.
            // The previous `Task { @MainActor in ... }` version added a
            // scheduling hop that, on a real device, sometimes didn't run
            // before iOS's own "still not ended" watchdog fired (visible as
            // a console warning and a real risk of the app being killed).
            guard let self else { return }
            logger.error("background task EXPIRED before the search finished — the network request did not complete in time")
            MainActor.assumeIsolated {
                self.endBackgroundTaskIfNeeded()
            }
        }
        logger.notice("began background task id=\(self.backgroundTaskId.rawValue, privacy: .public)")
    }

    private func endBackgroundTaskIfNeeded() {
        guard backgroundTaskId != .invalid else { return }
        logger.notice("ending background task id=\(self.backgroundTaskId.rawValue, privacy: .public)")
        backgroundTaskManager.endTask(backgroundTaskId)
        backgroundTaskId = .invalid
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

        logger.notice("discover request started, isBackgrounded=\(self.isBackgrounded, privacy: .public)")
        let outcome = await apiClient.discover(query)
        // Logged as just the outcome kind, never the discovery's contents
        // (title/place/coordinates) — matches this app's existing "never
        // log more than necessary" stance (see backend/src/logger.ts).
        logger.notice("discover request resolved, isBackgrounded=\(self.isBackgrounded, privacy: .public), outcome=\(outcome.debugKind, privacy: .public)")
        switch outcome {
        case .found(let discovery):
            state = .discovery(discovery)
            // Nobody's looking at the card if the app is backgrounded —
            // this is the one case the background-task extension above
            // exists for. "none"/"failure" while backgrounded stay silent,
            // same "no weak signal" principle as the rest of the app.
            if isBackgrounded {
                logger.notice("scheduling background-found notification for \(discovery.id, privacy: .public)")
                await notificationScheduler.scheduleDiscoveryNotification(
                    identifier: discovery.id,
                    title: "Notice: \(discovery.title)",
                    body: discovery.lookInstruction
                )
                logger.notice("notification scheduling call returned")
            }
        case .none(let message, let retryAfterMeters, let areaFact):
            state = .empty(message: message, retryAfterMeters: retryAfterMeters, areaFact: areaFact)
            // Mirrors the `.found` case above: if the app is backgrounded,
            // nobody sees the empty state render, so without this the
            // search silently finishes and the user has no way to know
            // it's done short of reopening the app — unlike, say, an AI
            // assistant that notifies once a background answer is ready
            // even when the answer amounts to "nothing found." Content
            // stays proportional to what's actually there: the area fact
            // when one exists, a plain closure line when there truly is
            // nothing to say — never fabricated urgency either way.
            if isBackgrounded {
                logger.notice("scheduling background-empty notification, hasAreaFact=\(areaFact != nil, privacy: .public)")
                await notificationScheduler.scheduleDiscoveryNotification(
                    identifier: "empty-\(UUID().uuidString)",
                    title: "Notice",
                    body: areaFact?.text ?? "Nothing worth interrupting you for nearby right now."
                )
                logger.notice("notification scheduling call returned")
            }
        case .failure(let error):
            state = .error(error)
        }

        endBackgroundTaskIfNeeded()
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
