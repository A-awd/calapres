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
    var kind: ProductKind?
    var sort: PerfumeSort = .featured

    var isDefault: Bool { self == PerfumeFilter() }

    func apply(to products: [Product]) -> [Product] {
        let kept = products.filter { product in
            (kind.map { product.kind == $0 } ?? true) && (family.map { product.families.contains($0) } ?? true) && (house.map { product.vendor == $0 } ?? true)
        }
        let price = { (product: Product) in product.lowestPrice?.amount ?? 0 }
        return switch sort {
        case .featured: kept
        case .priceAscending: kept.sorted { price($0) < price($1) }
        case .priceDescending: kept.sorted { price($0) > price($1) }
        }
    }
}

/// A single thing you can smell in a perfume, as the store's «أبرز النفحات» line names it.
struct ScentNote: Hashable, Identifiable, Sendable {
    /// «القرفة»
    let title: String
    /// The picture's name in the asset catalogue.
    let picture: String
    var id: String { title }

    /// «قرفة», for «فيها قرفة».
    var bare: String { title.split(separator: " ").map { $0.hasPrefix("ال") ? String($0.dropFirst(2)) : String($0) }.joined(separator: " ") }

    static let all = [
        ScentNote(title: "القرفة", picture: "NoteCinnamon"), ScentNote(title: "الفانيليا", picture: "NoteVanilla"),
        ScentNote(title: "الورد", picture: "NoteRose"), ScentNote(title: "الهيل", picture: "NoteCardamom"),
        ScentNote(title: "البنفسج", picture: "NoteViolet"), ScentNote(title: "الفلفل الوردي", picture: "NotePepper"),
        ScentNote(title: "البرقوق", picture: "NotePlum"), ScentNote(title: "التمر", picture: "NoteDate"),
        ScentNote(title: "طحلب البلوط", picture: "NoteOakmoss"),
    ]

    /// Whole words only: «الورد» is not in «الفلفل الوردي».
    func isIn(_ product: Product) -> Bool {
        let wanted = Self.words(title)
        let parts = (product.details.note(named: "أبرز النفحات") ?? "").split(whereSeparator: { "،,؛".contains($0) })
        return parts.contains { wanted.isSubset(of: Self.words(String($0))) }
    }

    private static func words(_ text: String) -> Set<String> {
        Set(CatalogSearch.normalized(text).split(whereSeparator: { !$0.isLetter }).map { $0.hasPrefix("ال") ? String($0.dropFirst(2)) : String($0) })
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
