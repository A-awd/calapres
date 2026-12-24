import Foundation
import Observation

@MainActor @Observable
final class CatalogStore {
    private(set) var catalog: Catalog
    private(set) var isLoading = false
    private(set) var failure: StorefrontError?

    @ObservationIgnored private let client: StorefrontClient
    @ObservationIgnored private let cacheURL: URL
    @ObservationIgnored private var lastRefresh: Date?

    var isEmpty: Bool { catalog.products.isEmpty }

    init(client: StorefrontClient = StorefrontClient(), cacheURL: URL = .cachesDirectory.appending(path: "catalog-v1.json")) {
        self.client = client
        self.cacheURL = cacheURL
        catalog = (try? JSONDecoder().decode(Catalog.self, from: Data(contentsOf: cacheURL))) ?? .empty
    }

    /// Shows the saved catalog at once and brings prices up to date behind it.
    func refresh(force: Bool = false) async {
        if isLoading { return }
        #if DEBUG
        if isPretending { return }
        #endif
        if !force, let lastRefresh, Date.now.timeIntervalSince(lastRefresh) < 300 { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let fresh = try await client.loadCatalog()
            guard !fresh.products.isEmpty else { throw StorefrontError.unavailable }
            if fresh != catalog { catalog = fresh }
            lastRefresh = .now
            failure = nil
            if let data = try? JSONEncoder().encode(fresh) { try? data.write(to: cacheURL, options: .atomic) }
        } catch let error as StorefrontError {
            failure = error
        } catch {
            // The screen went away; the next visit refreshes.
        }
    }

    #if DEBUG
    @ObservationIgnored private var isPretending = false

    /// Shows a state that the live store cannot be asked for, only for pictures of the screens.
    func pretend(isEmpty: Bool, failure: StorefrontError?) {
        isPretending = true
        if isEmpty { catalog = .empty }
        (self.failure, isLoading) = (failure, isEmpty && failure == nil)
    }
    #endif
}
