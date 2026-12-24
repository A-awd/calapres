#if DEBUG
import SwiftUI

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
        case "start/offline": catalog.pretend(isEmpty: false, failure: .offline)
        case "perfumes": router.tab = .perfumes
        case "perfumes/loading": show(.perfumes, isEmpty: true, nil)
        case "perfumes/first-offline": show(.perfumes, isEmpty: true, .offline)
        case "perfumes/store-down": show(.perfumes, isEmpty: true, .unavailable)
        case "perfumes/all": router.open(.perfumes(PerfumeFilter()), in: .perfumes)
        case "perfumes/none": router.open(.perfumes(PerfumeFilter(family: .fresh, house: "Dior", kind: .hair)), in: .perfumes)
        case "perfumes/saved":
            await ready()
            catalog.pretend(isEmpty: false, failure: .offline)
            router.open(.perfumes(PerfumeFilter()), in: .perfumes)
        case "more": router.tab = .more
        case "more/favorites": router.open(.favorites, in: .more)
        case "more/saved":
            await ready()
            for product in catalog.catalog.perfumes.prefix(3) where !favorites.contains(product) { favorites.toggle(product) }
            router.open(.favorites, in: .more)
        case "burner", "burner/words", "burner/card", "burner/review", "burner/gray":
            await ready()
            if target != "burner" { order.engraving.text = "نورة" }
            order.open(target == "burner/gray" ? .gray : .beige)
            try? await Task.sleep(for: .seconds(2))
            if target == "burner/card" { order.path = [.card] }
            if target == "burner/review" { order.path = [.review] }
        case "search": router.isSearching = true
        case "cart": show(.cart, nil)
        case "cart/full": await ready(); show(.cart, sample)
        case "cart/undo":
            await ready()
            let full = sample
            var left = full
            let gone = left.lines.removeLast()
            show(.cart, Cart(id: full.id, checkoutURL: full.checkoutURL, totalQuantity: 2, total: Money(amount: 418), lines: left.lines), removed: gone)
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

    private func show(_ tab: AppTab, _ cart: Cart?, failure: StorefrontError? = nil, removed: CartLine? = nil) {
        router.tab = tab
        self.cart.pretend(cart: cart, failure: failure, removed: removed)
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
