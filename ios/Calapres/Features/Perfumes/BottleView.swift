import SwiftUI

/// One perfume: its picture, and a page that rises over it.
struct BottleView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(CartStore.self) private var cart
    @Environment(FavoritesStore.self) private var favorites
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    let product: Product
    @State private var chosenID: String?
    @State private var firstPart: CGFloat = 330
    @State private var footer: CGFloat = 90
    @State private var isAdding = false
    @State private var addedID: String?

    /// Prices may be refreshed while the page is open.
    private var current: Product { store.catalog.product(handle: product.handle) ?? product }
    private var variant: ProductVariant? {
        current.variants.first { $0.id == chosenID } ?? current.variants.first(where: \.isAvailable) ?? current.variants.first
    }

    var body: some View {
        GeometryReader { space in
            let screen = space.size.height + space.safeAreaInsets.top + space.safeAreaInsets.bottom
            // The page starts so that its first part ends exactly above the button.
            let start = max(space.safeAreaInsets.top + 150, screen - firstPart - footer - space.safeAreaInsets.bottom)
            ZStack(alignment: .top) {
                BottlePicture(product: current, width: space.size.width, height: start + Radius.sheet, top: space.safeAreaInsets.top)
                ScrollViewReader { scroll in
                    ScrollView {
                        VStack(spacing: 0) {
                            Color.clear.frame(height: start).accessibilityHidden(true)
                            page(scroll)
                                .background(Palette.page, in: UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet))
                                .background(alignment: .bottom) { Palette.page.frame(height: 600).offset(y: 580) }
                        }
                    }
                    .scrollIndicators(.hidden)
                    .safeAreaInset(edge: .bottom, spacing: 0) { if current.isAvailable { buy } }
                }
            }
            .ignoresSafeArea(.container, edges: .top)
        }
        .background(Palette.photo)
        .onDisappear { cart.clearFailure() }
    }

    private func page(_ scroll: ScrollViewProxy) -> some View {
        let details = current.details
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                heading
                if current.isAvailable {
                    if current.variants.count > 1 { sizes.padding(.top, Space.inner) }
                    VStack(spacing: 0) {
                        fact("الطابع", details.note(named: "الطابع العطري"))
                        fact("أبرز النفحات", details.note(named: "أبرز النفحات"))
                        if current.variants.count == 1 { fact("الحجم", variant?.title) }
                        Rule()
                    }
                    .padding(.top, Space.inner)
                    HStack {
                        Text("الشحن مجاني داخل السعودية").type(.support, Palette.quiet)
                        Spacer(minLength: Space.near)
                        LinkButton("التفاصيل", symbol: "chevron.up") { withAnimation(Motion.approach) { scroll.scrollTo("details", anchor: .center) } }
                    }
                } else {
                    soldOut
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { firstPart = $0 }
            VStack(alignment: .leading, spacing: Space.close) {
                ForEach(details.paragraphs, id: \.self) { Text($0).type(.body) }
                VStack(spacing: 0) { fact("التركيز", details.note(named: "التركيز")) }
            }
            .padding(.top, Space.close).id("details")
            related.padding(.top, Space.group)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Space.margin).padding(.top, Space.margin).padding(.bottom, Space.group)
    }

    private var heading: some View {
        HStack(alignment: .top, spacing: Space.near) {
            VStack(alignment: .leading, spacing: 0) {
                Text(current.editionTitle).type(.title).accessibilityAddTraits(.isHeader)
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.near) { names }.fixedSize()
                    VStack(alignment: .leading, spacing: 0) { names }
                }
            }
            Spacer(minLength: 0)
            let isSaved = favorites.contains(current)
            Button { favorites.toggle(current) } label: { RoundIcon(symbol: isSaved ? "heart.fill" : "heart", look: isSaved ? .action : .soft) }
                .buttonStyle(PressableStyle()).sensoryFeedback(.selection, trigger: isSaved)
                .accessibilityLabel(isSaved ? "إزالة من المفضلة" : "حفظ في المفضلة").accessibilityIdentifier("save")
            CloseButton { dismiss() }
        }
    }

    @ViewBuilder private var names: some View {
        if let latin = current.latinTitle { Text(latin).type(.latin) }
        Text(current.houseTitle).type(.support, Palette.quiet)
    }

    private var sizes: some View {
        HStack(spacing: Space.near) {
            ForEach(current.variants) { option in
                let isOn = option.id == variant?.id
                Button { withAnimation(Motion.choose) { chosenID = option.id; addedID = nil } } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(option.title).type(.label)
                        Text(option.isAvailable ? option.price.formatted : "نفد الآن").type(.support, isOn ? Palette.ink : Palette.quiet)
                    }
                    .padding(.horizontal, Space.inner).padding(.vertical, Space.near).frame(maxWidth: .infinity, alignment: .leading)
                    .chosen(isOn, in: RoundedRectangle(cornerRadius: Radius.field))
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
                HStack(alignment: .top, spacing: Space.close) {
                    Text(label).type(.support, Palette.quiet).frame(width: 96, alignment: .leading)
                    Text(value).type(.support).frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, Space.close)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var soldOut: some View {
        VStack(spacing: 0) {
            Rule()
            HStack {
                Text("نفد الآن").type(.label)
                Spacer()
                if let variant { Text(verbatim: "\(variant.title)، \(variant.price.formatted)").type(.support, Palette.quiet) }
            }
            .frame(minHeight: Size.main)
            let isSaved = favorites.contains(current)
            Button { favorites.toggle(current) } label: { Label(isSaved ? "محفوظ في المفضلة" : "احفظه في المفضلة", systemImage: isSaved ? "heart.fill" : "heart") }.buttonStyle(.main(.soft))
        }
        .padding(.top, Space.inner)
    }

    @ViewBuilder private var related: some View {
        let family = store.catalog.perfumes.filter { $0.id != current.id && $0.isAvailable && !$0.families.isDisjoint(with: current.families) }
        if !family.isEmpty {
            Text("من العائلة نفسها").type(.heading).accessibilityAddTraits(.isHeader)
            PerfumeRows(products: Array(family.prefix(3)))
        }
    }

    private var buy: some View {
        VStack(spacing: Space.near) {
            if let failure = cart.failure, !isAdding {
                ProblemNote(text: failure == .offline ? "لا يوجد اتصال بالإنترنت، ولم يُضف بعد." : failure.errorDescription ?? "")
            } else if addedID != nil {
                Label("أُضيف إلى السلة", systemImage: "checkmark").type(.support).transition(.opacity)
            }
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
        .padding(.horizontal, Space.margin).padding(.bottom, Space.close).padding(.top, Space.near)
        .background { LinearGradient(stops: [.init(color: Palette.page.opacity(0), location: 0), .init(color: Palette.page, location: 0.12)], startPoint: .top, endPoint: .bottom).ignoresSafeArea() }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { if addedID == nil, cart.failure == nil { footer = $0 } }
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

/// The studio scene when the perfume has one; otherwise the store's own picture on its own ground.
struct BottlePicture: View {
    let product: Product
    let width: CGFloat
    let height: CGFloat
    let top: CGFloat

    var body: some View {
        ZStack {
            Palette.photo
            if let scene = StudioMedia.scene(for: product) {
                Photo(resource: scene).frame(width: width * 1.25, height: max(height, width * 1.5))
            } else if let url = product.primaryImageURL {
                let side = min(width * 1.17, (height - top) * 1.3)
                StoreImage(url: url, width: side).frame(width: side, height: side)
                    // Melts the picture's own ground into the page's.
                    .mask { RadialGradient(stops: [.init(color: .black, location: 0.72), .init(color: .clear, location: 1)], center: .center, startRadius: 0, endRadius: side * 0.6) }
                    .offset(y: top / 2 - Radius.sheet / 2)
            }
        }
        .frame(width: width, height: height).clipped()
        .overlay(alignment: .top) {
            LinearGradient(colors: [Palette.page.opacity(0.86), Palette.page.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 112)
        }
        .accessibilityElement().accessibilityLabel("صورة \(product.editionTitle)").accessibilityAddTraits(.isImage)
    }
}
