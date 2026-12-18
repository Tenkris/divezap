import AppKit

@MainActor
final class MacActions: LocalActions {
    private var pending: [NSPasteboard.Name: NSPasteboard] = [:]

    func open(_ app: LocalApp) async throws {
        let workspace = NSWorkspace.shared
        let id = app == .safari ? "com.apple.Safari" : "com.apple.TextEdit"
        guard let url = workspace.urlForApplication(withBundleIdentifier: id) else { throw ActionError.cannotOpen }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        guard let launched = try? await workspace.openApplication(at: url, configuration: configuration),
              launched.bundleIdentifier == id else { throw ActionError.cannotOpen }
        for _ in 0..<20 {
            if launched.isActive { return }
            try await Task.sleep(for: .milliseconds(50))
        }
        throw ActionError.cannotOpen
    }

    func beginScrolling() async throws -> any ScrollSession { try await SafariScroll.capture() }

    func transfer(_ text: String) throws {
        guard let data = try? TextEditPayload.encode(text) else { throw ActionError.cannotTransfer }
        let output = NSPasteboard.withUniqueName()
        guard output.setData(data, forType: .rtf),
              NSPerformService("New TextEdit Window Containing Selection", output) else {
            output.releaseGlobally()
            throw ActionError.cannotTransfer
        }

        // A no-return Service may still be reading its board after dispatch.
        // Isolate requests, bound lifetime, and never auto-retry.
        let name = output.name
        pending[name] = output
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in
            self?.pending.removeValue(forKey: name)?.releaseGlobally()
        }
    }

    func releaseBoards() {
        for board in pending.values { board.releaseGlobally() }
        pending.removeAll()
    }
}
