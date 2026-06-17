import ApplicationServices
import CoreGraphics
import Foundation
import KeyboardGUICore

final class EventTapService {
    enum EventTapError: LocalizedError {
        case tapCreationFailed

        var errorDescription: String? {
            switch self {
            case .tapCreationFailed:
                "Could not create a keyboard event tap. Check Accessibility/Input Monitoring permission."
            }
        }
    }

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var handler: ((KeyboardEvent) -> Void)?

    func start(handler: @escaping (KeyboardEvent) -> Void) throws {
        stop()
        self.handler = handler

        let mask =
            (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.keyUp.rawValue) |
            (1 << CGEventType.flagsChanged.rawValue)

        let unmanagedSelf = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: CGEventMask(mask),
            callback: EventTapService.callback,
            userInfo: unmanagedSelf
        ) else {
            throw EventTapError.tapCreationFailed
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        if let runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    func stop() {
        if let eventTap {
            CGEvent.tapEnable(tap: eventTap, enable: false)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        runLoopSource = nil
        eventTap = nil
        handler = nil
    }

    private func handle(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        guard let keyboardEvent = KeyboardEvent(cgEvent: event, type: type) else {
            return Unmanaged.passUnretained(event)
        }
        handler?(keyboardEvent)
        return Unmanaged.passUnretained(event)
    }

    private static let callback: CGEventTapCallBack = { proxy, type, event, userInfo in
        guard let userInfo else {
            return Unmanaged.passUnretained(event)
        }
        let service = Unmanaged<EventTapService>.fromOpaque(userInfo).takeUnretainedValue()
        return service.handle(proxy: proxy, type: type, event: event)
    }
}

private extension KeyboardEvent {
    init?(cgEvent: CGEvent, type: CGEventType) {
        let eventType: KeyboardEventType
        switch type {
        case .keyDown:
            eventType = .keyDown
        case .keyUp:
            eventType = .keyUp
        case .flagsChanged:
            eventType = .flagsChanged
        default:
            return nil
        }

        let keyCode = UInt16(cgEvent.getIntegerValueField(.keyboardEventKeycode))
        let repeatValue = cgEvent.getIntegerValueField(.keyboardEventAutorepeat)
        self.init(
            timestamp: Date().timeIntervalSinceReferenceDate,
            deviceID: nil,
            keyCode: keyCode,
            eventType: eventType,
            modifiers: KeyboardModifierSet(flags: cgEvent.flags),
            isRepeat: repeatValue != 0,
            interpretedLabel: KeyCodeFormatter.label(for: keyCode)
        )
    }
}

private extension KeyboardModifierSet {
    init(flags: CGEventFlags) {
        var value: KeyboardModifierSet = []
        if flags.contains(.maskShift) { value.insert(.shift) }
        if flags.contains(.maskControl) { value.insert(.control) }
        if flags.contains(.maskAlternate) { value.insert(.option) }
        if flags.contains(.maskCommand) { value.insert(.command) }
        if flags.contains(.maskAlphaShift) { value.insert(.capsLock) }
        if flags.contains(.maskSecondaryFn) { value.insert(.function) }
        self = value
    }
}

enum KeyCodeFormatter {
    static func label(for keyCode: UInt16) -> String {
        commonLabels[keyCode] ?? "Key \(keyCode)"
    }

    private static let commonLabels: [UInt16: String] = [
        0: "A", 1: "S", 2: "D", 3: "F", 4: "H", 5: "G", 6: "Z", 7: "X",
        8: "C", 9: "V", 11: "B", 12: "Q", 13: "W", 14: "E", 15: "R",
        16: "Y", 17: "T", 18: "1", 19: "2", 20: "3", 21: "4", 22: "6",
        23: "5", 24: "=", 25: "9", 26: "7", 27: "-", 28: "8", 29: "0",
        30: "]", 31: "O", 32: "U", 33: "[", 34: "I", 35: "P", 36: "Return",
        37: "L", 38: "J", 39: "'", 40: "K", 41: ";", 42: "\\", 43: ",",
        44: "/", 45: "N", 46: "M", 47: ".", 48: "Tab", 49: "Space",
        50: "`", 51: "Delete", 53: "Escape", 55: "Command", 56: "Shift",
        57: "Caps Lock", 58: "Option", 59: "Control", 63: "Fn"
    ]
}
