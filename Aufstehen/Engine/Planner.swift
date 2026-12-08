import Foundation

/// Reine Zeitrechnung ohne Nebenwirkungen.
struct Planner {
    let settings: WeckerSettings
    var calendar: Calendar = .current

    /// Für welchen Morgen zählt eine Handynutzung zum Zeitpunkt `date`?
    /// `nil` heißt: außerhalb von 21–3 Uhr, zählt nicht.
    func morningForUsage(at date: Date) -> Date? {
        let hour = calendar.component(.hour, from: date)
        let day = calendar.startOfDay(for: date)
        if hour >= Rules.windowStartHour {
            return addingDays(1, to: day)
        }
        if hour < Rules.windowEndHour {
            return day
        }
        return nil
    }

    /// Uhrzeit (Minuten nach Mitternacht) an einem bestimmten Morgen.
    func time(_ minutes: Int, on morning: Date) -> Date {
        calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: morning)
            ?? morning.addingTimeInterval(TimeInterval(minutes * 60))
    }

    func earliest(on morning: Date) -> Date {
        time(settings.earliestMinutes, on: morning)
    }

    func latest(on morning: Date) -> Date {
        max(time(settings.latestMinutes, on: morning), earliest(on: morning))
    }

    /// Weckzeit = letzte Handynutzung + Schlafdauer, aber nie vor der frühesten
    /// und nie nach der spätesten Weckzeit. Ohne erfasste Nutzung: späteste Weckzeit.
    func wakeTime(on morning: Date, lastUsage: Date?) -> Date {
        let lowest = earliest(on: morning)
        let highest = latest(on: morning)
        guard let lastUsage else { return highest }
        let target = lastUsage.addingTimeInterval(TimeInterval(settings.sleepMinutes * 60))
        return min(max(target, lowest), highest)
    }

    /// Soll an diesem Morgen überhaupt ein Wecker klingeln (Wochentag, Pause)?
    func isActive(_ morning: Date) -> Bool {
        let weekday = calendar.component(.weekday, from: morning)
        guard settings.weekdays.contains(weekday) else { return false }
        if let from = settings.pauseFrom, let through = settings.pauseThrough,
           morning >= from, morning <= through {
            return false
        }
        return true
    }

    func addingDays(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date)
            ?? date.addingTimeInterval(TimeInterval(days) * 86_400)
    }
}
