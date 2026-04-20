import Foundation

protocol LayoutLoading {
    func loadLayout(named name: String) throws -> ScreenLayout
}

enum LayoutLoaderError: LocalizedError {
    case resourceMissing(String)
    case decodeFailed(String)

    var errorDescription: String? {
        switch self {
        case .resourceMissing(let name):
            return "Missing bundled layout: \(name).json"
        case .decodeFailed(let name):
            return "Unable to decode layout: \(name).json"
        }
    }
}

struct BundleLayoutLoader: LayoutLoading {
    private let bundle: Bundle
    private let decoder = JSONDecoder()

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func loadLayout(named name: String) throws -> ScreenLayout {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw LayoutLoaderError.resourceMissing(name)
        }

        do {
            let data = try Data(contentsOf: url)
            return try decoder.decode(ScreenLayout.self, from: data)
        } catch {
            throw LayoutLoaderError.decodeFailed(name)
        }
    }
}
