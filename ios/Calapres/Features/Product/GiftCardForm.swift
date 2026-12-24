import SwiftUI

struct GiftCardForm: View {
    @Binding var card: GiftCard
    let colour: BurnerColour
    @State private var showsFront = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Toggle(isOn: $card.isOn.animation(.easeInOut(duration: 0.2))) {
                HStack(spacing: 6) {
                    Text("أضف كرت إهداء").foregroundStyle(Palette.engravingInk)
                    Text(verbatim: "— \(GiftCard.price.formatted)").foregroundStyle(Palette.engravingLine)
                }
                .font(.rubik(16)).padding(.top, 2)
            }
            .toggleStyle(CheckboxStyle())
            .accessibilityIdentifier("gift-card")
            if card.isOn {
                Button { withAnimation(.easeInOut(duration: 0.5)) { showsFront.toggle() } } label: {
                    CardPreview(card: card, colour: colour, showsFront: showsFront).frame(width: 210).frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("معاينة كرت الإهداء، اضغط لقلب الكرت")
                FormField(title: "إلى", hint: "(اختياري)", text: $card.to)
                FormField(title: "رسالتك", placeholder: "تُطبع على الكرت كما تكتبها", text: $card.message, lines: 3, limit: GiftCard.maxMessageLength)
                FormField(title: "من", hint: "(اختياري)", text: $card.from)
                Text("ألوان الشاشة وملمس الطباعة قد يختلفان قليلًا عن الكرت المطبوع.").font(.rubik(13, relativeTo: .caption)).foregroundStyle(Palette.engravingLine)
            }
        }
        .padding(16)
        .background(Palette.engravingGround.opacity(0.45))
        .onChange(of: card) { if showsFront { withAnimation { showsFront = false } } }
    }
}

/// The printed card (105 × 148 mm): message side and logo side.
private struct CardPreview: View {
    let card: GiftCard
    let colour: BurnerColour
    let showsFront: Bool

    var body: some View {
        ZStack {
            face { front }.opacity(showsFront ? 1 : 0).rotation3DEffect(.degrees(showsFront ? 0 : -180), axis: (0, 1, 0), perspective: 0.4)
            face { back }.opacity(showsFront ? 0 : 1).rotation3DEffect(.degrees(showsFront ? 180 : 0), axis: (0, 1, 0), perspective: 0.4)
        }
        .foregroundStyle(ink)
    }

    private var front: some View {
        VStack(spacing: 18) {
            Image(.monogram).resizable().scaledToFit().frame(height: 84)
            Image(.wordmark).resizable().scaledToFit().frame(width: 104)
        }
    }

    private var back: some View {
        VStack(spacing: 10) {
            Image(.monogram).resizable().scaledToFit().frame(height: 26)
            name("إلى", card.to)
            Spacer(minLength: 0)
            Text(card.message.isEmpty ? "رسالتك تظهر هنا" : card.message)
                .font(.custom("Amiri-Regular", fixedSize: 17)).lineSpacing(3).multilineTextAlignment(.center).minimumScaleFactor(0.5)
                .opacity(card.message.isEmpty ? 0.55 : 1)
            Spacer(minLength: 0)
            name("من", card.from)
        }
        .padding(18)
    }

    @ViewBuilder private func name(_ label: String, _ value: String) -> some View {
        if !value.trimmingCharacters(in: .whitespaces).isEmpty {
            VStack(spacing: 0) {
                Text(label).font(.custom("Rubik-Light", fixedSize: 10)).opacity(0.78)
                Text(value).font(.custom("Amiri-Regular", fixedSize: 16)).lineLimit(1).minimumScaleFactor(0.6)
            }
        }
    }

    private func face(@ViewBuilder content: () -> some View) -> some View {
        paper.aspectRatio(105 / 148, contentMode: .fit).overlay(content: content).shadow(color: .black.opacity(0.14), radius: 10, y: 5)
    }

    private var paper: Color {
        switch colour {
        case .gray: Color(hex: 0xC8C4BD)
        case .beige: Color(hex: 0xD2C2AB)
        case .white: Color(hex: 0xEFE8DC)
        }
    }

    private var ink: Color {
        switch colour {
        case .gray: Color(hex: 0x2B2927)
        case .beige: Color(hex: 0x3A2618)
        case .white: Color(hex: 0x44271B)
        }
    }
}
