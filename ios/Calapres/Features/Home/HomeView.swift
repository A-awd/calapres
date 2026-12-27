import SwiftUI

/// The shop's front: search, the burners, the perfumes, and what customers ask before ordering.
struct HomeView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(BurnerOrder.self) private var order
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SavedCatalogNotice()
                banner.padding(.top, Space.tight)
                SectionHead(title: "المباخر", link: "عرض الكل", id: "all-burners") { router.shop(.burners) }.padding(.top, 14)
                burners
                SectionHead(title: "العطور", link: "عرض الكل", id: "all-perfumes") { router.shop(.perfumes) }.padding(.top, 14)
                if !store.isEmpty {
                    ProductGrid(products: Array(store.catalog.perfumes.filter { $0.isAvailable && $0.kind == .perfume }.prefix(6)))
                } else if store.failure != nil, !store.isLoading {
                    ShopFailure().padding(.horizontal, -Space.margin)
                } else {
                    WaitingGrid(count: 4)
                }
                BeforeOrdering().padding(.top, Space.section)
            }
            .padding(.horizontal, Space.margin).padding(.bottom, Space.group)
        }
        .background(Palette.page)
        .refreshable { await store.refresh(force: true) }
        .pinnedHead {
            VStack(spacing: Space.tight) {
                Image(.wordmark).resizable().scaledToFit().frame(height: 20).foregroundStyle(Palette.ink).frame(height: Size.touch).accessibilityLabel("كالابريز")
                SearchField()
            }
        }
    }

    private func price(_ colour: BurnerColour?) -> String? {
        let burners = colour.map { [store.catalog.burner($0)].compactMap { $0 } } ?? store.catalog.burners
        return burners.compactMap { $0.plainVariant?.price }.min { $0.amount < $1.amount }?.formatted
    }

    private func open(_ colour: BurnerColour) {
        order.colour = colour
        router.open(.burner)
    }

    private var banner: some View {
        let words = VStack(alignment: .leading, spacing: 0) {
            Text("مبخرة\nعليها اسمك").type(.title).accessibilityLabel("مبخرة عليها اسمك").accessibilityAddTraits(.isHeader)
            Text(verbatim: "من \(price(nil) ?? "000 ر.س")").type(.support).redacted(reason: price(nil) == nil ? .placeholder : [])
            Button { open(.beige) } label: {
                Text("اطلبها الآن").font(TextRole.supportStrong.font).foregroundStyle(Palette.page).padding(.horizontal, Space.margin).frame(minHeight: Size.touch)
                    .background(Palette.action, in: .rect(cornerRadius: Radius.main))
            }
            .buttonStyle(PressableStyle()).accessibilityIdentifier("order-burner").padding(.top, Space.close)
        }
        let picture = BurnerPicture(colour: .beige).accessibilityHidden(true)
        return Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Space.close) { words; picture }
            } else {
                HStack(spacing: 0) {
                    words.layoutPriority(1)
                    Spacer(minLength: 0)
                    picture.frame(maxWidth: 212).padding(.trailing, -10)
                }
            }
        }
        .padding(.horizontal, Space.margin).padding(.vertical, Space.margin).frame(maxWidth: .infinity, minHeight: 196)
        .background(Palette.sand, in: .rect(cornerRadius: Radius.banner))
        .contentShape(.rect).onTapGesture { open(.beige) }
    }

    private var burners: some View {
        HStack(alignment: .top, spacing: 10) {
            ForEach(BurnerColour.shown, id: \.self) { colour in
                Button { open(colour) } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        Palette.photo.overlay { BurnerPicture(colour: colour).padding(6) }.frame(height: 92).clipShape(.rect(cornerRadius: Radius.tile))
                        Text(colour.title).type(.supportStrong).padding(.top, 6)
                        Text(price(colour) ?? "000 ر.س").type(.note, Palette.quiet).redacted(reason: price(colour) == nil ? .placeholder : [])
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(PressableStyle())
                .accessibilityElement(children: .combine).accessibilityIdentifier("burner-\(colour.rawValue)")
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// What a customer asks before ordering, answered with what the store itself says.
private struct BeforeOrdering: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHead(title: "قبل أن تطلب")
            fact("shippingbox", "الشحن مجاني", "داخل السعودية لكل طلب.")
            fact("clock", "المبخرة بالحفر", "تصلك خلال 14 يومًا من تأكيد الحجز.")
            Rule()
            AskOnWhatsApp(title: "اسألنا في واتساب").frame(maxWidth: .infinity, minHeight: 56)
            Rule()
        }
    }

    private func fact(_ symbol: String, _ title: String, _ text: String) -> some View {
        VStack(spacing: 0) {
            Rule()
            HStack(spacing: Space.close) {
                Image(systemName: symbol).font(.system(size: 20)).foregroundStyle(Palette.action).frame(width: 32).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).type(.item)
                    Text(text).type(.support, Palette.quiet)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, Space.close)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Said over a list that is only what the phone kept.
struct SavedCatalogNotice: View {
    @Environment(CatalogStore.self) private var store

    var body: some View {
        if let failure = store.failure, !store.isEmpty {
            Message(symbol: failure == .offline ? "wifi.slash" : "exclamationmark.circle", title: failure == .offline ? "لا يوجد اتصال" : "المتجر لا يستجيب الآن",
                    text: "نعرض آخر ما حُفظ على جوالك.", link: store.isLoading ? nil : "أعد المحاولة") { Task { await store.refresh(force: true) } }
                .padding(.vertical, Space.near)
        }
    }
}

/// Nothing kept on the phone yet, and nothing can be fetched.
struct ShopFailure: View {
    @Environment(CatalogStore.self) private var store

    var body: some View {
        if store.failure == .offline {
            Notice(symbol: "wifi.slash", title: "العطور تحتاج اتصالًا أول مرة", text: "بعد أول تحميل نحفظها على جوالك، فتفتح معك بلا إنترنت.", button: "أعد المحاولة", action: retry)
        } else {
            Notice(symbol: "exclamationmark.circle", title: "المتجر لا يستجيب الآن", text: "العطل عندنا غالبًا. حاول بعد قليل، وسلتك محفوظة.", button: "أعد المحاولة", asksPerson: true, action: retry)
        }
    }

    private func retry() { Task { await store.refresh(force: true) } }
}
