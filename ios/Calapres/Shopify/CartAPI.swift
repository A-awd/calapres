import Foundation

extension StorefrontClient {
    /// The app shows no ads and follows nobody, so checkout is told not to run marketing or analytics pixels.
    /// Shopify carries this answer to checkout inside the checkout address.
    private static let context = "@inContext(country: SA, language: AR, visitorConsent: { analytics: false, preferences: true, marketing: false, saleOfData: false })"

    /// `nil` when the store no longer has the cart (it expired or became an order).
    func cart(id: String) async throws -> Cart? {
        struct Variables: Encodable { let id: String }
        struct Payload: Decodable { let cart: CartNode? }
        let operation = "query Cart($id: ID!) \(Self.context) { cart(id: $id) { ...CartFields } }"
        return try await send(operation + Self.cartFields, variables: Variables(id: id), as: Payload.self).cart?.cart
    }

    func createCart(lines: [CartLineDraft]) async throws -> Cart {
        struct Variables: Encodable { let lines: [LineInput] }
        return try await change(
            "cartCreate", arguments: "$lines: [CartLineInput!]!",
            call: "input: { lines: $lines, buyerIdentity: { countryCode: SA } }", variables: Variables(lines: lines.map(LineInput.init))
        )
    }

    func addLines(_ lines: [CartLineDraft], to cartID: String) async throws -> Cart {
        struct Variables: Encodable { let cartId: String; let lines: [LineInput] }
        return try await change(
            "cartLinesAdd", arguments: "$cartId: ID!, $lines: [CartLineInput!]!", call: "cartId: $cartId, lines: $lines",
            variables: Variables(cartId: cartID, lines: lines.map(LineInput.init))
        )
    }

    func setQuantity(_ quantity: Int, ofLine lineID: String, in cartID: String) async throws -> Cart {
        struct Line: Encodable { let id: String; let quantity: Int }
        struct Variables: Encodable { let cartId: String; let lines: [Line] }
        return try await change(
            "cartLinesUpdate", arguments: "$cartId: ID!, $lines: [CartLineUpdateInput!]!", call: "cartId: $cartId, lines: $lines",
            variables: Variables(cartId: cartID, lines: [Line(id: lineID, quantity: quantity)])
        )
    }

    func removeLine(_ lineID: String, from cartID: String) async throws -> Cart {
        struct Variables: Encodable { let cartId: String; let lineIds: [String] }
        return try await change(
            "cartLinesRemove", arguments: "$cartId: ID!, $lineIds: [ID!]!", call: "cartId: $cartId, lineIds: $lineIds",
            variables: Variables(cartId: cartID, lineIds: [lineID])
        )
    }

    private func change(_ name: String, arguments: String, call: String, variables: some Encodable & Sendable) async throws -> Cart {
        let operation = """
        mutation Change(\(arguments)) \(Self.context) {
          change: \(name)(\(call)) { cart { ...CartFields } userErrors { message } warnings { code target } }
        }
        """
        let change = try await send(operation + Self.cartFields, variables: variables, as: ChangeData.self).change
        if let message = change?.userErrors.first?.message { throw StorefrontError.rejected(message) }
        guard var cart = change?.cart?.cart else { throw StorefrontError.unavailable }
        cart.shortages = (change?.warnings ?? []).compactMap(\.shortage)
        return cart
    }

    private struct ChangeData: Decodable {
        struct Change: Decodable {
            struct UserError: Decodable { let message: String }
            /// Shopify answers a sold-out piece with a warning and no error, so both are read.
            struct Warning: Decodable {
                let code: String
                let target: String?

                var shortage: CartShortage? { CartShortage.Kind(code: code).map { CartShortage(lineID: target, kind: $0) } }
            }

            let cart: CartNode?
            let userErrors: [UserError]
            let warnings: [Warning]?
        }

        let change: Change?
    }

    private struct LineInput: Encodable, Sendable {
        let merchandiseId: String
        let quantity: Int
        let attributes: [CartAttribute]

        init(_ draft: CartLineDraft) {
            merchandiseId = draft.variantID
            quantity = draft.quantity
            attributes = draft.attributes
        }
    }

    private static let cartFields = """

    fragment CartFields on Cart {
      id checkoutUrl totalQuantity
      cost { totalAmount { amount currencyCode } }
      lines(first: 50) {
        nodes {
          id quantity
          attributes { key value }
          cost { subtotalAmount { amount currencyCode } }
          merchandise { ... on ProductVariant { id title availableForSale image { url } product { handle title } } }
        }
      }
    }
    """
}

private struct CartNode: Decodable {
    struct Cost: Decodable { let totalAmount: MoneyNode }
    struct Line: Decodable {
        struct Cost: Decodable { let subtotalAmount: MoneyNode }
        struct Attribute: Decodable { let key: String; let value: String? }
        struct Merchandise: Decodable {
            struct Image: Decodable { let url: URL }
            struct Product: Decodable { let handle: String; let title: String }
            let id: String
            let title: String
            let availableForSale: Bool
            let image: Image?
            let product: Product
        }

        let id: String
        let quantity: Int
        let attributes: [Attribute]
        let cost: Cost
        let merchandise: Merchandise
    }

    let id: String
    let checkoutUrl: URL
    let totalQuantity: Int
    let cost: Cost
    let lines: Nodes<Line>

    var cart: Cart {
        Cart(
            id: id, checkoutURL: checkoutUrl, totalQuantity: totalQuantity, total: cost.totalAmount.money,
            lines: lines.nodes.map { line in
                CartLine(
                    id: line.id, quantity: line.quantity,
                    attributes: line.attributes.compactMap { attribute in attribute.value.map { CartAttribute(key: attribute.key, value: $0) } },
                    variantID: line.merchandise.id, variantTitle: line.merchandise.title,
                    productTitle: line.merchandise.product.title, productHandle: line.merchandise.product.handle,
                    imageURL: line.merchandise.image?.url, isAvailable: line.merchandise.availableForSale, price: line.cost.subtotalAmount.money
                )
            }
        )
    }
}
