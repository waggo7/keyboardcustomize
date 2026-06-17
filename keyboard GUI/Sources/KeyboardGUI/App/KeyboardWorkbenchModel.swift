import Combine
import Foundation
import KeyboardGUICore

// MARK: - HUD size

enum HUDSize: String, CaseIterable, Identifiable {
    case small  = "S"
    case medium = "M"
    case large  = "L"
    case custom = "Custom"

    var id: String { rawValue }

    var scale: CGFloat {
        switch self {
        case .small:  return 0.7
        case .medium: return 1.0
        case .large:  return 1.4
        case .custom: return 1.0  // overridden by hudScale
        }
    }
}

// MARK: - Model

@MainActor
final class KeyboardWorkbenchModel: ObservableObject {
    @Published var permissionStatus: PermissionStatus = PermissionService.status()
    @Published var devices: [KeyboardDevice] = []
    @Published var events: [KeyboardEvent] = []
    @Published var snapshot: KeyboardStateSnapshot = .empty
    @Published var selectedSection: WorkbenchSection? = .monitor
    @Published var profile: DeviceProfile = .starter
    @Published var adapterPreview: DeviceAdapterResult?
    @Published var captureError: String?
    @Published var isMonitoring = false
    @Published var hudLayoutKind: HUDLayout.Kind = .tenkeyless
    @Published var hudSize: HUDSize = .medium
    @Published var hudScale: CGFloat = 1.0

    var hudLayout: HUDLayout { .make(hudLayoutKind) }

    var effectiveHUDScale: CGFloat {
        hudSize == .custom ? hudScale : hudSize.scale
    }

    var hasRazerDevice: Bool {
        devices.contains { $0.vendorID == 0x1532 }
    }

    private let stateEngine = KeyboardStateEngine(bufferLimit: 5_000)
    private let eventTap = EventTapService()
    private let deviceService = HIDDeviceService()
    private var lastSnapshotPublish = Date.distantPast

    private var adapter: DeviceAdapter {
        hasRazerDevice ? RazerHIDAdapter() : ReadOnlyDeviceAdapter()
    }

    init() {
        refreshDevices()
        startMonitoring()
        previewFirstPlan()
    }

    func refreshPermissionStatus() {
        permissionStatus = PermissionService.status()
    }

    func requestPermissions() {
        permissionStatus = PermissionService.requestTrust()
    }

    func refreshDevices() {
        devices = deviceService.listKeyboardDevices()
        hudLayoutKind = HUDLayout.suggested(for: devices.first).kind
    }

    func startMonitoring() {
        guard !isMonitoring else { return }
        do {
            try eventTap.start { [weak self] event in
                Task { @MainActor in
                    self?.ingest(event)
                }
            }
            isMonitoring = true
            captureError = nil
        } catch {
            captureError = error.localizedDescription
            isMonitoring = false
        }
        refreshPermissionStatus()
    }

    func stopMonitoring() {
        eventTap.stop()
        isMonitoring = false
    }

    func clearEvents() {
        stateEngine.reset()
        events = []
        snapshot = .empty
    }

    func addMacroDraft() {
        profile.macroRecipes.append(
            MacroRecipe(name: "New macro draft", steps: [.keyPress(keyCode: 4), .delay(milliseconds: 100)])
        )
        previewFirstPlan()
    }

    func addRGBPreset() {
        profile.rgbPresets.append(
            RGBPreset(name: "New RGB preset", zones: [RGBZone(name: "All keys", color: RGBColor(red: 80, green: 180, blue: 255))], effect: .solid)
        )
        previewFirstPlan()
    }

    func saveProfile() {
        do {
            try ProfileStore.save(profile, to: Self.defaultProfileURL)
        } catch {
            captureError = "Profile save failed: \(error.localizedDescription)"
        }
    }

    func loadProfile() {
        do {
            profile = try ProfileStore.load(from: Self.defaultProfileURL)
            previewFirstPlan()
        } catch {
            captureError = "Profile load failed: \(error.localizedDescription)"
        }
    }

    func previewFirstPlan() {
        let device = devices.first ?? KeyboardDevice(vendorID: 0, productID: 0, transport: .unknown, manufacturer: nil, productName: "Unselected keyboard")
        let command: DeviceCommand
        if let preset = profile.rgbPresets.first {
            command = .rgbPreset(preset)
        } else if let macro = profile.macroRecipes.first {
            command = .macro(macro)
        } else {
            adapterPreview = nil
            return
        }

        let adapterSnapshot = adapter
        Task {
            let result = await adapterSnapshot.dryRun(command, for: device)
            await MainActor.run {
                self.adapterPreview = result
            }
        }
    }

    private func ingest(_ event: KeyboardEvent) {
        stateEngine.ingest(event)
        events = Array(stateEngine.events.suffix(200).reversed())

        let now = Date()
        if now.timeIntervalSince(lastSnapshotPublish) >= 1.0 / 60.0 {
            snapshot = stateEngine.snapshot()
            lastSnapshotPublish = now
        }
    }

    private static var defaultProfileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base
            .appendingPathComponent("KeyboardGUI", isDirectory: true)
            .appendingPathComponent("default-profile.json")
    }
}

enum WorkbenchSection: String, CaseIterable, Identifiable {
    case monitor = "Monitor"
    case devices = "Devices"
    case profiles = "Profiles"
    case plans = "Macro/RGB Plans"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .monitor:  return "waveform.path.ecg"
        case .devices:  return "keyboard"
        case .profiles: return "doc.text"
        case .plans:    return "slider.horizontal.3"
        }
    }
}
