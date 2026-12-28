import SwiftUI

/// A bottle picture made ready for the shelves: on the shelf's own ground, and with the bottle's place in it known,
/// so every bottle stands equally tall whatever margin its picture came with.
struct Bottle: Sendable {
    let image: UIImage
    /// Where the bottle is, in parts of the picture.
    let place: CGRect

    /// The shelf's colour, `Palette.photo`.
    static let ground: [Int] = [255, 255, 255]

    static func prepare(_ source: UIImage) -> Bottle {
        let asItIs = Bottle(image: source, place: CGRect(x: 0, y: 0, width: 1, height: 1))
        guard let picture = source.cgImage, picture.width > 20, picture.height > 20, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return asItIs }
        let (width, height) = (picture.width, picture.height)
        guard let canvas = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                                     bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue), let data = canvas.data else { return asItIs }
        let area = CGRect(x: 0, y: 0, width: width, height: height)
        canvas.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
        canvas.fill(area)
        canvas.draw(picture, in: area)
        let place = settle(data.bindMemory(to: UInt8.self, capacity: width * height * 4), width: width, height: height)
        return canvas.makeImage().map { Bottle(image: UIImage(cgImage: $0), place: place) } ?? asItIs
    }

    /// Turns the picture's own off-white into the shelf's colour, and finds the bottle.
    private static func settle(_ bytes: UnsafeMutablePointer<UInt8>, width: Int, height: Int) -> CGRect {
        // The picture's ground, read along its edges.
        var counts = [[Int]](repeating: [Int](repeating: 0, count: 256), count: 3)
        let rim = max(2, width / 60)
        var total = 0
        for y in 0..<height {
            for x in 0..<width where y < rim || x < rim || x >= width - rim {
                let at = (y * width + x) * 4
                for channel in 0..<3 { counts[channel][Int(bytes[at + channel])] += 1 }
                total += 1
            }
        }
        var tables = [[Int]]()
        for channel in 0..<3 {
            var seen = 0, level = 0
            while level < 255, seen + counts[channel][level] < total / 20 { seen += counts[channel][level]; level += 1 }
            let white = max(120, Double(level) * 0.985)
            tables.append((0..<256).map { min(255, Int((Double($0) / white * 255).rounded())) })
        }
        let (red, green, blue) = (tables[0], tables[1], tables[2])
        let fade = max(1, min(width, height) * 3 / 100)
        var columns = [Int](repeating: 0, count: width), rows = [Int](repeating: 0, count: height)
        for y in 0..<height {
            let fromEnd = min(y, height - 1 - y)
            for x in 0..<width {
                let at = (y * width + x) * 4
                var (r, g, b) = (red[Int(bytes[at])], green[Int(bytes[at + 1])], blue[Int(bytes[at + 2])])
                // The outermost edge melts away, so no frame shows around the picture.
                let edge = min(fromEnd, min(x, width - 1 - x))
                if edge < fade {
                    r = 255 - (255 - r) * edge / fade
                    g = 255 - (255 - g) * edge / fade
                    b = 255 - (255 - b) * edge / fade
                }
                if min(r, min(g, b)) < 204 { columns[x] += 1; rows[y] += 1 }
                bytes[at] = UInt8(r * ground[0] / 255)
                bytes[at + 1] = UInt8(g * ground[1] / 255)
                bytes[at + 2] = UInt8(b * ground[2] / 255)
            }
        }
        guard let left = columns.firstIndex(where: { $0 * 50 > height }), let right = columns.lastIndex(where: { $0 * 50 > height }),
              let top = rows.firstIndex(where: { $0 * 50 > width }), let bottom = rows.lastIndex(where: { $0 * 50 > width }), right > left, bottom > top else {
            return CGRect(x: 0, y: 0, width: 1, height: 1)
        }
        return CGRect(x: CGFloat(left) / CGFloat(width), y: CGFloat(top) / CGFloat(height),
                      width: CGFloat(right - left + 1) / CGFloat(width), height: CGFloat(bottom - top + 1) / CGFloat(height))
    }
}

/// Prepared bottles, kept while the app runs.
enum BottleShelf {
    private static let kept = Kept()

    static func cached(_ url: URL, pixels: Int) -> Bottle? { kept[key(url, pixels)] }

    static func bottle(_ url: URL, pixels: Int) async throws -> Bottle {
        if let bottle = cached(url, pixels: pixels) { return bottle }
        let image = try await ImageLoader.shared.image(url, width: pixels)
        let bottle = await Task.detached(priority: .userInitiated) { Bottle.prepare(image) }.value
        kept[key(url, pixels)] = bottle
        return bottle
    }

    private static func key(_ url: URL, _ pixels: Int) -> NSURL { ImageLoader.sized(url, width: pixels) as NSURL }

    /// `NSCache` is safe to use from any thread.
    private final class Kept: @unchecked Sendable {
        private final class Box { let bottle: Bottle; init(_ bottle: Bottle) { self.bottle = bottle } }
        private let cache: NSCache<NSURL, Box> = {
            let cache = NSCache<NSURL, Box>()
            cache.totalCostLimit = 100 << 20
            return cache
        }()

        subscript(key: NSURL) -> Bottle? {
            get { cache.object(forKey: key)?.bottle }
            set {
                guard let newValue else { return }
                cache.setObject(Box(newValue), forKey: key, cost: Int(newValue.image.size.width * newValue.image.size.height * 4))
            }
        }
    }
}

/// A perfume's bottle, standing in the middle of the place it is given.
struct BottlePicture: View {
    enum Detail: Int { case small = 480, card = 720, page = 1080 }

    let product: Product
    var detail = Detail.card
    /// How much of the place's height the bottle takes.
    var fill: CGFloat = 0.8
    @State private var loaded: (url: URL, bottle: Bottle)?
    @State private var isMissing = false

    private var url: URL? { product.primaryImageURL }

    var body: some View {
        GeometryReader { space in
            if let bottle = current {
                let size = bottle.image.size, place = bottle.place
                let scale = min(space.size.height * fill / (place.height * size.height), space.size.width * 0.74 / (place.width * size.width))
                Image(uiImage: bottle.image).resizable().interpolation(.high)
                    .frame(width: size.width * scale, height: size.height * scale)
                    .position(x: space.size.width / 2 + (0.5 - place.midX) * size.width * scale,
                              y: space.size.height / 2 + (0.5 - place.midY) * size.height * scale)
                    .transition(.opacity)
            } else if url != nil, !isMissing {
                // A quiet shape holds the place, so a slow connection never shows an empty page.
                Palette.field.frame(width: space.size.height * fill * 0.44, height: space.size.height * fill)
                    .position(x: space.size.width / 2, y: space.size.height / 2)
            } else {
                Text(String((product.latinTitle ?? product.vendor).prefix(1))).font(.custom("BodoniModa-Regular", size: 32)).foregroundStyle(Palette.quiet)
                    .position(x: space.size.width / 2, y: space.size.height / 2)
            }
        }
        // Places are counted from the left, in Arabic too.
        .environment(\.layoutDirection, .leftToRight)
        .task(id: url) {
            guard let url, BottleShelf.cached(url, pixels: detail.rawValue) == nil else { return }
            isMissing = false
            for attempt in 0..<3 {
                if attempt > 0 { try? await Task.sleep(for: .seconds(attempt * 2)) }
                if Task.isCancelled { return }
                if let bottle = try? await BottleShelf.bottle(url, pixels: detail.rawValue) {
                    withAnimation(.easeOut(duration: 0.2)) { loaded = (url, bottle) }
                    return
                }
            }
            isMissing = true
        }
    }

    /// Until the large picture arrives, the one from the shelf stands in for it.
    private var current: Bottle? {
        guard let url else { return nil }
        if let loaded, loaded.url == url { return loaded.bottle }
        return BottleShelf.cached(url, pixels: detail.rawValue) ?? BottleShelf.cached(url, pixels: Detail.card.rawValue)
    }
}

/// The burner set of one colour, cut out from the campaign's own photographs.
struct BurnerPicture: View {
    let colour: BurnerColour

    var body: some View { Image(colour.setPicture).resizable().interpolation(.high).scaledToFit() }
}

/// Any product on the shelf, the same everywhere it appears: a bottle on white, a burner in its photograph.
struct ProductPicture: View {
    let product: Product
    var detail = BottlePicture.Detail.card

    var body: some View {
        Palette.photo.overlay {
            if let colour = product.burnerColour { ShotPicture(colour.upright) } else { BottlePicture(product: product, detail: detail, fill: 0.86) }
        }
        .clipped().accessibilityHidden(true)
    }
}

extension BurnerColour {
    var setPicture: ImageResource {
        switch self {
        case .beige: .setBeige
        case .white: .setWhite
        case .gray: .setGray
        }
    }
}
