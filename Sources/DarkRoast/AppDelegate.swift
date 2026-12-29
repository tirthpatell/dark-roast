import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let settings = Settings()
    private lazy var keeper = Keeper(settings: settings)
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private var window: NSWindow?
    private var signals: [DispatchSourceSignal] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        item.button?.target = self
        item.button?.action = #selector(clicked)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        keeper.changed = { [weak self] in self?.showState() }
        keeper.start()
        if settings.activateAtLaunch { keeper.activate() } else { showState() }
        if settings.showAtLaunch || !settings.launchedBefore { showSettings() }
        settings.launchedBefore = true

        // `kill` and a logout should also take back what was asked of macOS.
        for number in [SIGTERM, SIGINT, SIGHUP] {
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler { MainActor.assumeIsolated { NSApp.terminate(nil) } }
            source.activate()
            signals.append(source)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        keeper.deactivate()
    }

    /// Opening the app again is the way in when the icon is hidden behind the notch.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showSettings()
        return false
    }

    private func showState() {
        guard let button = item.button else { return }
        let image = CupImage.make(active: keeper.active)
        button.image = image
        button.setAccessibilityLabel(image.accessibilityDescription)
        button.toolTip = state
    }

    private var state: String {
        guard keeper.active else { return "Dark Roast is off" }
        guard let until = keeper.until else { return "Keeping your Mac awake" }
        return "Keeping your Mac awake until \(until.formatted(date: .omitted, time: .shortened))"
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            // A status item with a menu opens it on every click, so it only has one for as long as it is open.
            item.menu = menu()
            item.button?.performClick(nil)
            item.menu = nil
        } else {
            keeper.toggle()
        }
    }

    func menu() -> NSMenu {
        let menu = NSMenu()
        func add(_ title: String, _ action: Selector?, _ key: String = "", symbol: String? = nil) -> NSMenuItem {
            let entry = NSMenuItem(title: title, action: action, keyEquivalent: key)
            entry.target = self
            entry.image = symbol.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) }
            menu.addItem(entry)
            return entry
        }
        _ = add(state, nil)
        menu.addItem(.separator())
        _ = add("Turn Display Off Now", #selector(turnDisplayOff), symbol: "moon")
        add("Let Display Turn Off", #selector(toggleDisplay)).state = settings.displayMayTurnOff ? .on : .off
        menu.addItem(.separator())
        let durations = NSMenu()
        for minutes in Durations.choices {
            let entry = NSMenuItem(title: Durations.title(minutes), action: #selector(activateFor), keyEquivalent: "")
            entry.target = self
            entry.tag = minutes
            durations.addItem(entry)
        }
        add("Activate For", nil).submenu = durations
        if keeper.active { _ = add("Deactivate", #selector(deactivate)) }
        menu.addItem(.separator())
        _ = add("Settings…", #selector(showSettings), ",", symbol: "gearshape")
        _ = add("About Dark Roast", #selector(about))
        _ = add("Check for Updates…", #selector(checkForUpdates))
        menu.addItem(.separator())
        _ = add("Quit Dark Roast", #selector(quit), "q")
        return menu
    }

    @objc private func turnDisplayOff() { keeper.turnDisplayOff() }
    @objc private func toggleDisplay() { settings.displayMayTurnOff.toggle() }
    @objc private func activateFor(_ sender: NSMenuItem) { keeper.activate(minutes: sender.tag) }
    @objc private func deactivate() { keeper.deactivate() }
    @objc private func checkForUpdates() { Task { await Updates.check() } }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func about() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc func showSettings() {
        if window == nil {
            let new = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(settings: settings, hasLid: Power.lidClosed != nil)))
            new.title = "Dark Roast Settings"
            new.styleMask = [.titled, .closable]
            new.isReleasedWhenClosed = false
            new.center()
            window = new
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}
