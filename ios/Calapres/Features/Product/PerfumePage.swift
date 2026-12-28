import SwiftUI

/// One perfume, laid out like the burner's page: pictures, name and price, choices, what to know before paying, and one button.
struct PerfumePage: View {
    @Environment(CatalogStore.self) private var store
    @Environment(CartStore.self) private var cart
    @Environment(FavoritesStore.self) private var favorites
    @Environment(Router.self) private var router
    let product: Product
    @State private var chosenID: String?
    @State private var isAdding = false
    @State private var addedID: String?
    @State private var shown: GalleryPicture?

    /// Prices may be refreshed while the page is open.
    private var current: Product { store.catalog.product(handle: product.handle) ?? product }
    private var variant: ProductVariant? {
        current.variants.first { $0.id == chosenID } ?? current.variants.first(where: \.isAvailable) ?? current.variants.first
    }

    var body: some View {
        let details = current.details, pictures = GalleryPicture.all(of: current)
        let picture = shown ?? pictures[0]
        PhotoPage(place: .page(.perfume(product)), isDark: false) { min($0.width * (pictures.count > 1 ? 462 : 430) / 402, $0.height * 0.7) } picture: {
            GalleryStage(picture: picture, bar: 104)
                .overlay(alignment: .top) {
                    if case .shot = picture { LinearGradient(colors: [Palette.page.opacity(0.75), Palette.page.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 130) }
                }
                .accessibilityElement().accessibilityLabel("صورة \(current.editionTitle)").accessibilityAddTraits(.isImage)
        } words: {
            GalleryRow(pictures: pictures, shown: $shown)
            VStack(alignment: .leading, spacing: 0) {
                Text(current.houseLatin).type(.latin)
                Text(current.editionTitle).type(.title).accessibilityAddTraits(.isHeader)
                Text(verbatim: summary(details)).type(.body, Palette.quiet)
                PriceLine(price: variant?.price, before: variant?.compareAtPrice).padding(.top, 10)
                if current.variants.count > 1 { sizes.padding(.top, Space.inner).padding(.bottom, Space.near) }
                FactRows(facts: Fact.perfume(isSourced: variant?.isSourcedAfterOrder ?? false)).padding(.top, Space.near)
            }
            .padding(.horizontal, Space.margin).padding(.top, Space.inner)
            scent(details)
            related
            SellerSection().padding(.top, 46).padding(.bottom, Space.section)
        } bar: { isGone in
            ProductBar(title: current.editionTitle, product: current, isGone: isGone)
        }
        .pinnedStep { step }
        .productPage()
        .onDisappear { cart.clearFailure() }
    }

    /// «الورد، البنفسج، طحلب البلوط، 100 مل»
    private func summary(_ details: ProductDescription) -> String {
        [details.note(named: "أبرز النفحات") ?? details.note(named: "الطابع العطري"), variant?.title].compactMap { $0 }.joined(separator: "، ")
    }

    private var sizes: some View {
        HStack(spacing: 10) {
            ForEach(current.variants) { option in
                let isOn = option.id == variant?.id
                Button { withAnimation(Motion.choose) { chosenID = option.id; addedID = nil } } label: {
                    VStack(spacing: 0) {
                        Text(option.title).font((isOn ? TextRole.item : .body).font).foregroundStyle(option.isAvailable ? Palette.ink : Palette.quiet)
                        Text(verbatim: option.isAvailable ? option.price.formatted : "نفد الآن").type(.note, Palette.quiet)
                    }
                    .padding(Space.near).frame(maxWidth: .infinity, minHeight: 60).picked(isOn)
                }
                .buttonStyle(PressableStyle()).disabled(!option.isAvailable).accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: chosenID)
    }

    @ViewBuilder private func scent(_ details: ProductDescription) -> some View {
        let notes = ScentNote.all.filter { $0.isIn(current) }
        if !details.paragraphs.isEmpty || !notes.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Text("رائحته").type(.heading).accessibilityAddTraits(.isHeader).padding(.bottom, Space.near)
                ForEach(details.paragraphs, id: \.self) { Text($0).type(.body).padding(.bottom, Space.near) }
                if !notes.isEmpty {
                    HStack(alignment: .top, spacing: Space.near) {
                        ForEach(notes.prefix(3)) { NotePicture(note: $0) }
                        // One or two pictures keep the size that three would have.
                        ForEach(0..<max(0, 3 - notes.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity).frame(height: 1) }
                    }
                    .padding(.top, 10)
                }
                let more = [("الطابع", details.note(named: "الطابع العطري")), ("التركيز", details.note(named: "التركيز"))].compactMap { label, value in value.map { "\(label): \($0)" } }
                if !more.isEmpty { Text(verbatim: more.joined(separator: "\n")).type(.support, Palette.quiet).padding(.top, Space.inner) }
            }
            .padding(.horizontal, Space.margin).padding(.top, 40)
        }
    }

    @ViewBuilder private var related: some View {
        let others = store.catalog.perfumes.filter { $0.id != current.id && $0.isAvailable && $0.kind == .perfume }
        let close = others.filter { !$0.families.isDisjoint(with: current.families) }
        let shelf = Array((close + others.filter { !close.contains($0) }).prefix(4))
        if !shelf.isEmpty {
            SectionHead(title: "عطور أخرى", link: "كل العطور", id: "other-perfumes") { router.shop(.perfumes) }.padding(.top, 46).padding(.bottom, Space.inner)
            ProductGrid(products: shelf, showsHearts: false)
        }
    }

    @ViewBuilder private var step: some View {
        VStack(alignment: .leading, spacing: Space.near) {
            if let failure = cart.failure, !isAdding {
                ProblemNote(text: failure == .offline ? "لا يوجد اتصال بالإنترنت، ولم يُضف بعد." : failure.errorDescription ?? "")
            }
            if !current.isAvailable {
                let isSaved = favorites.contains(current)
                BuyRow(price: variant?.price, detail: "نفد الآن", action: { favorites.toggle(current) }, id: "save-sold-out") {
                    Text(isSaved ? "محفوظ في المفضلة" : "احفظه في المفضلة")
                }
            } else {
                BuyRow(price: variant?.price, detail: "\(current.editionTitle)، \(variant?.title ?? "")", isDone: addedID != nil, action: {
                    if addedID != nil { return router.show(.cart) }
                    Task { await add() }
                }, id: addedID == nil ? "add-to-cart" : "open-cart") {
                    if isAdding {
                        HStack(spacing: Space.near) { ProgressView().tint(Palette.page); Text("نضيفه") }
                    } else {
                        Text(addedID != nil ? "افتح السلة" : cart.failure == nil ? "أضف إلى السلة" : "أعد المحاولة")
                    }
                }
                .allowsHitTesting(!isAdding)
            }
        }
        .sensoryFeedback(.success, trigger: addedID) { _, now in now != nil }
    }

    private func add() async {
        guard let variant else { return }
        isAdding = true
        let isDone = await cart.add([CartLineDraft(variantID: variant.id)])
        isAdding = false
        if isDone { withAnimation(Motion.choose) { addedID = variant.id } }
    }
}
