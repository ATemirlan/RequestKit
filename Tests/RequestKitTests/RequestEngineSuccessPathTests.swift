import Testing
import Foundation
import RequestKit

@Suite("Test success path")
struct RequestEngineSuccessPathTest {
    private let url = URL(string: "https://www.domain.com")!
    
    private let config = RequestEngine.Configuration(
        baseURL: URL(string: "https://www.domain.com")!,
        timeout: 5,
        authHeaderProvider: { ["Authorization": "Bearer token"] }
    )
    
    @Test func successPath() async throws {
        let capturedRequest = Box<URLRequest>()
        let requestModel = TestModel(id: "id123", age: 23)
        let responseModel = TestModel(id: "id456", age: 26)
        
        let session = URLSessionMock { req in
            await capturedRequest.setVal(req)
            let data = try JSONEncoder().encode(responseModel)
            return (data, HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let requestEngine = RequestEngine(session: session, configuration: config)
        let res = try await requestEngine.send(TestPostEndpoint(body: requestModel))
        
        #expect(res == responseModel)
        
        let request = await capturedRequest.val
        #expect(request != nil)
        let model = try JSONDecoder().decode(TestModel.self, from: request!.httpBody!)
        #expect(model == requestModel)
    }
    
    @Test func noContentWithEmptySucceeds() async throws {
        let session = URLSessionMock { req in
            let res = HTTPURLResponse(url: req.url!, statusCode: 204, httpVersion: nil, headerFields: nil)!
            return (Data(), res)
        }

        let requestEngine = RequestEngine(session: session, configuration: config)
        try await requestEngine.send(TestFullGetEmptyEndpoint())
    }

    @Test func noContentWithModelThrows() async throws {
        let session = URLSessionMock { req in
            let res = HTTPURLResponse(url: req.url!, statusCode: 204, httpVersion: nil, headerFields: nil)!
            return (Data(), res)
        }

        let requestEngine = RequestEngine(session: session, configuration: config)
        
        do {
            try await requestEngine.send(TestGetEndpoint())
            #expect(Bool(false), "Expected to throw")
        } catch let error as ApiError {
            guard case .decodingFailed(_, _, let details) = error else {
                #expect(Bool(false), "Expected .decodingFailed")
                return
            }
            #expect(details.statusCode == 204)
        }
    }
}
