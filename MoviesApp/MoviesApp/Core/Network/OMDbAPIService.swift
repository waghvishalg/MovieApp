import Foundation

protocol OMDbServicing {
    func searchSeries(query: String) async throws -> OMDbSearchResponse
    func fetchSeriesDetail(imdbID: String) async throws -> OMDbSeriesDetailResponse
    func fetchJSON(using request: RequestConfig, parameters: [String: String]) async throws -> [String: Any]
}

enum OMDbServiceError: LocalizedError {
    case invalidURL
    case invalidResponse
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid request URL."
        case .invalidResponse:
            return "The service returned an invalid response."
        case .apiError(let message):
            return message
        }
    }
}

struct OMDbAPIService: OMDbServicing {
    private let session: URLSession
    private let decoder: JSONDecoder
    private let urlResolver: RemoteDataSourceURLResolving
    private let apiKey = "8170cd9d"
    private let baseURL = "https://www.omdbapi.com/"

    init(
        session: URLSession = .shared,
        decoder: JSONDecoder = JSONDecoder(),
        urlResolver: RemoteDataSourceURLResolving = RemoteDataSourceURLResolver()
    ) {
        self.session = session
        self.decoder = decoder
        self.urlResolver = urlResolver
    }

    func searchSeries(query: String) async throws -> OMDbSearchResponse {
        let request: OMDbSearchResponse = try await performRequest(
            items: [
                URLQueryItem(name: "s", value: query),
                URLQueryItem(name: "type", value: "series")
            ]
        )
        guard request.response == "True" else {
            throw OMDbServiceError.apiError(request.error ?? "Unable to load series.")
        }
        return request
    }

    func fetchSeriesDetail(imdbID: String) async throws -> OMDbSeriesDetailResponse {
        let request: OMDbSeriesDetailResponse = try await performRequest(
            items: [URLQueryItem(name: "i", value: imdbID)]
        )
        guard request.response == "True" else {
            throw OMDbServiceError.apiError(request.error ?? "Unable to load series detail.")
        }
        return request
    }

    func fetchJSON(using request: RequestConfig, parameters: [String: String]) async throws -> [String: Any] {
        let data = try await performDataRequest(request: request, parameters: parameters)
        let json = try JSONSerialization.jsonObject(with: data)

        guard let dictionary = json as? [String: Any] else {
            throw OMDbServiceError.invalidResponse
        }

        return dictionary
    }

    private func performRequest<Response: Decodable>(items: [URLQueryItem]) async throws -> Response {
        guard var components = URLComponents(string: baseURL) else {
            throw OMDbServiceError.invalidURL
        }

        components.queryItems = items + [URLQueryItem(name: "apikey", value: apiKey)]

        guard let url = components.url else {
            throw OMDbServiceError.invalidURL
        }

        let (data, response) = try await session.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse,
              200..<300 ~= httpResponse.statusCode else {
            throw OMDbServiceError.invalidResponse
        }

        return try decoder.decode(Response.self, from: data)
    }

    private func performDataRequest(request: RequestConfig, parameters: [String: String]) async throws -> Data {
        let resolvedURLString = urlResolver.resolve(template: request.url, parameters: parameters)
        guard var components = URLComponents(string: resolvedURLString) else {
            throw OMDbServiceError.invalidURL
        }

        let requestQueryItems = request.queryParams.map { key, value in
            URLQueryItem(
                name: urlResolver.resolve(template: key, parameters: parameters),
                value: urlResolver.resolve(template: value, parameters: parameters)
            )
        }
        components.queryItems = (components.queryItems ?? []) + requestQueryItems

        guard let url = components.url else {
            throw OMDbServiceError.invalidURL
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = request.method
        urlRequest.timeoutInterval = request.timeout ?? 30

        for (header, value) in request.headers {
            urlRequest.setValue(
                urlResolver.resolve(template: value, parameters: parameters),
                forHTTPHeaderField: header
            )
        }

        let (data, response) = try await session.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse,
              200..<300 ~= httpResponse.statusCode else {
            throw OMDbServiceError.invalidResponse
        }

        return data
    }
}
