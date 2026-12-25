import SwiftUI

/// The first tab: the burner in the hand, and one place to touch.
struct StartView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(BurnerOrder.self) private var order
    @Environment(Router.self) private var router
    @State private var viewed: BurnerColour?

    var body: some View {
        @Bindable var order = order
        GeometryReader { space in
            let screen = CGSize(width: space.size.width, height: space.size.height + space.safeAreaInsets.top + space.safeAreaInsets.bottom)
            let opening = screen.height - 130
            ScrollView {
                VStack(spacing: 0) {
                    hero(width: screen.width, height: opening, top: space.safeAreaInsets.top)
                    other(.white, screen: screen.width, height: 572, tag: 236, PhotoPlace(x: -34, y: -262, width: 470))
                    other(.gray, screen: screen.width, height: 538, tag: 144, PhotoPlace(x: -140, y: -110, width: 560))
                    BeforeOrdering()
                        .onGeometryChange(for: Bool.self) { $0.frame(in: .global).minY > 90 } action: { router.isOverPhoto = $0 }
                }
            }
            .background(Palette.page)
            .ignoresSafeArea(.container, edges: .top)
            .withoutTopVeil()
            .refreshable { await store.refresh(force: true) }
            .accessibilityHidden(order.isOpen)
            // An overlay, because the stage is as tall as the screen and must not stretch the page past its end.
            .overlay(alignment: .top) {
                BurnerStage(screen: screen, top: space.safeAreaInsets.top, openingHeight: opening)
                    .frame(width: screen.width, height: screen.height)
                    .ignoresSafeArea()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Image(.wordmark).resizable().scaledToFit().frame(height: 17).foregroundStyle(showsPhoto ? Palette.page : Palette.ink)
                    .opacity(order.isOpen ? 0 : 1).accessibilityLabel("كالابريز")
            }
        }
        // The clock over the photograph turns white with the window, see RootView.
        .toolbarBackground(Palette.page, for: .navigationBar)
        .toolbarBackground(showsPhoto ? .hidden : .visible, for: .navigationBar)
        .sheet(isPresented: $order.isOpen, onDismiss: { order.sheetTop = .infinity }) { EngravingSheet().environment(\.colorScheme, .light).preferredColorScheme(.light) }
        .fullScreenCover(item: $viewed) { PhotoViewer(first: $0) }
    }

    private var showsPhoto: Bool { router.isOverPhoto || order.isOpen }

    // MARK: The opening photograph

    private func hero(width: CGFloat, height: CGFloat, top: CGFloat) -> some View {
        let place = PhotoPlace.opening(screen: width, height: height)
        let focus = PhotoFocus.of(.beige)
        let name = CGPoint(x: place.x + focus.centre.x * place.width, y: place.y + focus.centre.y * place.width * focus.aspect)
        return ZStack(alignment: .topLeading) {
            PlacedPhoto(colour: .beige, place: place)
            LinearGradient(stops: [.init(color: Palette.night.opacity(0.55), location: 0), .init(color: .clear, location: 0.27)], startPoint: .top, endPoint: .bottom)
            LinearGradient(stops: [.init(color: Palette.night.opacity(0.88), location: 0), .init(color: Palette.night.opacity(0.6), location: 0.14), .init(color: .clear, location: 0.32)], startPoint: .bottom, endPoint: .top)
            Text("اسمك\nعلى\nمبخرتك").type(.hero, Palette.page).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityLabel("اسمك على مبخرتك").accessibilityAddTraits(.isHeader)
                .padding(.top, top + 8).padding(.horizontal, Space.margin)
            touchTheName(at: name, width: width)
            VStack(alignment: .leading, spacing: Space.close) {
                Spacer(minLength: 0)
                opening
            }
            .padding(.horizontal, Space.margin).padding(.bottom, 42)
        }
        .frame(width: width, height: height)
        .clipped()
    }

    private func touchTheName(at name: CGPoint, width: CGFloat) -> some View {
        Button { order.open(.beige) } label: {
            HStack(spacing: Space.near) {
                TouchRing()
                Text("المس الاسم").type(.supportStrong, Palette.page).lineLimit(1).dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .frame(minHeight: Size.touch)
            // The engraving itself is part of the target, not only the words beside it.
            .padding(.leading, 90).padding(.vertical, 44).contentShape(.rect)
        }
        .buttonStyle(PressableStyle())
        .accessibilityIdentifier("touch-name")
        .offset(x: name.x + 38 - 90, y: name.y + 9 - 66)
        .frame(width: width, alignment: .topLeading)
        .environment(\.layoutDirection, .leftToRight)
    }

    @ViewBuilder private var opening: some View {
        if let added = order.added {
            news("checkmark", "أُضيفت المبخرة إلى سلتك", added.isEmpty ? nil : "نص الحفر: \(added)")
            Button("افتح السلة") { router.show(.cart) }.buttonStyle(.main(.light)).accessibilityIdentifier("open-cart")
        } else {
            if store.failure == .offline {
                news("wifi.slash", "لا يوجد اتصال بالإنترنت", "اكتب الاسم الآن، ونكمل حين يعود الاتصال.")
            } else {
                offer
            }
            Button("اكتب الاسم") { order.open(.beige) }.buttonStyle(.main(.light)).accessibilityIdentifier("write-name")
        }
    }

    private var offer: some View {
        let price = store.catalog.burners.compactMap { $0.plainVariant?.price }.min { $0.amount < $1.amount }
        return Text(verbatim: "من \(price?.formatted ?? "000 ر.س")، والشحن مجاني داخل السعودية").type(.support, Palette.page)
            .redacted(reason: price == nil ? .placeholder : [])
    }

    private func news(_ symbol: String, _ title: String, _ text: String?) -> some View {
        HStack(alignment: .top, spacing: Space.close) {
            Image(systemName: symbol).font(.system(size: 18, weight: .medium)).foregroundStyle(Palette.page).frame(width: 24, height: 24).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).type(.supportStrong, Palette.page)
                if let text { Text(verbatim: text).type(.support, Palette.page) }
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: The other two colours

    /// Measures are drawn for a screen 402 points wide.
    private func other(_ colour: BurnerColour, screen: CGFloat, height: CGFloat, tag: CGFloat, _ drawn: PhotoPlace) -> some View {
        let scale = screen / 402
        return Button { viewed = colour } label: {
            PlacedPhoto(colour: colour, place: PhotoPlace(x: drawn.x * scale, y: drawn.y * scale, width: drawn.width * scale))
                .frame(width: screen, height: height * scale).clipped().contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("تكبير صورة المبخرة، \(colour.title)")
        .overlay(alignment: .topLeading) {
            Button { order.open(colour) } label: { PhotoTag(title: colour.name) }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("خصّص المبخرة، \(colour.title)")
                .accessibilityIdentifier("burner-\(colour.rawValue)")
                .padding(.leading, Space.margin).offset(y: tag * scale - Size.touch / 2)
        }
    }
}

private extension View {
    /// iOS 27 lays a pale veil over whatever scrolls under a bar, and the white clock is lost on it.
    @ViewBuilder func withoutTopVeil() -> some View {
        if #available(iOS 26, *) { scrollEdgeEffectHidden(true, for: .top) } else { self }
    }
}

/// What a customer asks before ordering, answered with what the store itself says.
private struct BeforeOrdering: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("قبل أن تطلب").type(.title).accessibilityAddTraits(.isHeader).padding(.bottom, Space.close)
            fact("الشحن", "مجاني داخل السعودية لكل طلب.")
            fact("موعد الوصول", "المبخرة بالحفر تصلك خلال 14 يومًا من تأكيد الحجز.")
            Question(title: "كيف يتم التخصيص؟", answer: "اختر طريقة واحدة: صورة، أو نص مع شرح اختياري، أو عبارة. تختار كالابريز التكوين الفني المناسب وتنفّذه بعد الطلب، وإذا تعذّر تنفيذ شيء نتواصل معك قبل الحفر.")
            Question(title: "هل المبخرة مناسبة للإهداء؟", answer: "نعم. المبخرة مصممة كهدية فاخرة، ويمكنك إضافة حفر الاسم أو الشعار لجعلها هدية شخصية.")
            Rule()
            ViewThatFits(in: .horizontal) {
                HStack { Text("سؤال آخر؟").type(.support); Spacer(); AskOnWhatsApp(title: "اسألنا في واتساب") }
                AskOnWhatsApp(title: "اسألنا في واتساب")
            }
            .frame(minHeight: 64)
        }
        .padding(.horizontal, Space.margin).padding(.top, Space.group).padding(.bottom, Space.group)
    }

    private func fact(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Rule().padding(.bottom, Space.inner)
            Text(title).type(.label)
            Text(text).type(.support, Palette.quiet).padding(.bottom, Space.inner)
        }
        .accessibilityElement(children: .combine)
    }
}
