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
    @Environment(\.openURL) private var openURL
    @State private var page: InfoPage?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SellerSection(isDark: true, showsPolicies: false).padding(.vertical, 26).background(Palette.night)
                VStack(spacing: 0) {
                    ForEach([InfoPage.shipping, .refund, .faq, .about, .privacy, .terms]) { item in row(item) }
                }
                .padding(.horizontal, Space.margin).padding(.top, 10)
                HStack(spacing: Space.group) {
                    social("Instagram", "https://www.instagram.com/calapres")
                    social("TikTok", "https://www.tiktok.com/@calapres")
                    social("Snapchat", "https://www.snapchat.com/add/calapres")
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Space.margin).padding(.top, Space.close)
                Text(verbatim: "الإصدار \(version)").type(.note, Palette.quiet).padding(.horizontal, Space.margin).padding(.top, Space.near)
            }
            .padding(.bottom, Space.section)
        }
        .background(Palette.page)
        .pageHeader("المزيد")
        .sheet(item: $page) { InfoSheet(page: $0) }
    }

    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    private func social(_ name: String, _ address: String) -> some View {
        LinkButton(name) { openURL(URL(string: address)!) }
    }

    private func row(_ item: InfoPage) -> some View {
        VStack(spacing: 0) {
            Button { page = item } label: {
                HStack(spacing: Space.close) {
                    Text(item.title).type(.body)
                    Spacer(minLength: Space.near)
                    Image(systemName: "chevron.forward").font(.system(size: 14, weight: .medium)).foregroundStyle(Palette.ink)
                }
                .frame(minHeight: 53).contentShape(.rect)
            }
            .buttonStyle(PressableStyle())
            Rule()
        }
    }
}

/// A page of the store's own site, opened over the app.
struct InfoSheet: View {
    let page: InfoPage

    var body: some View { SafariView(url: page.url).ignoresSafeArea() }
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
