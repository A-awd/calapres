import SwiftUI

/// One of the shop's own photographs, and the part of it that a place shows.
struct Shot: Hashable, Identifiable {
    let picture: ImageResource
    /// The place this part was chosen for. A place of another size shows the same part, larger or smaller.
    let boxWidth: CGFloat, boxHeight: CGFloat
    /// How wide the whole photograph is in that place, and how far it is moved.
    let width: CGFloat, left: CGFloat, top: CGFloat
    /// The photograph's height for each point of width.
    var ratio: CGFloat = 1.25

    var id: Self { self }

    init(_ picture: ImageResource, _ boxWidth: CGFloat, _ boxHeight: CGFloat, width: CGFloat, left: CGFloat, top: CGFloat, ratio: CGFloat = 1.25) {
        (self.picture, self.boxWidth, self.boxHeight) = (picture, boxWidth, boxHeight)
        (self.width, self.left, self.top, self.ratio) = (width, left, top, ratio)
    }
}

extension Shot {
    // The campaign's photographs, named after what they show.
    static let hero = Shot(.campaignHold, 402, 690, width: 500, left: -88, top: -28)
    static let seller = Shot(.campaignServe, 402, 260, width: 520, left: -90, top: -262)
    static let ordered = Shot(.campaignServe, 402, 400, width: 500, left: -60, top: -160)
    static let emptyCart = Shot(.campaignWhite, 402, 470, width: 480, left: -40, top: -108)

    // Closer looks at the studio scenes.
    static let violet = Shot(.sceneGrisDiorViolet, 402, 462, width: 402, left: 0, top: -30)
    static let rose = Shot(.sceneGrisDiorRose, 402, 462, width: 402, left: 0, top: -20)
    static let grisDior = Shot(.sceneGrisDior, 402, 462, width: 402, left: 0, top: -14)
    static let luneFeline = Shot(.sceneLuneFeline, 402, 462, width: 402, left: 0, top: -30)
    static let cinnamon = Shot(.sceneLuneFeline, 402, 462, width: 880, left: -478, top: 0)
    static let cardamom = Shot(.sceneLuneFeline, 402, 462, width: 880, left: -478, top: -600)
}

extension BurnerColour {
    /// The set on its tray, across the whole screen.
    func wide(_ height: CGFloat) -> Shot {
        let isLow = height < 300
        return switch self {
        case .beige: Shot(.campaignBeige, 402, height, width: isLow ? 460 : 450, left: isLow ? -30 : -22, top: isLow ? -262 : -148)
        case .white: Shot(.campaignWhite, 402, height, width: isLow ? 460 : 450, left: isLow ? -30 : -22, top: isLow ? -262 : -148)
        case .gray: Shot(.burnerGray, 402, height, width: 402, left: 0, top: isLow ? -164 : -120, ratio: 1.6)
        }
    }

    /// The burner alone, for an upright place.
    var upright: Shot {
        switch self {
        case .beige: Shot(.burnerBeige, 200, 290, width: 290, left: -44, top: -153, ratio: 1.778)
        case .white: Shot(.burnerWhite, 200, 290, width: 270, left: -46, top: -120, ratio: 1.778)
        case .gray: Shot(.burnerGray, 200, 290, width: 232, left: -31, top: -58, ratio: 1.6)
        }
    }
}

/// Photographs never mirror in Arabic, so their places are counted from the left.
struct ShotPicture: View {
    let shot: Shot

    init(_ shot: Shot) { self.shot = shot }

    var body: some View {
        GeometryReader { space in
            let scale = max(space.size.width / shot.boxWidth, space.size.height / shot.boxHeight)
            Image(shot.picture).resizable()
                .frame(width: shot.width * scale, height: shot.width * shot.ratio * scale)
                .offset(x: (space.size.width - shot.boxWidth * scale) / 2 + shot.left * scale, y: (space.size.height - shot.boxHeight * scale) / 2 + shot.top * scale)
                .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
        }
        .environment(\.layoutDirection, .leftToRight)
        .clipped().contentShape(.rect).accessibilityHidden(true)
    }
}

/// What a product page can show at its top.
enum GalleryPicture: Hashable, Identifiable {
    case shot(Shot)
    case bottle(Product)
    case set(BurnerColour)

    var id: Self { self }

    /// The clock and the buttons over a dark photograph are white.
    var isDark: Bool {
        guard case .shot(let shot) = self else { return false }
        return ![.sceneGrisDior, .sceneGrisDiorRose, .sceneGrisDiorViolet, .sceneLuneFeline].contains(shot.picture)
    }

    static func all(of burner: BurnerColour) -> [GalleryPicture] {
        switch burner {
        case .beige: [.shot(burner.wide(388)), .shot(burner.upright), .shot(.ordered), .set(burner)]
        case .white: [.shot(burner.wide(388)), .shot(burner.upright), .set(burner)]
        case .gray: [.shot(burner.wide(388)), .set(burner)]
        }
    }

    static func all(of perfume: Product) -> [GalleryPicture] {
        switch perfume.handle {
        case "dior-gris-dior": [.shot(.grisDior), .bottle(perfume), .shot(.violet), .shot(.rose)]
        case "atelier-des-ors-lune-feline": [.shot(.luneFeline), .bottle(perfume), .shot(.cinnamon), .shot(.cardamom)]
        default: [.bottle(perfume)]
        }
    }
}

/// The large picture of a product page. Touching a small one brings it here.
struct GalleryStage: View {
    let picture: GalleryPicture
    /// Room for the bar, on pictures that stand on the page's own white.
    let bar: CGFloat

    var body: some View {
        Group {
            switch picture {
            case .shot(let shot): ShotPicture(shot)
            case .bottle(let product): BottlePicture(product: product, detail: .page, fill: 0.94).padding(.top, bar)
            case .set(let colour): BurnerPicture(colour: colour).padding(.horizontal, Space.margin).padding(.top, bar).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .id(picture).transition(.opacity)
    }
}

struct GalleryRow: View {
    let pictures: [GalleryPicture]
    @Binding var shown: GalleryPicture?

    var body: some View {
        let first = shown ?? pictures.first
        let others = pictures.filter { $0 != first }
        if !others.isEmpty {
            HStack(spacing: 2) {
                ForEach(others) { picture in
                    Button { withAnimation(Motion.choose) { shown = picture } } label: {
                        Palette.photo.overlay {
                            switch picture {
                            case .shot(let shot): ShotPicture(shot)
                            case .bottle(let product): BottlePicture(product: product, fill: 0.9)
                            case .set(let colour): BurnerPicture(colour: colour).padding(Space.near)
                            }
                        }
                        .frame(maxWidth: .infinity).frame(height: 100).clipped().contentShape(.rect)
                    }
                    .buttonStyle(PressableStyle()).accessibilityLabel("صورة أخرى")
                }
                // One small picture keeps the size it has beside two others.
                ForEach(0..<max(0, 3 - others.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity).frame(height: 100) }
            }
            .padding(.top, 2)
            Rule()
        }
    }
}
