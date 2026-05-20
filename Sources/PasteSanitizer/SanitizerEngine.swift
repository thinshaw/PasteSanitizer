import AppKit
import UserNotifications
import Carbon.HIToolbox

@MainActor
final class SanitizerEngine: ObservableObject {
    @Published var lastResult: SanitizeResult?
    @Published var accessibilityGranted = false

    private let hotkey = HotkeyManager()

    init() {
        accessibilityGranted = AXIsProcessTrusted()
        hotkey.onActivate = { [weak self] in self?.handleActivation() }
        hotkey.start()
        requestNotificationPermission()

        // Keep accessibilityGranted in sync with system state
        Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.accessibilityGranted = AXIsProcessTrusted() }
        }
    }

    private func handleActivation() {
        let pasteboard = NSPasteboard.general

        let rawText: String?
        if let plain = pasteboard.string(forType: .string) {
            rawText = plain
        } else if let html = pasteboard.string(forType: .html) {
            rawText = stripHTML(html)
        } else {
            rawText = nil
        }

        guard let text = rawText, !text.isEmpty else { return }

        let result = Sanitizer.sanitize(text)
        lastResult = result

        pasteboard.clearContents()
        pasteboard.setString(result.text, forType: .string)

        sendCommandV()

        if result.wasChanged {
            notify(result)
        }
    }

    private func sendCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let vKey = CGKeyCode(kVK_ANSI_V)
        let down = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: true)
        down?.flags = .maskCommand
        let up = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: false)
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }

    private func stripHTML(_ html: String) -> String {
        guard let data = html.data(using: .utf8),
              let attr = try? NSAttributedString(
                data: data,
                options: [.documentType: NSAttributedString.DocumentType.html,
                          .characterEncoding: String.Encoding.utf8.rawValue],
                documentAttributes: nil)
        else {
            return html.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        }
        return attr.string
    }

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { _, _ in }
    }

    private func notify(_ result: SanitizeResult) {
        let content = UNMutableNotificationContent()
        content.title = "Paste Sanitizer"
        content.body = "Cleaned: " + result.changes.joined(separator: ", ")
        let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }
}
