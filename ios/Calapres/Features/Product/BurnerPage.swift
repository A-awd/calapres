import PhotosUI
import SwiftUI

/// The burner's page: its colour, what to engrave on it, the card, and one button at the bottom.
struct BurnerPage: View {
    @Environment(CatalogStore.self) private var store
    @Environment(CartStore.self) private var cart
    @Environment(BurnerOrder.self) private var order
    @Environment(Router.self) private var router
    @FocusState private var focus: Field?
    @State private var showsProblem = false
    @State private var showsShape = false
    @State private var isAdding = false
    @State private var viewed: BurnerColour?

    private enum Field { case text, shape }
    private enum Place { case engraving, consent }

    private var burner: Product? { store.catalog.burner(order.colour) }
    private var piece: ProductVariant? { burner.flatMap(variant(of:)) }
    private func variant(of burner: Product) -> ProductVariant? { order.engraving.isActive ? burner.engravedVariant : burner.plainVariant }

    var body: some View {
        @Bindable var order = order
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    picture
                    VStack(alignment: .leading, spacing: 0) {
                        heading
                        colours.padding(.top, Space.close)
                        Text("الحفر").type(.label).accessibilityAddTraits(.isHeader).padding(.top, Space.inner).id(Place.engraving)
                        Segments(options: Self.methods, selection: $order.engraving.method).padding(.top, Space.tight)
                        switch order.engraving.method {
                        case .text: words
                        case .phrase: phrases
                        case .upload: PicturePicker(design: $order.engraving.design, isMissing: isMissing(.missingDesign))
                        case .none: EmptyView()
                        }
                        cardRow
                        if order.engraving.isActive { consent.id(Place.consent) }
                        questions.padding(.top, Space.group)
                    }
                    .padding(.horizontal, Space.margin).padding(.top, Space.close).padding(.bottom, Space.group)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .pinnedStep { step(scroll) }
        }
        .productPage(burner)
        .animation(Motion.choose, value: showsShape)
        .animation(Motion.choose, value: order.engraving.method)
        .onChange(of: order.engraving) { changed() }
        .onChange(of: order.colour) { changed(); order.isAdded = false }
        .onChange(of: order.card.isOn) { changed() }
        .onAppear { order.isAdded = false; cart.clearFailure() }
        .sheet(item: $order.sheet) { sheet in
            Group {
                switch sheet {
                case .card: NavigationStack { GiftCardPage(draft: order.card) }
                case .letters: LettersPage()
                }
            }
            .presentationDragIndicator(.visible).presentationBackground(Palette.page)
        }
        .fullScreenCover(item: $viewed) { PhotoViewer(first: $0) }
    }

    private static let methods = [Engraving.Method.text, .phrase, .upload, .none].map { (value: $0, title: $0.title, id: "method-\($0.rawValue)") }

    private func changed() {
        showsProblem = false
        cart.clearFailure()
        // Adding empties the page by itself; only the customer's own change starts another burner.
        if !order.isBlank { order.isAdded = false }
    }

    private func isMissing(_ problem: Engraving.Problem) -> Bool { showsProblem && order.engraving.problem == problem }

    // MARK: The burner

    private var picture: some View {
        Button { viewed = order.colour } label: {
            PageTop(height: 208) {
                BurnerPicture(colour: order.colour).frame(width: 326).id(order.colour).transition(.opacity)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .overlay(alignment: .bottomTrailing) {
                        Text(order.engraving.isActive ? "مثال من أعمالنا" : "الصورة مع حفر، ومبخرتك تصلك بدونه").type(.note, Palette.quiet)
                            .dynamicTypeSize(...DynamicTypeSize.xLarge).fixedSize().padding(.bottom, Space.near)
                    }
            }
            .animation(Motion.choose, value: order.colour).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityLabel("تكبير صورة المبخرة، \(order.colour.title)")
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 0) {
            NamePrice(name: "مبخرة كالابريز، \(order.colour.title)", price: piece?.price, before: piece?.compareAtPrice)
            Text(order.engraving.isActive ? "مع الحفر. الشحن مجاني، وتصلك خلال 14 يومًا من تأكيد الحجز." : "بدون حفر. الشحن مجاني داخل السعودية.").type(.support, Palette.quiet)
        }
    }

    private var soldOut: [BurnerColour] {
        BurnerColour.shown.filter { colour in store.catalog.burner(colour).map { !(self.variant(of: $0)?.isAvailable ?? false) } ?? false }
    }

    private var colours: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            HStack(spacing: 10) {
                ForEach(BurnerColour.shown, id: \.self) { colour in
                    let isOn = colour == order.colour, isOff = soldOut.contains(colour)
                    Button { order.colour = colour } label: {
                        VStack(spacing: 2) {
                            BurnerPicture(colour: colour).frame(height: 40).opacity(isOff ? 0.4 : 1)
                            Text(colour.title).font(isOn ? TextRole.supportStrong.font : TextRole.support.font).foregroundStyle(isOff ? Palette.quiet : Palette.ink)
                                .lineLimit(1).minimumScaleFactor(0.6)
                        }
                        .padding(.horizontal, Space.tight).padding(.vertical, Space.near).frame(maxWidth: .infinity, minHeight: 76)
                        .picked(isOn, ground: Palette.photo)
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

    // MARK: Words

    private var words: some View {
        @Bindable var order = order
        let text = order.engraving.text
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.close) {
                TextField("", text: $order.engraving.text, prompt: Text("اسم أو حرف أو تاريخ").font(TextRole.body.font).foregroundStyle(Palette.quiet))
                    .font(TextRole.label.font).foregroundStyle(Palette.engraved)
                    .arabicEntry().focused($focus, equals: .text).submitLabel(.done).autocorrectionDisabled().textInputAutocapitalization(.never)
                    .accessibilityLabel("نص الحفر").accessibilityIdentifier("field-text")
                Text(verbatim: "\(text.count) من \(Engraving.maxTextLength)").type(.note, Palette.quiet).fixedSize()
            }
            .fieldLook(isFocused: focus == .text, isBad: isMissing(.missingText))
            .padding(.top, 6)
            if isMissing(.missingText) { ProblemNote(text: Engraving.Problem.missingText.message).padding(.top, Space.near) }
            HStack(spacing: Space.margin) {
                Button { showsShape.toggle() } label: {
                    HStack(spacing: Space.near) {
                        Text("اشرح الشكل، اختياري").type(.support)
                        Image(systemName: showsShape ? "chevron.up" : "chevron.down").font(.system(size: 12, weight: .medium)).foregroundStyle(Palette.quiet)
                    }
                    .frame(minHeight: Size.touch)
                }
                .buttonStyle(PressableStyle()).accessibilityValue(showsShape ? "مفتوح" : "مغلق")
                Spacer(minLength: 0)
                if !text.trimmingCharacters(in: .whitespaces).isEmpty {
                    LinkButton("راجع الحروف") { focus = nil; order.sheet = .letters }.accessibilityIdentifier("letters")
                }
            }
            if showsShape {
                TextField("", text: $order.engraving.shape, prompt: Text("مثال: اسمان معًا، أو طريقة ترتيب النص").foregroundStyle(Palette.quiet), axis: .vertical)
                    .lineLimit(3...6).type(.body).arabicEntry().focused($focus, equals: .shape).autocorrectionDisabled()
                    .fieldLook(isFocused: focus == .shape)
                    .accessibilityLabel("اشرح الشكل المطلوب").accessibilityIdentifier("field-shape")
                HStack {
                    Text("يقرؤه المصمم قبل الرسم.")
                    Spacer(minLength: Space.near)
                    Text(verbatim: "\(order.engraving.shape.count) من \(Engraving.maxDescriptionLength)")
                }
                .type(.note, Palette.quiet).padding(.top, Space.tight)
            }
        }
    }

    private var phrases: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Engraving.phraseGroups) { group in
                Text(group.occasion).type(.note, Palette.quiet).padding(.top, Space.near)
                FlowLayout(spacing: Space.near) {
                    ForEach(group.phrases) { phrase in
                        let isOn = order.engraving.phrase == phrase
                        Button { withAnimation(Motion.choose) { order.engraving.phrase = isOn ? nil : phrase } } label: { Chip(title: phrase.text, isOn: isOn) }
                            .buttonStyle(PressableStyle()).accessibilityAddTraits(isOn ? .isSelected : [])
                    }
                }
            }
            if isMissing(.missingPhrase) { ProblemNote(text: Engraving.Problem.missingPhrase.message).padding(.top, Space.near) }
        }
        .sensoryFeedback(.selection, trigger: order.engraving.phrase)
    }

    // MARK: The card, and the customer's word

    private var cardRow: some View {
        HStack(spacing: Space.close) {
            Button { focus = nil; order.sheet = .card } label: {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: Space.near) {
                        Text("كرت إهداء مطبوع").type(.body)
                        Text(GiftCard.price.formatted).type(.support, Palette.quiet)
                    }
                    if order.card.isOn { Text(order.card.people ?? "عدّل الكرت").type(.support, Palette.quiet) }
                }
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            }
            .buttonStyle(PressableStyle()).accessibilityHint("يفتح الكرت لتكتب فيه")
            Toggle("كرت إهداء مطبوع", isOn: Binding(
                get: { order.card.isOn },
                set: { if $0 { focus = nil; order.sheet = .card } else { order.card.isOn = false } }
            ))
            .labelsHidden().tint(Palette.action).accessibilityIdentifier("gift-card")
        }
        .padding(.top, Space.tight)
    }

    private var consent: some View {
        @Bindable var order = order
        return VStack(alignment: .leading, spacing: Space.tight) {
            ConsentBox(isOn: $order.engraving.isConfirmed, text: order.engraving.method.consent, isMissing: isMissing(.missingConsent))
            if isMissing(.missingConsent) { ProblemNote(text: "ضع علامة على الإقرار لنضيف المبخرة.").padding(.leading, 36) }
        }
        .padding(.top, Space.near)
    }

    private var questions: some View {
        VStack(spacing: 0) {
            Question(title: "كيف يتم التخصيص؟", answer: "اختر طريقة واحدة: صورة، أو نص مع شرح اختياري، أو عبارة. تختار كالابريز التكوين الفني المناسب وتنفّذه بعد الطلب، وإذا تعذّر تنفيذ شيء نتواصل معك قبل الحفر.")
            Question(title: "هل المبخرة مناسبة للإهداء؟", answer: "نعم. المبخرة مصممة كهدية فاخرة، ويمكنك إضافة حفر الاسم أو الشعار لجعلها هدية شخصية.")
            Rule()
        }
    }

    // MARK: The step

    private var total: Money? { piece.map { order.card.isOn ? $0.price + GiftCard.price : $0.price } }

    @ViewBuilder private func step(_ scroll: ScrollViewProxy) -> some View {
        VStack(spacing: Space.near) {
            if let failure = cart.failure, !isAdding { FailureMessage(failure: failure) }
            if order.isAdded {
                Label("أُضيفت المبخرة إلى سلتك", systemImage: "checkmark").type(.support)
                Button("افتح السلة") { router.show(.cart) }.buttonStyle(.main).accessibilityIdentifier("open-cart")
            } else if let piece, !piece.isAvailable {
                Button("نفد هذا اللون الآن") {}.buttonStyle(.main).disabled(true)
            } else {
                Button { add(scroll) } label: {
                    if isAdding {
                        HStack(spacing: Space.near) { ProgressView().tint(Palette.page); Text(order.engraving.method == .upload ? "نرفع الصورة" : "نضيف المبخرة") }
                    } else if cart.failure != nil {
                        Text("أعد المحاولة")
                    } else if let total {
                        PricedLabel(title: "أضف إلى السلة", price: total)
                    } else {
                        Text("أضف إلى السلة")
                    }
                }
                .buttonStyle(.main).allowsHitTesting(!isAdding).accessibilityIdentifier("add-to-cart")
            }
        }
        .sensoryFeedback(.success, trigger: order.isAdded) { _, now in now }
    }

    private func add(_ scroll: ScrollViewProxy) {
        if let problem = order.engraving.problem {
            withAnimation(Motion.choose) {
                showsProblem = true
                scroll.scrollTo(problem == .missingConsent ? Place.consent : Place.engraving, anchor: .center)
            }
            focus = problem == .missingText ? .text : nil
            return
        }
        focus = nil
        isAdding = true
        Task {
            defer { isAdding = false }
            if store.isEmpty { await store.refresh(force: true) }
            guard let burner else { return cart.report(store.failure ?? .unavailable) }
            if await cart.add(burner: burner, engraving: order.engraving, card: order.card) { order.finish() }
        }
    }
}

/// «مبخرة كالابريز، بيج ... 399 ر.س», the first line of every product page.
struct NamePrice: View {
    let name: String
    let price: Money?
    var before: Money?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: Space.close) {
                title.fixedSize()
                Spacer(minLength: Space.close)
                cost
            }
            VStack(alignment: .leading, spacing: 0) { title; cost }
        }
    }

    private var title: some View { Text(name).type(.title).accessibilityAddTraits(.isHeader) }

    private var cost: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.near) {
            if let before { Text(before.formatted).type(.support, Palette.quiet).strikethrough().accessibilityLabel("بدلًا من \(before.formatted)") }
            Text(price?.formatted ?? "000 ر.س").type(.heading).redacted(reason: price == nil ? .placeholder : []).accessibilityIdentifier("price")
        }
        .fixedSize()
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
        let shape = RoundedRectangle(cornerRadius: Radius.tile)
        return padding(.horizontal, Space.inner).padding(.vertical, Space.close).frame(minHeight: Size.main)
            .overlay { shape.strokeBorder(isBad ? Palette.error : isFocused ? Palette.action : Palette.edge, lineWidth: isBad || isFocused ? 2 : 1.5) }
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
                    .background(Palette.photo, in: .rect(cornerRadius: Radius.tile)).accessibilityLabel("صورتك المرفقة")
                HStack(spacing: Space.margin) {
                    Text("صورتك المرفقة").type(.support)
                    Spacer(minLength: 0)
                    picker { Text("غيّرها").type(.supportStrong, Palette.action).frame(minWidth: Size.touch, minHeight: Size.touch) }
                    LinkButton("أزلها") { self.design = nil; picked = nil }
                }
                Text("نرفعها مع طلبك، ونحذف منها بيانات الموقع.").type(.note, Palette.quiet)
            } else {
                picker {
                    VStack(spacing: Space.close) {
                        if isReading { ProgressView().controlSize(.large) } else { Image(systemName: "photo").font(.system(size: 28)).foregroundStyle(Palette.action) }
                        Text(isUnreadable ? "اختر صورة أخرى" : "اختر صورة من جهازك").type(.label)
                    }
                    .frame(maxWidth: .infinity, minHeight: 136)
                    .background(isUnreadable || isMissing ? Palette.page : Palette.field, in: .rect(cornerRadius: Radius.tile))
                    .overlay { RoundedRectangle(cornerRadius: Radius.tile).strokeBorder(isUnreadable || isMissing ? Palette.error : .clear, lineWidth: 2) }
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
        .padding(.top, Space.near)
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
