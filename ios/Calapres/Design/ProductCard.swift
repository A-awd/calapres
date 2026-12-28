import SwiftUI

/// One product on a shelf: its picture, its house, its name, its sizes and its price. Touching it opens its page.
struct ProductCard: View {
    @Environment(BurnerOrder.self) private var order
    @Environment(Router.self) private var router
    let product: Product
    var showsHeart = true

    var body: some View {
        Button { router.open(product, order) } label: {
            VStack(alignment: .leading, spacing: 0) {
                ProductPicture(product: product).frame(height: 226).opacity(product.isAvailable ? 1 : 0.55)
                VStack(alignment: .leading, spacing: 0) {
                    Text(product.houseLatin).type(.latin).lineLimit(1).minimumScaleFactor(0.7)
                    Text(product.shelfName).type(.label).lineLimit(2)
                    Text(verbatim: line).type(.support, Palette.quiet)
                    Text(verbatim: product.priceLine ?? " ").type(.item, product.isAvailable ? Palette.ink : Palette.quiet).padding(.top, Space.tight)
                }
                .padding(.horizontal, Space.margin).padding(.vertical, Space.inner)
            }
            .multilineTextAlignment(.leading).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("product-\(product.handle)")
        .overlay(alignment: .topTrailing) { if showsHeart { HeartButton(product: product) } }
    }

    private var line: String {
        if !product.isAvailable { return "نفد الآن" }
        if product.kind == .burner { return "مع الحفر أو بدونه" }
        return product.variants.map(\.title).joined(separator: " أو ")
    }
}

extension Product {
    /// The house as it writes its own name; the shop's own for a burner.
    var houseLatin: String { kind == .burner ? "Calapres" : vendor.replacingOccurrences(of: "'", with: "’") }

    var shelfName: String { burnerColour.map { "مبخرة كالابريز، \($0.title)" } ?? editionTitle }

    /// «من 1,307.50 ر.س», with «من» only when there is more than one price.
    var priceLine: String? {
        guard let price = lowestPrice else { return nil }
        return (Set(variants.map(\.price)).count > 1 ? "من " : "") + price.formatted
    }
}

extension Router {
    func open(_ product: Product, _ order: BurnerOrder) {
        if let colour = product.burnerColour {
            order.colour = colour
            open(.burner)
        } else {
            open(.perfume(product))
        }
    }
}

struct HeartButton: View {
    @Environment(FavoritesStore.self) private var favorites
    let product: Product

    var body: some View {
        let isSaved = favorites.contains(product), isLight = product.kind == .burner
        Button { withAnimation(Motion.choose) { favorites.toggle(product) } } label: {
            Image(systemName: isSaved ? "heart.fill" : "heart").font(.system(size: 19)).foregroundStyle(isLight ? Palette.page : Palette.ink)
                .frame(width: Size.touch, height: Size.touch).contentShape(.rect)
        }
        .buttonStyle(PressableStyle()).sensoryFeedback(.selection, trigger: isSaved)
        .accessibilityLabel(isSaved ? "إزالة \(product.editionTitle) من المفضلة" : "حفظ \(product.editionTitle) في المفضلة")
    }
}

/// Two columns between rules; one when the customer reads at the largest sizes.
struct ProductGrid: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let products: [Product]
    var showsHearts = true

    var body: some View {
        RuledGrid(count: products.count, columns: typeSize.isAccessibilitySize ? 1 : 2) { ProductCard(product: products[$0], showsHeart: showsHearts) }
    }
}

/// Rows of equal cells, with a rule between every two.
private struct RuledGrid<Cell: View>: View {
    let count: Int
    let columns: Int
    @ViewBuilder let cell: (Int) -> Cell

    var body: some View {
        LazyVStack(spacing: 0) {
            Rule()
            ForEach(Array(stride(from: 0, to: count, by: columns)), id: \.self) { start in
                HStack(alignment: .top, spacing: 0) {
                    ForEach(start..<start + columns, id: \.self) { index in
                        if index > start { Rectangle().fill(Palette.rule).frame(width: 1) }
                        Group { if index < count { cell(index) } else { Color.clear } }.frame(maxWidth: .infinity)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                Rule()
            }
        }
    }
}

/// The same shelves while the products are on their way.
struct WaitingGrid: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    var count = 6

    var body: some View {
        RuledGrid(count: count, columns: typeSize.isAccessibilitySize ? 1 : 2) { _ in
            VStack(alignment: .leading, spacing: Space.close) {
                Palette.field.frame(width: 84, height: 170).frame(maxWidth: .infinity).frame(height: 214)
                Ghost(width: 64, height: 12)
                Ghost(width: 120, height: 16)
                Ghost(width: 84, height: 16)
            }
            .padding(.horizontal, Space.margin).padding(.bottom, Space.margin)
        }
        .accessibilityElement().accessibilityLabel("جارٍ تحميل المنتجات")
    }
}
