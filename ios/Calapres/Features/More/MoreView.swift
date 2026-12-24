import SafariServices
import SwiftUI

enum InfoPage: String, Identifiable {
    case shipping = "policies/shipping-policy"
    case refund = "policies/refund-policy"
    case faq = "pages/faq"
    case about = "pages/about"
    case privacy = "policies/privacy-policy"
    case terms = "policies/terms-of-service"

    var id: String { rawValue }
    var url: URL { URL(string: "https://calapres.com/\(rawValue)")! }

    var title: String {
        switch self {
        case .shipping: "الشحن"
        case .refund: "الاسترجاع"
        case .faq: "الأسئلة الشائعة"
        case .about: "من نحن"
        case .privacy: "الخصوصية"
        case .terms: "شروط الخدمة"
        }
    }
}

struct MoreView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(FavoritesStore.self) private var favorites
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL
    @State private var page: InfoPage?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.group) {
                VStack(spacing: 0) {
                    row("المفضلة", symbol: "heart", side: { saved }) { router.open(.favorites) }.accessibilityIdentifier("favorites")
                    Rule()
                }
                section("تواصل معنا") {
                    row("واتساب", symbol: "message", side: { address("050 872 7687") }) { openURL(Contact.whatsApp) }
                    row("البريد", symbol: "envelope", side: { address("info@calapres.com") }) { openURL(Contact.mail) }
                }
                section("الطلب") { pages([.shipping, .refund, .faq]) }
                section("عن كالابريز") {
                    pages([.about, .privacy, .terms])
                    Rule()
                    HStack {
                        social("Instagram", "https://www.instagram.com/calapres")
                        Spacer()
                        social("TikTok", "https://www.tiktok.com/@calapres")
                        Spacer()
                        social("Snapchat", "https://www.snapchat.com/add/calapres")
                    }
                    .frame(minHeight: Size.main).environment(\.layoutDirection, .leftToRight)
                    Rule()
                }
                VStack(spacing: Space.tight) {
                    Image(.monogram).resizable().scaledToFit().frame(height: 48).foregroundStyle(Palette.engraved).padding(.bottom, Space.near).accessibilityHidden(true)
                    Text(verbatim: "الرقم الوطني الموحد: 7025878104")
                    Text(verbatim: "الإصدار \(version)")
                }
                .type(.note, Palette.quiet).frame(maxWidth: .infinity)
            }
            .padding(.horizontal, Space.margin).padding(.top, Space.near).padding(.bottom, Space.section)
        }
        .background(Palette.page)
        .navigationTitle("المزيد")
        .sheet(item: $page) { SafariView(url: $0.url).ignoresSafeArea() }
        .onChange(of: router.closings) { page = nil }
    }

    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    private var saved: some View {
        HStack(spacing: Space.tight) {
            ForEach(Array(favorites.products(in: catalog.catalog).prefix(3))) { Thumbnail(product: $0, width: 28, height: 36) }
        }
    }

    private func section(_ title: String, @ViewBuilder rows: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).type(.heading).accessibilityAddTraits(.isHeader).padding(.bottom, Space.near)
            rows()
        }
    }

    private func pages(_ pages: [InfoPage]) -> some View {
        ForEach(pages) { item in row(item.title, side: { EmptyView() }) { page = item } }
    }

    private func address(_ text: String) -> some View {
        Text(verbatim: text).type(.support, Palette.quiet).environment(\.layoutDirection, .leftToRight).lineLimit(1).minimumScaleFactor(0.7)
    }

    private func social(_ name: String, _ address: String) -> some View {
        LinkButton(name) { openURL(URL(string: address)!) }
    }

    private func row(_ title: String, symbol: String? = nil, @ViewBuilder side: () -> some View, action: @escaping () -> Void) -> some View {
        let detail = side()
        return VStack(spacing: 0) {
            Rule()
            Button(action: action) {
                HStack(spacing: Space.close) {
                    if let symbol { Image(systemName: symbol).font(.system(size: 20)).foregroundStyle(Palette.action).frame(width: 26) }
                    Text(title).type(.body)
                    Spacer(minLength: Space.near)
                    detail
                    Image(systemName: "chevron.forward").font(.system(size: 14, weight: .medium)).foregroundStyle(Palette.quiet)
                }
                .frame(minHeight: Size.main)
            }
            .buttonStyle(PressableStyle())
        }
    }
}

private struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(Palette.action)
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
