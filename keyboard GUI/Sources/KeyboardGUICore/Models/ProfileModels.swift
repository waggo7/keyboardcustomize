import Foundation

public enum KeyboardLayout: String, Codable, CaseIterable {
    case ansi
    case iso
    case jis
    case unknown
}

public struct FnLayerRule: Codable, Equatable, Identifiable {
    public var id: UUID
    public var triggerKeyCode: UInt16
    public var layerName: String
    public var affectedKeyCodes: Set<UInt16>

    public init(id: UUID = UUID(), triggerKeyCode: UInt16, layerName: String, affectedKeyCodes: Set<UInt16>) {
        self.id = id
        self.triggerKeyCode = triggerKeyCode
        self.layerName = layerName
        self.affectedKeyCodes = affectedKeyCodes
    }
}

public struct MacroRecipe: Codable, Equatable, Identifiable {
    public enum Step: Codable, Equatable {
        case keyPress(keyCode: UInt16)
        case delay(milliseconds: Int)
        case text(String)
    }

    public var id: UUID
    public var name: String
    public var steps: [Step]

    public init(id: UUID = UUID(), name: String, steps: [Step]) {
        self.id = id
        self.name = name
        self.steps = steps
    }
}

public struct RGBColor: Codable, Equatable, Hashable {
    public var red: UInt8
    public var green: UInt8
    public var blue: UInt8

    public init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Normalized double components in [0, 1] for use with SwiftUI Color.
    public var redDouble:   Double { Double(red)   / 255 }
    public var greenDouble: Double { Double(green) / 255 }
    public var blueDouble:  Double { Double(blue)  / 255 }

    /// Round-trip from normalized [0,1] components (clamps to UInt8).
    public init(normalizedRed d: Double, green g: Double, blue b: Double) {
        self.init(
            red:   UInt8(max(0, min(255, d * 255))),
            green: UInt8(max(0, min(255, g * 255))),
            blue:  UInt8(max(0, min(255, b * 255)))
        )
    }
}

public struct RGBZone: Codable, Equatable, Identifiable {
    public var id: UUID
    public var name: String
    public var color: RGBColor

    public init(id: UUID = UUID(), name: String, color: RGBColor) {
        self.id = id
        self.name = name
        self.color = color
    }
}

public struct RGBPreset: Codable, Equatable, Identifiable {
    public enum Effect: String, Codable, CaseIterable {
        case solid
        case breathing
        case wave
        case reactive
        case unknown
    }

    public var id: UUID
    public var name: String
    public var zones: [RGBZone]
    public var effect: Effect

    public init(id: UUID = UUID(), name: String, zones: [RGBZone], effect: Effect) {
        self.id = id
        self.name = name
        self.zones = zones
        self.effect = effect
    }
}

public struct DeviceProfile: Codable, Equatable, Identifiable {
    public var id: UUID
    public var schemaVersion: Int
    public var name: String
    public var device: KeyboardDevice?
    public var layout: KeyboardLayout
    public var keyLabels: [UInt16: String]
    public var fnLayerRules: [FnLayerRule]
    public var macroRecipes: [MacroRecipe]
    public var rgbPresets: [RGBPreset]
    public var notes: String

    public init(
        id: UUID = UUID(),
        schemaVersion: Int = 1,
        name: String,
        device: KeyboardDevice?,
        layout: KeyboardLayout,
        keyLabels: [UInt16: String] = [:],
        fnLayerRules: [FnLayerRule] = [],
        macroRecipes: [MacroRecipe] = [],
        rgbPresets: [RGBPreset] = [],
        notes: String = ""
    ) {
        self.id = id
        self.schemaVersion = schemaVersion
        self.name = name
        self.device = device
        self.layout = layout
        self.keyLabels = keyLabels
        self.fnLayerRules = fnLayerRules
        self.macroRecipes = macroRecipes
        self.rgbPresets = rgbPresets
        self.notes = notes
    }

    public static let starter = DeviceProfile(
        name: "Default profile",
        device: nil,
        layout: .ansi,
        keyLabels: [:],
        fnLayerRules: [],
        macroRecipes: [
            MacroRecipe(name: "Example macro draft", steps: [.keyPress(keyCode: 4), .delay(milliseconds: 80)])
        ],
        rgbPresets: [
            RGBPreset(name: "Calm blue", zones: [RGBZone(name: "All keys", color: RGBColor(red: 30, green: 120, blue: 255))], effect: .solid)
        ],
        notes: "Local planning only. This profile does not write to hardware."
    )
}
