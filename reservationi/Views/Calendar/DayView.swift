import SwiftUI

struct DayView: View {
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
                        timeTableGrid
                            .frame(width: geometry.size.width)

                        // 예약 블록들 (overlay)
                        ForEach(sortedReservations) { reservation in
                            reservationBlock(for: reservation, width: geometry.size.width)
                        }
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 0) {
                    Text(viewModel.selectedDate.localizedDateString())
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    if viewModel.selectedDate.isToday {
                        Text("오늘")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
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
                initialDate: viewModel.selectedDate,
                initialStartTime: selectedTimeSlot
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

    private var timeTableGrid: some View {
        VStack(spacing: 0) {
            ForEach(Array(timeSlots.enumerated()), id: \.element) { index, timeSlot in
                HStack(spacing: 0) {
                    // 시간 레이블
                    ZStack(alignment: .topTrailing) {
                        Color.clear
                        if shouldShowTimeLabel(for: timeSlot) {
                            Text(timeSlot.timeString())
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(.secondary)
                                .padding(.trailing, 4)
                                .offset(y: -6)
                        }
                    }
                    .frame(width: AppConstants.timeColumnWidth)

                    // 세로 구분선
                    Divider()
                        .background(Color(.systemGray4))

                    // 빈 슬롯 (터치 영역)
                    Button {
                        handleTimeSlotTap(timeSlot)
                    } label: {
                        Color.clear
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .overlay(alignment: .bottom) {
                        Divider()
                            .background(Color(.systemGray5))
                    }
                }
                .frame(height: AppConstants.timeSlotHeight)
            }
        }
    }

    private func reservationBlock(for reservation: Reservation, width: CGFloat) -> some View {
        let yOffset = calculateYOffset(for: reservation)
        let height = calculateHeight(for: reservation)
        let contentWidth = width - AppConstants.timeColumnWidth - 1 // 시간 컬럼 + 구분선 제외
        let color = PastelColorGenerator.color(for: reservation, in: sortedReservations)

        return Button {
            selectedReservation = reservation
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 3) {
                    Text(reservation.userName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.primary)

                    if reservation.isRecurring {
                        Image(systemName: "repeat")
                            .font(.system(size: 9))
                            .foregroundStyle(.blue)
                    }
                }

                Text(reservation.timeRangeString)
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)

                if !reservation.purpose.isEmpty && height > 50 {
                    Text(reservation.purpose)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .frame(width: contentWidth - 4, height: height - 2, alignment: .leading)
            .background(color.opacity(0.4))
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(color.opacity(0.7), lineWidth: 1.5)
            )
            .cornerRadius(4)
        }
        .buttonStyle(.plain)
        .offset(x: AppConstants.timeColumnWidth + 1 + 2, y: yOffset + 1)
    }

    // MARK: - Computed Properties

    private var timeSlots: [Date] {
        viewModel.selectedDate.timeSlots()
    }

    private var sortedReservations: [Reservation] {
        viewModel.reservations(for: viewModel.selectedDate)
            .sorted { $0.startTime < $1.startTime }
    }

    // MARK: - Methods

    private func handleTimeSlotTap(_ timeSlot: Date) {
        if let reservation = viewModel.reservation(at: timeSlot) {
            selectedReservation = reservation
        } else {
            selectedTimeSlot = timeSlot
            showingReservationForm = true
        }
    }

    private func shouldShowTimeLabel(for timeSlot: Date) -> Bool {
        let calendar = Calendar.current
        let minute = calendar.component(.minute, from: timeSlot)
        return minute == 0
    }

    private func calculateYOffset(for reservation: Reservation) -> CGFloat {
        // 예약 시작 시간이 첫 슬롯(9:00)으로부터 몇 번째 슬롯인지 계산
        let calendar = Calendar.current
        let startHour = calendar.component(.hour, from: reservation.startTime)
        let startMinute = calendar.component(.minute, from: reservation.startTime)

        let slotIndex = (startHour - AppConstants.operatingStartHour) * 2 + (startMinute / 30)
        return CGFloat(slotIndex) * AppConstants.timeSlotHeight
    }

    private func calculateHeight(for reservation: Reservation) -> CGFloat {
        let durationMinutes = reservation.durationInMinutes
        let slots = CGFloat(durationMinutes) / 30.0
        return slots * AppConstants.timeSlotHeight
    }
}

