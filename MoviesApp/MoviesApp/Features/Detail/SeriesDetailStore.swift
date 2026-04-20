import Combine
import Foundation

@MainActor
final class SeriesDetailStore: ObservableObject {
    @Published private(set) var state: SeriesDetailState

    private let repository: TVSeriesRepository
    private let layoutLoader: LayoutLoading
    private let reducer: SeriesDetailReducer
    private var hasLoaded = false

    init(
        imdbID: String,
        repository: TVSeriesRepository,
        layoutLoader: LayoutLoading,
        reducer: SeriesDetailReducer = SeriesDetailReducer()
    ) {
        self.state = SeriesDetailState(imdbID: imdbID)
        self.repository = repository
        self.layoutLoader = layoutLoader
        self.reducer = reducer
    }

    func send(_ intent: SeriesDetailIntent) {
        switch intent {
        case .onAppear:
            guard hasLoaded == false else { return }
            hasLoaded = true
            Task { await loadDetail() }

        case .retryTapped:
            Task { await loadDetail() }

        case .backTapped:
            apply(.dismissRequested)
        }
    }

    var renderData: [String: Any] {
        switch state.status {
        case .loaded(let detail):
            return detail.renderData
        default:
            return [:]
        }
    }

    private func loadDetail() async {
        apply(.loadingStarted)

        do {
            let layout = try layoutLoader.loadLayout(named: "series_detail")
            apply(.layoutLoaded(layout))

            let detail: SeriesDetail
            if let dataSource = layout.dataSource {
                detail = try await repository.fetchSeriesDetail(
                    using: dataSource,
                    parameters: ["seriesId": state.imdbID]
                )
            } else {
                detail = try await repository.fetchSeriesDetail(imdbID: state.imdbID)
            }

            apply(.detailLoaded(detail))
        } catch {
            apply(.loadingFailed(error.localizedDescription))
        }
    }

    private func apply(_ result: SeriesDetailResult) {
        reducer.reduce(state: &state, result: result)
    }
}
