import SwiftUI

struct ReservationDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let reservation: Reservation
    let reservationService: ReservationService
    let onUpdate: () -> Void

    @State private var showingEditForm = false
    @State private var showingDeleteAlert = false
    @State private var isDeleting = false
    @State private var errorMessage: String?
    @State private var showError = false

    var body: some View {
        NavigationStack {
            List {
                Section("예약자") {
                    HStack {
                        Label("이름", systemImage: "person.fill")
                        Spacer()
                        Text(reservation.userName)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("예약 일시") {
                    HStack {
                        Label("날짜", systemImage: "calendar")
                        Spacer()
                        Text(reservation.date.localizedDateString())
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Label("시간", systemImage: "clock.fill")
                        Spacer()
                        Text(reservation.timeRangeString)
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Label("사용 시간", systemImage: "hourglass")
                        Spacer()
                        Text(formattedDuration)
                            .foregroundStyle(.secondary)
                    }
                }

                if !reservation.purpose.isEmpty {
                    Section("사용 목적") {
                        Text(reservation.purpose)
                            .foregroundStyle(.primary)
                    }
                }

                if reservation.isRecurring {
                    Section("반복 예약") {
                        HStack {
                            Label("반복 설정", systemImage: "repeat")
                            Spacer()
                            Text("매주 반복")
                                .foregroundStyle(.secondary)
                        }

                        if let endDate = reservation.recurringEndDate {
                            HStack {
                                Label("반복 종료", systemImage: "calendar.badge.clock")
                                Spacer()
                                Text(endDate.localizedDateString())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Spacer()
                            if isDeleting {
                                ProgressView()
                            } else {
                                Label("예약 취소", systemImage: "trash")
                            }
                            Spacer()
                        }
                    }
                    .disabled(isDeleting)
                }
            }
            .navigationTitle("예약 상세")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingEditForm = true
                    } label: {
                        Text("수정")
                    }
                    .disabled(isDeleting)
                }
            }
            .sheet(isPresented: $showingEditForm) {
                ReservationFormView(
                    reservationService: reservationService,
                    reservation: reservation
                ) {
                    onUpdate()
                    dismiss()
                }
            }
            .alert("예약 취소", isPresented: $showingDeleteAlert) {
                Button("취소", role: .cancel) {}
                Button("삭제", role: .destructive) {
                    Task {
                        await deleteReservation()
                    }
                }
            } message: {
                Text("이 예약을 취소하시겠습니까? 이 작업은 되돌릴 수 없습니다.")
            }
            .alert("오류", isPresented: $showError) {
                Button("확인", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "알 수 없는 오류가 발생했습니다.")
            }
        }
    }

    // MARK: - Computed Properties

    private var formattedDuration: String {
        let hours = reservation.durationInHours
        if hours < 1 {
            return "\(reservation.durationInMinutes)분"
        } else if hours.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(hours))시간"
        } else {
            let wholeHours = Int(hours)
            let minutes = reservation.durationInMinutes - (wholeHours * 60)
            return "\(wholeHours)시간 \(minutes)분"
        }
    }

    // MARK: - Methods

    private func deleteReservation() async {
        isDeleting = true
        defer { isDeleting = false }

        do {
            try await reservationService.deleteReservation(id: reservation.id)
            onUpdate()
            dismiss()
        } catch {
            if let networkError = error as? NetworkError {
                errorMessage = networkError.errorDescription
            } else {
                errorMessage = error.localizedDescription
            }
            showError = true
        }
    }
}
