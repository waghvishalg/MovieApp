import Foundation

enum Loadable<Value: Equatable>: Equatable {
    case idle
    case loading
    case loaded(Value)
    case error(String)
}

enum TVSeriesListIntent {
    case onAppear
    case retryTapped
    case seriesTapped(String)
    case reorderSeries(fromOffsets: IndexSet, toOffset: Int)
    case detailDismissed
}

enum TVSeriesListResult {
    case layoutLoaded(ScreenLayout)
    case loadingStarted
    case seriesLoaded([TVSeriesSummary])
    case loadingFailed(String)
    case seriesSelected(String)
    case seriesReordered([TVSeriesSummary])
    case selectionCleared
}

struct TVSeriesListState {
    var layout: ScreenLayout?
    var status: Loadable<[TVSeriesSummary]> = .idle
    var selectedSeriesID: String?
    var screenTitle = "TV Series"
}
