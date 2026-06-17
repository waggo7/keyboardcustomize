import Foundation

public struct KeyboardDevice: Codable, Equatable, Identifiable, Hashable {
    public enum Transport: String, Codable, CaseIterable {
        case usb
        case bluetooth
        case internalKeyboard
        case virtual
        case unknown
    }

    public var vendorID: Int
    public var productID: Int
    public var transport: Transport
    public var manufacturer: String?
    public var productName: String?
    public var knownCapabilities: Set<KeyboardCapability>

    public var id: String {
        "\(vendorID):\(productID):\(transport.rawValue):\(manufacturer ?? ""):\(productName ?? "")"
    }

    public init(
        vendorID: Int,
        productID: Int,
        transport: Transport,
        manufacturer: String?,
        productName: String?,
        knownCapabilities: Set<KeyboardCapability> = []
    ) {
        self.vendorID = vendorID
        self.productID = productID
        self.transport = transport
        self.manufacturer = manufacturer
        self.productName = productName
        self.knownCapabilities = knownCapabilities
    }
}

public enum KeyboardCapability: String, Codable, CaseIterable, Hashable {
    case eventMonitoring
    case fnLayerInference
    case macroPlanning
    case rgbPlanning
    case dryRunAdapter
}

public enum KeyboardEventType: String, Codable, Equatable {
    case keyDown
    case keyUp
    case flagsChanged
}

public struct KeyboardModifierSet: OptionSet, Codable, Hashable, Sendable {
    public let rawValue: Int

    public static let shift = KeyboardModifierSet(rawValue: 1 << 0)
    public static let control = KeyboardModifierSet(rawValue: 1 << 1)
    public static let option = KeyboardModifierSet(rawValue: 1 << 2)
    public static let command = KeyboardModifierSet(rawValue: 1 << 3)
    public static let capsLock = KeyboardModifierSet(rawValue: 1 << 4)
    public static let function = KeyboardModifierSet(rawValue: 1 << 5)

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public var labels: [String] {
        var result: [String] = []
        if contains(.shift) { result.append("Shift") }
        if contains(.control) { result.append("Control") }
        if contains(.option) { result.append("Option") }
        if contains(.command) { result.append("Command") }
        if contains(.capsLock) { result.append("Caps Lock") }
        if contains(.function) { result.append("Fn") }
        return result
    }
}

public struct KeyboardEvent: Codable, Equatable, Identifiable {
    public let id: UUID
    public var timestamp: TimeInterval
    public var deviceID: KeyboardDevice.ID?
    public var keyCode: UInt16
    public var eventType: KeyboardEventType
    public var modifiers: KeyboardModifierSet
    public var isRepeat: Bool
    public var interpretedLabel: String?

    public init(
        id: UUID = UUID(),
        timestamp: TimeInterval,
        deviceID: KeyboardDevice.ID?,
        keyCode: UInt16,
        eventType: KeyboardEventType,
        modifiers: KeyboardModifierSet,
        isRepeat: Bool,
        interpretedLabel: String?
    ) {
        self.id = id
        self.timestamp = timestamp
        self.deviceID = deviceID
        self.keyCode = keyCode
        self.eventType = eventType
        self.modifiers = modifiers
        self.isRepeat = isRepeat
        self.interpretedLabel = interpretedLabel
    }
}

public struct RecentChord: Codable, Equatable {
    public var keyCodes: Set<UInt16>
    public var startedAt: TimeInterval?

    public init(keyCodes: Set<UInt16> = [], startedAt: TimeInterval? = nil) {
        self.keyCodes = keyCodes
        self.startedAt = startedAt
    }
}

public enum KeyboardWarning: Codable, Equatable, Hashable, Identifiable {
    case missingKeyUp(keyCode: UInt16)
    case repeatedToggle(keyCode: UInt16)
    case likelyRollover(keyCodes: Set<UInt16>)

    public var id: String {
        switch self {
        case .missingKeyUp(let keyCode):
            "missing-key-up-\(keyCode)"
        case .repeatedToggle(let keyCode):
            "repeated-toggle-\(keyCode)"
        case .likelyRollover(let keyCodes):
            "likely-rollover-\(keyCodes.sorted().map(String.init).joined(separator: "-"))"
        }
    }

    public var message: String {
        switch self {
        case .missingKeyUp(let keyCode):
            "Key \(keyCode) has been held without a key-up event."
        case .repeatedToggle(let keyCode):
            "Key \(keyCode) toggled repeatedly in a short window."
        case .likelyRollover(let keyCodes):
            "Fast chord \(keyCodes.sorted().map(String.init).joined(separator: "+")) may expose rollover limits."
        }
    }
}

public struct KeyboardStateSnapshot: Codable, Equatable {
    public var pressedKeyCodes: Set<UInt16>
    public var activeModifiers: KeyboardModifierSet
    public var inferredLayer: String?
    public var warnings: Set<KeyboardWarning>
    public var recentChord: RecentChord
    public var eventCount: Int

    public static let empty = KeyboardStateSnapshot(
        pressedKeyCodes: [],
        activeModifiers: [],
        inferredLayer: nil,
        warnings: [],
        recentChord: RecentChord(),
        eventCount: 0
    )
}
