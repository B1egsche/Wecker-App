import Foundation

/// Feste Regeln der App an einer Stelle.
enum Rules {
    /// Handynutzung zählt als „noch wach“ ab dieser Stunde …
    static let windowStartHour = 21
    /// … bis vor diese Stunde (nachts).
    static let windowEndHour = 3

    /// So lange läuft die Weckerkette ab dem ersten Wecker.
    static let chainDuration: TimeInterval = 30 * 60
    /// Nach jedem Stopp klingelt es nach dieser Zeit erneut.
    static let rearmDelay: TimeInterval = 60
    /// Testwecker: klingelt nach 1 Minute, die Kette läuft 5 Minuten.
    static let testStartDelay: TimeInterval = 60
    static let testDuration: TimeInterval = 5 * 60

    /// Standardwerte der Einstellungen
    static let defaultSleepMinutes = 8 * 60
    static let defaultEarliestMinutes = 7 * 60
    static let defaultLatestMinutes = 9 * 60

    /// Längste einstellbare Schlafdauer (23 Stunden)
    static let maxSleepMinutes = 23 * 60
}
