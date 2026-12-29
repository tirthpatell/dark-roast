import Foundation
import Observation

@MainActor
@Observable
final class Settings {
    var defaultMinutes: Int { didSet { save(defaultMinutes, "defaultMinutes") } }
    var displayMayTurnOff: Bool { didSet { save(displayMayTurnOff, "displayMayTurnOff") } }
    var keepAppsActive: Bool { didSet { save(keepAppsActive, "keepAppsActive") } }
    var ignoreLid: Bool { didSet { save(ignoreLid, "ignoreLid") } }
    var activateAtLaunch: Bool { didSet { save(activateAtLaunch, "activateAtLaunch") } }
    var deactivateOnSleep: Bool { didSet { save(deactivateOnSleep, "deactivateOnSleep") } }
    var showAtLaunch: Bool { didSet { save(showAtLaunch, "showAtLaunch") } }

    @ObservationIgnored var changed: () -> Void = {}
    @ObservationIgnored private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
        func read<T>(_ key: String, _ fallback: T) -> T { store.object(forKey: key) as? T ?? fallback }
        defaultMinutes = read("defaultMinutes", 0)
        displayMayTurnOff = read("displayMayTurnOff", true)
        keepAppsActive = read("keepAppsActive", false)
        ignoreLid = read("ignoreLid", true)
        activateAtLaunch = read("activateAtLaunch", true)
        deactivateOnSleep = read("deactivateOnSleep", true)
        showAtLaunch = read("showAtLaunch", false)
    }

    private func save(_ value: Any, _ key: String) {
        store.set(value, forKey: key)
        changed()
    }

    var launchedBefore: Bool {
        get { store.bool(forKey: "launchedBefore") }
        set { store.set(newValue, forKey: "launchedBefore") }
    }

    /// Still set at launch when the app did not get to clean up.
    var lidLeftIgnored: Bool {
        get { store.bool(forKey: "lidLeftIgnored") }
        set { if newValue != lidLeftIgnored { store.set(newValue, forKey: "lidLeftIgnored") } }
    }
}
