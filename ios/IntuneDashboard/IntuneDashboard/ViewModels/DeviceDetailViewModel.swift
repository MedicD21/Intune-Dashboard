import Foundation

@Observable
final class DeviceDetailViewModel {
    var device: ManagedDevice
    var isSyncing = false
    var isRestarting = false
    var toastMessage: String?
    var toastIsError = false
    var showRestartConfirm = false

    init(device: ManagedDevice) {
        self.device = device
    }

    func sync() async {
        isSyncing = true
        do {
            let result = try await NetworkClient.shared.syncDevice(id: device.id)
            showToast(result.message, isError: false)
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
        isSyncing = false
    }

    func restart() async {
        isRestarting = true
        do {
            let result = try await NetworkClient.shared.restartDevice(id: device.id)
            showToast(result.message, isError: false)
        } catch {
            showToast(error.localizedDescription, isError: true)
        }
        isRestarting = false
    }

    private func showToast(_ message: String, isError: Bool) {
        toastMessage = message
        toastIsError = isError
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(3))
            toastMessage = nil
        }
    }
}
