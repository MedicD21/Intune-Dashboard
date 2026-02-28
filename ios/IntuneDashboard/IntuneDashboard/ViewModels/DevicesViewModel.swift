import Foundation

enum PlatformFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case ios = "iOS/iPadOS"
    case macos = "macOS"
    case windows = "Windows"

    var id: String { rawValue }
    var queryParam: String? {
        switch self {
        case .all: return nil
        case .ios: return "ios"
        case .macos: return "macos"
        case .windows: return "windows"
        }
    }
}

@Observable
final class DevicesViewModel {
    var devices: [ManagedDevice] = []
    var isLoading = false
    var errorMessage: String?
    var selectedPlatform: PlatformFilter = .all
    var searchText = ""

    var filteredDevices: [ManagedDevice] {
        var result = devices
        if !searchText.isEmpty {
            let q = searchText.lowercased()
            result = result.filter {
                $0.displayName.lowercased().contains(q) ||
                $0.displayUser.lowercased().contains(q)
            }
        }
        return result
    }

    func load() async {
        isLoading = true
        errorMessage = nil
        do {
            let response = try await NetworkClient.shared.fetchDevices(
                platform: selectedPlatform.queryParam
            )
            devices = response.devices
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
