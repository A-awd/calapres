import Foundation

struct CartAttribute: Hashable, Codable, Sendable {
    let key: String
    let value: String
}

/// How a burner is engraved. Attribute names and wording are the storefront's,
/// because the workshop reads them on the order.
struct Engraving: Equatable, Sendable {
    enum Method: String, CaseIterable, Identifiable, Sendable {
        case none, upload, text, phrase

        var id: String { rawValue }

        var title: String {
            switch self {
            case .none: "بدون"
            case .upload: "صورة"
            case .text: "نص"
            case .phrase: "عبارة"
            }
        }

        var consent: String {
            switch self {
            case .none: ""
            case .upload: "أؤكد أن الصورة التي أرفقتها هي المرجع المطلوب لحفر طلبي، وأن لي حق استخدامها."
            case .text: "أؤكد صحة النص والوصف اللذين أدخلتهما، وأفهم أن كالابريز تختار التكوين الفني المناسب للحفر."
            case .phrase: "أؤكد أن العبارة التي اخترتها هي المطلوبة للحفر كما هي."
            }
        }
    }

    struct Phrase: Hashable, Identifiable, Sendable {
        let text: String
        let occasion: String
        var id: String { text }
    }

    struct Design: Equatable, Sendable {
        let fileName: String
        let mimeType: String
        let data: Data
    }

    enum Problem: Error, Equatable {
        case missingDesign, missingText, missingPhrase, missingConsent

        var message: String {
            switch self {
            case .missingDesign: "أرفق صورة التصميم أولًا."
            case .missingText: "اكتب النص المطلوب حفره."
            case .missingPhrase: "اختر عبارة للحفر."
            case .missingConsent: "يجب الموافقة على الشرط."
            }
        }
    }

    static let maxTextLength = 40
    static let maxDescriptionLength = 300
    static let maxDesignBytes = 5 * 1024 * 1024

    struct PhraseGroup: Identifiable, Sendable {
        let occasion: String
        let phrases: [Phrase]
        var id: String { occasion }

        init(_ occasion: String, _ texts: [String]) {
            self.occasion = occasion
            phrases = texts.map { Phrase(text: $0, occasion: occasion) }
        }
    }

    static let phraseGroups = [
        PhraseGroup("تهاني", ["مبروك المولود", "عمره مقبولة", "الحمدلله على السلامة", "ألف مبروك", "منزل مبارك"]),
        PhraseGroup("أعياد", ["عيدكم مبارك", "كل عام وأنتم بخير", "عاد عيدكم"]),
        PhraseGroup("ترحيب", ["حياكم الله", "أسفرت وأنورت"]),
    ]

    /// Going back to «بدون» clears everything, and any edit withdraws the confirmation.
    var method: Method = .none {
        didSet {
            guard method != oldValue else { return }
            isConfirmed = false
            if method == .none { (text, shape, phrase, design) = ("", "", nil, nil) }
        }
    }
    var text = "" { didSet { if text.count > Self.maxTextLength { text = String(text.prefix(Self.maxTextLength)) }; if text != oldValue { isConfirmed = false } } }
    var shape = "" { didSet { if shape.count > Self.maxDescriptionLength { shape = String(shape.prefix(Self.maxDescriptionLength)) }; if shape != oldValue { isConfirmed = false } } }
    var phrase: Phrase? { didSet { if phrase != oldValue { isConfirmed = false } } }
    var design: Design? { didSet { if design != oldValue { isConfirmed = false } } }
    var isConfirmed = false

    var isActive: Bool { method != .none }

    var problem: Problem? {
        switch method {
        case .none: return nil
        case .upload where design == nil: return .missingDesign
        case .text where text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty: return .missingText
        case .phrase where phrase == nil: return .missingPhrase
        default: return isConfirmed ? nil : .missingConsent
        }
    }

    /// What the order stores. `designURL` is the address the store gave the uploaded picture.
    func attributes(designURL: URL? = nil) -> [CartAttribute] {
        var result: [CartAttribute] = []
        func add(_ key: String, _ value: String?) {
            guard let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            result.append(CartAttribute(key: key, value: value))
        }
        switch method {
        case .none:
            return []
        case .upload:
            add("طريقة التخصيص", "تصميم مرفق")
            add("تصميم الحفر", designURL?.absoluteString)
            add("اسم ملف التصميم", design?.fileName)
        case .text:
            add("طريقة التخصيص", "نص مكتوب")
            add("نص الحفر", text)
            add("الشكل المطلوب", shape)
            add("_مراجعة قبل الحفر", reviewReasons)
        case .phrase:
            add("طريقة التخصيص", "عبارة مناسبة")
            add("المناسبة", phrase?.occasion)
            add("نص الحفر", phrase?.text)
        }
        add("الإقرار", method.consent)
        return result
    }

    /// Unusual characters are never refused; they only mark the order for a check before engraving.
    private var reviewReasons: String {
        var reasons: [String] = []
        let ordinary = #"^[\u0621-\u064A\u0660-\u0669\u06F0-\u06F9A-Za-z0-9\s.,\-/&'"():،؛؟!]*$"#
        if text.range(of: ordinary, options: .regularExpression) == nil { reasons.append("رموز أو حروف خاصة") }
        if !shape.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { reasons.append("يوجد شرح") }
        return reasons.isEmpty ? "" : "تحقق قبل الحفر: " + reasons.joined(separator: "، ")
    }
}

/// The printed greeting card that can go with a burner. It is its own product in the store.
struct GiftCard: Equatable, Sendable {
    static let variantID = "gid://shopify/ProductVariant/50447624896768"
    static let price = Money(amount: 19)
    static let maxNameLength = 40
    static let maxMessageLength = 150
    static let maxLines = 5

    var isOn = false { didSet { if !isOn { (to, message, from) = ("", "", "") } } }
    var to = "" { didSet { if to.count > Self.maxNameLength { to = String(to.prefix(Self.maxNameLength)) } } }
    var from = "" { didSet { if from.count > Self.maxNameLength { from = String(from.prefix(Self.maxNameLength)) } } }
    var message = "" { didSet { if message != Self.fitted(message) { message = Self.fitted(message) } } }

    var problem: String? {
        isOn && message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "اكتب رسالة الكرت." : nil
    }

    func attributes(for burner: Product) -> [CartAttribute] {
        var result: [CartAttribute] = []
        if !to.trimmingCharacters(in: .whitespaces).isEmpty { result.append(.init(key: "إلى", value: to)) }
        result.append(.init(key: "رسالتك", value: message))
        if !from.trimmingCharacters(in: .whitespaces).isEmpty { result.append(.init(key: "من", value: from)) }
        if let colour = burner.burnerColour { result.append(.init(key: "_لون الكرت", value: colour.cardColour)) }
        result.append(.init(key: "_مع المبخرة", value: burner.title))
        return result
    }

    /// At most five lines, so the message always fits the printed area.
    static func fitted(_ message: String) -> String {
        var lines = message.components(separatedBy: "\n")
        if lines.count > maxLines {
            lines = Array(lines.prefix(maxLines - 1)) + [lines.dropFirst(maxLines - 1).joined(separator: " ")]
        }
        return String(lines.joined(separator: "\n").prefix(maxMessageLength))
    }
}
