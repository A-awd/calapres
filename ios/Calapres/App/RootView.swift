import SwiftUI

struct RootView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var cart
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var router = router
        TabView(selection: Binding(get: { router.tab }, set: { router.show($0) })) {
            screen(.burner, "المبخرة", Image(router.tab == .burner ? .tabBurnerFill : .tabBurner)) { StartView() }
            screen(.perfumes, "العطور", Image(router.tab == .perfumes ? .tabBottleFill : .tabBottle)) { PerfumesView() }
            screen(.cart, "السلة", Image(systemName: router.tab == .cart ? "bag.fill" : "bag")) { CartView() }.badge(cart.count)
            screen(.more, "المزيد", Image(systemName: "ellipsis")) { MoreView() }
        }
        .fullScreenCover(isPresented: $router.isSearching) { SearchView() }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            async let shop: Void = catalog.refresh()
            async let bag: Void = cart.restore()
            _ = await (shop, bag)
        }
        .preferredColorScheme(isDark ? .dark : .light)
        .onChange(of: isDark) { dressWindows() }
        .onChange(of: scenePhase, initial: true) { dressWindows() }
        #if DEBUG
        .modifier(OpenedForAPicture())
        #endif
    }

    /// The first screen's photograph is dark, so the clock over it must be white. Everything else is light.
    private var isDark: Bool { router.tab == .burner && router.isOverPhoto }

    /// The preference above is not always passed on to a window that is already open.
    private func dressWindows() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.overrideUserInterfaceStyle = isDark ? .dark : .light }
        }
    }

    private func screen(_ tab: AppTab, _ title: String, _ icon: Image, @ViewBuilder root: () -> some View) -> some View {
        NavigationStack(path: router.path(for: tab)) {
            root().navigationDestination(for: Route.self) { route in
                switch route {
                case .perfumes(let filter): PerfumeListView(filter: filter)
                case .favorites: FavoritesView()
                }
            }
            // Only the page is told it is light: the bars around it follow the window, so the clock can turn white.
            .environment(\.colorScheme, .light)
        }
        .tabItem { Label { Text(title) } icon: { icon }.environment(\.symbolVariants, .none) }
        .tag(tab)
    }
}
