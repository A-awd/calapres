import XCTest

/// Walks through the shop like a customer, on the live catalog, and keeps a picture of each screen.
/// It stops before checkout, so no order or checkout is ever started.
@MainActor
final class ShoppingTests: XCTestCase {
    /// A shared test machine can take a minute to answer a single question about the screen.
    private let patience: TimeInterval = 120

    func testEngraveAndFillTheCart() throws {
        let app = launch()
        let touch = app.buttons["touch-name"]
        XCTAssertTrue(touch.waitForExistence(timeout: patience))
        sleep(5)
        keep("01-start")
        touch.tap()
        let name = app.textFields["field-text"]
        XCTAssertTrue(name.waitForExistence(timeout: patience))
        sleep(2)
        keep("02-sheet")
        app.buttons["review"].tap()
        XCTAssertTrue(any("problem", in: app).waitForExistence(timeout: patience), "A name must be required")
        sleep(1)
        keep("03-name-missing")
        name.tap()
        name.typeText("نورة")
        sleep(1)
        keep("04-typing")
        app.buttons["review"].tap()
        let add = app.buttons["add-to-cart"]
        XCTAssertTrue(add.waitForExistence(timeout: patience))
        sleep(2)
        keep("05-letters")
        add.tap()
        XCTAssertTrue(any("problem", in: app).waitForExistence(timeout: patience), "Consent must be required")
        sleep(1)
        keep("06-consent-missing")
        any("consent", in: app).tap()
        add.tap()
        let open = app.buttons["open-cart"]
        XCTAssertTrue(open.waitForExistence(timeout: patience), "The burner was not added")
        sleep(1)
        keep("07-added")

        app.tabBars.buttons["العطور"].tap()
        let all = app.buttons["all-perfumes"]
        XCTAssertTrue(all.waitForExistence(timeout: patience))
        sleep(3)
        keep("08-perfumes")
        all.tap()
        let perfume = app.buttons["product-chanel-coromandel"]
        XCTAssertTrue(perfume.waitForExistence(timeout: patience))
        app.buttons["filter"].tap()
        XCTAssertTrue(app.buttons["show-results"].waitForExistence(timeout: patience))
        sleep(1)
        keep("09-filter")
        app.buttons["show-results"].tap()
        sleep(1)
        perfume.tap()
        XCTAssertTrue(add.waitForExistence(timeout: patience))
        sleep(3)
        keep("10-bottle")
        app.buttons["save"].tap()
        add.tap()
        XCTAssertTrue(open.waitForExistence(timeout: patience))
        open.tap()
        XCTAssertTrue(any("cart-total", in: app).waitForExistence(timeout: patience))
        sleep(3)
        keep("11-cart")
        XCTAssertEqual(any("engraved-text", in: app).label, "نورة")

        let remove = app.buttons.matching(identifier: "remove-line")
        while remove.count > 0 {
            let before = remove.count
            remove.firstMatch.tap()
            for _ in 0..<60 where remove.count >= before { sleep(1) }
            XCTAssertLessThan(remove.count, before, "A line was not removed")
            if remove.count == 1 { keep("12-undo") }
            // Time for anything still talking to the store to bring the piece back.
            sleep(9)
            XCTAssertLessThan(remove.count, before, "A removed piece came back")
        }
        XCTAssertTrue(app.staticTexts["سلّتك فارغة"].waitForExistence(timeout: patience))
        keep("12-cart-empty-undo")
    }

    func testSearchAndOtherTabs() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["touch-name"].waitForExistence(timeout: patience))
        app.tabBars.buttons["العطور"].tap()
        XCTAssertTrue(app.buttons["all-perfumes"].waitForExistence(timeout: patience))
        app.buttons["search"].tap()
        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: patience))
        sleep(1)
        keep("13-search")
        field.typeText("ورد 100")
        sleep(1)
        keep("13-typing-with-numbers")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
        let rose = app.buttons["product-caron-rose-ebene"]
        XCTAssertTrue(rose.waitForExistence(timeout: patience))
        sleep(3)
        keep("14-search-results")
        rose.tap()
        XCTAssertTrue(app.buttons["add-to-cart"].waitForExistence(timeout: patience))
        sleep(2)
        app.buttons["close"].firstMatch.tap()
        app.buttons["إلغاء"].tap()
        app.tabBars.buttons["المزيد"].tap()
        let favorites = app.buttons["favorites"]
        XCTAssertTrue(favorites.waitForExistence(timeout: patience))
        sleep(1)
        keep("15-more")
        favorites.tap()
        XCTAssertTrue(app.navigationBars["المفضلة"].waitForExistence(timeout: patience))
        sleep(1)
        keep("16-favorites")
    }

    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launch()
        return app
    }

    private func any(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func keep(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
