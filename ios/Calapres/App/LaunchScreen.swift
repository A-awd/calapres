#if DEBUG
import SwiftUI

/// For one test run: other ways of turning the clock white at launch, and what the app and the phone each say about it.
@MainActor
enum ClockTrial {
    static let name = UserDefaults.standard.string(forKey: "clock")
    static var windows: [UIWindow] { UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows) }

    static func run(_ wanted: ColorScheme, tell: (ColorScheme) -> Void) async {
        if name == "again" {
            for scheme in [ColorScheme.light, wanted] {
                try? await Task.sleep(for: .milliseconds(400))
                tell(scheme)
            }
        }
        if name == "window" { for window in windows { window.overrideUserInterfaceStyle = wanted == .dark ? .dark : .light } }
    }

    struct Readout: View {
        @Environment(Router.self) private var router
        let told: ColorScheme

        private var words: String {
            let styles = ClockTrial.windows.map { window -> String in "\(window.overrideUserInterfaceStyle.rawValue)/\(window.traitCollection.userInterfaceStyle.rawValue)" }
            let bar: Int = ClockTrial.windows.first?.windowScene?.statusBarManager?.statusBarStyle.rawValue ?? -1
            return "\(ClockTrial.name ?? "") router \(router.clock) told \(told) windows \(styles.joined(separator: " ")) bar \(bar)"
        }

        var body: some View {
            if ClockTrial.name != nil {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    Text(verbatim: words)
                        .font(.caption).padding(6).background(.white).foregroundStyle(.black).environment(\.layoutDirection, .leftToRight)
                }
                .allowsHitTesting(false)
            }
        }
    }
}

/// Opens one screen, in one state, straight from launch, so a picture of it can be taken without touching the phone:
/// `simctl launch <phone> com.calapres.app -open cart/full -scroll 900`. App Store builds leave this out.
struct OpenedForAPicture: ViewModifier {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var cart
    @Environment(FavoritesStore.self) private var favorites
    @Environment(BurnerOrder.self) private var order
    @Environment(Router.self) private var router

    func body(content: Content) -> some View {
        content.task {
            guard let target = UserDefaults.standard.string(forKey: "open") else { return }
            await open(target)
            await scroll(to: UserDefaults.standard.double(forKey: "scroll"))
        }
    }

    private func open(_ target: String) async {
        switch target {
        case "home/offline": await ready(); catalog.pretend(isEmpty: false, failure: .offline)
        case "shop": router.tab = .shop
        case "shop/burners": router.shop(.burners)
        case "shop/hair": router.shop(.hair)
        case "shop/filtered": router.shop(.perfumes, PerfumeFilter(family: .amber, sort: .priceAscending))
        case "shop/none": router.shop(.perfumes, PerfumeFilter(family: .fresh, house: "Penhaligon's"))
        case "shop/loading": show(.shop, isEmpty: true, nil)
        case "shop/first-offline": show(.shop, isEmpty: true, .offline)
        case "shop/store-down": show(.shop, isEmpty: true, .unavailable)
        case "favorites": for product in favorites.products(in: catalog.catalog) { favorites.toggle(product) }; router.tab = .favorites
        case "favorites/saved":
            await ready()
            for product in catalog.catalog.perfumes.prefix(3) + catalog.catalog.burners.prefix(1) where !favorites.contains(product) { favorites.toggle(product) }
            router.tab = .favorites
        case "more": router.tab = .more
        case "perfume/sizes", "perfume/scene":
            await ready()
            if let product = catalog.catalog.product(handle: target == "perfume/sizes" ? "chanel-coromandel" : "dior-gris-dior") { router.open(.perfume(product)) }
        case "burner", "burner/words", "burner/phrase", "burner/none", "burner/card", "burner/letters", "burner/gray":
            await ready()
            order.colour = target == "burner/gray" ? .gray : .beige
            if target == "burner/phrase" { order.engraving.method = .phrase; order.engraving.phrase = Engraving.phraseGroups[0].phrases[4] }
            if target == "burner/none" { order.engraving.method = .none }
            if ["burner/words", "burner/letters", "burner/card"].contains(target) { order.engraving.text = "نورة"; order.engraving.isConfirmed = true }
            router.open(.burner)
            try? await Task.sleep(for: .seconds(2))
            if target == "burner/card" { order.sheet = .card }
            if target == "burner/letters" { order.sheet = .letters }
        case "search": router.search()
        case "cart": show(.cart, nil)
        case "cart/full": await ready(); show(.cart, sample)
        case "cart/sold-out": await ready(); show(.cart, soldOut)
        case "cart/failed": await ready(); show(.cart, sample, failure: .offline)
        case "order/engraved": await ready(); router.tab = .cart; cart.pretend(cart: nil, placed: sample)
        case "order/perfume": await ready(); router.tab = .cart; cart.pretend(cart: nil, placed: perfumeOrder)
        default: break
        }
    }

    private func show(_ tab: AppTab, isEmpty: Bool, _ failure: StorefrontError?) {
        router.tab = tab
        catalog.pretend(isEmpty: isEmpty, failure: failure)
    }

    private func show(_ tab: AppTab, _ cart: Cart?, failure: StorefrontError? = nil) {
        router.tab = tab
        self.cart.pretend(cart: cart, failure: failure)
    }

    private func ready() async {
        while catalog.isEmpty, !Task.isCancelled { try? await Task.sleep(for: .seconds(1)) }
    }

    // MARK: Carts with sample words, never sent to the store

    private func line(_ id: String, _ product: Product?, _ variant: ProductVariant?, _ attributes: [CartAttribute] = [], isAvailable: Bool = true) -> CartLine {
        CartLine(id: id, quantity: isAvailable ? 1 : 0, attributes: attributes, variantID: variant?.id ?? "", variantTitle: variant?.title ?? "", productTitle: product?.title ?? "",
                 productHandle: product?.handle ?? "", imageURL: nil, isAvailable: isAvailable, price: isAvailable ? variant?.price ?? Money(amount: 0) : Money(amount: 0))
    }

    private func cart(_ lines: [CartLine]) -> Cart {
        Cart(id: "sample", checkoutURL: URL(string: "https://checkout.invalid")!, totalQuantity: lines.reduce(0) { $0 + $1.quantity },
             total: Money(amount: lines.reduce(0) { $0 + $1.price.amount }), lines: lines)
    }

    private var burner: CartLine {
        let burner = catalog.catalog.burner(.beige)
        return line("1", burner, burner?.engravedVariant, [.init(key: "طريقة التخصيص", value: "نص مكتوب"), .init(key: "نص الحفر", value: "نورة")])
    }

    private func perfume(_ handle: String, isAvailable: Bool = true) -> CartLine {
        let product = catalog.catalog.product(handle: handle)
        return line(handle, product, product?.variants.first, isAvailable: isAvailable)
    }

    private var sample: Cart {
        let words = [("إلى", "نورة"), ("رسالتك", "ألف مبروك البيت الجديد، الله يجعله عامرًا بأهله."), ("من", "سارة"), ("_لون الكرت", BurnerColour.beige.cardColour)]
        let card = CartLine(id: "2", quantity: 1, attributes: words.map { CartAttribute(key: $0.0, value: $0.1) }, variantID: GiftCard.variantID, variantTitle: "", productTitle: "",
                            productHandle: "", imageURL: nil, isAvailable: true, price: GiftCard.price)
        return cart([burner, card, perfume("chanel-coromandel")])
    }

    private var soldOut: Cart { cart([burner, perfume("chanel-coromandel", isAvailable: false)]) }
    private var perfumeOrder: Cart { cart([perfume("atelier-des-ors-lune-feline")]) }

    // MARK: Scrolling

    /// Products arrive after a page opens and make it longer, so the page is held at the offset, or at its end, for a while.
    private func scroll(to offset: Double) async {
        guard offset > 0 else { return }
        for _ in 0..<30 {
            try? await Task.sleep(for: .seconds(1))
            guard let window = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first,
                  let page = Self.scrollView(in: window) else { continue }
            let end = Double(page.contentSize.height + page.adjustedContentInset.bottom - page.bounds.height)
            page.setContentOffset(CGPoint(x: 0, y: min(offset, max(0, end))), animated: false)
        }
    }

    private static func scrollView(in view: UIView) -> UIScrollView? {
        if let scroll = view as? UIScrollView, scroll.bounds.height > 300 { return scroll }
        for child in view.subviews {
            if let found = scrollView(in: child) { return found }
        }
        return nil
    }
}
#endif
