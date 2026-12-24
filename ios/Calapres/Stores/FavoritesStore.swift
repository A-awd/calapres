import Foundation
import Observation

@MainActor @Observable
final class FavoritesStore {
    private(set) var handles: [String]

    @ObservationIgnored private let defaults: UserDefaults
    private static let key = "favorites"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        handles = defaults.stringArray(forKey: Self.key) ?? []
    }

    func contains(_ product: Product) -> Bool { handles.contains(product.handle) }

    func toggle(_ product: Product) {
        if contains(product) { handles.removeAll { $0 == product.handle } } else { handles.insert(product.handle, at: 0) }
        defaults.set(handles, forKey: Self.key)
    }
}
