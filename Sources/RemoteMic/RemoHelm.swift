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
            HelmPanel(session: session, model: session.model, settings: session.model.settings,
                      login: session.model.loginItemService)
                .environmentObject(session.language)
                .frame(minWidth:720,minHeight:570)
        }.defaultSize(width:800,height:660)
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

private enum Panel: String, CaseIterable, Identifiable {
    case voice = "连接与语音", keys = "按键", permission = "权限", about = "关于"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .voice: return "waveform"
        case .keys: return "keyboard"
        case .permission: return "hand.raised"
        case .about: return "info.circle"
        }
    }
}
struct HelmPanel: View {
    @ObservedObject var session: HelmSession
    @ObservedObject var model: BridgeAppModel
    @ObservedObject var settings: AppSettings
    @ObservedObject var login: LoginItemService
    @EnvironmentObject private var lang: LocalizationStore
    @State private var page: Panel = .voice
    @State private var switchPrompt = false
    @State private var edit: RemoteButton?
    @State private var trigger: ButtonTrigger = .singleClick
    @State private var reset = false
    @State private var testText = ""
    private let accent = Color(red:0.02,green:0.49,blue:0.52)
    private var status: String {
        if session.switching { return "正在切换…" }
        if session.officialOpen { return "无线麦正在运行" }
        if !session.active { return "尚未连接" }
        if model.isStreaming { return "正在接收语音" }
        return model.connectionStatus.text(using:lang)
    }
    var body: some View {
        NavigationSplitView {
            List(Panel.allCases, selection:$page) { tab in
                Label(tab.rawValue,systemImage:tab.icon).tag(tab)
            }
            .navigationSplitViewColumnWidth(min:154,ideal:168,max:200)
            .safeAreaInset(edge:.bottom) {
                HStack { Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:34,height:34)
                    VStack(alignment:.leading) { Text("遥舵").font(.headline); Text("RemoHelm").font(.caption).foregroundStyle(.secondary) }
                    Spacer()
                }.padding(14)
            }
        } detail: {
            Form {
                if page != .about {
                    Section {
                        HStack(spacing:12) {
                            Image(systemName:model.isStreaming ? "waveform" : "dot.radiowaves.left.and.right")
                                .font(.title2).foregroundStyle(.white).frame(width:42,height:42)
                                .background(model.isConnected && session.active ? accent : .gray, in:RoundedRectangle(cornerRadius:12))
                            VStack(alignment:.leading,spacing:4) {
                                Text(status).font(.headline)
                                Text(session.officialOpen ? "切换后无线麦会退出，原有设置会保留。" :
                                        session.active ? "小米蓝牙遥控器 2 / 2 Pro" : "先在系统蓝牙设置里配对遥控器。")
                                    .font(.callout).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if session.active {
                                Button("重连") { model.reconnect() }
                                Button("暂停") { session.pause() }
                            } else {
                                Button(session.officialOpen ? "切换到遥舵" : "开始连接") {
                                    if session.officialOpen { switchPrompt = true } else { session.start() }
                                }.buttonStyle(.borderedProminent).disabled(session.switching)
                            }
                        }
                        if !session.hint.isEmpty { Text(session.hint).foregroundStyle(.secondary) }
                    }
                }
                switch page {
                case .voice: voice
                case .keys: keys
                case .permission: permissions
                case .about: about
                }
            }.formStyle(.grouped).navigationTitle(page.rawValue)
        }
        .tint(accent)
        .alert("退出无线麦并连接遥舵？",isPresented:$switchPrompt) {
            Button("切换") { session.switchToHelm() }
            Button("取消",role:.cancel) {}
        } message: { Text("请等当前语音输入结束。再次打开无线麦时，遥舵会暂停。") }
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.didBecomeActiveNotification)) { _ in session.refresh() }
        .onAppear { model.refreshAudioDevices(); session.refresh() }
    }
    @ViewBuilder private var voice: some View {
        Section("语音通道") {
            Picker("虚拟麦克风",selection:$settings.selectedAudioDeviceUID) {
                Text("请选择设备").tag("")
                if !settings.selectedAudioDeviceUID.isEmpty && !model.audioDevices.contains(where:{ $0.isVoiceLoopback && $0.uid == settings.selectedAudioDeviceUID }) {
                    Text("上次选择的设备暂不可用").tag(settings.selectedAudioDeviceUID)
                }
                ForEach(model.audioDevices.filter { $0.isVoiceLoopback }) { device in
                    Text(device.name).tag(device.uid)
                }
            }.onChange(of:settings.selectedAudioDeviceUID) { _,_ in if session.active { model.applyAudioSettings() } }
            HStack {
                Text(model.audioDevices.contains(where: { $0.isVoiceLoopback }) ? "输入法和遥舵要选同一个虚拟音频设备。" : "语音需要 MiRemoteV 2ch 或 BlackHole 2ch。").foregroundStyle(.secondary)
                Spacer(); Button("刷新设备") { model.refreshAudioDevices() }
            }
            Picker("按住语音键时触发",selection:Binding(get:{ settings.voiceKeyMode },set:{
                if session.active { model.setVoiceKeyMode($0) } else { settings.voiceKeyMode = $0; settings.voiceFnTapModeEnabled = false }
            })) {
                ForEach(VoiceKeyMode.allCases) { m in Text(m.title).tag(m) }
            }.disabled(model.isStreaming)
            if settings.voiceKeyMode == .function {
                Toggle("使用 Fn 轻点模式（适合 Typeless）",isOn:Binding(get:{settings.voiceFnTapModeEnabled},set:{
                    if session.active {model.setVoiceFnTapModeEnabled($0)} else {settings.voiceFnTapModeEnabled=$0}
                }))
            }
            if session.active {
                Text(model.audioStatus.text(using:lang)).foregroundStyle(.secondary)
                Text(model.voiceShortcutStatus.text(using:lang)).foregroundStyle(.secondary)
            }
        }
        Section("输入测试") {
            TextField("点这里，按住语音键说话，松开后检查文字",text:$testText,axis:.vertical).lineLimit(2...4)
            HStack {
                Text("语音转文字由你选择的输入法完成。").foregroundStyle(.secondary)
                Spacer(); Button("清空") { testText = "" }.disabled(testText.isEmpty)
            }
        }
        Section {
            HStack {
                Label(session.permission.inputMonitoringGranted && session.permission.accessibilityGranted ? "快捷键权限已就绪" : "检查快捷键和蓝牙权限",systemImage:"checklist")
                Spacer()
                Button("查看权限") { page = .permission }
            }
        }
    }
    @ViewBuilder private var keys: some View {
        Section {
            Toggle("启用自定义按键",isOn:$settings.customMappingEnabled).onChange(of:settings.customMappingEnabled) { _,_ in
                if session.active {model.applyHIDSettings()}
            }
            if settings.remoteDeviceProfiles.count > 1 {
                Picker("设置遥控器",selection:Binding(get:{settings.selectedRemoteProfileID},set:{if let id = $0 {model.selectRemoteProfile(id)}})) {
                    ForEach(settings.remoteDeviceProfiles) { p in
                        Text(p.customName.isEmpty ? lang.text(p.displayNameFallbackKey) : p.customName).tag(Optional(p.id))
                    }
                }
            }
            if session.active { Text(model.hidStatus.text(using:lang)).foregroundStyle(.secondary) }
            Picker("触发方式",selection:$trigger) {
                ForEach(ButtonTrigger.allCases) { t in Text(t.displayName(using:lang)).tag(t) }
            }.pickerStyle(.segmented)
        }
        Section("普通按键") {
            ForEach(RemoteButton.allCases) { button in
                HStack {
                    let choice = settings.configuredAction(for:button,trigger:trigger)
                    Picker(button.displayName(using:lang),selection:Binding(get:{settings.configuredAction(for:button,trigger:trigger).action},set:{ action in
                        settings.setAction(action,for:button,trigger:trigger)
                        if action == .customShortcut { edit = button }
                        if session.active { model.applyHIDSettings() }
                    })) {
                        ForEach(ButtonAction.allCases.filter { action in
                            ![.openCustomApplication,.toggleLongRecording].contains(action) || choice.action == action
                        }) { action in Text(action.displayName(using:lang)).tag(action) }
                    }
                    if choice.action == .customShortcut {
                        Button(choice.shortcut?.displayName(using:lang) ?? "选择快捷键") { edit = button }
                    }
                }
            }
        }.disabled(!settings.customMappingEnabled)
        Section {
            Button("恢复默认按键") { reset = true }
                .alert("恢复当前遥控器的默认按键？",isPresented:$reset) {
                    Button("恢复",role:.destructive) {settings.resetBindings(); if session.active {model.applyHIDSettings()} }
                    Button("取消",role:.cancel) {}
                }
        }.sheet(item:$edit) { button in
            VStack(alignment:.leading,spacing:14) {
                Text(button.displayName(using:lang) + " · " + trigger.displayName(using:lang)).font(.title2)
                ScrollView {
                    KeyboardShortcutPicker(shortcut:settings.configuredAction(for:button,trigger:trigger).shortcut,onSelect:{ shortcut in
                        settings.setShortcut(shortcut,for:button,trigger:trigger)
                        if session.active {model.applyHIDSettings()}
                        edit = nil
                    })
                }
                HStack { Spacer(); Button("关闭") { edit = nil }.keyboardShortcut(.cancelAction) }
            }.padding(24).frame(width:780,height:510)
        }
    }
    @ViewBuilder private var permissions: some View {
        Section("系统权限") {
            access("蓝牙",CBManager.authorization == .allowedAlways,"接收实体遥控器的按键和语音。","Privacy_Bluetooth")
            access("输入监控",session.permission.inputMonitoringGranted,"识别遥控器的普通按键。","Privacy_ListenEvent")
            access("辅助功能",session.permission.accessibilityGranted,"将快捷键发送给当前应用。","Privacy_Accessibility")
            Button("重新检查") { session.refresh() }
        }
        Section {
            Text("首次使用时先点“开始连接”。如果列表中没有遥舵，点击下方按钮发起权限请求。macOS 提示重启时，请退出并重新打开遥舵。")
            Button("请求输入监控") { _ = HIDRemoteMonitor.requestInputMonitoringAccess() }
            Button("请求辅助功能") { _ = KeyboardInjector.requestAccessibilityAccess() }
        }
    }
    private func access(_ name:String,_ ok:Bool,_ purpose:String,_ anchor:String) -> some View {
        HStack {
            VStack(alignment:.leading) { Text(name); Text(purpose).font(.caption).foregroundStyle(.secondary) }
            Spacer()
            if ok { Label("已允许",systemImage:"checkmark.circle.fill").foregroundStyle(.green) }
            else { Button("打开设置") { if let u=URL(string:"x-apple.systempreferences:com.apple.preference.security?"+anchor) { NSWorkspace.shared.open(u) } } }
        }
    }
    @ViewBuilder private var about: some View {
        Section {
            HStack(spacing:16) {
                Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:84,height:84)
                VStack(alignment:.leading,spacing:5) {
                    Text("遥舵 · RemoHelm").font(.title)
                    Text("版本 " + (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "开发版"))
                    Text("用遥控器控制 Mac，按住语音键输入。").foregroundStyle(.secondary)
                }
            }
            Toggle("登录后自动启动",isOn:Binding(get:{login.isEnabled},set:{login.setEnabled($0)}))
            if login.requiresApproval || login.didFailToUpdate {Button("检查登录项") {login.openLoginItemsSettings()}}
        }
        Section("版本与源码") {
            Link("在 GitHub 查看新版",destination:AppLinks.githubRepository.appendingPathComponent("releases/latest"))
            Link("项目主页与使用说明",destination:AppLinks.githubRepository)
            Text("仅在你点击链接时打开浏览器。遥舵不会自动检查或安装更新。")
        }
        Section("开源许可") {
            Text("基于 SayAll 1.9.21 的独立修改版，采用 GPL-3.0-only。与上游项目独立维护。")
            Button("查看许可") {
                if let file=Bundle.main.url(forResource:"LICENSE",withExtension:"md") { NSWorkspace.shared.open(file) }
            }
        }
    }
}
