import SwiftUI

/// Shown once, when Shopify says the order is complete: what happens now, and nothing the shop has not promised.
struct OrderPlacedView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    let order: Cart
    @State private var isShown = false

    private var pieces: [CartLine] { order.lines.filter { !$0.isGiftCard } }
    private var engraved: [CartLine] { pieces.filter(\.isEngraved) }
    private var hasCard: Bool { order.lines.contains(where: \.isGiftCard) }
    private func product(_ line: CartLine) -> Product? { catalog.catalog.product(handle: line.productHandle) }

    var body: some View {
        GeometryReader { space in
            let height = space.size.height + space.safeAreaInsets.top
            ScrollView {
                VStack(spacing: -Radius.sheet) {
                    picture(width: space.size.width, height: max(300, height * 0.52), top: space.safeAreaInsets.top)
                    words.background(Palette.page, in: UnevenRoundedRectangle(topLeadingRadius: Radius.sheet, topTrailingRadius: Radius.sheet))
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .ignoresSafeArea(.container, edges: .top)
        }
        .background(Palette.page)
        .preferredColorScheme(burner == nil ? .light : .dark)
        .environment(\.colorScheme, .light)
        .sensoryFeedback(.success, trigger: isShown)
        .onAppear { isShown = true }
    }

    private var burner: BurnerColour? { pieces.compactMap { product($0)?.burnerColour }.first }

    @ViewBuilder private func picture(width: CGFloat, height: CGFloat, top: CGFloat) -> some View {
        if let burner {
            let scale = width / 402
            PlacedPhoto(colour: burner, place: burner == .beige ? PhotoPlace(x: -22 * scale, y: -262 * scale, width: 424 * scale) : .near(burner, screen: width, top: top, sheetTop: height - Radius.sheet))
                .frame(width: width, height: height).clipped()
                .overlay(alignment: .top) { LinearGradient(colors: [Palette.night.opacity(0.6), .clear], startPoint: .top, endPoint: .bottom).frame(height: 140) }
                .accessibilityHidden(true)
        } else if let perfume = pieces.compactMap({ product($0) }).first {
            BottlePicture(product: perfume, width: width, height: height, top: top).accessibilityHidden(true)
        } else {
            Palette.photo.frame(width: width, height: height)
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("وصلنا طلبك").type(.title).accessibilityAddTraits(.isHeader)
            Text("رقم الطلب وتفاصيله في رسالة التأكيد.").type(.support, Palette.quiet).padding(.bottom, Space.margin)
            if engraved.isEmpty {
                next(pieces.count == 1 && burner == nil ? "نجهّز عطرك" : "نجهّز طلبك", Text(verbatim: contents))
                next("نشحنه لك", Text("الشحن مجاني داخل السعودية."), isLast: true)
            } else {
                next("نرسم الشكل", drawing)
                next("نحفر ونجهّز", Text(hasCard ? "المبخرة مع كرت الإهداء." : "المبخرة كما راجعتها."))
                next(pieces.count == engraved.count ? "تصلك" : "تصلك المبخرة", Text("خلال 14 يومًا من تأكيد الحجز، والشحن مجاني."), isLast: true)
            }
            Button("تم") { dismiss() }.buttonStyle(.main).padding(.top, Space.group).accessibilityIdentifier("done")
            AskOnWhatsApp(title: "اسألنا عن طلبك في واتساب").frame(maxWidth: .infinity).padding(.top, Space.tight)
        }
        .padding(.horizontal, Space.margin).padding(.top, Space.group).padding(.bottom, Space.close)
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
        let name = Text(verbatim: words.joined(separator: "، ")).font(TextRole.supportStrong.font).foregroundStyle(Palette.engraved)
        return Text("مصمم كالابريز يرسم «\(name)» للحفر.")
    }

    private func next(_ title: String, _ text: Text, isLast: Bool = false) -> some View {
        HStack(alignment: .top, spacing: Space.close) {
            VStack(spacing: Space.tight) {
                TouchRing(isSmall: true, colour: Palette.action).padding(.top, Space.tight)
                if !isLast { Rectangle().fill(Palette.rule).frame(width: 1) }
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(title).type(.label)
                text.type(.support, Palette.quiet)
            }
            .padding(.bottom, isLast ? 0 : Space.inner)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}
