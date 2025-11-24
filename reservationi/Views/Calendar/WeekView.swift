import SwiftUI

struct WeekView: View {
    @Bindable var viewModel: CalendarViewModel
    @State private var showingReservationForm = false
    @State private var selectedTimeSlot: Date?
    @State private var selectedReservation: Reservation?

    var body: some View {
        VStack(spacing: 0) {
            // 시간표
            GeometryReader { geometry in
                ScrollView(.vertical, showsIndicators: true) {
                    ZStack(alignment: .topLeading) {
                        // 배경 그리드
                        weekTableGrid
                            .frame(width: geometry.size.width)

                        // 예약 블록들 (overlay)
                        ForEach(sortedReservations) { reservation in
                            reservationBlock(for: reservation, geometry: geometry)
                        }
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(viewModel.selectedDate.weekRangeString())
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }

            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    viewModel.moveToPrevious()
                } label: {
                    Image(systemName: "chevron.left")
                }
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 12) {
                    Button {
                        viewModel.moveToNext()
                    } label: {
                        Image(systemName: "chevron.right")
                    }

                    Button {
                        showingReservationForm = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
        }
        .sheet(isPresented: $showingReservationForm) {
            ReservationFormView(
                reservationService: viewModel.reservationService,
                initialDate: viewModel.selectedDate
            ) {
                Task {
                    await viewModel.loadReservations()
                }
            }
        }
        .sheet(item: $selectedReservation) { reservation in
            ReservationDetailView(
                reservation: reservation,
                reservationService: viewModel.reservationService,
                onUpdate: {
                    Task {
                        await viewModel.loadReservations()
                    }
                }
            )
        }
        .alert("오류", isPresented: $viewModel.showError) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "알 수 없는 오류가 발생했습니다.")
        }
    }

    // MARK: - Subviews

    private var weekTableGrid: some View {
        VStack(spacing: 0) {
            // 요일 헤더
            weekDayHeader

            // 시간 슬롯 그리드
            HStack(spacing: 0) {
                // 시간 레이블 컬럼
                VStack(spacing: 0) {
                    ForEach(Array(hourSlots.enumerated()), id: \.element) { index, hour in
                        ZStack(alignment: .topTrailing) {
                            Color.clear
                            Text(hour.timeString())
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .padding(.trailing, 4)
                                .offset(y: -6)
                        }
                        .frame(width: AppConstants.timeColumnWidth, height: AppConstants.hourSlotHeight)
                        .overlay(alignment: .bottom) {
                            Divider()
                                .background(Color(.systemGray4))
                        }
                    }
                }

                // 세로 구분선
                Divider()
                    .background(Color(.systemGray4))

                // 7개의 요일 컬럼
                ForEach(weekDates, id: \.self) { date in
                    dayColumn(for: date)
                }
            }
        }
    }

    private var weekDayHeader: some View {
        HStack(spacing: 0) {
            // 왼쪽 상단 빈 공간
            Color.clear
                .frame(width: AppConstants.timeColumnWidth)

            Divider()
                .background(Color(.systemGray4))

            // 요일 헤더
            ForEach(weekDates, id: \.self) { date in
                VStack(spacing: 2) {
                    Text(dayOfWeekString(for: date))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)

                    Text("\(Calendar.current.component(.day, from: date))")
                        .font(.system(size: 14, weight: date.isToday ? .bold : .regular))
                        .foregroundStyle(date.isToday ? .blue : .primary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .overlay(alignment: .trailing) {
                    if date != weekDates.last {
                        Divider()
                            .background(Color(.systemGray5))
                    }
                }
            }
        }
        .background(Color(.systemGray6).opacity(0.5))
        .overlay(alignment: .bottom) {
            Divider()
                .background(Color(.systemGray4))
        }
    }

    private func dayColumn(for date: Date) -> some View {
        VStack(spacing: 0) {
            ForEach(hourSlots, id: \.self) { hour in
                Button {
                    handleTimeSlotTap(date: date, hour: hour)
                } label: {
                    Color.clear
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .frame(height: AppConstants.hourSlotHeight)
                .overlay(alignment: .bottom) {
                    Divider()
                        .background(Color(.systemGray5))
                }
            }
        }
        .overlay(alignment: .trailing) {
            if date != weekDates.last {
                Divider()
                    .background(Color(.systemGray5))
            }
        }
    }

    private func reservationBlock(for reservation: Reservation, geometry: GeometryProxy) -> some View {
        let columnWidth = calculateColumnWidth(screenWidth: geometry.size.width)
        let dayIndex = weekDates.firstIndex(where: { $0.isSameDay(as: reservation.date) }) ?? 0
        let xOffset = AppConstants.timeColumnWidth + 1 + (CGFloat(dayIndex) * columnWidth)
        let yOffset = calculateYOffset(for: reservation) + 44 // 헤더 높이 추가
        let height = calculateHeight(for: reservation)
        let color = PastelColorGenerator.color(for: reservation, in: sortedReservations)

        return Button {
            selectedReservation = reservation
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                Text(reservation.userName)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                HStack(spacing: 2) {
                    Text(reservation.timeRangeString)
                        .font(.system(size: 7))
                        .foregroundStyle(.secondary)

                    if reservation.isRecurring {
                        Image(systemName: "repeat")
                            .font(.system(size: 6))
                            .foregroundStyle(.blue)
                    }
                }

                if !reservation.purpose.isEmpty && height > 35 {
                    Text(reservation.purpose)
                        .font(.system(size: 7))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 3)
            .padding(.vertical, 2)
            .frame(width: columnWidth - 4, height: height - 2, alignment: .leading)
            .background(color.opacity(0.4))
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .stroke(color.opacity(0.7), lineWidth: 1)
            )
            .cornerRadius(3)
        }
        .buttonStyle(.plain)
        .offset(x: xOffset + 2, y: yOffset + 1)
    }

    // MARK: - Computed Properties

    private var weekDates: [Date] {
        let calendar = Calendar.current
        let weekday = calendar.component(.weekday, from: viewModel.selectedDate)
        let daysToSubtract = (weekday == 1) ? 6 : weekday - 2

        let monday = calendar.date(byAdding: .day, value: -daysToSubtract, to: calendar.startOfDay(for: viewModel.selectedDate)) ?? viewModel.selectedDate

        return (0..<7).compactMap { day in
            calendar.date(byAdding: .day, value: day, to: monday)
        }
    }

    private var hourSlots: [Date] {
        Date.today.hourSlots()
    }

    private var sortedReservations: [Reservation] {
        let weekStart = weekDates.first ?? viewModel.selectedDate
        let weekEnd = weekDates.last?.endOfDay ?? viewModel.selectedDate

        return viewModel.reservations
            .filter { reservation in
                reservation.date >= weekStart && reservation.date <= weekEnd
            }
            .sorted { $0.startTime < $1.startTime }
    }

    // MARK: - Methods

    private func handleTimeSlotTap(date: Date, hour: Date) {
        let tappedTime = date.settingTime(
            hour: Calendar.current.component(.hour, from: hour),
            minute: 0
        )

        if let reservation = viewModel.reservation(at: tappedTime) {
            selectedReservation = reservation
        } else {
            selectedTimeSlot = tappedTime
            showingReservationForm = true
        }
    }

    private func dayOfWeekString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "E"
        return formatter.string(from: date)
    }

    private func calculateColumnWidth(screenWidth: CGFloat) -> CGFloat {
        let availableWidth = screenWidth - AppConstants.timeColumnWidth - 1
        return availableWidth / 7.0
    }

    private func calculateYOffset(for reservation: Reservation) -> CGFloat {
        let calendar = Calendar.current
        let startHour = calendar.component(.hour, from: reservation.startTime)
        let startMinute = calendar.component(.minute, from: reservation.startTime)

        let hourIndex = startHour - AppConstants.operatingStartHour
        let minuteFraction = CGFloat(startMinute) / 60.0

        return (CGFloat(hourIndex) + minuteFraction) * AppConstants.hourSlotHeight
    }

    private func calculateHeight(for reservation: Reservation) -> CGFloat {
        let durationMinutes = reservation.durationInMinutes
        let hours = CGFloat(durationMinutes) / 60.0
        return hours * AppConstants.hourSlotHeight
    }
}

