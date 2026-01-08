import Foundation
import RequestKit
import Testing

@Suite("Test building http request")
struct RequestEngineHTTPBuildTest {
    private let url = URL(string: "https://www.domain.com")!
    
    private let config = RequestEngine.Configuration(
        baseURL: URL(string: "https://www.domain.com")!,
        timeout: 5,
        authHeaderProvider: { ["Authorization": "Bearer token"] }
    )
    
    @Test func urlRequestBuilder() async throws {
        let capturedRequest = Box<URLRequest>()
        
        let session = URLSessionMock { request in
            await capturedRequest.setVal(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 204, httpVersion: nil, headerFields: nil)
            return (Data(), response!)
        }
        let requestEngine = RequestEngine(session: session, configuration: config)
        let endpoint = TestFullGetEmptyEndpoint()
        try await requestEngine.send(endpoint)
        
        let req = await capturedRequest.val
        
        #expect(req != nil)
        #expect(req!.url?.absoluteString == "https://www.domain.com/api/v1/asd?ln=KZ_kz&sortBy=rateAsc")
        #expect(req!.allHTTPHeaderFields!["Authorization"] == "Bearer token")
        #expect(req!.httpMethod == "GET")
        #expect(req!.timeoutInterval == 5)
    }
    
    @Test func mapError() async throws {
        let session = URLSessionMock { req in
            let res = HTTPURLResponse(url: req.url!, statusCode: 409, httpVersion: nil, headerFields: nil)
            return (Data(), res!)
        }
        let requestEngine = RequestEngine(session: session, configuration: config)
        
        await #expect(throws: CustomError.custom) {
            try await requestEngine.send(TestFullGetEmptyEndpoint())
        }
    }
    
    @Test func mapErrorNil() async throws {
        let data = Data()
        let session = URLSessionMock { req in
            let res = HTTPURLResponse(url: req.url!, statusCode: 404, httpVersion: nil, headerFields: nil)
            return (data, res!)
        }
        let requestEngine = RequestEngine(session: session, configuration: config)
        
        do {
            try await requestEngine.send(TestFullGetEmptyEndpoint())
            #expect(Bool(false), "Expected Apto throw 404")
        } catch let error as ApiError {
            guard case .httpStatus(let code, let returnData, let details) = error else {
                #expect(Bool(false), "Expected ApiError.httpStatus, got: \(error)")
                return
            }
            #expect(code == 404)
            #expect(details.statusCode == 404)
            #expect(returnData == data)
        }
    }
    
    @Test("authHeaderProvider is NOT called when requireAuth == false")
    func authProviderNotCalled() async throws {
        let called = Box<Bool>()
        await called.setVal(false)
        
        let captured = Box<URLRequest>()
        
        let session = URLSessionMock { req in
            await captured.setVal(req)
            let res = HTTPURLResponse(url: req.url!, statusCode: 201, httpVersion: nil, headerFields: nil)!
            let data = try JSONEncoder().encode(TestModel(id: "id123", age: 23))
            return (data, res)
        }
        
        let configuration = RequestEngine.Configuration(baseURL: url, authHeaderProvider: {
            await called.setVal(true)
            return ["Authorization": "Bearer token"]
        })
        let requestEngine = RequestEngine(session: session, configuration: configuration)
        
        try await requestEngine.send(TestGetEndpoint())
        
        #expect(await called.val == false)
        
        let req = await captured.val
        #expect(req != nil)
        #expect(req!.allHTTPHeaderFields?["Authorization"] == nil)
        #expect(req!.allHTTPHeaderFields?["client"] == "iOS_app")
    }
    
    @Test("additionalHeaders does not override authHeaderProvider for same key")
    func additionalHeadersDoesNotOverrideAuthProvider() async throws {
        let captured = Box<URLRequest>()
        
        let session = URLSessionMock { req in
            await captured.setVal(req)
            let res = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (Data(), res)
        }
        
        let configuration = RequestEngine.Configuration(
            baseURL: url,
            authHeaderProvider: { ["Authorization": "Bearer fromAuthProvider"] }
        )
        let requestEngine = RequestEngine(session: session, configuration: configuration)
        
        try await requestEngine.send(AuthAndAdditionalHeaderConflictEndpoint())
        
        let req = await captured.val
        #expect(req != nil)
        #expect(req!.allHTTPHeaderFields?["Authorization"] == "Bearer fromAuthProvider")
        #expect(req!.allHTTPHeaderFields?["client"] == "iOS_app")
    }
}
