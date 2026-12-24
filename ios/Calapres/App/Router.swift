import Observation
import SwiftUI

enum AppTab: Hashable, CaseIterable { case home, shop, favorites, cart, more }

enum Route: Hashable {
    case burners
    case perfumes(PerfumeFilter)
    case hair
    case everything
    case product(String)
}

/// One navigation path per tab, so each tab keeps its place.
@MainActor @Observable
final class Router {
    var tab: AppTab = .home
    var paths: [AppTab: [Route]] = [:]
    var isSearching = false

    func path(for tab: AppTab) -> Binding<[Route]> {
        Binding(get: { self.paths[tab] ?? [] }, set: { self.paths[tab] = $0 })
    }

    func open(_ route: Route) {
        isSearching = false
        paths[tab, default: []].append(route)
    }

    func show(_ tab: AppTab) {
        isSearching = false
        // Tapping the current tab again goes back to its first screen.
        if self.tab == tab { paths[tab] = [] }
        self.tab = tab
    }
}
