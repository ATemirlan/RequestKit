import RequestKit
import Foundation

struct TestGetEndpoint: Endpoint {
    typealias Body = Empty
    typealias Response = TestModel
    
    let path = "api/v1/tests"
    let method = Method.get
    let additionalHeaders: [String : String] = ["client": "iOS_app"]
    let queryItems = [URLQueryItem(name: "ln", value: "KZ_kz"), URLQueryItem(name: "acc", value: "min")]
    let requireAuth = false
}

struct TestFullGetEmptyEndpoint: Endpoint {
    typealias Body = Empty
    typealias Response = Empty
    
    let path: String = "api/v1/asd"
    let method: RequestKit.Method = .get
    let requireAuth: Bool = true
    let queryItems: [URLQueryItem] = [
        URLQueryItem(name: "ln", value: "KZ_kz"),
        URLQueryItem(name: "sortBy", value: "rateAsc")
    ]
    let additionalHeaders: [String : String] = ["client": "iOS"]
    
    func mapError(statusCode: Int, data: Data?) -> (any Error)? {
        if statusCode == 409 {
            return CustomError.custom
        }
        return nil
    }
}

struct TestPostEndpoint: Endpoint {
    typealias Body = TestModel
    typealias Response = TestModel
    
    let path: String = "api/v1/asd"
    let body: TestModel?
    let method: RequestKit.Method = .post
    let requireAuth: Bool = true
    let queryItems: [URLQueryItem] = [
        URLQueryItem(name: "ln", value: "KZ_kz"),
        URLQueryItem(name: "sortBy", value: "rateAsc")
    ]
    let additionalHeaders: [String : String] = ["client": "iOS"]
    
    func mapError(statusCode: Int, data: Data?) -> (any Error)? {
        if statusCode == 409 {
            return CustomError.custom
        }
        return nil
    }
}

struct AuthAndAdditionalHeaderConflictEndpoint: Endpoint {
    typealias Response = Empty
    typealias Body = Empty
    
    let path: String = "api/v1/asd"
    let method: RequestKit.Method = .get
    let requireAuth: Bool = true
    
    let additionalHeaders: [String : String] = [
        "Authorization": "Bearer fromAdditional",
        "client": "iOS_app"
    ]
}
