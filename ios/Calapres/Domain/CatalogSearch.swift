import Foundation

enum PerfumeSort: String, CaseIterable, Identifiable, Sendable {
    case featured, priceAscending, priceDescending

    var id: String { rawValue }

    var title: String {
        switch self {
        case .featured: "ترتيب المجموعة"
        case .priceAscending: "السعر من الأقل"
        case .priceDescending: "السعر من الأعلى"
        }
    }
}

struct PerfumeFilter: Equatable, Hashable, Sendable {
    var family: ScentFamily?
    var house: String?
    var sort: PerfumeSort = .featured

    var isDefault: Bool { self == PerfumeFilter() }

    func apply(to products: [Product]) -> [Product] {
        let kept = products.filter { product in
            (family.map { product.families.contains($0) } ?? true) && (house.map { product.vendor == $0 } ?? true)
        }
        let price = { (product: Product) in product.lowestPrice?.amount ?? 0 }
        return switch sort {
        case .featured: kept
        case .priceAscending: kept.sorted { price($0) < price($1) }
        case .priceDescending: kept.sorted { price($0) > price($1) }
        }
    }
}

enum CatalogSearch {
    static func results(for query: String, in products: [Product]) -> [Product] {
        let words = normalized(query).split(separator: " ")
        guard !words.isEmpty else { return [] }
        return products.filter { product in
            let notes = product.details.notes.map(\.value).joined(separator: " ")
            let text = normalized("\(product.title) \(product.vendor) \(notes)")
            return words.allSatisfy { text.contains($0) }
        }
    }

    /// Lets «ايف» find «إيف» and «ورده» find «وردة».
    static func normalized(_ text: String) -> String {
        var result = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en"))
        for (from, to) in [("أ", "ا"), ("إ", "ا"), ("آ", "ا"), ("ٱ", "ا"), ("ى", "ي"), ("ة", "ه"), ("ـ", "")] {
            result = result.replacingOccurrences(of: from, with: to)
        }
        return result
    }
}
