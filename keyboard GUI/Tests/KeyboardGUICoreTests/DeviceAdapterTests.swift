import XCTest
@testable import KeyboardGUICore

final class DeviceAdapterTests: XCTestCase {
    func testReadOnlyAdapterReportsUnsupportedDryRunWithoutWriting() async {
        let adapter = ReadOnlyDeviceAdapter()
        let device = KeyboardDevice(vendorID: 1, productID: 2, transport: .usb, manufacturer: nil, productName: "Unknown")
        let command = DeviceCommand.rgbPreset(.init(name: "Blue", zones: [.init(name: "All", color: .init(red: 0, green: 0, blue: 255))], effect: .solid))

        let result = await adapter.dryRun(command, for: device)

        XCTAssertEqual(result.status, .unsupported)
        XCTAssertTrue(result.packetPreview.isEmpty)
        XCTAssertFalse(result.requiresConfirmation)
    }
}
