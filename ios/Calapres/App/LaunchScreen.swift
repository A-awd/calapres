#if DEBUG
import SwiftUI

/// Opens one screen straight from launch, so a picture of it can be taken without touching the phone:
/// `simctl launch <phone> com.calapres.app -open burner/beige -scroll 900`. App Store builds leave this out.
@MainActor
enum LaunchScreen {
    static func apply(to router: Router, catalog: CatalogStore) async {
        let options = UserDefaults.standard
        let target = (options.string(forKey: "open") ?? "").split(separator: "/").map(String.init)
        switch target.first {
        case "shop": router.tab = .shop
        case "favorites": router.tab = .favorites
        case "cart": router.tab = .cart
        case "more": router.tab = .more
        case "search": router.isSearching = true
        case "burners": router.open(.burners)
        case "perfumes": router.open(.perfumes(PerfumeFilter()))
        case "product": router.open(.product(target.last ?? ""))
        case "burner":
            while catalog.isEmpty, !Task.isCancelled { try? await Task.sleep(for: .seconds(1)) }
            if let burner = catalog.catalog.burners.first(where: { $0.burnerColour?.rawValue == target.last }) {
                router.open(.product(burner.handle))
            }
        default: break
        }
        await scroll(to: options.double(forKey: "scroll"))
    }

    /// Products arrive after a page opens and make it longer, so the page is held at the offset, or at its end, for a while.
    private static func scroll(to offset: Double) async {
        guard offset > 0 else { return }
        for _ in 0..<30 {
            try? await Task.sleep(for: .seconds(1))
            guard let window = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first,
                  let page = scrollView(in: window) else { continue }
            let end = Double(page.contentSize.height + page.adjustedContentInset.bottom - page.bounds.height)
            page.setContentOffset(CGPoint(x: 0, y: min(offset, max(0, end))), animated: false)
        }
    }

    private static func scrollView(in view: UIView) -> UIScrollView? {
        if let scroll = view as? UIScrollView, scroll.bounds.height > 300 { return scroll }
        for child in view.subviews {
            if let found = scrollView(in: child) { return found }
        }
        return nil
    }
}
#endif
