import Foundation

public protocol Endpoint: Sendable {
    associatedtype Body: Encodable = Empty
    associatedtype Response: Decodable & Sendable
    
    var path: String { get }
    var method: Method { get }
    var queryItems: [URLQueryItem] { get }
    var additionalHeaders: [String: String] { get }
    var requireAuth: Bool { get }
    var body: Body? { get }
    
    func mapError(statusCode: Int, data: Data?) -> Error?
}

public extension Endpoint {
    var queryItems: [URLQueryItem] { [] }
    var additionalHeaders: [String: String] { [:] }
    var body: Body? { nil }
    var requireAuth: Bool { false }
    
    func mapError(statusCode: Int, data: Data?) -> Error? { nil }
}
