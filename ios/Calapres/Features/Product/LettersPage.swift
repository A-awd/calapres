import SwiftUI

/// A close look at the words before they are engraved, letter by letter.
struct LettersPage: View {
    @Environment(BurnerOrder.self) private var order
    @Environment(\.dismiss) private var dismiss
    @State private var height: CGFloat = 420

    var body: some View {
        page.presentationDetents([.height(max(320, height))]).presentationDragIndicator(.visible).presentationBackground(Palette.page)
    }

    private var page: some View {
        FittedPage { height = $0 } content: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Space.close) {
                    Text("راجع الحروف").type(.heading).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    Button { dismiss() } label: { BarIcon(symbol: "xmark").foregroundStyle(Palette.ink) }.buttonStyle(PressableStyle()).accessibilityLabel("إغلاق").padding(.trailing, -11)
                }
                .padding(.top, Space.group)
                Text(review.text).font(.custom("CalapresText-Medium", size: review.letters == nil ? 34 : 52, relativeTo: .largeTitle)).foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center).minimumScaleFactor(0.5).frame(maxWidth: .infinity).padding(.top, Space.inner).padding(.bottom, Space.close)
                if let letters = review.letters { LettersTable(letters: letters) } else { watched }
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: review.summary).type(.item)
                    Text("هذه مراجعة للنص فقط. شكل الحفر يرسمه مصمم كالابريز بعد الطلب.").type(.body, Palette.quiet)
                }
                .padding(.vertical, Space.inner)
            }
        } footer: {
            Button("النص صحيح") { dismiss() }.buttonStyle(.main).accessibilityIdentifier("letters-done")
        }
    }

    private var review: LetterReview { LetterReview(order.engraving.text) }

    /// Longer words are not taken apart; the letters that are easy to mistake are listed.
    @ViewBuilder private var watched: some View {
        if !review.watches.isEmpty {
            VStack(spacing: 0) {
                Rule()
                ForEach(review.watches, id: \.self) { watch in
                    HStack(spacing: Space.close) {
                        Text(watch.letter).font(.custom("CalapresText-Medium", size: 26, relativeTo: .title)).foregroundStyle(Palette.ink).frame(minWidth: 48, alignment: .leading)
                        Text(watch.hint).type(.support, Palette.quiet)
                        Spacer(minLength: Space.near)
                        Text(watch.word).type(.item)
                    }
                    .frame(minHeight: 48).accessibilityElement(children: .combine)
                    Rule()
                }
            }
        }
    }
}

/// The word's letters side by side, each over its own name.
private struct LettersTable: View {
    let letters: [LetterReview.Letter]
    @ScaledMetric(relativeTo: .largeTitle) private var textScale = 1.0

    var body: some View {
        // Beyond this the letters would no longer fit side by side.
        let scale = min(textScale, 1.25)
        VStack(spacing: 0) {
            Rule()
            HStack(spacing: 0) {
                ForEach(letters.indices, id: \.self) { index in
                    if index > 0 { Rectangle().fill(Palette.rule).frame(width: 1) }
                    VStack(spacing: 0) {
                        Text(String(letters[index].character)).font(.custom("CalapresText-Medium", fixedSize: 32 * scale)).foregroundStyle(Palette.ink)
                        Text(letters[index].name).font(.custom("CalapresText-Regular", fixedSize: 14 * scale)).foregroundStyle(Palette.quiet).lineLimit(2).minimumScaleFactor(0.65).multilineTextAlignment(.center)
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, Space.close).padding(.horizontal, 2).frame(maxWidth: .infinity)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Rule()
        }
        .accessibilityElement().accessibilityLabel(letters.map(\.name).joined(separator: "، "))
    }
}
