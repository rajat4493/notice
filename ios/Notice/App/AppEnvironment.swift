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

    private(set) var settings: UserSettingsRecord

    init(
        persistenceStore: PersistenceStore,
        locationProvider: LocationProviding,
        apiClient: DiscoveryAPIClient,
        areaNameResolver: AreaNameResolver = MockAreaNameResolver()
    ) {
        self.persistenceStore = persistenceStore
        self.locationProvider = locationProvider
        self.apiClient = apiClient
        self.settings = persistenceStore.fetchOrCreateSettings()
        self.walkEngine = WalkEngine(
            locationProvider: locationProvider,
            apiClient: apiClient,
            persistenceStore: persistenceStore,
            areaNameResolver: areaNameResolver
        )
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
            areaNameResolver: CLGeocoderAreaNameResolver()
        )
    }

    /// Builds an in-memory, mock-backed environment for previews/UI tests.
    /// `autoSimulateLocation: true` makes the mock location provider publish
    /// a Gdańsk fix shortly after `startUpdating()`, so a UI test or demo
    /// build can drive the full walk flow without touching internals.
    static func preview(
        behavior: MockDiscoveryAPIClient.Behavior = .cycleThroughAll,
        autoSimulateLocation: Bool = false
    ) -> AppEnvironment {
        let store = PersistenceStore.inMemory()
        let locationProvider = MockLocationProvider(autoSimulateFromStart: autoSimulateLocation)
        let apiClient = MockDiscoveryAPIClient(behavior: behavior)
        return AppEnvironment(persistenceStore: store, locationProvider: locationProvider, apiClient: apiClient)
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
}
