import Observation
import SwiftUI

/// The burner being personalised. It outlives its page, so leaving the page loses nothing that was written.
@MainActor @Observable
final class BurnerOrder {
    enum Sheet: String, Identifiable {
        case card, letters
        var id: String { rawValue }
    }

    var colour = BurnerColour.beige
    var engraving = BurnerOrder.blankEngraving
    var card = GiftCard()
    var sheet: Sheet?
    /// The burner that was on the page has just gone into the cart.
    var isAdded = false

    var isBlank: Bool { engraving == Self.blankEngraving && !card.isOn }

    func finish() {
        engraving = Self.blankEngraving
        card = GiftCard()
        isAdded = true
    }

    private static var blankEngraving: Engraving {
        var engraving = Engraving()
        engraving.method = .text
        return engraving
    }
}
