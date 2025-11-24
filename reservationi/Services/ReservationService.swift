import Foundation

@MainActor
class ReservationService {
    private let repository: ReservationRepositoryProtocol

    init(repository: ReservationRepositoryProtocol) {
        self.repository = repository
    }

    // MARK: - Create

    func createReservation(
        userName: String,
        date: Date,
        startTime: Date,
        endTime: Date,
        purpose: String = ""
    ) async throws -> Reservation {
        try validateTimeRange(startTime: startTime, endTime: endTime)
        try validateDuration(startTime: startTime, endTime: endTime)

        let request = ReservationRequest(
            userName: userName,
            date: date.toISOString(),
            startTime: startTime.toISOString(),
            endTime: endTime.toISOString(),
            purpose: purpose.isEmpty ? nil : purpose,
            isRecurring: false,
            recurringEndDate: nil
        )

        return try await repository.createReservation(request)
    }

    func createRecurringReservation(
        userName: String,
        date: Date,
        startTime: Date,
        endTime: Date,
        purpose: String = "",
        recurringEndDate: Date
    ) async throws -> (createdCount: Int, reservations: [Reservation]) {
        try validateTimeRange(startTime: startTime, endTime: endTime)
        try validateDuration(startTime: startTime, endTime: endTime)

        guard recurringEndDate >= date else {
            throw ReservationError.invalidRecurringEndDate
        }

        let request = ReservationRequest(
            userName: userName,
            date: date.toISOString(),
            startTime: startTime.toISOString(),
            endTime: endTime.toISOString(),
            purpose: purpose.isEmpty ? nil : purpose,
            isRecurring: true,
            recurringEndDate: recurringEndDate.toISOString()
        )

        return try await repository.createRecurringReservation(request)
    }

    // MARK: - Read

    func fetchReservations(for date: Date) async throws -> [Reservation] {
        let startOfDay = date.startOfDay
        let endOfDay = date.endOfDay
        return try await repository.fetchReservations(from: startOfDay, to: endOfDay)
    }

    func fetchReservations(from startDate: Date, to endDate: Date) async throws -> [Reservation] {
        let start = startDate.startOfDay
        let end = endDate.endOfDay
        return try await repository.fetchReservations(from: start, to: end)
    }

    // MARK: - Update

    func updateReservation(
        id: String,
        userName: String,
        date: Date,
        startTime: Date,
        endTime: Date,
        purpose: String
    ) async throws -> Reservation {
        try validateTimeRange(startTime: startTime, endTime: endTime)
        try validateDuration(startTime: startTime, endTime: endTime)

        let request = ReservationUpdateRequest(
            userName: userName,
            date: date.toISOString(),
            startTime: startTime.toISOString(),
            endTime: endTime.toISOString(),
            purpose: purpose.isEmpty ? nil : purpose
        )

        return try await repository.updateReservation(id: id, request: request)
    }

    // MARK: - Delete

    func deleteReservation(id: String) async throws {
        try await repository.deleteReservation(id: id)
    }

    // MARK: - Validation

    func isAvailable(date: Date, startTime: Date, endTime: Date) async throws -> Bool {
        return try await repository.checkAvailability(
            date: date,
            startTime: startTime,
            endTime: endTime
        )
    }

    // MARK: - Private Helpers

    private func validateTimeRange(startTime: Date, endTime: Date) throws {
        guard startTime < endTime else {
            throw ReservationError.invalidTimeRange
        }
    }

    private func validateDuration(startTime: Date, endTime: Date) throws {
        let durationHours = endTime.timeIntervalSince(startTime) / 3600

        guard durationHours >= Double(AppConstants.minReservationHours) else {
            throw ReservationError.durationTooShort
        }

        guard durationHours <= Double(AppConstants.maxReservationHours) else {
            throw ReservationError.durationTooLong
        }
    }
}

// MARK: - Errors

enum ReservationError: LocalizedError {
    case invalidTimeRange
    case durationTooShort
    case durationTooLong
    case notFound
    case invalidRecurringEndDate

    var errorDescription: String? {
        switch self {
        case .invalidTimeRange:
            return "종료 시간이 시작 시간보다 빠릅니다."
        case .durationTooShort:
            return "최소 예약 시간은 \(AppConstants.minReservationHours)시간입니다."
        case .durationTooLong:
            return "최대 예약 시간은 \(AppConstants.maxReservationHours)시간입니다."
        case .notFound:
            return "예약을 찾을 수 없습니다."
        case .invalidRecurringEndDate:
            return "반복 종료 날짜는 시작 날짜 이후여야 합니다."
        }
    }
}

// MARK: - Date Extensions

private extension Date {
    func toISOString() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: self)
    }
}
