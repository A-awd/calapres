import SwiftUI

/// Every product of the shop on one kind of shelf: choose the shelf, narrow it, add from it.
struct ShopView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(BurnerOrder.self) private var order
    @State private var isFiltering = false

    private var shelved: [Product] {
        switch router.shelf {
        case .perfumes: store.catalog.perfumes.filter { $0.kind == .perfume }
        case .burners: store.catalog.burners.sorted { place($0) < place($1) }
        case .hair: store.catalog.hair
        }
    }

    private func place(_ burner: Product) -> Int { burner.burnerColour.flatMap { BurnerColour.shown.firstIndex(of: $0) } ?? 9 }

    var body: some View {
        @Bindable var router = router
        let results = router.shelf == .perfumes ? router.filter.apply(to: shelved) : shelved
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SavedCatalogNotice().padding(.horizontal, Space.margin)
                if store.isEmpty, store.failure != nil, !store.isLoading {
                    ShopFailure().padding(.top, Space.margin)
                } else if store.isEmpty {
                    WaitingGrid()
                } else {
                    if router.shelf != .burners { tally(results.count) }
                    if results.isEmpty { nothing } else if router.shelf == .burners { burners(results) } else { ProductGrid(products: results) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .id(router.shelf)
        .background(Palette.page)
        .refreshable { await store.refresh(force: true) }
        .pageHeader("المتجر", below: {
            VStack(alignment: .leading, spacing: Space.near) {
                SearchField().padding(.horizontal, Space.margin)
                Segments(options: Shelf.allCases.map { ($0, $0.title, "shelf-\($0.rawValue)") }, selection: $router.shelf, isEven: false)
            }
        })
        .sheet(isPresented: $isFiltering) { FilterSheet(filter: $router.filter, draft: router.filter, products: shelved) }
        .sensoryFeedback(.selection, trigger: router.filter)
    }

    /// Each colour across the whole screen, in its own photograph.
    private func burners(_ products: [Product]) -> some View {
        ForEach(products) { product in
            Button { router.open(product, order) } label: {
                VStack(spacing: 0) {
                    if let colour = product.burnerColour { ShotPicture(colour.wide(268)).aspectRatio(402 / 268, contentMode: .fit) }
                    HStack(spacing: Space.close) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(product.shelfName).type(.label)
                            Text(product.isAvailable ? "مع الحفر أو بدونه" : "نفد الآن").type(.support, Palette.quiet)
                        }
                        Spacer(minLength: 0)
                        Text(verbatim: product.priceLine ?? "").type(.item)
                    }
                    .multilineTextAlignment(.leading).padding(.horizontal, Space.margin).padding(.top, Space.close).padding(.bottom, Space.margin)
                }
            }
            .buttonStyle(PressableStyle()).accessibilityElement(children: .combine).accessibilityIdentifier("product-\(product.handle)")
        }
    }

    /// How many there are, what narrowed them, and the way to narrow them more.
    private func tally(_ count: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(Count.perfumes(count)).type(.body, Palette.quiet).accessibilityIdentifier("result-count")
                Spacer()
                if router.shelf == .perfumes {
                    Button { isFiltering = true } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "slider.horizontal.3").font(.system(size: 16, weight: .medium))
                            Text("تصفية").font(TextRole.item.font)
                        }
                        .foregroundStyle(Palette.ink).frame(minWidth: Size.touch, minHeight: Size.touch).contentShape(.rect)
                    }
                    .buttonStyle(PressableStyle()).accessibilityIdentifier("filter")
                }
            }
            .frame(minHeight: 48)
            if router.shelf == .perfumes, !router.filter.isDefault {
                FlowLayout {
                    if let family = router.filter.family { drop(family.title) { $0.family = nil } }
                    if let house = router.filter.house { drop(house) { $0.house = nil } }
                    if router.filter.sort != .featured { drop(router.filter.sort.title) { $0.sort = .featured } }
                }
                .padding(.bottom, Space.near)
            }
        }
        .padding(.horizontal, Space.margin)
    }

    private func drop(_ title: String, _ change: @escaping (inout PerfumeFilter) -> Void) -> some View {
        Button { withAnimation(Motion.choose) { change(&router.filter) } } label: { Chip(title: title, symbol: "xmark") }
            .buttonStyle(PressableStyle()).accessibilityLabel("أزل \(title)")
    }

    /// Nothing matches every choice: each one can go, and what would then remain is said first.
    private var nothing: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            Text("لا يوجد عطر يجمع بينها").type(.heading).accessibilityAddTraits(.isHeader)
            Text("أزل أحد الاختيارات لترى ما يبقى.").type(.support, Palette.quiet).padding(.bottom, Space.inner)
            VStack(spacing: 0) {
                if let house = router.filter.house { without(house) { $0.house = nil } }
                if let family = router.filter.family { without(family.title) { $0.family = nil } }
                Rule()
            }
            Button("كل العطور") { router.filter = PerfumeFilter() }.buttonStyle(.main(.outline)).padding(.top, Space.margin)
        }
        .padding(.horizontal, Space.margin).padding(.top, Space.close)
    }

    private func without(_ title: String, _ change: (inout PerfumeFilter) -> Void) -> some View {
        var other = router.filter
        change(&other)
        let left = other.apply(to: shelved).count
        return VStack(spacing: 0) {
            Rule()
            Button { withAnimation(Motion.choose) { router.filter = other } } label: {
                HStack(spacing: Space.close) {
                    Text("أزل \(title)").type(.item)
                    Spacer(minLength: 0)
                    Text(left == 0 ? "لا يبقى شيء" : "يبقى \(Count.perfumes(left))").type(.support, Palette.quiet)
                    Image(systemName: "chevron.forward").font(.system(size: 13, weight: .medium)).foregroundStyle(Palette.quiet)
                }
                .frame(minHeight: 64)
            }
            .buttonStyle(PressableStyle())
        }
    }
}

private struct FilterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var filter: PerfumeFilter
    @State var draft: PerfumeFilter
    let products: [Product]
    @State private var height: CGFloat = 640

    var body: some View {
        let count = draft.apply(to: products).count
        FittedPage { height = $0 } content: {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("صفِّ العطور").type(.heading).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: Space.close)
                    if !draft.isDefault { LinkButton("ابدأ من جديد") { draft = PerfumeFilter() } }
                }
                .frame(minHeight: Size.touch).padding(.top, Space.margin)
                group("العائلة العطرية") {
                    ForEach(ScentFamily.allCases) { family in choice(family.title, \.family, family) }
                }
                group("الدار") {
                    ForEach(products.houses, id: \.self) { house in choice(house, \.house, house) }
                }
                group("الترتيب") {
                    ForEach(PerfumeSort.allCases) { sort in
                        Button { draft.sort = sort } label: { Chip(title: sort.title, isOn: draft.sort == sort) }
                            .buttonStyle(PressableStyle()).accessibilityAddTraits(draft.sort == sort ? .isSelected : [])
                    }
                }
            }
            .padding(.bottom, Space.group)
        } footer: {
            Button("اعرض \(Count.perfumesToShow(count))") {
                withAnimation(Motion.choose) { filter = draft }
                dismiss()
            }
            .buttonStyle(.main).disabled(count == 0).accessibilityIdentifier("show-results")
        }
        .presentationDetents([.height(height)]).presentationDragIndicator(.visible)
        .presentationBackground(Palette.page)
        .sensoryFeedback(.selection, trigger: draft)
    }

    private func group(_ title: String, @ViewBuilder _ chips: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.near) {
            Text(title).type(.item)
            FlowLayout { chips() }
        }
        .padding(.top, Space.margin)
    }

    /// A choice that would leave nothing to show is not offered.
    private func choice<Value: Equatable>(_ title: String, _ path: WritableKeyPath<PerfumeFilter, Value?>, _ value: Value) -> some View {
        let isOn = draft[keyPath: path] == value
        var other = draft
        other[keyPath: path] = value
        let isOff = !isOn && other.apply(to: products).isEmpty
        return Button { draft[keyPath: path] = isOn ? nil : value } label: { Chip(title: title, isOn: isOn, isOff: isOff) }
            .buttonStyle(PressableStyle()).disabled(isOff).accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

extension [Product] {
    var houses: [String] { Set(map(\.vendor)).sorted() }
}
