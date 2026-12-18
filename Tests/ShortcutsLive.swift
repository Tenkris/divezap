// Opt in with DiveZap closed. Send Carbon events only to this test process.
import Carbon.HIToolbox

@main
struct ShortcutTest {
    @MainActor
    static func main() {
        var actions = [String]()
        var reference: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(kVK_Space), UInt32(controlKey | optionKey | cmdKey),
            EventHotKeyID(signature: 0x41414141, id: 12), GetApplicationEventTarget(), UInt32(kEventHotKeyExclusive), &reference)
        guard status == noErr else { fatalError("Quit DiveZap and free the push-to-talk shortcut before testing") }
        precondition(VoiceShortcut(onPress: {}, onRelease: {}) == nil, "conflict not detected")
        let stop = StopShortcut { actions.append("stop") }
        guard let stop else { UnregisterEventHotKey(reference); fatalError("Stop shortcut unavailable") }
        precondition(UnregisterEventHotKey(reference) == noErr)
        var voice = VoiceShortcut(onPress: { actions.append("start") }, onRelease: { actions.append("end") })
        precondition(voice != nil)
        precondition(VoiceShortcut(onPress: {}, onRelease: {}) == nil)
        precondition(StopShortcut {} == nil)
        precondition(StopShortcut.label == "⌃⌥⌘.")
        precondition(VoiceShortcut.label == "⌃⌥⌘Space")
        func emit(_ id: UInt32, _ pressed: Bool, signature: UInt32 = 0x445A4150) {
            var event: EventRef?
            let kind = UInt32(pressed ? kEventHotKeyPressed : kEventHotKeyReleased)
            precondition(CreateEvent(nil, OSType(kEventClassKeyboard), kind, GetCurrentEventTime(), 0, &event) == noErr)
            defer { ReleaseEvent(event) }
            var identifier = EventHotKeyID(signature: signature, id: id)
            precondition(SetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), MemoryLayout<EventHotKeyID>.size, &identifier) == noErr)
            _ = SendEventToEventTarget(event, GetApplicationEventTarget())
        }
        emit(1, true, signature: 0)
        emit(2, true, signature: 1)
        emit(3, true)
        emit(2, false)
        precondition(actions.isEmpty)
        emit(2, true)
        emit(2, true)
        emit(1, true)
        emit(1, false)
        emit(2, true)
        emit(2, false)
        emit(2, false)
        emit(2, true)
        emit(2, false)
        precondition(actions == ["start","stop","end","start","end"])
        actions = []
        voice?.invalidate()
        voice?.invalidate()
        emit(2, true)
        emit(1, true)
        emit(1, false)
        precondition(actions == ["stop"])
        voice = nil
        stop.invalidate()
        emit(1, true)
        precondition(actions == ["stop"])
        actions = []
        voice = VoiceShortcut(onPress: { actions.append("press") }, onRelease: { actions.append("release") })
        var replacement = StopShortcut { actions.append("stop2") }
        precondition(replacement != nil && voice != nil)
        emit(2, true)
        replacement = nil
        emit(1, true)
        emit(2, false)
        voice = nil
        emit(2, true)
        precondition(actions == ["press","release"])
        print("PASS registration collision, press, hold, emergency stop, duplicate release, unregister, reinstall, automatic cleanup")
    }
}
