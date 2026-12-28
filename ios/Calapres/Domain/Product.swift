import Foundation

struct ProductVariant: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let title: String
    let sku: String
    let price: Money
    let compareAtPrice: Money?
    let isAvailable: Bool
    /// Sold now and bought from its source after the order (decision 0058). Unknown in catalogues kept by older versions.
    var isSourcedAfterOrder: Bool?
}

enum ProductKind: String, Codable, Sendable {
    case burner, perfume, hair, other

    init(productType: String) {
        switch productType {
        case "مباخر": self = .burner
        case "عطور": self = .perfume
        case "عطور الشعر": self = .hair
        default: self = .other
        }
    }

    var isFragrance: Bool { self == .perfume || self == .hair }
}

struct Product: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let handle: String
    let title: String
    let vendor: String
    let kind: ProductKind
    let descriptionHTML: String
    let imageURLs: [URL]
    let variants: [ProductVariant]

    /// «شانيل كورومانديل — Coromandel»: the store keeps both names in one title.
    private var titleParts: [String] {
        title.components(separatedBy: "—").map { $0.trimmingCharacters(in: .whitespaces) }
    }

    var arabicTitle: String { titleParts.first ?? title }

    /// The perfume's own name in Latin letters, when the title has one.
    var latinTitle: String? {
        guard kind.isFragrance, titleParts.count > 1 else { return nil }
        return titleParts.last
    }

    /// The Arabic name without the house, as the product cards show it.
    var editionTitle: String {
        guard let house = Self.arabicHouses[vendor], arabicTitle.hasPrefix(house + " ") else { return arabicTitle }
        return String(arabicTitle.dropFirst(house.count + 1))
    }

    /// The colour of a burner («الرمادي»).
    var colourName: String { kind == .burner ? (titleParts.last ?? title) : arabicTitle }

    var burnerColour: BurnerColour? { kind == .burner ? BurnerColour(name: colourName) : nil }

    var isAvailable: Bool { variants.contains(where: \.isAvailable) }

    var lowestPrice: Money? {
        let sellable = variants.filter(\.isAvailable)
        return (sellable.isEmpty ? variants : sellable).map(\.price).min { $0.amount < $1.amount }
    }

    var plainVariant: ProductVariant? { variants.first { !$0.sku.hasSuffix("-DESIGN") } ?? variants.first }
    var engravedVariant: ProductVariant? { variants.first { $0.sku.hasSuffix("-DESIGN") } }

    var details: ProductDescription { ProductDescription(html: descriptionHTML) }

    var families: Set<ScentFamily> { ScentFamily.families(for: details.note(named: "الطابع العطري") ?? "") }

    /// What a card or list row shows first: the studio picture where the store uses one.
    var primaryImageURL: URL? { StudioMedia.photo(for: self) ?? imageURLs.first }

    /// «شانيل» for «Chanel».
    var houseTitle: String { Self.arabicHouses[vendor] ?? vendor }

    private static let arabicHouses = [
        "Chanel": "شانيل", "Dior": "ديور", "Atelier des Ors": "أتيليه دي أور",
        "Parfums de Marly": "بارفان دو مارلي", "Yves Saint Laurent": "إيف سان لوران",
        "Penhaligon's": "بنهاليغونز", "Caron": "كارون",
    ]
}

enum BurnerColour: String, CaseIterable, Identifiable, Sendable {
    case gray, beige, white

    var id: String { rawValue }

    init?(name: String) {
        switch name {
        case "الرمادي": self = .gray
        case "البيج": self = .beige
        case "الأبيض": self = .white
        default: return nil
        }
    }

    /// «بيج», as the colour is named beside a swatch.
    var title: String {
        switch self {
        case .gray: "رمادي"
        case .beige: "بيج"
        case .white: "أبيض"
        }
    }

    /// The printed card that the store pairs with each burner.
    var cardColour: String {
        switch self {
        case .gray: "حجري دافئ"
        case .beige: "رملي دافئ"
        case .white: "عاجي لؤلؤي"
        }
    }
}

enum ScentFamily: String, CaseIterable, Identifiable, Sendable {
    case floral, woody, amber, fresh

    var id: String { rawValue }

    var title: String {
        switch self {
        case .floral: "زهرية"
        case .woody: "خشبية"
        case .amber: "عنبرية ودافئة"
        case .fresh: "منعشة"
        }
    }

    /// Same mapping as the storefront's perfume cards.
    static func families(for character: String) -> Set<ScentFamily> {
        switch character {
        case "زهور بيضاء", "زهري بودري", "ورد وقهوة": [.floral]
        case "شيبر زهري", "زهري مسكي", "زهري فاكهي": [.floral, .fresh]
        case "خشبي عنبري", "جلدي دخاني": [.woody, .amber]
        case "خشبي متبّل", "خشبي فاكهي": [.woody]
        case "ورد خشبي": [.floral, .woody]
        case "جلدي عنبري", "فاكهي متبّل", "فانيليا متبّلة": [.amber]
        default: []
        }
    }
}

/// The store description split into its opening text and labelled notes.
struct ProductDescription: Hashable, Sendable {
    struct Note: Hashable, Sendable {
        let label: String
        let value: String
    }

    let paragraphs: [String]
    let notes: [Note]

    init(html: String) {
        var notes: [Note] = []
        var paragraphs: [String] = []
        for item in Self.blocks("li", in: html) {
            if let note = Self.note(from: item) { notes.append(note) }
        }
        for paragraph in Self.blocks("p", in: html) {
            // The Latin name line repeats the title.
            if paragraph.attributes.contains("ltr") { continue }
            if let note = Self.note(from: paragraph) {
                notes.append(note)
            } else {
                let text = Self.plainText(paragraph.body)
                if !text.isEmpty { paragraphs.append(text) }
            }
        }
        self.notes = notes
        self.paragraphs = paragraphs
    }

    func note(named label: String) -> String? { notes.first { $0.label == label }?.value }

    private static func blocks(_ tag: String, in html: String) -> [(attributes: String, body: String)] {
        guard let regex = try? NSRegularExpression(pattern: "<\(tag)\\b([^>]*)>(.*?)</\(tag)>",
                                                   options: [.dotMatchesLineSeparators, .caseInsensitive]) else { return [] }
        let source = html as NSString
        return regex.matches(in: html, range: NSRange(location: 0, length: source.length)).map {
            (source.substring(with: $0.range(at: 1)), source.substring(with: $0.range(at: 2)))
        }
    }

    /// `<strong>label</strong> — value`, or `<strong>label:</strong> value`.
    private static func note(from block: (attributes: String, body: String)) -> Note? {
        let trimmed = block.body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.lowercased().hasPrefix("<strong>"), let end = trimmed.range(of: "</strong>", options: .caseInsensitive) else { return nil }
        let separators = CharacterSet(charactersIn: ":—–-").union(.whitespacesAndNewlines)
        let label = plainText(String(trimmed[..<end.lowerBound])).trimmingCharacters(in: separators)
        let value = plainText(String(trimmed[end.upperBound...])).trimmingCharacters(in: separators)
        guard !label.isEmpty, !value.isEmpty else { return nil }
        return Note(label: label, value: value)
    }

    static func plainText(_ html: String) -> String {
        var text = html.replacingOccurrences(of: "<br\\s*/?>", with: "\n", options: [.regularExpression, .caseInsensitive])
        text = text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        for (entity, character) in [("&nbsp;", " "), ("&quot;", "\""), ("&#39;", "'"), ("&lt;", "<"), ("&gt;", ">"), ("&amp;", "&")] {
            text = text.replacingOccurrences(of: entity, with: character)
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
