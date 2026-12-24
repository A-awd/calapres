import Foundation

struct CartLine: Identifiable, Hashable, Sendable {
    let id: String
    var quantity: Int
    let attributes: [CartAttribute]
    let variantID: String
    let variantTitle: String
    let productTitle: String
    let productHandle: String
    let imageURL: URL?
    /// Whether the store can still sell this piece.
    let isAvailable: Bool
    /// What the line costs before any cart discount.
    let price: Money

    func value(_ key: String) -> String? { attributes.first { $0.key == key }?.value }

    var isGiftCard: Bool { variantID == GiftCard.variantID }
    var isEngraved: Bool { value("طريقة التخصيص") != nil }
    /// The words the workshop engraves, when the engraving is made of words.
    var engravedText: String? { value("نص الحفر") }
    var isSoldOut: Bool { !isAvailable || quantity == 0 }

    /// The same piece again, for taking back a removal.
    var draft: CartLineDraft { CartLineDraft(variantID: variantID, quantity: max(1, quantity), attributes: attributes) }

    var displayVariant: String? { variantTitle == "Default Title" ? nil : variantTitle }
}

struct Cart: Identifiable, Hashable, Sendable {
    let id: String
    let checkoutURL: URL
    let totalQuantity: Int
    /// What the customer pays, with every discount the store applies by itself.
    let total: Money
    var lines: [CartLine]
    /// What the store could not give in the last change.
    var shortages: [CartShortage] = []

    /// How much the store took off the pieces' prices, or nothing.
    var discount: Money? {
        let full = lines.reduce(Decimal(0)) { $0 + $1.price.amount }
        return full > total.amount ? Money(amount: full - total.amount, currencyCode: total.currencyCode) : nil
    }

    var soldOutLines: [CartLine] { lines.filter(\.isSoldOut) }
}

/// The store had fewer pieces than were asked for.
struct CartShortage: Hashable, Sendable {
    enum Kind: Sendable {
        case soldOut, notEnough

        init?(code: String) {
            switch code {
            case "MERCHANDISE_OUT_OF_STOCK": self = .soldOut
            case "MERCHANDISE_NOT_ENOUGH_STOCK": self = .notEnough
            default: return nil
            }
        }
    }

    let lineID: String?
    let kind: Kind
}

struct CartLineDraft: Hashable, Sendable {
    let variantID: String
    var quantity = 1
    var attributes: [CartAttribute] = []
}
