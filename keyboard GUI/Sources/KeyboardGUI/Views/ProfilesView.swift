import KeyboardGUICore
import SwiftUI

struct ProfilesView: View {
    @ObservedObject var model: KeyboardWorkbenchModel

    var body: some View {
        Form {
            Section("Profile") {
                TextField("Name", text: $model.profile.name)
                Picker("Layout", selection: $model.profile.layout) {
                    ForEach(KeyboardLayout.allCases, id: \.self) { layout in
                        Text(layout.rawValue.uppercased()).tag(layout)
                    }
                }
                TextEditor(text: $model.profile.notes)
                    .frame(minHeight: 90)
            }

            Section("FN / Layer Rules") {
                if model.profile.fnLayerRules.isEmpty {
                    Text("No layer rules saved yet. Label confusing FN sequences here once observed.")
                        .foregroundStyle(.secondary)
                }
                ForEach(model.profile.fnLayerRules) { rule in
                    Text("\(rule.layerName): trigger \(rule.triggerKeyCode)")
                }
            }

            Section("Persistence") {
                HStack {
                    Button("Save Profile") {
                        model.saveProfile()
                    }
                    Button("Load Profile") {
                        model.loadProfile()
                    }
                }
                Text("Profiles are local JSON plans. They do not write macros or RGB settings to hardware.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .tint(HoloTheme.cyan)
        .padding(20)
    }
}
