import Foundation

protocol TVSeriesRepository {
    func fetchSeriesList() async throws -> [TVSeriesSummary]
    func fetchSeriesDetail(imdbID: String) async throws -> SeriesDetail
    func fetchSeriesList(using dataSource: RemoteDataSource) async throws -> [TVSeriesSummary]
    func fetchSeriesDetail(using dataSource: RemoteDataSource, parameters: [String: String]) async throws -> SeriesDetail
    func mergeSeriesList(_ series: [TVSeriesSummary], withSavedOrder orderedIDs: [String]) -> [TVSeriesSummary]
}

struct OMDbTVSeriesRepository: TVSeriesRepository {
    private let service: OMDbServicing
    private let searchQuery: String
    private let responseMapper: RemoteResponseMapper

    init(
        service: OMDbServicing,
        searchQuery: String = "game",
        responseMapper: RemoteResponseMapper = RemoteResponseMapper()
    ) {
        self.service = service
        self.searchQuery = searchQuery
        self.responseMapper = responseMapper
    }

    func fetchSeriesList() async throws -> [TVSeriesSummary] {
        let response = try await service.searchSeries(query: searchQuery)
        let items = response.search ?? []

        let enrichedSeries = try await withThrowingTaskGroup(of: TVSeriesSummary.self) { group in
            for item in items {
                group.addTask {
                    do {
                        let detail = try await service.fetchSeriesDetail(imdbID: item.imdbID)
                        return Self.mapSummary(item: item, detail: detail)
                    } catch {
                        return Self.mapSummary(item: item, detail: nil)
                    }
                }
            }

            var seriesByID: [String: TVSeriesSummary] = [:]
            for try await summary in group {
                seriesByID[summary.imdbID] = summary
            }

            return items.compactMap { seriesByID[$0.imdbID] }
        }

        return enrichedSeries
    }

    func fetchSeriesDetail(imdbID: String) async throws -> SeriesDetail {
        let detail = try await service.fetchSeriesDetail(imdbID: imdbID)
        return Self.mapDetail(detail)
    }

    func fetchSeriesList(using dataSource: RemoteDataSource) async throws -> [TVSeriesSummary] {
        if usesStructuredResponse(dataSource) {
            return try await fetchSeriesListFromStructuredConfig(using: dataSource)
        }

        let rawResponse = try await service.fetchJSON(using: dataSource.request, parameters: [:])
        try validateResponse(rawResponse, fallbackMessage: "Unable to load series.")

        let rootItems = try extractJSONArray(from: rawResponse, responseRoot: dataSource.response?.root)
        let searchItems: [OMDbSearchItem] = try rootItems.map { try decode($0, as: OMDbSearchItem.self) }

        return try await withThrowingTaskGroup(of: TVSeriesSummary.self) { group in
            for item in searchItems {
                group.addTask {
                    do {
                        if let enrichmentDataSource = dataSource.enrichmentDataSource {
                            let detail = try await fetchDetailResponse(
                                using: enrichmentDataSource,
                                parameters: ["seriesId": item.imdbID, "id": item.imdbID]
                            )
                            return Self.mapSummary(item: item, detail: detail)
                        }

                        return Self.mapSummary(item: item, detail: nil)
                    } catch {
                        return Self.mapSummary(item: item, detail: nil)
                    }
                }
            }

            var seriesByID: [String: TVSeriesSummary] = [:]
            for try await summary in group {
                seriesByID[summary.imdbID] = summary
            }

            return searchItems.compactMap { seriesByID[$0.imdbID] }
        }
    }

    func fetchSeriesDetail(using dataSource: RemoteDataSource, parameters: [String: String]) async throws -> SeriesDetail {
        if usesStructuredResponse(dataSource) {
            return try await fetchSeriesDetailFromStructuredConfig(using: dataSource, parameters: parameters)
        }

        let detail = try await fetchDetailResponse(using: dataSource, parameters: parameters)
        return Self.mapDetail(detail)
    }

    func mergeSeriesList(_ series: [TVSeriesSummary], withSavedOrder orderedIDs: [String]) -> [TVSeriesSummary] {
        guard orderedIDs.isEmpty == false else {
            return series
        }

        let seriesByID = Dictionary(uniqueKeysWithValues: series.map { ($0.imdbID, $0) })
        let orderedSeries = orderedIDs.compactMap { seriesByID[$0] }
        let orderedIDSet = Set(orderedIDs)
        let newSeries = series.filter { orderedIDSet.contains($0.imdbID) == false }

        return orderedSeries + newSeries
    }

    private func fetchSeriesListFromStructuredConfig(using dataSource: RemoteDataSource) async throws -> [TVSeriesSummary] {
        guard let responseConfig = dataSource.response else {
            throw RemoteResponseMappingError.missingResponseConfig
        }

        let rawResponse = try await service.fetchJSON(using: dataSource.request, parameters: [:])
        try validateResponse(rawResponse, fallbackMessage: "Unable to load series.")

        let rawItems = try responseMapper.extractCollection(from: rawResponse, using: responseConfig)

        return try await withThrowingTaskGroup(of: (Int, TVSeriesSummary).self) { group in
            for (index, rawItem) in rawItems.enumerated() {
                group.addTask {
                    var mappedItem = responseMapper.mapObject(rawItem, using: responseConfig.fieldMapping)

                    if let enrichmentDataSource = dataSource.enrichmentDataSource {
                        let enrichmentData = try await fetchEnrichmentData(
                            using: enrichmentDataSource,
                            rawObject: rawItem,
                            mappedObject: mappedItem
                        )
                        mappedItem.merge(enrichmentData) { _, newValue in newValue }
                    }

                    return (index, Self.makeSummary(from: mappedItem))
                }
            }

            var orderedResults = Array<TVSeriesSummary?>(repeating: nil, count: rawItems.count)
            for try await (index, item) in group {
                orderedResults[index] = item
            }

            return orderedResults.compactMap { $0 }
        }
    }

    private func fetchSeriesDetailFromStructuredConfig(
        using dataSource: RemoteDataSource,
        parameters: [String: String]
    ) async throws -> SeriesDetail {
        guard let responseConfig = dataSource.response else {
            throw RemoteResponseMappingError.missingResponseConfig
        }

        let rawResponse = try await service.fetchJSON(using: dataSource.request, parameters: parameters)
        try validateResponse(rawResponse, fallbackMessage: "Unable to load series detail.")

        let rawObject = try responseMapper.extractObject(from: rawResponse, using: responseConfig)
        let mappedObject = responseMapper.mapObject(rawObject, using: responseConfig.fieldMapping)
        return Self.makeDetail(from: mappedObject)
    }

    private func fetchEnrichmentData(
        using dataSource: RemoteDataSource,
        rawObject: [String: Any],
        mappedObject: [String: String]
    ) async throws -> [String: String] {
        guard let responseConfig = dataSource.response else {
            return [:]
        }

        let parameters = responseMapper.placeholderParameters(rawObject: rawObject, mappedObject: mappedObject)
        let rawResponse = try await service.fetchJSON(using: dataSource.request, parameters: parameters)
        try validateResponse(rawResponse, fallbackMessage: "Unable to load series detail.")

        let enrichmentObject = try responseMapper.extractObject(from: rawResponse, using: responseConfig)
        return responseMapper.mapObject(enrichmentObject, using: responseConfig.fieldMapping)
    }

    private func fetchDetailResponse(
        using dataSource: RemoteDataSource,
        parameters: [String: String]
    ) async throws -> OMDbSeriesDetailResponse {
        let rawResponse = try await service.fetchJSON(using: dataSource.request, parameters: parameters)
        try validateResponse(rawResponse, fallbackMessage: "Unable to load series detail.")
        return try decode(rawResponse, as: OMDbSeriesDetailResponse.self)
    }

    private func usesStructuredResponse(_ dataSource: RemoteDataSource) -> Bool {
        dataSource.response?.fieldMapping.values.isEmpty == false
    }

    private func validateResponse(_ payload: [String: Any], fallbackMessage: String) throws {
        if let response = payload["Response"] as? String, response == "False" {
            throw OMDbServiceError.apiError((payload["Error"] as? String) ?? fallbackMessage)
        }
    }

    private func extractJSONArray(from payload: [String: Any], responseRoot: String?) throws -> [[String: Any]] {
        guard let responseRoot, responseRoot.isEmpty == false else {
            throw OMDbServiceError.invalidResponse
        }

        let responseConfig = ResponseConfig(root: responseRoot, type: .collection)
        return try responseMapper.extractCollection(from: payload, using: responseConfig)
    }

    private func decode<T: Decodable>(_ object: Any, as type: T.Type) throws -> T {
        let data = try JSONSerialization.data(withJSONObject: object)
        return try JSONDecoder().decode(T.self, from: data)
    }

    private static func mapDetail(_ detail: OMDbSeriesDetailResponse) -> SeriesDetail {
        SeriesDetail(
            imdbID: detail.imdbID,
            title: detail.title,
            year: detail.year,
            genre: sanitized(detail.genre, fallback: "Genre unavailable"),
            imdbRating: sanitized(detail.imdbRating, fallback: "N/A"),
            plot: sanitized(detail.plot, fallback: "Plot unavailable."),
            posterURL: sanitizedURL(detail.poster),
            totalSeasons: Int(detail.totalSeasons ?? "") ?? 1,
            runtime: sanitized(detail.runtime, fallback: "Runtime unavailable"),
            actors: sanitized(detail.actors, fallback: "Cast unavailable"),
            writer: sanitized(detail.writer, fallback: "Writer unavailable"),
            director: sanitized(detail.director, fallback: "Director unavailable"),
            awards: sanitized(detail.awards, fallback: "Awards unavailable")
        )
    }

    private static func mapSummary(item: OMDbSearchItem, detail: OMDbSeriesDetailResponse?) -> TVSeriesSummary {
        TVSeriesSummary(
            id: item.imdbID,
            title: item.title,
            year: item.year,
            imdbID: item.imdbID,
            type: item.type,
            posterURL: sanitizedURL(detail?.poster ?? item.poster),
            genre: sanitized(detail?.genre, fallback: "Genre unavailable"),
            imdbRating: sanitized(detail?.imdbRating, fallback: "N/A")
        )
    }

    private static func makeSummary(from mapped: [String: String]) -> TVSeriesSummary {
        let seriesID = mapped["id"] ?? mapped["imdbID"] ?? UUID().uuidString
        let canonicalData: [String: String] = [
            "id": seriesID,
            "title": mapped["title"] ?? "Untitled",
            "year": mapped["year"] ?? "",
            "imdbID": seriesID,
            "type": mapped["type"] ?? "series",
            "posterURL": sanitizedURL(mapped["posterURL"]),
            "genre": sanitized(mapped["genre"], fallback: "Genre unavailable"),
            "rating": sanitized(mapped["rating"] ?? mapped["imdbRating"], fallback: "N/A")
        ]

        return TVSeriesSummary(
            id: canonicalData["id"] ?? seriesID,
            title: canonicalData["title"] ?? "Untitled",
            year: canonicalData["year"] ?? "",
            imdbID: canonicalData["imdbID"] ?? seriesID,
            type: canonicalData["type"] ?? "series",
            posterURL: canonicalData["posterURL"] ?? "",
            genre: canonicalData["genre"] ?? "Genre unavailable",
            imdbRating: canonicalData["rating"] ?? "N/A",
            additionalRenderData: additionalRenderData(
                from: mapped,
                excluding: ["id", "title", "year", "imdbID", "type", "posterURL", "genre", "rating", "imdbRating"]
            )
        )
    }

    private static func makeDetail(from mapped: [String: String]) -> SeriesDetail {
        SeriesDetail(
            imdbID: mapped["id"] ?? mapped["imdbID"] ?? "",
            title: mapped["title"] ?? "Untitled",
            year: mapped["year"] ?? "",
            genre: sanitized(mapped["genre"], fallback: "Genre unavailable"),
            imdbRating: sanitized(mapped["rating"] ?? mapped["imdbRating"], fallback: "N/A"),
            plot: sanitized(mapped["plot"], fallback: "Plot unavailable."),
            posterURL: sanitizedURL(mapped["posterURL"]),
            totalSeasons: Int(mapped["totalSeasons"] ?? "") ?? 1,
            runtime: sanitized(mapped["runtime"], fallback: "Runtime unavailable"),
            actors: sanitized(mapped["actors"], fallback: "Cast unavailable"),
            writer: sanitized(mapped["writer"], fallback: "Writer unavailable"),
            director: sanitized(mapped["director"], fallback: "Director unavailable"),
            awards: sanitized(mapped["awards"], fallback: "Awards unavailable"),
            additionalRenderData: additionalRenderData(
                from: mapped,
                excluding: [
                    "id", "imdbID", "title", "year", "genre", "rating", "imdbRating", "plot",
                    "posterURL", "totalSeasons", "runtime", "actors", "writer", "director", "awards"
                ]
            )
        )
    }

    private static func additionalRenderData(from mapped: [String: String], excluding keys: Set<String>) -> [String: String] {
        mapped.filter { keys.contains($0.key) == false }
    }

    private static func sanitized(_ value: String?, fallback: String) -> String {
        guard let value, value.isEmpty == false, value != "N/A" else {
            return fallback
        }
        return value
    }

    private static func sanitizedURL(_ value: String?) -> String {
        guard let value, value.isEmpty == false, value != "N/A" else {
            return ""
        }
        return value
    }
}
