import SwiftUI

@main
struct IntuneDashboardApp: App {
    @State private var authVM = AuthViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(authVM)
        }
    }
}

struct ContentView: View {
    @Environment(AuthViewModel.self) var authVM

    var body: some View {
        if authVM.isAuthenticated {
            DeviceListView()
        } else {
            LoginView()
        }
    }
}
