import SwiftUI

/// Studio pictures the storefront uses that are not attached to a product.
enum StudioMedia {
    private static func file(_ name: String) -> URL { URL(string: "https://calapres.com/cdn/shop/files/\(name)")! }

    static func photo(for product: Product) -> URL? {
        if let colour = product.burnerColour { return file("Calapres-Studio-261217-\(colour.rawValue).png") }
        guard product.imageURLs.isEmpty else { return nil }
        return switch product.handle {
        case "penhaligons-halfeti": file("calapres-studio-halfeti-261217.webp")
        case "penhaligons-halfeti-leather": file("calapres-studio-halfeti-leather-261217.webp")
        case "penhaligons-empressa": file("calapres-studio-empressa-261217.webp")
        default: nil
        }
    }

    /// The studio scene of a perfume, kept in the app: the whole picture, and a small one for lists.
    static func scene(for product: Product) -> ImageResource? {
        switch product.handle {
        case "atelier-des-ors-lune-feline": .sceneLuneFeline
        case "dior-gris-dior": .sceneGrisDior
        default: nil
        }
    }

    static func thumbnail(for product: Product) -> ImageResource? {
        switch product.handle {
        case "atelier-des-ors-lune-feline": .thumbLuneFeline
        case "dior-gris-dior": .thumbGrisDior
        case "atelier-des-ors-rouge-saray": .thumbRougeSaray
        default: nil
        }
    }
}
