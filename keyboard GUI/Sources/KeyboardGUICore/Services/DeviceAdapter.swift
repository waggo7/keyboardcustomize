import Foundation

public enum DeviceCommand: Codable, Equatable {
    case macro(MacroRecipe)
    case rgbPreset(RGBPreset)
}

public struct DeviceAdapterResult: Codable, Equatable {
    public enum Status: String, Codable {
        case supported
        case unsupported
        case needsConfirmation
    }

    public var status: Status
    public var message: String
    public var packetPreview: [String]
    public var requiresConfirmation: Bool

    public init(status: Status, message: String, packetPreview: [String] = [], requiresConfirmation: Bool = false) {
        self.status = status
        self.message = message
        self.packetPreview = packetPreview
        self.requiresConfirmation = requiresConfirmation
    }
}

public protocol DeviceAdapter {
    var name: String { get }
    func dryRun(_ command: DeviceCommand, for device: KeyboardDevice) async -> DeviceAdapterResult
}

public struct ReadOnlyDeviceAdapter: DeviceAdapter {
    public let name = "Read-only planning adapter"

    public init() {}

    public func dryRun(_ command: DeviceCommand, for device: KeyboardDevice) async -> DeviceAdapterResult {
        DeviceAdapterResult(
            status: .unsupported,
            message: "This build stores \(command.kindLabel) plans locally and does not write to \(device.productName ?? "the keyboard").",
            packetPreview: [],
            requiresConfirmation: false
        )
    }
}

private extension DeviceCommand {
    var kindLabel: String {
        switch self {
        case .macro:
            return "macro"
        case .rgbPreset:
            return "RGB"
        }
    }
}
