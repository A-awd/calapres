import ImageIO
import SwiftUI

/// The storefront's moving product pictures (rising smoke, turning light), played over the still one.
struct MotionPicture: View {
    let url: URL
    /// The widest this picture appears, in points.
    let width: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var scale
    @State private var shown: MovingFrames.Frame?

    var body: some View {
        ZStack {
            if let shown { Image(decorative: shown.image, scale: scale).resizable().scaledToFit().transition(.opacity) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: url) { await play() }
    }

    private func play() async {
        shown = nil
        guard !reduceMotion, !ProcessInfo.processInfo.isLowPowerModeEnabled,
              let data = try? await ImageLoader.shared.data(url),
              let film = await MovingFrames.open(data, pixels: Int(width * scale)) else { return }
        var index = 0
        var due = ContinuousClock.now
        while !Task.isCancelled {
            let next = await film.frame(index)
            try? await Task.sleep(until: due, clock: .continuous)
            if Task.isCancelled { return }
            if shown == nil { withAnimation { shown = next } } else if let next { shown = next }
            due = max(due, .now) + film.delays[index]
            index = (index + 1) % film.delays.count
        }
    }
}

/// Decodes one frame at a time at the size it is shown, away from the main thread, so scrolling stays smooth.
actor MovingFrames {
    /// A decoded picture never changes, so any thread may read it.
    struct Frame: @unchecked Sendable { let image: CGImage }

    nonisolated let delays: [Duration]
    private let source: CGImageSource
    private let pixels: Int

    /// Nothing comes back for a picture that does not move.
    static func open(_ data: Data, pixels: Int) async -> MovingFrames? { MovingFrames(data: data, pixels: pixels) }

    private init?(data: Data, pixels: Int) {
        // Without this, every full-size frame would stay in memory.
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        let count = CGImageSourceGetCount(source)
        guard count > 1 else { return nil }
        delays = (0..<count).map { MovingFrames.delay(of: $0, in: source) }
        self.source = source
        self.pixels = pixels
    }

    func frame(_ index: Int) -> Frame? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: pixels,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary).map(Frame.init)
    }

    private static func delay(of index: Int, in source: CGImageSource) -> Duration {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
        let timing = properties?[kCGImagePropertyWebPDictionary] as? [CFString: Any]
        let seconds = timing?[kCGImagePropertyWebPUnclampedDelayTime] as? Double ?? 0
        return .seconds(seconds > 0.01 ? seconds : 0.04)
    }
}
