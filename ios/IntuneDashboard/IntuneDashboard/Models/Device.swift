import Foundation

struct ManagedDevice: Identifiable, Codable, Hashable {
    let id: String
    var deviceName: String?
    var managedDeviceOwnerType: String?
    var operatingSystem: String?
    var osVersion: String?
    var complianceState: String?
    var lastSyncDateTime: Date?
    var enrolledDateTime: Date?
    var userDisplayName: String?
    var userPrincipalName: String?
    var deviceEnrollmentType: String?
    var isEncrypted: Bool?
    var manufacturer: String?
    var model: String?
    var serialNumber: String?
    var managementState: String?

    var displayName: String { deviceName ?? "Unknown Device" }
    var displayUser: String { userDisplayName ?? userPrincipalName ?? "No user" }

    var complianceStatus: ComplianceStatus {
        switch complianceState?.lowercased() {
        case "compliant": return .compliant
        case "noncompliant": return .noncompliant
        default: return .unknown
        }
    }

    var platformIcon: String {
        switch operatingSystem?.lowercased() {
        case "ios", "ipados": return "iphone"
        case "macos": return "laptopcomputer"
        case "windows": return "desktopcomputer"
        default: return "questionmark.square"
        }
    }
}

enum ComplianceStatus {
    case compliant, noncompliant, unknown
}

struct DeviceListResponse: Codable {
    let devices: [ManagedDevice]
    let total: Int
}

struct ActionResponse: Codable {
    let success: Bool
    let message: String
    let deviceId: String
    let action: String
    let timestamp: Date
}
