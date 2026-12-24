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
            screen(.shop, "التسوق", "square.grid.2x2") { ShopView() }
            screen(.favorites, "المفضلة", "heart") { FavoritesView() }
            screen(.cart, "السلة", "bag") { CartView() }.badge(cart.count)
            screen(.more, "المزيد", "ellipsis") { MoreView() }
        }
        .fullScreenCover(isPresented: $router.isSearching) { SearchView() }
        .alert("تعذر إكمال الطلب", isPresented: Binding(get: { cart.message != nil }, set: { if !$0 { cart.message = nil } })) {
            Button("حسنًا", role: .cancel) {}
        } message: {
            Text(cart.message ?? "")
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            async let shop: Void = catalog.refresh()
            async let bag: Void = cart.restore()
            _ = await (shop, bag)
        }
        #if DEBUG
        .task { await LaunchScreen.apply(to: router, catalog: catalog) }
        #endif
    }

    private func screen(_ tab: AppTab, _ title: String, _ symbol: String, @ViewBuilder root: () -> some View) -> some View {
        NavigationStack(path: router.path(for: tab)) {
            root().navigationDestination(for: Route.self) { RouteView(route: $0) }
        }
        .tabItem { Label(title, systemImage: symbol) }
        .tag(tab)
    }
}

private struct RouteView: View {
    @Environment(CatalogStore.self) private var store
    let route: Route

    var body: some View {
        switch route {
        case .burners: ProductListView(title: "المباخر", products: store.catalog.burners)
        case .perfumes(let filter): PerfumesView(filter: filter)
        case .hair: ProductListView(title: "عطور الشعر والجسم", products: store.catalog.hair)
        case .everything: ProductListView(title: "كل المنتجات", products: store.catalog.products)
        case .product(let handle): ProductView(handle: handle)
        }
    }
}
