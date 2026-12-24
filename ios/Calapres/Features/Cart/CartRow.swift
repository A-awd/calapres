import SwiftUI

struct CartRow: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(CartStore.self) private var store
    @Environment(Router.self) private var router
    let line: CartLine
    @State private var isOpen = false
    @Namespace private var space

    private var product: Product? { catalog.catalog.product(handle: line.productHandle) }
    private var perfume: Product? { product.flatMap { $0.kind == .burner ? nil : $0 } }

    var body: some View {
        if let perfume { row.opensBottle(perfume, isOpen: $isOpen, in: space) } else { row }
    }

    private var row: some View {
        HStack(alignment: .top, spacing: Space.close) {
            picture
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: Space.close) {
                    Text(title).type(.label, line.isSoldOut ? Palette.quiet : Palette.ink).frame(maxWidth: .infinity, alignment: .leading)
                    if !line.isSoldOut { Text(line.price.formatted).type(.label).lineLimit(1) }
                }
                details
                if line.isSoldOut {
                    soldOut
                } else if !line.isGiftCard {
                    stepper.padding(.top, Space.close)
                    if store.shortage(of: line) == .notEnough { ProblemNote(text: "لا تتوفر كمية أكبر الآن.").padding(.top, Space.near) }
                }
            }
        }
        .padding(.vertical, Space.inner)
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
                    colour.paper.frame(width: 42, height: 59).shadow(color: Palette.ink.opacity(0.16), radius: 4, y: 3)
                        .overlay { Image(.monogram).resizable().scaledToFit().frame(height: 20).foregroundStyle(colour.paperInk) }
                }
                .frame(width: 64, height: 80).clipShape(.rect(cornerRadius: Radius.small)).accessibilityHidden(true)
        } else if let perfume {
            Button { isOpen = true } label: { Thumbnail(product: perfume, width: 64, height: 80).zoomSource(perfume.handle, in: space) }
                .buttonStyle(PressableStyle()).accessibilityLabel("افتح \(perfume.editionTitle)")
        } else if let product {
            Thumbnail(product: product, width: 64, height: 80)
        } else {
            Palette.photo.overlay { if let url = line.imageURL { StoreImage(url: url, width: 80) } }
                .frame(width: 64, height: 80).clipShape(.rect(cornerRadius: Radius.small)).accessibilityHidden(true)
        }
    }

    // MARK: What was chosen

    @ViewBuilder private var details: some View {
        if line.isGiftCard {
            HStack(alignment: .bottom, spacing: Space.close) {
                VStack(alignment: .leading, spacing: 0) {
                    let names = [("إلى", line.value("إلى")), ("من", line.value("من"))].compactMap { label, name in name.map { "\(label) \($0)" } }
                    if !names.isEmpty { Text(names.joined(separator: "، ")).type(.support, Palette.quiet) }
                    if let message = line.value("رسالتك") { Text(message).type(.support) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button { change(to: 0) } label: { RoundIcon(symbol: "trash", look: .plain) }
                    .buttonStyle(PressableStyle()).accessibilityLabel("إزالة الكرت").accessibilityIdentifier("remove-line")
            }
        } else if let text = line.engravedText {
            Text("نص الحفر").type(.support, Palette.quiet)
            Text(text).type(.heading, Palette.engraved).accessibilityIdentifier("engraved-text")
            if let shape = line.value("الشكل المطلوب") { Text(shape).type(.support, Palette.quiet).lineLimit(2) }
        } else if line.isEngraved {
            Text("حفر صورتك المرفقة").type(.support, Palette.quiet)
        } else if product?.kind == .burner {
            Text("بدون حفر").type(.support, Palette.quiet)
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Space.near) { names }.fixedSize()
                VStack(alignment: .leading, spacing: 0) { names }
            }
        }
    }

    @ViewBuilder private var names: some View {
        if let latin = product?.latinTitle { Text(latin).type(.latin, Palette.quiet) }
        if let variant = line.displayVariant { Text(variant).type(.support, Palette.quiet) }
    }

    /// Said on the line itself, before the customer goes to pay.
    private var soldOut: some View {
        VStack(alignment: .leading, spacing: 0) {
            ProblemNote(text: "نفد بعد أن أضفته.").padding(.top, Space.tight)
            HStack(spacing: Space.margin) {
                LinkButton("أزله") { change(to: 0) }.accessibilityIdentifier("remove-line")
                if let family = ScentFamily.allCases.first(where: { perfume?.families.contains($0) ?? false }) {
                    LinkButton("عطور من عائلته") { router.open(.perfumes(PerfumeFilter(family: family)), in: .perfumes) }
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
