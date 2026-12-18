// Manual opt-in integration test, run with the local Safari.html fixture already open.
// Only AX-press numbered fixture buttons and our own menu item. No global keystrokes.
import AppKit
import ApplicationServices

let samples = [
    "ร้านหนังสือริมคลองเปิดทุกวันยกเว้นวันจันทร์",
    "พรุ่งนี้พี่อ้อยจะซื้อน้ำผึ้งกับข้าวเหนียวมะม่วงมาฝากน้อง ๆ",
    "The last ferry leaves the old pier just before sunset.",
    "นัดทีม Design ที่ห้อง Maple ชั้น 3 ตอนบ่ายสองโมง",
    "ยอดรวม ฿1,250.50 ลด 10% สำหรับสมาชิก ๕๐ คนแรก",
    "เสาร์นี้เจอกันที่สวน 🌿 ปั่นจักรยานด้วยกันนะ 🚴🏽‍♀️",
    "“Let’s meet at Café Lumière,” said Zoë.",
    "<title>Books & Tea</title>",
    "• สมุดวาดรูป 2 เล่ม\n• ดินสอ 3 แท่ง\n• ยางลบ 1 ก้อน",
    "ฝนหยุดตกตอนเราเดินมาถึงท่าเรือ แดดยามเช้าส่องลงบนผิวน้ำ\n\nWe folded our umbrellas and waited for the first boat.",
]
typealias AX = AXUIElement
func fail(_ message: String) -> Never {
    print("STOP:", message)
    exit(1)
}
func attr(_ el: AX?, _ key: String) -> AnyObject? {
    guard let el else { return nil }
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(el, key as CFString, &value)
    return value
}
func node(_ el: AX?, _ key: String) -> AX? {
    guard let value = attr(el, key), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
    return (value as! AX)
}
func string(_ el: AX?, _ key: String) -> String { attr(el, key) as? String ?? "" }
func children(_ el: AX?, _ key: String = "AXChildren") -> [AX] { attr(el, key) as? [AX] ?? [] }
func find(_ el: AX?, limit: Int = 20, _ matches: (AX) -> Bool) -> AX? {
    guard let el, limit > 0 else { return nil }
    if matches(el) { return el }
    for c in children(el) {
        if let result = find(c, limit: limit - 1, matches) { return result }
    }
    return nil
}
func waitFor<T>(_ seconds: Double = 4, _ block: () -> T?) -> T? {
    let start = ProcessInfo.processInfo.systemUptime
    repeat {
        if let result = block() { return result }
        Thread.sleep(forTimeInterval: 0.08)
    } while ProcessInfo.processInfo.systemUptime - start < seconds
    return nil
}
func running(_ id: String) -> AX? {
    guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: id).first else { return nil }
    return AXUIElementCreateApplication(app.processIdentifier)
}
func windows() -> [AX] {
    guard let app = running("com.apple.TextEdit") else { return [] }
    guard let all = waitFor(2, { attr(app, "AXWindows") as? [AX] }) else { fail("Cannot list TextEdit windows") }
    // AXWindows lists windows on the visible Space. TextEdit may have focus on
    // another Space, even if other windows are currently visible.
    var docs = all.filter { string($0, "AXSubrole") == "AXStandardWindow" }
    if let front = node(app, "AXFocusedWindow"), string(front, "AXSubrole") == "AXStandardWindow", !has(docs, front)
    {
        docs.append(front)
    }
    return docs
}
func has(_ elements: [AX], _ el: AX) -> Bool { elements.contains { CFEqual($0, el) } }
func press(_ el: AX, _ stage: String) {
    let result = AXUIElementPerformAction(el, "AXPress" as CFString)
    guard result == .success else { fail("\(stage) AXPress failed \(result.rawValue)") }
}
func fixture(_ safari: AX) -> AX {
    guard let window = node(safari, "AXFocusedWindow"),
        string(window, "AXTitle").contains("DiveZap · ทดสอบ Safari"),
        let area = find(window, { string($0, "AXRole") == "AXWebArea" }),
        let url = attr(area, "AXURL") as? URL, url.isFileURL, url.lastPathComponent == "Safari.html"
    else { fail("Open the local Tests/Safari.html in Safari first") }
    return area
}
func selectCase(_ n: Int, in safari: AX) {
    let area = fixture(safari)
    guard
        let button = find(
            area, { string($0, "AXRole") == "AXButton" && string($0, "AXDescription") == "เลือกข้อความข้อ \(n)" })
    else { fail("Missing fixture button \(n)") }
    AXUIElementSetAttributeValue(button, "AXFocused" as CFString, kCFBooleanTrue)
    press(button, "select")
    guard
        waitFor(
            2,
            {
                guard let range = attr(area, "AXSelectedTextMarkerRange") else { return nil as Bool? }
                var value: CFTypeRef?
                let status = AXUIElementCopyParameterizedAttributeValue(
                    area, "AXStringForTextMarkerRange" as CFString, range, &value)
                return status == .success && (value as? String) == samples[n - 1] ? true : nil
            }) != nil
    else { fail("Safari selection does not match the fixture") }
}
func invokeDiveZap(_ safari: AX) {
    guard let menu = children(node(safari, "AXMenuBar")).first(where: { string($0, "AXTitle") == "Safari" }) else {
        fail("No Safari menu")
    }
    guard
        let item = waitFor(
            2,
            {
                find(
                    menu, { string($0, "AXTitle") == "DiveZap to TextEdit" && string($0, "AXRole") == "AXMenuItem" }
                )
            })
    else { fail("DiveZap to TextEdit is absent from Safari Services") }
    guard (attr(item, "AXEnabled") as? Bool) == true else { fail("Service is disabled") }
    _ = fixture(safari)
    press(item, "service")
}
func verify(_ expected: String, before: [AX]) -> AX {
    guard
        let created = waitFor(
            7,
            { () -> AX? in
                guard let front = node(running("com.apple.TextEdit"), "AXFocusedWindow"), !has(before, front),
                    string(front, "AXSubrole") == "AXStandardWindow", attr(front, "AXDocument") == nil
                else { return nil }
                return front
            })
    else { fail("No new TextEdit window") }
    guard
        waitFor(
            3,
            {
                let area = find(created, { string($0, "AXRole") == "AXTextArea" })
                return string(area, "AXValue").utf8.elementsEqual(expected.utf8) ? true : nil
            }) != nil
    else { fail("New document is not an exact UTF-8 match") }
    // Check each known window directly, as a Space change can hide old windows
    // from AXWindows. We never read the old documents' text.
    guard before.allSatisfy({ string($0, "AXRole") == "AXWindow" }) else { fail("An existing window disappeared") }
    return created
}
// Never use Cmd-W or an unscoped "Delete" action. Only close a verified, unsaved
// window created by this test. Leave everything as-is if any identity check fails.
func closeFixture(_ window: AX, expected: String) {
    guard attr(window, "AXDocument") == nil,
        string(window, "AXSubrole") == "AXStandardWindow",
        let textView = find(window, { string($0, "AXRole") == "AXTextArea" }),
        string(textView, "AXValue").utf8.elementsEqual(expected.utf8),
        let closeButton = node(window, "AXCloseButton")
    else { fail("Can’t confirm the untitled fixture window. Leaving it open.") }
    let closeStatus = AXUIElementPerformAction(closeButton, "AXPress" as CFString)
    guard closeStatus == .success || closeStatus == .cannotComplete else { fail("Close failed") }
    guard let sheet = waitFor(2, { children(window).first { string($0, "AXRole") == "AXSheet" } }) else {
        if has(windows(), window) { fail("No confirmation sheet on test document") }
        return
    }
    guard
        let discard = find(
            sheet,
            {
                string($0, "AXRole") == "AXButton"
                    && ["Delete", "Don’t Save", "Don't Save", "ลบ", "ไม่บันทึก"].contains(string($0, "AXTitle"))
            }),
        string(textView, "AXValue").utf8.elementsEqual(expected.utf8),
        attr(window, "AXDocument") == nil
    else { fail("Test document changed or unknown confirmation sheet. Leaving open.") }
    let discardStatus = AXUIElementPerformAction(discard, "AXPress" as CFString)
    guard discardStatus == .success || discardStatus == .cannotComplete else { fail("Discard failed") }
    guard waitFor(3, { string(window, "AXRole") == "AXWindow" ? nil : true }) != nil else {
        fail("Couldn’t close fixture")
    }
    Thread.sleep(forTimeInterval: 0.25)
}

guard AXIsProcessTrusted() else { fail("The live test driver needs Accessibility permission. The Safari Service itself does not.") }
guard let safari = running("com.apple.Safari") else { fail("Open Safari.html first") }
let count = Int(CommandLine.arguments.dropFirst().first ?? "10") ?? 10
guard (1...10).contains(count) else { fail("Expected 1...10 cases") }
let clipboardVersion = NSPasteboard.general.changeCount
var retained: AX?
for n in 1...count {
    selectCase(n, in: safari)
    // AXWindows can omit the first sample while macOS switches Spaces.
    // Keep its identity so it can never be mistaken for a new document.
    var before = windows()
    if let retained, !has(before, retained) { before.append(retained) }
    print("Run", n, "initial document windows", before.count)
    invokeDiveZap(safari)
    let created = verify(samples[n - 1], before: before)
    print("Verified sample", n, "window count", before.count, "→", windows().count)
    guard NSPasteboard.general.changeCount == clipboardVersion else { fail("General clipboard changed") }
    if n == 1 {
        retained = created
    } else {
        closeFixture(created, expected: samples[n - 1])
        guard let retained, let area = find(retained, { string($0, "AXRole") == "AXTextArea" }),
            string(area, "AXValue").utf8.elementsEqual(samples[0].utf8)
        else { fail("First sample was modified") }
    }
    print("PASS \(n) · new document, exact UTF-8, existing windows retained, clipboard unchanged")
}

if let retained {
    closeFixture(retained, expected: samples[0])
    print("PASS first document preserved")
}
if CommandLine.arguments.contains("--typed") {
    guard let diveZap = running("io.github.tenkris.divezap") else { fail("DiveZap not running") }
    guard let extra = node(diveZap, "AXExtrasMenuBar"), let item = children(extra).first else {
        fail("No menu bar item")
    }
    func setTypedMode(_ desired: Bool) {
        // The menu can open even when AXPress reports an error. Inspect the
        // actual item before deciding whether the request succeeded.
        let status = AXUIElementPerformAction(item, "AXPress" as CFString)
        guard let mode = waitFor(2, { find(item, { string($0, "AXTitle") == "พิมพ์คำสั่งก่อนเปิดเอกสาร" }) }) else {
            AXUIElementPerformAction(item, "AXCancel" as CFString)
            fail("Missing typed mode item (AXPress status \(status.rawValue))")
        }
        if !string(mode, "AXMenuItemMarkChar").isEmpty == desired {
            AXUIElementPerformAction(item, "AXCancel" as CFString)
            return
        }
        press(mode, "toggle mode")
        Thread.sleep(forTimeInterval: 0.3)
    }
    func prompt(_ number: Int, _ confirm: Bool) {
        guard let safari = running("com.apple.Safari") else { fail("No Safari") }
        _ = fixture(safari)
        // The previous transfer can leave TextEdit in front. Start the typed
        // request from Safari, just like a user invoking the Services menu.
        guard let browser = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Safari").first
        else { fail("No Safari") }
        if !browser.isActive, let url = browser.bundleURL {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.openApplication(at: url, configuration: config)
            for _ in 0..<40 where !browser.isActive {
                RunLoop.current.run(until: Date().addingTimeInterval(0.08))
            }
            guard browser.isActive else { fail("Cannot activate Safari") }
        }
        let before = windows()
        selectCase(number, in: safari)
        invokeDiveZap(safari)
        guard
            let win = waitFor(
                3,
                {
                    children(diveZap, "AXWindows").first {
                        find($0, { string($0, "AXRole") == "AXTextField" }) != nil
                    }
                }),
            let field = find(win, { string($0, "AXRole") == "AXTextField" }),
            let button = find(
                win,
                {
                    string($0, "AXRole") == "AXButton"
                        && string($0, "AXTitle") == ((confirm) ? "เปิดเอกสารใหม่" : "ยกเลิก")
                })
        else { fail("No command prompt") }
        let result = AXUIElementSetAttributeValue(field, "AXValue" as CFString, "เอาที่เลือกไปใส่ TextEdit" as CFString)
        guard result == .success else { fail("Cannot enter command") }
        press(button, "submit")
        if confirm {
            let doc = verify(samples[number - 1], before: before)
            closeFixture(doc, expected: samples[number - 1])
            print("PASS typed command")
        } else {
            Thread.sleep(forTimeInterval: 0.8)
            guard windows().allSatisfy({ has(before, $0) }) else { fail("Cancel created a new window") }
            print("PASS cancel")
        }
    }
    setTypedMode(true)
    prompt(2, false)
    prompt(5, true)
    setTypedMode(false)
    guard NSPasteboard.general.changeCount == clipboardVersion else { fail("General clipboard changed") }
}
