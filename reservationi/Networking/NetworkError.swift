import Foundation

enum NetworkError: LocalizedError {
    case invalidURL
    case noInternetConnection
    case requestTimeout
    case serverError(statusCode: Int, message: String?)
    case decodingError(Error)
    case unknown(Error)
    case conflict(message: String)
    case notFound(message: String)
    case badRequest(message: String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "잘못된 URL입니다."
        case .noInternetConnection:
            return "인터넷 연결을 확인해주세요."
        case .requestTimeout:
            return "요청 시간이 초과되었습니다."
        case .serverError(let statusCode, let message):
            return message ?? "서버 오류가 발생했습니다. (코드: \(statusCode))"
        case .decodingError:
            return "데이터 처리 중 오류가 발생했습니다."
        case .unknown(let error):
            return "알 수 없는 오류가 발생했습니다: \(error.localizedDescription)"
        case .conflict(let message):
            return message
        case .notFound(let message):
            return message
        case .badRequest(let message):
            return message
        }
    }

    static func from(statusCode: Int, message: String?) -> NetworkError {
        switch statusCode {
        case 400:
            return .badRequest(message: message ?? "잘못된 요청입니다.")
        case 404:
            return .notFound(message: message ?? "요청한 데이터를 찾을 수 없습니다.")
        case 409:
            return .conflict(message: message ?? "시간이 겹치는 예약이 있습니다.")
        case 500...599:
            return .serverError(statusCode: statusCode, message: message)
        default:
            return .serverError(statusCode: statusCode, message: message)
        }
    }
}
