import Carbon.HIToolbox

@MainActor
final class VoiceShortcut: RegisteredShortcut {
    static let label = "⌃⌥⌘Space"

    init?(onPress: @escaping @MainActor () -> Void, onRelease: @escaping @MainActor () -> Void) {
        var held = false
        super.init(id: 2, code: kVK_Space) { pressed in
            // A cancelled recording must stay cancelled through key repeats.
            guard held != pressed else { return }
            held = pressed
            if pressed { onPress() } else { onRelease() }
        }
    }
}
