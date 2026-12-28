import SwiftUI

/// A page that opens with a picture under the clock. Its bar is clear over the picture and turns white once the picture has gone.
struct PhotoPage<Picture: View, Words: View, Bar: View>: View {
    @Environment(Router.self) private var router
    let place: Place
    var isDark = true
    /// What shows above the picture when the page is pulled down.
    var ground = Palette.page
    /// How much of the picture's foot carries words. The bar turns white before they reach it.
    var foot: CGFloat = 0
    /// How tall the picture is on a screen of this size.
    let height: (CGSize) -> CGFloat
    @ViewBuilder let picture: Picture
    @ViewBuilder let words: Words
    @ViewBuilder let bar: (_ isGone: Bool) -> Bar
    @State private var isGone = false

    var body: some View {
        GeometryReader { space in
            let tall = height(CGSize(width: space.size.width, height: space.size.height + space.safeAreaInsets.top))
            ZStack(alignment: .top) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        picture.frame(maxWidth: .infinity).frame(height: tall)
                            .background(alignment: .bottom) { ground.frame(height: tall + 900) }
                            .onGeometryChange(for: Bool.self) { $0.size.height > 0 && $0.frame(in: .global).maxY < 104 + foot } action: { gone in
                                isGone = gone
                                // Told here and not when `isGone` changes: the first layout changes it twice, and only the first change arrives.
                                router.setWhiteClock(isDark && !gone, at: place)
                            }
                        words
                    }
                }
                .ignoresSafeArea(edges: .top)
                HStack(spacing: 0) { bar(isGone) }.frame(maxWidth: .infinity).frame(height: Size.bar).padding(.horizontal, Space.near)
                    .foregroundStyle(isDark && !isGone ? Palette.page : Palette.ink)
                    .background {
                        Palette.page.overlay(alignment: .bottom) { Rule() }.ignoresSafeArea(edges: .top).opacity(isGone ? 1 : 0)
                    }
                    .animation(Motion.choose, value: isGone)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
        }
        .background(Palette.page)
        .onChange(of: isDark) { router.setWhiteClock(isDark && !isGone, at: place) }
        .onAppear { router.setWhiteClock(isDark && !isGone, at: place) }
        .onDisappear { router.setWhiteClock(false, at: place) }
    }
}

/// One of the marks in a page's bar.
struct BarIcon: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol).font(.system(size: 20, weight: .regular)).frame(width: Size.touch, height: Size.touch).contentShape(.rect)
    }
}

/// The way to the cart from any page, with how much is in it.
struct CartMark: View {
    @Environment(CartStore.self) private var cart
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.show(.cart) } label: { BarIcon(symbol: "bag").overlay(alignment: .topTrailing) { CartCount().offset(x: 1, y: 3) } }
            .buttonStyle(PressableStyle())
            .accessibilityLabel(cart.isEmpty ? "السلة" : "السلة، \(Count.pieces(cart.count))").accessibilityIdentifier("bar-cart")
    }
}

struct CartCount: View {
    @Environment(CartStore.self) private var cart

    var body: some View {
        if cart.count > 0 {
            Text(verbatim: "\(cart.count)").font(.custom("CalapresText-Medium", fixedSize: 11)).foregroundStyle(Palette.page)
                .padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18).background(Palette.ink, in: .capsule)
                .overlay { Capsule().strokeBorder(Palette.page, lineWidth: 1) }.accessibilityHidden(true)
        }
    }
}

/// Back, the product's name once its picture has gone, saving and the cart.
struct ProductBar: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(FavoritesStore.self) private var favorites
    let title: String
    let product: Product?
    let isGone: Bool

    var body: some View {
        HStack(spacing: 0) {
            Button { dismiss() } label: { BarIcon(symbol: "chevron.backward") }
                .buttonStyle(PressableStyle()).accessibilityLabel("رجوع").accessibilityIdentifier("back")
            Color.clear.frame(width: Size.touch, height: 1)
            Text(title).font(TextRole.item.font).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity).opacity(isGone ? 1 : 0).accessibilityHidden(true)
            if let product {
                let isSaved = favorites.contains(product)
                Button { favorites.toggle(product) } label: { BarIcon(symbol: isSaved ? "heart.fill" : "heart") }
                    .buttonStyle(PressableStyle()).sensoryFeedback(.selection, trigger: isSaved)
                    .accessibilityLabel(isSaved ? "إزالة من المفضلة" : "حفظ في المفضلة").accessibilityIdentifier("save")
            } else {
                Color.clear.frame(width: Size.touch, height: 1)
            }
            CartMark()
        }
    }
}

extension View {
    /// What every product page shares: its own bar instead of the system's, swiping back, and no tabs under the buying step.
    func productPage() -> some View {
        toolbar(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar).background { SwipeBack() }
    }
}

/// The system stops the swipe back when its own bar is hidden; this keeps it.
struct SwipeBack: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard let swipe = navigationController?.interactivePopGestureRecognizer else { return }
            swipe.delegate = self
            swipe.isEnabled = true
        }

        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool { (navigationController?.viewControllers.count ?? 0) > 1 }
    }
}

/// The buying step: what it costs and what it is, beside the button.
struct BuyRow<Label: View>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let price: Money?
    let detail: String
    var isDone = false
    let action: () -> Void
    let id: String
    @ViewBuilder let label: Label

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.near)) : AnyLayout(HStackLayout(spacing: 14))
        layout {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: price?.formatted ?? "000 ر.س").type(.item).redacted(reason: price == nil ? .placeholder : [])
                if isDone {
                    HStack(spacing: Space.tight) { Image(systemName: "checkmark").accessibilityHidden(true); Text("في سلتك") }.type(.note)
                } else {
                    Text(verbatim: detail).type(.note, Palette.quiet)
                }
            }
            // The same share of the row on every page, so the button never moves when the words change.
            .lineLimit(1).minimumScaleFactor(0.8).frame(width: typeSize.isAccessibilitySize ? nil : 136, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button(action: action) { label }.buttonStyle(.main).accessibilityIdentifier(id)
        }
    }
}

/// The price, and the one it replaces.
struct PriceLine: View {
    let price: Money?
    var before: Money?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.close) {
            Text(price?.formatted ?? "000 ر.س").type(.price).redacted(reason: price == nil ? .placeholder : []).accessibilityIdentifier("price")
            if let before { Text(before.formatted).type(.body, Palette.quiet).strikethrough().accessibilityLabel("بدلًا من \(before.formatted)") }
        }
    }
}
