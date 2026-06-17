import Foundation
import IOKit.hid
import KeyboardGUICore

final class HIDDeviceService {
    func listKeyboardDevices() -> [KeyboardDevice] {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: [String: Any] = [
            kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
            kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard
        ]
        IOHIDManagerSetDeviceMatching(manager, matching as CFDictionary)
        IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        defer { IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone)) }

        guard let deviceSet = IOHIDManagerCopyDevices(manager) else {
            return []
        }

        let count = CFSetGetCount(deviceSet)
        var rawValues = [UnsafeRawPointer?](repeating: nil, count: count)
        rawValues.withUnsafeMutableBufferPointer { buffer in
            CFSetGetValues(deviceSet, buffer.baseAddress)
        }

        return rawValues.compactMap { rawValue in
            guard let rawValue else { return nil }
            let device = Unmanaged<IOHIDDevice>.fromOpaque(rawValue).takeUnretainedValue()
            return Self.device(from: device)
        }.sorted { lhs, rhs in
            (lhs.productName ?? lhs.id) < (rhs.productName ?? rhs.id)
        }
    }

    private static func device(from hidDevice: IOHIDDevice) -> KeyboardDevice {
        KeyboardDevice(
            vendorID: intProperty(kIOHIDVendorIDKey, from: hidDevice),
            productID: intProperty(kIOHIDProductIDKey, from: hidDevice),
            transport: transport(from: stringProperty(kIOHIDTransportKey, from: hidDevice)),
            manufacturer: stringProperty(kIOHIDManufacturerKey, from: hidDevice),
            productName: stringProperty(kIOHIDProductKey, from: hidDevice),
            knownCapabilities: [.eventMonitoring, .macroPlanning, .rgbPlanning]
        )
    }

    private static func intProperty(_ key: String, from device: IOHIDDevice) -> Int {
        let value = IOHIDDeviceGetProperty(device, key as CFString)
        if let number = value as? NSNumber {
            return number.intValue
        }
        return 0
    }

    private static func stringProperty(_ key: String, from device: IOHIDDevice) -> String? {
        IOHIDDeviceGetProperty(device, key as CFString) as? String
    }

    private static func transport(from rawValue: String?) -> KeyboardDevice.Transport {
        switch rawValue?.lowercased() {
        case "usb":
            return .usb
        case "bluetooth":
            return .bluetooth
        default:
            return .unknown
        }
    }
}
