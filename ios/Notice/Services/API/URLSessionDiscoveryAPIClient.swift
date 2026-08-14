import Foundation

/// Real network implementation of `DiscoveryAPIClient`, backed by
/// `URLSession` async/await APIs. Never attaches any API key — the only
/// header sent besides `Content-Type` is the random installation id used
/// server-side purely for rate limiting.
final class URLSessionDiscoveryAPIClient: DiscoveryAPIClient {
    private let session: URLSession
    private let baseURL: URL
    private let deviceId: String
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    init(baseURL: URL = APIConfig.baseURL, deviceId: String, session: URLSession? = nil) {
        self.baseURL = baseURL
        self.deviceId = deviceId
        if let session {
            self.session = session
        } else {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.timeoutIntervalForRequest = APIConfig.requestTimeout
            configuration.timeoutIntervalForResource = APIConfig.requestTimeout
            self.session = URLSession(configuration: configuration)
        }
        self.decoder = JSONDecoder()
        self.encoder = JSONEncoder()
    }

    func discover(_ query: DiscoverQuery) async -> DiscoverOutcome {
        var request = URLRequest(url: baseURL.appendingPathComponent("v1/discover"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(deviceId, forHTTPHeaderField: APIConfig.deviceIdHeaderName)

        let dto = DiscoverRequestDTO(
            latitude: query.latitude,
            longitude: query.longitude,
            headingDegrees: query.headingDegrees,
            locale: query.locale,
            interests: query.interests.map(\.rawValue),
            excludedDiscoveryIds: query.excludedDiscoveryIds,
            desiredReadingSeconds: query.desiredReadingSeconds
        )

        do {
            request.httpBody = try encoder.encode(dto)
        } catch {
            return .failure(.unknown)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            return .failure(.offline)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            return .failure(.unknown)
        }

        // The backend returns a JSON body even on non-200 (e.g. rate limit,
        // validation error) with the `{status:"error", code, message}` shape.
        guard let decoded = try? decoder.decode(DiscoverResponseDTO.self, from: data) else {
            if httpResponse.statusCode >= 500 {
                return .failure(.offline)
            }
            return .failure(.decodingFailed)
        }

        switch decoded {
        case .found(let discoveryDTO):
            guard let discovery = DiscoveryMapper.map(discoveryDTO) else {
                return .failure(.decodingFailed)
            }
            return .found(discovery)
        case .none(let retryAfterMeters, let message, let areaFactDTO):
            return .none(
                message: message,
                retryAfterMeters: retryAfterMeters,
                areaFact: DiscoveryMapper.map(areaFactDTO)
            )
        case .error(_, let message):
            return .failure(.server(message: message))
        case .unrecognized:
            return .failure(.decodingFailed)
        }
    }

    func checkHealth() async -> Bool {
        var request = URLRequest(url: baseURL.appendingPathComponent("health"))
        request.httpMethod = "GET"
        request.setValue(deviceId, forHTTPHeaderField: APIConfig.deviceIdHeaderName)

        guard let (data, response) = try? await session.data(for: request) else {
            return false
        }
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            return false
        }
        guard let health = try? decoder.decode(HealthResponseDTO.self, from: data) else {
            return false
        }
        return health.status == "ok"
    }
}
