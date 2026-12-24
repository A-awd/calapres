import SwiftUI

struct ShopView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                VStack(spacing: 0) {
                    row("المباخر", id: "burners") { router.open(.burners) }
                    row("العطور", id: "perfumes") { router.open(.perfumes(PerfumeFilter())) }
                    row("عطور الشعر والجسم", id: "hair") { router.open(.hair) }
                    row("كل المنتجات", id: "everything") { router.open(.everything) }
                }
                CatalogGate {
                    VStack(alignment: .leading, spacing: 4) {
                        SectionHeading(title: "البراندات")
                        ForEach(houses, id: \.self) { house in
                            row(house, id: house) { router.open(.perfumes(PerfumeFilter(house: house))) }
                        }
                    }
                }
            }
            .padding(.horizontal, 18).padding(.vertical, 12)
        }
        .maisonBar()
    }

    private var houses: [String] { Set(store.catalog.perfumes.map(\.vendor)).sorted() }

    private func row(_ title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).font(.rubik(18))
                Spacer()
                Image(systemName: "chevron.forward").font(.system(size: 13, weight: .light)).foregroundStyle(Palette.muted)
            }
            .foregroundStyle(Palette.ink).frame(minHeight: 58)
            .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier("shop-\(id)")
    }
}

struct ProductListView: View {
    @Environment(CatalogStore.self) private var store
    let title: String
    let products: [Product]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(title).font(.rubik(28, relativeTo: .title)).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                CatalogGate { ProductGrid(products: products) }
            }
            .padding(14)
        }
        .refreshable { await store.refresh(force: true) }
        .maisonBar()
    }
}

struct PerfumesView: View {
    @Environment(CatalogStore.self) private var store
    @State var filter: PerfumeFilter

    var body: some View {
        let results = filter.apply(to: store.catalog.perfumes)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("العطور").font(.rubik(28, relativeTo: .title)).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                CatalogGate {
                    HStack(spacing: 8) {
                        menu(filter.family?.title ?? "العائلة العطرية", isOn: filter.family != nil) {
                            Picker("العائلة العطرية", selection: $filter.family) {
                                Text("كل العائلات").tag(ScentFamily?.none)
                                ForEach(ScentFamily.allCases) { Text($0.title).tag(ScentFamily?.some($0)) }
                            }
                        }
                        menu(filter.house ?? "الدار", isOn: filter.house != nil) {
                            Picker("الدار", selection: $filter.house) {
                                Text("كل الدور").tag(String?.none)
                                ForEach(houses, id: \.self) { Text($0).tag(String?.some($0)) }
                            }
                        }
                        menu(filter.sort == .featured ? "الترتيب" : filter.sort.title, isOn: filter.sort != .featured) {
                            Picker("الترتيب", selection: $filter.sort) {
                                ForEach(PerfumeSort.allCases) { Text($0.title).tag($0) }
                            }
                        }
                    }
                    HStack {
                        Text("النتائج (\(results.count))").foregroundStyle(Palette.muted).accessibilityIdentifier("result-count")
                        Spacer()
                        if !filter.isDefault { Button("إعادة الضبط") { filter = PerfumeFilter() }.foregroundStyle(Palette.ink).underline() }
                    }
                    .font(.rubik(14, relativeTo: .footnote)).frame(minHeight: 32)
                    if results.isEmpty {
                        EmptyMessage(symbol: "drop", title: "لا توجد عطور بهذه الاختيارات", buttonTitle: "كل العطور") { filter = PerfumeFilter() }
                    } else {
                        ProductGrid(products: results)
                    }
                }
            }
            .padding(14)
        }
        .refreshable { await store.refresh(force: true) }
        .maisonBar()
    }

    private var houses: [String] { Set(store.catalog.perfumes.map(\.vendor)).sorted() }

    private func menu(_ title: String, isOn: Bool, @ViewBuilder content: () -> some View) -> some View {
        Menu(content: content) {
            HStack(spacing: 4) {
                Text(title).lineLimit(1).minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                Image(systemName: "chevron.down").font(.system(size: 10))
            }
            .font(.rubik(13, isOn ? .medium : .regular, relativeTo: .footnote)).foregroundStyle(Palette.ink)
            .padding(.horizontal, 10).frame(maxWidth: .infinity, minHeight: 44)
            .overlay { Rectangle().stroke(isOn ? Palette.accent : Palette.border, lineWidth: 1) }
        }
    }
}

struct FavoritesView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(FavoritesStore.self) private var favorites
    @Environment(Router.self) private var router

    var body: some View {
        let products = favorites.handles.compactMap(store.catalog.product(handle:))
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("المفضلة").font(.rubik(28, relativeTo: .title)).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
                CatalogGate {
                    if products.isEmpty {
                        EmptyMessage(symbol: "heart", title: "لا توجد منتجات محفوظة", text: "اضغط على القلب لحفظ ما يعجبك هنا.", buttonTitle: "تصفح العطور") {
                            router.show(.shop)
                            router.open(.perfumes(PerfumeFilter()))
                        }
                        .padding(.top, 60)
                    } else {
                        ProductGrid(products: products)
                    }
                }
            }
            .padding(14)
        }
        .maisonBar()
    }
}

struct SearchView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isFocused: Bool
    @State private var query = ""

    var body: some View {
        let results = CatalogSearch.results(for: query, in: store.catalog.products)
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass").foregroundStyle(Palette.muted)
                TextField("ابحث عن عطر أو دار أو نفحة", text: $query)
                    .font(.rubik(17)).focused($isFocused).submitLabel(.search).autocorrectionDisabled()
                    .accessibilityIdentifier("search-field")
                Button("إلغاء") { dismiss() }.font(.rubik(15)).foregroundStyle(Palette.ink).frame(minHeight: 44)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
            ScrollView {
                CatalogGate {
                    if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        EmptyMessage(symbol: "sparkle.magnifyingglass", title: "عمّ تبحث؟", text: "مثال: ورد، عود، ديور، مبخرة").padding(.top, 60)
                    } else if results.isEmpty {
                        EmptyMessage(symbol: "magnifyingglass", title: "لا توجد نتائج", text: "جرّب اسمًا أقصر أو نفحة أخرى.").padding(.top, 60)
                    } else {
                        ProductGrid(products: results).padding(14)
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(Palette.page)
        .onAppear { isFocused = true }
    }
}
