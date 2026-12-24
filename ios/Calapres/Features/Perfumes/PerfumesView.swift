import SwiftUI

/// The second tab: one scene whose ingredients can be touched, and the perfumes that hold them.
struct PerfumesView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(Router.self) private var router
    @State private var note = ScentNote.all[0]

    var body: some View {
        GeometryReader { space in
            ScrollView {
                if store.isEmpty, store.failure != nil, !store.isLoading {
                    ShopFailure().padding(.top, max(0, space.size.height * 0.22))
                } else {
                    VStack(spacing: -Radius.sheet * 2) {
                        ScentScene(note: $note)
                        found.padding(.bottom, Space.margin).frame(maxWidth: .infinity, minHeight: 320, alignment: .top)
                            .background(Palette.page, in: UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet))
                    }
                }
            }
        }
        .background(Palette.page)
        .refreshable { await store.refresh(force: true) }
        .navigationTitle("العطور")
        .searchButton()
    }

    private var found: some View {
        let perfumes = store.catalog.perfumes.filter(note.isIn)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.close) {
                Text(verbatim: "فيها \(note.bare)").type(.heading).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                LinkButton("كل العطور") { router.open(.perfumes(PerfumeFilter())) }.accessibilityIdentifier("all-perfumes")
            }
            SavedCatalogNotice()
            if store.isEmpty { WaitingRows() } else { PerfumeRows(products: perfumes).id(note) }
        }
        .padding(.horizontal, Space.margin).padding(.top, Space.margin)
    }
}

/// The studio picture of Lune Féline. Every tag names an ingredient the perfume's own page lists.
private struct ScentScene: View {
    @Binding var note: ScentNote

    /// Places drawn for a picture 402 points wide: from the left, or from the right, and the middle of the tag from the top.
    private static let tags: [(title: String, left: CGFloat?, right: CGFloat?, y: CGFloat, ringLast: Bool)] = [
        ("القرفة", 112, nil, 46, false), ("الفلفل الوردي", nil, 16, 250, false), ("الهيل", nil, 16, 388, true), ("الفانيليا", 16, nil, 350, false),
    ]

    var body: some View {
        Color.clear.aspectRatio(402 / 503, contentMode: .fit)
            .overlay { Photo(resource: .sceneLuneFeline).accessibilityLabel("لون فيلين بين القرفة والهيل والفانيليا والفلفل الوردي") }
            .clipped()
            .overlay {
                GeometryReader { space in
                    let scale = space.size.width / 402
                    ForEach(Self.tags, id: \.title) { tag in
                        if let found = ScentNote.all.first(where: { $0.title == tag.title }) {
                            Button { withAnimation(Motion.choose) { note = found } } label: { PhotoTag(title: tag.title, isOn: note == found, ringLast: tag.ringLast) }
                                .buttonStyle(PressableStyle())
                                .environment(\.layoutDirection, .rightToLeft)
                                .accessibilityAddTraits(note == found ? .isSelected : [])
                                .accessibilityIdentifier("note-\(found.picture)")
                                .padding(.leading, (tag.left ?? 0) * scale).padding(.trailing, (tag.right ?? 0) * scale)
                                .frame(maxWidth: .infinity, alignment: tag.left == nil ? .trailing : .leading)
                                .offset(y: tag.y * scale - Size.touch / 2)
                        }
                    }
                }
                .environment(\.layoutDirection, .leftToRight)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            }
            .sensoryFeedback(.selection, trigger: note)
    }
}

/// Said over a list that is only what the phone kept.
struct SavedCatalogNotice: View {
    @Environment(CatalogStore.self) private var store

    var body: some View {
        if let failure = store.failure, !store.isEmpty {
            Message(symbol: failure == .offline ? "wifi.slash" : "exclamationmark.circle", title: failure == .offline ? "لا يوجد اتصال" : "المتجر لا يستجيب الآن",
                    text: "نعرض آخر ما حُفظ على جوالك.", link: store.isLoading ? nil : "أعد المحاولة") { Task { await store.refresh(force: true) } }
                .padding(.vertical, Space.near)
        }
    }
}

/// Nothing kept on the phone yet, and nothing can be fetched.
struct ShopFailure: View {
    @Environment(CatalogStore.self) private var store

    var body: some View {
        if store.failure == .offline {
            Notice(symbol: "wifi.slash", title: "العطور تحتاج اتصالًا أول مرة", text: "بعد أول تحميل نحفظها على جوالك، فتفتح معك بلا إنترنت.", button: "أعد المحاولة", action: retry)
        } else {
            Notice(title: "المتجر لا يستجيب الآن", text: "العطل عندنا غالبًا. حاول بعد قليل، وسلتك محفوظة.", button: "أعد المحاولة", asksPerson: true, action: retry)
        }
    }

    private func retry() { Task { await store.refresh(force: true) } }
}

extension View {
    func searchButton() -> some View { modifier(SearchButton()) }
}

private struct SearchButton: ViewModifier {
    @Environment(Router.self) private var router

    func body(content: Content) -> some View {
        content.toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("البحث", systemImage: "magnifyingglass") { router.isSearching = true }.tint(Palette.ink).accessibilityIdentifier("search")
            }
        }
    }
}
