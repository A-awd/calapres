import SwiftUI

struct PerfumeView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(CartStore.self) private var cart
    @Environment(Router.self) private var router
    let product: Product
    @State private var chosenID: String?

    private var variant: ProductVariant? {
        product.variants.first { $0.id == chosenID } ?? product.variants.first(where: \.isAvailable) ?? product.variants.first
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                ProductHero(product: product)
                VStack(alignment: .leading, spacing: 26) {
                    titles
                    if product.variants.count > 1 { sizes }
                    description
                    related
                }
                .padding(.horizontal, 18)
            }
            .padding(.bottom, 30)
        }
        .maisonBar()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if let variant {
                BuyBar(total: variant.price, isAvailable: variant.isAvailable) { await cart.add([CartLineDraft(variantID: variant.id)]) }
                    .id(variant.id)
            }
        }
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(product.vendor).font(.rubik(13, relativeTo: .footnote)).textCase(.uppercase).foregroundStyle(Palette.muted)
            if let latin = product.latinTitle { Text(latin).font(.bodoni(34)).foregroundStyle(Palette.ink) }
            Text(product.arabicTitle).font(.rubik(18)).foregroundStyle(Palette.ink)
            if let variant {
                HStack(spacing: 10) {
                    Text(variant.price.formatted).font(.rubik(20, .medium)).accessibilityIdentifier("price")
                    if product.variants.count == 1 { Text(variant.title).font(.rubik(15)).foregroundStyle(Palette.muted) }
                }
                .foregroundStyle(Palette.ink).padding(.top, 6)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var sizes: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("الحجم").font(.rubik(14)).foregroundStyle(Palette.muted)
            HStack(spacing: 10) {
                ForEach(product.variants) { option in
                    let isChosen = option.id == variant?.id
                    Button { chosenID = option.id } label: {
                        VStack(spacing: 5) {
                            Text(option.title).font(.rubik(16, isChosen ? .medium : .regular))
                            Text(option.isAvailable ? option.price.formatted : "غير متوفر").font(.rubik(13)).foregroundStyle(Palette.muted)
                        }
                        .foregroundStyle(Palette.ink).frame(maxWidth: .infinity, minHeight: 64)
                        .overlay { Rectangle().stroke(isChosen ? Palette.accent : Palette.border, lineWidth: isChosen ? 1.5 : 1) }
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
        }
        .sensoryFeedback(.selection, trigger: chosenID)
    }

    private var description: some View {
        let details = product.details
        return VStack(alignment: .leading, spacing: 20) {
            ForEach(details.paragraphs, id: \.self) { Text($0).font(.rubik(16)).lineSpacing(8).foregroundStyle(Palette.ink) }
            VStack(spacing: 0) {
                ForEach(details.notes.filter { $0.label != "الحجم" }, id: \.self) { note in
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        Text(note.label).foregroundStyle(Palette.muted).frame(width: 104, alignment: .leading)
                        Text(note.value).foregroundStyle(Palette.ink)
                        Spacer(minLength: 0)
                    }
                    .font(.rubik(15)).padding(.vertical, 14)
                    .overlay(alignment: .top) { Rectangle().fill(Palette.rule).frame(height: 1) }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    @ViewBuilder private var related: some View {
        let others = store.catalog.perfumes.filter { $0.id != product.id }
        let closest = others.filter { !$0.families.isDisjoint(with: product.families) } + others.filter { $0.families.isDisjoint(with: product.families) }
        if !closest.isEmpty {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeading(title: "عطور قد تعجبك", linkTitle: "كل العطور") { router.open(.perfumes(PerfumeFilter())) }
                ProductGrid(products: Array(closest.prefix(4)))
            }
            .padding(.top, 14)
        }
    }
}
