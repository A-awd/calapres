import SwiftUI

struct FavoritesView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(FavoritesStore.self) private var favorites
    @Environment(Router.self) private var router

    var body: some View {
        let products = favorites.products(in: store.catalog)
        ScrollView {
            if !products.isEmpty {
                ProductGrid(products: products).padding(.horizontal, Space.margin).padding(.top, Space.near).padding(.bottom, Space.group)
            } else if store.isEmpty, !favorites.handles.isEmpty {
                if store.failure != nil, !store.isLoading { ShopFailure().padding(.top, Space.block) } else { WaitingGrid(count: 4).padding(.horizontal, Space.margin) }
            } else {
                EmptyPage(symbol: "heart", title: "لم تحفظ شيئًا بعد", text: "المس القلب على أي منتج لتجده هنا.", button: "تصفّح المتجر") { router.shop(.perfumes) }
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
