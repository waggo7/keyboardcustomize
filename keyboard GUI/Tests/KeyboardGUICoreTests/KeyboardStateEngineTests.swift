import XCTest
@testable import KeyboardGUICore

final class KeyboardStateEngineTests: XCTestCase {
    func testKeyDownAndUpUpdatePressedKeysAndEventBuffer() {
        let engine = KeyboardStateEngine(bufferLimit: 3)
        let device = KeyboardDevice(vendorID: 1, productID: 2, transport: .usb, manufacturer: "Acme", productName: "Board")

        engine.ingest(.init(timestamp: 1.0, deviceID: device.id, keyCode: 4, eventType: .keyDown, modifiers: [.shift], isRepeat: false, interpretedLabel: "A"))
        engine.ingest(.init(timestamp: 1.1, deviceID: device.id, keyCode: 5, eventType: .keyDown, modifiers: [.shift], isRepeat: false, interpretedLabel: "B"))
        engine.ingest(.init(timestamp: 1.2, deviceID: device.id, keyCode: 4, eventType: .keyUp, modifiers: [], isRepeat: false, interpretedLabel: "A"))

        let snapshot = engine.snapshot()

        XCTAssertEqual(snapshot.pressedKeyCodes, [5])
        XCTAssertEqual(snapshot.activeModifiers, [])
        XCTAssertEqual(snapshot.recentChord.keyCodes, [4, 5])
        XCTAssertEqual(engine.events.map(\.keyCode), [4, 5, 4])
    }

    func testRingBufferDropsOldestEvents() {
        let engine = KeyboardStateEngine(bufferLimit: 2)

        engine.ingest(.test(keyCode: 1, timestamp: 1.0))
        engine.ingest(.test(keyCode: 2, timestamp: 2.0))
        engine.ingest(.test(keyCode: 3, timestamp: 3.0))

        XCTAssertEqual(engine.events.map(\.keyCode), [2, 3])
    }

    func testWarningsDetectMissingKeyUpRepeatedToggleAndLikelyRollover() {
        let engine = KeyboardStateEngine(bufferLimit: 10, stuckKeyThreshold: 0.5, rolloverWindow: 0.05)

        engine.ingest(.test(keyCode: 57, timestamp: 1.00))
        engine.ingest(.test(keyCode: 57, timestamp: 1.05, eventType: .keyUp))
        engine.ingest(.test(keyCode: 57, timestamp: 1.10))
        engine.ingest(.test(keyCode: 57, timestamp: 1.15, eventType: .keyUp))
        engine.ingest(.test(keyCode: 4, timestamp: 1.20))
        engine.ingest(.test(keyCode: 5, timestamp: 1.22))
        engine.ingest(.test(keyCode: 6, timestamp: 1.24))
        engine.ingest(.test(keyCode: 99, timestamp: 2.00))

        let snapshot = engine.snapshot(now: 2.75)

        XCTAssertTrue(snapshot.warnings.contains(.repeatedToggle(keyCode: 57)))
        XCTAssertTrue(snapshot.warnings.contains(.likelyRollover(keyCodes: [4, 5, 6])))
        XCTAssertTrue(snapshot.warnings.contains(.missingKeyUp(keyCode: 99)))
    }
}

private extension KeyboardEvent {
    static func test(
        keyCode: UInt16,
        timestamp: TimeInterval,
        eventType: KeyboardEventType = .keyDown
    ) -> KeyboardEvent {
        KeyboardEvent(
            timestamp: timestamp,
            deviceID: nil,
            keyCode: keyCode,
            eventType: eventType,
            modifiers: [],
            isRepeat: false,
            interpretedLabel: nil
        )
    }
}
