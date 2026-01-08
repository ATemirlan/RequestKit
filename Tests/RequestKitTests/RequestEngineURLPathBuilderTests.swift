import Testing
import RequestKit
import Foundation

@Suite("Test url builder")
struct RequestEngineURLPathBuilderTests {
    
    @Test(arguments: [
        ("https://www.domain.com", "api/v1/tests"),
        ("https://www.domain.com/", "api/v1/tests"),
        ("https://www.domain.com/api", "/v1/tests"),
        ("https://www.domain.com/api/", "/v1/tests"),
        ("https://www.domain.com/api/", "///v1/tests"),
        ("https://www.domain.com", " api/v1/tests ")
    ])
    func urlBuild(urlString: String, path: String) async throws {
        let url = URL(string: urlString)!
        let (capture, requestEngine) = try await makeRequestEngine(baseURL: url)
        
        try await requestEngine.send(TEndpoint(path: path, queryItems: [
            .init(name: "ln", value: "KZ_kz"),
            .init(name: "acc", value: "min")
        ]))
        
        let req = await capture.val
        #expect(req?.url!.absoluteString == "https://www.domain.com/api/v1/tests?ln=KZ_kz&acc=min")
    }
    
    @Test(arguments: ["api/v1/tests?", "api/v1/tests#"])
    func urlBuildThrowsInvalidURLComponents(path: String) async throws {
        let url = URL(string: "https://www.domain.com")!
        let (_, requestEngine) = try await makeRequestEngine(baseURL: url)
        
        do {
            try await requestEngine.send(TEndpoint(path: path, queryItems: [
                .init(name: "ln", value: "KZ_kz"),
                .init(name: "acc", value: "min")
            ]))
            #expect(Bool(false), "Expected to throw")
        } catch let error as ApiError {
            guard case .invalidURLComponents = error else {
                #expect(Bool(false), "Expected to throw .invalidURLComponents, got: \(error)")
                return
            }
            #expect(Bool(true))
        }
    }
    
    @Test(arguments: ["https://www.domain.com/api?v=1", "https://www.domain.com/api#v"])
    func urlBuildThrowsInvalidBaseURLWithQueryOrFragment(baseURLString: String) async throws {
        let url = URL(string: baseURLString)!
        let (_, requestEngine) = try await makeRequestEngine(baseURL: url)
        
        do {
            try await requestEngine.send(TEndpoint(path: "v1/tests", queryItems: [
                .init(name: "ln", value: "KZ_kz"),
                .init(name: "acc", value: "min")
            ]))
            #expect(Bool(false), "Expected to throw")
        } catch let error as ApiError {
            guard case .invalidBaseURL = error else {
                #expect(Bool(false), "Expected to throw .invalidURLComponents, got: \(error)")
                return
            }
            #expect(Bool(true))
        }
    }
}

fileprivate struct TEndpoint: Endpoint {
    typealias Response = TestModel
    
    let path: String
    let queryItems: [URLQueryItem]
    let method: RequestKit.Method = .get
}

fileprivate let resModel = TestModel(id: "id123", age: 23)

fileprivate func makeRequestEngine(baseURL: URL) async throws -> (Box<URLRequest>, RequestEngine) {
    let capture = Box<URLRequest>()
    let session = URLSessionMock { req in
        await capture.setVal(req)
        let res = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)
        let data = try JSONEncoder().encode(resModel)
        return (data, res!)
    }
    return (capture, RequestEngine(session: session, configuration: .init(baseURL: baseURL)))
}
