import Foundation

@MainActor
class ReservationRepository: ReservationRepositoryProtocol {
    private let networkManager: NetworkManager

    init(networkManager: NetworkManager = .shared) {
        self.networkManager = networkManager
    }

    func fetchReservations(from startDate: Date, to endDate: Date) async throws -> [Reservation] {
        let startDateString = startDate.toISOString()
        let endDateString = endDate.toISOString()

        let responses: [ReservationResponse] = try await networkManager.request(
            endpoint: .fetchReservations(startDate: startDateString, endDate: endDateString)
        )

        return responses.map { $0.toDomain() }
    }

    func fetchReservation(id: String) async throws -> Reservation {
        let response: ReservationResponse = try await networkManager.request(
            endpoint: .fetchReservation(id: id)
        )

        return response.toDomain()
    }

    func createReservation(_ request: ReservationRequest) async throws -> Reservation {
        let response: ReservationResponse = try await networkManager.request(
            endpoint: .createReservation,
            body: request
        )

        return response.toDomain()
    }

    func createRecurringReservation(_ request: ReservationRequest) async throws -> (createdCount: Int, reservations: [Reservation]) {
        let response: RecurringReservationResponse = try await networkManager.request(
            endpoint: .createReservation,
            body: request
        )

        let reservations = response.reservations.map { $0.toDomain() }
        return (response.createdCount, reservations)
    }

    func updateReservation(id: String, request: ReservationUpdateRequest) async throws -> Reservation {
        let response: ReservationResponse = try await networkManager.request(
            endpoint: .updateReservation(id: id),
            body: request
        )

        return response.toDomain()
    }

    func deleteReservation(id: String) async throws {
        try await networkManager.requestWithoutResponse(
            endpoint: .deleteReservation(id: id)
        )
    }

    func checkAvailability(date: Date, startTime: Date, endTime: Date) async throws -> Bool {
        let request = AvailabilityRequest(
            date: date.toISOString(),
            startTime: startTime.toISOString(),
            endTime: endTime.toISOString()
        )

        let response: AvailabilityResponse = try await networkManager.request(
            endpoint: .checkAvailability,
            body: request
        )

        return response.available
    }
}

// MARK: - Mapping Extensions

private extension ReservationResponse {
    func toDomain() -> Reservation {
        let dateFormatter = ISO8601DateFormatter()

        return Reservation(
            id: id,
            userName: userName,
            date: dateFormatter.date(from: date) ?? Date(),
            startTime: dateFormatter.date(from: startTime) ?? Date(),
            endTime: dateFormatter.date(from: endTime) ?? Date(),
            purpose: purpose,
            isRecurring: isRecurring,
            recurringGroupId: recurringGroupId != nil ? UUID(uuidString: recurringGroupId!) : nil,
            recurringEndDate: recurringEndDate != nil ? dateFormatter.date(from: recurringEndDate!) : nil
        )
    }
}

private extension Date {
    func toISOString() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: self)
    }
}
