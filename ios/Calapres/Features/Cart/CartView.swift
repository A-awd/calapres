import ShopifyCheckoutKit
import SwiftUI

struct CartView: View {
    @Environment(CartStore.self) private var store
    @Environment(Router.self) private var router
    @State private var checkout: CheckoutVisit?
    @State private var isOrdered = false

    var body: some View {
        Group {
            if let cart = store.cart, !cart.lines.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("سلّة التسوّق").font(.rubik(28, relativeTo: .title)).foregroundStyle(Palette.ink).padding(.bottom, 12).accessibilityAddTraits(.isHeader)
                        ForEach(cart.lines) { CartRow(line: $0) }
                    }
                    .padding(16)
                }
                .refreshable { await store.restore() }
                .safeAreaInset(edge: .bottom, spacing: 0) { summary(cart) }
                .task(id: cart.checkoutURL) { ShopifyCheckout.preload(checkout: cart.checkoutURL) }
            } else {
                ScrollView {
                    EmptyMessage(symbol: "bag", title: "سلّتك فارغة", text: "أضف مبخرة أو عطرًا وسيظهر هنا.", buttonTitle: "ابدأ التسوق") { router.show(.shop) }
                        .padding(.top, 110)
                }
            }
        }
        .maisonBar()
        .sheet(item: $checkout, onDismiss: finish) { visit in
            ShopifyCheckout(checkout: visit.url)
                .appearance(.storefront(colors: CheckoutColors(progressIndicatorColor: UIColor(Palette.accent))))
                .onComplete { _ in isOrdered = true }
                .onDismiss { checkout = nil }
                .onFail { _ in
                    checkout = nil
                    store.message = "تعذر فتح صفحة الدفع. سلتك محفوظة، حاول مرة أخرى."
                }
                .ignoresSafeArea()
        }
    }

    private func summary(_ cart: Cart) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text("الإجمالي").foregroundStyle(Palette.muted)
                Spacer()
                Text(cart.subtotal.formatted).font(.rubik(20, .medium)).foregroundStyle(Palette.ink).accessibilityIdentifier("cart-total")
            }
            .font(.rubik(16))
            Text("يُحسب الشحن في صفحة الدفع.").font(.rubik(13, relativeTo: .caption)).foregroundStyle(Palette.muted).frame(maxWidth: .infinity, alignment: .leading)
            Button { checkout = CheckoutVisit(url: cart.checkoutURL) } label: { Text("إتمام الشراء") }
                .buttonStyle(PrimaryButtonStyle()).disabled(store.isWorking).accessibilityIdentifier("checkout")
        }
        .padding(16).background(Palette.page)
        .overlay(alignment: .top) { Rectangle().fill(Palette.rule).frame(height: 1) }
    }

    private func finish() {
        if isOrdered {
            isOrdered = false
            store.forget()
        } else {
            Task { await store.restore() }
        }
    }
}

private struct CheckoutVisit: Identifiable {
    let url: URL
    var id: URL { url }
}

private struct CartRow: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var store
    @Environment(Router.self) private var router
    let line: CartLine

    private var product: Product? { catalog.catalog.product(handle: line.productHandle) }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Button { if let product { router.open(.product(product.handle)) } } label: { picture.frame(width: 96, height: 96) }
                .buttonStyle(.plain).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(product?.arabicTitle ?? line.productTitle).font(.rubik(16)).foregroundStyle(Palette.ink)
                if let variant = line.displayVariant { Text(variant).font(.rubik(14)).foregroundStyle(Palette.muted) }
                ForEach(line.visibleAttributes, id: \.self) { attribute in
                    if attribute.key == "تصميم الحفر" {
                        Text("التصميم مرفق").font(.rubik(13, relativeTo: .footnote)).foregroundStyle(Palette.muted)
                    } else if attribute.key != "اسم ملف التصميم" {
                        Text(verbatim: "\(attribute.key): \(attribute.value)").font(.rubik(13, relativeTo: .footnote)).foregroundStyle(Palette.muted)
                    }
                }
                HStack {
                    stepper
                    Spacer(minLength: 8)
                    Text(line.total.formatted).font(.rubik(16, .medium)).foregroundStyle(Palette.ink)
                }
                .padding(.top, 6)
                Button("إزالة") { Task { await store.setQuantity(0, of: line) } }
                    .font(.rubik(14, relativeTo: .footnote)).underline().foregroundStyle(Palette.muted).frame(minHeight: 36)
                    .accessibilityLabel("إزالة \(line.productTitle)").accessibilityIdentifier("remove-line")
            }
        }
        .padding(.vertical, 18)
        .overlay(alignment: .top) { Rectangle().fill(Palette.rule).frame(height: 1) }
        .disabled(store.isWorking)
    }

    @ViewBuilder private var picture: some View {
        if let product {
            ProductPhoto(product: product, width: 96)
        } else {
            Palette.photo.overlay {
                if let url = line.imageURL { StoreImage(url: url, width: 96) } else { Image(.monogram).resizable().scaledToFit().foregroundStyle(Palette.muted).padding(22) }
            }
        }
    }

    private var stepper: some View {
        HStack(spacing: 0) {
            step("minus", "تقليل الكمية") { line.quantity - 1 }
            Text("\(line.quantity)").font(.rubik(15)).foregroundStyle(Palette.ink).frame(minWidth: 26).accessibilityLabel("الكمية \(line.quantity)")
            step("plus", "زيادة الكمية") { line.quantity + 1 }
        }
        .overlay { Rectangle().stroke(Palette.border, lineWidth: 1) }
    }

    private func step(_ symbol: String, _ label: String, quantity: @escaping () -> Int) -> some View {
        Button { Task { await store.setQuantity(quantity(), of: line) } } label: {
            Image(systemName: symbol).font(.system(size: 12)).foregroundStyle(Palette.ink).frame(width: 40, height: 40).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }
}
