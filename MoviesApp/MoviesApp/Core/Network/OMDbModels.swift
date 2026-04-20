import Foundation

struct OMDbSearchResponse: Decodable {
    let search: [OMDbSearchItem]?
    let totalResults: String?
    let response: String
    let error: String?

    enum CodingKeys: String, CodingKey {
        case search = "Search"
        case totalResults
        case response = "Response"
        case error = "Error"
    }
}

struct OMDbSearchItem: Decodable {
    let title: String
    let year: String
    let imdbID: String
    let type: String
    let poster: String

    enum CodingKeys: String, CodingKey {
        case title = "Title"
        case year = "Year"
        case imdbID
        case type = "Type"
        case poster = "Poster"
    }
}

struct OMDbSeriesDetailResponse: Decodable {
    let title: String
    let year: String
    let imdbID: String
    let genre: String?
    let imdbRating: String?
    let plot: String?
    let poster: String?
    let totalSeasons: String?
    let runtime: String?
    let actors: String?
    let writer: String?
    let director: String?
    let awards: String?
    let response: String
    let error: String?

    enum CodingKeys: String, CodingKey {
        case title = "Title"
        case year = "Year"
        case imdbID
        case genre = "Genre"
        case imdbRating
        case plot = "Plot"
        case poster = "Poster"
        case totalSeasons
        case runtime = "Runtime"
        case actors = "Actors"
        case writer = "Writer"
        case director = "Director"
        case awards = "Awards"
        case response = "Response"
        case error = "Error"
    }
}
