import AppKit
import IOKit.ps
import Observation

/// Whether the Mac is being kept awake, until when, and what that means right now.
@MainActor
@Observable
final class Keeper {
    private(set) var active = false
    /// nil while active is indefinitely.
    private(set) var until: Date?

    @ObservationIgnored let settings: Settings
    @ObservationIgnored let power = Power()
    @ObservationIgnored var changed: () -> Void = {}
    @ObservationIgnored private var displayOff = false
    @ObservationIgnored private var end: DispatchSourceTimer?
    @ObservationIgnored private var tick: DispatchSourceTimer?
    @ObservationIgnored private var turningOff: Task<Void, Never>?

    init(settings: Settings) {
        self.settings = settings
        settings.changed = { [weak self] in self?.apply() }
    }

    /// Listens to the system. Apart from `init` so that tests can do without.
    func start() {
        if settings.lidLeftIgnored {
            power.setIgnoresLid(false, force: true)
            settings.lidLeftIgnored = false
        }
        let workspace = NSWorkspace.shared.notificationCenter
        func on(_ center: NotificationCenter, _ name: Notification.Name, _ run: @escaping @MainActor (Keeper) -> Void) {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { if let self { run(self) } }
            }
        }
        on(workspace, NSWorkspace.screensDidSleepNotification) { $0.display(off: true) }
        on(workspace, NSWorkspace.screensDidWakeNotification) { $0.display(off: false) }
        on(workspace, NSWorkspace.willSleepNotification) { if $0.settings.deactivateOnSleep { $0.deactivate() } }
        on(workspace, NSWorkspace.didWakeNotification) { $0.apply() }
        on(.default, NSApplication.didChangeScreenParametersNotification) { $0.apply() }

        let context = Unmanaged.passUnretained(self).toOpaque()
        let source = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else { return }
            let address = Int(bitPattern: context)
            MainActor.assumeIsolated {
                Unmanaged<Keeper>.fromOpaque(UnsafeRawPointer(bitPattern: address)!).takeUnretainedValue().apply()
            }
        }, context)?.takeRetainedValue()
        if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes) }
    }

    /// 0 minutes is indefinitely.
    func activate(minutes: Int? = nil) {
        activate(seconds: (minutes ?? settings.defaultMinutes) * 60)
    }

    func activate(seconds: Int) {
        active = true
        until = seconds > 0 ? Date.now.addingTimeInterval(TimeInterval(seconds)) : nil
        end?.cancel()
        end = seconds > 0 ? timer(after: .seconds(seconds)) { $0.deactivate() } : nil
        apply()
    }

    func deactivate() {
        active = false
        until = nil
        end?.cancel()
        end = nil
        turningOff?.cancel()
        turningOff = nil
        apply()
    }

    func toggle() {
        if active { deactivate() } else { activate() }
    }

    func turnDisplayOff() {
        if !active { activate() }
        turningOff?.cancel()
        turningOff = Task {
            // The hand is still on the mouse, and any movement lights the display again.
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            power.turnDisplayOff()
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled else { return }
            turningOff = nil
            apply()
        }
        apply()
    }

    private func display(off: Bool) {
        displayOff = off
        if !off {
            turningOff?.cancel()
            turningOff = nil
        }
        apply()
    }

    private func apply() {
        let off = displayOff || turningOff != nil
        power.set(Rules.hold(active: active, displayMayTurnOff: settings.displayMayTurnOff, displayOff: off))

        let lid = Power.lidClosed
        let ignore = Rules.ignoresLid(
            wanted: settings.ignoreLid && lid != nil, active: active, onPower: Power.onPower, external: Power.hasExternalDisplay,
            lidClosed: lid == true, displayOff: off, already: power.ignoresLid
        )
        // Noted first: a crash in between is then cleaned up as well.
        if ignore { settings.lidLeftIgnored = true }
        if power.setIgnoresLid(ignore), !ignore { settings.lidLeftIgnored = false }

        if power.hold == .display, settings.keepAppsActive { power.showActivity() }

        if active, tick == nil {
            tick = timer(after: .seconds(30), every: .seconds(30)) { $0.apply() }
        } else if !active {
            tick?.cancel()
            tick = nil
        }
        changed()
    }

    /// On the wall clock, so that sleep counts; strict, so that macOS does not put it off while the app is in the background.
    private func timer(after: DispatchTimeInterval, every: DispatchTimeInterval = .never, _ run: @escaping @MainActor (Keeper) -> Void) -> DispatchSourceTimer {
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: .main)
        timer.schedule(wallDeadline: .now() + after, repeating: every)
        timer.setEventHandler { [weak self] in
            MainActor.assumeIsolated { if let self { run(self) } }
        }
        timer.activate()
        return timer
    }
}
