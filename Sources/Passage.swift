import AppKit

@main @MainActor
final class Passage: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = Passage()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    private var status: NSStatusItem?
    private var typedMode = false
    private var inProgress = false
    private var pending: [NSPasteboard.Name: NSPasteboard] = [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "text.badge.plus", accessibilityDescription: "Passage")
        item.button?.toolTip = "Passage · Safari → TextEdit"
        let menu = NSMenu()
        menu.addItem(withTitle: "Passage  ·  Safari → TextEdit", action: nil, keyEquivalent: "")
        menu.addItem(withTitle: "เลือกข้อความใน Safari แล้วเปิด Services", action: nil, keyEquivalent: "")
        menu.addItem(withTitle: "เลือก Passage to TextEdit", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "เปิดหน้าทดลองใน Safari", action: #selector(openFixture), keyEquivalent: "").target = self
        menu.addItem(withTitle: "พิมพ์คำสั่งก่อนเปิดเอกสาร", action: #selector(toggleMode(_:)), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "ออกจาก Passage", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        status = item
    }

    @objc private func toggleMode(_ item: NSMenuItem) {
        typedMode.toggle()
        item.state = typedMode ? .on : .off
    }

    @objc private func openFixture() {
        guard let page = Bundle.main.url(forResource: "Safari", withExtension: "html"),
              let safari = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari") else { return }
        NSWorkspace.shared.open([page], withApplicationAt: safari, configuration: NSWorkspace.OpenConfiguration())
    }

    // Called only for the object supplied by the Services request. No clipboard polling.
    @objc(sendSelection:userData:error:)
    func sendSelection(_ board: NSPasteboard, userData: String?,
                       error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard !inProgress else {
            error.pointee = "กำลังส่งข้อความก่อนหน้า กรุณารอสักครู่"
            return
        }
        inProgress = true
        defer { inProgress = false }

        guard case let .success(text) = Transfer.prepare(board.string(forType: .string), command: nil) else {
            error.pointee = "เลือกข้อความใน Safari ก่อนเรียก Passage"
            return
        }
        if typedMode {
            guard let command = askForCommand() else { return }
            guard case .success = Transfer.prepare(text, command: command) else {
                error.pointee = "ยังไม่รองรับคำสั่งนี้ ลองพิมพ์ “เอาที่เลือกไปใส่ TextEdit”"
                return
            }
        }

        guard let data = try? TextEditPayload.encode(text) else {
            error.pointee = "แปลงข้อความไม่ได้ โปรดลองเลือกใหม่"
            return
        }
        let output = NSPasteboard.withUniqueName()
        guard output.setData(data, forType: .rtf),
              NSPerformService("New TextEdit Window Containing Selection", output) else {
            output.releaseGlobally()
            error.pointee = "เปิดเอกสารใหม่ไม่ได้ โปรดตรวจสอบ TextEdit ก่อนลองอีกครั้ง"
            return
        }

        // A no-return Service may still be reading its board after dispatch.
        // Isolate concurrent requests, bound lifetime, and never auto-retry.
        let name = output.name
        pending[name] = output
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in
            self?.pending.removeValue(forKey: name)?.releaseGlobally()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        for board in pending.values { board.releaseGlobally() }
        pending.removeAll()
    }

    private func askForCommand() -> String? {
        let prompt = NSAlert()
        prompt.messageText = "Passage"
        prompt.informativeText = "พิมพ์ “เอาที่เลือกไปใส่ TextEdit” หรือ “TextEdit” เพื่อเปิดข้อความในเอกสารใหม่"
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 324, height: 26))
        field.placeholderString = "พิมพ์คำสั่ง"
        prompt.accessoryView = field
        prompt.addButton(withTitle: "เปิดเอกสารใหม่")
        prompt.addButton(withTitle: "ยกเลิก")
        prompt.window.initialFirstResponder = field
        NSApp.activate()
        return prompt.runModal() == .alertFirstButtonReturn ? field.stringValue : nil
    }
}
