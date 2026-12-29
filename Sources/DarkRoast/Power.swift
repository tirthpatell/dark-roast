import CoreGraphics
import Foundation
import IOKit.ps
import IOKit.pwr_mgt

/// The system calls: power assertions, the lid, the display.
@MainActor
final class Power {
    private static let reason = "Dark Roast is keeping this Mac awake" as CFString
    /// kPMSetClamshellSleepState in Apple's IOPMLibDefs.h: what macOS itself uses to stay awake with the lid closed.
    private static let setClamshellSleepState: UInt32 = 12

    private(set) var hold = Hold.none
    private(set) var ignoresLid = false
    private var assertion = IOPMAssertionID(kIOPMNullAssertionID)

    @discardableResult
    func set(_ new: Hold) -> Bool {
        guard new != hold else { return true }
        var next = IOPMAssertionID(kIOPMNullAssertionID)
        if new != .none {
            let type = new == .display ? kIOPMAssertPreventUserIdleDisplaySleep : kIOPMAssertPreventUserIdleSystemSleep
            let result = IOPMAssertionCreateWithName(type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), Self.reason, &next)
            guard result == kIOReturnSuccess else { return false }
        }
        // The old one goes last, so that there is no gap between them.
        if hold != .none { IOPMAssertionRelease(assertion) }
        assertion = next
        hold = new
        return true
    }

    /// Moves the mouse to where it already is: other apps then see somebody at the Mac. Needs the Accessibility permission,
    /// and would light a display that is off. (IOPMAssertionDeclareUserActivity leaves the idle time of other apps alone.)
    func showActivity() {
        let anyInput = CGEventType(rawValue: ~0)!
        guard CGPreflightPostEventAccess(), CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: anyInput) > 60,
              let place = CGEvent(source: nil)?.location else { return }
        CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: place, mouseButton: .left)?.post(tap: .cghidEventTap)
    }

    /// The setting is the kernel's and outlives the app, so it is always taken back; `force` after a crash.
    @discardableResult
    func setIgnoresLid(_ on: Bool, force: Bool = false) -> Bool {
        // Repeated while on: macOS resets it now and then.
        guard on || ignoresLid || force else { return true }
        let root = IOPMFindPowerManagement(mach_port_t(MACH_PORT_NULL))
        guard root != 0 else { return false }
        defer { IOServiceClose(root) }
        var value: UInt64 = on ? 1 : 0
        guard IOConnectCallScalarMethod(root, Self.setClamshellSleepState, &value, 1, nil, nil) == kIOReturnSuccess else { return false }
        ignoresLid = on
        return true
    }

    func turnDisplayOff() {
        let pmset = Process()
        pmset.executableURL = URL(filePath: "/usr/bin/pmset")
        pmset.arguments = ["displaysleepnow"]
        try? pmset.run()
    }

    static var onPower: Bool {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let type = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() else { return true }
        return type as String == kIOPSACPowerValue
    }

    /// nil on a Mac without a lid.
    static var lidClosed: Bool? {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return nil }
        defer { IOObjectRelease(root) }
        return IORegistryEntryCreateCFProperty(root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Bool
    }

    static var hasExternalDisplay: Bool {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(16, &ids, &count) == .success else { return false }
        return ids.prefix(Int(count)).contains { CGDisplayIsBuiltin($0) == 0 }
    }
}
