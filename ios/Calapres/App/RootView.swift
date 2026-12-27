import SwiftUI

struct RootView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var cart
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var router = router
        TabView(selection: Binding(get: { router.tab }, set: { router.show($0) })) {
            screen(.home, "الرئيسية", "house") { HomeView() }
            screen(.shop, "المتجر", "square.grid.2x2") { ShopView() }
            screen(.favorites, "المفضلة", "heart") { FavoritesView() }
            screen(.cart, "السلة", "bag") { CartView() }.badge(cart.count)
            screen(.more, "المزيد", "ellipsis") { MoreView() }
        }
        .fullScreenCover(isPresented: $router.isSearching) { SearchView() }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            async let shop: Void = catalog.refresh()
            async let bag: Void = cart.restore()
            _ = await (shop, bag)
        }
        .preferredColorScheme(.light)
        #if DEBUG
        .modifier(OpenedForAPicture())
        #endif
    }

    private func screen(_ tab: AppTab, _ title: String, _ symbol: String, @ViewBuilder root: () -> some View) -> some View {
        NavigationStack(path: router.path(for: tab)) {
            root().toolbar(.hidden, for: .navigationBar).opensProducts()
        }
        .tabItem {
            Label(title, systemImage: router.tab == tab && symbol != "ellipsis" ? symbol + ".fill" : symbol).environment(\.symbolVariants, .none)
        }
        .tag(tab)
    }
}

extension View {
    func opensProducts() -> some View {
        navigationDestination(for: Route.self) { route in
            switch route {
            case .perfume(let product): PerfumePage(product: product)
            case .burner: BurnerPage()
            }
        }
    }
}
