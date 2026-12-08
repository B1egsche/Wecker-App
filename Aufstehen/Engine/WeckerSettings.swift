import Foundation

/// Alles, was du in der App einstellst.
struct WeckerSettings: Equatable {
    var sleepMinutes: Int
    /// Minuten nach Mitternacht
    var earliestMinutes: Int
    /// Minuten nach Mitternacht
    var latestMinutes: Int
    /// Wochentage im Calendar-Format: 1 = Sonntag, 2 = Montag … 7 = Samstag
    var weekdays: Set<Int>
    /// Erster pausierter Morgen (Tagesbeginn)
    var pauseFrom: Date?
    /// Letzter pausierter Morgen (Tagesbeginn)
    var pauseThrough: Date?

    static let standard = WeckerSettings(
        sleepMinutes: Rules.defaultSleepMinutes,
        earliestMinutes: Rules.defaultEarliestMinutes,
        latestMinutes: Rules.defaultLatestMinutes,
        weekdays: Set(1...7),
        pauseFrom: nil,
        pauseThrough: nil
    )

    private enum Key {
        static let sleep = "settings.sleepMinutes"
        static let earliest = "settings.earliestMinutes"
        static let latest = "settings.latestMinutes"
        static let weekdays = "settings.weekdays"
        static let pauseFrom = "settings.pauseFrom"
        static let pauseThrough = "settings.pauseThrough"
    }

    static func load(from defaults: UserDefaults = .standard) -> WeckerSettings {
        var settings = WeckerSettings.standard
        if defaults.object(forKey: Key.sleep) != nil {
            settings.sleepMinutes = defaults.integer(forKey: Key.sleep)
        }
        if defaults.object(forKey: Key.earliest) != nil {
            settings.earliestMinutes = defaults.integer(forKey: Key.earliest)
        }
        if defaults.object(forKey: Key.latest) != nil {
            settings.latestMinutes = defaults.integer(forKey: Key.latest)
        }
        if let days = defaults.array(forKey: Key.weekdays) as? [Int] {
            settings.weekdays = Set(days)
        }
        settings.pauseFrom = defaults.object(forKey: Key.pauseFrom) as? Date
        settings.pauseThrough = defaults.object(forKey: Key.pauseThrough) as? Date
        return settings
    }

    func save(to defaults: UserDefaults = .standard) {
        defaults.set(sleepMinutes, forKey: Key.sleep)
        defaults.set(earliestMinutes, forKey: Key.earliest)
        defaults.set(latestMinutes, forKey: Key.latest)
        defaults.set(weekdays.sorted(), forKey: Key.weekdays)
        if let pauseFrom, let pauseThrough {
            defaults.set(pauseFrom, forKey: Key.pauseFrom)
            defaults.set(pauseThrough, forKey: Key.pauseThrough)
        } else {
            defaults.removeObject(forKey: Key.pauseFrom)
            defaults.removeObject(forKey: Key.pauseThrough)
        }
    }
}
