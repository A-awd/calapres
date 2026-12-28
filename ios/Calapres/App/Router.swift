import Observation
import SwiftUI

enum AppTab: String, Hashable, CaseIterable { case home, shop, favorites, cart, more }

enum Route: Hashable {
    case perfume(Product)
    /// The burner being personalised; its colour is kept in `BurnerOrder`.
    case burner
}

/// A screen that can have a dark photograph under the clock.
enum Place: Hashable {
    case tab(AppTab), page(Route)
}

/// The shelves of the shop, as its first row of choices shows them.
enum Shelf: String, Hashable, CaseIterable, Identifiable {
    case perfumes, burners, hair

    var id: String { rawValue }

    var title: String {
        switch self {
        case .perfumes: "العطور"
        case .burners: "المباخر"
        case .hair: "عطور الشعر"
        }
    }
}

/// One navigation path per tab, so each tab keeps its place.
@MainActor @Observable
final class Router {
    var tab: AppTab = .home
    var paths: [AppTab: [Route]] = [:]
    var isSearching = false
    var searchPath: [Route] = []
    var shelf = Shelf.perfumes
    var filter = PerfumeFilter()

    /// Where the clock stands on a dark photograph now. The app opens on one.
    private var darkPlaces: Set<Place> = [.tab(.home)]

    private var place: Place {
        if isSearching { return searchPath.last.map(Place.page) ?? .tab(.shop) }
        return paths[tab]?.last.map(Place.page) ?? .tab(tab)
    }

    var clock: ColorScheme { darkPlaces.contains(place) ? .dark : .light }

    /// The tabs belong to the first screen of each tab; a product page has its buying step there.
    var showsTabs: Bool { paths[tab]?.isEmpty ?? true }

    func setWhiteClock(_ isWhite: Bool, at place: Place) {
        if isWhite { darkPlaces.insert(place) } else { darkPlaces.remove(place) }
    }

    func path(for tab: AppTab) -> Binding<[Route]> {
        Binding(get: { self.paths[tab] ?? [] }, set: { self.paths[tab] = $0 })
    }

    func open(_ route: Route) {
        if isSearching { searchPath.append(route) } else { paths[tab, default: []].append(route) }
    }

    func search() {
        searchPath = []
        isSearching = true
    }

    func show(_ tab: AppTab) {
        isSearching = false
        // Tapping the current tab again goes back to its first screen.
        if self.tab == tab { paths[tab] = [] }
        self.tab = tab
    }

    func shop(_ shelf: Shelf, _ filter: PerfumeFilter = PerfumeFilter()) {
        paths[.shop] = []
        (self.shelf, self.filter) = (shelf, filter)
        show(.shop)
    }
}
