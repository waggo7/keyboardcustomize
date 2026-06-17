import KeyboardGUICore
import SwiftUI

struct PlanningView: View {
    @ObservedObject var model: KeyboardWorkbenchModel
    @State private var editingPresetIndex: Int? = nil

    var body: some View {
        HSplitView {
            leftColumn
            rightColumn
        }
        .sheet(item: Binding(
            get: { editingPresetIndex.map { EditingPreset(index: $0) } },
            set: { editingPresetIndex = $0?.index }
        )) { item in
            RGBPresetEditorView(preset: $model.profile.rgbPresets[item.index])
                .frame(minWidth: 420, minHeight: 480)
        }
    }

    // MARK: Left column

    private var leftColumn: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Macro Drafts", systemImage: "wand.and.stars")
                    .holoSectionTitle()
                Spacer()
                Button { model.addMacroDraft() } label: {
                    Label("Add Macro", systemImage: "plus")
                }
            }
            List(model.profile.macroRecipes) { macro in
                VStack(alignment: .leading) {
                    Text(macro.name)
                    Text("\(macro.steps.count) planned steps")
                        .foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)

            HStack {
                Label("RGB Presets", systemImage: "paintpalette")
                    .holoSectionTitle()
                Spacer()
                Button { model.addRGBPreset() } label: {
                    Label("Add RGB", systemImage: "plus")
                }
            }
            List(model.profile.rgbPresets.indices, id: \.self) { idx in
                let preset = model.profile.rgbPresets[idx]
                Button {
                    editingPresetIndex = idx
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(preset.name)
                            Text("\(preset.effect.rawValue), \(preset.zones.count) zone(s)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        // Color swatches
                        HStack(spacing: 3) {
                            ForEach(preset.zones.prefix(4)) { zone in
                                Circle()
                                    .fill(Color(
                                        red: zone.color.redDouble,
                                        green: zone.color.greenDouble,
                                        blue: zone.color.blueDouble
                                    ))
                                    .frame(width: 12, height: 12)
                                    .overlay(Circle().stroke(Color(white: 0.6), lineWidth: 0.5))
                            }
                        }
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .buttonStyle(.plain)
            }
            .scrollContentBackground(.hidden)
        }
        .tint(HoloTheme.cyan)
        .frame(minWidth: 380)
        .padding(20)
    }

    // MARK: Right column

    private var rightColumn: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Dry-Run Adapter Preview", systemImage: "eye.circle")
                .holoSectionTitle()

            // Razer device badge
            deviceBadge

            if let preview = model.adapterPreview {
                HStack(spacing: 6) {
                    Image(systemName: statusIcon(preview.status))
                        .foregroundStyle(statusColor(preview.status))
                    Text(preview.status.rawValue.capitalized)
                        .font(.headline)
                }
                Text(preview.message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                if !preview.packetPreview.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(preview.packetPreview, id: \.self) { packet in
                            Text(packet)
                                .font(.system(.caption, design: .monospaced))
                                .foregroundStyle(HoloTheme.accent)
                        }
                    }
                    .padding(10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color.white.opacity(0.4), lineWidth: 0.8))
                }
            } else {
                Text("Add a macro or RGB preset to preview the intent-level plan.")
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .frame(minWidth: 360, maxWidth: .infinity, alignment: .leading)
        .padding(20)
    }

    private var deviceBadge: some View {
        HStack(spacing: 7) {
            Image(systemName: model.hasRazerDevice ? "checkmark.circle.fill" : "exclamationmark.circle")
                .foregroundStyle(model.hasRazerDevice ? HoloTheme.accent : HoloTheme.keySubText)
            Text(model.hasRazerDevice
                 ? "Razer device detected — Chroma preview active"
                 : "No Razer device — read-only mode")
                .font(.caption.weight(.medium))
                .foregroundStyle(model.hasRazerDevice ? HoloTheme.accent : HoloTheme.keySubText)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(
            model.hasRazerDevice ? HoloTheme.glow.opacity(0.5) : Color(white: 0.7).opacity(0.4),
            lineWidth: 0.8)
        )
    }

    private func statusIcon(_ status: DeviceAdapterResult.Status) -> String {
        switch status {
        case .supported:          return "checkmark.circle.fill"
        case .unsupported:        return "xmark.circle"
        case .needsConfirmation:  return "exclamationmark.triangle.fill"
        }
    }

    private func statusColor(_ status: DeviceAdapterResult.Status) -> Color {
        switch status {
        case .supported:          return HoloTheme.accent
        case .unsupported:        return HoloTheme.keySubText
        case .needsConfirmation:  return .orange
        }
    }
}

// Hashable wrapper so we can use .sheet(item:).
private struct EditingPreset: Identifiable {
    let index: Int
    var id: Int { index }
}
