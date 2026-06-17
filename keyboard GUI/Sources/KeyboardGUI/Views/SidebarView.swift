import SwiftUI

struct SidebarView: View {
    @Binding var selection: WorkbenchSection?

    var body: some View {
        List(WorkbenchSection.allCases, selection: $selection) { section in
            Label(section.rawValue, systemImage: section.systemImage)
                .tag(section)
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .background(HolographicBackground())
        .tint(HoloTheme.cyan)
        .navigationTitle("Keyboard GUI")
    }
}
