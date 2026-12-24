import SwiftUI

struct ProductView: View {
    @Environment(CatalogStore.self) private var store
    @Environment(Router.self) private var router
    let handle: String

    var body: some View {
        if let product = store.catalog.product(handle: handle) {
            if product.kind == .burner { BurnerView(product: product) } else { PerfumeView(product: product) }
        } else {
            ScrollView {
                CatalogGate {
                    EmptyMessage(symbol: "bag", title: "هذا المنتج غير متاح الآن", buttonTitle: "العودة إلى التسوق") { router.show(.shop) }
                }
                .padding(.top, 80)
            }
            .maisonBar()
        }
    }
}

/// The product picture with zoom and save, as on the storefront.
struct ProductHero: View {
    let product: Product
    @State private var isZoomed = false

    var body: some View {
        Button { isZoomed = true } label: { ProductPhoto(product: product, width: 430, plays: true) }
            .buttonStyle(.plain)
            .accessibilityElement()
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("تكبير صورة \(product.arabicTitle)")
            .overlay(alignment: .topTrailing) { HeartButton(product: product).padding(6) }
            .fullScreenCover(isPresented: $isZoomed) { ZoomView(product: product) }
    }
}

struct ZoomView: View {
    @Environment(\.dismiss) private var dismiss
    let product: Product
    @State private var image: UIImage?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Palette.photo.ignoresSafeArea()
            if let image { ZoomableImage(image: image).ignoresSafeArea() } else { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 18, weight: .light)).foregroundStyle(Palette.ink)
                    .frame(width: 48, height: 48).background(Palette.page.opacity(0.9), in: .circle)
            }
            .accessibilityLabel("إغلاق").padding(12)
        }
        .task {
            guard let url = product.primaryImageURL else { return dismiss() }
            image = try? await ImageLoader.shared.image(url, width: 2048)
            if image == nil { dismiss() }
        }
    }
}

private struct ZoomableImage: UIViewRepresentable {
    let image: UIImage

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIScrollView {
        let scroll = UIScrollView()
        scroll.delegate = context.coordinator
        scroll.maximumZoomScale = 4
        scroll.showsVerticalScrollIndicator = false
        scroll.showsHorizontalScrollIndicator = false
        scroll.contentInsetAdjustmentBehavior = .never
        let picture = context.coordinator.picture
        picture.image = image
        picture.contentMode = .scaleAspectFit
        picture.frame = scroll.bounds
        picture.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        picture.isUserInteractionEnabled = true
        scroll.addSubview(picture)
        let doubleTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.toggle(_:)))
        doubleTap.numberOfTapsRequired = 2
        scroll.addGestureRecognizer(doubleTap)
        return scroll
    }

    func updateUIView(_ scroll: UIScrollView, context: Context) {}

    @MainActor final class Coordinator: NSObject, UIScrollViewDelegate {
        let picture = UIImageView()

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { picture }

        @objc func toggle(_ tap: UITapGestureRecognizer) {
            guard let scroll = tap.view as? UIScrollView else { return }
            if scroll.zoomScale > 1 { return scroll.setZoomScale(1, animated: true) }
            let point = tap.location(in: picture)
            let size = CGSize(width: scroll.bounds.width / 2.5, height: scroll.bounds.height / 2.5)
            scroll.zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), animated: true)
        }
    }
}

/// Price and buy button that stay at the bottom of every product page.
struct BuyBar: View {
    @Environment(CartStore.self) private var cart
    @Environment(Router.self) private var router
    let total: Money
    let isAvailable: Bool
    var problem: String?
    let add: @MainActor () async -> Bool
    @State private var isAdding = false
    @State private var wasAdded = false

    var body: some View {
        VStack(spacing: 10) {
            if let problem {
                Label(problem, systemImage: "exclamationmark.circle").font(.rubik(15)).foregroundStyle(Palette.accent)
                    .frame(maxWidth: .infinity, alignment: .leading).accessibilityIdentifier("problem")
            } else if wasAdded {
                HStack {
                    Label("أُضيف إلى السلة", systemImage: "checkmark").foregroundStyle(Palette.ink)
                    Spacer()
                    Button("عرض السلة") { router.show(.cart) }.foregroundStyle(Palette.accent).underline().frame(minHeight: 36)
                        .accessibilityIdentifier("open-cart")
                }
                .font(.rubik(15)).transition(.move(edge: .bottom).combined(with: .opacity))
            }
            Button {
                Task {
                    isAdding = true
                    let added = await add()
                    isAdding = false
                    if added { withAnimation(.snappy) { wasAdded = true } }
                }
            } label: {
                if isAdding {
                    ProgressView().tint(Palette.page)
                } else {
                    Text(isAvailable ? "أضف إلى السلة — \(total.formatted)" : "غير متوفر حاليًا")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(!isAvailable || isAdding || cart.isWorking)
            .accessibilityIdentifier("add-to-cart")
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Palette.page)
        .overlay(alignment: .top) { Rectangle().fill(Palette.rule).frame(height: 1) }
        .sensoryFeedback(.success, trigger: wasAdded) { _, now in now }
    }
}
