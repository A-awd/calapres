import SwiftUI

/// One perfume, laid out exactly like the burner's page: picture, name and price, choices, facts, one button.
struct PerfumePage: View {
    @Environment(CatalogStore.self) private var store
    @Environment(CartStore.self) private var cart
    @Environment(FavoritesStore.self) private var favorites
    @Environment(Router.self) private var router
    let product: Product
    @State private var chosenID: String?
    @State private var isAdding = false
    @State private var addedID: String?

    /// Prices may be refreshed while the page is open.
    private var current: Product { store.catalog.product(handle: product.handle) ?? product }
    private var variant: ProductVariant? {
        current.variants.first { $0.id == chosenID } ?? current.variants.first(where: \.isAvailable) ?? current.variants.first
    }

    var body: some View {
        let details = current.details
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PageTop(height: 292) { BottlePicture(product: current, detail: .page, fill: 0.92) }
                    .accessibilityElement().accessibilityLabel("صورة \(current.editionTitle)").accessibilityAddTraits(.isImage)
                VStack(alignment: .leading, spacing: 0) {
                    Text(current.houseTitle).type(.support, Palette.quiet)
                    NamePrice(name: current.editionTitle, price: variant?.price, before: variant?.compareAtPrice)
                    if let latin = current.latinTitle { Text(latin).type(.latin, Palette.quiet) }
                    if current.variants.count > 1 {
                        Text("الحجم").type(.label).accessibilityAddTraits(.isHeader).padding(.top, Space.close)
                        sizes.padding(.top, 6)
                    }
                    VStack(spacing: 0) {
                        if current.variants.count == 1 { fact("الحجم", variant?.title) }
                        fact("الطابع", details.note(named: "الطابع العطري"))
                        fact("أبرز النفحات", details.note(named: "أبرز النفحات"))
                        fact("التركيز", details.note(named: "التركيز"))
                        fact("الشحن", "مجاني داخل السعودية")
                        Rule()
                    }
                    .padding(.top, 14)
                    if !details.paragraphs.isEmpty {
                        VStack(alignment: .leading, spacing: Space.near) {
                            Text("عن العطر").type(.label).accessibilityAddTraits(.isHeader)
                            ForEach(details.paragraphs, id: \.self) { Text($0).type(.body) }
                        }
                        .padding(.top, Space.margin)
                    }
                    if let scene = StudioMedia.scene(for: current) {
                        Color.clear.aspectRatio(402 / 480, contentMode: .fit).overlay { Photo(resource: scene) }
                            .clipShape(.rect(cornerRadius: Radius.banner)).padding(.top, Space.margin).accessibilityHidden(true)
                    }
                    related
                }
                .padding(.horizontal, Space.margin).padding(.top, Space.close).padding(.bottom, Space.group)
            }
        }
        .pinnedStep { step }
        .productPage(current)
        .onDisappear { cart.clearFailure() }
    }

    private var sizes: some View {
        HStack(spacing: 10) {
            ForEach(current.variants) { option in
                let isOn = option.id == variant?.id
                Button { withAnimation(Motion.choose) { chosenID = option.id; addedID = nil } } label: {
                    VStack(spacing: 0) {
                        Text(option.title).font((isOn ? TextRole.supportStrong : .support).font).foregroundStyle(option.isAvailable ? Palette.ink : Palette.quiet)
                        if !option.isAvailable { Text("نفد الآن").type(.note, Palette.quiet) }
                    }
                    .padding(.horizontal, Space.near).frame(maxWidth: .infinity, minHeight: 48)
                    .picked(isOn, ground: isOn ? Palette.page : Palette.field)
                }
                .buttonStyle(PressableStyle()).disabled(!option.isAvailable).accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: chosenID)
    }

    @ViewBuilder private func fact(_ label: String, _ value: String?) -> some View {
        if let value {
            VStack(spacing: 0) {
                Rule()
                HStack(alignment: .firstTextBaseline, spacing: Space.close) {
                    Text(label).type(.body, Palette.quiet).fixedSize()
                    Text(value).type(.body).multilineTextAlignment(.trailing).frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.vertical, 6).frame(minHeight: 46)
            }
            .accessibilityElement(children: .combine)
        }
    }

    @ViewBuilder private var related: some View {
        let family = store.catalog.perfumes.filter { $0.id != current.id && $0.isAvailable && !$0.families.isDisjoint(with: current.families) }
        if !family.isEmpty {
            SectionHead(title: "من العائلة نفسها").padding(.top, Space.margin).padding(.bottom, Space.tight)
            ProductGrid(products: Array(family.prefix(4)))
        }
    }

    @ViewBuilder private var step: some View {
        VStack(spacing: Space.near) {
            if let failure = cart.failure, !isAdding {
                ProblemNote(text: failure == .offline ? "لا يوجد اتصال بالإنترنت، ولم يُضف بعد." : failure.errorDescription ?? "")
            } else if addedID != nil {
                Label("أُضيف إلى السلة", systemImage: "checkmark").type(.support).transition(.opacity)
            }
            if !current.isAvailable {
                let isSaved = favorites.contains(current)
                Text("نفد الآن").type(.support, Palette.quiet)
                Button { favorites.toggle(current) } label: { Label(isSaved ? "محفوظ في المفضلة" : "احفظه في المفضلة", systemImage: isSaved ? "heart.fill" : "heart") }
                    .buttonStyle(.main(.soft))
            } else {
                Button {
                    if addedID != nil { return router.show(.cart) }
                    Task { await add() }
                } label: {
                    if isAdding {
                        HStack(spacing: Space.near) { ProgressView().tint(Palette.page); Text("نضيفه إلى السلة") }
                    } else if addedID != nil {
                        Text("افتح السلة")
                    } else if let variant {
                        PricedLabel(title: cart.failure == nil ? "أضف إلى السلة" : "أعد المحاولة", price: variant.price)
                    }
                }
                .buttonStyle(.main).allowsHitTesting(!isAdding).accessibilityIdentifier(addedID == nil ? "add-to-cart" : "open-cart")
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
