import SwiftUI

struct DeviceListView: View {
    @State private var vm = DevicesViewModel()
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            Group {
                if vm.isLoading && vm.devices.isEmpty {
                    ProgressView("Loading devices…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = vm.errorMessage, vm.devices.isEmpty {
                    ContentUnavailableView {
                        Label("Failed to Load", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(error)
                    } actions: {
                        Button("Retry") { Task { await vm.load() } }
                    }
                } else {
                    deviceList
                }
            }
            .navigationTitle("Devices")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gear")
                    }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .task { await vm.load() }
            .onChange(of: vm.selectedPlatform) { _, _ in
                Task { await vm.load() }
            }
        }
    }

    private var deviceList: some View {
        List {
            platformPicker
                .listRowBackground(Color.clear)
                .listRowInsets(.init(top: 0, leading: 0, bottom: 8, trailing: 0))

            if vm.filteredDevices.isEmpty {
                ContentUnavailableView.search(text: vm.searchText)
                    .listRowBackground(Color.clear)
            } else {
                ForEach(vm.filteredDevices) { device in
                    NavigationLink(value: device) {
                        DeviceRowView(device: device)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $vm.searchText, prompt: "Search by name or user")
        .refreshable { await vm.load() }
        .navigationDestination(for: ManagedDevice.self) { device in
            DeviceDetailView(vm: DeviceDetailViewModel(device: device))
        }
    }

    private var platformPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(PlatformFilter.allCases) { filter in
                    Button {
                        vm.selectedPlatform = filter
                    } label: {
                        Text(filter.rawValue)
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(
                                vm.selectedPlatform == filter
                                    ? Color.accentColor
                                    : Color(.secondarySystemGroupedBackground)
                            )
                            .foregroundStyle(vm.selectedPlatform == filter ? .white : .primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
    }
}
