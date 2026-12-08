import Foundation

/// Eine Weckerkette für einen Morgen (oder ein Testlauf).
struct ChainPlan: Codable, Equatable {
    /// Tagesbeginn des Weck-Morgens
    var morning: Date
    /// Erster Wecker
    var start: Date
    /// Danach wird kein neuer Wecker mehr gestellt
    var end: Date
    var isTest: Bool
    /// Wann zuletzt „Stopp“ gedrückt wurde
    var lastStop: Date?

    func isRunning(at now: Date) -> Bool {
        now >= start && now < end
    }

    /// Wann der nächste Wecker dieser Kette klingeln soll – oder `nil`, wenn gerade keiner fällig ist.
    /// Es gibt immer nur EINEN Wecker: Er wird erst nach einem Stopp neu gestellt.
    func nextAlarm(after now: Date) -> Date? {
        if now < start { return start }
        guard now < end, let lastStop else { return nil }
        let next = lastStop.addingTimeInterval(Rules.rearmDelay)
        return (next > now && next < end) ? next : nil
    }
}

/// Ein Wecker, den die App bei AlarmKit angemeldet hat.
struct ScheduledAlarm: Codable, Equatable {
    var id: UUID
    var date: Date
    var plan: ChainPlan
}

/// Ein Eintrag im Verlauf.
struct LogEntry: Codable, Identifiable, Equatable {
    var id: UUID
    var date: Date
    var text: String
    /// Gleichartige Einträge (z. B. Handynutzung) ersetzen sich, statt den Verlauf zu fluten.
    var tag: String?
}

/// Alles, was sich die App zwischen zwei Starts merkt.
struct EngineState: Codable {
    var lastUsage: Date?
    var lastUsageMorning: Date?
    var lastAutomationRun: Date?
    var current: ChainPlan?
    var test: ChainPlan?
    var dismissedMornings: [Date]
    var scheduled: [ScheduledAlarm]
    var scheduledOnOS: String?
    var log: [LogEntry]

    init() {
        dismissedMornings = []
        scheduled = []
        log = []
    }

    // Robustes Laden: Fehlt ein Feld (z. B. nach einem Update der App), gilt der Standardwert.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        lastUsage = try? container.decodeIfPresent(Date.self, forKey: .lastUsage)
        lastUsageMorning = try? container.decodeIfPresent(Date.self, forKey: .lastUsageMorning)
        lastAutomationRun = try? container.decodeIfPresent(Date.self, forKey: .lastAutomationRun)
        current = try? container.decodeIfPresent(ChainPlan.self, forKey: .current)
        test = try? container.decodeIfPresent(ChainPlan.self, forKey: .test)
        dismissedMornings = (try? container.decodeIfPresent([Date].self, forKey: .dismissedMornings)) ?? []
        scheduled = (try? container.decodeIfPresent([ScheduledAlarm].self, forKey: .scheduled)) ?? []
        scheduledOnOS = try? container.decodeIfPresent(String.self, forKey: .scheduledOnOS)
        log = (try? container.decodeIfPresent([LogEntry].self, forKey: .log)) ?? []
    }

    private static let storageKey = "engineState"

    static func load(from defaults: UserDefaults = .standard) -> EngineState {
        guard let data = defaults.data(forKey: storageKey),
              let state = try? JSONDecoder().decode(EngineState.self, from: data) else {
            return EngineState()
        }
        return state
    }

    func save(to defaults: UserDefaults = .standard) {
        if let data = try? JSONEncoder().encode(self) {
            defaults.set(data, forKey: Self.storageKey)
        }
    }
}
