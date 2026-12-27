import SwiftUI

/// One product on a shelf. Every product, everywhere, is shown with this card.
struct ProductCard: View {
    @Environment(CartStore.self) private var cart
    @Environment(BurnerOrder.self) private var order
    @Environment(Router.self) private var router
    let product: Product
    @State private var isAdding = false
    @State private var isAdded = false
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: open) {
                VStack(alignment: .leading, spacing: 0) {
                    ProductPicture(product: product).frame(height: 184).opacity(product.isAvailable ? 1 : 0.55)
                    Text(name).type(.item).lineLimit(2).padding(.top, Space.near)
                    Text(verbatim: line).type(.note, problem == nil ? Palette.quiet : Palette.error).lineLimit(2)
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(PressableStyle())
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("product-\(product.handle)")
            Spacer(minLength: 0)
            HStack(spacing: Space.tight) {
                if let price = product.lowestPrice {
                    Text(verbatim: (product.variants.count > 1 ? "من " : "") + price.formatted).type(.item, product.isAvailable ? Palette.ink : Palette.quiet)
                        .lineLimit(1).minimumScaleFactor(0.75)
                }
                Spacer(minLength: 0)
                action
            }
            .frame(minHeight: Size.touch)
        }
        .overlay(alignment: .topTrailing) { HeartButton(product: product) }
        .animation(Motion.choose, value: isAdded)
        .sensoryFeedback(.success, trigger: isAdded) { _, now in now }
        .task(id: isAdded) {
            guard isAdded else { return }
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { isAdded = false }
        }
    }

    private var name: String { product.burnerColour.map { "مبخرة كالابريز، \($0.title)" } ?? product.editionTitle }

    private var line: String {
        if let problem { return problem }
        if isAdded { return "أُضيف إلى السلة" }
        if !product.isAvailable { return "نفد الآن" }
        if product.kind == .burner { return "مع الحفر أو بدونه" }
        let sizes = product.variants.count
        return "\(product.houseTitle)، \(sizes == 1 ? product.variants[0].title : sizes == 2 ? "حجمان" : "\(sizes) أحجام")"
    }

    private func open() {
        if let colour = product.burnerColour {
            order.colour = colour
            router.open(.burner)
        } else {
            router.open(.perfume(product))
        }
    }

    @ViewBuilder private var action: some View {
        if !product.isAvailable {
            EmptyView()
        } else if product.kind == .burner {
            Button(action: open) { face("chevron.forward") }.buttonStyle(PressableStyle()).accessibilityLabel("خصّص \(name)")
        } else if product.variants.count > 1 {
            Menu {
                ForEach(product.variants) { variant in
                    Button { Task { await add(variant) } } label: { Text(verbatim: "\(variant.title)، \(variant.isAvailable ? variant.price.formatted : "نفد الآن")") }
                        .disabled(!variant.isAvailable)
                }
            } label: { face(isAdded ? "checkmark" : "chevron.down") }
                .disabled(isAdding || cart.isWorking).accessibilityLabel("اختر حجم \(name) وأضفه")
        } else if let variant = product.variants.first {
            Button { Task { await add(variant) } } label: { face(isAdded ? "checkmark" : "plus") }
                .buttonStyle(PressableStyle()).disabled(isAdding || cart.isWorking)
                .accessibilityLabel(isAdded ? "أُضيف \(name)" : "أضف \(name)، \(variant.title)، إلى السلة")
                .accessibilityIdentifier("add-\(variant.sku)")
        }
    }

    private func face(_ symbol: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: Radius.small).fill(Palette.action)
            if isAdding { ProgressView().tint(Palette.page) } else { Image(systemName: symbol).font(.system(size: 16, weight: .medium)).foregroundStyle(Palette.page) }
        }
        .frame(width: 44, height: 36).frame(height: Size.touch).contentShape(.rect)
    }

    private func add(_ variant: ProductVariant) async {
        isAdding = true
        problem = nil
        if await cart.add([CartLineDraft(variantID: variant.id)]) {
            isAdded = true
        } else {
            problem = switch cart.failure {
            case .soldOut: "نفد الآن"
            case .notEnough: "لا تتوفر كمية أكبر"
            case .offline: "لم يُضف، لا يوجد اتصال"
            default: "لم يُضف، حاول ثانية"
            }
            cart.clearFailure()
        }
        isAdding = false
    }
}

struct HeartButton: View {
    @Environment(FavoritesStore.self) private var favorites
    let product: Product

    var body: some View {
        let isSaved = favorites.contains(product)
        Button { withAnimation(Motion.choose) { favorites.toggle(product) } } label: {
            Image(systemName: isSaved ? "heart.fill" : "heart").font(.system(size: 18, weight: .medium)).foregroundStyle(isSaved ? Palette.action : Palette.ink)
                .frame(width: Size.touch, height: Size.touch).contentShape(.rect)
        }
        .buttonStyle(PressableStyle()).sensoryFeedback(.selection, trigger: isSaved)
        .accessibilityLabel(isSaved ? "إزالة \(product.editionTitle) من المفضلة" : "حفظ \(product.editionTitle) في المفضلة")
    }
}

/// Two equal columns; one when the customer reads at the largest sizes.
struct ProductGrid: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let products: [Product]

    var body: some View {
        LazyVGrid(columns: ProductGrid.columns(typeSize), alignment: .leading, spacing: 20) { ForEach(products) { ProductCard(product: $0) } }
    }

    static func columns(_ typeSize: DynamicTypeSize) -> [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: typeSize.isAccessibilitySize ? 1 : 2)
    }
}

/// The same shelves while the products are on their way.
struct WaitingGrid: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    var count = 6

    var body: some View {
        LazyVGrid(columns: ProductGrid.columns(typeSize), spacing: 20) {
            ForEach(0..<count, id: \.self) { _ in
                VStack(alignment: .leading, spacing: Space.close) {
                    RoundedRectangle(cornerRadius: Radius.tile).fill(Palette.field).frame(height: 184)
                    Ghost(width: 104, height: 16)
                    Ghost(width: 132, height: 12)
                    Ghost(width: 80, height: 16)
                }
            }
        }
        .accessibilityElement().accessibilityLabel("جارٍ تحميل المنتجات")
    }
}
