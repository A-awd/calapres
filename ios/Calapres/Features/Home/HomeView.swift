import SwiftUI

struct HomeView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(Router.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 44) {
                hero
                CatalogGate {
                    burners.padding(.horizontal, 14)
                    curated.padding(.horizontal, 14)
                }
                families.padding(.horizontal, 14)
            }
            .padding(.bottom, 40)
        }
        .refreshable { await store.refresh(force: true) }
        .maisonBar()
    }

    private var hero: some View {
        HeroFilm()
            .containerRelativeFrame(.horizontal)
            .containerRelativeFrame(.vertical) { height, _ in height * 0.86 }
            .clipped()
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .top, endPoint: .bottom).frame(height: 160).allowsHitTesting(false)
            }
            .overlay(alignment: .bottomTrailing) {
                Button { router.open(.burners) } label: {
                    Text("تسوق المباخر").font(.rubik(17)).foregroundStyle(.white).padding(.bottom, 5)
                        .overlay(alignment: .bottom) { Rectangle().fill(.white).frame(height: 1) }
                        .frame(minHeight: 44)
                }
                .buttonStyle(PressableStyle()).padding(20)
            }
    }

    private var burners: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeading(title: "مجموعة المباخر", linkTitle: "كل المباخر") { router.open(.burners) }
            HStack(alignment: .top, spacing: 10) {
                ForEach(store.catalog.burners) { burner in
                    Button { router.open(.product(burner.handle)) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            ProductPhoto(product: burner, width: 125, plays: true)
                            Text(burner.colourName).font(.rubik(15)).padding(.top, 5)
                            if let price = burner.plainVariant?.price { Text(price.formatted).font(.rubik(14, .medium)) }
                        }
                        .foregroundStyle(Palette.ink).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("burner-\(burner.burnerColour?.rawValue ?? "")")
                }
            }
        }
    }

    private var curated: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeading(title: "مختارات العطور", linkTitle: "كل العطور") { router.open(.perfumes(PerfumeFilter())) }
            ProductGrid(products: Array(store.catalog.perfumes.prefix(6)))
        }
    }

    private var families: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionHeading(title: "تسوّق حسب العائلة العطرية")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(ScentFamily.allCases) { family in
                    Button { router.open(.perfumes(PerfumeFilter(family: family))) } label: {
                        Palette.photo
                            .aspectRatio(960 / 1192, contentMode: .fit)
                            .overlay { StoreImage(url: StudioMedia.family(family), width: 190, contentMode: .fill) }
                            .clipped()
                            .overlay(alignment: .bottomLeading) {
                                Text(family.title).font(.rubik(17)).foregroundStyle(Palette.ink).padding(14)
                            }
                    }
                    .buttonStyle(PressableStyle())
                    .accessibilityLabel(family.title)
                }
            }
        }
    }
}
