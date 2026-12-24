import Foundation

/// Hands an engraving picture to the store and returns the address the workshop opens.
///
/// The Storefront API takes no files, so the picture goes through the same form the
/// website uses. The form answers with the stored picture's address; the web cart it
/// creates belongs to a throwaway session and is never used.
struct DesignUploader: Sendable {
    private static let endpoint = URL(string: "https://calapres.com/cart/add.js")!

    func upload(_ design: Engraving.Design, variantID: String) async throws -> URL {
        guard let numericID = variantID.split(separator: "/").last else { throw StorefrontError.unavailable }
        let boundary = "calapres-\(UUID().uuidString)"
        var request = URLRequest(url: Self.endpoint, timeoutInterval: 60)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"id\"\r\n\r\n\(numericID)\r\n".utf8))
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"properties[تصميم الحفر]\"; filename=\"\(safeName(design))\"\r\nContent-Type: \(design.mimeType)\r\n\r\n".utf8))
        body.append(design.data)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))

        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        do {
            let (data, response) = try await session.upload(for: request, from: body)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw StorefrontError.unavailable }
            return try Self.designURL(in: data)
        } catch let error as URLError {
            throw error.code == .notConnectedToInternet ? StorefrontError.offline : StorefrontError.unavailable
        }
    }

    static func designURL(in response: Data) throws -> URL {
        struct Line: Decodable { let properties: [String: String?]? }
        guard let text = try? JSONDecoder().decode(Line.self, from: response).properties?["تصميم الحفر"] ?? nil,
              let url = URL(string: text), url.scheme == "https", url.host?.isEmpty == false
        else { throw StorefrontError.rejected("تعذر تأكيد رفع التصميم. حاول مرة أخرى.") }
        return url
    }

    private func safeName(_ design: Engraving.Design) -> String {
        design.mimeType == "image/png" ? "design.png" : "design.jpg"
    }
}
