import AppKit

/// A nonactivating panel can accept explicit keyboard input while Safari stays
/// frontmost. Progress never requests keyboard focus.
@MainActor
final class CommandPanel: NSPanel {
    var onSubmit: ((String) -> Void)?
    var onStop: (() -> Void)?
    var shortcutAvailable = false
    var voiceHint: String?
    private let stack = NSStackView()
    private let field = NSTextField()
    private let width: CGFloat = 444
    private var dismissal: Task<Void, Never>?
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        title = "DiveZap"
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isMovableByWindowBackground = true

        let surface = NSVisualEffectView()
        surface.material = .popover
        surface.state = .active
        surface.wantsLayer = true
        surface.layer?.cornerRadius = 18
        surface.layer?.masksToBounds = true
        contentView = surface
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        surface.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: surface.leadingAnchor, constant: 18),
            stack.topAnchor.constraint(equalTo: surface.topAnchor, constant: 16),
            stack.widthAnchor.constraint(equalToConstant: width - 36),
        ])
        field.controlSize = .large
        field.font = .systemFont(ofSize: 15)
        field.bezelStyle = .roundedBezel
        field.setAccessibilityLabel("คำสั่ง DiveZap")
        field.target = self
        field.action = #selector(submit)
        (field.cell as? NSTextFieldCell)?.sendsActionOnEndEditing = false
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }

    func prompt(forSelection: Bool, error: String? = nil, correction: String? = nil, microphone: Bool = false) {
        reset()
        let cancel = button("ยกเลิก", #selector(stop))
        cancel.keyEquivalent = "\u{1b}"
        header(action: cancel)
        if let correction { field.stringValue = correction }
        else if error == nil { field.stringValue = "" }
        field.placeholderString = forSelection ? "เอาที่เลือกไปใส่ TextEdit" : "เช่น เลื่อนลง 3 หน้า หรือ open Safari"
        let run = button(forSelection ? "เปิดเอกสารใหม่" : "เริ่ม", #selector(submit))
        run.keyEquivalent = "\r"
        let input = row([field, run])
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        add(input)

        if let error { add(detail(error, color: .systemRed)) }
        if microphone { add(button("เปิดการตั้งค่าไมโครโฟน…", #selector(microphoneSettings))) }
        if let voiceHint { add(label(voiceHint)) }
        if forSelection {
            add(label("รับข้อความจาก Safari แล้ว  ·  พิมพ์ TextEdit เพื่อส่งไปยังเอกสารใหม่"))
        } else {
            let commands = ["เปิด Safari", "เปิด TextEdit", "เลื่อนขึ้น", "เลื่อนลง 3 หน้า"]
            let choices = commands.map { name in
                let choice = button(name, #selector(choose(_:)))
                choice.controlSize = .small
                choice.bezelStyle = .accessoryBarAction
                return choice
            }
            add(row(choices))
        }
        present()
        makeKey()
        makeFirstResponder(field)
    }

    func voice(_ message: String, working: Bool) {
        reset()
        field.stringValue = ""
        if isKeyWindow { resignKey() }
        let action = button(working ? "หยุด" : "ปิด", #selector(stop))
        action.hasDestructiveAction = working
        header(action: action)
        add(detail(message, color: .labelColor))
        present()
    }

    private func detail(_ message: String, color: NSColor) -> NSTextField {
        let view = NSTextField(wrappingLabelWithString: message)
        view.preferredMaxLayoutWidth = width - 36
        view.textColor = color
        return view
    }

    func show(_ state: CommandState) {
        reset()
        field.stringValue = ""
        if isKeyWindow { resignKey() }
        switch state {
        case .working(let command, let count):
            let stop = button("หยุด", #selector(stop))
            stop.hasDestructiveAction = true
            header(action: stop)
            let hint = shortcutAvailable ? "หยุดด้วย " + StopShortcut.label : "คีย์ลัดไม่พร้อมใช้"
            add(row([label(activity(command, count), color: .labelColor), NSView(), label(hint)]))
            if case .scroll(_, let total) = command {
                let bar = NSProgressIndicator()
                bar.isIndeterminate = false
                bar.maxValue = Double(total)
                bar.doubleValue = Double(count)
                bar.controlSize = .small
                add(bar)
            }
        case .finished(let command):
            let message: String
            switch command {
            case .open(let app): message = "เปิด \(app.rawValue) แล้ว"
            case .scroll(_, let count): message = "เลื่อนแล้ว \(count) หน้า"
            case .transfer: message = "ส่งข้อความไปยัง TextEdit แล้ว"
            case .stop: message = "หยุดแล้ว"
            }
            header(action: label(message, color: .labelColor))
            dismissSoon()
        case .stopped:
            header(action: label("หยุดแล้ว", color: .labelColor))
            dismissSoon()
        case .failed(let reason):
            header(action: button("ปิด", #selector(stop)))
            add(detail(reason.message, color: .labelColor))
            if reason == .permission {
                add(button("เปิดการตั้งค่า Accessibility…", #selector(settings)))
            }
        }
        present()
    }

    func dismiss() {
        dismissal?.cancel()
        field.stringValue = ""
        orderOut(nil)
    }

    private func activity(_ command: LocalCommand, _ completed: Int) -> String {
        switch command {
        case .open(let app): return "กำลังเปิด \(app.rawValue)"
        case .scroll(let direction, let total):
            let verb = direction == .down ? "เลื่อนลง" : "เลื่อนขึ้น"
            return "\(verb)ใน Safari  ·  หน้า \(completed)/\(total)"
        case .transfer: return "กำลังส่งไปยัง TextEdit"
        case .stop: return "กำลังหยุด"
        }
    }

    private func header(action: NSView) {
        let mark = NSImageView(image: NSImage(systemSymbolName: "bolt.circle.fill", accessibilityDescription: nil)!)
        mark.symbolConfiguration = .init(pointSize: 21, weight: .medium)
        mark.contentTintColor = .systemTeal
        let name = label("DiveZap", color: .labelColor)
        name.font = .systemFont(ofSize: 16, weight: .semibold)
        add(row([mark, name, label("ในเครื่อง"), NSView(), action]))
    }

    private func label(_ text: String, color: NSColor = .secondaryLabelColor) -> NSTextField {
        let result = NSTextField(labelWithString: text)
        result.textColor = color
        return result
    }

    private func button(_ text: String, _ action: Selector) -> NSButton {
        NSButton(title: text, target: self, action: action)
    }

    private func row(_ views: [NSView]) -> NSStackView {
        let result = NSStackView(views: views)
        result.alignment = .centerY
        result.spacing = 8
        return result
    }

    private func add(_ view: NSView) {
        stack.addArrangedSubview(view)
        view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
    }

    private func reset() {
        dismissal?.cancel()
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
    }

    private func present() {
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let frame = screen?.visibleFrame else { return }
        let height = ceil(stack.fittingSize.height) + 32
        setFrame(NSRect(x: frame.midX - width / 2, y: frame.maxY - height - 32, width: width,
                        height: height).integral, display: true)
        orderFrontRegardless()
    }

    private func dismissSoon() {
        dismissal = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { self?.dismiss() }
        }
    }

    override func cancelOperation(_ sender: Any?) { stop() }
    @objc private func stop() { onStop?() }
    @objc private func submit() { onSubmit?(field.stringValue) }
    @objc private func choose(_ sender: NSButton) { onSubmit?(sender.title) }
    @objc private func microphoneSettings() {
        stop()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") {
            NSWorkspace.shared.open(url)
        }
    }
    @objc private func settings() {
        dismiss()
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}

private extension ActionError {
    var message: String {
        switch self {
        case .invalidCount: "เลื่อนได้ครั้งละ 1–3 หน้า"
        case .permission: "การเลื่อนหน้าเว็บต้องใช้สิทธิ์ Accessibility เปิดสิทธิ์ให้ DiveZap แล้วกลับไปที่ Safari และสั่งอีกครั้ง"
        case .safariRequired: "เปิดหน้าเว็บใน Safari ไว้ด้านหน้าก่อนสั่งเลื่อน"
        case .targetChanged: "หยุดแล้ว เพราะแอป หน้าต่าง หรือแท็บเปลี่ยนไป"
        case .cannotScroll: "เลื่อนหน้านี้ไม่ได้ ลองเปิดหน้าเว็บที่มีแถบเลื่อนใน Safari"
        case .edge: "ถึงขอบหน้าเว็บแล้ว"
        case .selectionRequired: "เลือกข้อความใน Safari แล้วเลือก Safari → Services → DiveZap to TextEdit"
        case .cannotOpen: "เปิดแอปไม่ได้ กรุณาตรวจสอบหน้าต่างแอป"
        case .cannotTransfer: "ส่งข้อความไม่ได้ โปรดตรวจสอบ TextEdit ก่อนลองอีกครั้ง"
        }
    }
}
