import CoreText
import SwiftUI

/// The last look before the cart: exactly what will be engraved, and the customer's word that it is right.
struct ReviewPage: View {
    @Environment(CartStore.self) private var cart
    @Environment(BurnerOrder.self) private var order
    let measured: (CGFloat) -> Void
    @State private var misses = false

    var body: some View {
        @Bindable var order = order
        FittedPage(bar: 56, measured: measured) {
            VStack(alignment: .leading, spacing: Space.margin) {
                VStack(alignment: .leading, spacing: Space.margin) {
                    subject
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: check).type(.support)
                        Text(checkMore).type(.support, Palette.quiet)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(Space.inner)
                    .background(Palette.field, in: .rect(cornerRadius: Radius.field))
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: piece).type(.support)
                    Text("تصلك خلال 14 يومًا من تأكيد الحجز، والشحن مجاني داخل السعودية.").type(.support, Palette.quiet)
                }
                VStack(alignment: .leading, spacing: Space.tight) {
                    ConsentBox(isOn: $order.engraving.isConfirmed, text: order.engraving.method.consent, isMissing: misses)
                    if misses { ProblemNote(text: "ضع علامة على الإقرار لنضيف المبخرة.").padding(.leading, 36) }
                }
            }
            .padding(.top, Space.close).padding(.bottom, Space.near)
        } footer: {
            VStack(spacing: Space.inner) {
                if let failure = cart.failure { FailureMessage(failure: failure) }
                AddBurnerButton(title: "أضف إلى السلة") {
                    withAnimation(Motion.choose) { misses = !order.engraving.isConfirmed }
                    return order.engraving.isConfirmed
                }
            }
            .padding(.top, Space.near)
        }
        .navigationTitle(order.engraving.method.reviewTitle).navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("إغلاق", systemImage: "xmark") { order.close() }.tint(Palette.ink) } }
        .onChange(of: order.engraving.isConfirmed) { if order.engraving.isConfirmed { misses = false } }
        .onAppear { cart.clearFailure() }
    }

    @ViewBuilder private var subject: some View {
        switch order.engraving.method {
        case .upload:
            if let data = order.engraving.design?.data, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFit().padding(Space.margin).frame(maxWidth: .infinity).frame(height: 200)
                    .background(Palette.photo, in: .rect(cornerRadius: Radius.field)).accessibilityLabel("صورتك المرفقة")
            }
        case .phrase:
            Text(order.engraving.phrase?.text ?? "").type(.proof, Palette.engraved).lineLimit(2).minimumScaleFactor(0.5)
                .multilineTextAlignment(.center).frame(maxWidth: .infinity)
        case .text, .none:
            if let letters = review.letters {
                LettersProof(text: review.text, letters: letters)
            } else {
                watched
            }
        }
    }

    private var review: LetterReview { LetterReview(order.engraving.text) }

    /// Longer words are not taken apart; the letters that are easy to mistake are listed.
    private var watched: some View {
        VStack(alignment: .leading, spacing: Space.margin) {
            Text(review.text).type(.title, Palette.engraved).multilineTextAlignment(.center).frame(maxWidth: .infinity)
            if !review.watches.isEmpty {
                VStack(spacing: 0) {
                    ForEach(review.watches, id: \.self) { watch in
                        Rule()
                        HStack(spacing: Space.close) {
                            Text(watch.letter).type(.heading, Palette.engraved).frame(minWidth: 48, alignment: .leading)
                            Text(watch.hint).type(.support)
                            Spacer(minLength: Space.near)
                            Text(watch.word).type(.support, Palette.engraved)
                        }
                        .frame(minHeight: 48).accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private var check: String {
        switch order.engraving.method {
        case .phrase: "ستُحفر هذه العبارة كما هي."
        case .upload: "نرفع الصورة مع طلبك، ونحذف منها بيانات الموقع."
        case .text, .none: review.summary
        }
    }

    private var checkMore: String {
        let drawn = "شكل الحفر يرسمه مصمم كالابريز بعد الطلب."
        return order.engraving.method == .text ? "هذه مراجعة للنص فقط. " + drawn : drawn
    }

    private var piece: String {
        let burner = "مبخرة كالابريز، \(order.colour.title)"
        guard order.card.isOn else { return burner }
        return burner + "، ومعها كرت إهداء" + (order.card.people.map { " \($0.replacingOccurrences(of: "،", with: ""))" } ?? "")
    }
}

/// The word as written, each letter joined by a thread to its own name.
struct LettersProof: View {
    let text: String
    let letters: [LetterReview.Letter]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var textScale = 1.0
    @State private var isDrawn = false

    var body: some View {
        // Beyond this the letters would no longer fit side by side.
        let scale = min(textScale, 1.25)
        let wordHeight = 76 * scale, gap = 32.0, lettersHeight = 70 * scale
        GeometryReader { space in
            let width = space.size.width
            let natural = LettersProof.measure(text, size: 56 * scale)
            let size = natural.width > width ? 56 * scale * width / natural.width : 56 * scale
            let word = LettersProof.measure(text, size: size)
            let count = CGFloat(letters.count)
            let cell = min(84, (width - 4 * (count - 1)) / count)
            let first = (width + cell * count + 4 * (count - 1)) / 2 - cell / 2
            ZStack(alignment: .topLeading) {
                Text(text).font(.custom("Rubik-Medium", fixedSize: size)).foregroundStyle(Palette.engraved)
                    .lineLimit(1).fixedSize().frame(width: width, height: wordHeight)
                Path { path in
                    for index in letters.indices where index < word.centres.count {
                        let from = CGPoint(x: (width - word.width) / 2 + word.centres[index], y: wordHeight - 6)
                        let to = CGPoint(x: first - CGFloat(index) * (cell + 4), y: wordHeight + gap + 2)
                        path.move(to: from)
                        path.addCurve(to: to, control1: CGPoint(x: from.x, y: (from.y + to.y) / 2), control2: CGPoint(x: to.x, y: (from.y + to.y) / 2))
                    }
                }
                .trim(from: 0, to: isDrawn ? 1 : 0).stroke(Palette.engraved.opacity(0.38), lineWidth: 1)
                ForEach(letters.indices, id: \.self) { index in
                    VStack(spacing: 0) {
                        Text(String(letters[index].character)).font(.custom("Rubik-Medium", fixedSize: 34 * scale)).foregroundStyle(Palette.engraved)
                        Text(letters[index].name).font(.custom("Rubik-Regular", fixedSize: 13 * scale)).foregroundStyle(Palette.quiet).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center)
                    }
                    .frame(width: cell, height: lettersHeight, alignment: .top)
                    .offset(x: first - CGFloat(index) * (cell + 4) - cell / 2, y: wordHeight + gap)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .frame(height: wordHeight + gap + lettersHeight)
        .accessibilityElement()
        .accessibilityLabel(text)
        .accessibilityValue(letters.map(\.name).joined(separator: "، "))
        .onAppear {
            if reduceMotion { isDrawn = true } else { withAnimation(.easeInOut(duration: 0.55).delay(0.3)) { isDrawn = true } }
        }
    }

    /// The word's width, and where the middle of each letter falls, counted from the left.
    static func measure(_ text: String, size: CGFloat) -> (width: CGFloat, centres: [CGFloat]) {
        let font = UIFont(name: "Rubik-Medium", size: size) ?? .systemFont(ofSize: size)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [.font: font]))
        let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        var centres: [CGFloat] = [], place = 0
        for character in text {
            let next = place + String(character).utf16.count
            centres.append((CTLineGetOffsetForStringIndex(line, place, nil) + CTLineGetOffsetForStringIndex(line, next, nil)) / 2)
            place = next
        }
        return (width, centres)
    }
}
