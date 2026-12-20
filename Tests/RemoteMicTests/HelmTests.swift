import Testing
import CoreGraphics
@testable import RemoteMic

@Suite("遥舵")
struct HelmTests {
    @Test func distinctLeftAndRightVoiceHolds() {
        let modes = VoiceKeyMode.allCases
        #expect(modes.count == 5)
        #expect(Set(modes.map(\.keyCode)).count == 5)
        #expect(VoiceKeyMode.leftOption.eventFlags != VoiceKeyMode.rightOption.eventFlags)
        #expect(VoiceKeyMode.leftCommand.eventFlags != VoiceKeyMode.rightCommand.eventFlags)
        for m in modes {
            var sent = [CGEventFlags]()
            for pressed in [true,false] {
                let ok = KeyboardInjector.setVoiceKeyPressed(m, isPressed:pressed, accessibilityTrusted:{true}) { code,down,flags in
                    sent.append(flags)
                    return code == m.keyCode && down == pressed
                }
                #expect(ok)
            }
            #expect(sent == [m.eventFlags, []])
        }
    }
    @Test func missingAccessDoesNotInjectAKey() {
        var count = 0
        let ok = KeyboardInjector.setVoiceKeyPressed(.rightOption,isPressed:true,accessibilityTrusted:{false}) { _,_,_ in count+=1; return true }
        #expect(!ok)
        #expect(count == 0)
    }
    @Test func onlyVirtualVoiceOutputs() {
        #expect(AudioDeviceInfo(id: 1, uid: "MiRemoteV2ch_UID", name: "MiRemoteV 2ch").isVoiceLoopback)
        #expect(AudioDeviceInfo(id: 2, uid: "BlackHole2ch_UID", name: "BlackHole 2ch").isVoiceLoopback)
        #expect(!AudioDeviceInfo(id: 3, uid: "speaker", name: "Mac Speakers").isVoiceLoopback)
    }
    @Test func xiaomiIdentifiers() {
        #expect(XiaomiRemoteModel.identified(by:"RC003") == .rc003)
        #expect(XiaomiRemoteModel.identified(by:"ARN9") == .rc003)
        #expect(XiaomiRemoteModel.identified(by:"other") == nil)
    }
}
