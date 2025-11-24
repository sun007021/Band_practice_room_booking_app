import Foundation

protocol ReservationRepositoryProtocol {
    func fetchReservations(from startDate: Date, to endDate: Date) async throws -> [Reservation]
    func fetchReservation(id: String) async throws -> Reservation
    func createReservation(_ request: ReservationRequest) async throws -> Reservation
    func createRecurringReservation(_ request: ReservationRequest) async throws -> (createdCount: Int, reservations: [Reservation])
    func updateReservation(id: String, request: ReservationUpdateRequest) async throws -> Reservation
    func deleteReservation(id: String) async throws
    func checkAvailability(date: Date, startTime: Date, endTime: Date) async throws -> Bool
}
