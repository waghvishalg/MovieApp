import SwiftUI

struct TVSeriesListView: View {
    let state: TVSeriesListState
    let renderData: [String: Any]
    let onIntent: (TVSeriesListIntent) -> Void

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.06, blue: 0.09)
                .ignoresSafeArea()

            switch state.status {
            case .idle, .loading:
                loadingView

            case .error(let message):
                errorView(message: message)

            case .loaded(let series):
                loadedView(series: series)
            }
        }
        .navigationTitle("")
        .task {
            onIntent(.onAppear)
        }
    }

    private func loadedView(series: [TVSeriesSummary]) -> some View {
        List {
            if let layout = state.layout {
                headerSection(layout: layout)

                Section {
                    ForEach(series) { item in
                        if let rowComponent = listComponent(in: layout)?.itemLayout {
                            DynamicRenderer(
                                component: rowComponent,
                                context: RenderContext(root: item.renderData),
                                actions: RendererActions(
                                    onAction: { _, _ in },
                                    onMove: { _, _, _ in }
                                )
                            )
                            .contentShape(Rectangle())
                            .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .onTapGesture {
                                AppAnalytics.screen(screen: item.title)
                                onIntent(.seriesTapped(item.imdbID))
                            }
                        }
                    }
                    .onMove { fromOffsets, toOffset in
                        onIntent(.reorderSeries(fromOffsets: fromOffsets, toOffset: toOffset))
                    }
                }
            }
        }
        .environment(\.editMode, .constant(.active))
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.clear)
    }

    private func headerSection(layout: ScreenLayout) -> some View {
        Group {
            if let headerComponent = headerComponent(in: layout) {
                DynamicRenderer(
                    component: headerComponent,
                    context: RenderContext(root: renderData),
                    actions: RendererActions(
                        onAction: { _, _ in },
                        onMove: { _, _, _ in }
                    )
                )
                .listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 12, trailing: 20))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        }
    }

    private func listContainer(in layout: ScreenLayout) -> UIComponent? {
        layout.children.first?.children?.first { $0.type == .list }
    }

    private func headerComponent(in layout: ScreenLayout) -> UIComponent? {
        layout.children.first?.children?.first { $0.type == .header }
    }

    private func listComponent(in layout: ScreenLayout) -> UIComponent? {
        listContainer(in: layout)
    }

    private var loadingView: some View {
        VStack(spacing: 18) {
            ProgressView()
                .tint(.white)
                .scaleEffect(1.15)
            Text("Loading series")
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        }
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(Color(red: 0.91, green: 0.32, blue: 0.35))
            Text(message)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
            Button("Retry") {
                onIntent(.retryTapped)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.91, green: 0.32, blue: 0.35))
        }
        .padding(24)
    }
}

#Preview("List Loading") {
    TVSeriesListView(
        state: TVSeriesListState(status: .loading, selectedSeriesID: nil, screenTitle: "TV Series"),
        renderData: [:],
        onIntent: { _ in }
    )
}
