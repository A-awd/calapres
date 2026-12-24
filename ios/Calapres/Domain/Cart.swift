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
    let total: Money

    /// The store hides attributes that start with an underscore from customers.
    var visibleAttributes: [CartAttribute] {
        attributes.filter { !$0.key.hasPrefix("_") && $0.key != "الإقرار" }
    }

    var displayVariant: String? { variantTitle == "Default Title" ? nil : variantTitle }
}

struct Cart: Identifiable, Hashable, Sendable {
    let id: String
    let checkoutURL: URL
    let totalQuantity: Int
    let subtotal: Money
    var lines: [CartLine]
}

struct CartLineDraft: Hashable, Sendable {
    let variantID: String
    var quantity = 1
    var attributes: [CartAttribute] = []
}
