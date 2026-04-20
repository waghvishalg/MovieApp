//
//  ContentView.swift
//  MoviesApp
//
//  Created by omkar.a.deshmukh on 17/04/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var listStore: TVSeriesListStore

    private let repository: TVSeriesRepository
    private let layoutLoader: LayoutLoading

    init(
        repository: TVSeriesRepository = OMDbTVSeriesRepository(service: OMDbAPIService()),
        orderStore: TVSeriesListOrderPersisting = UserDefaultsTVSeriesListOrderStore(),
        layoutLoader: LayoutLoading = BundleLayoutLoader()
    ) {
        self.repository = repository
        self.layoutLoader = layoutLoader
        _listStore = StateObject(
            wrappedValue: TVSeriesListStore(
                repository: repository,
                orderStore: orderStore,
                layoutLoader: layoutLoader
            )
        )
    }

    var body: some View {
        TabView {
            moviesTab
                .tabItem {
                    Label("Movies", systemImage: "film")
                }

            BankingView()
                .tabItem {
                    Label("Banking", systemImage: "banknote")
                }
        }
        .preferredColorScheme(.dark)
    }

    private var moviesTab: some View {
        NavigationStack {
            TVSeriesListView(
                state: listStore.state,
                renderData: listStore.renderData,
                onIntent: listStore.send
            )
            .navigationDestination(item: selectedSeriesIDBinding) { imdbID in
                SeriesDetailScreen(
                    imdbID: imdbID,
                    repository: repository,
                    layoutLoader: layoutLoader,
                    onDismissed: { listStore.send(.detailDismissed) }
                )
            }
        }
    }

    private var selectedSeriesIDBinding: Binding<String?> {
        Binding(
            get: { listStore.state.selectedSeriesID },
            set: { value in
                if value == nil {
                    listStore.send(.detailDismissed)
                }
            }
        )
    }
}

#Preview {
    ContentView()
}
