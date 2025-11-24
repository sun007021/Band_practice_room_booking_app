import SwiftUI

struct MainView: View {
    @Bindable var viewModel: CalendarViewModel

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.viewMode {
                case .day:
                    DayView(viewModel: viewModel)
                case .week:
                    WeekView(viewModel: viewModel)
                }
            }
            .toolbar {
                ToolbarItem(placement: .bottomBar) {
                    Picker("뷰 모드", selection: Binding(
                        get: { viewModel.viewMode },
                        set: { viewModel.setViewMode($0) }
                    )) {
                        ForEach([CalendarViewMode.day, CalendarViewMode.week], id: \.self) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 200)
                }
            }
        }
    }
}
