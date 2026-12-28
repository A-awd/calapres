import SwiftUI

/// What a customer asks before paying a shop for the first time, answered with what the store itself says and nothing else.
struct Fact: Identifiable {
    let symbol: String
    let title: String
    let text: String
    var opensWhatsApp = false
    var id: String { title }

    static let payment = Fact(symbol: "creditcard", title: "ادفع بالطريقة التي تعرفها", text: Contact.payment)
    static let ask = Fact(symbol: "message", title: "اسأل قبل أن تشتري", text: "واتساب \(Contact.leftToRight(Contact.phone))", opensWhatsApp: true)

    static func perfume(isSourced: Bool) -> [Fact] {
        [Fact(symbol: "truck.box", title: "الشحن مجاني داخل السعودية", text: isSourced ? "نؤمّن الزجاجة بعد طلبك، ثم نشحنها إليك." : "لكل طلب."),
         Fact(symbol: "arrow.uturn.backward", title: "استرجاع خلال 7 أيام", text: "إذا لم يُستخدم العطر."), payment, ask]
    }

    static func burner(isEngraved: Bool) -> [Fact] {
        isEngraved
            ? [Fact(symbol: "truck.box", title: "الشحن مجاني داخل السعودية", text: "تصلك خلال 14 يومًا من تأكيد الحجز."),
               Fact(symbol: "arrow.uturn.backward", title: "ما حُفر لك لا يُسترجع", text: "إن وصلك فيه عيب فراسلنا لنعالجه."), payment, ask]
            : [Fact(symbol: "truck.box", title: "الشحن مجاني داخل السعودية", text: "لكل طلب."),
               Fact(symbol: "arrow.uturn.backward", title: "استرجاع خلال 7 أيام", text: "إذا لم تُستخدم المبخرة."), payment, ask]
    }
}

struct FactRows: View {
    @Environment(\.openURL) private var openURL
    let facts: [Fact]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(facts) { fact in
                if fact.opensWhatsApp {
                    Button { openURL(Contact.whatsApp) } label: { row(fact) }.buttonStyle(PressableStyle())
                } else {
                    row(fact).accessibilityElement(children: .combine)
                }
                Rule()
            }
        }
    }

    private func row(_ fact: Fact) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: fact.symbol).font(.system(size: 19)).frame(width: 26, height: 25).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(fact.title).type(.item)
                Text(verbatim: fact.text).type(.support, Palette.quiet)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Palette.ink).multilineTextAlignment(.leading).padding(.vertical, Space.inner).contentShape(.rect)
    }
}

/// «ممّن تشتري»: who sells, how to reach them, and how to pay.
struct SellerSection: View {
    @Environment(\.openURL) private var openURL
    var isDark = false
    var showsPolicies = true
    @State private var page: InfoPage?

    private var ink: Color { isDark ? Palette.nightInk : Palette.ink }
    private var quiet: Color { isDark ? Palette.nightQuiet : Palette.quiet }
    private var rule: Rule { Rule(colour: isDark ? Palette.nightRule : Palette.rule) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("ممّن تشتري").type(.banner, ink).accessibilityAddTraits(.isHeader)
            Text("كالابريز متجر سعودي للمباخر والعطور.").type(.body, quiet).padding(.top, 6).padding(.bottom, Space.near)
            rule
            row("الرقم الوطني الموحد", Contact.nationalNumber).accessibilityElement(children: .combine)
            Button { openURL(Contact.whatsApp) } label: { row("واتساب", Contact.phone) }.buttonStyle(PressableStyle())
            Button { openURL(Contact.mail) } label: { row("البريد", Contact.address) }.buttonStyle(PressableStyle())
            row("الدفع", Contact.payment).accessibilityElement(children: .combine)
            if showsPolicies {
                FlowLayout(spacing: 0) {
                    ForEach([InfoPage.shipping, .refund, .privacy, .terms]) { item in
                        Button { page = item } label: {
                            Text(item == .terms ? "الشروط" : item.title).underline().type(.supportStrong, ink).frame(minWidth: Size.touch, minHeight: Size.touch, alignment: .leading).padding(.trailing, 22)
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                .padding(.top, Space.near)
            }
        }
        .padding(.horizontal, Space.margin)
        .sheet(item: $page) { InfoSheet(page: $0) }
    }

    private func row(_ title: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.close) {
                    Text(title).type(.body, ink).fixedSize()
                    Spacer(minLength: 0)
                    Text(verbatim: value).type(.item, ink).environment(\.layoutDirection, .leftToRight).fixedSize()
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).type(.body, ink)
                    Text(verbatim: value).type(.item, ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, Space.inner).contentShape(.rect)
            rule
        }
    }
}
