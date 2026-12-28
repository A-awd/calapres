import SwiftUI

extension View {
    /// The same head on every tab: its name on the right, one small thing on the left, and it stays while the page moves.
    func pageHeader(_ title: String, @ViewBuilder side: () -> some View = { EmptyView() }, @ViewBuilder below: () -> some View = { EmptyView() }) -> some View {
        let small = side(), rest = below()
        return safeAreaInset(edge: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: Space.close) {
                    Text(title).type(.title).lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                    small
                }
                .padding(.horizontal, Space.margin).padding(.bottom, 10)
                rest
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background { Palette.page.ignoresSafeArea(edges: .top) }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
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
}

/// Looks like the field it opens.
struct SearchField: View {
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.search() } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").font(.system(size: 18)).accessibilityHidden(true)
                Text("ابحث عن عطر أو مبخرة").font(TextRole.body.font).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }
            .foregroundStyle(Palette.quiet).padding(.horizontal, 14).padding(.vertical, 6).frame(minHeight: Size.main)
            .overlay { Rectangle().strokeBorder(Palette.rule, lineWidth: 1) }.contentShape(.rect)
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
        HStack(alignment: .firstTextBaseline, spacing: Space.close) {
            Text(title).type(.heading).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if let link { LinkButton(link, action: action).padding(.vertical, -8).accessibilityIdentifier(id) }
        }
        .padding(.horizontal, Space.margin)
    }
}

/// A tab with nothing in it yet, and the way to fill it.
struct EmptyWords: View {
    let title: String
    let text: String
    let button: String
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).type(.title).accessibilityAddTraits(.isHeader)
            Text(text).type(.body, Palette.quiet).padding(.top, Space.tight)
            Button(button, action: action).buttonStyle(.main).padding(.top, Space.margin)
        }
        .padding(.horizontal, Space.margin).padding(.vertical, Space.group).frame(maxWidth: .infinity, alignment: .leading)
    }
}
