import Foundation

/// Studio pictures the storefront uses that are not attached to a product.
enum StudioMedia {
    private static func file(_ name: String) -> URL { URL(string: "https://calapres.com/cdn/shop/files/\(name)")! }

    static func family(_ family: ScentFamily) -> URL { file("calapres-studio-\(family.rawValue)-261217.png") }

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

    /// The moving version of the main picture, where the storefront has one.
    static func motion(for product: Product) -> URL? {
        if let colour = product.burnerColour { return file("Calapres-Studio-261217-\(colour.rawValue)-smoke.webp") }
        return switch product.handle {
        case "chanel-coromandel": file("coromandel-motion.webp")
        case "dior-gris-dior": file("gris-dior-motion.webp")
        case "dior-pure-poison": file("pure-poison-motion.webp")
        case "atelier-des-ors-rouge-saray": file("rouge-saray-motion.webp")
        case "parfums-de-marly-valaya-hair-perfume", "penhaligons-a-london-dandy", "penhaligons-empressa",
             "penhaligons-halfeti-leather", "penhaligons-halfeti": file("cp17-\(product.handle)-motion.webp")
        default: nil
        }
    }
}
