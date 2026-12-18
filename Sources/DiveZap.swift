import AppKit

@main @MainActor
final class DiveZap: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = DiveZap()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    private var status: NSStatusItem?
    private let actions = MacActions()
    private lazy var panel = CommandPanel()
    private lazy var runner = CommandRunner(actions: actions) { [weak self] state in
        self?.panel.show(state)
        self?.updateMenu()
    }
    private var shortcut: StopShortcut?
    private var typedMode = false
    private var selection: String?
    private let commandItem = NSMenuItem(title: "พิมพ์คำสั่ง…", action: #selector(prompt), keyEquivalent: "")
    private let stopItem = NSMenuItem(title: "หยุด", action: #selector(stop), keyEquivalent: "")
    private let sampleItem = NSMenuItem(title: "เปิดหน้าทดลองใน Safari", action: #selector(openFixture), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
        shortcut = StopShortcut { [weak self] in self?.stop() }
        panel.shortcutAvailable = shortcut != nil
        panel.onStop = { [weak self] in self?.stop() }
        panel.onSubmit = { [weak self] in self?.submit($0) }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appChanged(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "bolt.circle", accessibilityDescription: "DiveZap")
        item.button?.toolTip = "DiveZap"
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        menu.addItem(withTitle: "DiveZap  ·  ในเครื่อง", action: nil, keyEquivalent: "").isEnabled = false
        stopItem.title = shortcut == nil ? "หยุด  ·  คีย์ลัดไม่พร้อมใช้" : "หยุด     " + StopShortcut.label
        for entry in [commandItem, stopItem, sampleItem] {
            entry.target = self
            menu.addItem(entry)
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Safari → Services → DiveZap to TextEdit", action: nil, keyEquivalent: "").isEnabled = false
        menu.addItem(withTitle: "พิมพ์คำสั่งก่อนเปิดเอกสาร", action: #selector(toggleMode(_:)), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "ออกจาก DiveZap", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        item.menu = menu
        status = item
        updateMenu()
    }

    func menuWillOpen(_ menu: NSMenu) { updateMenu() }

    private func updateMenu() {
        let busy = runner.isBusy || selection != nil
        commandItem.isEnabled = !busy
        sampleItem.isEnabled = !busy
        stopItem.isEnabled = busy || panel.isVisible
    }

    @objc private func prompt() {
        guard !runner.isBusy, selection == nil else { return }
        panel.prompt(forSelection: false)
        updateMenu()
    }

    private func submit(_ input: String) {
        guard !runner.isBusy else { return }
        let command = LocalCommand.parse(input)
        if command == .stop { stop(); return }
        if let selection {
            guard case .success = Transfer.prepare(selection, command: input) else {
                panel.prompt(forSelection: true, error: "พิมพ์ “เอาที่เลือกไปใส่ TextEdit” หรือกดยกเลิก")
                return
            }
            self.selection = nil
            runner.start(.transfer, selection: selection)
        } else if let command {
            runner.start(command)
        } else {
            panel.prompt(forSelection: false, error: "ลองเลือกคำสั่งด้านล่าง หรือระบุจำนวน 1–3 หน้า")
        }
    }

    @objc private func stop() {
        selection = nil
        if runner.isBusy { runner.stop() } else { panel.dismiss() }
        updateMenu()
    }

    @objc private func appChanged(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.bundleIdentifier != "com.apple.Safari" else { return }
        if case .scroll = runner.active { runner.stop() }
        // Services can activate its own provider while delivering a request.
        if selection != nil, app.processIdentifier != ProcessInfo.processInfo.processIdentifier { stop() }
    }

    @objc private func toggleMode(_ item: NSMenuItem) {
        typedMode.toggle()
        item.state = typedMode ? .on : .off
    }

    @objc private func openFixture() {
        guard let page = Bundle.main.url(forResource: "Safari", withExtension: "html"),
              let safari = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari") else { return }
        panel.dismiss()
        NSWorkspace.shared.open([page], withApplicationAt: safari, configuration: NSWorkspace.OpenConfiguration())
    }

    // Only Safari's Services request supplies selection data. Never parse it as a command.
    @objc(sendSelection:userData:error:)
    func sendSelection(_ board: NSPasteboard, userData: String?,
                       error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard !runner.isBusy, selection == nil else {
            error.pointee = "DiveZap กำลังทำงาน กรุณาหยุดงานเดิมก่อน"
            return
        }
        guard case let .success(text) = Transfer.prepare(board.string(forType: .string), command: nil) else {
            error.pointee = "เลือกข้อความใน Safari ก่อนเรียก DiveZap"
            return
        }
        if typedMode {
            selection = text
            panel.prompt(forSelection: true)
            updateMenu()
        } else {
            runner.start(.transfer, selection: text)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        shortcut?.invalidate()
        runner.stop()
        actions.releaseBoards()
    }
}
