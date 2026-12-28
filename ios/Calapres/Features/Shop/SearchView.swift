import SwiftUI

struct SearchView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var isFocused: Bool
    @State private var query = ""

    /// Searching for one of the shown notes means that note, not every word that resembles it.
    private var results: [Product] {
        if let colour = burnerWords { return colour }
        if let note = ScentNote.all.first(where: { $0.title == query }) { return store.catalog.perfumes.filter(note.isIn) }
        return CatalogSearch.results(for: query, in: store.catalog.perfumes)
    }

    /// «مبخرة» finds the burners; «مبخرة بيج» finds the beige one.
    private var burnerWords: [Product]? {
        let words = CatalogSearch.normalized(query).split(separator: " ")
        guard let first = words.first, first.count > 2, ["مبخره", "مباخر", "المباخر", "المبخره"].contains(where: { $0.hasPrefix(first) }) else { return nil }
        return store.catalog.burners.filter { burner in
            words.dropFirst().allSatisfy { CatalogSearch.normalized("\(burner.title) \(burner.burnerColour?.title ?? "")").contains($0) }
        }
    }

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.searchPath) {
            page.toolbar(.hidden, for: .navigationBar).opensProducts()
        }
    }

    private var page: some View {
        VStack(spacing: 0) {
            field
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if store.isEmpty {
                        if store.failure != nil, !store.isLoading { ShopFailure() } else { WaitingGrid().padding(.top, Space.close) }
                    } else if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        suggestions
                    } else if results.isEmpty {
                        nothing
                    } else {
                        Text(burnerWords == nil ? Count.perfumes(results.count) : Count.burners(results.count)).type(.body, Palette.quiet)
                            .padding(.horizontal, Space.margin).padding(.vertical, Space.close)
                        ProductGrid(products: results)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(Palette.page)
        .onAppear { if query.isEmpty { isFocused = true } }
    }

    private var field: some View {
        HStack(spacing: Space.close) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").font(.system(size: 18)).foregroundStyle(Palette.ink).accessibilityHidden(true)
                TextField("", text: $query, prompt: Text("عطر أو مبخرة أو نفحة").foregroundStyle(Palette.quiet))
                    .font(TextRole.body.font).foregroundStyle(Palette.ink).arabicEntry().focused($isFocused).submitLabel(.search).autocorrectionDisabled()
                    .accessibilityLabel("ابحث في المتجر").accessibilityIdentifier("search-field")
                if !query.isEmpty {
                    Button { query = ""; isFocused = true } label: {
                        Image(systemName: "xmark").font(.system(size: 14, weight: .medium)).foregroundStyle(Palette.quiet).frame(width: Size.touch, height: Size.touch).contentShape(.rect)
                    }
                    .accessibilityLabel("مسح البحث").padding(.trailing, -Space.close)
                }
            }
            .padding(.horizontal, 14).frame(minHeight: Size.main).overlay { Rectangle().strokeBorder(Palette.ink, lineWidth: 1) }
            Button { router.isSearching = false } label: { Text("إلغاء").type(.item).frame(minWidth: Size.touch, minHeight: Size.touch) }.buttonStyle(PressableStyle())
        }
        .padding(.horizontal, Space.margin).padding(.vertical, Space.tight).dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("ابحث بالنفحة").type(.heading).accessibilityAddTraits(.isHeader).padding(.bottom, Space.close)
            notes
            Text("أو بالدار").type(.heading).accessibilityAddTraits(.isHeader).padding(.top, 28)
            LazyVGrid(columns: columns(2, spacing: Space.margin), spacing: 0) {
                ForEach(store.catalog.perfumes.houses, id: \.self) { house in
                    Button { choose(house) } label: {
                        VStack(spacing: 0) {
                            Text(verbatim: house.replacingOccurrences(of: "'", with: "’")).font(.custom("BodoniModa-Regular", size: 19, relativeTo: .headline))
                                .foregroundStyle(Palette.ink).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                            Rule()
                        }
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
        .padding(.horizontal, Space.margin).padding(.vertical, Space.margin)
    }

    private func columns(_ count: Int, spacing: CGFloat) -> [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: spacing, alignment: .top), count: typeSize.isAccessibilitySize ? max(1, count - 1) : count)
    }

    private var notes: some View {
        LazyVGrid(columns: columns(3, spacing: Space.near), spacing: 14) {
            ForEach(ScentNote.all.filter { note in store.catalog.perfumes.contains(where: note.isIn) }) { note in
                Button { choose(note.title) } label: { NotePicture(note: note) }.buttonStyle(PressableStyle())
            }
        }
    }

    private var nothing: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            Text(verbatim: "لا نتائج لكلمة «\(query)»").type(.heading).accessibilityAddTraits(.isHeader)
            Text("جرّب اسمًا أقصر، أو ابدأ بنفحة تحبها.").type(.body, Palette.quiet)
            notes.padding(.top, Space.inner)
        }
        .padding(.horizontal, Space.margin).padding(.vertical, Space.margin)
    }

    private func choose(_ words: String) {
        query = words
        isFocused = false
    }
}

/// Something you can smell, and its name.
struct NotePicture: View {
    let note: ScentNote

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Color.clear.frame(height: 112).overlay { Image(note.picture).resizable().scaledToFill() }.clipped().accessibilityHidden(true)
            Text(note.title).type(.supportStrong).multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
    }
}
