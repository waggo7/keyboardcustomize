import ApplicationServices
import Foundation

struct PermissionStatus {
    var isTrusted: Bool
    var message: String

    static let unknown = PermissionStatus(isTrusted: false, message: "Permission status has not been checked.")
}

enum PermissionService {
    static func status() -> PermissionStatus {
        let trusted = AXIsProcessTrusted()
        return PermissionStatus(
            isTrusted: trusted,
            message: trusted
                ? "Accessibility trust is enabled for event monitoring."
                : "Accessibility permission is required before global key events can be monitored."
        )
    }

    static func requestTrust() -> PermissionStatus {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        return PermissionStatus(
            isTrusted: trusted,
            message: trusted
                ? "Accessibility trust is enabled."
                : "macOS opened the permission prompt. Enable Keyboard GUI in Privacy & Security, then refresh."
        )
    }
}
