import AppKit
import SwiftUI
import KeyboardGUICore

@main
struct KeyboardGUIApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = KeyboardWorkbenchModel()

    var body: some Scene {
        WindowGroup("Keyboard GUI") {
            ContentView(model: model)
                .frame(minWidth: 720, idealWidth: 980, minHeight: 460, idealHeight: 640)
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Refresh Devices") {
                    model.refreshDevices()
                }
                .keyboardShortcut("r", modifiers: [.command])

                Button("Clear Events") {
                    model.clearEvents()
                }
                .keyboardShortcut("k", modifiers: [.command, .shift])
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}
