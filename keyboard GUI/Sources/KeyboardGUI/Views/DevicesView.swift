import SwiftUI

struct DevicesView: View {
    @ObservedObject var model: KeyboardWorkbenchModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Detected Keyboards", systemImage: "keyboard")
                    .holoSectionTitle()
                Spacer()
                Button("Refresh") {
                    model.refreshDevices()
                }
                .tint(HoloTheme.cyan)
            }
            Table(model.devices) {
                TableColumn("Product") { device in
                    Text(device.productName ?? "Unknown")
                }
                TableColumn("Manufacturer") { device in
                    Text(device.manufacturer ?? "Unknown")
                }
                TableColumn("VID") { device in
                    Text("\(device.vendorID)")
                        .monospacedDigit()
                }
                TableColumn("PID") { device in
                    Text("\(device.productID)")
                        .monospacedDigit()
                }
                TableColumn("Transport") { device in
                    Text(device.transport.rawValue)
                }
            }
            .scrollContentBackground(.hidden)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: HoloTheme.cornerRadius, style: .continuous))
        }
        .padding(20)
    }
}
