import SwiftUI

/// The approved design tokens. Quiet colours darken when the customer asks the phone for more contrast.
enum Palette {
    static let page = Color(hex: 0xFFFFFF)
    /// The shelf's ground; bottles stand on the page itself.
    static let photo = Color(hex: 0xFFFFFF)
    static let field = Color(hex: 0xF4F3F2)
    static let rule = Color(hex: 0xE3E1DF, contrast: 0x7D7977)
    static let edge = Color(hex: 0x8A8684, contrast: 0x4A4746)
    static let quiet = Color(hex: 0x686564, contrast: 0x454241)
    static let ink = Color(hex: 0x1C1B1B)
    static let action = Color(hex: 0x1C1B1B)
    static let actionPressed = Color(hex: 0x454241)
    static let error = Color(hex: 0xA3331C)
    /// The dark part of a page: who the customer buys from.
    static let night = Color(hex: 0x262627)
    static let nightInk = Color(hex: 0xF5F3F0)
    static let nightQuiet = Color(hex: 0xBDB8B4, contrast: 0xE4E0DC)
    static let nightRule = Color(hex: 0x454445, contrast: 0xA5A1A0)
    /// Where a dark photograph ends under white words.
    static let nightEnd = Color(hex: 0x181717)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    init(hex: UInt32, contrast: UInt32) {
        let (usual, strong) = (UIColor(Color(hex: hex)), UIColor(Color(hex: contrast)))
        self.init(uiColor: UIColor { $0.accessibilityContrast == .high ? strong : usual })
    }
}

enum Space {
    static let tight: CGFloat = 4, near: CGFloat = 8, close: CGFloat = 12, inner: CGFloat = 16
    static let margin: CGFloat = 20, group: CGFloat = 24, section: CGFloat = 32, block: CGFloat = 48
}

enum Size {
    static let touch: CGFloat = 44, main: CGFloat = 52, bar: CGFloat = 48
}

enum Motion {
    static let press = Animation.easeOut(duration: 0.1)
    static let choose = Animation.easeOut(duration: 0.18)
    static let still = Animation.easeInOut(duration: 0.2)
}

/// Every text role in the app. All of them follow the phone's text size.
/// Markazi Text names things, Calapres Text (IBM Plex Sans Arabic with Rubik's digits) says the rest, and Bodoni Moda is for the houses.
enum TextRole {
    case title, banner, heading, price, label, item, body, support, supportStrong, note, latin

    fileprivate var spec: (name: String, size: CGFloat, line: CGFloat, style: Font.TextStyle) {
        switch self {
        case .title: ("MarkaziText-Medium", 46, 50, .largeTitle)
        case .banner: ("MarkaziText-Medium", 38, 42, .title)
        case .heading: ("MarkaziText-Medium", 36, 40, .title)
        case .price: ("CalapresText-Medium", 24, 34, .title2)
        case .label: ("CalapresText-Medium", 17, 26, .headline)
        case .item: ("CalapresText-Medium", 16, 25, .callout)
        case .body: ("CalapresText-Regular", 16, 25, .callout)
        case .support: ("CalapresText-Regular", 14, 21, .subheadline)
        case .supportStrong: ("CalapresText-Medium", 15, 22, .subheadline)
        case .note: ("CalapresText-Regular", 13, 19, .footnote)
        case .latin: ("BodoniModa-Regular", 16, 21, .callout)
        }
    }

    var font: Font { .custom(spec.name, size: spec.size, relativeTo: spec.style) }

    /// The typeface's own line is a part of its size; the rest is added between lines, or taken away around large words.
    fileprivate var leading: CGFloat {
        let own: CGFloat = switch self {
        case .title, .banner, .heading: 1.2
        case .latin: 1.52
        default: 1.5
        }
        return spec.line - spec.size * own
    }
}

extension View {
    func type(_ role: TextRole, _ colour: Color = Palette.ink) -> some View {
        // Half of the extra line goes above and half below, so stacked texts keep the same rhythm as wrapped ones.
        font(role.font).lineSpacing(max(0, role.leading)).foregroundStyle(colour).padding(.vertical, role.leading / 2)
    }
}

/// The system's own bars, on the sheets that have one, set in the brand's typeface.
@MainActor
enum SystemBars {
    static func useBrandType() {
        let base = UIFont(name: "CalapresText-Medium", size: 17) ?? .preferredFont(forTextStyle: .headline)
        let font = UIFontMetrics(forTextStyle: .headline).scaledFont(for: base, maximumPointSize: 27)
        UINavigationBar.appearance().titleTextAttributes = [.font: font, .foregroundColor: UIColor(Palette.ink)]
    }
}
