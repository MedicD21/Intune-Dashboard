import SwiftUI

struct DeviceDetailView: View {
    @State var vm: DeviceDetailViewModel

    var body: some View {
        ZStack(alignment: .bottom) {
            List {
                // Header
                Section {
                    VStack(spacing: 10) {
                        Image(systemName: vm.device.platformIcon)
                            .font(.system(size: 56, weight: .thin))
                            .foregroundStyle(.blue)
                        Text(vm.device.displayName)
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                        ComplianceBadge(status: vm.device.complianceStatus)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .listRowBackground(Color.clear)

                // Device Info
                Section("Device Info") {
                    infoRow("Operating System", value: vm.device.operatingSystem)
                    infoRow("OS Version", value: vm.device.osVersion)
                    infoRow("Model", value: vm.device.model)
                    infoRow("Manufacturer", value: vm.device.manufacturer)
                    infoRow("Serial Number", value: vm.device.serialNumber)
                }

                // Enrollment
                Section("Enrollment") {
                    infoRow("Enrolled", value: vm.device.enrolledDateTime?.fullDisplay)
                    infoRow("Enrollment Type", value: vm.device.deviceEnrollmentType)
                    infoRow("Owner Type", value: vm.device.managedDeviceOwnerType)
                }

                // Status
                Section("Status") {
                    infoRow("Compliance", value: vm.device.complianceState?.capitalized)
                    infoRow("Management State", value: vm.device.managementState)
                    infoRow("Encrypted", value: vm.device.isEncrypted.map { $0 ? "Yes" : "No" })
                }

                // User
                Section("User") {
                    infoRow("Display Name", value: vm.device.userDisplayName)
                    infoRow("UPN", value: vm.device.userPrincipalName)
                }

                // Last Activity
                Section("Last Activity") {
                    if let sync = vm.device.lastSyncDateTime {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Last Sync")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(sync.fullDisplay)
                                .font(.body)
                            Text(sync.relativeDisplay)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    } else {
                        Text("No sync data")
                            .foregroundStyle(.secondary)
                    }
                }

                // Actions
                Section("Actions") {
                    Button {
                        Task { await vm.sync() }
                    } label: {
                        HStack {
                            Label("Sync Device", systemImage: "arrow.clockwise")
                                .foregroundStyle(.blue)
                            Spacer()
                            if vm.isSyncing { ProgressView() }
                        }
                    }
                    .disabled(vm.isSyncing || vm.isRestarting)

                    Button {
                        vm.showRestartConfirm = true
                    } label: {
                        HStack {
                            Label("Restart Device", systemImage: "power")
                                .foregroundStyle(.orange)
                            Spacer()
                            if vm.isRestarting { ProgressView() }
                        }
                    }
                    .disabled(vm.isSyncing || vm.isRestarting)
                }

                // Bottom padding so toast doesn't overlap
                Section { Color.clear.frame(height: 60) }
                    .listRowBackground(Color.clear)
            }
            .listStyle(.insetGrouped)
            .navigationTitle(vm.device.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .alert("Restart Device?", isPresented: $vm.showRestartConfirm) {
                Button("Restart", role: .destructive) {
                    Task { await vm.restart() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will remotely restart \(vm.device.displayName). Are you sure?")
            }

            // Toast
            if let toast = vm.toastMessage {
                ToastView(message: toast, isError: vm.toastIsError)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(), value: vm.toastMessage)
    }

    private func infoRow(_ label: String, value: String?) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value ?? "—")
                .multilineTextAlignment(.trailing)
        }
    }
}

struct ToastView: View {
    let message: String
    let isError: Bool

    var body: some View {
        Text(message)
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isError ? Color.red : Color.green, in: Capsule())
            .foregroundStyle(.white)
            .shadow(radius: 6)
    }
}
