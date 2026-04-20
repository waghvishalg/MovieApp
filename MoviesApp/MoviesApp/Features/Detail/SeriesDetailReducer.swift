import Foundation

struct SeriesDetailReducer {
    func reduce(state: inout SeriesDetailState, result: SeriesDetailResult) {
        switch result {
        case .layoutLoaded(let layout):
            state.layout = layout
        case .loadingStarted:
            state.status = .loading
            state.shouldDismiss = false
        case .detailLoaded(let detail):
            state.status = .loaded(detail)
        case .loadingFailed(let message):
            state.status = .error(message)
        case .dismissRequested:
            state.shouldDismiss = true
        }
    }
}
