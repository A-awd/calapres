import XCTest

/// Walks through the shop like a customer, on the live catalog, and keeps a picture of each screen.
/// It stops before checkout, so no order or checkout is ever started.
final class ShoppingTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        await MainActor.run {
            app = XCUIApplication()
            app.launch()
        }
    }

    @MainActor func testBrowseAndFillTheCart() throws {
        let burner = app.buttons["burner-beige"]
        XCTAssertTrue(burner.waitForExistence(timeout: 40), "The catalog did not load")
        sleep(5)
        keep("01-home")
        app.swipeUp(velocity: .slow)
        sleep(4)
        keep("02-home-collections")

        burner.tap()
        XCTAssertTrue(app.buttons["add-to-cart"].waitForExistence(timeout: 10))
        sleep(4)
        keep("03-burner")
        reveal(app.buttons["method-text"])
        app.buttons["method-text"].tap()
        let name = app.textFields["field-النص المطلوب حفره"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        reveal(name)
        name.tap()
        name.typeText("نورة")
        app.buttons["add-to-cart"].tap()
        XCTAssertTrue(app.staticTexts["يجب الموافقة على الشرط."].waitForExistence(timeout: 5), "Consent must be required")
        keep("04-engraving")
        reveal(app.buttons["consent"])
        app.buttons["consent"].tap()
        app.buttons["add-to-cart"].tap()
        XCTAssertTrue(app.buttons["open-cart"].waitForExistence(timeout: 30), "The burner was not added")

        app.tabBars.buttons["التسوق"].tap()
        app.buttons["shop-perfumes"].tap()
        let perfume = app.buttons["product-chanel-coromandel"]
        XCTAssertTrue(perfume.waitForExistence(timeout: 10))
        sleep(4)
        keep("05-perfumes")
        perfume.tap()
        XCTAssertTrue(app.buttons["add-to-cart"].waitForExistence(timeout: 10))
        sleep(4)
        keep("06-perfume")
        app.buttons["add-to-cart"].tap()
        XCTAssertTrue(app.buttons["open-cart"].waitForExistence(timeout: 30))
        app.buttons["open-cart"].tap()
        XCTAssertTrue(app.staticTexts["cart-total"].waitForExistence(timeout: 10))
        sleep(3)
        keep("07-cart")

        while app.buttons["remove-line"].firstMatch.exists {
            let before = app.buttons.matching(identifier: "remove-line").count
            app.buttons["remove-line"].firstMatch.tap()
            let fewer = NSPredicate { _, _ in self.app.buttons.matching(identifier: "remove-line").count < before }
            wait(for: [expectation(for: fewer, evaluatedWith: nil)], timeout: 20)
        }
        XCTAssertTrue(app.staticTexts["سلّتك فارغة"].waitForExistence(timeout: 10))
    }

    @MainActor func testSearchAndOtherTabs() throws {
        XCTAssertTrue(app.buttons["burner-beige"].waitForExistence(timeout: 40))
        app.buttons["search"].tap()
        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("ورد")
        XCTAssertTrue(app.buttons["product-caron-rose-ebene"].waitForExistence(timeout: 5))
        sleep(3)
        keep("08-search")
        app.buttons["product-caron-rose-ebene"].tap()
        XCTAssertTrue(app.buttons["add-to-cart"].waitForExistence(timeout: 10))
        app.tabBars.buttons["المزيد"].tap()
        sleep(1)
        keep("09-more")
        app.tabBars.buttons["المفضلة"].tap()
        XCTAssertTrue(app.staticTexts["لا توجد منتجات محفوظة"].waitForExistence(timeout: 5))
        app.tabBars.buttons["التسوق"].tap()
        sleep(1)
        keep("10-shop")
    }

    /// Scrolls until the control sits clear of the buy bar.
    @MainActor private func reveal(_ element: XCUIElement) {
        let bar = app.buttons["add-to-cart"].frame.minY
        for _ in 0..<8 where !(element.exists && element.frame.maxY < bar - 12 && element.frame.minY > 110) {
            let isAbove = element.exists && element.frame.minY <= 110
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: isAbove ? 0.35 : 0.6))
            start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: isAbove ? 0.6 : 0.35)))
        }
    }

    @MainActor private func keep(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
