import SwiftUI

struct BurnerView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(CartStore.self) private var cart
    @State private var product: Product
    @State private var engraving = Engraving()
    @State private var card = GiftCard()
    @State private var problem: String?

    init(product: Product) { _product = State(initialValue: product) }

    /// Prices may be refreshed while the page is open.
    private var current: Product { store.catalog.product(handle: product.handle) ?? product }
    private var variant: ProductVariant? { engraving.isActive ? current.engravedVariant : current.plainVariant }
    private var total: Money { (variant?.price ?? Money(amount: 0)) + (card.isOn ? GiftCard.price : Money(amount: 0)) }

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    ProductHero(product: current).overlay(alignment: .topLeading) { saving }
                    VStack(alignment: .leading, spacing: 26) {
                        titles
                        colours
                        if current.engravedVariant != nil { EngravingForm(engraving: $engraving, extra: extra).id(Part.engraving) }
                        GiftCardForm(card: $card, colour: current.burnerColour ?? .beige).id(Part.card)
                        if engraving.isActive { consent.id(Part.consent) }
                        questions
                    }
                    .padding(.horizontal, 18)
                }
                .padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
            .maisonBar()
            .safeAreaInset(edge: .bottom, spacing: 0) {
                BuyBar(total: total, isAvailable: variant?.isAvailable ?? false, problem: problem) {
                    if let (message, part) = firstProblem {
                        withAnimation {
                            problem = message
                            scroll.scrollTo(part, anchor: .center)
                        }
                        return false
                    }
                    let added = await cart.add(burner: current, engraving: engraving, card: card)
                    if added { (engraving, card) = (Engraving(), GiftCard()) }
                    return added
                }
                .id(product.id)
            }
        }
        .onChange(of: engraving) { problem = nil }
        .onChange(of: card) { problem = nil }
    }

    private enum Part { case engraving, card, consent }

    /// What still needs the customer, and where on the page it is.
    private var firstProblem: (message: String, part: Part)? {
        switch engraving.problem {
        case nil: card.problem.map { ($0, .card) }
        case .missingConsent where card.problem != nil: card.problem.map { ($0, .card) }
        case .missingConsent: (Engraving.Problem.missingConsent.message, .consent)
        case .some(let other): (other.message, .engraving)
        }
    }

    private var extra: Money? {
        guard let plain = current.plainVariant?.price, let engraved = current.engravedVariant?.price, engraved.amount > plain.amount else { return nil }
        return Money(amount: engraved.amount - plain.amount, currencyCode: plain.currencyCode)
    }

    @ViewBuilder private var saving: some View {
        if let variant, let before = variant.compareAtPrice {
            Text("وفّر \(Money(amount: before.amount - variant.price.amount).formatted)")
                .font(.rubik(13)).foregroundStyle(Palette.page).padding(.horizontal, 10).padding(.vertical, 6).background(Palette.accent).padding(14)
        }
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(current.title).font(.rubik(24, relativeTo: .title2)).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            if let variant {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(variant.price.formatted).font(.rubik(20, .medium)).foregroundStyle(Palette.ink).accessibilityIdentifier("price")
                    if let before = variant.compareAtPrice {
                        Text(before.formatted).font(.rubik(16)).strikethrough().foregroundStyle(Palette.muted).accessibilityLabel("بدلًا من \(before.formatted)")
                    }
                }
            }
            Text("حفر الاسم أو الشعار").font(.rubik(15)).foregroundStyle(Palette.muted)
        }
    }

    private var colours: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("اللون").font(.rubik(14)).foregroundStyle(Palette.muted)
            HStack(spacing: 10) {
                ForEach(store.catalog.burners) { option in
                    let isChosen = option.handle == product.handle
                    Button { withAnimation(.easeInOut(duration: 0.2)) { product = option } } label: {
                        VStack(spacing: 6) {
                            ProductPhoto(product: option, width: 125)
                            Text(option.colourName).font(.rubik(14, isChosen ? .medium : .regular)).foregroundStyle(Palette.ink).padding(.bottom, 8)
                        }
                        .overlay { Rectangle().stroke(isChosen ? Palette.accent : Palette.rule, lineWidth: isChosen ? 1.5 : 1) }
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
        }
        .sensoryFeedback(.selection, trigger: product.id)
    }

    private var consent: some View {
        Toggle(isOn: $engraving.isConfirmed) { Text(engraving.method.consent).font(.rubik(14)).lineSpacing(5).foregroundStyle(Palette.engravingInk) }
            .toggleStyle(CheckboxStyle())
            .accessibilityIdentifier("consent")
    }

    private var questions: some View {
        VStack(spacing: 0) {
            Question(title: "كيف يتم التخصيص؟", answer: "اختر طريقة واحدة: أرفق تصميمك أو صورة مرجعية، أو اكتب النص المطلوب حفره مع شرح اختياري للشكل المطلوب، أو اختر عبارة مناسبة. للنص والعبارة تختار كالابريز التكوين الفني المناسب وتنفّذه بعد الطلب، وإذا تعذّر تنفيذ رمز أو طلب في الشرح نتواصل معك قبل الحفر.")
            Question(title: "هل المبخرة مناسبة للإهداء؟", answer: "نعم — المبخرة مصمَّمة كهدية فاخرة، ويمكنك إضافة حفر الاسم أو الشعار لجعلها هدية شخصية.")
        }
    }
}

private struct Question: View {
    let title: String
    let answer: String

    var body: some View {
        DisclosureGroup {
            Text(answer).font(.rubik(15)).lineSpacing(7).foregroundStyle(Palette.muted).padding(.bottom, 14).frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            Text(title).font(.rubik(16)).foregroundStyle(Palette.ink).frame(minHeight: 54)
        }
        .tint(Palette.ink)
        .overlay(alignment: .top) { Rectangle().fill(Palette.rule).frame(height: 1) }
    }
}

struct CheckboxStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square").font(.system(size: 22, weight: .light)).foregroundStyle(Palette.accent)
                configuration.label.multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? [.isToggle, .isSelected] : .isToggle)
    }
}

/// Boxed text entry used by the engraving and gift card forms.
struct FormField: View {
    let title: String
    var hint: String?
    var placeholder = ""
    @Binding var text: String
    var lines = 1
    var limit: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(title).foregroundStyle(Palette.engravingInk)
                if let hint { Text(hint).foregroundStyle(Palette.engravingLine) }
                Spacer(minLength: 0)
                if let limit { Text("\(text.count) / \(limit)").foregroundStyle(Palette.engravingLine).environment(\.layoutDirection, .leftToRight) }
            }
            .font(.rubik(14, relativeTo: .footnote))
            TextField(placeholder, text: $text, axis: lines > 1 ? .vertical : .horizontal)
                .lineLimit(lines, reservesSpace: true)
                .font(.rubik(16)).foregroundStyle(Palette.engravingInk).autocorrectionDisabled().textInputAutocapitalization(.never)
                .padding(12).background(Palette.page)
                .overlay { Rectangle().stroke(Palette.engravingLine.opacity(0.6), lineWidth: 1) }
                .accessibilityLabel(title)
                .accessibilityIdentifier("field-\(title)")
        }
    }
}
