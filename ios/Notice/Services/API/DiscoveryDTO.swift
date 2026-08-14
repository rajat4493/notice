import Foundation

/// Wire-format DTOs that mirror the backend's Zod schemas in
/// `backend/src/schema.ts` exactly. These are intentionally optional-heavy
/// so a single unexpected/missing field never causes the whole decode to
/// throw for fields we can gracefully treat as absent (e.g. `more`).
/// Required fields still throw via `Decodable` synthesis, but that failure
/// is caught by the client and converted into a typed `WalkError`, never a
/// crash.

struct DiscoverRequestDTO: Encodable {
    let latitude: Double
    let longitude: Double
    let headingDegrees: Double?
    let locale: String
    let interests: [String]
    let excludedDiscoveryIds: [String]
    let desiredReadingSeconds: Int
}

struct PlaceDTO: Codable {
    let name: String
    let latitude: Double
    let longitude: Double
}

struct SourceDTO: Codable {
    let title: String
    let url: String
    let publisher: String
}

struct AreaFactDTO: Codable {
    let text: String
    let sourceTitle: String
    let sourceUrl: String
    let sourcePublisher: String
}

struct MediaDTO: Codable {
    let url: String
    let width: Int
    let height: Int
}

struct DiscoveryDTO: Codable {
    let id: String
    let category: String
    let truthLabel: String
    let lookInstruction: String
    let title: String
    let story: String
    let whyItMatters: String
    let more: String?
    let distanceMeters: Int
    let bearingDegrees: Double
    let place: PlaceDTO
    let source: SourceDTO
    let confidence: String
    let media: MediaDTO?
}

/// Root response envelope. `status` discriminates between the three shapes
/// the backend can return. Decoded manually so an unrecognized `status`
/// value degrades to `.error` instead of throwing an unrecoverable error.
enum DiscoverResponseDTO {
    case found(DiscoveryDTO)
    case none(retryAfterMeters: Int, message: String, areaFact: AreaFactDTO?)
    case error(code: String, message: String)
    case unrecognized
}

extension DiscoverResponseDTO: Decodable {
    private enum CodingKeys: String, CodingKey {
        case status, discovery, retryAfterMeters, message, code, areaFact
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let status = try container.decodeIfPresent(String.self, forKey: .status) ?? ""

        switch status {
        case "found":
            guard let discovery = try container.decodeIfPresent(DiscoveryDTO.self, forKey: .discovery) else {
                self = .unrecognized
                return
            }
            self = .found(discovery)
        case "none":
            let retryAfterMeters = try container.decodeIfPresent(Int.self, forKey: .retryAfterMeters) ?? 0
            let message = try container.decodeIfPresent(String.self, forKey: .message)
                ?? "Nothing nearby is good enough yet. Keep walking."
            let areaFact = try container.decodeIfPresent(AreaFactDTO.self, forKey: .areaFact)
            self = .none(retryAfterMeters: retryAfterMeters, message: message, areaFact: areaFact)
        case "error":
            let code = try container.decodeIfPresent(String.self, forKey: .code) ?? "unknown"
            let message = try container.decodeIfPresent(String.self, forKey: .message) ?? "Something went wrong."
            self = .error(code: code, message: message)
        default:
            self = .unrecognized
        }
    }
}

struct HealthResponseDTO: Codable {
    let status: String
}

/// Converts a wire DTO into the strict domain model, returning `nil` (never
/// throwing) if any field fails to map to a known enum case or malformed URL
/// — the caller treats `nil` as a decoding failure and surfaces a typed
/// error state instead of crashing or showing broken data.
enum DiscoveryMapper {
    /// Best-effort: an area fact is a lower-key aside, so an unparseable one
    /// (e.g. malformed source URL) is simply dropped rather than surfaced as
    /// an error — the plain "keep walking" empty state still works fine.
    static func map(_ dto: AreaFactDTO?) -> AreaFact? {
        guard let dto, let sourceURL = URL(string: dto.sourceUrl) else { return nil }
        return AreaFact(
            text: dto.text,
            source: DiscoverySource(title: dto.sourceTitle, url: sourceURL, publisher: dto.sourcePublisher)
        )
    }

    static func map(_ dto: DiscoveryDTO) -> Discovery? {
        guard
            let category = DiscoveryCategory(rawValue: dto.category),
            let truthLabel = TruthLabel(rawValue: dto.truthLabel),
            let confidence = Confidence(rawValue: dto.confidence),
            let sourceURL = URL(string: dto.source.url),
            !dto.id.isEmpty,
            !dto.lookInstruction.isEmpty,
            !dto.title.isEmpty
        else {
            return nil
        }

        return Discovery(
            id: dto.id,
            category: category,
            truthLabel: truthLabel,
            lookInstruction: dto.lookInstruction,
            title: dto.title,
            story: dto.story,
            whyItMatters: dto.whyItMatters,
            more: dto.more,
            distanceMeters: max(0, dto.distanceMeters),
            bearingDegrees: dto.bearingDegrees,
            place: DiscoveryPlace(name: dto.place.name, latitude: dto.place.latitude, longitude: dto.place.longitude),
            source: DiscoverySource(title: dto.source.title, url: sourceURL, publisher: dto.source.publisher),
            confidence: confidence,
            media: map(dto.media)
        )
    }

    /// Best-effort, same reasoning as the areaFact mapper above: a
    /// malformed media URL just means no media, never a decode failure for
    /// the whole discovery.
    static func map(_ dto: MediaDTO?) -> DiscoveryMedia? {
        guard let dto, let url = URL(string: dto.url), dto.width > 0, dto.height > 0 else { return nil }
        return DiscoveryMedia(url: url, width: dto.width, height: dto.height)
    }
}
