import SwiftUI

struct ComplianceBadge: View {
    let status: ComplianceStatus

    var label: String {
        switch status {
        case .compliant: return "Compliant"
        case .noncompliant: return "Non-Compliant"
        case .unknown: return "Unknown"
        }
    }

    var color: Color {
        switch status {
        case .compliant: return .green
        case .noncompliant: return .red
        case .unknown: return .gray
        }
    }

    var body: some View {
        Text(label)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}
