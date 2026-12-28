// The Maximizer: keeps maximized windows maximized when displays change.
//
// macOS has no "maximized" flag, so a window counts as maximized when it fills
// its screen's usable area (menubar and Dock excluded), however it got there.
// macOS shrinks windows before telling apps the displays changed, so the app
// keeps a snapshot of maximized windows taken under the previous display setup
// and re-maximizes those once the new setup is in place.

import AppKit
import ApplicationServices
import ServiceManagement

let tolerance: CGFloat = 40  // points of slack, for apps that size in steps (Terminal)

// MARK: - Accessibility helpers

func axValue<T>(_ element: AXUIElement, _ attribute: String) -> T? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else {
        return nil
    }
    return value as? T
}

func frame(of window: AXUIElement) -> CGRect? {
    guard let posValue: AXValue = axValue(window, kAXPositionAttribute),
        let sizeValue: AXValue = axValue(window, kAXSizeAttribute)
    else { return nil }
    var pos = CGPoint.zero
    var size = CGSize.zero
    AXValueGetValue(posValue, .cgPoint, &pos)
    AXValueGetValue(sizeValue, .cgSize, &size)
    return CGRect(origin: pos, size: size)
}

func setFrame(of window: AXUIElement, to rect: CGRect) {
    var pos = rect.origin
    var size = rect.size
    let posValue = AXValueCreate(.cgPoint, &pos)!
    let sizeValue = AXValueCreate(.cgSize, &size)!
    // Position, size, position again: a window that can't grow past the old
    // screen edge gets its size right on the second pass.
    AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, posValue)
    AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
    AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, posValue)
}

/// Usable area of each screen, in Accessibility coordinates (top-left origin).
func screenAreas() -> [CGRect] {
    guard let primaryHeight = NSScreen.screens.first?.frame.height else { return [] }
    return NSScreen.screens.map { screen in
        let f = screen.visibleFrame
        return CGRect(x: f.minX, y: primaryHeight - f.maxY, width: f.width, height: f.height)
    }
}

/// Identifies the display setup, so a snapshot is only taken under a known one.
func displayConfiguration() -> String {
    NSScreen.screens.map { "\($0.frame)" }.joined(separator: "|")
}

/// Every normal, visible window of every regular app.
func allWindows() -> [AXUIElement] {
    NSWorkspace.shared.runningApplications
        .filter { $0.activationPolicy == .regular }
        .flatMap { app -> [AXUIElement] in
            let element = AXUIElementCreateApplication(app.processIdentifier)
            let windows: [AXUIElement] = axValue(element, kAXWindowsAttribute) ?? []
            return windows.filter { window in
                (axValue(window, kAXSubroleAttribute) as String?) == kAXStandardWindowSubrole
                    && (axValue(window, kAXMinimizedAttribute) as Bool?) != true
                    && (axValue(window, "AXFullScreen") as Bool?) != true
            }
        }
}

func isMaximized(_ window: AXUIElement, areas: [CGRect]) -> Bool {
    guard let f = frame(of: window) else { return false }
    return areas.contains { area in
        abs(f.minX - area.minX) <= tolerance && abs(f.minY - area.minY) <= tolerance
            && abs(f.maxX - area.maxX) <= tolerance && abs(f.maxY - area.maxY) <= tolerance
    }
}

func maximizedWindows() -> [AXUIElement] {
    let areas = screenAreas()
    return allWindows().filter { isMaximized($0, areas: areas) }
}

/// Fills the screen the window's centre is on (or the nearest one).
func maximize(_ window: AXUIElement) {
    guard let f = frame(of: window) else { return }
    let areas = screenAreas()
    let centre = CGPoint(x: f.midX, y: f.midY)
    let target =
        areas.first { $0.contains(centre) }
        ?? areas.min { distance($0, centre) < distance($1, centre) }
    if let target { setFrame(of: window, to: target) }
}

func distance(_ rect: CGRect, _ point: CGPoint) -> CGFloat {
    hypot(rect.midX - point.x, rect.midY - point.y)
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    let enabledItem = NSMenuItem(
        title: "Enabled", action: #selector(toggleEnabled), keyEquivalent: "")
    let loginItem = NSMenuItem(
        title: "Launch at Login", action: #selector(toggleLogin), keyEquivalent: "")

    var configuration = displayConfiguration()
    var snapshot: [AXUIElement] = []  // maximized windows under `configuration`
    var lastRefitted: [AXUIElement] = []  // what "Refit Now" re-applies

    var enabled: Bool {
        get { UserDefaults.standard.object(forKey: "enabled") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "enabled") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let options =
            [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)

        statusItem.button?.image = NSImage(
            systemSymbolName: "arrow.up.left.and.arrow.down.right",
            accessibilityDescription: "The Maximizer")
        let menu = NSMenu()
        menu.addItem(enabledItem)
        menu.addItem(loginItem)
        menu.addItem(NSMenuItem(title: "Refit Now", action: #selector(refitNow), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(
            NSMenuItem(
                title: "Quit The Maximizer", action: #selector(NSApp.terminate), keyEquivalent: "q")
        )
        for item in menu.items {
            item.target = item.action == #selector(NSApp.terminate) ? NSApp : self
        }
        statusItem.menu = menu
        updateMenu()

        // Keep the snapshot fresh while the display setup is unchanged.
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.takeSnapshot()
        }
        takeSnapshot()

        NotificationCenter.default.addObserver(
            self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    func takeSnapshot() {
        // Once the setup has changed, the old snapshot is the one that matters:
        // windows have already been shrunk, so don't overwrite it.
        guard enabled, AXIsProcessTrusted(), displayConfiguration() == configuration else { return }
        snapshot = maximizedWindows()
    }

    @objc func screensChanged() {
        let current = displayConfiguration()
        guard current != configuration else { return }
        let windows = snapshot
        // Let macOS finish moving windows, then refit; the second pass catches
        // apps that were still animating.
        for delay in [1.0, 2.5] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, self.enabled else { return }
                windows.forEach(maximize)
                self.lastRefitted = windows
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            self?.configuration = current
            self?.takeSnapshot()
        }
    }

    @objc func refitNow() {
        var windows = lastRefitted
        for window in maximizedWindows() where !windows.contains(where: { CFEqual($0, window) }) {
            windows.append(window)
        }
        windows.forEach(maximize)
    }

    @objc func toggleEnabled() {
        enabled.toggle()
        updateMenu()
    }

    @objc func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
        }
        updateMenu()
    }

    func updateMenu() {
        enabledItem.state = enabled ? .on : .off
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }
}

// `--list` prints the windows currently seen as maximized, for testing.
if CommandLine.arguments.contains("--list") {
    guard AXIsProcessTrusted() else {
        print("Accessibility permission missing")
        exit(1)
    }
    for window in maximizedWindows() {
        let title: String = axValue(window, kAXTitleAttribute) ?? "(untitled)"
        print("\(title)  \(frame(of: window).map { "\($0)" } ?? "")")
    }
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
