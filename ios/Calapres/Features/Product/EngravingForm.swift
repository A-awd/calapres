import PhotosUI
import SwiftUI

struct EngravingForm: View {
    @Binding var engraving: Engraving
    let extra: Money?
    @State private var picked: PhotosPickerItem?
    @State private var pictureProblem: String?
    @State private var isReading = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 6) {
                Text("التخصيص").font(.rubik(17, .medium))
                Text(extra.map { "اختياري · +\($0.formatted)" } ?? "اختياري").font(.rubik(14)).foregroundStyle(Palette.engravingLine)
            }
            .foregroundStyle(Palette.engravingInk)
            methods
            switch engraving.method {
            case .none: EmptyView()
            case .upload: upload
            case .text: text
            case .phrase: phrases
            }
        }
        .padding(16)
        .background(Palette.engravingGround.opacity(0.45))
        .animation(.easeInOut(duration: 0.2), value: engraving.method)
        .task(id: picked) { await read() }
    }

    private var methods: some View {
        HStack(spacing: 0) {
            ForEach(Engraving.Method.allCases) { method in
                let isChosen = method == engraving.method
                Button { engraving.method = method } label: {
                    Text(method.title).font(.rubik(15, isChosen ? .medium : .regular))
                        .foregroundStyle(isChosen ? Palette.page : Palette.engravingInk)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(isChosen ? Palette.engravingInk : Palette.page)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
                .accessibilityIdentifier("method-\(method.rawValue)")
            }
        }
        .overlay { Rectangle().stroke(Palette.engravingLine, lineWidth: 1) }
        .sensoryFeedback(.selection, trigger: engraving.method)
    }

    private var upload: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("أرفق صورة لتصميمك أو الشعار الذي تريده.").font(.rubik(15)).foregroundStyle(Palette.engravingInk)
            Text("نقبل جميع التصاميم والثيمات. الصورة المرجعية تعطي أقرب نتيجة لما تريده.").font(.rubik(14)).lineSpacing(5).foregroundStyle(Palette.engravingLine)
            if let design = engraving.design, let image = UIImage(data: design.data) {
                HStack(spacing: 14) {
                    Image(uiImage: image).resizable().scaledToFit().frame(width: 96, height: 96).background(Palette.page).accessibilityLabel("التصميم المرفق")
                    Button("إزالة") { engraving.design = nil; picked = nil }.font(.rubik(15)).underline().foregroundStyle(Palette.accent).frame(minHeight: 44)
                }
            } else {
                PhotosPicker(selection: $picked, matching: .images) {
                    HStack(spacing: 10) {
                        if isReading { ProgressView() } else { Image(systemName: "photo.badge.plus") }
                        Text("اختر صورة من جهازك")
                    }
                    .font(.rubik(16)).foregroundStyle(Palette.engravingInk).frame(maxWidth: .infinity, minHeight: 54).background(Palette.page)
                    .overlay { Rectangle().stroke(Palette.engravingLine, style: StrokeStyle(lineWidth: 1, dash: [5, 4])) }
                }
                .disabled(isReading)
            }
            if let pictureProblem { Text(pictureProblem).font(.rubik(14)).foregroundStyle(Palette.accent) }
        }
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 16) {
            FormField(title: "النص المطلوب حفره", hint: "اسم، حرف أو تاريخ", placeholder: "اكتبه كما تريده بالضبط", text: $engraving.text)
            FormField(title: "اشرح لنا الشكل المطلوب", hint: "(اختياري)", placeholder: "مثال: اسمان معًا، تاريخ مناسبة، أو طريقة ترتيب النص", text: $engraving.shape, lines: 3)
        }
    }

    private var phrases: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Engraving.phraseGroups) { group in
                VStack(alignment: .leading, spacing: 8) {
                    Text(group.occasion).font(.rubik(14)).foregroundStyle(Palette.engravingLine)
                    FlowLayout(spacing: 8) {
                        ForEach(group.phrases) { phrase in
                            let isChosen = engraving.phrase == phrase
                            Button { engraving.phrase = isChosen ? nil : phrase } label: {
                                Text(phrase.text).font(.rubik(15)).foregroundStyle(isChosen ? Palette.page : Palette.engravingInk)
                                    .padding(.horizontal, 14).frame(minHeight: 44).background(isChosen ? Palette.engravingInk : Palette.page)
                                    .overlay { Rectangle().stroke(Palette.engravingLine.opacity(0.6), lineWidth: 1) }
                            }
                            .buttonStyle(.plain).accessibilityAddTraits(isChosen ? .isSelected : [])
                        }
                    }
                }
            }
        }
    }

    private func read() async {
        guard let picked else { return }
        isReading = true
        pictureProblem = nil
        defer { isReading = false }
        let data = try? await picked.loadTransferable(type: Data.self)
        if Task.isCancelled { return }
        guard let data, let design = await DesignPicture.prepare(data) else {
            pictureProblem = "تعذر قراءة الصورة. اختر صورة أخرى."
            self.picked = nil
            return
        }
        engraving.design = design
    }
}

/// Redraws the chosen picture so it fits the store's limit and carries no location data.
enum DesignPicture {
    static func prepare(_ data: Data) async -> Engraving.Design? {
        await Task.detached(priority: .userInitiated) {
            guard let image = UIImage(data: data) else { return nil }
            let longest = max(image.size.width, image.size.height)
            guard longest > 0 else { return nil }
            for limit in [3000.0, 2000.0, 1200.0] {
                let ratio = min(1, limit / longest)
                let size = CGSize(width: max(1, image.size.width * ratio), height: max(1, image.size.height * ratio))
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                format.opaque = true
                let drawn = UIGraphicsImageRenderer(size: size, format: format).image { context in
                    UIColor.white.setFill()
                    context.fill(CGRect(origin: .zero, size: size))
                    image.draw(in: CGRect(origin: .zero, size: size))
                }
                if let jpeg = drawn.jpegData(compressionQuality: 0.9), jpeg.count <= Engraving.maxDesignBytes {
                    return Engraving.Design(fileName: "design.jpg", mimeType: "image/jpeg", data: jpeg)
                }
            }
            return nil
        }.value
    }
}

/// Lays chips out in rows, wrapping like text.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let arranged = rows(for: subviews, width: width)
        let height = arranged.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, arranged.count - 1))
        return CGSize(width: proposal.width ?? arranged.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(for: subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func rows(for subviews: Subviews, width: CGFloat) -> [Row] {
        var rows = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = rows[rows.count - 1].indices.isEmpty ? size.width : rows[rows.count - 1].width + spacing + size.width
            if needed > width, !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row(indices: [index], width: size.width, height: size.height))
            } else {
                rows[rows.count - 1].indices.append(index)
                rows[rows.count - 1].width = needed
                rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
            }
        }
        return rows
    }
}
