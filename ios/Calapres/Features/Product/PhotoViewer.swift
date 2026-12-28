import SwiftUI

/// One campaign photograph, whole.
struct CampaignPhoto: Hashable, Identifiable {
    let picture: ImageResource
    let colour: BurnerColour
    var id: Self { self }

    static let all: [CampaignPhoto] = [
        .init(picture: .campaignBeige, colour: .beige), .init(picture: .burnerBeige, colour: .beige), .init(picture: .campaignServe, colour: .beige),
        .init(picture: .campaignWhite, colour: .white), .init(picture: .burnerWhite, colour: .white), .init(picture: .burnerGray, colour: .gray)
    ]
}

/// The campaign's photographs of the burner, as close as the customer likes.
struct PhotoViewer: View {
    @Environment(\.dismiss) private var dismiss
    @State private var shown: CampaignPhoto

    init(first: CampaignPhoto) { _shown = State(initialValue: first) }

    private static let all = CampaignPhoto.all

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            TabView(selection: $shown) {
                ForEach(Self.all) { photo in
                    ZoomableImage(image: UIImage(resource: photo.picture)).ignoresSafeArea().tag(photo)
                        .accessibilityElement().accessibilityLabel("المبخرة، \(photo.colour.title)").accessibilityAddTraits(.isImage)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never)).ignoresSafeArea()
            VStack {
                HStack {
                    Text(verbatim: "\((Self.all.firstIndex(of: shown) ?? 0) + 1) من \(Self.all.count)").type(.note, Palette.page)
                        .padding(.horizontal, Space.close).padding(.vertical, Space.tight).background(Palette.night.opacity(0.55), in: .capsule)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 17, weight: .medium)).foregroundStyle(Palette.ink)
                            .frame(width: Size.touch, height: Size.touch).background(.regularMaterial, in: .circle)
                    }
                    .accessibilityLabel("إغلاق").accessibilityIdentifier("close")
                }
                Spacer()
                Text(verbatim: "\(shown.colour.name)، مثال من أعمالنا").type(.support, Palette.page).frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 60).background { LinearGradient(colors: [.clear, Palette.night.opacity(0.85)], startPoint: .top, endPoint: .bottom).padding(.horizontal, -Space.margin).ignoresSafeArea().allowsHitTesting(false) }
            }
            .padding(.horizontal, Space.margin)
        }
        .preferredColorScheme(.dark)
    }
}

extension BurnerColour {
    /// «البيج», the colour as the store names it.
    var name: String {
        switch self {
        case .gray: "الرمادي"
        case .beige: "البيج"
        case .white: "الأبيض"
        }
    }
}

/// Opens filling the screen; pinch in to see the whole picture, out to see the stitching.
private struct ZoomableImage: UIViewRepresentable {
    let image: UIImage

    func makeUIView(context: Context) -> ZoomView { ZoomView(image: image) }
    func updateUIView(_ view: ZoomView, context: Context) {}

    final class ZoomView: UIScrollView, UIScrollViewDelegate {
        private let picture: UIImageView
        private var fitted = CGSize.zero

        init(image: UIImage) {
            picture = UIImageView(image: image)
            super.init(frame: .zero)
            delegate = self
            showsVerticalScrollIndicator = false
            showsHorizontalScrollIndicator = false
            contentInsetAdjustmentBehavior = .never
            addSubview(picture)
            let tap = UITapGestureRecognizer(target: self, action: #selector(toggle))
            tap.numberOfTapsRequired = 2
            addGestureRecognizer(tap)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        private var filling: CGFloat { max(bounds.width / picture.bounds.width, bounds.height / picture.bounds.height) }

        override func layoutSubviews() {
            super.layoutSubviews()
            if bounds.size != fitted, bounds.width > 0, let size = picture.image?.size {
                fitted = bounds.size
                picture.bounds.size = size
                minimumZoomScale = min(bounds.width / size.width, bounds.height / size.height)
                maximumZoomScale = filling * 3
                zoomScale = filling
                contentOffset = CGPoint(x: max(0, (contentSize.width - bounds.width) / 2), y: max(0, (contentSize.height - bounds.height) / 2))
            }
            let shown = picture.frame.size
            picture.center = CGPoint(x: max(bounds.width, shown.width) / 2, y: max(bounds.height, shown.height) / 2)
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? { picture }

        @objc private func toggle(_ tap: UITapGestureRecognizer) {
            if zoomScale > filling * 1.05 { return setZoomScale(filling, animated: true) }
            let point = tap.location(in: picture), scale = filling * 2
            let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
            zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2, width: size.width, height: size.height), animated: true)
        }
    }
}
