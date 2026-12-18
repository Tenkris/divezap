import Carbon.HIToolbox

/// Register one chord with the system without monitoring other keystrokes.
@MainActor
final class StopShortcut {
    static let label = "⌃⌥⌘."
    private static let identifier = EventHotKeyID(signature: 0x445A4150, id: 1) // DZAP
    private static weak var owner: StopShortcut?

    private let onStop: @MainActor () -> Void
    private var handler: EventHandlerRef?
    private var hotKey: EventHotKeyRef?

    init?(onStop: @escaping @MainActor () -> Void) {
        self.onStop = onStop
        guard Self.owner == nil else { return nil }

        let target = GetApplicationEventTarget()
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(target, { _, event, _ in
            var key = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                    nil, MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr
            else { return OSStatus(eventNotHandledErr) }
            return MainActor.assumeIsolated {
                let expected = StopShortcut.identifier
                guard let owner = StopShortcut.owner, key.signature == expected.signature, key.id == expected.id
                else { return OSStatus(eventNotHandledErr) }
                owner.onStop()
                return noErr
            }
        }, 1, &type, nil, &handler)
        guard status == noErr else { return nil }

        let modifiers = UInt32(controlKey | optionKey | cmdKey)
        guard RegisterEventHotKey(UInt32(kVK_ANSI_Period), modifiers, Self.identifier,
                                  target, UInt32(kEventHotKeyExclusive), &hotKey) == noErr else {
            invalidate()
            return nil
        }
        Self.owner = self
    }

    func invalidate() {
        if Self.owner === self { Self.owner = nil }
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        hotKey = nil
        handler = nil
    }

    isolated deinit { invalidate() }
}
