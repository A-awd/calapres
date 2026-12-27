import CoreText
import SwiftUI

/// A close look at the words before they are engraved, letter by letter.
struct LettersPage: View {
    @Environment(BurnerOrder.self) private var order
    @Environment(\.dismiss) private var dismiss
    @State private var height: CGFloat = 420

    var body: some View {
        NavigationStack { page }.presentationDetents([.height(max(320, height))])
    }

    private var page: some View {
        FittedPage { height = $0 } content: {
            VStack(alignment: .leading, spacing: Space.margin) {
                if let letters = review.letters { LettersProof(text: review.text, letters: letters) } else { watched }
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: review.summary).type(.support)
                    Text("هذه مراجعة للنص فقط. شكل الحفر يرسمه مصمم كالابريز بعد الطلب.").type(.support, Palette.quiet)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(Space.inner)
                .background(Palette.field, in: .rect(cornerRadius: Radius.tile))
            }
            .padding(.vertical, Space.close)
        } footer: {
            Button("النص صحيح") { dismiss() }.buttonStyle(.main).padding(.top, Space.near).accessibilityIdentifier("letters-done")
        }
        .navigationTitle("راجع الحروف").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("إغلاق", systemImage: "xmark") { dismiss() }.tint(Palette.ink) } }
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
