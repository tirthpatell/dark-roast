import IOKit.pwr_mgt
import XCTest
@testable import DarkRoast

final class RulesTests: XCTestCase {
    func testTheDisplayIsOnlyHeldWhenItShouldStayOn() {
        XCTAssertEqual(Rules.hold(active: false, displayMayTurnOff: false, displayOff: false), .none)
        XCTAssertEqual(Rules.hold(active: true, displayMayTurnOff: true, displayOff: false), .system)
        XCTAssertEqual(Rules.hold(active: true, displayMayTurnOff: false, displayOff: false), .display)
        XCTAssertEqual(Rules.hold(active: true, displayMayTurnOff: false, displayOff: true), .system)
    }

    private func lid(wanted: Bool = true, active: Bool = true, onPower: Bool = true, external: Bool = false, closed: Bool = false, displayOff: Bool = false, already: Bool = false) -> Bool {
        Rules.ignoresLid(wanted: wanted, active: active, onPower: onPower, external: external, lidClosed: closed, displayOff: displayOff, already: already)
    }

    func testTheLid() {
        XCTAssertTrue(lid(external: true))
        XCTAssertFalse(lid(closed: true), "closing a Mac without an external display puts it to sleep")
        XCTAssertTrue(lid(closed: true, already: true), "the external display was switched off")
        XCTAssertTrue(lid(displayOff: true, already: true), "it went away while off, with the lid still open")
        XCTAssertFalse(lid(already: true), "the external display was unplugged, with the lid open")
        XCTAssertFalse(lid(onPower: false, external: true, closed: true, already: true))
        XCTAssertFalse(lid(wanted: false, external: true, already: true))
        XCTAssertFalse(lid(active: false, external: true, already: true))
    }

    func testDurations() {
        XCTAssertEqual(Durations.choices.map(Durations.title), [
            "Indefinitely", "5 minutes", "10 minutes", "15 minutes", "30 minutes", "1 hour", "2 hours", "5 hours",
        ])
    }

    func testThePermissionIsCalledWhatTheMacCallsIt() {
        func steps(_ major: Int, _ minor: Int) -> String {
            ControlPermission.steps(for: OperatingSystemVersion(majorVersion: major, minorVersion: minor, patchVersion: 0))
        }
        XCTAssertTrue(steps(26, 5).contains("Accessibility"))
        XCTAssertTrue(steps(27, 2).contains("Device Control and Data Access"))
        XCTAssertTrue(steps(27, 3).contains("System & App Protection Override"))
        XCTAssertTrue(steps(28, 0).contains("System & App Protection Override"))
    }

    func testVersions() {
        XCTAssertTrue(Updates.isNewer("v1.10", than: "1.9"))
        XCTAssertTrue(Updates.isNewer("v1.0.1", than: "1.0"))
        XCTAssertFalse(Updates.isNewer("v1.0", than: "1.0"))
        XCTAssertFalse(Updates.isNewer("v0.9", than: "1.0"))
    }
}

/// Against the real macOS: what is asked for has to arrive there.
@MainActor
final class KeeperTests: XCTestCase {
    private static let suite = "me.tirth.darkroast.tests"
    private var settings: Settings!
    private var keeper: Keeper!

    override func setUp() async throws {
        UserDefaults().removePersistentDomain(forName: Self.suite)
        settings = Settings(store: UserDefaults(suiteName: Self.suite)!)
        keeper = Keeper(settings: settings)
    }

    override func tearDown() async throws {
        keeper.deactivate()
        UserDefaults().removePersistentDomain(forName: Self.suite)
    }

    private var held: [String] {
        var all: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&all) == kIOReturnSuccess,
              let mine = (all?.takeRetainedValue() as? [NSNumber: [[String: Any]]])?[NSNumber(value: getpid())] else { return [] }
        return mine.compactMap { $0[kIOPMAssertionTypeKey] as? String }.sorted()
    }

    func testMacOSIsToldAndToldAgain() {
        XCTAssertEqual(held, [])
        keeper.activate()
        XCTAssertEqual(held, ["PreventUserIdleSystemSleep"])
        settings.displayMayTurnOff = false
        XCTAssertEqual(held, ["PreventUserIdleDisplaySleep", "PreventUserIdleSystemSleep"], "the display alone does not keep a dark Mac awake")
        settings.displayMayTurnOff = true
        XCTAssertEqual(held, ["PreventUserIdleSystemSleep"])
        keeper.deactivate()
        XCTAssertEqual(held, [])
    }

    func testItEndsOnTime() async throws {
        keeper.activate(seconds: 1)
        XCTAssertNotNil(keeper.until)
        XCTAssertEqual(held.count, 1)
        try await Task.sleep(for: .seconds(2))
        XCTAssertFalse(keeper.active)
        XCTAssertEqual(held, [])
    }

    func testALaterChoiceReplacesTheTime() async throws {
        keeper.activate(seconds: 1)
        keeper.activate(seconds: 0)
        try await Task.sleep(for: .seconds(2))
        XCTAssertTrue(keeper.active)
    }

    func testTheLidIsAlwaysTakenBack() {
        XCTAssertTrue(keeper.power.setIgnoresLid(true), "macOS takes the call")
        XCTAssertTrue(keeper.power.ignoresLid)
        keeper.activate()
        XCTAssertEqual(settings.lidLeftIgnored, keeper.power.ignoresLid)
        keeper.deactivate()
        XCTAssertFalse(keeper.power.ignoresLid)
        XCTAssertFalse(settings.lidLeftIgnored)
        XCTAssertTrue(keeper.power.setIgnoresLid(false, force: true), "macOS takes the call")
    }

    func testSettingsAreKept() {
        settings.defaultMinutes = 30
        settings.displayMayTurnOff = false
        let again = Settings(store: UserDefaults(suiteName: Self.suite)!)
        XCTAssertEqual(again.defaultMinutes, 30)
        XCTAssertFalse(again.displayMayTurnOff)
    }
}
