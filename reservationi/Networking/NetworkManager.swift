import Foundation

@MainActor
class NetworkManager {
    static let shared = NetworkManager()

    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    private init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = APIConfig.requestTimeout
        self.session = URLSession(configuration: configuration)

        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601

        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601
    }

    func request<T: Decodable>(
        endpoint: APIEndpoint,
        body: Encodable? = nil
    ) async throws -> T {
        guard let url = endpoint.buildURL() else {
            throw NetworkError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let body = body {
            request.httpBody = try encoder.encode(body)
        }

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.unknown(NSError(domain: "Invalid response", code: -1))
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                let errorResponse = try? decoder.decode(APIErrorResponse.self, from: data)
                throw NetworkError.from(
                    statusCode: httpResponse.statusCode,
                    message: errorResponse?.message
                )
            }

            let apiResponse = try decoder.decode(APIResponse<T>.self, from: data)

            guard apiResponse.success, let responseData = apiResponse.data else {
                throw NetworkError.serverError(
                    statusCode: httpResponse.statusCode,
                    message: apiResponse.message
                )
            }

            return responseData

        } catch let error as NetworkError {
            throw error
        } catch let error as URLError {
            if error.code == .notConnectedToInternet || error.code == .networkConnectionLost {
                throw NetworkError.noInternetConnection
            } else if error.code == .timedOut {
                throw NetworkError.requestTimeout
            }
            throw NetworkError.unknown(error)
        } catch {
            if error is DecodingError {
                throw NetworkError.decodingError(error)
            }
            throw NetworkError.unknown(error)
        }
    }

    func requestWithoutResponse(
        endpoint: APIEndpoint,
        body: Encodable? = nil
    ) async throws {
        guard let url = endpoint.buildURL() else {
            throw NetworkError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let body = body {
            request.httpBody = try encoder.encode(body)
        }

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.unknown(NSError(domain: "Invalid response", code: -1))
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                let errorResponse = try? decoder.decode(APIErrorResponse.self, from: data)
                throw NetworkError.from(
                    statusCode: httpResponse.statusCode,
                    message: errorResponse?.message
                )
            }

        } catch let error as NetworkError {
            throw error
        } catch let error as URLError {
            if error.code == .notConnectedToInternet || error.code == .networkConnectionLost {
                throw NetworkError.noInternetConnection
            } else if error.code == .timedOut {
                throw NetworkError.requestTimeout
            }
            throw NetworkError.unknown(error)
        } catch {
            throw NetworkError.unknown(error)
        }
    }
}
