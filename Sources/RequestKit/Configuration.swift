import Foundation

extension RequestEngine {
    public struct Configuration: Sendable {
        public let baseURL: URL
        public let timeout: TimeInterval
        public let defaultHeaders: [String: String]
        public let encoder: JSONEncoder
        public let decoder: JSONDecoder
        public let authHeaderProvider: (@Sendable () async -> [String: String]?)?
        
        public init(
            baseURL: URL,
            timeout: TimeInterval = 30,
            defaultHeaders: [String: String] = [:],
            encoder: JSONEncoder = JSONEncoder(),
            decoder: JSONDecoder = JSONDecoder(),
            authHeaderProvider: (@Sendable () async -> [String: String]?)? = nil
        ) {
            self.baseURL = baseURL
            self.timeout = timeout
            self.defaultHeaders = defaultHeaders
            self.encoder = encoder
            self.decoder = decoder
            self.authHeaderProvider = authHeaderProvider
        }
    }
}
