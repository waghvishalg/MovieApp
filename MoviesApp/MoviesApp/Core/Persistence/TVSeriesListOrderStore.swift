import Foundation

protocol TVSeriesListOrderPersisting {
    func loadOrderedSeriesIDs() -> [String]
    func saveOrderedSeriesIDs(_ ids: [String])
}

struct UserDefaultsTVSeriesListOrderStore: TVSeriesListOrderPersisting {
    static let listingScreenKey = "tv_series_listing_screen.custom_order.imdb_ids"

    private let userDefaults: UserDefaults
    private let key: String

    init(
        userDefaults: UserDefaults = .standard,
        key: String = UserDefaultsTVSeriesListOrderStore.listingScreenKey
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    func loadOrderedSeriesIDs() -> [String] {
        userDefaults.stringArray(forKey: key) ?? []
    }

    func saveOrderedSeriesIDs(_ ids: [String]) {
        userDefaults.set(ids, forKey: key)
    }
}
