import Foundation

public final class KeyboardStateEngine {
    public private(set) var events: [KeyboardEvent] = []

    private let bufferLimit: Int
    private let stuckKeyThreshold: TimeInterval
    private let rolloverWindow: TimeInterval
    private var pressedKeyDownTimes: [UInt16: TimeInterval] = [:]
    private var activeModifiers: KeyboardModifierSet = []
    private var toggleWindows: [UInt16: [TimeInterval]] = [:]
    private var recentChord = RecentChord()

    public init(bufferLimit: Int = 2_000, stuckKeyThreshold: TimeInterval = 3.0, rolloverWindow: TimeInterval = 0.08) {
        self.bufferLimit = max(1, bufferLimit)
        self.stuckKeyThreshold = stuckKeyThreshold
        self.rolloverWindow = rolloverWindow
    }

    public func ingest(_ event: KeyboardEvent) {
        events.append(event)
        if events.count > bufferLimit {
            events.removeFirst(events.count - bufferLimit)
        }

        activeModifiers = event.modifiers

        switch event.eventType {
        case .keyDown:
            pressedKeyDownTimes[event.keyCode] = event.timestamp
            updateChord(with: event)
            trackToggleCandidate(event)
        case .keyUp:
            pressedKeyDownTimes.removeValue(forKey: event.keyCode)
            trackToggleCandidate(event)
        case .flagsChanged:
            break
        }
    }

    public func reset() {
        events.removeAll(keepingCapacity: true)
        pressedKeyDownTimes.removeAll(keepingCapacity: true)
        activeModifiers = []
        toggleWindows.removeAll(keepingCapacity: true)
        recentChord = RecentChord()
    }

    public func snapshot(now: TimeInterval? = nil) -> KeyboardStateSnapshot {
        let referenceTime = now ?? events.last?.timestamp ?? Date().timeIntervalSinceReferenceDate
        var warnings: Set<KeyboardWarning> = []

        for (keyCode, timestamp) in pressedKeyDownTimes where referenceTime - timestamp >= stuckKeyThreshold {
            warnings.insert(.missingKeyUp(keyCode: keyCode))
        }

        for (keyCode, timestamps) in toggleWindows where timestamps.count >= 4 {
            warnings.insert(.repeatedToggle(keyCode: keyCode))
        }

        if recentChord.keyCodes.count >= 3 {
            warnings.insert(.likelyRollover(keyCodes: recentChord.keyCodes))
        }

        return KeyboardStateSnapshot(
            pressedKeyCodes: Set(pressedKeyDownTimes.keys),
            activeModifiers: activeModifiers,
            inferredLayer: inferLayer(),
            warnings: warnings,
            recentChord: recentChord,
            eventCount: events.count
        )
    }

    private func updateChord(with event: KeyboardEvent) {
        if let startedAt = recentChord.startedAt, event.timestamp - startedAt <= rolloverWindow {
            recentChord.keyCodes.insert(event.keyCode)
        } else {
            recentChord = RecentChord(keyCodes: [event.keyCode], startedAt: event.timestamp)
        }
    }

    private func trackToggleCandidate(_ event: KeyboardEvent) {
        guard event.keyCode == 57 || event.keyCode == 53 || event.keyCode == 63 else {
            return
        }

        var timestamps = toggleWindows[event.keyCode, default: []]
        timestamps.append(event.timestamp)
        let cutoff = event.timestamp - 0.5
        toggleWindows[event.keyCode] = timestamps.filter { $0 >= cutoff }
    }

    private func inferLayer() -> String? {
        if activeModifiers.contains(.function) {
            return "Fn"
        }
        if pressedKeyDownTimes.keys.contains(63) {
            return "Fn candidate"
        }
        return nil
    }
}
