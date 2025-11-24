import Foundation

enum APIConfig {
    static let baseURL = "http://localhost:3000/api/v1"
    static let requestTimeout: TimeInterval = 30
    static let maxRetryCount = 3

    enum Environment {
        case development
        case staging
        case production

        var baseURL: String {
            switch self {
            case .development:
                return "http://localhost:3000/api/v1"
            case .staging:
                return "https://staging-api.rehearsal-room.com/v1"
            case .production:
                return "https://api.rehearsal-room.com/v1"
            }
        }
    }

    static var current: Environment = .development
}
