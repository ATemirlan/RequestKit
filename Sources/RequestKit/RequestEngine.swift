import Foundation

public protocol RequestEngineProtocol: Sendable {
    func sendDetailed<E: Endpoint>(_ endpoint: E) async throws -> RawResponse
    
    func send<E: Endpoint>(_ endpoint: E) async throws -> E.Response
    func send<E: Endpoint>(_ endpoint: E) async throws -> Empty where E.Response == Empty
}

public actor RequestEngine: RequestEngineProtocol {
    private let session: URLSessionProtocol
    private let config: RequestEngine.Configuration
    
    public init(session: URLSessionProtocol = URLSession.shared, configuration: RequestEngine.Configuration) {
        self.session = session
        self.config = configuration
    }
    
    public func sendDetailed<E: Endpoint>(_ endpoint: E) async throws -> RawResponse {
        let request = try await buildRequest(for: endpoint)
        
        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw ApiError.invalidResponse
            }
            return RawResponse(data: data, details: makeDetails(from: httpResponse))
        } catch let urlError as URLError {
            throw ApiError.network(urlError)
        } catch let error as ApiError {
            throw error
        } catch let error as CancellationError {
            throw error
        } catch {
            throw ApiError.unknown(underlying: error)
        }
    }
    
    @discardableResult
    public func send<E: Endpoint>(_ endpoint: E) async throws -> E.Response {
        let raw = try await sendDetailed(endpoint)
        let statusCode = try validateStatusAndMapErrors(endpoint: endpoint, raw: raw)
        
        if statusCode == 204 || statusCode == 205 {
            throw ApiError.decodingFailed(
                underlying: Constants.emptyResponseCorruptedFor204205,
                data: raw.data,
                details: raw.details
            )
        }
        
        guard !raw.data.isEmpty else {
            throw ApiError.decodingFailed(
                underlying: Constants.emptyResponseCorruptedForNonEmptyType,
                data: raw.data,
                details: raw.details
            )
        }
        
        do {
            return try config.decoder.decode(E.Response.self, from: raw.data)
        } catch {
            throw ApiError.decodingFailed(underlying: error, data: raw.data, details: raw.details)
        }
    }
    
    @discardableResult
    public func send<E: Endpoint>(_ endpoint: E) async throws -> Empty where E.Response == Empty {
        let raw = try await sendDetailed(endpoint)
        try validateStatusAndMapErrors(endpoint: endpoint, raw: raw)
        
        return Empty()
    }
}

// MAKR: - HTTP status code validating

extension RequestEngine {
    @discardableResult
    private func validateStatusAndMapErrors<E: Endpoint>(endpoint: E, raw: RawResponse) throws -> Int {
        let statusCode = raw.details.statusCode
        
        if let custom = endpoint.mapError(statusCode: statusCode, data: raw.data) {
            throw custom
        }
        
        if statusCode == 401 {
            throw ApiError.unauthorized(data: raw.data, details: raw.details)
        }
        
        guard (200...299).contains(statusCode) else {
            throw ApiError.httpStatus(code: statusCode, data: raw.data, details: raw.details)
        }
        
        return statusCode
    }
}
    
// MARK: - Request building

extension RequestEngine {
    private func buildRequest<E: Endpoint>(for endpoint: E) async throws -> URLRequest {
        let url = try makeURL(baseURL: config.baseURL, path: endpoint.path, queryItems: endpoint.queryItems)
        
        var request = URLRequest(url: url, timeoutInterval: config.timeout)
        request.httpMethod = endpoint.method.rawValue
        
        var headers = config.defaultHeaders
        for (k, v) in endpoint.additionalHeaders { headers[k] = v }
        
        if endpoint.requireAuth, let auth = await config.authHeaderProvider?() {
            for (k, v) in auth {
                headers[k] = v
            }
        }
        
        if let body = endpoint.body {
            do {
                let data = try config.encoder.encode(body)
                request.httpBody = data
            } catch {
                throw ApiError.encodingFailed(underlying: error)
            }
        }
        
        for (k, v) in headers {
            request.setValue(v, forHTTPHeaderField: k)
        }
        
        return request
    }
}

// MARK: - URL helpers

extension RequestEngine {
    private func makeURL(baseURL: URL, path: String, queryItems: [URLQueryItem]) throws -> URL {
        guard
            let baseComps = URLComponents(url: baseURL, resolvingAgainstBaseURL: false),
            baseComps.scheme != nil,
            baseComps.host != nil
        else {
            throw ApiError.invalidBaseURL(baseURL.absoluteString)
        }

        let endpointPath = path.trimmingCharacters(in: .whitespacesAndNewlines)

        if let absolute = URL(string: endpointPath), absolute.scheme != nil {
            if !queryItems.isEmpty { throw ApiError.invalidURLComponents }
            return absolute
        }

        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw ApiError.invalidURLComponents
        }

        if components.query != nil || components.fragment != nil {
            throw ApiError.invalidBaseURL("baseURL must not contain query or fragment: \(baseURL.absoluteString)")
        }

        components.path = try joinPaths(basePath: components.path, endpointPath: endpointPath)
        components.queryItems = queryItems.isEmpty ? nil : queryItems

        guard let url = components.url else { throw ApiError.invalidURLComponents }
        return url
    }

    private func joinPaths(basePath: String, endpointPath: String) throws -> String {
        let endRaw = endpointPath.trimmingCharacters(in: .whitespacesAndNewlines)

        if endRaw.isEmpty || endRaw == "/" {
            return normalizeBasePath(basePath)
        }

        if endRaw.contains("?") || endRaw.contains("#") {
            throw ApiError.invalidURLComponents
        }

        var end = endRaw
        while end.hasPrefix("/") {
            end.removeFirst()
        }

        var base = normalizeBasePath(basePath)
        while base.hasSuffix("/") { base.removeLast() }

        return base == "/" ? "/" + end : base + "/" + end
    }
    
    private func normalizeBasePath(_ basePath: String) -> String {
        if basePath.isEmpty {
            return "/"
        }
        return basePath.hasPrefix("/") ? basePath : "/" + basePath
    }
}

// MARK: - Response helpers

extension RequestEngine {
    private func makeDetails(from http: HTTPURLResponse) -> ResponseDetails {
        let headers = http.allHeaderFields.reduce(into: [String: String]()) { acc, pair in
            acc[String(describing: pair.key)] = String(describing: pair.value)
        }
        return ResponseDetails(statusCode: http.statusCode, headers: headers, url: http.url)
    }
}

// MARK: - Configuration and constants

extension RequestEngine {
    private enum Constants {
        static let emptyResponseCorruptedFor204205 = DecodingError.dataCorrupted(.init(
            codingPath: [],
            debugDescription: "Empty response (204/205) for non Empty response type."
        ))

        static let emptyResponseCorruptedForNonEmptyType = DecodingError.dataCorrupted(.init(
            codingPath: [],
            debugDescription: "Empty body for non Empty response type."
        ))
    }
}
