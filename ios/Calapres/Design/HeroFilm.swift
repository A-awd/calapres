import AVFoundation
import SwiftUI

/// The store's opening film: silent, looping, bundled so it starts without waiting.
struct HeroFilm: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var isVisible = false

    var body: some View {
        ZStack {
            if let poster = Self.poster { Image(uiImage: poster).resizable().scaledToFill() }
            if !reduceMotion { LoopingFilm(isPlaying: isVisible && scenePhase == .active) }
        }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        .accessibilityElement()
        .accessibilityLabel("مجموعة مباخر كالابريز")
    }

    private static let poster = Bundle.main.url(forResource: "hero-poster", withExtension: "jpg").flatMap { UIImage(contentsOfFile: $0.path(percentEncoded: false)) }
}

private struct LoopingFilm: UIViewRepresentable {
    let isPlaying: Bool

    func makeUIView(context: Context) -> FilmView { FilmView() }
    func updateUIView(_ view: FilmView, context: Context) { view.setPlaying(isPlaying) }
}

private final class FilmView: UIView {
    private let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?

    override class var layerClass: AnyClass { AVPlayerLayer.self }

    init() {
        super.init(frame: .zero)
        guard let layer = layer as? AVPlayerLayer, let url = Bundle.main.url(forResource: "hero", withExtension: "mp4") else { return }
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        layer.player = player
        layer.videoGravity = .resizeAspectFill
        looper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func setPlaying(_ isPlaying: Bool) {
        if isPlaying { player.play() } else { player.pause() }
    }
}
