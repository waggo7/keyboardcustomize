import KeyboardGUICore
import SwiftUI

struct MonitorView: View {
    @ObservedObject var model: KeyboardWorkbenchModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                KeyboardHUDView(
                    layout: model.hudLayout,
                    pressed: model.snapshot.pressedKeyCodes,
                    modifiers: model.snapshot.activeModifiers,
                    isMonitoring: model.isMonitoring,
                    selectedKind: $model.hudLayoutKind,
                    hudSize: $model.hudSize,
                    hudScale: $model.hudScale
                )

                HStack(alignment: .top, spacing: 18) {
                    StatePanel(snapshot: model.snapshot, isMonitoring: model.isMonitoring)
                        .frame(width: 240)
                    WarningPanel(warnings: model.snapshot.warnings)
                        .frame(maxWidth: .infinity)
                }

                EventStreamPanel(events: model.events)

                if let captureError = model.captureError {
                    Label(captureError, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(HoloTheme.pink)
                        .font(.footnote)
                }
            }
            .padding(20)
        }
    }
}

private struct StatePanel: View {
    var snapshot: KeyboardStateSnapshot
    var isMonitoring: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(isMonitoring ? "Monitoring" : "Stopped",
                  systemImage: isMonitoring ? "record.circle" : "pause.circle")
                .holoSectionTitle()

            statRow("Events", "\(snapshot.eventCount)")
            statRow("Pressed",
                    snapshot.pressedKeyCodes.sorted().map(String.init).joined(separator: ", "),
                    placeholder: "—")
            statRow("Modifiers",
                    snapshot.activeModifiers.labels.joined(separator: ", "),
                    placeholder: "none")
            statRow("Layer", snapshot.inferredLayer, placeholder: "None")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPanel(glow: isMonitoring)
    }

    private func statRow(_ title: String, _ value: String?, placeholder: String = "—") -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 72, alignment: .leading)
            Text(value?.isEmpty == false ? value! : placeholder)
                .font(.system(.callout, design: .rounded))
                .foregroundStyle(.primary)
                .textSelection(.enabled)
            Spacer(minLength: 0)
        }
    }
}

private struct WarningPanel: View {
    var warnings: Set<KeyboardWarning>

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Problem Detector", systemImage: "waveform.badge.magnifyingglass")
                .holoSectionTitle()
            if warnings.isEmpty {
                Label("No stuck keys, rollover hints, or repeated toggles detected.",
                      systemImage: "checkmark.seal")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(warnings.sorted { $0.id < $1.id }) { warning in
                    Label(warning.message, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(HoloTheme.pink)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassPanel()
    }
}

private struct EventStreamPanel: View {
    var events: [KeyboardEvent]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Event Stream", systemImage: "list.bullet.rectangle")
                .holoSectionTitle()
            Table(events) {
                TableColumn("Time") { event in
                    Text(String(format: "%.3f", event.timestamp)).monospacedDigit()
                }
                TableColumn("Type") { event in Text(event.eventType.rawValue) }
                TableColumn("Code") { event in Text("\(event.keyCode)").monospacedDigit() }
                TableColumn("Label") { event in Text(event.interpretedLabel ?? "") }
                TableColumn("Modifiers") { event in
                    Text(event.modifiers.labels.joined(separator: " "))
                }
                TableColumn("Repeat") { event in
                    Image(systemName: event.isRepeat ? "checkmark" : "minus")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 260)
            .scrollContentBackground(.hidden)
        }
        .glassPanel()
    }
}
