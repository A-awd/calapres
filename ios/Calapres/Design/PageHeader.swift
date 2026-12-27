import SwiftUI

extension View {
    /// The same head on every tab: its name on the right, one small thing on the left, and it stays while the page moves.
    func pageHeader(_ title: String) -> some View { pageHeader(title, side: { EmptyView() }, below: { EmptyView() }) }

    func pageHeader(_ title: String, @ViewBuilder side: () -> some View) -> some View { pageHeader(title, side: side, below: { EmptyView() }) }

    func pageHeader(_ title: String, @ViewBuilder side: () -> some View, @ViewBuilder below: () -> some View) -> some View {
        let small = side(), rest = below()
        return pinnedHead {
            VStack(alignment: .leading, spacing: Space.near) {
                HStack(spacing: Space.close) {
                    Text(title).type(.title).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    small
                }
                .frame(minHeight: Size.touch)
                rest
            }
        }
    }

    func pinnedHead(@ViewBuilder _ head: () -> some View) -> some View {
        let content = head()
        return safeAreaInset(edge: .top, spacing: 0) {
            content.padding(.horizontal, Space.margin).padding(.bottom, Space.near).frame(maxWidth: .infinity)
                .background { Palette.page.ignoresSafeArea(edges: .top) }
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        }
    }

    /// The one step of a page, always in reach above the bottom edge.
    func pinnedStep(@ViewBuilder _ step: () -> some View) -> some View {
        let content = step()
        return safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Rule()
                content.padding(.horizontal, Space.margin).padding(.vertical, 10)
            }
            .background { Palette.page.ignoresSafeArea(edges: .bottom) }
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        }
    }

    /// What every product page shares: the system's own back button over the picture, and no tabs under the buying step.
    func productPage(_ product: Product?) -> some View {
        background(Palette.page)
            .navigationTitle("").navigationBarTitleDisplayMode(.inline).toolbarRole(.editor)
            .toolbar(.hidden, for: .tabBar)
            // Once the picture has gone, words pass under a plain bar and not between the buttons.
            .overlayPreferenceValue(PagePicture.self, alignment: .top) { picture in
                GeometryReader { page in
                    let isGone = picture.map { page[$0].maxY < Space.near } ?? false
                    Palette.page.frame(height: Space.near).overlay(alignment: .bottom) { Rule() }
                        .background { Palette.page.ignoresSafeArea(edges: .top) }
                        .opacity(isGone ? 1 : 0)
                }
                .allowsHitTesting(false).accessibilityHidden(true)
            }
            .toolbar { ToolbarItem(placement: .topBarTrailing) { if let product { SaveButton(product: product) } } }
    }
}

private struct SaveButton: View {
    @Environment(FavoritesStore.self) private var favorites
    let product: Product

    var body: some View {
        let isSaved = favorites.contains(product)
        Button(isSaved ? "إزالة من المفضلة" : "حفظ في المفضلة", systemImage: isSaved ? "heart.fill" : "heart") { favorites.toggle(product) }
            .tint(isSaved ? Palette.action : Palette.ink).sensoryFeedback(.selection, trigger: isSaved).accessibilityIdentifier("save")
    }
}

/// Looks like the field it opens.
struct SearchField: View {
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.search() } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
                Text("ابحث عن عطر أو مبخرة").font(TextRole.item.font).fontWeight(.regular).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }
            .foregroundStyle(Palette.quiet).padding(.horizontal, 14).padding(.vertical, 6).frame(minHeight: Size.touch)
            .background(Palette.field, in: .rect(cornerRadius: Radius.tile))
        }
        .buttonStyle(PressableStyle()).accessibilityIdentifier("search")
    }
}

/// A part of a page: its name, and where the rest of it is.
struct SectionHead: View {
    let title: String
    var link: String?
    var id = ""
    var action: () -> Void = {}

    var body: some View {
        HStack(spacing: Space.close) {
            Text(title).type(.heading).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let link { LinkButton(link, action: action).accessibilityLabel("\(link)، \(title)").accessibilityIdentifier(id) }
        }
        .frame(minHeight: Size.touch)
    }
}

private struct PagePicture: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

/// A picture at the top of a product page. Its ground continues under the clock and when the page is pulled.
struct PageTop<Content: View>: View {
    let height: CGFloat
    @ViewBuilder let content: Content

    var body: some View {
        content.frame(maxWidth: .infinity).frame(height: height)
            .anchorPreference(key: PagePicture.self, value: .bounds) { $0 }
            .background(alignment: .bottom) { Palette.photo.frame(height: height + 900) }
            // Whatever is taller than its place may rise under the bar, but never over the words below.
            .mask(alignment: .bottom) { Rectangle().frame(height: height + 900) }
    }
}

/// A tab with nothing in it yet, and the way to fill it.
struct EmptyPage: View {
    let symbol: String
    let title: String
    let text: String
    let button: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: Space.near) {
            Image(systemName: symbol).font(.system(size: 34)).foregroundStyle(Palette.action)
                .frame(width: 88, height: 88).background(Palette.field, in: .circle).padding(.bottom, Space.near).accessibilityHidden(true)
            Text(title).type(.heading).accessibilityAddTraits(.isHeader)
            Text(text).type(.support, Palette.quiet)
            Button(button, action: action).buttonStyle(.main).padding(.top, Space.inner)
        }
        .multilineTextAlignment(.center).padding(.horizontal, Space.section).padding(.vertical, Space.block).frame(maxWidth: .infinity)
    }
}
