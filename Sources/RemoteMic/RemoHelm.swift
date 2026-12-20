import AppKit
import SwiftUI
import CoreBluetooth

@MainActor
final class HelmSession: ObservableObject {
    let model = BridgeAppModel()
    lazy var language = LocalizationStore(settings: model.settings)
    @Published private(set) var active = false
    @Published private(set) var switching = false
    @Published private(set) var officialOpen = false
    @Published var hint = ""
    @Published var permission = HIDPermissionSnapshot.current
    private var observers: [NSObjectProtocol] = []
    private var official: [NSRunningApplication] {
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.hd838a.RemoteMic")
    }
    init() {
        let center = NSWorkspace.shared.notificationCenter
        let events: [(Notification.Name, SystemAudioLifecycleEvent)] = [
            (NSWorkspace.screensDidSleepNotification,.screenDidSleep),
            (NSWorkspace.screensDidWakeNotification,.screenDidWake),
            (NSWorkspace.sessionDidResignActiveNotification,.sessionDidResignActive),
            (NSWorkspace.sessionDidBecomeActiveNotification,.sessionDidBecomeActive),
            (NSWorkspace.willSleepNotification,.systemWillSleep),
            (NSWorkspace.didWakeNotification,.systemDidWake)]
        for (name,event) in events {
            observers.append(center.addObserver(forName:name, object:nil, queue:.main) { [weak self] _ in
                Task { @MainActor in
                    if self?.active == true { self?.model.handleSystemAudioLifecycle(event) }
                }
            })
        }
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            observers.append(center.addObserver(forName:name,object:nil,queue:.main) { [weak self] _ in
                Task { @MainActor in self?.refresh() }
            })
        }
        // 只处理实时语音。不存储录音或听写内容。
        model.settings.localTranscriptHistoryEnabled = false
        model.settings.localOriginalAudioRecordingEnabled = false
        if model.settings.selectedAudioDeviceUID.isEmpty {
            let devices = CoreAudioDeviceCatalog.outputDevices()
            if let device = DoubaoAudioDevicePolicy.device(in:devices) ??
                devices.first(where: { $0.isVoiceLoopback }) {
                model.settings.selectedAudioDeviceUID = device.uid
            }
        }
        refresh()
        if UserDefaults.standard.bool(forKey:"helm.startOnOpen") && !officialOpen { start() }
    }
    func refresh() {
        officialOpen = !official.isEmpty
        if active && officialOpen {
            pause()
            hint = "检测到无线麦已启动，遥舵已暂停，避免重复触发。"
        }
        permission = .current
        if active { model.refreshHIDAfterPermissionChange() }
        model.loginItemService.refresh()
    }
    func start() {
        guard !active, official.isEmpty, !switching else { return }
        hint = ""
        active = true
        UserDefaults.standard.set(true, forKey:"helm.startOnOpen")
        model.startIfNeeded()
    }
    func switchToHelm() {
        guard !switching else { return }
        switching = true
        for app in official { _ = app.terminate() }
        Task {
            for _ in 0..<40 {
                if official.isEmpty { break }
                try? await Task.sleep(for:.milliseconds(200))
            }
            switching = false
            refresh()
            if officialOpen { hint = "请从无线麦菜单正常退出后再连接。" }
            else { start() }
        }
    }
    func pause() {
        active = false
        model.stop()
        UserDefaults.standard.set(false,forKey:"helm.startOnOpen")
    }
}

@main
struct RemoHelm: App {
    @StateObject private var session = HelmSession()
    var body: some Scene {
        Window("遥舵 · RemoHelm", id:"main") {
            SettingsView(session: session)
                .environmentObject(session.language)
        }.windowStyle(.hiddenTitleBar).defaultSize(width:1020,height:740)
        MenuBarExtra("遥舵",systemImage:"dot.radiowaves.left.and.right") {
            HelmMenu(session:session)
        }
    }
}

struct HelmMenu: View {
    @ObservedObject var session: HelmSession
    @Environment(\.openWindow) private var openWindow
    var body: some View {
        Button("打开遥舵") {
            openWindow(id:"main")
            NSApp.activate()
        }
        if session.active { Button("暂停连接") { session.pause() } }
        else if !session.officialOpen { Button("开始连接") { session.start() } }
        Divider()
        Button("退出遥舵") { NSApp.terminate(nil) }
    }
}
