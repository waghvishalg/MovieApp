import SwiftUI

struct SeriesDetailScreen: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store: SeriesDetailStore

    private let onDismissed: () -> Void

    init(imdbID: String, repository: TVSeriesRepository, layoutLoader: LayoutLoading, onDismissed: @escaping () -> Void) {
        _store = StateObject(
            wrappedValue: SeriesDetailStore(
                imdbID: imdbID,
                repository: repository,
                layoutLoader: layoutLoader
            )
        )
        self.onDismissed = onDismissed
    }

    var body: some View {
        SeriesDetailView(
            state: store.state,
            renderData: store.renderData,
            onIntent: store.send
        )
        .onChange(of: store.state.shouldDismiss) { _, shouldDismiss in
            guard shouldDismiss else { return }
            onDismissed()
            dismiss()
        }
    }
}

struct SeriesDetailView: View {
    let state: SeriesDetailState
    let renderData: [String: Any]
    let onIntent: (SeriesDetailIntent) -> Void

    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.06, blue: 0.09)
                .ignoresSafeArea()

            switch state.status {
            case .idle, .loading:
                loadingView

            case .error(let message):
                errorView(message: message)

            case .loaded:
                if let layout = state.layout {
                    DynamicRenderer(
                        component: rootComponent(for: layout),
                        context: RenderContext(root: renderData),
                        actions: RendererActions(
                            onAction: { _, _ in },
                            onMove: { _, _, _ in }
                        )
                    )
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
#if os(iOS)
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    onIntent(.backTapped)
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundStyle(.white)
                }
            }
#else
            ToolbarItem {
                Button {
                    onIntent(.backTapped)
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundStyle(.white)
                }
            }
#endif
        }
        .task {
            onIntent(.onAppear)
        }
    }

    private func rootComponent(for layout: ScreenLayout) -> UIComponent {
        UIComponent(
            id: layout.id,
            type: layout.type,
            text: nil,
            title: nil,
            subtitle: nil,
            template: nil,
            titleTemplate: nil,
            subtitleTemplate: nil,
            dataBinding: nil,
            listDataBinding: nil,
            countBinding: nil,
            icon: nil,
            action: nil,
            style: UIStyle(
                padding: nil,
                horizontalPadding: nil,
                verticalPadding: nil,
                spacing: 0,
                backgroundColor: "screenBackground",
                foregroundColor: nil,
                cornerRadius: nil,
                fontSize: nil,
                fontWeight: nil,
                lineLimit: nil,
                frameWidth: nil,
                frameHeight: nil,
                alignment: nil
            ),
            visibility: nil,
            children: layout.children,
            itemLayout: nil
        )
    }

    private var loadingView: some View {
        VStack(spacing: 18) {
            ProgressView()
                .tint(.white)
                .scaleEffect(1.15)
            Text("Loading detail")
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        }
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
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

#Preview("Detail Loading") {
    SeriesDetailView(
        state: SeriesDetailState(status: .loading, shouldDismiss: false, imdbID: "tt0903747"),
        renderData: [:],
        onIntent: { _ in }
    )
}
