import ImageIO
import SwiftUI

/// The storefront's moving product pictures (rising smoke, turning light), played over the still one.
struct MotionPicture: View {
    let url: URL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var data: Data?

    var body: some View {
        ZStack {
            if let data, !reduceMotion { AnimatedImage(data: data).transition(.opacity) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: url) {
            data = nil
            guard !reduceMotion, !ProcessInfo.processInfo.isLowPowerModeEnabled else { return }
            let loaded = try? await ImageLoader.shared.data(url)
            withAnimation { data = loaded }
        }
    }
}

private struct AnimatedImage: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> AnimatedImageView {
        let view = AnimatedImageView()
        view.contentMode = .scaleAspectFit
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ view: AnimatedImageView, context: Context) { view.data = data }
}

private final class AnimatedImageView: UIImageView {
    private var run = 0

    var data: Data? {
        didSet { if data != oldValue { play() } }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        play()
    }

    private func play() {
        run += 1
        guard window != nil, let data else { return }
        let current = run
        CGAnimateImageDataWithBlock(data as CFData, nil) { [weak self] _, frame, stop in
            // ImageIO calls back on the main run loop.
            nonisolated(unsafe) let frame = frame
            let isPlaying = MainActor.assumeIsolated {
                guard let self, self.run == current, self.window != nil else { return false }
                self.image = UIImage(cgImage: frame)
                return true
            }
            if !isPlaying { stop.pointee = true }
        }
    }
}
