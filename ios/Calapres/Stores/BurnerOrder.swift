import Observation
import SwiftUI

/// The burner being personalised. It outlives its sheet, so closing the sheet loses nothing that was written.
@MainActor @Observable
final class BurnerOrder {
    enum Step: Hashable { case card, review }

    var colour = BurnerColour.beige
    var engraving = BurnerOrder.blankEngraving
    var card = GiftCard()

    var isOpen = false
    var path: [Step] = []
    /// What was engraved on the burner that just went into the cart; empty when it had no words.
    var added: String?

    /// Where the sheet's upper edge is now. The photograph behind follows it, and so follows the finger.
    var sheetTop = CGFloat.infinity

    func open(_ colour: BurnerColour? = nil) {
        if let colour { self.colour = colour }
        added = nil
        path = []
        isOpen = true
    }

    func close() { isOpen = false }

    func finish() {
        added = engraving.phrase?.text ?? engraving.text
        engraving = Self.blankEngraving
        card = GiftCard()
        isOpen = false
    }

    private static var blankEngraving: Engraving {
        var engraving = Engraving()
        engraving.method = .text
        return engraving
    }
}
