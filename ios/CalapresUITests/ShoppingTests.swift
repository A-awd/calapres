import XCTest

/// Walks through the shop like a customer, on the live catalog, and keeps a picture of each screen.
/// It stops before checkout, so no order or checkout is ever started.
@MainActor
final class ShoppingTests: XCTestCase {
    /// A shared test machine can take a minute to answer a single question about the screen.
    private let patience: TimeInterval = 120

    func testBrowseAndFillTheCart() throws {
        let app = launch()
        let burner = app.buttons["burner-beige"]
        XCTAssertTrue(burner.waitForExistence(timeout: patience), "The catalog did not load")
        sleep(5)
        keep("01-home")
        app.swipeUp(velocity: .slow)
        sleep(4)
        keep("02-home-collections")

        reveal(burner, in: app)
        burner.tap()
        XCTAssertTrue(app.buttons["add-to-cart"].waitForExistence(timeout: patience))
        sleep(4)
        keep("03-burner")
        reveal(app.buttons["method-text"], in: app)
        app.buttons["method-text"].tap()
        let name = app.textFields["field-النص المطلوب حفره"]
        XCTAssertTrue(name.waitForExistence(timeout: patience))
        reveal(name, in: app)
        name.tap()
        name.typeText("نورة")
        app.buttons["add-to-cart"].tap()
        XCTAssertTrue(any("problem", in: app).waitForExistence(timeout: patience), "Consent must be required")
        sleep(1)
        keep("04-engraving")
        reveal(any("consent", in: app), in: app)
        any("consent", in: app).tap()
        app.buttons["add-to-cart"].tap()
        XCTAssertTrue(app.buttons["open-cart"].waitForExistence(timeout: patience), "The burner was not added")

        app.tabBars.buttons["التسوق"].tap()
        app.buttons["shop-perfumes"].tap()
        let perfume = app.buttons["product-chanel-coromandel"]
        XCTAssertTrue(perfume.waitForExistence(timeout: patience))
        sleep(4)
        keep("05-perfumes")
        perfume.tap()
        XCTAssertTrue(app.buttons["add-to-cart"].waitForExistence(timeout: patience))
        sleep(4)
        keep("06-perfume")
        app.buttons["add-to-cart"].tap()
        XCTAssertTrue(app.buttons["open-cart"].waitForExistence(timeout: patience))
        app.buttons["open-cart"].tap()
        XCTAssertTrue(any("cart-total", in: app).waitForExistence(timeout: patience))
        sleep(3)
        keep("07-cart")
        XCTAssertTrue(app.staticTexts["نص الحفر: نورة"].exists, "The cart must read the engraved name after its title")

        let remove = app.buttons.matching(identifier: "remove-line")
        while remove.count > 0 {
            let before = remove.count
            remove.firstMatch.tap()
            for _ in 0..<60 where remove.count >= before { sleep(1) }
            XCTAssertLessThan(remove.count, before, "A line was not removed")
        }
        XCTAssertTrue(app.staticTexts["سلّتك فارغة"].waitForExistence(timeout: patience))
    }

    func testSearchAndOtherTabs() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["burner-beige"].waitForExistence(timeout: patience), "The catalog did not load")
        app.buttons["search"].tap()
        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: patience))
        field.tap()
        field.typeText("ورد")
        let rose = app.buttons["product-caron-rose-ebene"]
        XCTAssertTrue(rose.waitForExistence(timeout: patience))
        sleep(3)
        keep("08-search")
        rose.tap()
        XCTAssertTrue(app.buttons["add-to-cart"].waitForExistence(timeout: patience))
        app.tabBars.buttons["المزيد"].tap()
        sleep(1)
        keep("09-more")
        app.tabBars.buttons["المفضلة"].tap()
        XCTAssertTrue(app.staticTexts["لا توجد منتجات محفوظة"].waitForExistence(timeout: patience))
        app.tabBars.buttons["التسوق"].tap()
        sleep(1)
        keep("10-shop")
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

    /// Scrolls until the control sits clear of the header and the bottom bar.
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        let buy = app.buttons["add-to-cart"]
        let bottom = (buy.exists ? buy.frame.minY : app.tabBars.firstMatch.frame.minY) - 24
        for _ in 0..<10 {
            if element.exists, element.frame.minY > 110, element.frame.maxY < bottom { return }
            let isAbove = element.exists && element.frame.minY <= 110
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: isAbove ? 0.35 : 0.6))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: isAbove ? 0.6 : 0.35))
            from.press(forDuration: 0.05, thenDragTo: to)
        }
    }

    private func keep(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
