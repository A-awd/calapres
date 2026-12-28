import SwiftUI

/// The shop's front: a burner in the campaign's light, the perfumes, one perfume up close, the burners, and who the customer buys from.
struct HomeView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(BurnerOrder.self) private var order
    @Environment(Router.self) private var router

    var body: some View {
        PhotoPage(place: .tab(.home), ground: Color(hex: 0x2A2A2B), foot: 210) { min($0.width * 690 / 402, $0.height * 0.87) } picture: {
            hero
        } words: {
            VStack(alignment: .leading, spacing: 0) {
                Promises()
                SavedCatalogNotice().padding(.horizontal, Space.margin)
                perfumes
                closeUp
                burners
                ShotPicture(.seller).aspectRatio(402 / 260, contentMode: .fit)
                    .overlay(alignment: .bottom) { LinearGradient(colors: [Palette.night.opacity(0), Palette.night], startPoint: .top, endPoint: .bottom).frame(height: 118) }
                    .padding(.top, 50)
                SellerSection(isDark: true).padding(.top, 14).padding(.bottom, 26).frame(maxWidth: .infinity).background(Palette.night)
            }
        } bar: { _ in
            Button { router.search() } label: { BarIcon(symbol: "magnifyingglass") }
                .buttonStyle(PressableStyle()).accessibilityLabel("بحث").accessibilityIdentifier("search")
            Spacer(minLength: 0)
            Image(.wordmark).resizable().scaledToFit().frame(height: 19).accessibilityLabel("كالابريز")
            Spacer(minLength: 0)
            CartMark()
        }
        .refreshable { await store.refresh(force: true) }
    }

    private func price(_ colour: BurnerColour?) -> String? {
        let burners = colour.map { [store.catalog.burner($0)].compactMap { $0 } } ?? store.catalog.burners
        return burners.compactMap { $0.plainVariant?.price }.min { $0.amount < $1.amount }?.formatted
    }

    // MARK: The first photograph

    private var hero: some View {
        ShotPicture(.hero)
            .background(Color(hex: 0x2A2A2B))
            .overlay(alignment: .top) { LinearGradient(colors: [Palette.nightEnd.opacity(0.72), Palette.nightEnd.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 190) }
            .overlay(alignment: .bottom) {
                LinearGradient(stops: [.init(color: Palette.nightEnd.opacity(0), location: 0), .init(color: Palette.nightEnd.opacity(0.86), location: 0.42), .init(color: Palette.nightEnd, location: 0.7)],
                               startPoint: .top, endPoint: .bottom).frame(height: 270)
            }
            .overlay(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("مبخرة باسم تختاره").type(.title, Palette.page).accessibilityAddTraits(.isHeader)
                    Text(verbatim: "من \(price(nil) ?? "000 ر.س")، وتوصيلها مجاني داخل السعودية").type(.body, Color(hex: 0xE9E5E1))
                        .redacted(reason: price(nil) == nil ? .placeholder : []).padding(.top, Space.near).padding(.bottom, Space.inner)
                    Button("تسوّق المباخر") { router.shop(.burners) }.buttonStyle(.main(.light)).accessibilityIdentifier("shop-burners")
                }
                .padding(.horizontal, Space.margin).padding(.bottom, 26)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            }
    }

    // MARK: The perfumes

    private var perfumes: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHead(title: "العطور", link: "كل العطور", id: "all-perfumes") { router.shop(.perfumes) }.padding(.top, 38)
            if !store.isEmpty {
                houses
                ProductGrid(products: Array(store.catalog.perfumes.filter { $0.isAvailable && $0.kind == .perfume }.prefix(4)), showsHearts: false)
            } else if store.failure != nil, !store.isLoading {
                ShopFailure()
            } else {
                WaitingGrid(count: 4).padding(.top, Space.margin)
            }
        }
    }

    private var houses: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 26) {
                ForEach(store.catalog.perfumes.filter { $0.kind == .perfume }.houses, id: \.self) { house in
                    Button { router.shop(.perfumes, PerfumeFilter(house: house)) } label: {
                        Text(verbatim: house.replacingOccurrences(of: "'", with: "’")).font(.custom("BodoniModa-Regular", size: 19, relativeTo: .headline))
                            .foregroundStyle(Palette.ink).frame(minWidth: Size.touch, minHeight: Size.touch)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, Space.margin)
        }
        .scrollIndicators(.hidden).padding(.top, Space.tight).padding(.bottom, Space.close)
    }

    @ViewBuilder private var closeUp: some View {
        if let perfume = store.catalog.product(handle: "atelier-des-ors-lune-feline"), perfume.isAvailable {
            Button { router.open(.perfume(perfume)) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Image(.sceneLuneFeline).resizable().scaledToFit().accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(perfume.houseLatin).type(.latin)
                        HStack(spacing: Space.close) {
                            Text(perfume.editionTitle).type(.banner)
                            Spacer(minLength: 0)
                            Text("شاهد العطر").underline().type(.supportStrong)
                        }
                    }
                    .padding(.horizontal, Space.margin).padding(.top, 18)
                }
            }
            .buttonStyle(PressableStyle()).accessibilityElement(children: .combine).padding(.top, 44)
        }
    }

    // MARK: The burners

    private var burners: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHead(title: "المباخر", link: "كل المباخر", id: "all-burners") { router.shop(.burners) }.padding(.top, 52)
            HStack(alignment: .top, spacing: 2) {
                burner(.beige)
                burner(.white)
            }
            .padding(.top, Space.inner)
            Button { open(.gray) } label: { Text("وتتوفر بالرمادي أيضًا.").type(.support, Palette.quiet).frame(minHeight: Size.touch) }
                .buttonStyle(PressableStyle()).accessibilityIdentifier("burner-gray").padding(.horizontal, Space.margin)
        }
    }

    private func burner(_ colour: BurnerColour) -> some View {
        Button { open(colour) } label: {
            VStack(alignment: .leading, spacing: 0) {
                ShotPicture(colour.upright).frame(height: 290)
                VStack(alignment: .leading, spacing: 0) {
                    Text(colour.title).type(.item)
                    Text(verbatim: "من \(price(colour) ?? "000 ر.س")").type(.support, Palette.quiet).redacted(reason: price(colour) == nil ? .placeholder : [])
                }
                .padding(.horizontal, Space.margin).padding(.top, Space.close)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .combine).accessibilityIdentifier("burner-\(colour.rawValue)")
    }

    private func open(_ colour: BurnerColour) {
        order.colour = colour
        router.open(.burner)
    }
}

/// Three short answers right under the first photograph.
private struct Promises: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.close)) : AnyLayout(HStackLayout(alignment: .top, spacing: 0))
        VStack(spacing: 0) {
            layout {
                promise("شحن مجاني", "لكل طلب داخل السعودية")
                line
                promise("استرجاع 7 أيام", "إلا ما حُفر لك")
                line
                promise("نرد عليك", "بالواتساب")
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Space.margin).padding(.vertical, 18)
            Rule()
        }
    }

    @ViewBuilder private var line: some View {
        if typeSize < .xxLarge { Rectangle().fill(Palette.rule).frame(width: 1).padding(.horizontal, Space.close) }
    }

    private func promise(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).type(.supportStrong)
            Text(text).type(.note, Palette.quiet)
        }
        .lineLimit(typeSize < .xxLarge ? 1 : nil).minimumScaleFactor(0.8).accessibilityElement(children: .combine)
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
