import SwiftUI

struct FavoritesView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(FavoritesStore.self) private var favorites
    @Environment(Router.self) private var router

    var body: some View {
        let products = favorites.products(in: store.catalog)
        ScrollView {
            if !products.isEmpty {
                PerfumeRows(products: products, showsHeart: true).padding(.horizontal, Space.margin)
            } else if store.isEmpty, !favorites.handles.isEmpty {
                if store.failure != nil, !store.isLoading { ShopFailure().padding(.top, 120) } else { WaitingRows().padding(.horizontal, Space.margin) }
            } else {
                empty
            }
        }
        .background(Palette.page)
        .navigationTitle("المفضلة").navigationBarTitleDisplayMode(.inline)
    }

    private var empty: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear.aspectRatio(402 / 372, contentMode: .fit)
                .overlay { Photo(resource: .sceneGrisDior) }.clipped().accessibilityHidden(true)
                .overlay(alignment: .bottomLeading) { RoundIcon(symbol: "heart.fill", look: .done).padding(Space.margin).accessibilityHidden(true) }
            VStack(alignment: .leading, spacing: Space.tight) {
                Text("لم تحفظ شيئًا بعد").type(.heading).accessibilityAddTraits(.isHeader)
                Text("المس القلب في صفحة أي عطر لتجده هنا.").type(.support, Palette.quiet)
                Button("تصفح العطور") { router.open(.perfumes(PerfumeFilter()), in: .perfumes) }.buttonStyle(.main).padding(.top, Space.inner)
            }
            .padding(.horizontal, Space.margin).padding(.vertical, Space.group)
        }
        .padding(.top, Space.close)
    }
}

extension FavoritesStore {
    /// Only what the store still sells, the latest first.
    func products(in catalog: Catalog) -> [Product] { handles.compactMap { catalog.product(handle: $0) } }
}
