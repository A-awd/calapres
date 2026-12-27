import SwiftUI

struct CartRow: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var store
    @Environment(Router.self) private var router
    let line: CartLine
    @Environment(\.dynamicTypeSize) private var typeSize

    private var product: Product? { catalog.catalog.product(handle: line.productHandle) }
    private var perfume: Product? { product.flatMap { $0.kind == .burner ? nil : $0 } }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            picture
            VStack(alignment: .leading, spacing: 0) {
                Text(title).type(.label, line.isSoldOut ? Palette.quiet : Palette.ink)
                details
                Spacer(minLength: Space.near)
                if line.isSoldOut {
                    soldOut
                } else {
                    // At the largest text sizes the count goes under the price instead of squeezing it.
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.near)) : AnyLayout(HStackLayout(spacing: Space.near))
                    layout {
                        Text(line.price.formatted).type(.label).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                        if line.isGiftCard { removeCard } else { stepper }
                    }
                    if store.shortage(of: line) == .notEnough { ProblemNote(text: "لا تتوفر كمية أكبر الآن.").padding(.top, Space.near) }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .leading)
        }
        .padding(.vertical, 14)
        .allowsHitTesting(!store.isWorking)
    }

    private var title: String {
        if line.isGiftCard { return "كرت إهداء مطبوع" }
        if let colour = product?.burnerColour { return "مبخرة كالابريز، \(colour.title)" }
        return product?.editionTitle ?? line.shortTitle
    }

    // MARK: Picture

    @ViewBuilder private var picture: some View {
        if line.isGiftCard {
            let colour = BurnerColour.allCases.first { $0.cardColour == line.value("_لون الكرت") } ?? .beige
            Palette.photo
                .overlay {
                    colour.paper.frame(width: 60, height: 84).shadow(color: Palette.ink.opacity(0.16), radius: 4, y: 3)
                        .overlay { Image(.monogram).resizable().scaledToFit().frame(height: 28).foregroundStyle(colour.paperInk) }
                }
                .frame(width: 104, height: 120).clipShape(.rect(cornerRadius: Radius.tile)).accessibilityHidden(true)
        } else if let product {
            let tile = ProductPicture(product: product, detail: .small).frame(width: 104, height: 120)
            if product.kind == .burner {
                tile
            } else {
                Button { router.open(.perfume(product)) } label: { tile }.buttonStyle(PressableStyle()).accessibilityLabel("افتح \(product.editionTitle)")
            }
        } else {
            Palette.photo.overlay { if let url = line.imageURL { StoreImage(url: url, width: 104) } }
                .frame(width: 104, height: 120).clipShape(.rect(cornerRadius: Radius.tile)).accessibilityHidden(true)
        }
    }

    // MARK: What was chosen

    @ViewBuilder private var details: some View {
        if line.isGiftCard {
            let names = [("إلى", line.value("إلى")), ("من", line.value("من"))].compactMap { label, name in name.map { "\(label) \($0)" } }
            if !names.isEmpty { Text(verbatim: names.joined(separator: "، ")).type(.support, Palette.quiet) }
            if let message = line.value("رسالتك") { Text(message).type(.support).lineLimit(3) }
        } else if let text = line.engravedText {
            HStack(alignment: .firstTextBaseline, spacing: Space.tight) {
                Text("الحفر:").type(.support, Palette.quiet)
                Text(text).type(.supportStrong, Palette.engraved).accessibilityIdentifier("engraved-text")
            }
            if let shape = line.value("الشكل المطلوب") { Text(shape).type(.support, Palette.quiet).lineLimit(2) }
        } else if line.isEngraved {
            Text("حفر صورتك المرفقة").type(.support, Palette.quiet)
        } else if product?.kind == .burner {
            Text("بدون حفر").type(.support, Palette.quiet)
        } else {
            Text(verbatim: [product?.houseTitle, line.displayVariant].compactMap { $0 }.joined(separator: "، ")).type(.support, Palette.quiet)
        }
    }

    private var removeCard: some View {
        Button { change(to: 0) } label: { RoundIcon(symbol: "trash") }
            .buttonStyle(PressableStyle()).accessibilityLabel("إزالة الكرت").accessibilityIdentifier("remove-line")
    }

    /// Said on the line itself, before the customer goes to pay.
    private var soldOut: some View {
        VStack(alignment: .leading, spacing: 0) {
            ProblemNote(text: "نفد بعد أن أضفته.").padding(.top, Space.tight)
            HStack(spacing: Space.margin) {
                LinkButton("أزله") { change(to: 0) }.accessibilityIdentifier("remove-line")
                if let family = ScentFamily.allCases.first(where: { perfume?.families.contains($0) ?? false }) {
                    LinkButton("عطور من عائلته") { router.shop(.perfumes, PerfumeFilter(family: family)) }
                }
            }
        }
    }

    // MARK: Quantity

    private var stepper: some View {
        HStack(spacing: 0) {
            step(line.quantity == 1 ? "trash" : "minus", line.quantity == 1 ? "إزالة \(title)" : "تقليل الكمية", line.quantity - 1)
                .accessibilityIdentifier(line.quantity == 1 ? "remove-line" : "fewer")
            Group {
                if store.changingLineID == line.id { ProgressView() } else { Text(verbatim: "\(line.quantity)").type(.label) }
            }
            .frame(minWidth: 24).accessibilityLabel("الكمية \(line.quantity)")
            step("plus", "زيادة الكمية", line.quantity + 1).accessibilityIdentifier("more")
        }
        .background(Palette.field, in: .capsule)
        .sensoryFeedback(.selection, trigger: line.quantity)
    }

    private func step(_ symbol: String, _ label: String, _ quantity: Int) -> some View {
        Button { change(to: quantity) } label: { RoundIcon(symbol: symbol, look: .plain) }.buttonStyle(PressableStyle()).accessibilityLabel(label)
    }

    private func change(to quantity: Int) { Task { await store.setQuantity(quantity, of: line) } }
}

extension CartLine {
    /// The piece's name without its house or its Latin name.
    var shortTitle: String {
        if isGiftCard { return "كرت الإهداء" }
        if isEngraved { return "المبخرة" }
        let words = productTitle.components(separatedBy: " — ")
        return words.first ?? productTitle
    }

    var displayVariantOfPerfume: String? { isGiftCard || isEngraved ? nil : displayVariant }
}
