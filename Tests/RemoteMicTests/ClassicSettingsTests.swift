import Foundation
import Testing
@testable import RemoteMic

@Suite("旧版布局与配置")
struct ClassicSettingsTests {
    @Test func mappingCoversAllButtons() {
        let rows = RemoteMappingLayout.buttonPlacements
        #expect(rows.count == 12)
        #expect(Set(rows.map(\.button)) == Set(RemoteButton.allCases))
        for row in rows {
            let p = RemoteMappingLayout.remotePoint(for:row.anchor,canvasWidth:800)
            #expect(p.x > 300 && p.x < 500)
            #expect(p.y > 80 && p.y < 490)
        }
    }

    @Test func lockAndPermissions() {
        #expect(MappingSelectionPolicy.selection(current:.back,activeButtons:[.ok],isLocked:true) == .back)
        #expect(MappingSelectionPolicy.selection(current:.back,activeButtons:[.ok],isLocked:false) == .ok)
        #expect(MappingPermissionPolicy.requiresPrompt(enabled:true,inputMonitoringGranted:false,accessibilityGranted:true))
        #expect(!MappingPermissionPolicy.requiresPrompt(enabled:true,inputMonitoringGranted:true,accessibilityGranted:true))
    }

    @Test func localStatsAndSettingsRoundTrip() {
        let suite = "RemoHelmTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName:suite)!
        defer { defaults.removePersistentDomain(forName:suite) }
        let prefs = AppSettings(defaults: defaults)
        let now = Date()
        prefs.recordButtonPress(at:now)
        prefs.recordVoiceDuration(4.7,at:now)
        #expect(prefs.usageStatistics(for:.today,at:now).buttonPressCount == 1)
        #expect(UsageStatisticsPresentation.wholeSeconds(prefs.usageStatistics(for:.total).voiceDuration) == 5)
        prefs.voiceKeyMode = .rightOption
        prefs.setAction(.commandCopy,for:.ok,trigger:.doubleClick)
        prefs.selectedAudioDeviceUID = "MiRemoteV2ch_UID"
        let data = try! prefs.exportedConfigurationData()
        prefs.voiceKeyMode = .function
        prefs.resetBindings()
        try! prefs.importConfiguration(from:data)
        #expect(prefs.voiceKeyMode == .rightOption)
        #expect(prefs.configuredAction(for:.ok,trigger:.doubleClick).action == .commandCopy)
        #expect((try? prefs.importConfiguration(from:Data())) == nil)
        #expect(prefs.voiceKeyMode == .rightOption)
    }
}
