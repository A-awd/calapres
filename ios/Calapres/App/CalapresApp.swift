import ShopifyCheckoutKit
import SwiftUI

@main
struct CalapresApp: App {
    @State private var catalog = CatalogStore()
    @State private var cart = CartStore()
    @State private var favorites = FavoritesStore()
    @State private var router = Router()

    init() {
        ShopifyCheckout.configure {
            $0.title = "إتمام الشراء"
            $0.telemetry.enabled = false
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(catalog)
                .environment(cart)
                .environment(favorites)
                .environment(router)
                .environment(\.locale, Locale(identifier: "ar_SA@numbers=latn"))
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.light)
                .tint(Palette.accent)
        }
    }
}
