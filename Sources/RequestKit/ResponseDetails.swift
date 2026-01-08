import Foundation

public struct ResponseDetails: Sendable, Equatable {
    public let statusCode: Int
    public let headers: [String: String]
    public let url: URL?
}

public struct RawResponse: Sendable {
    public let data: Data
    public let details: ResponseDetails
}
