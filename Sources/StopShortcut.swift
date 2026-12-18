import Carbon.HIToolbox

@MainActor
final class StopShortcut: RegisteredShortcut {
    static let label = "⌃⌥⌘."

    init?(onStop: @escaping @MainActor () -> Void) {
        super.init(id: 1, code: kVK_ANSI_Period) { pressed in
            if pressed { onStop() }
        }
    }
}

/// Share one Carbon handler for the registered chords only. A conflict on
/// one chord must never disable the other.
@MainActor
class RegisteredShortcut {
    private static let signature: OSType = 0x445A4150 // DZAP
    private static var handler: EventHandlerRef?
    private static var callbacks: [UInt32: @MainActor (Bool) -> Void] = [:]
    private let id: UInt32
    private var hotKey: EventHotKeyRef?

    init?(id: UInt32, code: Int, onEvent: @escaping @MainActor (Bool) -> Void) {
        self.id = id
        let modifiers = UInt32(controlKey | optionKey | cmdKey)
        let key = EventHotKeyID(signature: Self.signature, id: id)
        guard Self.callbacks[id] == nil,
              RegisterEventHotKey(UInt32(code), modifiers, key, GetApplicationEventTarget(),
                                  UInt32(kEventHotKeyExclusive), &hotKey) == noErr else { return nil }
        guard Self.handler != nil || Self.installHandler() else {
            invalidate()
            return nil
        }
        Self.callbacks[id] = onEvent
    }

    private static func installHandler() -> Bool {
        var types = [kEventHotKeyPressed, kEventHotKeyReleased].map {
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0))
        }
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var key = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                    nil, MemoryLayout<EventHotKeyID>.size, nil, &key) == noErr
            else { return OSStatus(eventNotHandledErr) }
            let pressed = GetEventKind(event) == UInt32(kEventHotKeyPressed)
            return MainActor.assumeIsolated {
                guard key.signature == RegisteredShortcut.signature, let callback = RegisteredShortcut.callbacks[key.id]
                else { return OSStatus(eventNotHandledErr) }
                callback(pressed)
                return noErr
            }
        }, types.count, &types, nil, &handler)
        return status == noErr
    }

    final func invalidate() {
        guard let hotKey else { return }
        UnregisterEventHotKey(hotKey)
        self.hotKey = nil
        Self.callbacks[id] = nil
        if Self.callbacks.isEmpty, let handler = Self.handler {
            RemoveEventHandler(handler)
            Self.handler = nil
        }
    }

    isolated deinit { invalidate() }
}
