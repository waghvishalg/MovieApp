import Foundation

struct TVSeriesListReducer {
    func reduce(state: inout TVSeriesListState, result: TVSeriesListResult) {
        switch result {
        case .layoutLoaded(let layout):
            state.layout = layout
        case .loadingStarted:
            state.status = .loading
        case .seriesLoaded(let series):
            state.status = .loaded(series)
        case .seriesReordered(let series):
            state.status = .loaded(series)
        case .loadingFailed(let message):
            state.status = .error(message)
        case .seriesSelected(let imdbID):
            state.selectedSeriesID = imdbID
        case .selectionCleared:
            state.selectedSeriesID = nil
        }
    }
}
