import Foundation

enum APIEndpoint {
    case fetchReservations(startDate: String, endDate: String)
    case fetchReservation(id: String)
    case createReservation
    case updateReservation(id: String)
    case deleteReservation(id: String)
    case checkAvailability
    case getAvailableSlots(date: String)

    var path: String {
        switch self {
        case .fetchReservations:
            return "/reservations"
        case .fetchReservation(let id):
            return "/reservations/\(id)"
        case .createReservation:
            return "/reservations"
        case .updateReservation(let id):
            return "/reservations/\(id)"
        case .deleteReservation(let id):
            return "/reservations/\(id)"
        case .checkAvailability:
            return "/reservations/availability"
        case .getAvailableSlots:
            return "/timeslots/available"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .fetchReservations, .fetchReservation, .getAvailableSlots:
            return .get
        case .createReservation, .checkAvailability:
            return .post
        case .updateReservation:
            return .put
        case .deleteReservation:
            return .delete
        }
    }

    var queryParameters: [String: String]? {
        switch self {
        case .fetchReservations(let startDate, let endDate):
            return ["startDate": startDate, "endDate": endDate]
        case .getAvailableSlots(let date):
            return ["date": date]
        default:
            return nil
        }
    }

    func buildURL() -> URL? {
        var components = URLComponents(string: APIConfig.current.baseURL + path)
        if let parameters = queryParameters {
            components?.queryItems = parameters.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        return components?.url
    }
}

enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}
