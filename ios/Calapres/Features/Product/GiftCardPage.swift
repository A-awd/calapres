import SwiftUI

/// The printed card itself is the form: touch a line on it and write.
struct GiftCardPage: View {
    @Environment(BurnerOrder.self) private var order
    @Environment(\.dismiss) private var dismiss
    @State var draft: GiftCard
    @State private var showsFront = false
    @State private var isMissing = false
    @FocusState private var focus: CardLine?

    var body: some View {
        ScrollView {
            VStack(spacing: Space.inner) {
                CardPaper(card: $draft, colour: order.colour, showsFront: showsFront, isMissing: isMissing, focus: $focus)
                    .frame(maxWidth: focus == nil ? 320 : 272)
                if focus != nil {
                    HStack {
                        Text("المس أي سطر في الكرت لتكتب فيه.")
                        Spacer(minLength: Space.near)
                        if focus == .message { Text(verbatim: "\(draft.message.count) من \(GiftCard.maxMessageLength)") }
                    }
                    .type(.note, Palette.quiet)
                } else {
                    if isMissing { ProblemNote(text: "اكتب رسالة الكرت.") }
                    Segments(options: [(false, "وجه الرسالة", "card-message"), (true, "وجه الشعار", "card-logo")], selection: $showsFront).padding(.horizontal, Space.group)
                    Text("ورق \(order.colour.cardColour) مع المبخرة \(order.colour.definite). قد تختلف ألوان الشاشة قليلًا عن المطبوع.")
                        .type(.note, Palette.quiet).multilineTextAlignment(.center)
                }
            }
            .padding(.horizontal, Space.margin).padding(.vertical, Space.close).frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if focus == nil {
                Button(action: save) { PricedLabel(title: order.card.isOn ? "احفظ الكرت" : "أضف الكرت", price: GiftCard.price) }
                    .buttonStyle(.main).accessibilityIdentifier("save-card")
                    .padding(.horizontal, Space.margin).padding(.vertical, Space.close).background(Palette.page)
            }
        }
        .background(Palette.page)
        .animation(Motion.choose, value: focus)
        .navigationTitle("كرت الإهداء").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if focus == nil {
                    Button("إغلاق", systemImage: "xmark") { dismiss() }.tint(Palette.ink)
                } else {
                    Button("تم") { focus = nil }.font(TextRole.label.font).accessibilityIdentifier("card-done")
                }
            }
        }
        .onAppear { draft.isOn = true }
        .onChange(of: draft.message) { isMissing = false }
        .onChange(of: focus) { if focus != nil { showsFront = false } }
    }

    private func save() {
        guard draft.problem == nil else {
            isMissing = true
            showsFront = false
            return
        }
        order.card = draft
        dismiss()
    }
}

enum CardLine: Hashable { case to, message, from }

extension BurnerColour {
    /// «البيج»
    var definite: String {
        switch self {
        case .gray: "الرمادية"
        case .beige: "البيج"
        case .white: "البيضاء"
        }
    }

    /// The printer's paper and ink, not the app's colours.
    var paper: Color {
        switch self {
        case .gray: Color(hex: 0xC8C4BD)
        case .beige: Color(hex: 0xD2C2AB)
        case .white: Color(hex: 0xEFE8DC)
        }
    }

    var paperInk: Color {
        switch self {
        case .gray: Color(hex: 0x2B2927)
        case .beige: Color(hex: 0x3A2618)
        case .white: Color(hex: 0x44271B)
        }
    }
}

/// 105 × 148 mm, message side and logo side. Its type is the printer's, so it scales with the card and not with the phone.
private struct CardPaper: View {
    @Binding var card: GiftCard
    let colour: BurnerColour
    let showsFront: Bool
    let isMissing: Bool
    var focus: FocusState<CardLine?>.Binding

    var body: some View {
        colour.paper.aspectRatio(105 / 148, contentMode: .fit)
            .shadow(color: Palette.ink.opacity(0.16), radius: 12, y: 8)
            .overlay {
                GeometryReader { space in
                    let unit = space.size.width / 210
                    ZStack {
                        logoSide(unit).opacity(showsFront ? 1 : 0).accessibilityHidden(!showsFront)
                        messageSide(unit).opacity(showsFront ? 0 : 1).accessibilityHidden(showsFront).allowsHitTesting(!showsFront)
                    }
                    .frame(width: space.size.width, height: space.size.height)
                }
            }
            .foregroundStyle(colour.paperInk)
            .animation(Motion.still, value: showsFront)
    }

    private func logoSide(_ unit: CGFloat) -> some View {
        VStack(spacing: 24) {
            Image(.monogram).resizable().scaledToFit().frame(height: 84 * unit)
            Image(.wordmark).resizable().scaledToFit().frame(height: 14 * unit)
        }
        .accessibilityElement().accessibilityLabel("وجه الشعار")
    }

    private func messageSide(_ unit: CGFloat) -> some View {
        VStack(spacing: 0) {
            Image(.monogram).resizable().scaledToFit().frame(height: 26 * unit).padding(.bottom, Space.near).accessibilityHidden(true)
            name("إلى", $card.to, .to, unit)
            Spacer(minLength: Space.tight)
            zone(.message) {
                TextField("", text: $card.message, prompt: soon("المس هنا واكتب رسالتك"), axis: .vertical)
                    .font(.custom("Amiri-Regular", fixedSize: 17 * unit)).lineSpacing(2 * unit).lineLimit(1...5)
                    .multilineTextAlignment(.center).minimumScaleFactor(0.5).focused(focus, equals: .message)
                    .accessibilityLabel("رسالة الكرت").accessibilityIdentifier("card-text")
            }
            Spacer(minLength: Space.tight)
            name("من", $card.from, .from, unit)
        }
        .padding(.horizontal, Space.inner).padding(.vertical, Space.margin)
    }

    private func name(_ label: String, _ text: Binding<String>, _ line: CardLine, _ unit: CGFloat) -> some View {
        zone(line) {
            VStack(spacing: 0) {
                Text(label).font(.custom("Rubik-Light", fixedSize: 10 * unit)).opacity(0.8).accessibilityHidden(true)
                TextField("", text: text, prompt: soon("الاسم، اختياري"))
                    .font(.custom("Amiri-Regular", fixedSize: 16 * unit)).multilineTextAlignment(.center).submitLabel(.done)
                    .focused(focus, equals: line).accessibilityLabel(label == "إلى" ? "إلى من" : "من المرسل")
            }
        }
        .frame(maxWidth: 200 * unit)
    }

    private func soon(_ text: String) -> Text { Text(text).foregroundStyle(colour.paperInk.opacity(0.8)) }

    private func zone(_ line: CardLine, @ViewBuilder content: () -> some View) -> some View {
        let isOn = focus.wrappedValue == line, isBad = isMissing && line == .message
        let isEmpty = line == .to ? card.to.isEmpty : line == .from ? card.from.isEmpty : card.message.isEmpty
        let shape = RoundedRectangle(cornerRadius: Radius.small)
        return content().autocorrectionDisabled()
            .padding(.horizontal, Space.near).padding(.vertical, Space.tight).frame(minHeight: Size.touch)
            .background(isOn || isBad ? Palette.page.opacity(0.3) : .clear, in: shape)
            .overlay {
                shape.strokeBorder(isBad ? Palette.error : isOn ? Palette.action : isEmpty ? colour.paperInk.opacity(0.45) : .clear, lineWidth: isOn || isBad ? 2 : 1)
            }
            .contentShape(shape)
            .onTapGesture { focus.wrappedValue = line }
    }
}
