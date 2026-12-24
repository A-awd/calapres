import ShopifyCheckoutKit
import SwiftUI

struct CartView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var store
    @State private var checkout: CheckoutVisit?
    @State private var isOrdered = false
    @State private var checkoutFailed = false

    var body: some View {
        Group {
            if let cart = store.cart, !cart.lines.isEmpty {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(cart.lines) { line in
                            Rule()
                            CartRow(line: line)
                        }
                    }
                    .padding(.horizontal, Space.margin).padding(.top, Space.near).padding(.bottom, Space.group)
                }
                .refreshable { await store.restore() }
                .safeAreaInset(edge: .bottom, spacing: 0) { summary(cart) }
            } else {
                EmptyCart().safeAreaInset(edge: .bottom) { news.padding(Space.margin) }
            }
        }
        .background(Palette.page)
        .animation(Motion.choose, value: store.removed)
        .animation(Motion.choose, value: checkoutFailed)
        .navigationTitle("السلة")
        .toolbar { pieces }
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

    @ToolbarContentBuilder private var pieces: some ToolbarContent {
        if #available(iOS 26, *) {
            ToolbarItem(placement: .topBarTrailing) { count }.sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarTrailing) { count }
        }
    }

    private var count: some View { Text(Count.pieces(store.count)).type(.support, Palette.quiet).fixedSize() }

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
        VStack(spacing: Space.close) {
            news.padding(.horizontal, Space.margin)
            VStack(spacing: 0) {
                Rule()
                VStack(spacing: Space.tight) {
                    if let discount = cart.discount { row("الخصم") { Text(discount.formatted).type(.support) } }
                    row("الشحن داخل السعودية") { Text("مجاني").type(.support) }
                    HStack {
                        Text("الإجمالي").type(.label)
                        Spacer(minLength: Space.close)
                        if store.isWorking {
                            HStack(spacing: Space.near) { ProgressView(); Text("نحدّث السلة").type(.support, Palette.quiet) }
                        } else {
                            Text(cart.total.formatted).type(.heading).accessibilityIdentifier("cart-total")
                        }
                    }
                    .frame(minHeight: 36)
                    Text("العنوان وطريقة الدفع في الخطوة التالية.").type(.note, Palette.quiet).frame(maxWidth: .infinity, alignment: .leading)
                    step(cart).padding(.top, Space.near)
                }
                .padding(.horizontal, Space.margin).padding(.vertical, Space.close)
            }
            .background(Palette.page)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private func row(_ title: String, @ViewBuilder value: () -> some View) -> some View {
        HStack {
            Text(title).type(.support, Palette.quiet)
            Spacer(minLength: Space.close)
            value()
        }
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

private struct EmptyCart: View {
    @Environment(Router.self) private var router
    @Environment(BurnerOrder.self) private var order

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Button(action: write) {
                    Color.clear.aspectRatio(402 / 372, contentMode: .fit)
                        .overlay {
                            GeometryReader { space in
                                let scale = space.size.width / 402
                                ZStack(alignment: .topLeading) {
                                    PlacedPhoto(colour: .beige, place: PhotoPlace(x: -52 * scale, y: -372 * scale, width: 500 * scale))
                                    HStack(spacing: Space.near) { TouchRing(); Text("المس الاسم").type(.supportStrong, Palette.page).lineLimit(1).dynamicTypeSize(...DynamicTypeSize.large) }
                                        .offset(x: 278 * scale, y: 184 * scale)
                                }
                                .frame(width: space.size.width, height: space.size.height, alignment: .topLeading).clipped()
                                .environment(\.layoutDirection, .leftToRight)
                            }
                        }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain).accessibilityLabel("المس الاسم على المبخرة")
                VStack(alignment: .leading, spacing: Space.tight) {
                    Text("سلّتك فارغة").type(.heading).accessibilityAddTraits(.isHeader)
                    Text("اكتب اسمًا على مبخرة، أو اختر عطرًا.").type(.support, Palette.quiet)
                    HStack(spacing: Space.near) {
                        Button("اكتب الاسم", action: write).buttonStyle(.main)
                        Button("العطور") { router.show(.perfumes) }.buttonStyle(.main(.soft))
                    }
                    .padding(.top, Space.inner)
                }
                .padding(.horizontal, Space.margin).padding(.vertical, Space.group)
            }
            .padding(.top, Space.close)
        }
    }

    private func write() {
        router.show(.burner)
        order.open()
    }
}
