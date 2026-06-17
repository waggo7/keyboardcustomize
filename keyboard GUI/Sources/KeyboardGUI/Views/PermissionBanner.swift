import SwiftUI

struct PermissionBanner: View {
    @ObservedObject var model: KeyboardWorkbenchModel

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: model.permissionStatus.isTrusted ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(model.permissionStatus.isTrusted ? HoloTheme.cyan : HoloTheme.pink)
            Text(model.permissionStatus.message)
                .font(.callout)
                .lineLimit(2)
            Spacer()
            if !model.permissionStatus.isTrusted {
                Button("Request Permission") {
                    model.requestPermissions()
                }
            }
            Button("Refresh") {
                model.refreshPermissionStatus()
                model.startMonitoring()
            }
        }
        .buttonStyle(.borderless)
        .tint(HoloTheme.cyan)
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(HoloTheme.holographicSoft.opacity(0.5))
                .frame(height: 1)
        }
    }
}
