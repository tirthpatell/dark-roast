/// What the app asks macOS for. `system` keeps the Mac awake and leaves the display alone.
enum Hold: Hashable { case none, system, display }

/// The decisions, apart from the system calls that carry them out.
enum Rules {
    static func hold(active: Bool, displayMayTurnOff: Bool, displayOff: Bool) -> Hold {
        guard active else { return .none }
        return displayMayTurnOff || displayOff ? .system : .display
    }

    /// Whether a closed lid should be ignored. A display that is switched off can vanish from the Mac, so once the lid
    /// is closed, or the displays are off, a missing external display no longer ends it. Unplugging always does.
    static func ignoresLid(wanted: Bool, active: Bool, onPower: Bool, external: Bool, lidClosed: Bool, displayOff: Bool, already: Bool) -> Bool {
        guard wanted, active, onPower else { return false }
        return external || (already && (lidClosed || displayOff))
    }
}

enum Durations {
    /// Minutes; 0 is indefinitely.
    static let choices = [0, 5, 10, 15, 30, 60, 120, 300]

    static func title(_ minutes: Int) -> String {
        switch minutes {
        case 0: "Indefinitely"
        case 60: "1 hour"
        case let m where m > 60 && m % 60 == 0: "\(m / 60) hours"
        default: "\(minutes) minutes"
        }
    }
}
