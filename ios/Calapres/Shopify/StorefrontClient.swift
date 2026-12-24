import Foundation

enum StorefrontError: LocalizedError, Equatable {
    case offline
    case unavailable
    case soldOut
    case notEnough
    case rejected(String)

    var errorDescription: String? {
        switch self {
        case .offline: "لا يوجد اتصال بالإنترنت"
        case .unavailable: "المتجر لا يستجيب الآن"
        case .soldOut: "نفد الآن"
        case .notEnough: "لا تتوفر كمية أكبر الآن"
        case .rejected(let message): message
        }
    }
}

/// Talks to the store's public Storefront API. The store allows products, search
/// and carts without a token, so the app carries no key that could leak.
struct StorefrontClient: Sendable {
    static let endpoint = URL(string: "https://unywbe-ub.myshopify.com/api/2026-10/graphql.json")!

    var session: URLSession = .storefront

    func send<Result: Decodable>(_ operation: String, variables: some Encodable & Sendable, as type: Result.Type) async throws -> Result {
        var request = URLRequest(url: Self.endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = try JSONEncoder().encode(Body(query: operation, variables: variables))

        // Reading twice is harmless; writing twice would add a line twice.
        let attempts = operation.hasPrefix("mutation") ? 1 : 3
        var lastError: Error = StorefrontError.unavailable
        for attempt in 0..<attempts {
            if attempt > 0 { try await Task.sleep(for: .milliseconds(400 * attempt)) }
            do {
                return try await perform(request)
            } catch let error as StorefrontError where error == .unavailable {
                lastError = error
            }
        }
        throw lastError
    }

    private func perform<Result: Decodable>(_ request: URLRequest) async throws -> Result {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            if error.code == .cancelled { throw CancellationError() }
            throw [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed].contains(error.code)
                ? StorefrontError.offline : StorefrontError.unavailable
        }
        guard let status = (response as? HTTPURLResponse)?.statusCode, status == 200 else { throw StorefrontError.unavailable }
        guard let envelope = try? JSONDecoder().decode(Envelope<Result>.self, from: data), let result = envelope.data else {
            throw StorefrontError.unavailable
        }
        return result
    }

    private struct Body<Variables: Encodable>: Encodable {
        let query: String
        let variables: Variables
    }

    private struct Envelope<Payload: Decodable>: Decodable {
        let data: Payload?
    }
}

extension URLSession {
    static let storefront: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }()
}
