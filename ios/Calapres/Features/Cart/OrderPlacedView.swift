import SwiftUI

/// Shown once, when Shopify says the order is complete: what happens now, and nothing the shop has not promised.
struct OrderPlacedView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    let order: Cart
    @State private var isShown = false
    @State private var isPictureGone = false

    private var pieces: [CartLine] { order.lines.filter { !$0.isGiftCard } }
    private var engraved: [CartLine] { pieces.filter(\.isEngraved) }
    private var hasCard: Bool { order.lines.contains(where: \.isGiftCard) }
    private func product(_ line: CartLine) -> Product? { catalog.catalog.product(handle: line.productHandle) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                picture
                words
            }
        }
        .ignoresSafeArea(edges: .top)
        .scrollBounceBehavior(.basedOnSize)
        .background(Palette.page)
        .pinnedStep {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            layout {
                Button("تم") { dismiss() }.buttonStyle(.main).accessibilityIdentifier("done")
                Button("اسألنا في واتساب") { openURL(Contact.whatsApp) }.buttonStyle(.main(.outline))
            }
        }
        .sensoryFeedback(.success, trigger: isShown)
        .onAppear { isShown = true }
        .environment(\.colorScheme, .light)
        .preferredColorScheme(burner == nil || isPictureGone ? .light : .dark)
    }

    private var burner: BurnerColour? { pieces.compactMap { product($0)?.burnerColour }.first }

    @ViewBuilder private var picture: some View {
        if burner != nil {
            ShotPicture(.ordered).frame(height: 400)
                .background(alignment: .bottom) { Color(hex: 0x2A2A2B).frame(height: 1300) }
                .onGeometryChange(for: Bool.self) { $0.frame(in: .global).maxY < 60 } action: { isPictureGone = $0 }
        } else if let perfume = pieces.compactMap({ product($0) }).first {
            BottlePicture(product: perfume, detail: .page, fill: 0.94).padding(.top, 60).frame(maxWidth: .infinity).frame(height: 360).accessibilityHidden(true)
        } else {
            Color.clear.frame(height: 80)
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("وصلنا طلبك").type(.title).accessibilityAddTraits(.isHeader)
            Text("رقم الطلب وتفاصيله في رسالة التأكيد.").type(.body, Palette.quiet).padding(.bottom, Space.close)
            if engraved.isEmpty {
                next(1, pieces.count == 1 && burner == nil ? "نجهّز عطرك" : "نجهّز طلبك", Text(verbatim: contents))
                next(2, "نشحنه لك", Text("الشحن مجاني داخل السعودية."))
            } else {
                next(1, "نرسم الشكل", drawing)
                next(2, "نحفر ونجهّز", Text(hasCard ? "المبخرة مع كرت الإهداء." : "المبخرة كما راجعتها."))
                next(3, pieces.count == engraved.count ? "تصلك" : "تصلك المبخرة", Text("خلال 14 يومًا من تأكيد الحجز، والشحن مجاني."))
            }
        }
        .padding(.horizontal, Space.margin).padding(.top, 22).padding(.bottom, Space.group)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var contents: String {
        guard pieces.count == 1, let line = pieces.first else { return Count.pieces(pieces.reduce(0) { $0 + $1.quantity }) + "." }
        let name = burner.map { "مبخرة كالابريز، \($0.title)" } ?? product(line)?.editionTitle ?? line.shortTitle
        return (burner == nil ? [name, line.displayVariant] : [name]).compactMap { $0 }.joined(separator: "، ") + "."
    }

    private var drawing: Text {
        let words = engraved.compactMap(\.engravedText)
        guard !words.isEmpty else { return Text("مصمم كالابريز يرسم صورتك للحفر.") }
        let name = Text(verbatim: words.joined(separator: "، ")).font(TextRole.supportStrong.font).foregroundStyle(Palette.ink)
        return Text("مصمم كالابريز يرسم «\(name)» للحفر.")
    }

    private func next(_ number: Int, _ title: String, _ text: Text) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                Text(verbatim: "\(number)").font(.custom("MarkaziText-Medium", size: 30, relativeTo: .title2)).foregroundStyle(Palette.ink).frame(minWidth: 22, alignment: .leading)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).type(.item)
                    text.type(.support, Palette.quiet)
                }
            }
            .padding(.vertical, 11)
            Rule()
        }
        .accessibilityElement(children: .combine)
    }
}
