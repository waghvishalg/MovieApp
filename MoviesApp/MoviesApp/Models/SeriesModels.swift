import Foundation

struct TVSeriesSummary: Identifiable, Equatable {
    let id: String
    let title: String
    let year: String
    let imdbID: String
    let type: String
    let posterURL: String
    let genre: String
    let imdbRating: String
    let additionalRenderData: [String: String]

    init(
        id: String,
        title: String,
        year: String,
        imdbID: String,
        type: String,
        posterURL: String,
        genre: String,
        imdbRating: String,
        additionalRenderData: [String: String] = [:]
    ) {
        self.id = id
        self.title = title
        self.year = year
        self.imdbID = imdbID
        self.type = type
        self.posterURL = posterURL
        self.genre = genre
        self.imdbRating = imdbRating
        self.additionalRenderData = additionalRenderData
    }

    var renderData: [String: Any] {
        [
            "title": title,
            "year": year,
            "imdbID": imdbID,
            "type": type.capitalized,
            "posterURL": posterURL,
            "genre": genre,
            "rating": imdbRating
        ]
        .merging(additionalRenderData) { _, newValue in newValue }
    }
}

struct SeriesDetail: Equatable {
    let imdbID: String
    let title: String
    let year: String
    let genre: String
    let imdbRating: String
    let plot: String
    let posterURL: String
    let totalSeasons: Int
    let runtime: String
    let actors: String
    let writer: String
    let director: String
    let awards: String
    let additionalRenderData: [String: String]

    init(
        imdbID: String,
        title: String,
        year: String,
        genre: String,
        imdbRating: String,
        plot: String,
        posterURL: String,
        totalSeasons: Int,
        runtime: String,
        actors: String,
        writer: String,
        director: String,
        awards: String,
        additionalRenderData: [String: String] = [:]
    ) {
        self.imdbID = imdbID
        self.title = title
        self.year = year
        self.genre = genre
        self.imdbRating = imdbRating
        self.plot = plot
        self.posterURL = posterURL
        self.totalSeasons = totalSeasons
        self.runtime = runtime
        self.actors = actors
        self.writer = writer
        self.director = director
        self.awards = awards
        self.additionalRenderData = additionalRenderData
    }

    var renderData: [String: Any] {
        [
            "imdbID": imdbID,
            "title": title,
            "year": year,
            "genre": genre,
            "rating": imdbRating,
            "plot": plot,
            "posterURL": posterURL,
            "totalSeasons": totalSeasons,
            "runtime": runtime,
            "actors": actors,
            "writer": writer,
            "director": director,
            "awards": awards
        ]
        .merging(additionalRenderData) { _, newValue in newValue }
    }
}
