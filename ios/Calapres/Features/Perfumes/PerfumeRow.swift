import SwiftUI

/// One perfume in any list: touch it to open its page, or add it from here.
struct PerfumeRow: View {
    @Environment(CartStore.self) private var cart
    @Environment(FavoritesStore.self) private var favorites
    let product: Product
    var showsHeart = false
    @State private var isOpen = false
    @State private var showsSizes = false
    @State private var adding: String?
    @State private var added: String?
    @State private var problem: String?
    @Namespace private var space
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.close) {
                Button { isOpen = true } label: { summary }
                    .buttonStyle(PressableStyle())
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("product-\(product.handle)")
                if showsHeart { heart } else { action }
            }
            .frame(minHeight: 88)
            if showsSizes { sizes.transition(.opacity) }
        }
        .animation(Motion.choose, value: showsSizes)
        .animation(Motion.choose, value: added)
        .opensBottle(product, isOpen: $isOpen, in: space)
        .sensoryFeedback(.success, trigger: added) { _, now in now != nil }
        .task(id: added) {
            guard added != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { added = nil }
        }
    }

    private var summary: some View {
        HStack(spacing: Space.close) {
            Thumbnail(product: product).zoomSource(product.handle, in: space)
            // At the largest text sizes the price goes under the name instead of squeezing it.
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: Space.close))
            layout {
                VStack(alignment: .leading, spacing: 0) {
                    Text(product.editionTitle).type(.label)
                    if let latin = product.latinTitle { Text(latin).type(.latin, Palette.quiet) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 0) {
                    if let price = product.lowestPrice { Text(verbatim: (hasSizes ? "من " : "") + price.formatted).type(.body).lineLimit(1) }
                    Text(status).type(.note, problem == nil ? Palette.quiet : Palette.error).multilineTextAlignment(typeSize.isAccessibilitySize ? .leading : .trailing)
                }
            }
            .multilineTextAlignment(.leading)
        }
        .padding(.vertical, Space.close)
    }

    private var hasSizes: Bool { product.variants.count > 1 }

    private var status: String {
        if let problem { return problem }
        if added != nil { return "أُضيف إلى السلة" }
        if !product.isAvailable { return "نفد الآن" }
        return hasSizes ? (product.variants.count == 2 ? "حجمان" : "\(product.variants.count) أحجام") : product.variants.first?.title ?? ""
    }

    @ViewBuilder private var action: some View {
        if !product.isAvailable {
            Color.clear.frame(width: Size.touch, height: Size.touch).accessibilityHidden(true)
        } else if hasSizes {
            Button { showsSizes.toggle() } label: { RoundIcon(symbol: showsSizes ? "chevron.up" : "chevron.down", look: .action) }
                .buttonStyle(PressableStyle()).accessibilityLabel(showsSizes ? "إخفاء أحجام \(product.editionTitle)" : "أحجام \(product.editionTitle)")
        } else if let variant = product.variants.first {
            addButton(variant)
        }
    }

    private var sizes: some View {
        VStack(spacing: 0) {
            ForEach(product.variants) { variant in
                Rule()
                HStack(spacing: Space.close) {
                    Text(variant.title).type(.label).frame(maxWidth: .infinity, alignment: .leading)
                    Text(variant.isAvailable ? variant.price.formatted : "نفد الآن").type(.body, variant.isAvailable ? Palette.ink : Palette.quiet)
                    if variant.isAvailable { addButton(variant) }
                }
                .frame(minHeight: Size.main)
            }
        }
        .padding(.leading, 64).padding(.bottom, Space.close)
    }

    private func addButton(_ variant: ProductVariant) -> some View {
        Button { Task { await add(variant) } } label: {
            if adding == variant.id {
                ProgressView().tint(Palette.action).frame(width: Size.touch, height: Size.touch).background(Palette.field, in: .circle)
            } else {
                RoundIcon(symbol: added == variant.id ? "checkmark" : "plus", look: added == variant.id ? .done : .action)
            }
        }
        .buttonStyle(PressableStyle()).disabled(adding != nil || cart.isWorking)
        .accessibilityLabel(added == variant.id ? "أُضيف \(product.editionTitle)" : "أضف \(product.editionTitle)، \(variant.title)، إلى السلة")
        .accessibilityIdentifier("add-\(variant.sku)")
    }

    private var heart: some View {
        Button { withAnimation(Motion.choose) { favorites.toggle(product) } } label: {
            Image(systemName: "heart.fill").font(.system(size: 19)).foregroundStyle(Palette.action).frame(width: Size.touch, height: Size.touch).contentShape(.rect)
        }
        .buttonStyle(PressableStyle()).accessibilityLabel("إزالة \(product.editionTitle) من المفضلة")
    }

    private func add(_ variant: ProductVariant) async {
        adding = variant.id
        problem = nil
        if await cart.add([CartLineDraft(variantID: variant.id)]) {
            added = variant.id
        } else {
            problem = switch cart.failure {
            case .soldOut: "نفد الآن"
            case .notEnough: "لا تتوفر كمية أكبر"
            case .offline: "لم يُضف، لا يوجد اتصال"
            default: "لم يُضف، حاول ثانية"
            }
            cart.clearFailure()
        }
        adding = nil
    }
}

struct PerfumeRows: View {
    let products: [Product]
    var showsHeart = false

    var body: some View {
        LazyVStack(spacing: 0) {
            ForEach(products) { product in
                if product.id != products.first?.id { Rule() }
                PerfumeRow(product: product, showsHeart: showsHeart)
            }
        }
    }
}

struct WaitingRows: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<4, id: \.self) { _ in
                HStack(spacing: Space.close) {
                    Ghost(width: 52, height: 64)
                    VStack(alignment: .leading, spacing: Space.close) { Ghost(width: 96, height: 16); Ghost(width: 132, height: 12) }
                    Spacer()
                    Ghost(width: 64, height: 16)
                    Circle().fill(Palette.field).frame(width: Size.touch, height: Size.touch)
                }
                .frame(minHeight: 88)
            }
        }
        .accessibilityElement().accessibilityLabel("جارٍ تحميل العطور")
    }
}

extension View {
    /// The bottle's page grows out of the picture that was touched, and shrinks back into it.
    func opensBottle(_ product: Product, isOpen: Binding<Bool>, in space: Namespace.ID) -> some View {
        modifier(BottleOpener(product: product, isOpen: isOpen, space: space))
    }

    @ViewBuilder func zoomSource(_ id: String, in space: Namespace.ID) -> some View {
        if #available(iOS 18, *) { matchedTransitionSource(id: id, in: space) } else { self }
    }
}

private struct BottleOpener: ViewModifier {
    @Environment(Router.self) private var router
    let product: Product
    @Binding var isOpen: Bool
    let space: Namespace.ID

    func body(content: Content) -> some View {
        content
            .fullScreenCover(isPresented: $isOpen) {
                if #available(iOS 18, *) {
                    BottleView(product: product).navigationTransition(.zoom(sourceID: product.handle, in: space))
                } else {
                    BottleView(product: product)
                }
            }
            .onChange(of: router.closings) { isOpen = false }
    }
}
