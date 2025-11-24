import Foundation

struct Reservation: Identifiable, Codable, Equatable {
    let id: String
    var userName: String
    var date: Date
    var startTime: Date
    var endTime: Date
    var purpose: String
    var isRecurring: Bool
    var recurringGroupId: UUID?
    var recurringEndDate: Date?

    init(
        id: String = UUID().uuidString,
        userName: String,
        date: Date,
        startTime: Date,
        endTime: Date,
        purpose: String = "",
        isRecurring: Bool = false,
        recurringGroupId: UUID? = nil,
        recurringEndDate: Date? = nil
    ) {
        self.id = id
        self.userName = userName
        self.date = date
        self.startTime = startTime
        self.endTime = endTime
        self.purpose = purpose
        self.isRecurring = isRecurring
        self.recurringGroupId = recurringGroupId
        self.recurringEndDate = recurringEndDate
    }

    func conflictsWith(_ other: Reservation) -> Bool {
        guard Calendar.current.isDate(self.date, inSameDayAs: other.date) else {
            return false
        }
        return self.startTime < other.endTime && self.endTime > other.startTime
    }

    var durationInMinutes: Int {
        let interval = endTime.timeIntervalSince(startTime)
        return Int(interval / 60)
    }

    var durationInHours: Double {
        let interval = endTime.timeIntervalSince(startTime)
        return interval / 3600
    }

    var timeRangeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return "\(formatter.string(from: startTime)) - \(formatter.string(from: endTime))"
    }
}
