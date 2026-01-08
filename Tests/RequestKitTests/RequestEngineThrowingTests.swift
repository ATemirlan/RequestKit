import Foundation
import Testing
import RequestKit

@Suite("Test throwing errors")
struct RequestEngineThrowingTests {
    private let url = URL(string: "https://www.domain.com")!
    
    private let config = RequestEngine.Configuration(
        baseURL: URL(string: "https://www.domain.com")!,
        timeout: 5,
        authHeaderProvider: { ["Authorization": "Bearer token"] }
    )
    
    @Test func invalidBaseURL() async throws {
        let config = RequestEngine.Configuration(
            baseURL: URL(string: "path")!,
            authHeaderProvider: { ["Authorization": "Bearer token"] }
        )
        let requestEngine = RequestEngine(configuration: config)
        
        do {
            try await requestEngine.send(TestGetEndpoint())
            #expect(Bool(false), "Expected throw")
        } catch let error as ApiError {
            guard case .invalidBaseURL = error else {
                #expect(Bool(false), "Expected .invalidBaseURL")
                return
            }
            #expect(Bool(true))
        }
    }
    
    @Test func decodingFailed() async throws {
        let sessionMock = URLSessionMock { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)
            return (Data("{\"id\": \"uuiididid\", \"agee\": 23}".utf8), response!)
        }
        let requestEngine = RequestEngine(session: sessionMock, configuration: config)
        
        do {
            try await requestEngine.send(TestGetEndpoint())
            #expect(Bool(false), "Expected throw")
        } catch let error as ApiError {
            guard case .decodingFailed = error else {
                #expect(Bool(false), "Expected .decodingFailed")
                return
            }
            #expect(Bool(true))
        }
    }
    
    @Test func invalidResponse() async throws {
        let sessionMock = URLSessionMock { request in
            let res = URLResponse(url: request.url!, mimeType: nil, expectedContentLength: 10, textEncodingName: nil)
            return (Data("{}".utf8), res)
        }
        let requestEngine = RequestEngine(session: sessionMock, configuration: config)
        do {
            try await requestEngine.send(TestGetEndpoint())
            #expect(Bool(false), "Expected throw")
        } catch let error as ApiError {
            guard case .invalidResponse = error else {
                #expect(Bool(false), "Expected .invalidResponse, got: \(error)")
                return
            }
            #expect(Bool(true))
        }
    }
    
    @Test func unauthResponse() async throws {
        let sessionMock = URLSessionMock { request in
            let res = HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)
            return (Data("{}".utf8), res!)
        }
        
        let requestEngine = RequestEngine(session: sessionMock, configuration: config)
        
        do {
            try await requestEngine.send(TestGetEndpoint())
            #expect(Bool(false), "Expected throw")
        } catch let error as ApiError {
            guard case .unauthorized(_, let details) = error else {
                #expect(Bool(false), "Expected .unauthorized")
                return
            }
            #expect(details.statusCode == 401)
        }
    }
    
    @Test func networkErrorMapping() async throws {
        let urlError = URLError(.timedOut)
        let session = URLSessionMock { _ in
            throw urlError
        }
        
        let requestEngine = RequestEngine(session: session, configuration: config)

        do {
            try await requestEngine.send(TestGetEndpoint())
            #expect(Bool(false), "Expected throw")
        } catch let error as ApiError {
            guard case .network(let err) = error else {
                #expect(Bool(false), "Expected .network")
                return
            }
            #expect(err == urlError)
        }
    }
}
