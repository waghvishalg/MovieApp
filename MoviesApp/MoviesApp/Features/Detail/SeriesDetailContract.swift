import Foundation

enum SeriesDetailIntent {
    case onAppear
    case retryTapped
    case backTapped
}

enum SeriesDetailResult {
    case layoutLoaded(ScreenLayout)
    case loadingStarted
    case detailLoaded(SeriesDetail)
    case loadingFailed(String)
    case dismissRequested
}

struct SeriesDetailState {
    var layout: ScreenLayout?
    var status: Loadable<SeriesDetail> = .idle
    var shouldDismiss = false
    let imdbID: String
}
