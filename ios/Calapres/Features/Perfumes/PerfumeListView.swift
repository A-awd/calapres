import SwiftUI

/// Every perfume, narrowed by family with one touch or by anything else in the filter sheet.
struct PerfumeListView: View {
    @Environment(CatalogStore.self) private var store
    @State var filter: PerfumeFilter
    @State private var isFiltering = false

    var body: some View {
        let results = filter.apply(to: store.catalog.perfumes)
        ScrollView {
            if store.isEmpty, store.failure != nil, !store.isLoading {
                ShopFailure().padding(.top, 120)
            } else {
                VStack(alignment: .leading, spacing: Space.close) {
                    SavedCatalogNotice().padding(.horizontal, Space.margin)
                    strip
                    Group {
                        if store.isEmpty {
                            WaitingRows()
                        } else if results.isEmpty {
                            nothing
                        } else {
                            HStack {
                                Text(Count.perfumes(results.count)).accessibilityIdentifier("result-count")
                                Spacer()
                                Text(filter.sort.title)
                            }
                            .type(.support, Palette.quiet)
                            PerfumeRows(products: results)
                        }
                    }
                    .padding(.horizontal, Space.margin)
                }
                .padding(.vertical, Space.near)
            }
        }
        .background(Palette.page)
        .refreshable { await store.refresh(force: true) }
        .navigationTitle("كل العطور")
        .searchButton()
        .sheet(isPresented: $isFiltering) { FilterSheet(filter: $filter, draft: filter) }
    }

    private var strip: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.near) {
                Button { isFiltering = true } label: { RoundIcon(symbol: "slider.horizontal.3") }
                    .buttonStyle(PressableStyle()).accessibilityLabel("صفِّ العطور").accessibilityIdentifier("filter")
                if let house = filter.house { drop(house) { filter.house = nil } }
                if let kind = filter.kind { drop(kind.filterTitle) { filter.kind = nil } }
                family(nil, "الكل")
                ForEach(ScentFamily.allCases) { family($0, $0.title) }
            }
            .padding(.horizontal, Space.margin)
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: filter)
    }

    private func family(_ family: ScentFamily?, _ title: String) -> some View {
        let isOn = filter.family == family
        return Button { withAnimation(Motion.choose) { filter.family = family } } label: { Chip(title: title, isOn: isOn) }
            .buttonStyle(PressableStyle()).accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func drop(_ title: String, action: @escaping () -> Void) -> some View {
        Button { withAnimation(Motion.choose, action) } label: { Chip(title: title, isOn: true, symbol: "xmark") }
            .buttonStyle(PressableStyle()).accessibilityLabel("أزل \(title)")
    }

    /// Nothing matches every choice: each one can go, and what would then remain is said first.
    private var nothing: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            Text("لا يوجد عطر يجمع بينها").type(.heading).accessibilityAddTraits(.isHeader)
            Text("أزل أحد الاختيارات لترى ما يبقى.").type(.support, Palette.quiet).padding(.bottom, Space.inner)
            VStack(spacing: 0) {
                if let house = filter.house { without(house) { $0.house = nil } }
                if let family = filter.family { without(family.title) { $0.family = nil } }
                if let kind = filter.kind { without(kind.filterTitle) { $0.kind = nil } }
                Rule()
            }
            Button("كل العطور") { filter = PerfumeFilter() }.buttonStyle(.main(.soft)).padding(.top, Space.margin)
        }
        .padding(.top, Space.section)
    }

    private func without(_ title: String, _ change: (inout PerfumeFilter) -> Void) -> some View {
        var other = filter
        change(&other)
        let left = other.apply(to: store.catalog.perfumes).count
        return VStack(spacing: 0) {
            Rule()
            Button { withAnimation(Motion.choose) { filter = other } } label: {
                HStack(spacing: Space.close) {
                    Text("أزل \(title)").type(.label)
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

extension ProductKind {
    var filterTitle: String { self == .hair ? "عطور الشعر والجسم" : "عطور" }
}

private struct FilterSheet: View {
    @Environment(CatalogStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Binding var filter: PerfumeFilter
    @State var draft: PerfumeFilter
    @State private var height: CGFloat = 640

    var body: some View {
        let perfumes = store.catalog.perfumes
        let count = draft.apply(to: perfumes).count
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
                    ForEach(perfumes.houses, id: \.self) { house in choice(house, \.house, house) }
                }
                group("النوع") {
                    ForEach([ProductKind.perfume, .hair], id: \.self) { kind in choice(kind.filterTitle, \.kind, kind) }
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
        .presentationCornerRadius(Radius.sheet).presentationBackground(Palette.page)
        .sensoryFeedback(.selection, trigger: draft)
    }

    private func group(_ title: String, @ViewBuilder _ chips: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Space.near) {
            Text(title).type(.support, Palette.quiet)
            FlowLayout(content: chips)
        }
        .padding(.top, Space.margin)
    }

    /// A choice that would leave nothing to show is not offered.
    private func choice<Value: Equatable>(_ title: String, _ path: WritableKeyPath<PerfumeFilter, Value?>, _ value: Value) -> some View {
        let isOn = draft[keyPath: path] == value
        var other = draft
        other[keyPath: path] = value
        let isOff = !isOn && other.apply(to: store.catalog.perfumes).isEmpty
        return Button { draft[keyPath: path] = isOn ? nil : value } label: { Chip(title: title, isOn: isOn, isOff: isOff) }
            .buttonStyle(PressableStyle()).disabled(isOff).accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

extension [Product] {
    var houses: [String] { Set(map(\.vendor)).sorted() }
}
