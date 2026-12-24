import SwiftUI

/// Loads store pictures at the size they are shown, and keeps them in memory and on disk.
actor ImageLoader {
    static let shared = ImageLoader()

    private let session: URLSession
    private var running: [URL: Task<UIImage, Error>] = [:]
    private nonisolated let memory = ImageMemory()

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(memoryCapacity: 8 << 20, diskCapacity: 300 << 20,
                                          directory: .cachesDirectory.appending(path: "pictures"))
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        configuration.httpMaximumConnectionsPerHost = 8
        configuration.timeoutIntervalForRequest = 20
        session = URLSession(configuration: configuration)
    }

    /// Already decoded pictures are returned without waiting, so scrolling back never flickers.
    nonisolated func cached(_ url: URL, width: Int) -> UIImage? { memory[Self.sized(url, width: width)] }

    func image(_ url: URL, width: Int) async throws -> UIImage {
        let url = Self.sized(url, width: width)
        if let image = memory[url] { return image }
        if let task = running[url] { return try await task.value }
        let task = Task { [session] in
            let (data, response) = try await session.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200, let image = UIImage(data: data) else {
                throw URLError(.cannotDecodeContentData)
            }
            return await image.byPreparingForDisplay() ?? image
        }
        running[url] = task
        defer { running[url] = nil }
        let image = try await task.value
        memory[url] = image
        return image
    }

    func data(_ url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    /// Shopify resizes on request; a few fixed widths keep the cache effective.
    static func sized(_ url: URL, width: Int) -> URL {
        let step = [240, 480, 720, 1080, 1600, 2048].first { $0 >= width } ?? 2048
        guard var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        parts.queryItems = (parts.queryItems ?? []).filter { $0.name != "width" } + [URLQueryItem(name: "width", value: "\(step)")]
        return parts.url ?? url
    }
}

/// `NSCache` is safe to use from any thread.
private final class ImageMemory: @unchecked Sendable {
    private let cache: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.totalCostLimit = 120 << 20
        return cache
    }()

    subscript(url: URL) -> UIImage? {
        get { cache.object(forKey: url as NSURL) }
        set {
            guard let newValue else { return }
            cache.setObject(newValue, forKey: url as NSURL, cost: Int(newValue.size.width * newValue.size.height * newValue.scale * newValue.scale * 4))
        }
    }
}

struct StoreImage: View {
    let url: URL?
    /// The widest this picture appears, in points.
    let width: CGFloat
    var contentMode: ContentMode = .fit

    @Environment(\.displayScale) private var scale
    @State private var loaded: (url: URL, image: UIImage)?

    var body: some View {
        ZStack {
            if let image = current {
                Image(uiImage: image).resizable().aspectRatio(contentMode: contentMode).transition(.opacity)
            }
        }
        .task(id: url) {
            guard let url, current == nil else { return }
            for attempt in 0..<3 {
                if attempt > 0 { try? await Task.sleep(for: .seconds(attempt * 2)) }
                if Task.isCancelled { return }
                if let image = try? await ImageLoader.shared.image(url, width: pixels) {
                    withAnimation(.easeOut(duration: 0.2)) { loaded = (url, image) }
                    return
                }
            }
        }
    }

    private var pixels: Int { Int(width * scale) }

    private var current: UIImage? {
        guard let url else { return nil }
        return loaded?.url == url ? loaded?.image : ImageLoader.shared.cached(url, width: pixels)
    }
}
