import SwiftUI

struct ReservationFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: ReservationFormViewModel
    let onSave: () -> Void

    init(
        reservationService: ReservationService,
        reservation: Reservation? = nil,
        initialDate: Date? = nil,
        initialStartTime: Date? = nil,
        onSave: @escaping () -> Void
    ) {
        _viewModel = State(initialValue: ReservationFormViewModel(
            reservationService: reservationService,
            reservation: reservation,
            initialDate: initialDate,
            initialStartTime: initialStartTime
        ))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                // 예약자 정보
                Section("예약자 정보") {
                    TextField("이름", text: $viewModel.userName)
                        .textContentType(.name)
                }

                // 날짜 및 시간
                Section("예약 일시") {
                    DatePicker(
                        "날짜",
                        selection: $viewModel.selectedDate,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)

                    DatePicker(
                        "시작 시간",
                        selection: Binding(
                            get: { viewModel.startTime },
                            set: { viewModel.updateStartTime($0) }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.compact)

                    DatePicker(
                        "종료 시간",
                        selection: Binding(
                            get: { viewModel.endTime },
                            set: { viewModel.updateEndTime($0) }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.compact)

                    HStack {
                        Text("예상 사용 시간")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(viewModel.estimatedDuration)
                            .font(.system(.body, design: .rounded, weight: .semibold))
                    }
                }

                // 사용 목적 (선택)
                Section("사용 목적 (선택)") {
                    TextField("예: 밴드 연습, 개인 연습 등", text: $viewModel.purpose, axis: .vertical)
                        .lineLimit(3...6)
                }

                // 반복 예약 (수정 모드가 아닐 때만 표시)
                if !viewModel.isEditMode {
                    Section {
                        Toggle("매주 반복", isOn: $viewModel.isRecurring)

                        if viewModel.isRecurring {
                            DatePicker(
                                "반복 종료 날짜",
                                selection: $viewModel.recurringEndDate,
                                in: viewModel.selectedDate...,
                                displayedComponents: .date
                            )
                            .datePickerStyle(.compact)

                            HStack {
                                Text("생성될 예약 수")
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text(estimatedRecurringCount)
                                    .font(.system(.body, design: .rounded, weight: .semibold))
                                    .foregroundColor(.blue)
                            }
                        }
                    } header: {
                        Text("반복 설정")
                    } footer: {
                        if viewModel.isRecurring {
                            Text("매주 같은 요일에 자동으로 예약이 생성됩니다. 기존 예약과 충돌하는 시간은 건너뜁니다.")
                                .font(.caption)
                        }
                    }
                }

                // 안내 사항
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("최소 \(AppConstants.minReservationHours)시간부터 최대 \(AppConstants.maxReservationHours)시간까지 예약 가능합니다.", systemImage: "info.circle")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Label("시간은 30분 단위로 자동 조정됩니다.", systemImage: "clock")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(viewModel.isEditMode ? "예약 수정" : "새 예약")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            await saveReservation()
                        }
                    } label: {
                        if viewModel.isSaving {
                            ProgressView()
                        } else {
                            Text(viewModel.isEditMode ? "수정" : "저장")
                        }
                    }
                    .disabled(!viewModel.isValid || viewModel.isSaving)
                }
            }
            .alert("오류", isPresented: $viewModel.showError) {
                Button("확인", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "알 수 없는 오류가 발생했습니다.")
            }
            .alert("반복 예약 완료", isPresented: $viewModel.showRecurringResult) {
                Button("확인") {
                    onSave()
                    dismiss()
                }
            } message: {
                Text(viewModel.recurringResultMessage ?? "")
            }
        }
    }

    // MARK: - Computed Properties

    private var estimatedRecurringCount: String {
        let calendar = Calendar.current
        let weeks = calendar.dateComponents(
            [.weekOfYear],
            from: viewModel.selectedDate,
            to: viewModel.recurringEndDate
        ).weekOfYear ?? 0

        return "\(weeks + 1)개"
    }

    // MARK: - Methods

    private func saveReservation() async {
        do {
            try await viewModel.save()
            if !viewModel.isRecurring {
                onSave()
                dismiss()
            }
            // 반복 예약의 경우 alert에서 dismiss 처리
        } catch {
            // 에러는 ViewModel에서 처리됨
        }
    }
}

