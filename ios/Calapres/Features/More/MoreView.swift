import SafariServices
import SwiftUI

enum InfoPage: String, CaseIterable, Identifiable {
    case about = "pages/about"
    case faq = "pages/faq"
    case contact = "pages/contact"
    case shipping = "policies/shipping-policy"
    case refund = "policies/refund-policy"
    case privacy = "policies/privacy-policy"
    case terms = "policies/terms-of-service"

    var id: String { rawValue }
    var url: URL { URL(string: "https://calapres.com/\(rawValue)")! }

    var title: String {
        switch self {
        case .about: "من نحن"
        case .faq: "الأسئلة الشائعة"
        case .contact: "تواصل معنا"
        case .shipping: "سياسة الشحن"
        case .refund: "سياسة الاسترجاع"
        case .privacy: "سياسة الخصوصية"
        case .terms: "شروط الخدمة"
        }
    }
}

struct MoreView: View {
    @Environment(\.openURL) private var openURL
    @State private var page: InfoPage?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                VStack(spacing: 0) {
                    row("تواصل معنا بواتساب", symbol: "message") { openURL(URL(string: "https://wa.me/966508727687")!) }
                    row("راسلنا بالبريد", symbol: "envelope") { openURL(URL(string: "mailto:info@calapres.com")!) }
                }
                VStack(spacing: 0) {
                    ForEach(InfoPage.allCases) { item in row(item.title, symbol: "chevron.forward") { page = item } }
                }
                VStack(alignment: .leading, spacing: 14) {
                    Text("تابعنا").font(.rubik(15)).foregroundStyle(Palette.muted)
                    HStack(spacing: 22) {
                        social("Instagram", "https://www.instagram.com/calapres")
                        social("TikTok", "https://www.tiktok.com/@calapres")
                        social("Snapchat", "https://www.snapchat.com/add/calapres")
                    }
                }
                VStack(spacing: 16) {
                    Image(.monogram).resizable().scaledToFit().frame(height: 72).foregroundStyle(Palette.ink)
                    Text("الرقم الوطني الموحد: 7025878104")
                    Text("الإصدار \(version)")
                }
                .font(.rubik(13, relativeTo: .caption)).foregroundStyle(Palette.muted).frame(maxWidth: .infinity).padding(.top, 10)
            }
            .padding(18)
        }
        .maisonBar()
        .sheet(item: $page) { SafariView(url: $0.url).ignoresSafeArea() }
    }

    private var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "" }

    private func social(_ name: String, _ address: String) -> some View {
        Button(name) { openURL(URL(string: address)!) }.font(.rubik(16)).foregroundStyle(Palette.ink).frame(minHeight: 44)
    }

    private func row(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).font(.rubik(17))
                Spacer()
                Image(systemName: symbol).font(.system(size: 14, weight: .light)).foregroundStyle(Palette.muted)
            }
            .foregroundStyle(Palette.ink).frame(minHeight: 56)
            .overlay(alignment: .bottom) { Rectangle().fill(Palette.rule).frame(height: 1) }
        }
        .buttonStyle(PressableStyle())
    }
}

private struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(Palette.accent)
        return controller
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
