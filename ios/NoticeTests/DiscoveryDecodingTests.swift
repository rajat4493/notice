import XCTest
@testable import Notice

final class DiscoveryDecodingTests: XCTestCase {
    private let decoder = JSONDecoder()

    func testDecodesWellFormedFoundResponse() throws {
        let json = """
        {
          "status": "found",
          "discovery": {
            "id": "stable-source-derived-id",
            "category": "architecture",
            "truthLabel": "verified",
            "lookInstruction": "Look across the river",
            "title": "People once powered that enormous crane",
            "story": "Workers walked inside giant wooden wheels to lift cargo and ship masts above the Motława.",
            "whyItMatters": "The crane helped Gdańsk grow into one of Europe's major trading ports.",
            "more": "A longer sourced explanation, optional.",
            "distanceMeters": 170,
            "bearingDegrees": 82,
            "place": { "name": "Żuraw", "latitude": 54.3508, "longitude": 18.6576 },
            "source": { "title": "Source title", "url": "https://example.com", "publisher": "Publisher" },
            "confidence": "high"
          }
        }
        """.data(using: .utf8)!

        let decoded = try decoder.decode(DiscoverResponseDTO.self, from: json)
        guard case .found(let dto) = decoded else {
            return XCTFail("Expected .found")
        }
        let discovery = DiscoveryMapper.map(dto)
        XCTAssertNotNil(discovery)
        XCTAssertEqual(discovery?.id, "stable-source-derived-id")
        XCTAssertEqual(discovery?.category, .architecture)
        XCTAssertEqual(discovery?.truthLabel, .verified)
        XCTAssertEqual(discovery?.distanceMeters, 170)
    }

    func testDecodesNoneResponse() throws {
        let json = """
        { "status": "none", "retryAfterMeters": 120, "message": "Nothing nearby is good enough yet. Keep walking." }
        """.data(using: .utf8)!

        let decoded = try decoder.decode(DiscoverResponseDTO.self, from: json)
        guard case .none(let retryAfterMeters, let message, let areaFact) = decoded else {
            return XCTFail("Expected .none")
        }
        XCTAssertEqual(retryAfterMeters, 120)
        XCTAssertEqual(message, "Nothing nearby is good enough yet. Keep walking.")
        XCTAssertNil(areaFact)
    }

    func testDecodesNoneResponseWithAreaFact() throws {
        let json = """
        {
          "status": "none",
          "retryAfterMeters": 120,
          "message": "Nothing nearby is good enough yet. Keep walking.",
          "areaFact": {
            "text": "Gdańsk has been a major Baltic seaport for over a thousand years.",
            "sourceTitle": "Gdańsk",
            "sourceUrl": "https://en.wikipedia.org/wiki/Gdansk",
            "sourcePublisher": "Wikipedia"
          }
        }
        """.data(using: .utf8)!

        let decoded = try decoder.decode(DiscoverResponseDTO.self, from: json)
        guard case .none(_, _, let areaFactDTO) = decoded else {
            return XCTFail("Expected .none")
        }
        let areaFact = DiscoveryMapper.map(areaFactDTO)
        XCTAssertEqual(areaFact?.text, "Gdańsk has been a major Baltic seaport for over a thousand years.")
        XCTAssertEqual(areaFact?.source.publisher, "Wikipedia")
    }

    func testDecodesErrorResponse() throws {
        let json = """
        { "status": "error", "code": "rate_limited", "message": "Too many requests." }
        """.data(using: .utf8)!

        let decoded = try decoder.decode(DiscoverResponseDTO.self, from: json)
        guard case .error(let code, let message) = decoded else {
            return XCTFail("Expected .error")
        }
        XCTAssertEqual(code, "rate_limited")
        XCTAssertEqual(message, "Too many requests.")
    }

    func testMissingOptionalMoreFieldDecodesSafely() throws {
        let json = """
        {
          "status": "found",
          "discovery": {
            "id": "id-2",
            "category": "history",
            "truthLabel": "legend",
            "lookInstruction": "Look at the well",
            "title": "A short title",
            "story": "A short story.",
            "whyItMatters": "It matters.",
            "distanceMeters": 50,
            "bearingDegrees": 10,
            "place": { "name": "Old Well", "latitude": 54.35, "longitude": 18.65 },
            "source": { "title": "Some Source", "url": "https://example.com/source", "publisher": "Publisher" },
            "confidence": "low"
          }
        }
        """.data(using: .utf8)!

        let decoded = try decoder.decode(DiscoverResponseDTO.self, from: json)
        guard case .found(let dto) = decoded else {
            return XCTFail("Expected .found")
        }
        let discovery = DiscoveryMapper.map(dto)
        XCTAssertNotNil(discovery)
        XCTAssertNil(discovery?.more)
    }

    func testUnrecognizedStatusDoesNotThrow() throws {
        let json = """
        { "status": "something-new-and-unexpected" }
        """.data(using: .utf8)!

        let decoded = try decoder.decode(DiscoverResponseDTO.self, from: json)
        guard case .unrecognized = decoded else {
            return XCTFail("Expected .unrecognized rather than a thrown error")
        }
    }

    func testMalformedDiscoveryFieldMapsToNilInsteadOfCrashing() throws {
        let json = """
        {
          "status": "found",
          "discovery": {
            "id": "id-3",
            "category": "not-a-real-category",
            "truthLabel": "verified",
            "lookInstruction": "Look here",
            "title": "Title",
            "story": "Story",
            "whyItMatters": "Matters",
            "distanceMeters": 10,
            "bearingDegrees": 5,
            "place": { "name": "Place", "latitude": 0, "longitude": 0 },
            "source": { "title": "Source", "url": "https://example.com", "publisher": "Publisher" },
            "confidence": "high"
          }
        }
        """.data(using: .utf8)!

        let decoded = try decoder.decode(DiscoverResponseDTO.self, from: json)
        guard case .found(let dto) = decoded else {
            return XCTFail("Expected .found (DTO decode should succeed even with an unknown enum string)")
        }
        // The DTO itself decodes (category is just a String on the wire),
        // but mapping to the strict domain model must fail gracefully.
        XCTAssertNil(DiscoveryMapper.map(dto))
    }

    func testCompletelyEmptyJSONDoesNotCrash() throws {
        let json = "{}".data(using: .utf8)!
        let decoded = try decoder.decode(DiscoverResponseDTO.self, from: json)
        guard case .unrecognized = decoded else {
            return XCTFail("Expected .unrecognized for an empty object")
        }
    }
}
