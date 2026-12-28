import SwiftUI

struct FavoritesView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(FavoritesStore.self) private var favorites
    @Environment(Router.self) private var router

    var body: some View {
        let products = favorites.products(in: store.catalog)
        ScrollView {
            if !products.isEmpty {
                ProductGrid(products: products)
            } else if store.isEmpty, !favorites.handles.isEmpty {
                if store.failure != nil, !store.isLoading { ShopFailure() } else { WaitingGrid(count: 4) }
            } else {
                VStack(alignment: .leading, spacing: Space.margin) {
                    Text("لم تحفظ شيئًا بعد. المس القلب على أي منتج لتجده هنا.").type(.body, Palette.quiet)
                    Button("تصفّح المتجر") { router.shop(.perfumes) }.buttonStyle(.main)
                    if !store.isEmpty { Text("ابدأ من هنا").type(.heading).accessibilityAddTraits(.isHeader).padding(.top, Space.margin) }
                }
                .padding(.horizontal, Space.margin).frame(maxWidth: .infinity, alignment: .leading)
                if !store.isEmpty {
                    ProductGrid(products: Array(store.catalog.perfumes.filter { $0.isAvailable && $0.kind == .perfume }.prefix(4))).padding(.top, Space.close)
                }
            }
        }
        .background(Palette.page)
        .pageHeader("المفضلة")
    }
}

extension FavoritesStore {
    /// Only what the store still sells, the latest first.
    func products(in catalog: Catalog) -> [Product] { handles.compactMap { catalog.product(handle: $0) } }
}
