import AppKit
import ApplicationServices

private extension SafariScroll {
    func requireFixture() {
        var raw: CFTypeRef?
        guard AXUIElementCopyAttributeValue(webArea, "AXURL" as CFString, &raw) == .success,
              let url = raw as? URL, url.isFileURL,
              url.standardizedFileURL.path == URL(fileURLWithPath: "Tests/Safari.html").standardizedFileURL.path
        else { print("Open Tests/Safari.html in Safari first"); exit(1) }
    }
}

// Never re-acquire another tab between test runs.
private struct FixtureActions: LocalActions {
    let target: SafariScroll
    func beginScrolling() async throws -> any ScrollSession {
        await target.requireFixture()
        return target
    }
    func open(_ app: LocalApp) async throws { fatalError("Unexpected open") }
    func transfer(_ text: String) throws { fatalError("Unexpected transfer") }
}

// Opt in on a test Mac. Only move a verified, focused local Safari fixture.
@main @MainActor
struct ScrollLive {
    private static func stopButton(in view: NSView) -> NSButton? {
        if let button = view as? NSButton, button.title == "หยุด" { return button }
        for child in view.subviews {
            if let stop = stopButton(in: child) { return stop }
        }
        return nil
    }

    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        Task {
            do { try await verify(); exit(0) }
            catch { print("Cannot run Safari test:", error); exit(1) }
        }
        app.run()
        exit(1)
    }

    static func verify() async throws {
        guard AXIsProcessTrusted() else { throw ActionError.permission }
        let target = try await SafariScroll.capture()
        await target.requireFixture()
        let initial = try await target.position()
        guard initial < 0.1 else { print("Start at the top of Tests/Safari.html"); exit(1) }
        let actions = FixtureActions(target: target)
        let panel = CommandPanel()
        defer { panel.dismiss() }
        var last: CommandState?
        let runner = CommandRunner(actions: actions, interval: .milliseconds(450)) { state in
            last = state
            panel.show(state)
            print(state)
        }
        panel.onStop = { [weak runner] in runner?.stop() }
        func waitFor(_ expected: CommandState) async throws {
            for _ in 0..<150 {
                if last == expected { return }
                try await Task.sleep(for: .milliseconds(25))
            }
            print("Did not reach", expected)
            exit(1)
        }
        let down = LocalCommand.scroll(.down, 3)
        runner.start(down)
        try await waitFor(.working(down, completed: 1))
        let first = try await target.position()
        guard first > initial else { exit(1) }
        guard panel.isVisible, !panel.isKeyWindow, let view = panel.contentView,
              let button = stopButton(in: view) else { print("Missing nonactivating Stop panel"); exit(1) }
        let start = ContinuousClock.now
        button.performClick(nil)
        guard last == .stopped else { exit(1) }
        print("Overlay Stop acknowledged in", start.duration(to: .now))
        try await Task.sleep(for: .seconds(1))
        guard last == .stopped, try await target.position() == first else { exit(1) }
        print("PASS no movement after Stop")
        let up = LocalCommand.scroll(.up, 1)
        runner.start(up)
        try await waitFor(.finished(up))
        guard try await target.position() < first else { exit(1) }
        runner.start(down)
        try await waitFor(.finished(down))
        guard try await target.position() > first * 2 else { exit(1) }
        print("PASS up one and down three pages")
        let back = LocalCommand.scroll(.up, 3)
        runner.start(back)
        try await waitFor(.finished(back))
        guard try await target.position() < 0.1 else { exit(1) }
        print("PASS back at start")

        // Exercise the per-page focus guard independently of the app delegate's
        // activation observer. A background Safari document must not move.
        let apps = MacActions()
        try await apps.open(.textEdit)
        let previous = try await target.position()
        do {
            try await target.page(.down)
            print("Unexpected scroll in background")
            exit(1)
        } catch ActionError.targetChanged {
            guard try await target.position() == previous else { exit(1) }
        }
        try await apps.open(.safari)
        print("PASS inactive Safari rejected")
    }
}
