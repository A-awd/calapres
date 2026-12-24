import SwiftUI

struct SectionHeading: View {
    let title: String
    var linkTitle: String?
    var action: () -> Void = {}

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.rubik(22, relativeTo: .title2)).foregroundStyle(Palette.ink).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 12)
            if let linkTitle {
                Button(action: action) {
                    HStack(spacing: 8) {
                        Text(linkTitle)
                        Image(systemName: "arrow.forward").font(.system(size: 13, weight: .light))
                    }
                    .font(.rubik(14, relativeTo: .subheadline)).foregroundStyle(Palette.ink).frame(minHeight: 44)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }
}

/// Square studio ground that every product picture sits on.
struct ProductPhoto: View {
    let product: Product
    let width: CGFloat
    var plays = false

    var body: some View {
        ZStack {
            Palette.photo
            if let url = product.primaryImageURL {
                layered(url)
            } else {
                VStack(spacing: 6) {
                    Text(product.vendor).font(.rubik(11)).textCase(.uppercase)
                    Text(product.latinTitle ?? product.title).font(.bodoni(20))
                }
                .foregroundStyle(Palette.muted).multilineTextAlignment(.center).padding()
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipped()
        .accessibilityHidden(true)
    }

    @ViewBuilder private func layered(_ url: URL) -> some View {
        let picture = ZStack {
            StoreImage(url: url, width: width)
            if plays, let motion = StudioMedia.motion(for: product) { MotionPicture(url: motion, width: width) }
        }
        if product.kind.isFragrance {
            picture.mask { SoftEdge() }
        } else {
            picture
        }
    }
}

/// Melts the picture's own ground into the page's, as the storefront does.
private struct SoftEdge: View {
    var body: some View {
        GeometryReader { space in
            let side = space.size.height
            RadialGradient(stops: [.init(color: .black, location: 0.69), .init(color: .clear, location: 0.94)],
                           center: .center, startRadius: 0, endRadius: side * 0.65)
                .frame(width: side * 1.4, height: side)
                .scaleEffect(x: 0.53 / 0.65)
                .frame(width: space.size.width, height: side)
        }
    }
}

struct HeartButton: View {
    @Environment(FavoritesStore.self) private var favorites
    let product: Product

    var body: some View {
        let isSaved = favorites.contains(product)
        Button { favorites.toggle(product) } label: {
            Image(systemName: isSaved ? "heart.fill" : "heart")
                .font(.system(size: 18, weight: .light))
                .foregroundStyle(isSaved ? Palette.accent : Palette.ink)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSaved)
        .accessibilityLabel(isSaved ? "إزالة \(product.editionTitle) من المفضلة" : "حفظ \(product.editionTitle) في المفضلة")
    }
}

struct ProductCard: View {
    @Environment(Router.self) private var router
    let product: Product

    var body: some View {
        Button { router.open(.product(product.handle)) } label: {
            VStack(alignment: .leading, spacing: 5) {
                ProductPhoto(product: product, width: 190).padding(.bottom, 7)
                if product.kind.isFragrance {
                    Text(product.vendor).font(.rubik(11, relativeTo: .caption)).textCase(.uppercase).foregroundStyle(Palette.muted).lineLimit(1)
                }
                Text(product.kind == .burner ? product.colourName : product.editionTitle)
                    .font(.rubik(16)).foregroundStyle(Palette.ink).lineLimit(2).multilineTextAlignment(.leading)
                if product.kind.isFragrance {
                    ForEach(product.variants) { variant in
                        HStack(spacing: 8) {
                            Text(variant.title).foregroundStyle(Palette.muted)
                            Spacer(minLength: 0)
                            Text(variant.price.formatted).foregroundStyle(Palette.ink)
                        }
                        .font(.rubik(13, relativeTo: .footnote)).lineLimit(1).minimumScaleFactor(0.8)
                    }
                } else if let price = product.plainVariant?.price {
                    Text(price.formatted).font(.rubik(13, relativeTo: .footnote)).foregroundStyle(Palette.ink)
                }
                if !product.isAvailable {
                    Text("غير متوفر حاليًا").font(.rubik(12, relativeTo: .caption)).foregroundStyle(Palette.accent)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("product-\(product.handle)")
        .overlay(alignment: .topTrailing) { HeartButton(product: product) }
    }
}

struct ProductGrid: View {
    let products: [Product]
    private let columns = [GridItem(.flexible(), spacing: 14, alignment: .top), GridItem(.flexible(), spacing: 14, alignment: .top)]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 30) {
            ForEach(products) { ProductCard(product: $0) }
        }
    }
}

struct EmptyMessage: View {
    let symbol: String
    let title: String
    var text: String?
    var buttonTitle: String?
    var action: () -> Void = {}

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: symbol).font(.system(size: 34, weight: .ultraLight)).foregroundStyle(Palette.muted)
            Text(title).font(.rubik(19, relativeTo: .title3)).foregroundStyle(Palette.ink)
            if let text { Text(text).font(.rubik(15)).foregroundStyle(Palette.muted) }
            if let buttonTitle {
                Button(buttonTitle, action: action).buttonStyle(PrimaryButtonStyle()).frame(maxWidth: 240).padding(.top, 8)
            }
        }
        .multilineTextAlignment(.center).padding(32).frame(maxWidth: .infinity)
    }
}

/// Shows its content once the catalog is there, and says what happened when it is not.
struct CatalogGate<Content: View>: View {
    @Environment(CatalogStore.self) private var store
    @ViewBuilder let content: () -> Content

    var body: some View {
        if !store.isEmpty {
            content()
        } else if let failure = store.failure, !store.isLoading {
            EmptyMessage(symbol: "wifi.exclamationmark", title: "تعذر تحميل المتجر", text: failure.errorDescription, buttonTitle: "إعادة المحاولة") {
                Task { await store.refresh(force: true) }
            }
        } else {
            ProgressView().tint(Palette.accent).frame(maxWidth: .infinity, minHeight: 240)
        }
    }
}
