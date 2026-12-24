import SwiftUI

/// The approved design tokens. Quiet colours darken when the customer asks the phone for more contrast.
enum Palette {
    static let page = Color(hex: 0xFFFEFA)
    static let photo = Color(hex: 0xF6F5F1)
    static let field = Color(hex: 0xF2EDE4)
    static let rule = Color(hex: 0xE6DFD7, contrast: 0x8A776C)
    static let edge = Color(hex: 0x8A776C, contrast: 0x5C4E46)
    static let quiet = Color(hex: 0x70665F, contrast: 0x4C433D)
    static let ink = Color(hex: 0x231D1A)
    static let night = Color(hex: 0x17130F)
    /// Only for the words that will be engraved.
    static let engraved = Color(hex: 0x44271B)
    static let action = Color(hex: 0x512131)
    static let actionPressed = Color(hex: 0x361523)
    static let error = Color(hex: 0xA3331C)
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

enum Radius {
    static let small: CGFloat = 8, field: CGFloat = 16, sheet: CGFloat = 34
}

enum Size {
    static let touch: CGFloat = 44, main: CGFloat = 56, tag: CGFloat = 34, ring: CGFloat = 26
}

enum Motion {
    static let press = Animation.easeOut(duration: 0.1)
    static let choose = Animation.easeOut(duration: 0.18)
    static let approach = Animation.spring(response: 0.4, dampingFraction: 1)
    static let still = Animation.easeInOut(duration: 0.2)
}

/// Every text role in the app. All of them follow the phone's text size.
enum TextRole {
    case hero, title, heading, label, body, support, supportStrong, note, latin, proof

    fileprivate var spec: (name: String, size: CGFloat, line: CGFloat, style: Font.TextStyle) {
        switch self {
        case .hero: ("Rubik-Light", 42, 56, .largeTitle)
        case .title: ("Rubik-Medium", 34, 46, .largeTitle)
        case .heading: ("Rubik-Medium", 22, 32, .title2)
        case .label: ("Rubik-Medium", 17, 24, .headline)
        case .body: ("Rubik-Regular", 17, 26, .body)
        case .support: ("Rubik-Regular", 15, 23, .subheadline)
        case .supportStrong: ("Rubik-Medium", 15, 23, .subheadline)
        case .note: ("Rubik-Regular", 13, 20, .footnote)
        case .proof: ("Rubik-Medium", 56, 76, .largeTitle)
        case .latin: ("BodoniModa-Regular", 17, 22, .body)
        }
    }

    var font: Font { .custom(spec.name, size: spec.size, relativeTo: spec.style) }
    /// Rubik's own line is 1.185 of its size; the rest is added between lines.
    fileprivate var leading: CGFloat { max(0, spec.line - spec.size * 1.185) }
}

extension View {
    func type(_ role: TextRole, _ colour: Color = Palette.ink) -> some View {
        // Half of the extra line goes above and half below, so stacked texts keep the same rhythm as wrapped ones.
        font(role.font).lineSpacing(role.leading).foregroundStyle(colour).padding(.vertical, role.leading / 2)
    }
}

/// The system's own bars, set in the brand's typeface.
@MainActor
enum SystemBars {
    static func useBrandType() {
        func font(_ name: String, _ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont {
            UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(name: name, size: size) ?? .preferredFont(forTextStyle: style), maximumPointSize: size * 1.6)
        }
        let ink = UIColor(Palette.ink)
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: font("Rubik-Medium", 34, .largeTitle), .foregroundColor: ink]
        UINavigationBar.appearance().titleTextAttributes = [.font: font("Rubik-Medium", 17, .headline), .foregroundColor: ink]
        let title: [NSAttributedString.Key: Any] = [.font: UIFont(name: "Rubik-Medium", size: 11) ?? .systemFont(ofSize: 11)]
        UITabBarItem.appearance().setTitleTextAttributes(title, for: .normal)
        let tabs = UITabBarAppearance()
        for items in [tabs.stackedLayoutAppearance, tabs.inlineLayoutAppearance, tabs.compactInlineLayoutAppearance] {
            for state in [items.normal, items.selected] {
                state.badgeBackgroundColor = UIColor(Palette.action)
                state.titleTextAttributes.merge(title) { _, new in new }
            }
        }
        UITabBar.appearance().standardAppearance = tabs
        UITabBar.appearance().scrollEdgeAppearance = tabs
    }
}
