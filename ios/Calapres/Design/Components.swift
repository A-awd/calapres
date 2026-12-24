import SwiftUI

// MARK: Buttons

/// The one main step of a screen. `light` is for buttons that sit on a photograph.
struct MainButtonStyle: ButtonStyle {
    enum Look { case action, light, soft }
    var look = Look.action
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TextRole.label.font)
            .multilineTextAlignment(.center)
            .foregroundStyle(ink)
            .padding(.horizontal, Space.group).padding(.vertical, Space.near)
            .frame(maxWidth: .infinity, minHeight: Size.main)
            .background(ground(configuration.isPressed), in: .capsule)
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(Motion.press, value: configuration.isPressed)
    }

    private var ink: Color {
        guard isEnabled else { return Palette.quiet }
        return switch look {
        case .action: Palette.page
        case .light: Palette.action
        case .soft: Palette.ink
        }
    }

    private func ground(_ isPressed: Bool) -> Color {
        guard isEnabled else { return Palette.field }
        return switch look {
        case .action: isPressed ? Palette.actionPressed : Palette.action
        case .light: isPressed ? Palette.rule : Palette.page
        case .soft: isPressed ? Palette.rule : Palette.field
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
                Text(title)
            }
            .type(.supportStrong, Palette.action).frame(minWidth: Size.touch, minHeight: Size.touch)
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

struct RoundIcon: View {
    enum Look { case soft, action, done, plain }
    let symbol: String
    var look = Look.soft

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(look == .action ? Palette.action : look == .done ? Palette.page : Palette.ink)
            .frame(width: Size.touch, height: Size.touch)
            .background(look == .plain ? .clear : look == .done ? Palette.action : Palette.field, in: .circle)
            .contentShape(.circle)
    }
}

// MARK: Touch points

/// The ring that marks a place on a photograph you can touch.
struct TouchRing: View {
    var isSmall = false
    var colour = Palette.page

    var body: some View {
        ZStack {
            if !isSmall { Circle().fill(colour.opacity(0.26)) }
            Circle().strokeBorder(colour, lineWidth: 1.5)
            Circle().fill(colour).padding(isSmall ? 5 : 8)
        }
        .frame(width: isSmall ? 16 : Size.ring, height: isSmall ? 16 : Size.ring)
        .accessibilityHidden(true)
    }
}

struct PhotoTag: View {
    let title: String
    var isOn = false
    var ringLast = false

    var body: some View {
        HStack(spacing: Space.near) {
            if !ringLast { ring }
            Text(title).font((isOn ? TextRole.supportStrong : .support).font)
            if ringLast { ring }
        }
        .foregroundStyle(isOn ? Palette.page : Palette.ink)
        .padding(.leading, ringLast ? Space.inner : Space.near).padding(.trailing, ringLast ? Space.near : Space.inner)
        .frame(minHeight: Size.tag)
        .background(isOn ? Palette.action : Palette.page.opacity(0.94), in: .capsule)
        .frame(minHeight: Size.touch)
        .contentShape(.rect)
    }

    private var ring: some View { TouchRing(isSmall: true, colour: isOn ? Palette.page : Palette.action) }
}

// MARK: Choosing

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
        .foregroundStyle(isOff ? Palette.quiet : Palette.ink)
        .padding(.horizontal, Space.inner).padding(.vertical, Space.near)
        .frame(minHeight: Size.touch)
        .chosen(isOn, in: .capsule)
    }
}

extension View {
    /// Filled while waiting; page-coloured with a clear ring once chosen.
    func chosen(_ isOn: Bool, in shape: some InsettableShape) -> some View {
        background(isOn ? Palette.page : Palette.field, in: shape)
            .overlay { shape.strokeBorder(isOn ? Palette.action : .clear, lineWidth: 2) }
            .contentShape(shape)
    }
}

/// The row of choices that decides what a sheet shows.
struct Segments<Value: Hashable>: View {
    let options: [(value: Value, title: String, id: String)]
    @Binding var selection: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var space

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selection
                Button { withAnimation(Motion.choose) { selection = option.value } } label: {
                    Text(option.title).font((isOn ? TextRole.supportStrong : .support).font).foregroundStyle(Palette.ink)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: Size.touch - 8)
                        .background {
                            if isOn {
                                Capsule().fill(Palette.page).shadow(color: Palette.ink.opacity(0.16), radius: 2.5, y: 1)
                                    .matchedGeometryEffect(id: reduceMotion ? option.id : "on", in: space)
                            }
                        }
                        .padding(.vertical, 4).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier(option.id)
            }
        }
        .padding(.horizontal, 4)
        .background(Palette.field, in: .capsule)
        .sensoryFeedback(.selection, trigger: selection)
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
                    RoundedRectangle(cornerRadius: Radius.small).fill(isOn ? Palette.action : .clear)
                    if isOn {
                        Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.page)
                    } else {
                        RoundedRectangle(cornerRadius: Radius.small).strokeBorder(isMissing ? Palette.error : Palette.edge, lineWidth: isMissing ? 2 : 1.5)
                    }
                }
                .frame(width: 24, height: 24)
                Text(text).type(.note).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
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
                Text(title).type(.support)
                if let text { Text(text).type(.support, Palette.quiet) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let link { LinkButton(link, action: action).padding(.vertical, -10) }
        }
        .padding(Space.inner)
        .background(Palette.field, in: .rect(cornerRadius: Radius.field))
        .accessibilityElement(children: .contain)
    }
}

struct Rule: View {
    var body: some View { Rectangle().fill(Palette.rule).frame(height: 1).accessibilityHidden(true) }
}

/// A waiting place, the size of what will come.
struct Ghost: View {
    var width: CGFloat?
    let height: CGFloat

    var body: some View { RoundedRectangle(cornerRadius: Radius.small).fill(Palette.field).frame(width: width, height: height).accessibilityHidden(true) }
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
                    Text(title).type(.label).multilineTextAlignment(.leading)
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

// MARK: Pictures

/// A picture kept in the app, filling its place. Photographs never mirror in Arabic.
struct Photo: View {
    let resource: ImageResource

    var body: some View { Image(resource).resizable().scaledToFill() }
}

/// The small picture of a product in lists: its studio scene when there is one, or the store's own picture.
struct Thumbnail: View {
    let product: Product
    var width: CGFloat = 52
    var height: CGFloat = 64

    var body: some View {
        Palette.photo
            .overlay {
                if let colour = product.burnerColour {
                    Photo(resource: colour.linePicture)
                } else if let scene = StudioMedia.thumbnail(for: product) {
                    Photo(resource: scene)
                } else if let url = product.primaryImageURL {
                    // The store's pictures leave a wide margin around the bottle.
                    StoreImage(url: url, width: height * 1.35).frame(width: height * 1.35, height: height * 1.35)
                } else {
                    Text(String((product.latinTitle ?? product.vendor).prefix(1))).font(.custom("BodoniModa-Regular", size: 28)).foregroundStyle(Palette.quiet)
                }
            }
            .frame(width: width, height: height)
            .clipShape(.rect(cornerRadius: Radius.small))
            .accessibilityHidden(true)
    }
}

extension BurnerColour {
    var photo: ImageResource {
        switch self {
        case .beige: .burnerBeige
        case .white: .burnerWhite
        case .gray: .burnerGray
        }
    }

    var linePicture: ImageResource {
        switch self {
        case .beige: .lineBeige
        case .white: .lineWhite
        case .gray: .lineGray
        }
    }

    var cloth: ImageResource {
        switch self {
        case .beige: .clothBeige
        case .white: .clothWhite
        case .gray: .clothGray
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
