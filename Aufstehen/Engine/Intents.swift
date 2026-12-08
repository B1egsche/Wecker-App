import Foundation
import AppIntents

/// Aktion für die Kurzbefehle-Automation („App wird geschlossen/geöffnet“).
/// Merkt sich die Uhrzeit als letzte Handynutzung (zählt nur zwischen 21 und 3 Uhr)
/// und stellt den Wecker neu.
struct RecordUsageIntent: AppIntent {
    static let title: LocalizedStringResource = "Handynutzung erfassen"

    func perform() async throws -> some IntentResult {
        await WeckerEngine.shared.recordUsage()
        return .result()
    }
}

/// Läuft, wenn du beim klingelnden Wecker auf Stopp drückst (oder eine Taste am iPhone).
/// Stellt den nächsten Wecker auf eine Minute später.
struct AlarmStoppedIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Wecker gestoppt"
    static let isDiscoverable: Bool = false

    @Parameter(title: "Wecker-ID")
    var alarmID: String

    init() {}

    init(alarmID: String) {
        self.alarmID = alarmID
    }

    func perform() async throws -> some IntentResult {
        await WeckerEngine.shared.alarmStopped(id: UUID(uuidString: alarmID))
        return .result()
    }
}

/// Zweiter Knopf am Wecker („QR scannen“): öffnet die App direkt mit dem Scanner.
struct ScanFromAlarmIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "QR-Code scannen"
    static let isDiscoverable: Bool = false
    static let openAppWhenRun: Bool = true

    @Parameter(title: "Wecker-ID")
    var alarmID: String

    init() {}

    init(alarmID: String) {
        self.alarmID = alarmID
    }

    func perform() async throws -> some IntentResult {
        await WeckerEngine.shared.scanRequested(fromAlarm: UUID(uuidString: alarmID))
        return .result()
    }
}
