import SwiftUI

/// Colours read from the live storefront theme.
enum Palette {
    static let page = Color(hex: 0xFFFEFA)
    static let ink = Color(hex: 0x231D1A)
    static let muted = Color(hex: 0x70665F)
    static let rule = Color(hex: 0xE6DFD7)
    static let border = Color(hex: 0xC5BCB4)
    static let accent = Color(hex: 0x512131)
    static let accentPressed = Color(hex: 0x361523)
    static let photo = Color(hex: 0xF6F5F1)
    static let photoShadow = Color(hex: 0xDCD6CD)
    static let engravingInk = Color(hex: 0x44271B)
    static let engravingGround = Color(hex: 0xDFD4C3)
    static let engravingLine = Color(hex: 0x8A776C)
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension Font {
    enum RubikWeight: String { case light = "Light", regular = "Regular", medium = "Medium" }

    static func rubik(_ size: CGFloat, _ weight: RubikWeight = .regular, relativeTo style: TextStyle = .body) -> Font {
        .custom("Rubik-\(weight.rawValue)", size: size, relativeTo: style)
    }

    static func bodoni(_ size: CGFloat) -> Font { .custom("BodoniModa-Regular", size: size, relativeTo: .title) }
}

/// The wine-coloured buy button.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.rubik(17, .medium))
            .foregroundStyle(Palette.page)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(configuration.isPressed ? Palette.accentPressed : Palette.accent)
            .opacity(isEnabled ? 1 : 0.45)
            .contentShape(.rect)
    }
}

/// A quiet press effect for cards and rows.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.7 : 1).contentShape(.rect)
    }
}

extension View {
    /// The storefront's header: ivory bar with the wordmark in the middle.
    func maisonBar(showsSearch: Bool = true) -> some View { modifier(MaisonBar(showsSearch: showsSearch)) }
}

private struct MaisonBar: ViewModifier {
    @Environment(Router.self) private var router
    let showsSearch: Bool

    func body(content: Content) -> some View {
        content
            .background(Palette.page)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Palette.page, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Image(.wordmark).resizable().scaledToFit().frame(height: 18).foregroundStyle(Palette.ink)
                        .accessibilityLabel("كالابريز")
                }
                if showsSearch {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { router.isSearching = true } label: { Image(systemName: "magnifyingglass") }
                            .tint(Palette.ink)
                            .accessibilityLabel("البحث")
                            .accessibilityIdentifier("search")
                    }
                }
            }
    }
}
