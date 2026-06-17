import SwiftUI

struct ContentView: View {
    @ObservedObject var model: KeyboardWorkbenchModel

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $model.selectedSection)
        } detail: {
            ZStack {
                HolographicBackground()
                VStack(spacing: 0) {
                    PermissionBanner(model: model)
                    detailView
                }
            }
        }
        .preferredColorScheme(.light)
        .toolbar {
            ToolbarItemGroup {
                Button {
                    model.refreshDevices()
                } label: {
                    Label("Refresh Devices", systemImage: "arrow.clockwise")
                }
                Button {
                    model.clearEvents()
                } label: {
                    Label("Clear Events", systemImage: "trash")
                }
            }
        }
    }

    @ViewBuilder
    private var detailView: some View {
        switch model.selectedSection ?? .monitor {
        case .monitor:
            MonitorView(model: model)
        case .devices:
            DevicesView(model: model)
        case .profiles:
            ProfilesView(model: model)
        case .plans:
            PlanningView(model: model)
        }
    }
}
