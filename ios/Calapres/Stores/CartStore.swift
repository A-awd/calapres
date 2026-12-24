import Foundation
import Observation

@MainActor @Observable
final class CartStore {
    private(set) var cart: Cart?
    private(set) var isWorking = false
    var message: String?

    @ObservationIgnored private let client: StorefrontClient
    @ObservationIgnored private let uploader: DesignUploader
    @ObservationIgnored private let defaults: UserDefaults
    private static let cartKey = "cart-id"

    var count: Int { cart?.totalQuantity ?? 0 }
    var isEmpty: Bool { cart?.lines.isEmpty ?? true }

    init(client: StorefrontClient = StorefrontClient(), uploader: DesignUploader = DesignUploader(), defaults: UserDefaults = .standard) {
        self.client = client
        self.uploader = uploader
        self.defaults = defaults
    }

    func restore() async {
        guard !isWorking, let id = defaults.string(forKey: Self.cartKey) else { return }
        do {
            let latest = try await client.cart(id: id)
            // A change that started meanwhile has newer contents than this answer.
            guard !isWorking, defaults.string(forKey: Self.cartKey) == id else { return }
            if let latest { cart = latest } else { forget() }
        } catch {
            // Keep the saved cart: being offline must not empty it.
        }
    }

    func add(_ lines: [CartLineDraft]) async -> Bool {
        await perform { try await self.submit(lines) }
    }

    func add(burner: Product, engraving: Engraving, card: GiftCard) async -> Bool {
        guard let variant = engraving.isActive ? burner.engravedVariant : burner.plainVariant else { return false }
        return await perform {
            var designURL: URL?
            if engraving.method == .upload, let design = engraving.design {
                designURL = try await self.uploader.upload(design, variantID: variant.id)
            }
            var lines = [CartLineDraft(variantID: variant.id, attributes: engraving.attributes(designURL: designURL))]
            if card.isOn { lines.append(CartLineDraft(variantID: GiftCard.variantID, attributes: card.attributes(for: burner))) }
            return try await self.submit(lines)
        }
    }

    func setQuantity(_ quantity: Int, of line: CartLine) async {
        guard let id = cart?.id else { return }
        _ = await perform {
            quantity > 0
                ? try await self.client.setQuantity(quantity, ofLine: line.id, in: id)
                : try await self.client.removeLine(line.id, from: id)
        }
    }

    /// The order is placed, so the cart is spent.
    func forget() {
        cart = nil
        defaults.removeObject(forKey: Self.cartKey)
    }

    private func submit(_ lines: [CartLineDraft]) async throws -> Cart {
        guard let id = defaults.string(forKey: Self.cartKey) else { return try await client.createCart(lines: lines) }
        // An expired or already ordered cart cannot take new lines.
        guard try await client.cart(id: id) != nil else { return try await client.createCart(lines: lines) }
        return try await client.addLines(lines, to: id)
    }

    private func perform(_ work: @escaping () async throws -> Cart) async -> Bool {
        guard !isWorking else { return false }
        isWorking = true
        defer { isWorking = false }
        do {
            let updated = try await work()
            cart = updated
            defaults.set(updated.id, forKey: Self.cartKey)
            return true
        } catch {
            message = (error as? StorefrontError)?.errorDescription ?? StorefrontError.unavailable.errorDescription
            // The change may have reached the store before the connection dropped; show what it really holds.
            if let id = defaults.string(forKey: Self.cartKey), let latest = try? await client.cart(id: id) { cart = latest }
            return false
        }
    }
}
