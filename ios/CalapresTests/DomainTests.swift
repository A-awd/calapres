import Foundation
import Testing
import UIKit
@testable import Calapres

private func perfume(_ handle: String = "chanel-coromandel", title: String = "شانيل كورومانديل — Coromandel", vendor: String = "Chanel",
                     character: String = "خشبي عنبري", prices: [Decimal] = [1307.5, 2170]) -> Product {
    Product(
        id: handle, handle: handle, title: title, vendor: vendor, kind: .perfume,
        descriptionHTML: """
        <div dir="rtl">
        <p>في كورومانديل يبرز الباتشولي &amp; الجاوي.</p>
        <p dir="ltr"><strong>Chanel Coromandel</strong> · Eau de Parfum</p>
        <ul>
        <li>
        <strong>الطابع العطري</strong> — \(character)</li>
        <li>
        <strong>أبرز النفحات</strong> — الباتشولي، الجاوي، الفانيليا</li>
        </ul>
        </div>
        """,
        imageURLs: [],
        variants: prices.enumerated().map {
            ProductVariant(id: "\($0.offset)", title: "\($0.offset)", sku: "CAL-FR-\($0.offset)", price: Money(amount: $0.element), compareAtPrice: nil, isAvailable: true)
        }
    )
}

private let burner = Product(
    id: "b", handle: "b", title: "مبخرة كالابريز الفاخرة — البيج", vendor: "كالابريز", kind: .burner, descriptionHTML: "", imageURLs: [],
    variants: [
        ProductVariant(id: "plain", title: "بدون تخصيص", sku: "CAL-BKH-BGE", price: Money(amount: 380), compareAtPrice: Money(amount: 490), isAvailable: true),
        ProductVariant(id: "design", title: "مع تخصيص", sku: "CAL-BKH-BGE-DESIGN", price: Money(amount: 399), compareAtPrice: nil, isAvailable: true),
    ]
)

@Suite struct MoneyTests {
    @Test(arguments: [("380.0", "380 ر.س"), ("1307.5", "1,307.50 ر.س"), ("2170", "2,170 ر.س"), ("0.05", "0.05 ر.س")])
    func matchesTheStorefront(amount: String, expected: String) throws {
        #expect(Money(amount: try #require(Decimal(string: amount))).formatted == expected)
    }
}

@Suite struct ProductTests {
    @Test func splitsBothNames() {
        #expect(perfume().latinTitle == "Coromandel")
        #expect(perfume().arabicTitle == "شانيل كورومانديل")
        #expect(perfume().editionTitle == "كورومانديل")
        #expect(perfume().lowestPrice?.amount == 1307.5)
    }

    @Test func readsTheDescription() {
        let details = perfume().details
        #expect(details.paragraphs == ["في كورومانديل يبرز الباتشولي & الجاوي."])
        #expect(details.notes.map(\.label) == ["الطابع العطري", "أبرز النفحات"])
        #expect(perfume().families == [.woody, .amber])
    }

    @Test func knowsTheBurnerVariants() {
        #expect(burner.plainVariant?.id == "plain")
        #expect(burner.engravedVariant?.id == "design")
        #expect(burner.burnerColour == .beige)
    }
}

@Suite struct EngravingTests {
    @Test func needsTextThenConsent() {
        var engraving = Engraving()
        #expect(engraving.problem == nil)
        engraving.method = .text
        #expect(engraving.problem == .missingText)
        engraving.text = "نورة"
        #expect(engraving.problem == .missingConsent)
        engraving.isConfirmed = true
        #expect(engraving.problem == nil)
    }

    @Test func anyEditWithdrawsConsent() {
        var engraving = Engraving()
        engraving.method = .text
        engraving.text = "نورة"
        engraving.isConfirmed = true
        engraving.text = "نوره"
        #expect(!engraving.isConfirmed)
        engraving.isConfirmed = true
        engraving.shape = "بخط الثلث"
        #expect(!engraving.isConfirmed)
    }

    @Test func returningToNoneClearsEverything() {
        var engraving = Engraving()
        engraving.method = .text
        engraving.text = "نورة"
        engraving.method = .none
        #expect(engraving == Engraving())
        #expect(engraving.attributes().isEmpty)
    }

    @Test func storesWhatTheWorkshopReads() {
        var engraving = Engraving()
        engraving.method = .text
        engraving.text = "نورة ♥"
        engraving.shape = "بخط الثلث"
        let stored = Dictionary(uniqueKeysWithValues: engraving.attributes().map { ($0.key, $0.value) })
        #expect(stored == [
            "طريقة التخصيص": "نص مكتوب", "نص الحفر": "نورة ♥", "الشكل المطلوب": "بخط الثلث",
            "_مراجعة قبل الحفر": "تحقق قبل الحفر: رموز أو حروف خاصة، يوجد شرح", "الإقرار": Engraving.Method.text.consent,
        ])
    }

    @Test func ordinaryTextIsNotFlagged() {
        var engraving = Engraving()
        engraving.method = .text
        engraving.text = "آل محمد 1448، Noura"
        #expect(!engraving.attributes().contains { $0.key == "_مراجعة قبل الحفر" })
        engraving.text = String(repeating: "ن", count: 60)
        #expect(engraving.text.count == 40)
    }

    @Test func phraseKeepsItsOccasion() {
        var engraving = Engraving()
        engraving.method = .phrase
        engraving.phrase = Engraving.phraseGroups[1].phrases[0]
        #expect(engraving.attributes().contains(CartAttribute(key: "المناسبة", value: "أعياد")))
    }
}

@Suite struct GiftCardTests {
    @Test func needsAMessageAndFitsTheCard() {
        var card = GiftCard()
        #expect(card.problem == nil)
        card.isOn = true
        #expect(card.problem != nil)
        card.message = "1\n2\n3\n4\n5\n6"
        #expect(card.message == "1\n2\n3\n4\n5 6")
        card.message = String(repeating: "م", count: 200)
        #expect(card.message.count == 150)
        #expect(card.attributes(for: burner).contains(CartAttribute(key: "_لون الكرت", value: "رملي دافئ")))
    }
}

@Suite struct SearchTests {
    @Test(arguments: ["كورومانديل", "coromandel", "CHANEL", "فانيليا", "شانيل باتشولي"])
    func finds(query: String) { #expect(CatalogSearch.results(for: query, in: [perfume(), burner]).count == 1) }

    @Test func forgivesArabicSpelling() {
        #expect(CatalogSearch.normalized("إيف وردة") == CatalogSearch.normalized("ايف ورده"))
        #expect(CatalogSearch.results(for: "  ", in: [burner]).isEmpty)
        #expect(CatalogSearch.results(for: "شيء آخر", in: [burner]).isEmpty)
    }

    @Test func filtersAndSorts() {
        let products = [perfume(), perfume("dior", title: "ديور — Dior", vendor: "Dior", character: "زهور بيضاء", prices: [790])]
        #expect(PerfumeFilter(family: .amber).apply(to: products).map(\.handle) == ["chanel-coromandel"])
        #expect(PerfumeFilter(house: "Dior").apply(to: products).map(\.handle) == ["dior"])
        #expect(PerfumeFilter(sort: .priceAscending).apply(to: products).map(\.handle) == ["dior", "chanel-coromandel"])
    }
}

@Suite struct ScentNoteTests {
    @Test func matchesWholeWordsOnly() throws {
        let note = { (title: String) in ScentNote.all.first { $0.title == title } }
        let (vanilla, rose) = (try #require(note("الفانيليا")), try #require(note("الورد")))
        #expect(vanilla.isIn(perfume()))
        #expect(!rose.isIn(perfume()))
        #expect(note("القرفة")?.bare == "قرفة")
        #expect(note("الفلفل الوردي")?.bare == "فلفل وردي")
    }
}

@Suite struct LetterReviewTests {
    @Test func takesAShortWordApart() {
        let review = LetterReview(" نورة ")
        #expect(review.letters?.map(\.name) == ["نون", "واو", "راء", "تاء مربوطة"])
        #expect(review.summary.contains("تاء مربوطة ة"))
        #expect(LetterReview("نوره").summary.contains("هاء ه"))
    }

    @Test func listsWhatIsEasyToMistakeInLongerText() {
        let review = LetterReview("منى وفاطمة")
        #expect(review.letters == nil)
        #expect(review.watches.map(\.letter) == ["ى", "ة"])
        #expect(LetterReview("Noura").letters == nil)
    }

    @MainActor @Test func threadsStartInsideTheWord() {
        let word = LettersProof.measure("نورة", size: 56)
        #expect(word.centres.count == 4)
        #expect(word.centres == word.centres.sorted(by: >), "Arabic letters run from the right")
        #expect(word.centres.allSatisfy { $0 > 0 && $0 < word.width })
    }
}

@Suite struct CartTests {
    private func line(_ id: String, _ price: Decimal, quantity: Int = 1, isAvailable: Bool = true) -> CartLine {
        CartLine(id: id, quantity: quantity, attributes: [], variantID: id, variantTitle: "", productTitle: "", productHandle: "", imageURL: nil, isAvailable: isAvailable, price: Money(amount: price))
    }

    private func cart(_ total: Decimal, _ lines: [CartLine]) throws -> Cart {
        Cart(id: "c", checkoutURL: try #require(URL(string: "https://example.com")), totalQuantity: 1, total: Money(amount: total), lines: lines)
    }

    @Test func showsOnlyARealDiscount() throws {
        let (full, less) = (try cart(399, [line("a", 399)]), try cart(350, [line("a", 399)]))
        #expect(full.discount == nil)
        #expect(less.discount?.amount == 49)
    }

    @Test func findsWhatIsSoldOut() throws {
        let mixed = try cart(399, [line("a", 399), line("b", 10, isAvailable: false), line("c", 0, quantity: 0)])
        #expect(mixed.soldOutLines.map(\.id) == ["b", "c"])
        #expect(CartShortage.Kind(code: "MERCHANDISE_OUT_OF_STOCK") == .soldOut)
        #expect(CartShortage.Kind(code: "MERCHANDISE_NOT_ENOUGH_STOCK") == .notEnough)
        #expect(CartShortage.Kind(code: "SOMETHING_ELSE") == nil)
    }

    @Test(arguments: [(1, "عطر واحد"), (2, "عطران"), (3, "3 عطور"), (10, "10 عطور"), (14, "14 عطرًا"), (103, "103 عطور")])
    func countsInArabic(count: Int, words: String) { #expect(Count.perfumes(count) == words) }
}

@Suite struct UploadTests {
    @Test func acceptsOnlyARealAddress() throws {
        let good = Data(#"{"properties":{"تصميم الحفر":"https://cdn.shopify.com/s/files/1/uploads/a.jpg"}}"#.utf8)
        #expect(try DesignUploader.designURL(in: good).host == "cdn.shopify.com")
        for bad in [#"{"properties":{}}"#, #"{"properties":{"تصميم الحفر":"javascript:1"}}"#, "<html>"] {
            #expect(throws: StorefrontError.self) { try DesignUploader.designURL(in: Data(bad.utf8)) }
        }
    }

    @Test func picturesAreResizedAndCarryNoMetadata() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let large = UIGraphicsImageRenderer(size: CGSize(width: 4000, height: 2000), format: format).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 4000, height: 2000)) }
        let file = try #require(large.pngData())
        let design = try #require(await DesignPicture.prepare(file))
        #expect(design.data.count <= Engraving.maxDesignBytes)
        #expect(UIImage(data: design.data)?.size == CGSize(width: 3000, height: 1500))
        #expect(await DesignPicture.prepare(Data("not a picture".utf8)) == nil)
    }
}

@Suite struct BottleTests {
    /// A dark bottle, off centre on the store's off-white ground.
    @Test func standsOnTheShelfsGround() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let source = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 400), format: format).image {
            UIColor(red: 0.96, green: 0.955, blue: 0.94, alpha: 1).setFill()
            $0.fill(CGRect(x: 0, y: 0, width: 400, height: 400))
            UIColor.black.setFill()
            $0.fill(CGRect(x: 200, y: 100, width: 100, height: 200))
        }
        let bottle = Bottle.prepare(source)
        #expect(abs(bottle.place.minX - 0.5) < 0.01 && abs(bottle.place.minY - 0.25) < 0.01)
        #expect(abs(bottle.place.width - 0.25) < 0.01 && abs(bottle.place.height - 0.5) < 0.01)
        let picture = try #require(bottle.image.cgImage), data = try #require(picture.dataProvider?.data as Data?)
        for spot in [0, picture.bytesPerRow * 40 + 40 * 4] { #expect((0..<3).map { Int(data[spot + $0]) } == Bottle.ground) }
    }
}

/// The real store, without a token and without ever placing an order.
@Suite(.serialized) @MainActor struct LiveStoreTests {
    @Test func catalogHasEverythingTheScreensNeed() async throws {
        let catalog = try await StorefrontClient().loadCatalog()
        #expect(catalog.burners.count == 3)
        #expect(!catalog.perfumes.isEmpty && !catalog.hair.isEmpty)
        for product in catalog.products { #expect(product.primaryImageURL != nil, "\(product.handle)") }
        for product in catalog.perfumes { #expect(product.latinTitle != nil && !product.families.isEmpty, "\(product.handle)") }
        for burner in catalog.burners { #expect(burner.burnerColour != nil && burner.engravedVariant != nil, "\(burner.handle)") }
    }

    /// The workshop opens this address, so it must hold the customer's picture.
    @Test func engravingPictureReachesTheStore() async throws {
        let catalog = try await StorefrontClient().loadCatalog()
        let variant = try #require(catalog.burners.first?.engravedVariant)
        let circle = UIGraphicsImageRenderer(size: CGSize(width: 120, height: 120)).image {
            UIColor.black.setFill()
            $0.cgContext.fillEllipse(in: CGRect(x: 20, y: 20, width: 80, height: 80))
        }
        let file = try #require(circle.pngData())
        let design = try #require(await DesignPicture.prepare(file))
        let address = try await DesignUploader().upload(design, variantID: variant.id)
        let (data, response) = try await URLSession.shared.data(from: address)
        #expect((response as? HTTPURLResponse)?.statusCode == 200 && UIImage(data: data) != nil)
    }

    @Test func cartLivesAcrossLaunchesAndEmpties() async throws {
        let name = "test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let catalog = try await StorefrontClient().loadCatalog()
        let burner = try #require(catalog.burners.first)
        var engraving = Engraving()
        engraving.method = .text
        engraving.text = "اختبار التطبيق"
        engraving.isConfirmed = true
        var card = GiftCard()
        card.isOn = true
        card.message = "اختبار"

        let store = CartStore(defaults: defaults)
        #expect(await store.add(burner: burner, engraving: engraving, card: card), "\(store.failure?.errorDescription ?? "")")
        let cart = try #require(store.cart)
        #expect(cart.lines.count == 2)
        // Shopify encodes the "no tracking" answer here; checkout must be opened with it.
        #expect(cart.checkoutURL.query()?.contains("_cs=") == true, "\(cart.checkoutURL.query() ?? "no query")")
        #expect(cart.total.amount == (burner.engravedVariant?.price.amount ?? 0) + GiftCard.price.amount)
        #expect(cart.lines.flatMap(\.attributes).contains(CartAttribute(key: "نص الحفر", value: "اختبار التطبيق")))

        let relaunched = CartStore(defaults: defaults)
        await relaunched.restore()
        #expect(relaunched.cart?.id == cart.id)
        for line in relaunched.cart?.lines ?? [] { await relaunched.setQuantity(0, of: line) }
        #expect(relaunched.isEmpty)
        let gone = try #require(relaunched.removed)
        await relaunched.bringBack()
        #expect(relaunched.cart?.lines.first?.attributes == gone.attributes, "Undo must bring back the same words")
        #expect(relaunched.removed == nil)
        let back = try #require(relaunched.cart?.lines.first)
        await relaunched.setQuantity(0, of: back)
    }

    /// Asking for more than the store has must be told to the customer and must not leave a wrong cart behind.
    @Test func moreThanTheStoreHas() async throws {
        let name = "test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let catalog = try await StorefrontClient().loadCatalog()
        let sellable = catalog.perfumes.flatMap(\.variants).filter(\.isAvailable)
        let variant = try #require(sellable.first)
        let store = CartStore(defaults: defaults)
        #expect(await store.add([CartLineDraft(variantID: variant.id)]))
        let line = try #require(store.cart?.lines.first)
        await store.setQuantity(5000, of: line)
        let after = try #require(store.cart?.lines.first)
        if after.quantity == 5000 {
            print("Stock: the store does not limit this perfume")
        } else {
            print("Stock: kept \(after.quantity), told as \(String(describing: store.shortage(of: after)))")
            #expect(store.shortage(of: after) != nil)
        }
        for line in store.cart?.lines ?? [] { await store.setQuantity(0, of: line) }
    }
}
