import Foundation
import SwiftUI

@MainActor
@Observable
class CalendarViewModel {
    let reservationService: ReservationService

    var selectedDate: Date = .today
    var viewMode: CalendarViewMode = .day
    var reservations: [Reservation] = []
    var errorMessage: String?
    var showError: Bool = false
    var isLoading: Bool = false

    // MARK: - Initialization

    init(reservationService: ReservationService) {
        self.reservationService = reservationService
        Task {
            await loadReservations()
        }
    }

    // MARK: - Public Methods

    func loadReservations() async {
        isLoading = true
        defer { isLoading = false }

        do {
            switch viewMode {
            case .day:
                reservations = try await reservationService.fetchReservations(for: selectedDate)
            case .week:
                let calendar = Calendar.current
                let weekday = calendar.component(.weekday, from: selectedDate)
                let daysToSubtract = (weekday == 1) ? 6 : weekday - 2
                let weekStart = calendar.date(byAdding: .day, value: -daysToSubtract, to: calendar.startOfDay(for: selectedDate)) ?? selectedDate
                let weekEnd = weekStart.addingDays(6)
                reservations = try await reservationService.fetchReservations(from: weekStart, to: weekEnd)
            }
        } catch {
            handleError(error)
        }
    }

    func selectDate(_ date: Date) {
        selectedDate = date
        Task {
            await loadReservations()
        }
    }

    func moveToPrevious() {
        switch viewMode {
        case .day:
            selectedDate = selectedDate.addingDays(-1)
        case .week:
            selectedDate = selectedDate.addingDays(-7)
        }
        Task {
            await loadReservations()
        }
    }

    func moveToNext() {
        switch viewMode {
        case .day:
            selectedDate = selectedDate.addingDays(1)
        case .week:
            selectedDate = selectedDate.addingDays(7)
        }
        Task {
            await loadReservations()
        }
    }

    func moveToToday() {
        selectedDate = .today
        Task {
            await loadReservations()
        }
    }

    func setViewMode(_ mode: CalendarViewMode) {
        viewMode = mode
        Task {
            await loadReservations()
        }
    }

    func hasReservation(at time: Date) -> Bool {
        reservations.contains { reservation in
            time >= reservation.startTime && time < reservation.endTime
        }
    }

    func reservation(at time: Date) -> Reservation? {
        reservations.first { reservation in
            time >= reservation.startTime && time < reservation.endTime
        }
    }

    func deleteReservation(_ reservation: Reservation) {
        Task {
            do {
                try await reservationService.deleteReservation(id: reservation.id)
                await loadReservations()
            } catch {
                handleError(error)
            }
        }
    }

    func reservations(for date: Date) -> [Reservation] {
        reservations.filter { $0.date.isSameDay(as: date) }
    }

    // MARK: - Private Methods

    private func handleError(_ error: Error) {
        if let reservationError = error as? ReservationError {
            errorMessage = reservationError.errorDescription
        } else if let networkError = error as? NetworkError {
            errorMessage = networkError.errorDescription
        } else {
            errorMessage = error.localizedDescription
        }
        showError = true
    }
}

// MARK: - Supporting Types

enum CalendarViewMode {
    case day
    case week

    var title: String {
        switch self {
        case .day:
            return "일간"
        case .week:
            return "주간"
        }
    }
}
