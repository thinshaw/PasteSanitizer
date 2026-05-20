import AppKit
import ApplicationServices
import Carbon.HIToolbox

@MainActor
final class HotkeyManager {
    var onActivate: (() -> Void)?

    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var retryTimer: Timer?

    func start() {
        promptForAccessibilityIfNeeded()
        tryInstallEventTap()

        // Retry every 3 s so the tap activates automatically after the user
        // grants Accessibility without needing to restart the app.
        retryTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tryInstallEventTapIfNeeded() }
        }
    }

    var isInstalled: Bool { eventTap != nil }

    fileprivate func reenableTap() {
        guard let tap = eventTap else { return }
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    fileprivate func processKeyDown(event: CGEvent) -> Bool {
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let flags = event.flags
        guard flags.contains(.maskAlternate) && flags.contains(.maskCommand),
              keyCode == Int64(kVK_ANSI_V) else { return false }
        onActivate?()
        return true
    }

    private func tryInstallEventTap() {
        guard AXIsProcessTrusted() else { return }
        installEventTap()
    }

    private func tryInstallEventTapIfNeeded() {
        guard eventTap == nil else { return }
        tryInstallEventTap()
    }

    private func installEventTap() {
        let mask: CGEventMask = (1 << CGEventType.keyDown.rawValue)
        let userInfo = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: pasteHotkeyCallback,
            userInfo: userInfo
        ) else {
            NSLog("PasteSanitizer: CGEventTap creation failed — Accessibility permission required")
            return
        }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        eventTap = tap
        runLoopSource = source
        retryTimer?.invalidate()
        retryTimer = nil
    }

    private func promptForAccessibilityIfNeeded() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }
}

private let pasteHotkeyCallback: CGEventTapCallBack = { _, type, event, userInfo in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let userInfo {
            let mgr = Unmanaged<HotkeyManager>.fromOpaque(userInfo).takeUnretainedValue()
            MainActor.assumeIsolated { mgr.reenableTap() }
        }
        return Unmanaged.passUnretained(event)
    }
    guard let userInfo, type == .keyDown else { return Unmanaged.passUnretained(event) }
    let mgr = Unmanaged<HotkeyManager>.fromOpaque(userInfo).takeUnretainedValue()
    return MainActor.assumeIsolated { () -> Unmanaged<CGEvent>? in
        mgr.processKeyDown(event: event) ? nil : Unmanaged.passUnretained(event)
    }
}
