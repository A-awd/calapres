import SwiftUI

struct SearchView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(Router.self) private var router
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
                Group {
                    if store.isEmpty {
                        if store.failure != nil, !store.isLoading { ShopFailure().padding(.horizontal, -Space.margin) } else { WaitingGrid() }
                    } else if query.trimmingCharacters(in: .whitespaces).isEmpty {
                        suggestions
                    } else if results.isEmpty {
                        nothing
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(burnerWords == nil ? Count.perfumes(results.count) : Count.burners(results.count)).type(.support, Palette.quiet).padding(.bottom, Space.near)
                            ProductGrid(products: results)
                        }
                    }
                }
                .padding(.horizontal, Space.margin).padding(.vertical, Space.margin)
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(Palette.page)
        .onAppear { if query.isEmpty { isFocused = true } }
    }

    private var field: some View {
        HStack(spacing: Space.close) {
            HStack(spacing: Space.near) {
                Image(systemName: "magnifyingglass").foregroundStyle(Palette.quiet).accessibilityHidden(true)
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
            .padding(.horizontal, Space.close).frame(minHeight: Size.touch).background(Palette.field, in: .rect(cornerRadius: Radius.tile))
            LinkButton("إلغاء") { router.isSearching = false }
        }
        .padding(.horizontal, Space.margin).padding(.vertical, Space.tight)
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: Space.close) {
            Text("ابحث بالنفحة").type(.heading).accessibilityAddTraits(.isHeader)
            notes
            Text("أو بالدار").type(.heading).accessibilityAddTraits(.isHeader).padding(.top, Space.close)
            FlowLayout {
                ForEach(store.catalog.perfumes.houses, id: \.self) { house in
                    Button { choose(house) } label: { Chip(title: house) }.buttonStyle(PressableStyle())
                }
            }
        }
    }

    private var notes: some View {
        FlowLayout {
            ForEach(ScentNote.all.filter { note in store.catalog.perfumes.contains(where: note.isIn) }) { note in
                Button { choose(note.title) } label: {
                    HStack(spacing: Space.near) {
                        Image(note.picture).resizable().frame(width: 28, height: 28).clipShape(.circle)
                        Text(note.title).type(.support)
                    }
                    .padding(.leading, Space.near).padding(.trailing, Space.close).frame(minHeight: Size.touch).background(Palette.field, in: .capsule)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }

    private var nothing: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            Text(verbatim: "لا نتائج لكلمة «\(query)»").type(.heading).accessibilityAddTraits(.isHeader)
            Text("جرّب اسمًا أقصر، أو ابدأ بنفحة تحبها.").type(.support, Palette.quiet)
            notes.padding(.top, Space.close)
        }
    }

    private func choose(_ words: String) {
        query = words
        isFocused = false
    }
}
