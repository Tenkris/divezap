import AppKit
import ApplicationServices

/// Lock a sequence to the initially visible Safari document. Read only layout,
/// role and scrollbar attributes, never page contents or the address.
actor SafariScroll: ScrollSession {
    private let app: AXUIElement
    private let window: AXUIElement
    let webArea: AXUIElement
    private let viewport: AXUIElement
    private let bar: AXUIElement

    // AX can block on another process. Keep the panel and hotkey responsive.
    @concurrent static func capture() async throws -> SafariScroll {
        try SafariScroll()
    }

    private init() throws {
        guard AXIsProcessTrusted() else { throw ActionError.permission }
        guard let safari = NSWorkspace.shared.frontmostApplication,
              safari.bundleIdentifier == "com.apple.Safari" else { throw ActionError.safariRequired }
        let app = AXUIElementCreateApplication(safari.processIdentifier)
        guard let window = element(app, kAXFocusedWindowAttribute),
              attribute(window, kAXSubroleAttribute) as? String == kAXStandardWindowSubrole,
              let document = Self.document(in: window),
              let bar = element(document.viewport, kAXVerticalScrollBarAttribute),
              attribute(bar, kAXRoleAttribute) as? String == kAXScrollBarRole
        else { throw ActionError.cannotScroll }
        self.app = app
        self.window = window
        self.webArea = document.area
        self.viewport = document.viewport
        self.bar = bar
    }

    private func validate() throws {
        guard let current = element(app, kAXFocusedWindowAttribute),
              CFEqual(current, window), let document = Self.document(in: current),
              CFEqual(document.area, webArea), CFEqual(document.viewport, viewport),
              let currentBar = element(viewport, kAXVerticalScrollBarAttribute), CFEqual(currentBar, bar),
              let focused = element(app, kAXFocusedWindowAttribute), CFEqual(focused, window),
              attribute(app, kAXFrontmostAttribute) as? Bool == true
        else { throw ActionError.targetChanged }
    }

    func position() throws -> Double {
        guard let value = attribute(bar, kAXValueAttribute) as? Double, (0...1).contains(value)
        else { throw ActionError.cannotScroll }
        return value
    }

    func page(_ direction: ScrollDirection) async throws {
        let visible = try height(viewport)
        let range = try height(webArea) - visible
        guard range > 0 else { throw ActionError.cannotScroll }
        let before = try position()
        let delta = (direction == .down ? 1 : -1) * visible / range
        let next = min(1, max(0, before + delta))
        guard next != before else { throw ActionError.edge }

        try validate()
        try Task.checkCancellation()
        guard AXUIElementSetAttributeValue(bar, kAXValueAttribute as CFString, NSNumber(value: next)) == .success
        else { throw ActionError.cannotScroll }
        // WebKit may acknowledge a write before its position is observable.
        try await Task.sleep(for: .milliseconds(100))
        try validate()
        let after = try position()
        guard direction == .down ? after > before : after < before else { throw ActionError.cannotScroll }
    }

    private static func document(in window: AXUIElement) -> (area: AXUIElement, viewport: AXUIElement)? {
        // Only walk Safari's window containers. Stop at the web area and
        // reject ambiguous layouts such as two visible web views.
        var queue = [window]
        var result: (AXUIElement, AXUIElement)?
        var index = 0
        var budget = 128
        while index < queue.count {
            let parent = queue[index]
            index += 1
            guard let children = attribute(parent, kAXChildrenAttribute) as? [AXUIElement],
                  children.count <= budget else { return nil }
            budget -= children.count
            for child in children {
                guard !Task.isCancelled, let role = attribute(child, kAXRoleAttribute) as? String else { return nil }
                switch role {
                case "AXWebArea":
                    guard result == nil, attribute(parent, kAXRoleAttribute) as? String == kAXScrollAreaRole
                    else { return nil }
                    result = (child, parent)
                case kAXSheetRole: return nil
                case kAXSplitGroupRole, kAXTabGroupRole, kAXGroupRole, kAXScrollAreaRole:
                    queue.append(child)
                default: break
                }
            }
        }
        return result
    }
}

private func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    AXUIElementSetMessagingTimeout(element, 0.1)
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
    return value
}

private func element(_ parent: AXUIElement, _ name: String) -> AXUIElement? {
    guard let value = attribute(parent, name), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
    return (value as! AXUIElement)
}

private func height(_ element: AXUIElement) throws -> Double {
    var size = CGSize.zero
    guard let raw = attribute(element, kAXSizeAttribute), CFGetTypeID(raw) == AXValueGetTypeID(),
          AXValueGetValue(raw as! AXValue, .cgSize, &size), size.height.isFinite, size.height > 0
    else { throw ActionError.cannotScroll }
    return size.height
}
