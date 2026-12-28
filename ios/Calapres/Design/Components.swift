import SwiftUI

// MARK: Buttons

/// The one main step of a screen. `light` is for buttons that sit on a photograph.
struct MainButtonStyle: ButtonStyle {
    enum Look { case action, light, outline }
    var look = Look.action
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TextRole.label.font)
            .multilineTextAlignment(.center)
            .foregroundStyle(ink)
            .padding(.horizontal, Space.inner).padding(.vertical, Space.near)
            .frame(maxWidth: .infinity, minHeight: Size.main)
            .background(ground(configuration.isPressed))
            .overlay { if look == .outline { Rectangle().strokeBorder(isEnabled ? Palette.ink : Palette.rule, lineWidth: 1) } }
            .contentShape(.rect)
            .animation(Motion.press, value: configuration.isPressed)
    }

    private var ink: Color {
        guard isEnabled else { return Palette.quiet }
        return switch look {
        case .action: Palette.page
        case .light, .outline: Palette.ink
        }
    }

    private func ground(_ isPressed: Bool) -> Color {
        guard isEnabled else { return Palette.field }
        return switch look {
        case .action: isPressed ? Palette.actionPressed : Palette.action
        case .light: isPressed ? Palette.rule : Palette.page
        case .outline: isPressed ? Palette.field : Palette.page
        }
    }
}

extension ButtonStyle where Self == MainButtonStyle {
    static var main: MainButtonStyle { MainButtonStyle() }
    static func main(_ look: MainButtonStyle.Look) -> MainButtonStyle { MainButtonStyle(look: look) }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(.rect).opacity(configuration.isPressed ? 0.6 : 1).animation(Motion.press, value: configuration.isPressed)
    }
}

/// Words that act, always at least as tall as a finger.
struct LinkButton: View {
    let title: String
    var symbol: String?
    let action: () -> Void

    init(_ title: String, symbol: String? = nil, action: @escaping () -> Void) {
        (self.title, self.symbol, self.action) = (title, symbol, action)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.near) {
                if let symbol { Image(systemName: symbol) }
                Text(title).underline()
            }
            .type(.supportStrong).frame(minWidth: Size.touch, minHeight: Size.touch, alignment: .leading)
        }
        .buttonStyle(PressableStyle())
    }
}

/// «أضف إلى السلة | 399 ر.س»
struct PricedLabel: View {
    let title: String
    let price: Money

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.close) {
                Text(title)
                Rectangle().frame(width: 1, height: 18).opacity(0.4)
                Text(price.formatted)
            }
            .fixedSize()
            VStack(spacing: 0) { Text(title); Text(price.formatted) }
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: Choosing

/// A square choice, filled once chosen.
struct Chip: View {
    let title: String
    var isOn = false
    var isOff = false
    var symbol: String?

    var body: some View {
        HStack(spacing: Space.near) {
            Text(title).font((isOn ? TextRole.supportStrong : .support).font)
            if let symbol { Image(systemName: symbol).font(.system(size: 12, weight: .medium)) }
        }
        .foregroundStyle(isOn ? Palette.page : isOff ? Palette.edge : Palette.ink)
        .padding(.horizontal, 14).padding(.vertical, 6)
        .frame(minHeight: 40)
        .background(isOn ? Palette.ink : Palette.page)
        .overlay { Rectangle().strokeBorder(isOn ? Palette.ink : Palette.rule, lineWidth: 1) }
        .frame(minHeight: Size.touch).contentShape(.rect)
    }
}

extension View {
    /// A tile that can be picked: a clear black frame once chosen.
    func picked(_ isOn: Bool) -> some View {
        overlay { Rectangle().strokeBorder(isOn ? Palette.ink : Palette.rule, lineWidth: isOn ? 2 : 1) }.contentShape(.rect)
    }
}

/// A row of choices over a rule; the chosen one is underlined. `isEven` gives them equal shares of the row.
struct Segments<Value: Hashable>: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let options: [(value: Value, title: String, id: String)]
    @Binding var selection: Value
    var isEven = true

    var body: some View {
        VStack(spacing: 0) {
            if isEven || !typeSize.isAccessibilitySize { row } else { ScrollView(.horizontal) { row }.scrollIndicators(.hidden) }
            Rule()
        }
        .sensoryFeedback(.selection, trigger: selection)
    }

    private var row: some View {
        HStack(spacing: isEven ? Space.near : Space.group) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selection
                Button { withAnimation(Motion.choose) { selection = option.value } } label: {
                    Text(option.title).font((isOn ? TextRole.item : .body).font).foregroundStyle(isOn ? Palette.ink : Palette.quiet)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: isEven ? CGFloat.infinity : nil, minHeight: 46).frame(minWidth: isEven ? nil : Size.touch)
                        .overlay(alignment: .bottom) { if isOn { Rectangle().fill(Palette.ink).frame(height: 2) } }
                        .contentShape(.rect)
                }
                .buttonStyle(PressableStyle())
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier(option.id)
            }
            if !isEven { Spacer(minLength: 0) }
        }
        .padding(.horizontal, Space.margin)
    }
}

struct ConsentBox: View {
    @Binding var isOn: Bool
    let text: String
    let isMissing: Bool

    var body: some View {
        Button { withAnimation(Motion.choose) { isOn.toggle() } } label: {
            HStack(alignment: .top, spacing: Space.close) {
                ZStack {
                    Rectangle().fill(isOn ? Palette.action : .clear)
                    if isOn {
                        Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.page)
                    } else {
                        Rectangle().strokeBorder(isMissing ? Palette.error : Palette.edge, lineWidth: isMissing ? 2 : 1.5)
                    }
                }
                .frame(width: 26, height: 26)
                Text(text).type(.support).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: Size.touch, alignment: .top).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(text)
        .accessibilityAddTraits(isOn ? [.isToggle, .isSelected] : .isToggle)
        .accessibilityIdentifier("consent")
        .sensoryFeedback(.selection, trigger: isOn)
    }
}

// MARK: Messages

/// What went wrong, beside the place where it can be fixed.
struct ProblemNote: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.near) {
            Image(systemName: "exclamationmark.circle").accessibilityHidden(true)
            Text(text)
        }
        .type(.note, Palette.error)
        .accessibilityIdentifier("problem")
    }
}

struct Message: View {
    let symbol: String
    let title: String
    var text: String?
    var isError = false
    var link: String?
    var action: () -> Void = {}

    var body: some View {
        HStack(alignment: .top, spacing: Space.close) {
            Image(systemName: symbol).font(.system(size: 19, weight: .medium)).foregroundStyle(isError ? Palette.error : Palette.ink).frame(width: 24, height: 24).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).type(.supportStrong)
                if let text { Text(text).type(.support, Palette.quiet) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let link { LinkButton(link, action: action).padding(.vertical, -10) }
        }
        .padding(Space.inner)
        .background(Palette.field)
        .accessibilityElement(children: .contain)
    }
}

struct Rule: View {
    var colour = Palette.rule

    var body: some View { Rectangle().fill(colour).frame(height: 1).accessibilityHidden(true) }
}

/// A waiting place, the size of what will come.
struct Ghost: View {
    var width: CGFloat?
    let height: CGFloat

    var body: some View { Rectangle().fill(Palette.field).frame(width: width, height: height).accessibilityHidden(true) }
}

/// Words and one step, for a screen that has nothing else to show.
struct Notice: View {
    var symbol: String?
    let title: String
    let text: String
    let button: String
    var look = MainButtonStyle.Look.action
    var asksPerson = false
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.tight) {
            if let symbol { Image(systemName: symbol).font(.system(size: 28)).foregroundStyle(Palette.quiet).padding(.bottom, Space.near).accessibilityHidden(true) }
            Text(title).type(.heading).accessibilityAddTraits(.isHeader)
            Text(text).type(.support, Palette.quiet)
            Button(button, action: action).buttonStyle(.main(look)).padding(.top, Space.inner)
            if asksPerson { AskOnWhatsApp(title: "اسألنا في واتساب").frame(maxWidth: .infinity) }
        }
        .padding(Space.margin)
    }
}

struct AskOnWhatsApp: View {
    @Environment(\.openURL) private var openURL
    let title: String

    var body: some View { LinkButton(title, symbol: "message") { openURL(Contact.whatsApp) } }
}

enum Contact {
    static let whatsApp = URL(string: "https://wa.me/966508727687")!
    static let mail = URL(string: "mailto:info@calapres.com")!
    static let phone = "050 872 7687"
    static let address = "info@calapres.com"
    /// The merchant's unified national number, as the store's own footer shows it (decision 0007).
    static let nationalNumber = "7025878104"
    static let payment = "Apple Pay, Visa, Mastercard, Amex"

    /// Keeps a number's groups in order inside Arabic words.
    static func leftToRight(_ text: String) -> String { "\u{2066}\(text)\u{2069}" }
}

/// Opens and closes in place, the way the store's questions do.
struct Question: View {
    let title: String
    let answer: String
    @State private var isOpen = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rule()
            Button { withAnimation(Motion.choose) { isOpen.toggle() } } label: {
                HStack {
                    Text(title).type(.item).multilineTextAlignment(.leading)
                    Spacer(minLength: Space.close)
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down").font(.system(size: 14, weight: .medium)).foregroundStyle(Palette.quiet)
                }
                .frame(minHeight: Size.main)
            }
            .buttonStyle(PressableStyle())
            .accessibilityValue(isOpen ? "مفتوح" : "مغلق")
            if isOpen { Text(answer).type(.support, Palette.quiet).padding(.bottom, Space.inner).transition(.opacity) }
        }
    }
}

// MARK: Sheets

/// A page as tall as what it holds, with its one step kept in reach at the bottom.
struct FittedPage<Content: View, Footer: View>: View {
    let measured: (CGFloat) -> Void
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer
    /// Room for the system's bar on pages that have one.
    @State private var bar: CGFloat = 0
    @State private var contentHeight: CGFloat = 0
    @State private var footerHeight: CGFloat = 0

    var body: some View {
        ScrollView {
            content.frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Space.margin)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { bar = $0 }
        .scrollBounceBehavior(.basedOnSize)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            footer.padding(.horizontal, Space.margin).padding(.bottom, Space.close).background(Palette.page)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { footerHeight = $0 }
        }
        .background(Palette.page)
        .onChange(of: contentHeight + footerHeight + bar, initial: true) { _, height in
            if contentHeight > 0, footerHeight > 0 { measured(height.rounded(.up)) }
        }
    }
}

// MARK: Pictures and rows

extension BurnerColour {
    var photo: ImageResource {
        switch self {
        case .beige: .burnerBeige
        case .white: .burnerWhite
        case .gray: .burnerGray
        }
    }
}

/// Lays chips out in rows, wrapping like text.
struct FlowLayout: Layout {
    var spacing: CGFloat = Space.near

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let arranged = rows(for: subviews, width: width)
        let height = arranged.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, arranged.count - 1))
        return CGSize(width: proposal.width ?? arranged.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(for: subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = size(of: subviews[index], within: bounds.width)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    /// A chip wider than the screen, at the largest text sizes, wraps inside itself.
    private func size(of view: LayoutSubview, within width: CGFloat) -> CGSize {
        let natural = view.sizeThatFits(.unspecified)
        return natural.width > width ? view.sizeThatFits(ProposedViewSize(width: width, height: nil)) : natural
    }

    private func rows(for subviews: Subviews, width: CGFloat) -> [Row] {
        var rows = [Row()]
        for index in subviews.indices {
            let size = size(of: subviews[index], within: width)
            let last = rows.count - 1
            let needed = rows[last].indices.isEmpty ? size.width : rows[last].width + spacing + size.width
            if needed > width, !rows[last].indices.isEmpty {
                rows.append(Row(indices: [index], width: size.width, height: size.height))
            } else {
                rows[last].indices.append(index)
                rows[last].width = needed
                rows[last].height = max(rows[last].height, size.height)
            }
        }
        return rows
    }
}

// MARK: Words

enum Count {
    /// «عطر واحد، عطران، 5 عطور، 14 عطرًا»
    static func perfumes(_ count: Int) -> String { words(count, one: "عطر واحد", two: "عطران", few: "عطور", many: "عطرًا", none: "لا عطور") }
    /// «3 مباخر»
    static func burners(_ count: Int) -> String { words(count, one: "مبخرة واحدة", two: "مبخرتان", few: "مباخر", many: "مبخرة", none: "لا مباخر") }
    static func perfumesToShow(_ count: Int) -> String { words(count, one: "عطرًا واحدًا", two: "عطرين", few: "عطور", many: "عطرًا", none: "العطور") }
    static func pieces(_ count: Int) -> String { words(count, one: "قطعة واحدة", two: "قطعتان", few: "قطع", many: "قطعة", none: "") }

    private static func words(_ count: Int, one: String, two: String, few: String, many: String, none: String) -> String {
        switch count {
        case 0: none
        case 1: one
        case 2: two
        case 3...10: "\(count) \(few)"
        default: (3...10).contains(count % 100) ? "\(count) \(few)" : "\(count) \(many)"
        }
    }
}
