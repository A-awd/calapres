import Foundation

/// An amount in the store's currency, kept as a decimal so prices never drift.
struct Money: Hashable, Codable, Sendable {
    let amount: Decimal
    let currencyCode: String

    init(amount: Decimal, currencyCode: String = "SAR") {
        self.amount = amount
        self.currencyCode = currencyCode
    }

    /// Matches the storefront: `1,307.50 ر.س`, and no decimals on whole prices.
    var formatted: String {
        var value = amount
        var rounded = Decimal()
        NSDecimalRound(&rounded, &value, 2, .plain)
        var whole = Decimal()
        NSDecimalRound(&whole, &value, 0, .down)
        let digits = rounded == whole ? 0 : 2
        let number = rounded.formatted(
            .number.locale(Locale(identifier: "en_US")).grouping(.automatic).precision(.fractionLength(digits))
        )
        return "\(number) \(symbol)"
    }

    private var symbol: String { currencyCode == "SAR" ? "ر.س" : currencyCode }

    static func + (lhs: Money, rhs: Money) -> Money {
        Money(amount: lhs.amount + rhs.amount, currencyCode: lhs.currencyCode)
    }
}
