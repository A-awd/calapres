# Calapres for iPhone

Native SwiftUI app for calapres.com. The reasons behind it are in
[decision 0061](../decisions/0061-native-iphone-app.md).

Open `Calapres.xcodeproj` in Xcode 26 or later and run the `Calapres` scheme. No keys or
settings are needed.

| Folder | What is in it |
| --- | --- |
| `Calapres/App` | Start-up, tabs and navigation |
| `Calapres/Design` | Colours, fonts, shared pieces and pictures |
| `Calapres/Domain` | Products, prices, search, engraving, gift card, cart |
| `Calapres/Shopify` | Everything that talks to the store |
| `Calapres/Stores` | Catalog, cart and favourites while the app runs |
| `Calapres/Features` | One folder per part of the shop: home, shop, product, cart, more |
| `CalapresTests` | Rules, plus live checks of the catalog and an anonymous cart |
| `CalapresUITests` | A full shopping walk that also takes the screenshots |
| `scripts` | Checks and pictures for the test machine; `keep_pictures.sh` photographs every screen |
| `fastlane/metadata` | App Store texts, in the layout `fastlane deliver` reads |

`CalapresTests` and `CalapresUITests` use the live store. They create anonymous carts,
stop before checkout and never place an order.

Before a release, raise the version or build number in the project settings, and check that
the App Privacy answers in App Store Connect still match `PrivacyInfo.xcprivacy`.
