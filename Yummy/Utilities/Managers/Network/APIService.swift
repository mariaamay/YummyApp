import Foundation

enum APIError: Error, LocalizedError {
    case urlSessionError(String)
    case serverError(String = "Server error")
    case invalidResponse(String = "Invalid response from server.")
    case decodingError(String = "Error parsing server response.")

    var errorDescription: String? {
        switch self {
        case let .urlSessionError(message),
             let .serverError(message),
             let .invalidResponse(message),
             let .decodingError(message):
            return message
        }
    }
}

protocol Service {
    func makeRequest<T: Codable>(with request: URLRequest, respModel: T.Type, completion: @escaping (T?, APIError?) -> Void)
    func makeRequest<T: Codable>(with request: URLRequest, respModel: T.Type) async throws -> T
}

class APIService: Service {
    let urlSession: URLSession

    init(urlSession: URLSession) {
        self.urlSession = urlSession
    }

    func makeRequest<T: Codable>(
        with request: URLRequest,
        respModel: T.Type,
        completion: @escaping (T?, APIError?) -> Void
    ) {
        urlSession.dataTask(with: request) { data, resp, error in
            do {
                let result: T = try self.parseResponse(data: data, response: resp, error: error)
                completion(result, nil)
            } catch let apiError as APIError {
                completion(nil, apiError)
            } catch {
                completion(nil, .decodingError(error.localizedDescription))
            }
        }.resume()
    }

    func makeRequest<T: Codable>(with request: URLRequest, respModel: T.Type) async throws -> T {
        do {
            let (data, response) = try await urlSession.data(for: request)
            return try parseResponse(data: data, response: response, error: nil)
        } catch let apiError as APIError {
            throw apiError
        } catch {
            throw APIError.urlSessionError(error.localizedDescription)
        }
    }

    private func parseResponse<T: Codable>(data: Data?, response: URLResponse?, error: Error?) throws -> T {
        if let error {
            throw APIError.urlSessionError(error.localizedDescription)
        }

        if let response = response as? HTTPURLResponse {
            if 500 ..< 600 ~= response.statusCode {
                throw APIError.serverError()
            }

            if !(200 ..< 300).contains(response.statusCode) {
                throw APIError.invalidResponse("HTTP \(response.statusCode)")
            }
        }

        guard let data else {
            throw APIError.invalidResponse()
        }

        if let errorResponse = try? JSONDecoder().decode([String: String].self, from: data),
           let detail = errorResponse["detail"]
        {
            throw APIError.serverError(detail)
        }

        if T.self == Data.self, let rawData = data as? T {
            return rawData
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
    }
}
