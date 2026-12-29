import AppKit
import IOKit.pwr_mgt
import XCTest
@testable import DarkRoast

/// Turns this Mac's display off for DARK_ROAST_LIVE=<seconds>, once per display setting. Hands off the Mac until it is back.
/// A Mac on power goes to sleep about a minute after its display, so 120 seconds show whether it is kept awake.
@MainActor
final class LiveTests: XCTestCase {
    func testAwakeWhenTheDisplayMayTurnOff() async throws { try await run(displayMayTurnOff: true) }
    func testAwakeWhenTheDisplayIsOtherwiseKeptOn() async throws { try await run(displayMayTurnOff: false) }

    private func run(displayMayTurnOff: Bool) async throws {
        guard let seconds = ProcessInfo.processInfo.environment["DARK_ROAST_LIVE"].flatMap(Int.init) else { throw XCTSkip("not asked for") }
        setbuf(stdout, nil)
        _ = NSApplication.shared
        let settings = Settings(store: UserDefaults(suiteName: "me.tirth.darkroast.live")!)
        settings.displayMayTurnOff = displayMayTurnOff
        let keeper = Keeper(settings: settings)
        keeper.start()
        keeper.activate()
        defer { keeper.deactivate() }
        let start = Date.now, awake = SuspendingClock.now
        keeper.turnDisplayOff()
        XCTAssertEqual(keeper.power.hold, .system)
        for second in stride(from: 15, through: seconds, by: 15) {
            try await Task.sleep(for: .seconds(15))
            print("LIVE \(second) s: display off \(Power.displaysAreOff), active \(keeper.active), hold \(keeper.power.hold)")
            XCTAssertTrue(Power.displaysAreOff)
            XCTAssertTrue(keeper.active)
            XCTAssertEqual(keeper.power.hold, .system)
        }
        let slept = Date.now.timeIntervalSince(start) - Double((SuspendingClock.now - awake).components.seconds)
        print("LIVE the Mac slept for \(Int(slept)) s")
        XCTAssertLessThan(slept, 2)

        var activity = IOPMAssertionID(kIOPMNullAssertionID)
        IOPMAssertionDeclareUserActivity("Dark Roast test" as CFString, kIOPMUserActiveLocal, &activity)
        defer { IOPMAssertionRelease(activity) }
        try await Task.sleep(for: .seconds(5))
        XCTAssertFalse(Power.displaysAreOff)
    }
}
