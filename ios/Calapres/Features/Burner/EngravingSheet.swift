import PhotosUI
import SwiftUI

/// Everything between touching the name and the cart, in one sheet: what to engrave, the card, and the review.
struct EngravingSheet: View {
    @Environment(BurnerOrder.self) private var order
    @State private var heights: [BurnerOrder.Step?: CGFloat] = [:]

    var body: some View {
        @Bindable var order = order
        NavigationStack(path: $order.path) {
            EngravingPage { heights[nil] = $0 }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: BurnerOrder.Step.self) { step in
                    switch step {
                    case .card: GiftCardPage(draft: order.card)
                    case .review: ReviewPage { heights[.review] = $0 }
                    }
                }
        }
        .background(alignment: .top) { SheetFollower { order.sheetTop = $0 }.frame(height: 1).ignoresSafeArea() }
        .presentationDetents([detent])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Radius.sheet)
        .presentationBackground(Palette.page)
        .presentationBackgroundInteraction(.enabled)
        .tint(Palette.action)
    }

    private var detent: PresentationDetent {
        if order.path.last == .card { return .large }
        return .height(max(320, heights[order.path.last] ?? 560))
    }
}

/// A page as tall as what it holds, with its one step kept in reach at the bottom.
struct FittedPage<Content: View, Footer: View>: View {
    let measured: (CGFloat) -> Void
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer
    /// Room for the system's bar on pages that have one.
    @State private var bar: CGFloat = 0
    @State private var contentHeight: CGFloat = 0
    @State private var footerHeight: CGFloat = 0

    var body: some View {
        ScrollView {
            content.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Space.margin)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { bar = $0 }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            footer.padding(.horizontal, Space.margin).padding(.bottom, Space.close).background(Palette.page)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { footerHeight = $0 }
        }
        .background(Palette.page)
        .onChange(of: contentHeight + footerHeight + bar, initial: true) { _, height in
            if contentHeight > 0, footerHeight > 0 { measured(height.rounded(.up)) }
        }
    }
}

struct CloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) { RoundIcon(symbol: "xmark") }.buttonStyle(PressableStyle()).accessibilityLabel("إغلاق").accessibilityIdentifier("close")
    }
}

private struct EngravingPage: View {
    @Environment(CatalogStore.self) private var store
    @Environment(CartStore.self) private var cart
    @Environment(BurnerOrder.self) private var order
    let measured: (CGFloat) -> Void
    @FocusState private var focus: Field?
    @State private var showsProblem = false
    @State private var showsShape = false

    private enum Field { case text, shape }

    private var burner: Product? { store.catalog.burner(order.colour) }
    private var isTyping: Bool { focus == .text }

    var body: some View {
        @Bindable var order = order
        FittedPage(measured: measured) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Text("ماذا نحفر على المبخرة؟").type(.heading).accessibilityAddTraits(.isHeader).padding(.top, 6)
                    Spacer(minLength: Space.near)
                    CloseButton { order.close() }
                }
                .padding(.top, Space.margin).padding(.bottom, Space.close)
                Segments(options: Self.methods, selection: $order.engraving.method)
                switch order.engraving.method {
                case .text: words(text: $order.engraving.text, shape: $order.engraving.shape)
                case .phrase: phrases
                case .upload: PicturePicker(design: $order.engraving.design, isMissing: showsProblem)
                case .none: Color.clear.frame(height: Space.inner)
                }
                if !isTyping {
                    colours
                    cardRow
                }
            }
            .padding(.bottom, Space.tight)
        } footer: {
            VStack(spacing: 0) {
                if !isTyping { totalRow }
                if let failure = cart.failure, !order.engraving.isActive { FailureMessage(failure: failure).padding(.vertical, Space.close) }
                step
            }
            .padding(.top, isTyping ? Space.inner : 0)
        }
        .animation(Motion.choose, value: isTyping)
        .animation(Motion.choose, value: showsShape)
        .onChange(of: order.engraving) { showsProblem = false; cart.clearFailure() }
        .onChange(of: order.colour) { cart.clearFailure() }
    }

    private static let methods = [Engraving.Method.text, .phrase, .upload, .none].map { (value: $0, title: $0.title, id: "method-\($0.rawValue)") }

    // MARK: Text

    private func words(text: Binding<String>, shape: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            counted("نص الحفر", text.wrappedValue.count, Engraving.maxTextLength).padding(.top, Space.inner)
            TextField("", text: text, prompt: Text("اسم أو حرف أو تاريخ").font(TextRole.body.font).foregroundStyle(Palette.quiet))
                .font(TextRole.heading.font).foregroundStyle(Palette.engraved)
                .arabicEntry().focused($focus, equals: .text).submitLabel(.done).autocorrectionDisabled().textInputAutocapitalization(.never)
                .fieldLook(isFocused: focus == .text, isBad: showsProblem)
                .accessibilityLabel("نص الحفر").accessibilityIdentifier("field-text")
                .padding(.top, Space.near)
            if showsProblem { ProblemNote(text: Engraving.Problem.missingText.message).padding(.top, Space.near) }
            if !isTyping {
                Button { showsShape.toggle() } label: {
                    HStack(spacing: Space.near) {
                        Text("اشرح الشكل المطلوب").type(.support)
                        Text("اختياري").type(.note, Palette.quiet)
                        Spacer(minLength: 0)
                        Image(systemName: showsShape ? "chevron.up" : "chevron.down").font(.system(size: 14, weight: .medium)).foregroundStyle(Palette.quiet)
                    }
                    .frame(minHeight: Size.touch)
                }
                .buttonStyle(PressableStyle())
                .accessibilityValue(showsShape ? "مفتوح" : "مغلق")
                if showsShape {
                    TextField("", text: shape, prompt: Text("مثال: اسمان معًا، أو طريقة ترتيب النص").foregroundStyle(Palette.quiet), axis: .vertical)
                        .lineLimit(3...6).type(.body).arabicEntry().focused($focus, equals: .shape).autocorrectionDisabled()
                        .fieldLook(isFocused: focus == .shape)
                        .accessibilityLabel("اشرح الشكل المطلوب").accessibilityIdentifier("field-shape")
                    HStack {
                        Text("يقرؤه المصمم قبل الرسم.").type(.note, Palette.quiet)
                        Spacer(minLength: Space.near)
                        Text(verbatim: "\(shape.wrappedValue.count) من \(Engraving.maxDescriptionLength)").type(.note, Palette.quiet)
                    }
                    .padding(.top, Space.tight).padding(.bottom, Space.close)
                }
            }
        }
    }

    private func counted(_ title: String, _ count: Int, _ limit: Int) -> some View {
        HStack {
            Text(title).type(.support)
            Spacer(minLength: Space.near)
            Text(verbatim: "\(count) من \(limit)").type(.note, Palette.quiet)
        }
    }

    // MARK: Phrase

    private var phrases: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Engraving.phraseGroups) { group in
                Text(group.occasion).type(.note, Palette.quiet).padding(.top, Space.inner).padding(.bottom, Space.near)
                FlowLayout {
                    ForEach(group.phrases) { phrase in
                        let isOn = order.engraving.phrase == phrase
                        Button { withAnimation(Motion.choose) { order.engraving.phrase = isOn ? nil : phrase } } label: { Chip(title: phrase.text, isOn: isOn) }
                            .buttonStyle(PressableStyle()).accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
            }
            if showsProblem { ProblemNote(text: Engraving.Problem.missingPhrase.message).padding(.top, Space.close) }
            Color.clear.frame(height: Space.margin)
        }
        .sensoryFeedback(.selection, trigger: order.engraving.phrase)
    }

    // MARK: Colour, card and price

    private var soldOut: [BurnerColour] {
        BurnerColour.shown.filter { colour in store.catalog.burner(colour).map { !(self.variant(of: $0)?.isAvailable ?? false) } ?? false }
    }

    private func variant(of burner: Product) -> ProductVariant? { order.engraving.isActive ? burner.engravedVariant : burner.plainVariant }

    private var colours: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            HStack(spacing: Space.near) {
                ForEach(BurnerColour.shown, id: \.self) { colour in
                    let isOn = colour == order.colour, isOff = soldOut.contains(colour)
                    Button { order.colour = colour } label: {
                        HStack(spacing: Space.near) {
                            Image(colour.cloth).resizable().frame(width: 28, height: 28).clipShape(.circle)
                                .overlay { Circle().strokeBorder(Palette.ink.opacity(0.16)) }.opacity(isOff ? 0.4 : 1)
                            Text(colour.title).font((isOn ? TextRole.supportStrong : .support).font).foregroundStyle(isOff ? Palette.quiet : Palette.ink)
                                .lineLimit(1).minimumScaleFactor(0.6)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, Space.near).frame(minHeight: Size.touch)
                        .chosen(isOn, in: .capsule)
                    }
                    .buttonStyle(PressableStyle()).disabled(isOff)
                    .accessibilityLabel("لون المبخرة: \(colour.title)").accessibilityAddTraits(isOn ? .isSelected : [])
                    .accessibilityIdentifier("colour-\(colour.rawValue)")
                }
            }
            ForEach(soldOut, id: \.self) { Text(verbatim: "\($0.name) نفد الآن.").type(.note, Palette.quiet) }
        }
        .sensoryFeedback(.selection, trigger: order.colour)
    }

    private var cardRow: some View {
        HStack(spacing: Space.close) {
            Button { go(to: .card) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.near) {
                        Text("كرت إهداء مطبوع").type(.body)
                        Text(GiftCard.price.formatted).type(.support, Palette.quiet)
                    }
                    if order.card.isOn { Text(order.card.people ?? "عدّل الكرت").type(.support, Palette.quiet) }
                }
                .frame(maxWidth: .infinity, minHeight: Size.main, alignment: .leading)
            }
            .buttonStyle(PressableStyle()).accessibilityHint("يفتح الكرت لتكتب فيه")
            Toggle("كرت إهداء مطبوع", isOn: Binding(
                get: { order.card.isOn },
                set: { if $0 { go(to: .card) } else { order.card.isOn = false } }
            ))
            .labelsHidden().tint(Palette.action).accessibilityIdentifier("gift-card")
        }
        .padding(.top, Space.tight)
    }

    private var total: Money? {
        guard let price = burner.flatMap(variant(of:))?.price else { return nil }
        return order.card.isOn ? price + GiftCard.price : price
    }

    private var totalRow: some View {
        VStack(spacing: 0) {
            Rule()
            HStack(spacing: Space.near) {
                Text(total?.formatted ?? "000 ر.س").type(.label).redacted(reason: total == nil ? .placeholder : []).accessibilityIdentifier("total")
                if let before = burner.flatMap(variant(of:))?.compareAtPrice, !order.card.isOn {
                    Text(before.formatted).type(.support, Palette.quiet).strikethrough().accessibilityLabel("بدلًا من \(before.formatted)")
                }
                Spacer(minLength: Space.near)
                Text(included).type(.note, Palette.quiet).multilineTextAlignment(.trailing)
            }
            .frame(minHeight: Size.touch)
        }
    }

    private var included: String {
        switch (order.engraving.isActive, order.card.isOn) {
        case (true, true): "مع الحفر والكرت، والشحن مجاني"
        case (true, false): "مع الحفر، والشحن مجاني"
        case (false, true): "مع الكرت، والشحن مجاني"
        case (false, false): "الشحن مجاني"
        }
    }

    // MARK: The step

    /// The sheet can only find its next height once the keyboard has left.
    private func go(to step: BurnerOrder.Step) {
        guard focus != nil else { return order.path = [step] }
        focus = nil
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            if order.isOpen { order.path = [step] }
        }
    }

    @ViewBuilder private var step: some View {
        if order.engraving.isActive {
            Button(order.engraving.method.reviewTitle) {
                switch order.engraving.problem {
                case nil, .missingConsent:
                    go(to: .review)
                default:
                    withAnimation(Motion.choose) { showsProblem = true }
                    if order.engraving.method == .text { focus = .text }
                }
            }
            .buttonStyle(.main).accessibilityIdentifier("review")
        } else {
            AddBurnerButton(title: "أضف إلى السلة", showsPrice: false)
        }
    }
}

/// Adds the burner exactly as it stands, and says what is happening meanwhile.
struct AddBurnerButton: View {
    @Environment(CatalogStore.self) private var store
    @Environment(CartStore.self) private var cart
    @Environment(BurnerOrder.self) private var order
    let title: String
    var showsPrice = true
    var isReady: () -> Bool = { true }
    @State private var isAdding = false

    private var price: Money? {
        guard let burner = store.catalog.burner(order.colour),
              let price = (order.engraving.isActive ? burner.engravedVariant : burner.plainVariant)?.price else { return nil }
        return order.card.isOn ? price + GiftCard.price : price
    }

    var body: some View {
        Button {
            guard isReady() else { return }
            Task { await add() }
        } label: {
            if isAdding {
                HStack(spacing: Space.near) {
                    ProgressView().tint(Palette.page)
                    Text(order.engraving.method == .upload ? "نرفع الصورة" : "نضيف المبخرة")
                }
            } else if cart.failure != nil {
                Text("أعد المحاولة")
            } else if showsPrice, let price {
                PricedLabel(title: title, price: price)
            } else {
                Text(title)
            }
        }
        .buttonStyle(.main).allowsHitTesting(!isAdding)
        .accessibilityIdentifier("add-to-cart")
        .sensoryFeedback(.success, trigger: order.added) { _, added in added != nil }
    }

    private func add() async {
        isAdding = true
        defer { isAdding = false }
        if store.isEmpty { await store.refresh(force: true) }
        guard let burner = store.catalog.burner(order.colour) else { return cart.report(store.failure ?? .unavailable) }
        if await cart.add(burner: burner, engraving: order.engraving, card: order.card) { order.finish() }
    }
}

struct FailureMessage: View {
    let failure: StorefrontError

    var body: some View {
        switch failure {
        case .offline: Message(symbol: "wifi.slash", title: "لا يوجد اتصال بالإنترنت", text: "ما كتبته محفوظ كما هو.")
        case .soldOut: Message(symbol: "exclamationmark.circle", title: "نفد هذا اللون الآن", text: "اختر لونًا آخر. ما كتبته محفوظ كما هو.", isError: true)
        default: Message(symbol: "exclamationmark.circle", title: failure.errorDescription ?? "", text: "ما كتبته محفوظ كما هو.", isError: true)
        }
    }
}

extension View {
    /// Arabic words start on the right from the first letter, whatever keyboard is open.
    func arabicEntry() -> some View { multilineTextAlignment(.trailing).environment(\.layoutDirection, .leftToRight) }

    /// The place to type: filled while waiting, ringed while in use or when something is missing.
    func fieldLook(isFocused: Bool, isBad: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.field)
        return padding(.horizontal, Space.inner).padding(.vertical, Space.close).frame(minHeight: Size.main)
            .background(isFocused || isBad ? Palette.page : Palette.field, in: shape)
            .overlay { shape.strokeBorder(isBad ? Palette.error : isFocused ? Palette.action : .clear, lineWidth: 2) }
    }
}

extension Engraving.Method {
    var reviewTitle: String {
        switch self {
        case .phrase: "راجع العبارة"
        case .upload: "راجع الصورة"
        case .text, .none: "راجع الحروف"
        }
    }
}

extension BurnerColour {
    static let shown: [BurnerColour] = [.white, .beige, .gray]
}

extension Catalog {
    func burner(_ colour: BurnerColour) -> Product? { burners.first { $0.burnerColour == colour } }
}

extension GiftCard {
    /// «إلى نورة، من سارة»
    var people: String? {
        let names = [("إلى", to), ("من", from)].compactMap { label, name in
            let name = name.trimmingCharacters(in: .whitespaces)
            return name.isEmpty ? nil : "\(label) \(name)"
        }
        return names.isEmpty ? nil : names.joined(separator: "، ")
    }
}

/// The customer's own picture or logo.
private struct PicturePicker: View {
    @Binding var design: Engraving.Design?
    let isMissing: Bool
    @State private var picked: PhotosPickerItem?
    @State private var isReading = false
    @State private var isUnreadable = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let design, let image = UIImage(data: design.data) {
                Image(uiImage: image).resizable().scaledToFit().padding(Space.margin).frame(maxWidth: .infinity).frame(height: 136)
                    .background(Palette.photo, in: .rect(cornerRadius: Radius.field)).accessibilityLabel("صورتك المرفقة")
                HStack(spacing: Space.margin) {
                    Text("صورتك المرفقة").type(.support)
                    Spacer(minLength: 0)
                    picker { Text("غيّرها").type(.supportStrong, Palette.action).frame(minWidth: Size.touch, minHeight: Size.touch) }
                    LinkButton("أزلها") { self.design = nil; picked = nil }
                }
            } else {
                picker {
                    VStack(spacing: Space.close) {
                        if isReading { ProgressView().controlSize(.large) } else { Image(systemName: "photo").font(.system(size: 28)).foregroundStyle(Palette.action) }
                        Text(isUnreadable ? "اختر صورة أخرى" : "اختر صورة من جهازك").type(.label)
                    }
                    .frame(maxWidth: .infinity, minHeight: 136)
                    .background(isUnreadable || isMissing ? Palette.page : Palette.field, in: .rect(cornerRadius: Radius.field))
                    .overlay { RoundedRectangle(cornerRadius: Radius.field).strokeBorder(isUnreadable || isMissing ? Palette.error : .clear, lineWidth: 2) }
                }
                Group {
                    if isUnreadable {
                        ProblemNote(text: "تعذّرت قراءة هذه الصورة.\nجرّب صورة من الاستوديو أو لقطة شاشة لها.")
                    } else if isMissing {
                        ProblemNote(text: Engraving.Problem.missingDesign.message)
                    } else {
                        Text("نقبل جميع التصاميم والثيمات. الصورة المرجعية تعطي أقرب نتيجة لما تريده.").type(.note, Palette.quiet)
                    }
                }
                .padding(.top, Space.near).padding(.bottom, Space.close)
            }
        }
        .padding(.top, Space.inner)
        .task(id: picked) { await read() }
    }

    private func picker(@ViewBuilder label: () -> some View) -> some View {
        PhotosPicker(selection: $picked, matching: .images, label: label).buttonStyle(PressableStyle()).disabled(isReading)
    }

    private func read() async {
        guard let picked else { return }
        isReading = true
        isUnreadable = false
        defer { isReading = false }
        let data = try? await picked.loadTransferable(type: Data.self)
        if Task.isCancelled { return }
        if let data, let ready = await DesignPicture.prepare(data) {
            design = ready
        } else {
            isUnreadable = true
            self.picked = nil
        }
    }
}

/// Redraws the chosen picture so it fits the store's limit and carries no location data.
enum DesignPicture {
    static func prepare(_ data: Data) async -> Engraving.Design? {
        await Task.detached(priority: .userInitiated) {
            guard let image = UIImage(data: data) else { return nil }
            let longest = max(image.size.width, image.size.height)
            guard longest > 0 else { return nil }
            for limit in [3000.0, 2000.0, 1200.0] {
                let ratio = min(1, limit / longest)
                let size = CGSize(width: max(1, image.size.width * ratio), height: max(1, image.size.height * ratio))
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                format.opaque = true
                let drawn = UIGraphicsImageRenderer(size: size, format: format).image { context in
                    UIColor.white.setFill()
                    context.fill(CGRect(origin: .zero, size: size))
                    image.draw(in: CGRect(origin: .zero, size: size))
                }
                if let jpeg = drawn.jpegData(compressionQuality: 0.9), jpeg.count <= Engraving.maxDesignBytes {
                    return Engraving.Design(fileName: "design.jpg", mimeType: "image/jpeg", data: jpeg)
                }
            }
            return nil
        }.value
    }
}
