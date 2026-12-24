import Foundation

/// Reads the words to be engraved letter by letter, so a slip shows before it is cut.
struct LetterReview: Equatable, Sendable {
    struct Letter: Hashable, Sendable {
        let character: Character
        let name: String
    }

    /// One letter that is easy to mistake, and the word it stands in.
    struct Watch: Hashable, Sendable {
        let letter: String
        let hint: String
        let word: String
    }

    let text: String

    init(_ text: String) { self.text = text.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// A short single word is taken apart letter by letter; longer text lists only the letters worth a look.
    var letters: [Letter]? {
        guard (2...7).contains(text.count), text.allSatisfy({ Self.names[$0] != nil }) else { return nil }
        return text.map { Letter(character: $0, name: Self.names[$0] ?? "") }
    }

    var watches: [Watch] {
        var result: [Watch] = []
        for word in text.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init) {
            if word.allSatisfy(\.isNumber) {
                result.append(Watch(letter: word, hint: "رقم كما كتبته", word: ""))
                continue
            }
            var seen = Set<Character>()
            for letter in word where seen.insert(letter).inserted {
                // «ه» and «ي» are only mistaken at the end of a word.
                if letter == "ه" || letter == "ي", word.last != letter { continue }
                if let hint = Self.hints[letter] { result.append(Watch(letter: String(letter), hint: hint, word: word)) }
            }
        }
        return result
    }

    /// The sentence under the letters.
    var summary: String {
        switch text.last {
        case "ة": "آخر حرف تاء مربوطة ة، وليس هاء ه."
        case "ه": "آخر حرف هاء ه، وليس تاء مربوطة ة."
        case "ى": "آخر حرف ألف مقصورة ى، بلا نقطتين."
        case "ي": "آخر حرف ياء ي، بنقطتين."
        default: "سيصل النص إلى المصمم كما تراه هنا."
        }
    }

    private static let hints: [Character: String] = [
        "ة": "تاء مربوطة، وليست هاء ه", "ه": "هاء، وليست تاء مربوطة ة", "أ": "ألف بهمزة فوقها", "إ": "ألف بهمزة تحتها",
        "آ": "ألف بمدّة", "ى": "ألف مقصورة بلا نقطتين", "ي": "ياء بنقطتين", "ؤ": "واو بهمزة", "ئ": "ياء بهمزة",
    ]

    private static let names: [Character: String] = [
        "ا": "ألف", "أ": "ألف بهمزة", "إ": "ألف بهمزة تحتها", "آ": "ألف بمدّة", "ب": "باء", "ت": "تاء", "ث": "ثاء", "ج": "جيم", "ح": "حاء",
        "خ": "خاء", "د": "دال", "ذ": "ذال", "ر": "راء", "ز": "زاي", "س": "سين", "ش": "شين", "ص": "صاد", "ض": "ضاد", "ط": "طاء", "ظ": "ظاء",
        "ع": "عين", "غ": "غين", "ف": "فاء", "ق": "قاف", "ك": "كاف", "ل": "لام", "م": "ميم", "ن": "نون", "ه": "هاء", "ة": "تاء مربوطة",
        "و": "واو", "ي": "ياء", "ى": "ألف مقصورة", "ء": "همزة", "ؤ": "واو بهمزة", "ئ": "ياء بهمزة",
    ]
}
