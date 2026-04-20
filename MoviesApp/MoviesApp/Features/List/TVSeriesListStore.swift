import Combine
import Foundation

@MainActor
final class TVSeriesListStore: ObservableObject {
    @Published private(set) var state: TVSeriesListState

    private let repository: TVSeriesRepository
    private let orderStore: TVSeriesListOrderPersisting
    private let layoutLoader: LayoutLoading
    private let reducer: TVSeriesListReducer
    private var hasLoaded = false

    init(
        repository: TVSeriesRepository,
        orderStore: TVSeriesListOrderPersisting,
        layoutLoader: LayoutLoading,
        reducer: TVSeriesListReducer = TVSeriesListReducer(),
        initialState: TVSeriesListState = TVSeriesListState()
    ) {
        self.repository = repository
        self.orderStore = orderStore
        self.layoutLoader = layoutLoader
        self.reducer = reducer
        self.state = initialState
    }

    func send(_ intent: TVSeriesListIntent) {
        switch intent {
        case .onAppear:
            guard hasLoaded == false else { return }
            hasLoaded = true
            Task { await loadSeries() }

        case .retryTapped:
            Task { await loadSeries() }

        case .seriesTapped(let imdbID):
            apply(.seriesSelected(imdbID))

        case .reorderSeries(let fromOffsets, let toOffset):
            reorderSeries(fromOffsets: fromOffsets, toOffset: toOffset)

        case .detailDismissed:
            apply(.selectionCleared)
        }
    }

    var renderData: [String: Any] {
        let sharedHeader: [String: Any] = [
            "headerTitle": "Series Hub",
            "headerSubtitle": "Live OMDb data for the Game franchise"
        ]

        switch state.status {
        case .loaded(let series):
            return sharedHeader.merging(["series": series.map(\.renderData)]) { _, newValue in newValue }
        default:
            return sharedHeader.merging(["series": []]) { _, newValue in newValue }
        }
    }

    private func loadSeries() async {
        apply(.loadingStarted)

        do {
            let layout = try layoutLoader.loadLayout(named: "tv_series_list")
            apply(.layoutLoaded(layout))

            let series: [TVSeriesSummary]
            if let dataSource = layout.dataSource {
                series = try await repository.fetchSeriesList(using: dataSource)
            } else {
                series = try await repository.fetchSeriesList()
            }

            let orderedIDs = orderStore.loadOrderedSeriesIDs()
            let mergedSeries = repository.mergeSeriesList(series, withSavedOrder: orderedIDs)
            apply(.seriesLoaded(mergedSeries))
        } catch {
            apply(.loadingFailed(error.localizedDescription))
        }
    }

    private func reorderSeries(fromOffsets: IndexSet, toOffset: Int) {
        guard case .loaded(var series) = state.status else {
            return
        }

        series = reorderedSeries(series, fromOffsets: fromOffsets, toOffset: toOffset)
        orderStore.saveOrderedSeriesIDs(series.map(\.imdbID))
        apply(.seriesReordered(series))
    }

    private func reorderedSeries(
        _ series: [TVSeriesSummary],
        fromOffsets: IndexSet,
        toOffset: Int
    ) -> [TVSeriesSummary] {
        var reordered = series
        let movingItems = fromOffsets.map { reordered[$0] }

        for index in fromOffsets.sorted(by: >) {
            reordered.remove(at: index)
        }

        let destination = min(
            max(toOffset - fromOffsets.filter { $0 < toOffset }.count, 0),
            reordered.count
        )
        reordered.insert(contentsOf: movingItems, at: destination)
        return reordered
    }

    private func apply(_ result: TVSeriesListResult) {
        reducer.reduce(state: &state, result: result)
    }
}
