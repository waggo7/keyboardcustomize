import XCTest
@testable import KeyboardGUICore

final class ProfilePersistenceTests: XCTestCase {
    func testDeviceProfileRoundTripsAsVersionedJSON() throws {
        let profile = DeviceProfile(
            name: "Desk board",
            device: KeyboardDevice(vendorID: 1234, productID: 5678, transport: .usb, manufacturer: "Acme", productName: "MacroMax"),
            layout: .ansi,
            keyLabels: [4: "A"],
            fnLayerRules: [.init(triggerKeyCode: 63, layerName: "FN", affectedKeyCodes: [58, 59])],
            macroRecipes: [.init(name: "Launch IDE", steps: [.keyPress(keyCode: 8), .delay(milliseconds: 120)])],
            rgbPresets: [.init(name: "Focus", zones: [.init(name: "All", color: .init(red: 20, green: 120, blue: 255))], effect: .solid)],
            notes: "Read-only profile"
        )

        let data = try ProfileStore.encode(profile)
        let decoded = try ProfileStore.decode(data)

        XCTAssertEqual(decoded.schemaVersion, 1)
        XCTAssertEqual(decoded.name, "Desk board")
        XCTAssertEqual(decoded.device?.vendorID, 1234)
        XCTAssertEqual(decoded.keyLabels[4], "A")
        XCTAssertEqual(decoded.macroRecipes.first?.steps.count, 2)
        XCTAssertEqual(decoded.rgbPresets.first?.zones.first?.color.blue, 255)
    }
}
