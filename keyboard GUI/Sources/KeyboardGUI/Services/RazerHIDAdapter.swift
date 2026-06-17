import Foundation
import KeyboardGUICore

/// Read-only Razer lighting adapter. Detects Razer keyboards (VendorID 0x1532)
/// and describes what a 90-byte Chroma HID feature report would contain.
///
/// No actual IOHIDDeviceSetReport write is performed — this is the planning /
/// preview layer. A future "write" gate will require explicit user consent UI
/// and an IOKit entitlement review before any bytes go to hardware.
///
/// Protocol reference: 1kc/razer-macos (MIT) + OpenRazer documentation.
final class RazerHIDAdapter: DeviceAdapter {

    let name = "Razer Chroma HID adapter (dry-run)"

    // Razer USB vendor ID (all Chroma devices).
    static let vendorID: Int = 0x1532

    static func isRazerDevice(_ device: KeyboardDevice) -> Bool {
        device.vendorID == vendorID
    }

    func dryRun(_ command: DeviceCommand, for device: KeyboardDevice) async -> DeviceAdapterResult {
        guard Self.isRazerDevice(device) else {
            return DeviceAdapterResult(
                status: .unsupported,
                message: "Not a Razer device (VID \(String(device.vendorID, radix: 16, uppercase: true))). Use a Razer keyboard for Chroma previews.",
                packetPreview: []
            )
        }

        switch command {
        case .rgbPreset(let preset):
            return previewRGBPreset(preset, device: device)
        case .macro(let macro):
            return DeviceAdapterResult(
                status: .needsConfirmation,
                message: "Macro playback on Razer devices is not yet supported. Macro '\(macro.name)' has \(macro.steps.count) steps — future firmware write path required.",
                packetPreview: []
            )
        }
    }

    private func previewRGBPreset(_ preset: RGBPreset, device: KeyboardDevice) -> DeviceAdapterResult {
        let effectByte = effectCode(preset.effect)
        var packets: [String] = []

        // Razer Chroma command class 0x0F = per-key / zone lighting.
        // Report layout (90 bytes):
        //   [0]      = 0x00  (status)
        //   [1]      = transaction id (0xFF)
        //   [2–3]    = 0x0000 (remaining packets)
        //   [4]      = 0x00  (protocol type)
        //   [5]      = data length
        //   [6]      = command class (0x0F = Chroma)
        //   [7]      = command id   (0x02 = set effect)
        //   [8]      = effect byte
        //   [9–11]   = R, G, B of first/primary zone
        //   [88]     = checksum (XOR of bytes 2–87)
        //   [89]     = 0x00 (footer)

        let primary = preset.zones.first?.color ?? RGBColor(red: 0, green: 0, blue: 0)
        let checksum = 0xFF ^ effectByte ^ primary.red ^ primary.green ^ primary.blue

        let header = "Report 0x0F·0x02 | tx=0xFF | class=Chroma | effect=\(preset.effect.rawValue)"
        packets.append(header)

        for zone in preset.zones {
            let zoneDesc = String(
                format: "  Zone '%@': RGB(%d, %d, %d)",
                zone.name, zone.color.red, zone.color.green, zone.color.blue
            )
            packets.append(zoneDesc)
        }
        packets.append(String(format: "  Checksum byte [88]: 0x%02X", checksum))
        packets.append("  [No write — dry run only. Hardware path gated behind future consent UI.]")

        let deviceName = device.productName ?? "Razer device"
        let message = "'\(preset.name)' → \(deviceName): \(preset.effect.rawValue) effect, \(preset.zones.count) zone(s). 90-byte Chroma report ready (not sent)."

        return DeviceAdapterResult(
            status: .supported,
            message: message,
            packetPreview: packets
        )
    }

    private func effectCode(_ effect: RGBPreset.Effect) -> UInt8 {
        switch effect {
        case .solid:     return 0x06
        case .breathing: return 0x02
        case .wave:      return 0x01
        case .reactive:  return 0x04
        case .unknown:   return 0x00
        }
    }
}
