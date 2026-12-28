import Foundation

/// Everything the shop screens show, saved between launches so the app opens instantly.
struct Catalog: Codable, Equatable, Sendable {
    var products: [Product]
    /// Handles in the order the owner arranged each collection.
    var burnerHandles: [String]
    var perfumeHandles: [String]
    var hairHandles: [String]

    static let empty = Catalog(products: [], burnerHandles: [], perfumeHandles: [], hairHandles: [])

    var burners: [Product] { ordered(burnerHandles) { $0.kind == .burner } }
    var perfumes: [Product] { ordered(perfumeHandles) { $0.kind.isFragrance } }
    var hair: [Product] { ordered(hairHandles) { $0.kind == .hair } }

    func product(handle: String) -> Product? { products.first { $0.handle == handle } }

    private func ordered(_ handles: [String], fallback: (Product) -> Bool) -> [Product] {
        let listed = handles.compactMap(product(handle:))
        return listed.isEmpty ? products.filter(fallback) : listed
    }
}

extension StorefrontClient {
    func loadCatalog() async throws -> Catalog {
        async let order = send(Self.orderQuery, variables: NoVariables(), as: OrderData.self)
        var products: [Product] = []
        var cursor: String?
        repeat {
            let page = try await send(Self.productsQuery, variables: PageVariables(after: cursor), as: ProductsData.self).products
            products += page.nodes.map(\.product)
            cursor = page.pageInfo.hasNextPage ? page.pageInfo.endCursor : nil
        } while cursor != nil
        let collections = try await order
        return Catalog(
            products: products.filter { $0.kind != .other },
            burnerHandles: collections.burners?.handles ?? [],
            perfumeHandles: collections.perfumes?.handles ?? [],
            hairHandles: collections.hair?.handles ?? []
        )
    }

    private struct NoVariables: Encodable {}
    private struct PageVariables: Encodable { let after: String? }

    private struct OrderData: Decodable {
        struct Collection: Decodable {
            struct Node: Decodable { let handle: String }
            let products: Nodes<Node>
            var handles: [String] { products.nodes.map(\.handle) }
        }

        let burners: Collection?
        let perfumes: Collection?
        let hair: Collection?
    }

    private struct ProductsData: Decodable {
        struct Page: Decodable {
            struct Info: Decodable {
                let hasNextPage: Bool
                let endCursor: String?
            }

            let pageInfo: Info
            let nodes: [ProductNode]
        }

        let products: Page
    }

    private static let orderQuery = """
    query Order @inContext(country: SA, language: AR) {
      burners: collection(handle: "oud-bakhour") { products(first: 100) { nodes { handle } } }
      perfumes: collection(handle: "perfumes") { products(first: 100) { nodes { handle } } }
      hair: collection(handle: "hair-body-mists") { products(first: 100) { nodes { handle } } }
    }
    """

    private static let productsQuery = """
    query Catalog($after: String) @inContext(country: SA, language: AR) {
      products(first: 20, after: $after) {
        pageInfo { hasNextPage endCursor }
        nodes {
          id handle title vendor productType descriptionHtml
          images(first: 5) { nodes { url } }
          variants(first: 10) {
            nodes {
              id title sku availableForSale currentlyNotInStock
              price { amount currencyCode }
              compareAtPrice { amount currencyCode }
            }
          }
        }
      }
    }
    """
}

struct Nodes<Node: Decodable>: Decodable { let nodes: [Node] }

struct MoneyNode: Decodable {
    let amount: String
    let currencyCode: String
    var money: Money { Money(amount: Decimal(string: amount, locale: Locale(identifier: "en_US_POSIX")) ?? 0, currencyCode: currencyCode) }
}

struct ProductNode: Decodable {
    struct Image: Decodable { let url: URL }
    struct Variant: Decodable {
        let id: String
        let title: String
        let sku: String?
        let availableForSale: Bool
        let currentlyNotInStock: Bool?
        let price: MoneyNode
        let compareAtPrice: MoneyNode?
    }

    let id: String
    let handle: String
    let title: String
    let vendor: String
    let productType: String
    let descriptionHtml: String
    let images: Nodes<Image>
    let variants: Nodes<Variant>

    var product: Product {
        Product(
            id: id, handle: handle, title: title, vendor: vendor, kind: ProductKind(productType: productType),
            descriptionHTML: descriptionHtml, imageURLs: images.nodes.map(\.url),
            variants: variants.nodes.map {
                let price = $0.price.money
                let before = $0.compareAtPrice?.money
                return ProductVariant(
                    id: $0.id, title: $0.title, sku: $0.sku ?? "", price: price,
                    compareAtPrice: before.flatMap { $0.amount > price.amount ? $0 : nil }, isAvailable: $0.availableForSale,
                    isSourcedAfterOrder: $0.currentlyNotInStock
                )
            }
        )
    }
}
