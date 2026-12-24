import Foundation
import Observation

@MainActor @Observable
final class CartStore {
    private(set) var cart: Cart?
    private(set) var isWorking = false
    private(set) var failure: StorefrontError?
    /// The line whose quantity is changing now.
    private(set) var changingLineID: String?
    /// The last piece taken out, kept for a moment so it can come back.
    private(set) var removed: CartLine?
    /// What was just paid for, shown once with what happens next.
    private(set) var placed: Cart?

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
        removed = nil
        return await perform { try await self.submit(lines) }
    }

    func add(burner: Product, engraving: Engraving, card: GiftCard) async -> Bool {
        removed = nil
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
        guard let id = cart?.id, !isWorking else { return }
        changingLineID = line.id
        defer { changingLineID = nil }
        removed = nil
        let isDone = await perform {
            guard quantity > 0 else { return try await self.client.removeLine(line.id, from: id) }
            return try await self.client.setQuantity(quantity, ofLine: line.id, in: id)
        }
        if isDone, quantity == 0, !line.isSoldOut { removed = line }
    }

    /// Takes out everything the store can no longer sell, so the rest can be paid for.
    func removeSoldOut() async -> Bool {
        guard let cart else { return false }
        return await perform {
            var latest = cart
            for line in cart.soldOutLines { latest = try await self.client.removeLine(line.id, from: cart.id) }
            return latest
        }
    }

    func bringBack() async {
        guard let line = removed else { return }
        if await perform({ try await self.submit([line.draft]) }) { removed = nil }
    }

    func forgetRemoved() { removed = nil }
    func clearFailure() { failure = nil }
    func report(_ failure: StorefrontError) { self.failure = failure }

    func shortage(of line: CartLine) -> CartShortage.Kind? { cart?.shortages.first { $0.lineID == line.id }?.kind }

    /// The order is placed, so the cart is spent.
    func finishOrder() {
        placed = cart
        forget()
    }

    func closeOrder() { placed = nil }

    func forget() {
        cart = nil
        defaults.removeObject(forKey: Self.cartKey)
    }

    #if DEBUG
    /// Shows a state that the live store cannot be asked for, only for pictures of the screens.
    func pretend(cart: Cart?, placed: Cart? = nil, failure: StorefrontError? = nil, removed: CartLine? = nil) {
        (self.cart, self.placed, self.failure, self.removed) = (cart, placed, failure, removed)
    }
    #endif

    private func submit(_ lines: [CartLineDraft]) async throws -> Cart {
        guard let id = defaults.string(forKey: Self.cartKey) else { return try await kept(client.createCart(lines: lines), before: nil) }
        // An expired or already ordered cart cannot take new lines.
        guard let before = try await client.cart(id: id) else { return try await kept(client.createCart(lines: lines), before: nil) }
        return try await kept(client.addLines(lines, to: id), before: before)
    }

    /// When the store could not give a piece, whatever came with it (its gift card) must not stay behind alone.
    private func kept(_ after: Cart, before: Cart?) async throws -> Cart {
        guard let shortage = after.shortages.first else { return after }
        var latest = after
        let known = Set((before?.lines ?? []).map(\.id))
        for line in after.lines where !known.contains(line.id) { latest = try await client.removeLine(line.id, from: after.id) }
        cart = latest
        defaults.set(latest.id, forKey: Self.cartKey)
        throw shortage.kind == .soldOut ? StorefrontError.soldOut : StorefrontError.notEnough
    }

    private func perform(_ work: @MainActor () async throws -> Cart) async -> Bool {
        guard !isWorking else { return false }
        isWorking = true
        failure = nil
        defer { isWorking = false }
        do {
            let updated = try await work()
            cart = updated
            defaults.set(updated.id, forKey: Self.cartKey)
            return true
        } catch {
            failure = (error as? StorefrontError) ?? .unavailable
            // The change may have reached the store before the connection dropped; show what it really holds.
            if let id = defaults.string(forKey: Self.cartKey), let latest = try? await client.cart(id: id) { cart = latest }
            return false
        }
    }
}
