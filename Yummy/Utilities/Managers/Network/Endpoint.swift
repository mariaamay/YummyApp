import Foundation

enum Endpoint {
    case getBurgers(url: String = Constants.burgersPath)
    case getCategory(MenuCategory)

    var request: URLRequest? {
        guard let url = url else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = httpMethod
        request.httpBody = httpBody
        request.addValues(for: self)
        return request
    }

    private var url: URL? {
        var components = URLComponents()
        components.scheme = Constants.scheme
        components.host = Constants.baseURL
        components.path = path
        components.queryItems = queryItems
        return components.url
    }

    private var path: String {
        switch self {
        case let .getBurgers(url):
            return url
        case let .getCategory(category):
            return category.path
        }
    }

    private var queryItems: [URLQueryItem] {
        switch self {
        case .getBurgers:
            return []
        case .getCategory:
            return []
        }
    }

    private var httpMethod: String {
        switch self {
        case .getBurgers:
            return HTTP.Method.get.rawValue
        case .getCategory:
            return HTTP.Method.get.rawValue
        }
    }

    private var httpBody: Data? {
        return nil
    }
}

extension URLRequest {
    mutating func addValues(for endpoint: Endpoint) {
        switch endpoint {
        default:
            setValue("*/*", forHTTPHeaderField: "Accept")
            setValue("gzip, deflate, br", forHTTPHeaderField: "Accept-Encoding")
            setValue("keep-alive", forHTTPHeaderField: "Connection")
            setValue("YourApp/1.0", forHTTPHeaderField: "User-Agent")
            setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
    }
}
