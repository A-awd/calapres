import SwiftUI

/// Where the engraving sits in each campaign photograph, in parts of the picture's width and height.
struct PhotoFocus {
    let aspect: CGFloat
    let centre: CGPoint
    let height: CGFloat

    static func of(_ colour: BurnerColour) -> PhotoFocus {
        switch colour {
        case .beige: PhotoFocus(aspect: 1.778, centre: CGPoint(x: 0.595, y: 0.65), height: 0.17)
        case .white: PhotoFocus(aspect: 1.777, centre: CGPoint(x: 0.535, y: 0.6), height: 0.155)
        case .gray: PhotoFocus(aspect: 1.599, centre: CGPoint(x: 0.55, y: 0.51), height: 0.26)
        }
    }
}

/// A picture's place on the screen, counted from the left edge.
struct PhotoPlace {
    var x: CGFloat, y: CGFloat, width: CGFloat

    /// The opening photograph: the burner in the hand, its name clear of the words below it.
    static func opening(screen: CGFloat, height: CGFloat) -> PhotoPlace {
        let focus = PhotoFocus.of(.beige)
        let width = screen * 1.0547
        let picture = width * focus.aspect
        let nameEnd = (focus.centre.y + focus.height / 2) * picture
        let y = min(-4, height - 165 - nameEnd)
        return PhotoPlace(x: screen - width, y: max(y, height - picture), width: width)
    }

    /// Close on the engraving, centred in what the sheet leaves uncovered.
    static func near(_ colour: BurnerColour, screen: CGFloat, top: CGFloat, sheetTop: CGFloat) -> PhotoPlace {
        let focus = PhotoFocus.of(colour)
        let room = max(120, sheetTop - top)
        let width = min(max(room * 0.8 / (focus.height * focus.aspect), screen * 1.0547), screen * 1.3)
        let picture = width * focus.aspect
        let x = min(0, max(screen - width, screen / 2 - focus.centre.x * width))
        let y = min(0, max(sheetTop + 48 - picture, top + room / 2 - focus.centre.y * picture))
        return PhotoPlace(x: x, y: y, width: width)
    }

    func mixed(with other: PhotoPlace, _ amount: CGFloat) -> PhotoPlace {
        PhotoPlace(x: x + (other.x - x) * amount, y: y + (other.y - y) * amount, width: width + (other.width - width) * amount)
    }
}

struct PlacedPhoto: View {
    let colour: BurnerColour
    let place: PhotoPlace

    var body: some View {
        Image(colour.photo).resizable()
            .frame(width: place.width, height: place.width * PhotoFocus.of(colour).aspect)
            .offset(x: place.x, y: place.y)
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .topLeading)
            .environment(\.layoutDirection, .leftToRight)
    }
}

/// The approach: as the sheet rises, the photograph comes closer to the engraving, and it goes back with the sheet.
struct BurnerStage: View {
    @Environment(BurnerOrder.self) private var order
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let screen: CGSize
    let top: CGFloat
    let openingHeight: CGFloat

    var body: some View {
        let sheetTop = min(order.sheetTop, screen.height)
        let amount = min(1, max(0, (screen.height - sheetTop) / (screen.height * 0.35)))
        let settled = reduceMotion ? screen.height * 0.3 : sheetTop
        let near = PhotoPlace.near(order.colour, screen: screen.width, top: top, sheetTop: settled)
        let start = order.colour == .beige ? PhotoPlace.opening(screen: screen.width, height: openingHeight) : near
        ZStack(alignment: .topLeading) {
            Palette.night
            PlacedPhoto(colour: order.colour, place: reduceMotion ? near : start.mixed(with: near, amount))
                .id(order.colour).transition(.opacity)
            LinearGradient(stops: [.init(color: Palette.night.opacity(0.6), location: 0), .init(color: .clear, location: 0.27)], startPoint: .top, endPoint: .bottom)
            Palette.night.opacity(order.path.isEmpty ? 0 : 0.32)
            if order.path.isEmpty, sheetTop > 230 { caption.offset(y: sheetTop - 80) }
        }
        .animation(Motion.choose, value: order.colour)
        .animation(Motion.choose, value: order.path)
        .opacity(min(1, amount * (reduceMotion ? 1 : 5)))
        .contentShape(.rect)
        .onTapGesture { order.close() }
        .allowsHitTesting(order.isOpen)
        .accessibilityHidden(true)
    }

    private var caption: some View {
        Text(order.engraving.isActive ? "مثال من أعمالنا" : "الصورة مع حفر، ومبخرتك تصلك بدونه")
            .type(.note, Palette.page)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.horizontal, Space.margin).padding(.top, 40).padding(.bottom, 56)
            .background {
                LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: Palette.night.opacity(0.6), location: 0.35), .init(color: Palette.night.opacity(0.8), location: 0.7)], startPoint: .top, endPoint: .bottom)
            }
    }
}

/// Reports where a sheet really is, on every frame, while it rises, is dragged or falls.
struct SheetFollower: UIViewRepresentable {
    let moved: @MainActor (CGFloat) -> Void

    func makeUIView(context: Context) -> FollowerView { FollowerView(moved: moved) }
    func updateUIView(_ view: FollowerView, context: Context) {}

    final class FollowerView: UIView {
        private let moved: @MainActor (CGFloat) -> Void
        private var link: CADisplayLink?
        private var last = CGFloat.infinity

        init(moved: @escaping @MainActor (CGFloat) -> Void) {
            self.moved = moved
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            link?.invalidate()
            link = nil
            guard window != nil else { return }
            let link = CADisplayLink(target: self, selector: #selector(step))
            link.add(to: .main, forMode: .common)
            self.link = link
        }

        @objc private func step() {
            guard let window else { return }
            let shown = layer.presentation() ?? layer
            let y = shown.convert(CGPoint.zero, to: window.layer.presentation() ?? window.layer).y
            guard abs(y - last) > 0.25 else { return }
            last = y
            moved(y)
        }
    }
}
