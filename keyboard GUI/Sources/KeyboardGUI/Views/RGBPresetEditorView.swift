import KeyboardGUICore
import SwiftUI

/// Sheet editor for a single RGB preset: name, effect, and per-zone color pickers.
struct RGBPresetEditorView: View {
    @Binding var preset: RGBPreset
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Preset") {
                    TextField("Name", text: $preset.name)
                    Picker("Effect", selection: $preset.effect) {
                        ForEach(RGBPreset.Effect.allCases, id: \.self) { effect in
                            Text(effect.rawValue.capitalized).tag(effect)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("Zones") {
                    ForEach($preset.zones) { $zone in
                        HStack {
                            TextField("Zone name", text: $zone.name)
                            Spacer()
                            ColorPicker("", selection: Binding(
                                get: {
                                    Color(
                                        red: zone.color.redDouble,
                                        green: zone.color.greenDouble,
                                        blue: zone.color.blueDouble
                                    )
                                },
                                set: { newColor in
                                    if let components = NSColor(newColor).usingColorSpace(.sRGB) {
                                        zone.color = RGBColor(
                                            normalizedRed: Double(components.redComponent),
                                            green: Double(components.greenComponent),
                                            blue: Double(components.blueComponent)
                                        )
                                    }
                                }
                            ), supportsOpacity: false)
                            .labelsHidden()
                        }
                    }
                    .onDelete { indexSet in
                        preset.zones.remove(atOffsets: indexSet)
                    }

                    Button {
                        preset.zones.append(
                            RGBZone(name: "Zone \(preset.zones.count + 1)",
                                    color: RGBColor(red: 80, green: 180, blue: 255))
                        )
                    } label: {
                        Label("Add Zone", systemImage: "plus.circle")
                    }
                    .tint(HoloTheme.accent)
                }

                Section {
                    previewSwatch
                } header: {
                    Text("Preview")
                }
            }
            .navigationTitle("Edit Preset")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .tint(HoloTheme.accent)
                }
            }
        }
        .preferredColorScheme(.light)
    }

    private var previewSwatch: some View {
        HStack(spacing: 6) {
            ForEach(preset.zones) { zone in
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color(
                        red: zone.color.redDouble,
                        green: zone.color.greenDouble,
                        blue: zone.color.blueDouble
                    ))
                    .frame(height: 28)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(Color(white: 0.7), lineWidth: 0.5)
                    )
            }
        }
        .padding(.vertical, 4)
    }
}
