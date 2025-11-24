import Foundation

struct ReservationRequest: Encodable {
    let userName: String
    let date: String
    let startTime: String
    let endTime: String
    let purpose: String?
    let isRecurring: Bool
    let recurringEndDate: String?
}

struct ReservationResponse: Decodable {
    let id: String
    let userName: String
    let date: String
    let startTime: String
    let endTime: String
    let purpose: String
    let isRecurring: Bool
    let recurringGroupId: String?
    let recurringEndDate: String?
    let createdAt: String
    let updatedAt: String
}

struct ReservationUpdateRequest: Encodable {
    let userName: String
    let date: String
    let startTime: String
    let endTime: String
    let purpose: String?
}

struct AvailabilityRequest: Encodable {
    let date: String
    let startTime: String
    let endTime: String
}

struct AvailabilityResponse: Decodable {
    let available: Bool
    let conflicts: [ConflictDTO]?
}

struct ConflictDTO: Decodable {
    let reservationId: String
    let startTime: String
    let endTime: String
    let userName: String
}

struct RecurringReservationResponse: Decodable {
    let createdCount: Int
    let skippedCount: Int
    let reservations: [ReservationResponse]
}
