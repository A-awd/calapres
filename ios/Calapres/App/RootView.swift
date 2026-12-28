import SwiftUI

struct RootView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var cart
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    /// What the window has been told. A window that is not open yet does not listen, so it is told once the app is active.
    @State private var clock = ColorScheme.light

    var body: some View {
        @Bindable var router = router
        VStack(spacing: 0) {
            TabView(selection: Binding(get: { router.tab }, set: { router.show($0) })) {
                screen(.home) { HomeView() }
                screen(.shop) { ShopView() }
                screen(.favorites) { FavoritesView() }
                screen(.cart) { CartView() }
                screen(.more) { MoreView() }
            }
            if router.showsTabs { TabsBar() }
        }
        .background(Palette.page)
        .fullScreenCover(isPresented: $router.isSearching) { SearchView().preferredColorScheme(router.clock) }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            async let shop: Void = catalog.refresh()
            async let bag: Void = cart.restore()
            _ = await (shop, bag)
        }
        .task(id: scenePhase == .active ? router.clock : nil) { if scenePhase == .active { clock = router.clock } }
        .preferredColorScheme(clock)
        .onChange(of: clock) { redrawClock() }
        #if DEBUG
        .modifier(OpenedForAPicture())
        #endif
    }

    /// The window has changed, but the phone draws its clock again only when asked.
    private func redrawClock() {
        Task {
            for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
                for window in scene.windows { window.rootViewController?.setNeedsStatusBarAppearanceUpdate() }
            }
        }
    }

    private func screen(_ tab: AppTab, @ViewBuilder root: () -> some View) -> some View {
        NavigationStack(path: router.path(for: tab)) {
            root().toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar).background { SwipeBack() }.opensProducts()
                // Only the page is told it is light: the bars around it follow the window, so the clock can turn white.
                .environment(\.colorScheme, .light)
        }
        .tag(tab)
    }
}

/// The five tabs, docked on white under a rule.
private struct TabsBar: View {
    @Environment(Router.self) private var router

    var body: some View {
        HStack(spacing: 0) {
            tab(.home, "الرئيسية", router.tab == .home ? "house.fill" : "house")
            tab(.shop, "المتجر", "square.grid.2x2")
            tab(.favorites, "المفضلة", "heart")
            tab(.cart, "السلة", "bag")
            tab(.more, "المزيد", "ellipsis")
        }
        .padding(.horizontal, 6).padding(.top, 6).padding(.bottom, 2)
        .background { Palette.page.overlay(alignment: .top) { Rule() }.ignoresSafeArea(edges: .bottom) }
        .accessibilityElement(children: .contain).accessibilityAddTraits(.isTabBar)
        .sensoryFeedback(.selection, trigger: router.tab)
    }

    private func tab(_ tab: AppTab, _ title: String, _ symbol: String) -> some View {
        let isOn = router.tab == tab
        return Button { router.show(tab) } label: {
            VStack(spacing: 1) {
                Image(systemName: symbol).font(.system(size: 20, weight: isOn ? .semibold : .regular)).frame(height: 26)
                    .overlay(alignment: .topTrailing) { if tab == .cart { CartCount().offset(x: 13, y: -5) } }
                Text(title).font(.custom(isOn ? "CalapresText-Medium" : "CalapresText-Regular", fixedSize: 11))
            }
            .foregroundStyle(isOn ? Palette.ink : Palette.quiet).frame(maxWidth: .infinity, minHeight: 48).contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(title).accessibilityAddTraits(isOn ? .isSelected : []).accessibilityIdentifier("tab-\(tab.rawValue)")
        .accessibilityShowsLargeContentViewer { Label(title, systemImage: symbol) }
    }
}

extension View {
    func opensProducts() -> some View {
        navigationDestination(for: Route.self) { route in
            Group {
                switch route {
                case .perfume(let product): PerfumePage(product: product)
                case .burner: BurnerPage()
                }
            }
            .environment(\.colorScheme, .light)
        }
    }
}
