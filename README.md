# RequestKit

Typed networking for Swift Concurrency based on an `Endpoint` protocol.

- `RequestEngine` is an **actor**.
- Works with async/await.
- Supports per-endpoint error mapping via `mapError(statusCode:data:)`.
- Provides both decoded responses (`send`) and raw responses (`sendDetailed`).

## Requirements

- Swift tools version: **6.0**
- iOS: **16+** (see `Package.swift`)

## Installation (Swift Package Manager)

Add the package to your project in Xcode:

1. **File → Add Packages...**
2. Paste the repository URL
3. Add the **RequestKit** product to your target

## Quick start

### 1) Define models

```swift
struct User: Decodable, Sendable {
    let id: String
    let name: String
}
```

### 2) Define an endpoint

```swift
import Foundation
import RequestKit

struct GetUserEndpoint: Endpoint {
    typealias Response = User

    let userId: String

    let path: String = "api/v1/users/\(userId)"
    let method: Method = .get 
    let requireAuth: Bool = true 
    let queryItems: [URLQueryItem] = [] 
}
```

### 3) Create a `RequestEngine`

```swift
import RequestKit

let engine = RequestEngine(
    configuration: .init(
        baseURL: URL(string: "https://example.com")!,
        timeout: 10,
        defaultHeaders: ["Accept": "application/json"],
        authHeaderProvider: {
            ["Authorization": "Bearer <token>"]
        }
    )
)
```

### 4) Send requests

Decoded response:

```swift
let user = try await engine.send(GetUserEndpoint(userId: "123"))
```

Raw response (status code + headers + URL):

```swift
let raw = try await engine.sendDetailed(GetUserEndpoint(userId: "123"))
print(raw.details.statusCode)
```

### Empty responses

If your endpoint returns no body, use `Empty`:

```swift
struct DeleteUser: Endpoint {
    typealias Response = Empty
    let userId: String

    var path: String = "api/v1/users/\(userId)" 
    var method: Method = .delete 
    var requireAuth: Bool = true 
}
```

```swift
try await engine.send(DeleteUser(userId: "123")) // returns Empty
```

## Error handling

`RequestKit` throws `ApiError`:

- `.network(URLError)` for transport errors
- `.invalidBaseURL`, `.invalidURLComponents`, `.invalidResponse`
- `.encodingFailed`, `.decodingFailed`
- `.unauthorized` for 401
- `.httpStatus(code:data:details:)` for non-2xx statuses
- `.unknown(underlying:)` for anything else

Per-endpoint error mapping:

```swift
struct SomeEndpoint: Endpoint {
    typealias Response = User
    var path: String { "api/v1/users/me" }
    var method: Method { .get }

    func mapError(statusCode: Int, data: Data?) -> Error? {
        if statusCode == 409 { return MyDomainError.conflict }
        return nil
    }
}
```

## Testing

`RequestEngine` depends on `URLSessionProtocol`, so you can inject a mock session and capture the `URLRequest` in tests.
