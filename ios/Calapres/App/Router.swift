import Observation
import SwiftUI

enum AppTab: String, Hashable, CaseIterable { case burner, perfumes, cart, more }

enum Route: Hashable {
    case perfumes(PerfumeFilter)
    case favorites
}

/// One navigation path per tab, so each tab keeps its place.
@MainActor @Observable
final class Router {
    var tab: AppTab = .burner
    var paths: [AppTab: [Route]] = [:]
    var isSearching = false
    /// The first screen shows a dark photograph under the clock, from the moment the app opens.
    var isOverPhoto = true
    /// Changes when every open page over the tabs should close.
    private(set) var closings = 0

    func path(for tab: AppTab) -> Binding<[Route]> {
        Binding(get: { self.paths[tab] ?? [] }, set: { self.paths[tab] = $0 })
    }

    func open(_ route: Route, in tab: AppTab? = nil) {
        if let tab { show(tab) }
        paths[self.tab, default: []].append(route)
    }

    func show(_ tab: AppTab) {
        isSearching = false
        closings += 1
        // Tapping the current tab again goes back to its first screen.
        if self.tab == tab { paths[tab] = [] }
        self.tab = tab
    }
}
