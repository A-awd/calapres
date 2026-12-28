import XCTest

/// Walks through the shop like a customer, on the live catalog, and keeps a picture of each screen.
/// It stops before checkout, so no order or checkout is ever started.
@MainActor
final class ShoppingTests: XCTestCase {
    /// A shared test machine can take a minute to answer a single question about the screen.
    private let patience: TimeInterval = 120

    func testEngraveAndFillTheCart() throws {
        for trial in ["none", "again", "window"] {
            let app = XCUIApplication()
            app.launchArguments = ["-clock", trial]
            app.launch()
            XCTAssertTrue(app.buttons["tab-cart"].waitForExistence(timeout: patience))
            sleep(6)
            keep("00-clock-\(trial)")
        }
        let app = launch()
        let order = app.buttons["burner-beige"]
        XCTAssertTrue(order.waitForExistence(timeout: patience))
        sleep(5)
        keep("01-home")
        order.tap()
        let name = app.textFields["field-text"], add = app.buttons["add-to-cart"]
        XCTAssertTrue(name.waitForExistence(timeout: patience))
        sleep(2)
        keep("02-burner")
        add.tap()
        XCTAssertTrue(any("problem", in: app).waitForExistence(timeout: patience), "A name must be required")
        sleep(2)
        keep("03-name-missing")
        name.typeText("نورة")
        // A slow test machine shows the typed name late, and this button only comes with it.
        XCTAssertTrue(app.buttons["letters"].waitForExistence(timeout: patience), "The typed name did not arrive")
        sleep(1)
        keep("04-typing")
        app.buttons["letters"].tap()
        XCTAssertTrue(app.buttons["letters-done"].waitForExistence(timeout: patience))
        sleep(2)
        keep("05-letters")
        app.buttons["letters-done"].tap()
        sleep(2)
        add.tap()
        XCTAssertTrue(any("problem", in: app).waitForExistence(timeout: patience), "Consent must be required")
        sleep(2)
        keep("06-consent-missing")
        any("consent", in: app).tap()
        add.tap()
        let open = app.buttons["open-cart"]
        XCTAssertTrue(open.waitForExistence(timeout: patience), "The burner was not added")
        sleep(1)
        keep("07-added")
        app.buttons["back"].firstMatch.tap()

        XCTAssertTrue(app.buttons["tab-shop"].waitForExistence(timeout: patience))
        app.buttons["tab-shop"].tap()
        let perfume = app.buttons["product-chanel-coromandel"]
        XCTAssertTrue(perfume.waitForExistence(timeout: patience))
        sleep(4)
        keep("08-shop")
        app.buttons["filter"].tap()
        XCTAssertTrue(app.buttons["show-results"].waitForExistence(timeout: patience))
        sleep(1)
        keep("09-filter")
        app.buttons["show-results"].tap()
        sleep(1)
        perfume.tap()
        XCTAssertTrue(add.waitForExistence(timeout: patience))
        sleep(3)
        keep("10-perfume")
        app.buttons["save"].tap()
        add.tap()
        XCTAssertTrue(open.waitForExistence(timeout: patience))
        open.tap()
        XCTAssertTrue(any("engraved-text", in: app).waitForExistence(timeout: patience))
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
        let search = app.buttons["search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: patience))
        XCTAssertTrue(app.buttons["all-perfumes"].waitForExistence(timeout: patience))
        search.tap()
        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: patience))
        sleep(1)
        keep("13-search")
        field.typeText("ورد 100")
        sleep(1)
        keep("13-typing-with-numbers")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
        let rose = app.buttons["product-caron-rose-ebene"].firstMatch
        XCTAssertTrue(rose.waitForExistence(timeout: patience))
        sleep(3)
        keep("14-search-results")
        rose.tap()
        XCTAssertTrue(app.buttons["save"].waitForExistence(timeout: patience))
        app.buttons["save"].tap()
        sleep(2)
        app.buttons["back"].firstMatch.tap()
        XCTAssertTrue(app.buttons["إلغاء"].waitForExistence(timeout: patience))
        app.buttons["إلغاء"].tap()
        app.buttons["tab-favorites"].tap()
        XCTAssertTrue(rose.waitForExistence(timeout: patience), "The saved perfume is missing")
        sleep(3)
        keep("15-favorites")
        app.buttons["tab-more"].tap()
        sleep(1)
        keep("16-more")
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
