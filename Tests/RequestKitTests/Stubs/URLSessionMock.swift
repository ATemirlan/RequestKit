import RequestKit
import Foundation

public struct URLSessionMock: URLSessionProtocol {
    public var handler: @Sendable (URLRequest) async throws -> (Data, URLResponse)
    
    public init(handler: @escaping @Sendable (URLRequest) async throws -> (Data, URLResponse)) {
        self.handler = handler
    }
    
    public func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await handler(request)
    }
}
