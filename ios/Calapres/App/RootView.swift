import SwiftUI

struct RootView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var cart
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    /// What the window has been told. What it is told while the app is still opening is lost, so it is told once that is over.
    @State private var clock = ColorScheme.light
    @State private var hasOpened = false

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
        .task(id: scenePhase == .active ? router.clock : nil) {
            guard scenePhase == .active else { return }
            if !hasOpened {
                guard (try? await Task.sleep(for: .seconds(1))) != nil else { return }
                hasOpened = true
            }
            clock = router.clock
            #if DEBUG
            await ClockTrial.run(router.clock) { clock = $0 }
            #endif
        }
        .preferredColorScheme(clock)
        #if DEBUG
        .modifier(OpenedForAPicture())
        .overlay { ClockTrial.Readout(told: clock) }
        #endif
    }

    private func screen(_ tab: AppTab, @ViewBuilder root: () -> some View) -> some View {
        NavigationStack(path: router.path(for: tab)) {
            root().toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar).background { SwipeBack() }.opensProducts()
        }
        // Only the pages are told it is light: the clock follows the window, so it can turn white over a photograph.
        .environment(\.colorScheme, .light)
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
            switch route {
            case .perfume(let product): PerfumePage(product: product)
            case .burner: BurnerPage()
            }
        }
    }
}
