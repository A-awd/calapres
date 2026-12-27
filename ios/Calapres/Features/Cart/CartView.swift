import ShopifyCheckoutKit
import SwiftUI

struct CartView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var store
    @Environment(Router.self) private var router
    @State private var checkout: CheckoutVisit?
    @State private var isOrdered = false
    @State private var checkoutFailed = false

    var body: some View {
        Group {
            if let cart = store.cart, !cart.lines.isEmpty {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(cart.lines) { line in
                            CartRow(line: line)
                            Rule()
                        }
                        summary(cart).padding(.top, Space.margin)
                    }
                    .padding(.horizontal, Space.margin).padding(.bottom, Space.group)
                }
                .refreshable { await store.restore() }
                .pinnedStep { VStack(spacing: Space.close) { news; step(cart) } }
            } else {
                ScrollView {
                    EmptyPage(symbol: "bag", title: "سلّتك فارغة", text: "اختر عطرًا، أو مبخرة عليها اسمك.", button: "تصفّح المتجر") { router.shop(.perfumes) }
                }
                .safeAreaInset(edge: .bottom) { news.padding(Space.margin) }
            }
        }
        .background(Palette.page)
        .animation(Motion.choose, value: store.removed)
        .animation(Motion.choose, value: checkoutFailed)
        .pageHeader("السلة") { if !store.isEmpty { Text(Count.pieces(store.count)).type(.support, Palette.quiet).fixedSize() } }
        .task(id: store.removed) {
            guard store.removed != nil else { return }
            try? await Task.sleep(for: .seconds(8))
            if !Task.isCancelled { store.forgetRemoved() }
        }
        .onChange(of: store.isWorking) { if store.isWorking { checkoutFailed = false } }
        // Checkout is never loaded ahead: one loaded for an older cart brought a removed piece back.
        .sheet(item: $checkout, onDismiss: finish) { visit in
            ShopifyCheckout(checkout: visit.url)
                .appearance(.storefront(colors: CheckoutColors(progressIndicatorColor: UIColor(Palette.action))))
                .onComplete { _ in isOrdered = true }
                .onDismiss { checkout = nil }
                .onFail { _ in
                    checkout = nil
                    checkoutFailed = true
                }
                .ignoresSafeArea()
        }
        .fullScreenCover(isPresented: Binding(get: { store.placed != nil }, set: { if !$0 { store.closeOrder() } })) {
            if let order = store.placed { OrderPlacedView(order: order) }
        }
    }

    /// What just happened to the cart, right above the step it matters for.
    @ViewBuilder private var news: some View {
        if checkoutFailed {
            Message(symbol: "exclamationmark.circle", title: "تعذّر فتح صفحة الدفع", text: "سلتك محفوظة كما هي.", isError: true)
        } else if let failure = store.failure {
            Message(symbol: failure == .offline ? "wifi.slash" : "exclamationmark.circle", title: failure.errorDescription ?? "", text: "سلتك محفوظة كما هي.", isError: failure != .offline, link: "حسنًا") { store.clearFailure() }
        } else if let line = store.removed {
            Message(symbol: "trash", title: "أزلنا \(name(of: line))", text: line.displayVariantOfPerfume, link: "تراجع") { Task { await store.bringBack() } }
        }
    }

    private func name(of line: CartLine) -> String {
        let product = catalog.catalog.product(handle: line.productHandle)
        return product.flatMap { $0.kind == .burner ? nil : $0.editionTitle } ?? line.shortTitle
    }

    private func summary(_ cart: Cart) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("ملخص الطلب").type(.label).accessibilityAddTraits(.isHeader).padding(.bottom, Space.tight)
            row("المنتجات", cart.discount.map { cart.total + $0 }?.formatted ?? cart.total.formatted)
            if let discount = cart.discount { row("الخصم", discount.formatted) }
            row("الشحن داخل السعودية", "مجاني")
            Rule().padding(.top, Space.near)
            HStack {
                Text("الإجمالي").type(.heading)
                Spacer(minLength: Space.close)
                if store.isWorking {
                    HStack(spacing: Space.near) { ProgressView(); Text("نحدّث السلة").type(.support, Palette.quiet) }
                } else {
                    Text(cart.total.formatted).type(.heading).accessibilityIdentifier("cart-total")
                }
            }
            .frame(minHeight: 48)
            Text("العنوان وطريقة الدفع في الخطوة التالية.").type(.support, Palette.quiet)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).type(.body, Palette.quiet)
            Spacer(minLength: Space.close)
            Text(value).type(.body)
        }
        .padding(.vertical, Space.tight).accessibilityElement(children: .combine)
    }

    @ViewBuilder private func step(_ cart: Cart) -> some View {
        let gone = cart.soldOutLines
        if gone.isEmpty {
            Button(checkoutFailed ? "أعد المحاولة" : "إتمام الشراء") { open(cart) }
                .buttonStyle(.main).allowsHitTesting(!store.isWorking).accessibilityIdentifier("checkout")
        } else if gone.count < cart.lines.count {
            Button(gone.count == 1 ? "أزله وأكمل الشراء" : "أزل ما نفد وأكمل الشراء") {
                Task { if await store.removeSoldOut(), let cart = store.cart, !cart.lines.isEmpty { open(cart) } }
            }
            .buttonStyle(.main).allowsHitTesting(!store.isWorking).accessibilityIdentifier("remove-sold-out")
        } else {
            Button("إتمام الشراء") {}.buttonStyle(.main).disabled(true)
        }
    }

    private func open(_ cart: Cart) {
        checkoutFailed = false
        store.forgetRemoved()
        checkout = CheckoutVisit(url: cart.checkoutURL)
    }

    private func finish() {
        if isOrdered {
            isOrdered = false
            store.finishOrder()
        } else {
            Task { await store.restore() }
        }
    }
}

private struct CheckoutVisit: Identifiable {
    let url: URL
    var id: URL { url }
}
