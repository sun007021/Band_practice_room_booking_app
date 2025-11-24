import Foundation
import SwiftUI

@MainActor
@Observable
class ReservationFormViewModel {
    private let reservationService: ReservationService
    private var existingReservation: Reservation?

    var userName: String = ""
    var selectedDate: Date = .today
    var startTime: Date = Date().settingTime(hour: 14, minute: 0)
    var endTime: Date = Date().settingTime(hour: 16, minute: 0)
    var purpose: String = ""
    var isRecurring: Bool = false
    var recurringEndDate: Date = Calendar.current.date(byAdding: .month, value: 3, to: Date()) ?? Date()
    var errorMessage: String?
    var showError: Bool = false
    var isSaving: Bool = false
    var recurringResultMessage: String?
    var showRecurringResult: Bool = false

    var isEditMode: Bool {
        existingReservation != nil
    }

    // MARK: - Computed Properties

    var isValid: Bool {
        !userName.trimmingCharacters(in: .whitespaces).isEmpty &&
        startTime < endTime
    }

    var estimatedDuration: String {
        let hours = endTime.timeIntervalSince(startTime) / 3600
        if hours < 1 {
            let minutes = Int(hours * 60)
            return "\(minutes)분"
        } else if hours.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(hours))시간"
        } else {
            let wholeHours = Int(hours)
            let minutes = Int((hours - Double(wholeHours)) * 60)
            return "\(wholeHours)시간 \(minutes)분"
        }
    }

    // MARK: - Initialization

    init(reservationService: ReservationService, reservation: Reservation? = nil, initialDate: Date? = nil, initialStartTime: Date? = nil) {
        self.reservationService = reservationService
        self.existingReservation = reservation

        if let reservation = reservation {
            self.userName = reservation.userName
            self.selectedDate = reservation.date
            self.startTime = reservation.startTime
            self.endTime = reservation.endTime
            self.purpose = reservation.purpose
        } else {
            if let initialDate = initialDate {
                self.selectedDate = initialDate
            }
            if let initialStartTime = initialStartTime {
                self.startTime = initialStartTime
                self.endTime = Calendar.current.date(byAdding: .hour, value: 2, to: initialStartTime) ?? initialStartTime
            }
        }
    }

    // MARK: - Public Methods

    func save() async throws {
        guard isValid else {
            throw ValidationError.invalidInput
        }

        isSaving = true
        defer { isSaving = false }

        do {
            if let existing = existingReservation {
                _ = try await reservationService.updateReservation(
                    id: existing.id,
                    userName: userName,
                    date: selectedDate,
                    startTime: startTime,
                    endTime: endTime,
                    purpose: purpose
                )
            } else {
                if isRecurring {
                    let result = try await reservationService.createRecurringReservation(
                        userName: userName,
                        date: selectedDate,
                        startTime: startTime,
                        endTime: endTime,
                        purpose: purpose,
                        recurringEndDate: recurringEndDate
                    )

                    recurringResultMessage = "\(result.createdCount)개의 반복 예약이 생성되었습니다."
                    showRecurringResult = true
                } else {
                    _ = try await reservationService.createReservation(
                        userName: userName,
                        date: selectedDate,
                        startTime: startTime,
                        endTime: endTime,
                        purpose: purpose
                    )
                }
            }
        } catch {
            handleError(error)
            throw error
        }
    }

    func adjustTimeTo30MinuteInterval(_ date: Date) -> Date {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)

        guard let minute = components.minute else { return date }

        let adjustedMinute: Int
        if minute < 15 {
            adjustedMinute = 0
        } else if minute < 45 {
            adjustedMinute = 30
        } else {
            adjustedMinute = 0
            return calendar.date(byAdding: .hour, value: 1, to: date.settingTime(hour: components.hour ?? 0, minute: 0)) ?? date
        }

        return date.settingTime(hour: components.hour ?? 0, minute: adjustedMinute)
    }

    func updateStartTime(_ newTime: Date) {
        startTime = adjustTimeTo30MinuteInterval(newTime)

        if endTime <= startTime {
            endTime = Calendar.current.date(byAdding: .hour, value: 1, to: startTime) ?? startTime
        }
    }

    func updateEndTime(_ newTime: Date) {
        endTime = adjustTimeTo30MinuteInterval(newTime)

        if endTime <= startTime {
            errorMessage = "종료 시간은 시작 시간보다 늦어야 합니다."
            showError = true
            endTime = Calendar.current.date(byAdding: .hour, value: 1, to: startTime) ?? startTime
        }
    }

    func reset() {
        userName = ""
        selectedDate = .today
        startTime = Date().settingTime(hour: 14, minute: 0)
        endTime = Date().settingTime(hour: 16, minute: 0)
        purpose = ""
        errorMessage = nil
        showError = false
    }

    // MARK: - Private Methods

    private func handleError(_ error: Error) {
        if let reservationError = error as? ReservationError {
            errorMessage = reservationError.errorDescription
        } else if let validationError = error as? ValidationError {
            errorMessage = validationError.errorDescription
        } else if let networkError = error as? NetworkError {
            errorMessage = networkError.errorDescription
        } else {
            errorMessage = error.localizedDescription
        }
        showError = true
    }
}

// MARK: - Supporting Types

enum ValidationError: LocalizedError {
    case invalidInput
    case emptyUserName

    var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "입력한 정보를 확인해주세요."
        case .emptyUserName:
            return "예약자 이름을 입력해주세요."
        }
    }
}
