import Foundation
import SwiftUI

enum AppConstants {
    // 시간 설정
    static let timeSlotInterval: TimeInterval = 30 * 60 // 30분
    static let minReservationHours = 1
    static let maxReservationHours = 4
    static let operatingStartHour = 9
    static let operatingEndHour = 22

    // UI 설정
    static let timeSlotHeight: CGFloat = 28 // 줄인 높이 (26시간 * 28 = 728pt)
    static let hourSlotHeight: CGFloat = 60 // 주간 뷰 1시간 슬롯 높이
    static let dayViewHeaderHeight: CGFloat = 50
    static let weekViewHeaderHeight: CGFloat = 100
    static let timeColumnWidth: CGFloat = 50
    static let weekDayColumnMinWidth: CGFloat = 45 // 주간 뷰 요일 컬럼 최소 너비
}

// Golden Ratio 기반 파스텔 색상 생성
struct PastelColorGenerator {
    // Golden Ratio Conjugate (황금비의 켤레)
    private static let goldenRatioConjugate: Double = 0.618033988749895

    /// 예약 배열에서 인덱스 기반으로 파스텔 색상 생성
    /// - Parameters:
    ///   - reservations: 시간순으로 정렬된 예약 배열
    ///   - reservation: 색상을 가져올 예약
    /// - Returns: 파스텔 톤의 Color
    static func color(for reservation: Reservation, in reservations: [Reservation]) -> Color {
        guard let index = reservations.firstIndex(where: { $0.id == reservation.id }) else {
            return defaultPastelColor()
        }

        return colorForIndex(index)
    }

    /// 인덱스 기반으로 Golden Ratio를 사용한 파스텔 색상 생성
    /// - Parameter index: 예약 순서 인덱스
    /// - Returns: 파스텔 톤의 Color
    static func colorForIndex(_ index: Int) -> Color {
        // Golden Ratio로 Hue 계산 (0.0 ~ 1.0)
        let hue = (Double(index) * goldenRatioConjugate).truncatingRemainder(dividingBy: 1.0)

        // 파스텔 톤: 낮은 채도(0.4-0.5), 높은 밝기(0.95)
        let saturation = 0.45
        let brightness = 0.95

        return Color(hue: hue, saturation: saturation, brightness: brightness)
    }

    /// 기본 파스텔 색상 (인덱스를 찾을 수 없을 때)
    static func defaultPastelColor() -> Color {
        Color(hue: 0.0, saturation: 0.45, brightness: 0.95)
    }
}
