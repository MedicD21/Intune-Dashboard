import SwiftUI

struct DeviceRowView: View {
    let device: ManagedDevice

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: device.platformIcon)
                .font(.title2)
                .foregroundStyle(.secondary)
                .frame(width: 36, height: 36)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 4) {
                Text(device.displayName)
                    .font(.headline)
                    .lineLimit(1)

                Text(device.displayUser)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    ComplianceBadge(status: device.complianceStatus)

                    if let sync = device.lastSyncDateTime {
                        Text(sync.relativeDisplay)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
    }
}
