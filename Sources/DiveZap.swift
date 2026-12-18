import AppKit
import AVFoundation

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
    private var voiceShortcut: VoiceShortcut?
    private var model: VoiceModel = VoiceModel.small.installed || !VoiceModel.turbo.installed ? .small : .turbo
    private var recognizer: OfflineRecognizer?
    private var voiceTarget: Task<any ScrollSession, Error>?
    private var preparation: Task<Void, Never>?
    private lazy var voice = makeVoiceSession()
    private let voiceItem = NSMenuItem(title: "", action: #selector(prepareVoice), keyEquivalent: "")
    private let models = NSMenu()
    private var busy: Bool { runner.isBusy || preparation != nil || voice.isBusy }

    private var typedMode = false
    private var selection: String?
    private let commandItem = NSMenuItem(title: "พิมพ์คำสั่ง…", action: #selector(prompt), keyEquivalent: "")
    private let stopItem = NSMenuItem(title: "หยุด", action: #selector(stop), keyEquivalent: "")
    private let sampleItem = NSMenuItem(title: "เปิดหน้าทดลองใน Safari", action: #selector(openFixture), keyEquivalent: "")

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
        shortcut = StopShortcut { [weak self] in self?.stop() }
        voiceShortcut = VoiceShortcut(onPress: { [weak self] in self?.pressVoice() },
                                      onRelease: { [weak self] in self?.voice.release() })
        panel.shortcutAvailable = shortcut != nil
        if voiceShortcut != nil { panel.voiceHint = "กด " + VoiceShortcut.label + " ค้างไว้เพื่อพูด" }
        panel.onStop = { [weak self] in self?.stop() }
        panel.onSubmit = { [weak self] in self?.submit($0) }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appChanged(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)

        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(sessionEnded),
                name: name, object: nil)
        }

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
        voiceItem.target = self
        menu.addItem(voiceItem)
        models.autoenablesItems = false
        for option in VoiceModel.allCases {
            let name = option == .small ? "Whisper Small" : "Whisper Large v3 Turbo"
            let choice = models.addItem(withTitle: name, action: #selector(changeModel(_:)), keyEquivalent: "")
            choice.representedObject = option.rawValue
            choice.target = self
        }
        menu.addItem(withTitle: "โมเดลเสียง", action: nil, keyEquivalent: "").submenu = models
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
        let busy = self.busy || selection != nil
        voiceItem.title = voiceShortcut == nil ? "คีย์ลัดเสียงไม่พร้อมใช้" :
            (recognizer == nil ? "เตรียมสั่งด้วยเสียง…  " : "กดค้างเพื่อพูด  ") + VoiceShortcut.label
        voiceItem.isEnabled = !busy && voiceShortcut != nil
        for item in models.items {
            guard let raw = item.representedObject as? String, let option = VoiceModel(rawValue: raw) else { continue }
            item.state = option == model ? .on : .off
            item.isEnabled = !busy && option.installed
        }
        commandItem.isEnabled = !busy
        sampleItem.isEnabled = !busy
        stopItem.isEnabled = busy || panel.isVisible
    }

    @objc private func prompt() {
        guard !busy, selection == nil else { return }
        panel.prompt(forSelection: false)
        updateMenu()
    }

    private func submit(_ input: String) {
        guard !busy else { return }
        dispatch(LocalCommand.parse(input))
    }

    private func dispatch(_ command: LocalCommand?, correction: String? = nil) {
        if command == .stop { stop(); return }
        if let selection {
            guard command == .transfer else {
                panel.prompt(forSelection: true, error: "พิมพ์ “เอาที่เลือกไปใส่ TextEdit” หรือกดยกเลิก", correction: correction)
                return
            }
            self.selection = nil
            runner.start(.transfer, selection: selection)
        } else if let command {
            runner.start(command, scrollTarget: voiceTarget)
            if case .scroll = command { voiceTarget = nil }
        } else {
            panel.prompt(forSelection: false, error: "ลองเลือกคำสั่งด้านล่าง หรือระบุจำนวน 1–3 หน้า", correction: correction)
        }
    }

    @objc private func sessionEnded() { stop() }

    @objc private func stop() {
        preparation?.cancel()
        preparation = nil
        voiceTarget?.cancel()
        voiceTarget = nil
        voice.stop()
        selection = nil
        if runner.isBusy { runner.stop() } else { panel.dismiss() }
        updateMenu()
    }

    @objc private func appChanged(_ notification: Notification) {
        guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        if voice.isBusy { stop() }
        guard app.bundleIdentifier != "com.apple.Safari" else { return }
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
        guard !busy, selection == nil else {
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
        voiceShortcut?.invalidate()
        stop()
        actions.releaseBoards()
    }
}

extension VoiceCapture: Microphone {}

private extension DiveZap {
    func makeVoiceSession() -> VoiceSession {
        VoiceSession(mic: VoiceCapture(), transcribe: { [weak self] samples in
            guard let engine = self?.recognizer else { throw RecognitionError.missingFiles }
            return try await engine.transcribe(samples)
        }, update: { [weak self] in self?.voiceChanged($0) })
    }

    @objc func changeModel(_ item: NSMenuItem) {
        guard !busy, selection == nil, let raw = item.representedObject as? String,
              let choice = VoiceModel(rawValue: raw), choice != model else { return }
        model = choice
        recognizer = nil
        updateMenu()
    }

    func pressVoice() {
        guard !busy else { return }
        guard recognizer != nil, AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else {
            prepareVoice()
            return
        }
        voice.press()
    }

    // Permission and the first Core ML compilation can take minutes. A new press
    // is always required after setup. Never record or replay a pending command.
    @objc func prepareVoice() {
        guard !busy else { return }
        guard model.installed else { voiceChanged(.modelUnavailable); return }
        panel.voice("กำลังเตรียม WhisperKit ในเครื่อง ครั้งแรกอาจใช้เวลาสักครู่ ไมค์ยังไม่เปิด", working: true)
        preparation = Task { [weak self, model] in
            guard !Task.isCancelled else { return }
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            guard !Task.isCancelled else { return }
            guard granted else {
                self?.preparation = nil
                self?.voiceChanged(.micUnavailable)
                return
            }
            let engine = self?.recognizer ?? OfflineRecognizer(model: model)
            do {
                try await engine.load()
                guard !Task.isCancelled, let self else { return }
                self.recognizer = engine
                self.preparation = nil
                if self.selection != nil {
                    self.panel.prompt(forSelection: true)
                } else {
                    self.panel.voice("พร้อมแล้ว กด " + VoiceShortcut.label + " ค้างไว้ พูด เช่น “เปิด Safari” แล้วปล่อย", working: false)
                }
                self.updateMenu()
            } catch {
                guard !Task.isCancelled else { return }
                self?.preparation = nil
                self?.voiceChanged(.modelUnavailable)
            }
        }
        updateMenu()
    }

    func voiceChanged(_ event: VoiceEvent) {
        defer {
            if !voice.isBusy {
                voiceTarget?.cancel()
                voiceTarget = nil
            }
            updateMenu()
        }
        switch event {
        case .listening:
            // Keep the original tab identity across both capture and decoding.
            voiceTarget = Task { [actions] in try await actions.beginScrolling() }
            panel.voice("กำลังฟัง  ·  ปล่อยปุ่มเพื่อสั่งงานภายใน 10 วินาที", working: true)
        case .recognizing:
            panel.voice("กำลังถอดเสียงในเครื่อง…", working: true)
        case .heard(let text):
            dispatch(LocalCommand.spoken(text), correction: text)
        case .quiet:
            panel.prompt(forSelection: selection != nil, error: "ไม่ได้ยินคำสั่ง ลองพูดใหม่หรือพิมพ์แทน")
        case .timedOut:
            panel.prompt(forSelection: selection != nil, error: "ครบ 10 วินาทีแล้ว ยกเลิกคำสั่งนี้ ลองพูดสั้นลง")
        case .micUnavailable:
            panel.prompt(forSelection: selection != nil, error: "ใช้ไมค์ไม่ได้ ตรวจอุปกรณ์และสิทธิ์ หรือพิมพ์แทน", microphone: true)
        case .decoderBusy:
            panel.prompt(forSelection: selection != nil, error: "กำลังหยุดคำสั่งก่อนหน้า ลองพูดใหม่อีกครั้ง")
        case .modelUnavailable:
            recognizer = nil
            panel.prompt(forSelection: selection != nil, error: "โหลดโมเดลไม่ได้ ติดตั้งด้วย make voice-setup VOICE_MODEL=\(model.rawValue) หรือพิมพ์แทน")
        }
    }
}
