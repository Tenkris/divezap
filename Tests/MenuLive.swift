// Opt-in test driver. Interact only with DiveZap and its two app shortcuts.
import AppKit
import ApplicationServices

typealias AX = AXUIElement
func fail(_ reason: String) -> Never { print("FAIL", reason); exit(1) }
func value(_ item: AX, _ key: String) -> CFTypeRef? {
    var result: CFTypeRef?
    AXUIElementCopyAttributeValue(item, key as CFString, &result)
    return result
}
func find(_ root: AX, role: String, title: String? = nil) -> AX? {
    if value(root, "AXRole") as? String == role,
       title == nil || value(root, "AXTitle") as? String == title { return root }
    for child in value(root, "AXChildren") as? [AX] ?? [] {
        if let found = find(child, role: role, title: title) { return found }
    }
    return nil
}
func waitFor<T>(_ message: String, _ f: () -> T?) -> T {
    for _ in 0..<50 {
        if let result = f() { return result }
        RunLoop.current.run(until: Date().addingTimeInterval(0.08))
    }
    fail(message)
}
func press(_ item: AX) {
    guard AXUIElementPerformAction(item, "AXPress" as CFString) == .success else { fail("Could not press control") }
}
guard AXIsProcessTrusted(), let diveZap = NSRunningApplication.runningApplications(
    withBundleIdentifier: "io.github.tenkris.divezap").first else { fail("Check the test driver's AX access and launch DiveZap") }
let app = AXUIElementCreateApplication(diveZap.processIdentifier)
guard let raw = value(app, "AXExtrasMenuBar"), CFGetTypeID(raw) == AXUIElementGetTypeID(),
      let item = (value(raw as! AX, "AXChildren") as? [AX])?.first else { fail("No menu bar item") }

@MainActor func run(_ command: String, target: String) {
    let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
    AXUIElementPerformAction(item, "AXPress" as CFString)
    let menu = waitFor("Missing command item") { find(item, role: "AXMenuItem", title: "พิมพ์คำสั่ง…") }
    press(menu)
    let window = waitFor("Missing panel") {
        (value(app, "AXWindows") as? [AX])?.first { find($0, role: "AXTextField") != nil }
    }
    guard let field = find(window, role: "AXTextField"),
          let submit = find(window, role: "AXButton", title: "เริ่ม"),
          AXUIElementSetAttributeValue(field, "AXValue" as CFString, command as CFString) == .success
    else { fail("Missing command controls") }
    guard NSWorkspace.shared.frontmostApplication?.processIdentifier == front else { fail("Panel stole focus") }
    press(submit)
    _ = waitFor("Did not activate \(target)") {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier == target ? true : nil
    }
    print("PASS", command, "→", target)
    RunLoop.current.run(until: Date().addingTimeInterval(0.5))
}
run("เปิด TextEdit", target: "com.apple.TextEdit")
run("open Safari", target: "com.apple.Safari")
