import SwiftUI

@main
struct reservationiApp: App {
    @StateObject private var appDependencies = AppDependencies()

    var body: some Scene {
        WindowGroup {
            MainView(viewModel: appDependencies.calendarViewModel)
        }
    }
}

@MainActor
class AppDependencies: ObservableObject {
    let networkManager: NetworkManager
    let repository: ReservationRepositoryProtocol
    let reservationService: ReservationService
    let calendarViewModel: CalendarViewModel

    init() {
        self.networkManager = NetworkManager.shared
        self.repository = ReservationRepository(networkManager: networkManager)
        self.reservationService = ReservationService(repository: repository)
        self.calendarViewModel = CalendarViewModel(reservationService: reservationService)
    }
}
