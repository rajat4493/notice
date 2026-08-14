import Foundation
import SwiftData

/// Thin repository wrapping a `ModelContainer`/`ModelContext` pair so the
/// rest of the app never touches SwiftData directly. Runs on the main actor
/// because `ModelContext` is not `Sendable` and SwiftData recommends
/// confining a context to one thread/actor.
@MainActor
final class PersistenceStore {
    private let container: ModelContainer
    private let context: ModelContext

    /// Creates a persistent, on-disk store. Use `PersistenceStore.inMemory()`
    /// for previews and tests.
    ///
    /// Never crashes the app over a persistence failure (e.g. an
    /// incompatible store left over from a previous schema, or on-disk
    /// corruption): a discovery app losing "seen" history is a minor,
    /// recoverable annoyance, not a reason to be unusable. If the on-disk
    /// store can't be opened, its file is removed and recreated once; if
    /// that also fails, this falls back to an in-memory store for the
    /// session rather than terminating.
    init(inMemory: Bool = false) {
        let schema = Schema([UserSettingsRecord.self, SeenDiscoveryRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)

        if let created = try? ModelContainer(for: schema, configurations: [configuration]) {
            container = created
        } else if !inMemory, let recovered = Self.recreatingStore(schema: schema, configuration: configuration) {
            container = recovered
        } else {
            container = (try? ModelContainer(
                for: schema,
                configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)]
            )) ?? Self.emptySchemaContainer()
        }
        context = ModelContext(container)
    }

    private static func recreatingStore(
        schema: Schema,
        configuration: ModelConfiguration
    ) -> ModelContainer? {
        if let url = configuration.url as URL?, FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: url)
        }
        return try? ModelContainer(for: schema, configurations: [configuration])
    }

    /// Absolute last resort so `container` always has a value: an in-memory
    /// container that itself cannot fail to construct because it defines no
    /// external dependencies beyond an empty schema.
    private static func emptySchemaContainer() -> ModelContainer {
        // swiftlint:disable:next force_try
        try! ModelContainer(
            for: Schema([UserSettingsRecord.self, SeenDiscoveryRecord.self]),
            configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
        )
    }

    static func inMemory() -> PersistenceStore {
        PersistenceStore(inMemory: true)
    }

    // MARK: - Settings

    /// Fetches the singleton settings record, creating it on first access.
    func fetchOrCreateSettings() -> UserSettingsRecord {
        let descriptor = FetchDescriptor<UserSettingsRecord>()
        if let existing = try? context.fetch(descriptor).first {
            return existing
        }
        let created = UserSettingsRecord()
        context.insert(created)
        try? context.save()
        return created
    }

    func updateSettings(_ update: (UserSettingsRecord) -> Void) {
        let settings = fetchOrCreateSettings()
        update(settings)
        try? context.save()
    }

    // MARK: - Seen discoveries

    /// All discovery ids seen so far, most recent first. Used to populate
    /// `excludedDiscoveryIds` on each request — feedback of any kind
    /// (interesting, not for me, already knew) permanently excludes a
    /// discovery from reappearing.
    func excludedDiscoveryIds(limit: Int = 200) -> [String] {
        var descriptor = FetchDescriptor<SeenDiscoveryRecord>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        let records = (try? context.fetch(descriptor)) ?? []
        return records.map(\.discoveryId)
    }

    func hasSeen(discoveryId: String) -> Bool {
        let predicate = #Predicate<SeenDiscoveryRecord> { $0.discoveryId == discoveryId }
        var descriptor = FetchDescriptor(predicate: predicate)
        descriptor.fetchLimit = 1
        return ((try? context.fetch(descriptor).first) ?? nil) != nil
    }

    /// Records that a discovery was shown and/or given feedback. If a
    /// record already exists for this id, its feedback/timestamp is updated
    /// rather than duplicated.
    @discardableResult
    func recordSeen(discoveryId: String, feedback: DiscoveryFeedback?) -> SeenDiscoveryRecord {
        let predicate = #Predicate<SeenDiscoveryRecord> { $0.discoveryId == discoveryId }
        var descriptor = FetchDescriptor(predicate: predicate)
        descriptor.fetchLimit = 1

        if let existing = try? context.fetch(descriptor).first {
            if let feedback {
                existing.feedback = feedback
            }
            existing.timestamp = .now
            try? context.save()
            return existing
        }

        let record = SeenDiscoveryRecord(discoveryId: discoveryId, feedbackRaw: feedback?.rawValue)
        context.insert(record)
        try? context.save()
        return record
    }

    func allSeenRecords() -> [SeenDiscoveryRecord] {
        let descriptor = FetchDescriptor<SeenDiscoveryRecord>(
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }
}
