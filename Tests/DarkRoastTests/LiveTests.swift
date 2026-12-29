import AppKit
import IOKit.pwr_mgt
import XCTest
@testable import DarkRoast

/// Turns this Mac's display off for a minute and a half, with DARK_ROAST_LIVE=1, unless somebody is using the Mac.
@MainActor
final class LiveTests: XCTestCase {
    func testTheDisplayIsOffAndTheMacStaysAwake() async throws {
        guard ProcessInfo.processInfo.environment["DARK_ROAST_LIVE"] != nil else { throw XCTSkip("not asked for") }
        let idle = CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: CGEventType(rawValue: ~0)!)
        guard idle > 300 else { throw XCTSkip("the Mac was used \(Int(idle)) s ago") }
        _ = NSApplication.shared
        let settings = Settings(store: UserDefaults(suiteName: "me.tirth.darkroast.live")!)
        let keeper = Keeper(settings: settings)
        keeper.start()
        settings.displayMayTurnOff = false
        keeper.activate()
        XCTAssertEqual(keeper.power.hold, .display)
        let start = Date.now, awake = SuspendingClock.now
        keeper.turnDisplayOff()
        XCTAssertEqual(keeper.power.hold, .system)
        for second in stride(from: 15, through: 90, by: 15) {
            try await Task.sleep(for: .seconds(15))
            print("LIVE \(second) s: display off \(CGDisplayIsAsleep(CGMainDisplayID()) != 0), hold \(keeper.power.hold), lid ignored \(keeper.power.ignoresLid)")
            XCTAssertNotEqual(CGDisplayIsAsleep(CGMainDisplayID()), 0)
        }
        let slept = Date.now.timeIntervalSince(start) - Double((SuspendingClock.now - awake).components.seconds)
        print("LIVE the Mac slept for \(Int(slept)) s")
        XCTAssertLessThan(slept, 2)
        var activity = IOPMAssertionID(kIOPMNullAssertionID)
        IOPMAssertionDeclareUserActivity("Dark Roast test" as CFString, kIOPMUserActiveLocal, &activity)
        defer { IOPMAssertionRelease(activity) }
        try await Task.sleep(for: .seconds(4))
        XCTAssertEqual(CGDisplayIsAsleep(CGMainDisplayID()), 0)
        XCTAssertEqual(keeper.power.hold, .display, "with the display back, it is kept on again")
        keeper.deactivate()
    }
}
