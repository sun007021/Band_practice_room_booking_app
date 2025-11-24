import Foundation

extension Date {
    /// 오늘 날짜 (시간은 00:00:00)
    static var today: Date {
        Calendar.current.startOfDay(for: Date())
    }

    /// 내일 날짜
    static var tomorrow: Date {
        Calendar.current.date(byAdding: .day, value: 1, to: today) ?? today
    }

    /// 이번 주 월요일
    static var thisWeekMonday: Date {
        let calendar = Calendar.current
        let today = Date()
        let weekday = calendar.component(.weekday, from: today)
        // weekday: 일요일=1, 월요일=2, ..., 토요일=7
        let daysToSubtract = (weekday == 1) ? 6 : weekday - 2
        return calendar.date(byAdding: .day, value: -daysToSubtract, to: calendar.startOfDay(for: today)) ?? today
    }

    /// 날짜의 시작 시간 (00:00:00)
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    /// 날짜의 끝 시간 (23:59:59)
    var endOfDay: Date {
        var components = DateComponents()
        components.day = 1
        components.second = -1
        return Calendar.current.date(byAdding: components, to: startOfDay) ?? self
    }

    /// 특정 시간으로 날짜 설정
    func settingTime(hour: Int, minute: Int) -> Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: self)
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components) ?? self
    }

    /// 시간만 추출 (HH:mm 형식)
    func timeString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: self)
    }

    /// 날짜 문자열 (yyyy-MM-dd 형식)
    func dateString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }

    /// 날짜 문자열 (M월 d일 E요일 형식)
    func localizedDateString() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 E요일"
        return formatter.string(from: self)
    }

    /// n일 후 날짜
    func addingDays(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }

    /// 같은 날인지 확인
    func isSameDay(as other: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: other)
    }

    /// 오늘인지 확인
    var isToday: Bool {
        Calendar.current.isDateInToday(self)
    }

    /// 과거인지 확인
    var isPast: Bool {
        self < Date()
    }

    /// 주어진 날짜의 주 배열 (월요일~일요일)
    static func weekDates(startingFrom date: Date) -> [Date] {
        let calendar = Calendar.current
        let startOfWeek = calendar.startOfDay(for: date)
        return (0..<7).compactMap { day in
            calendar.date(byAdding: .day, value: day, to: startOfWeek)
        }
    }

    /// 해당 날짜의 운영 시간 슬롯 배열 (30분 단위)
    func timeSlots() -> [Date] {
        let startHour = AppConstants.operatingStartHour
        let endHour = AppConstants.operatingEndHour

        var slots: [Date] = []
        for hour in startHour..<endHour {
            for minute in [0, 30] {
                let slot = self.settingTime(hour: hour, minute: minute)
                slots.append(slot)
            }
        }
        return slots
    }

    /// 시간 차이 (분)
    func minutesUntil(_ other: Date) -> Int {
        let interval = other.timeIntervalSince(self)
        return Int(interval / 60)
    }

    /// 해당 날짜의 운영 시간 슬롯 배열 (1시간 단위, 주간 뷰용)
    func hourSlots() -> [Date] {
        let startHour = AppConstants.operatingStartHour
        let endHour = AppConstants.operatingEndHour

        var slots: [Date] = []
        for hour in startHour..<endHour {
            let slot = self.settingTime(hour: hour, minute: 0)
            slots.append(slot)
        }
        return slots
    }

    /// 주간 범위 문자열 (M월 d일 ~ M월 d일 형식)
    func weekRangeString() -> String {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: self)
        let daysToSubtract = (weekday == 1) ? 6 : weekday - 2

        let monday = calendar.date(byAdding: .day, value: -daysToSubtract, to: calendar.startOfDay(for: self)) ?? self
        let sunday = calendar.date(byAdding: .day, value: 6, to: monday) ?? self

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일"

        return "\(formatter.string(from: monday)) ~ \(formatter.string(from: sunday))"
    }
}

extension DateFormatter {
    /// 24시간 형식 시간 포맷터
    static let time24Hour: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    /// 날짜 포맷터 (yyyy-MM-dd)
    static let dateOnly: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    /// 한국어 날짜 포맷터
    static let koreanDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 E요일"
        return formatter
    }()
}
