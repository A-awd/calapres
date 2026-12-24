# 0061 — Native iPhone app for the Calapres store

24 December 2026. The owner asked for a complete native iPhone app for the store, with the
same design and logo, Figma pages, and publication in the App Store as soon as possible.
The code is in [ios/](../ios/README.md). It adds files only. The live theme, the store
settings and products are unchanged.

## How it is built

- SwiftUI, iPhone only, iOS 17 and later, Arabic. No web view except Shopify's checkout
  page and the store's policy pages.
- Products, prices, stock and the cart come from Shopify's Storefront API without an access
  token, so the app holds no secret. Shopify stays the only source for products.
- Checkout is Shopify's own page through its Checkout Kit package, pinned to 4.2.1.
- Engraving and gift card details use the same cart attribute names and sentences as the
  theme, because the workshop reads them on the order. If the theme changes one of them,
  change `ios/Calapres/Domain/Personalization.swift` too.
- The app has no accounts, ads or analytics. Checkout is opened with the visitor's consent
  set to no marketing, no analytics and no sale of data.

## Limits to know

- Without a token the app cannot read product tags. The theme hides perfumes tagged
  `تسعير معلّق`; the app would still show them. Keep such products as drafts, or approve
  a public Storefront token with tag access.
- `com.calapres.app` cannot be changed after the first upload to Apple.

## Design

The owner decides the design in stages, and new screens are built only after the third.

- Direction, chosen 24 December 2026: المس الصورة. The photo comes first, and touching a
  part of it opens the sheet for that part. A typed name is never shown on the burner photo.
- System, approved the same day: one file of colours, text styles, spacing, radii and
  motion. Four tabs (المبخرة، العطور، السلة، المزيد) with the favourites inside المزيد, one
  error colour `#A3331C`, and a review of the letters before the cart.
- All screens and states: approved 24 December 2026, and built after that. New behaviour they
  bring: the steps of the order after payment, undo after removing a line, one tap to drop a
  sold-out perfume and go on, errors beside their place, and a notice that the list shown
  offline is the one saved on the phone. Checkout, prices and products stay as they are.
- The owner approved the same day that the photographs of the approved screens (the three
  burners and the perfume scenes) are kept in this public repository. Only those.

## Tests and pictures

`.github/workflows/ios-app.yml` builds and tests on GitHub's machines. The owner approved
(24 December 2026) that this workflow may replace the contents of one branch,
`claude/ios-app-results`, with the test pictures and logs. It may write nothing else. Each
run creates anonymous carts in the live store, and never opens checkout or places an order.

## Publication

Nothing is uploaded to Apple until the membership is active and the owner says to publish
that version.
