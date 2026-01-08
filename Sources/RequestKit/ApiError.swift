import Foundation

public enum ApiError: Error, Sendable {
    case invalidBaseURL(String)
    case invalidURLComponents
    case invalidResponse

    case network(URLError)

    case encodingFailed(underlying: Error)
    case decodingFailed(underlying: Error, data: Data?, details: ResponseDetails)

    case unauthorized(data: Data?, details: ResponseDetails)
    case httpStatus(code: Int, data: Data?, details: ResponseDetails)
    
    case unknown(underlying: Error)
}
