import Foundation
import Combine
import UIKit
import AlarmKit

/// Was ein richtiger QR-Code oder Notfallcode beendet hat.
enum DismissResult {
    /// Der laufende Testwecker
    case test
    /// Der klingelnde Wecker bzw. die laufende Kette
    case running
    /// Der nächste geplante Wecker, der noch nicht klingelte (mit seiner Startzeit)
    case upcoming(Date)
    /// Es klingelt nichts, nur der nächste geplante Wecker käme infrage: erst nachfragen.
    /// Abgestellt wurde noch nichts.
    case needsConfirmation(Date)
    /// Es war kein Wecker geplant.
    case nothing

    /// Rückmeldung für den Bildschirm
    var message: String {
        switch self {
        case .test:
            return "Testwecker aus."
        case .running:
            return "Wecker aus. Guten Morgen!"
        case .upcoming(let start):
            return "Wecker am \(Format.dayTime(start)) Uhr ist abgestellt."
        case .needsConfirmation(let start):
            return "Wecker am \(Format.dayTime(start)) Uhr abstellen?"
        case .nothing:
            return "Richtiger Code, aber es ist kein Wecker geplant."
        }
    }

    var endedSomething: Bool {
        switch self {
        case .test, .running, .upcoming:
            return true
        case .needsConfirmation, .nothing:
            return false
        }
    }

    /// Text der Rückfrage, bevor ein noch nicht klingelnder Wecker abgestellt wird.
    static func confirmationText(_ start: Date) -> String {
        "Der Wecker am \(Format.dayTime(start)) Uhr klingelt dann nicht. Das lässt sich nicht rückgängig machen."
    }
}

/// Das Herz der App: merkt sich alles, rechnet die Weckzeit aus und meldet die Wecker bei AlarmKit an.
///
/// Ablauf einer Nacht:
/// 1. Die Kurzbefehle-Automation ruft bei jedem Schließen/Öffnen einer App `recordUsage()` auf.
///    Zwischen 21 und 3 Uhr zählt das als „noch wach“: Weckzeit = jetzt + Schlafdauer,
///    begrenzt auf früheste und späteste Weckzeit.
/// 2. Zur Weckzeit klingelt EIN Wecker. Drückst du Stopp, stellt `alarmStopped()` den nächsten
///    Wecker auf eine Minute später – 30 Minuten lang.
///    Absichtlich immer nur ein Wecker: Laut Entwicklerberichten macht ein neu auslösender
///    AlarmKit-Wecker einen noch klingelnden stumm.
/// 3. QR-Code oder Notfallcode beenden die Kette (`dismiss()`).
@MainActor
final class WeckerEngine: ObservableObject {
    static let shared = WeckerEngine()

    @Published private(set) var settings: WeckerSettings
    @Published private(set) var state: EngineState
    @Published private(set) var authorization: AlarmManager.AuthorizationState
    @Published private(set) var alertingIDs: Set<UUID> = []
    @Published private(set) var signingExpiry: Date?
    @Published private(set) var setupDone: Bool
    /// `true` = die App zeigt sofort den QR-Scanner.
    @Published var showScanner = false

    private let manager = AlarmManager.shared
    private var followUp: ChainPlan?
    private var refreshTask: Task<Void, Never>?
    private var refreshAgain = false
    private var alarmTask: Task<Void, Never>?
    private var authorizationTask: Task<Void, Never>?
    private static let setupKey = "setupDone"

    private init() {
        settings = WeckerSettings.load()
        state = EngineState.load()
        authorization = AlarmManager.shared.authorizationState
        setupDone = UserDefaults.standard.bool(forKey: Self.setupKey)
        signingExpiry = ProvisioningInfo.expirationDate()
    }

    var planner: Planner {
        Planner(settings: settings)
    }

    // MARK: - Auslöser von außen (Kurzbefehle, Wecker-Knöpfe, Scanner)

    /// Kurzbefehle-Automation: Eine App wurde geschlossen oder geöffnet.
    func recordUsage(at now: Date = Date()) async {
        guard storageReady() else { return }
        state.lastAutomationRun = now
        let morning = planner.morningForUsage(at: now)
        if let morning {
            state.lastUsage = now
            state.lastUsageMorning = morning
        }
        await refresh()
        guard let morning else { return }
        if let plan = state.current, plan.morning == morning {
            addLog("Handynutzung \(Format.time(now)) → Wecker \(Format.dayTime(plan.start))", tag: "usage")
        } else {
            addLog("Handynutzung \(Format.time(now)) erfasst – für diesen Morgen ist kein Wecker aktiv", tag: "usage")
        }
        save()
    }

    /// Stopp am klingelnden Wecker (Knopf, Wischen oder eine Taste am iPhone).
    func alarmStopped(id: UUID?, at now: Date = Date()) async {
        guard storageReady() else { return }
        if var plan = activePlan(forAlarm: id, now: now) {
            plan.lastStop = now
            if plan.isTest {
                state.test = plan
            } else {
                state.current = plan
            }
            if let next = plan.nextAlarm(after: now) {
                addLog("Stopp gedrückt → klingelt wieder um \(Format.time(next))")
            } else {
                addLog("Stopp gedrückt – Kettenzeit vorbei, kein weiterer Wecker")
            }
        }
        await refresh()
    }

    /// Zweiter Knopf am Wecker („QR scannen“): Wecker anhalten und App mit Scanner öffnen.
    /// Eine Minute später klingelt es trotzdem wieder – bis der QR-Code gescannt ist.
    func scanRequested(fromAlarm id: UUID?, at now: Date = Date()) async {
        if let id {
            try? manager.stop(id: id)
        }
        showScanner = true
        await alarmStopped(id: id, at: now)
    }

    /// QR-Code oder Notfallcode war richtig. Beendet der Reihe nach: einen laufenden Test,
    /// sonst den klingelnden Wecker bzw. die laufende Kette, sonst den nächsten geplanten
    /// Wecker – egal, wie weit er noch weg ist. Diesen letzten Fall nur mit `upcomingConfirmed`,
    /// sonst kommt `.needsConfirmation` zurück und es passiert nichts.
    @discardableResult
    func dismiss(method: String, upcomingConfirmed: Bool = false, at now: Date = Date()) async -> DismissResult {
        guard storageReady() else { return .nothing }
        // Erst auf den neuesten Stand bringen, damit „nächster Wecker“ wirklich stimmt.
        cleanUp(now: now)
        updatePlans(now: now)

        let alarms = currentAlarms()
        let ringing = Set(alarms.filter { $0.state == .alerting }.map { $0.id })
        var result = DismissResult.nothing

        if let test = state.test, now < test.end {
            // Ein laufender Test wird zuerst beendet – die echte Kette bleibt unberührt.
            state.test = nil
            result = .test
            addLog("Testwecker beendet per \(method)")
        } else {
            var mornings = state.scheduled
                .filter { ringing.contains($0.id) && !$0.plan.isTest }
                .map { $0.plan.morning }
            var upcomingStart: Date?
            if let current = state.current {
                if current.isRunning(at: now) {
                    mornings.append(current.morning)
                } else if ringing.isEmpty, current.start > now {
                    // Nichts klingelt, keine Kette läuft: den nächsten Wecker vorab abstellen –
                    // aber nur, wenn du es in der Rückfrage bestätigt hast.
                    guard upcomingConfirmed else {
                        return .needsConfirmation(current.start)
                    }
                    mornings.append(current.morning)
                    upcomingStart = current.start
                }
            }
            var ended = false
            for morning in mornings where !isDismissed(morning) {
                state.dismissedMornings.append(morning)
                ended = true
            }
            if !ringing.isEmpty || (ended && upcomingStart == nil) {
                result = .running
                addLog("Wecker beendet per \(method)")
            } else if ended, let start = upcomingStart {
                result = .upcoming(start)
                addLog("Wecker \(Format.dayTime(start)) vorab abgestellt per \(method)")
            }
        }

        // Wecker beendeter Ketten stoppen und löschen.
        // Wichtig: erst oben als beendet markieren, dann stoppen – sonst würde der Stopp
        // gleich den nächsten Wecker stellen.
        for record in state.scheduled where isFinished(record.plan) {
            if ringing.contains(record.id) {
                try? manager.stop(id: record.id)
            }
            try? manager.cancel(id: record.id)
        }
        state.scheduled.removeAll { isFinished($0.plan) }
        let known = Set(state.scheduled.map { $0.id })
        for id in ringing where !known.contains(id) {
            try? manager.stop(id: id)
        }

        save()
        await refresh()
        return result
    }

    // MARK: - Einstellungen

    func setSleepMinutes(_ minutes: Int) {
        updateSettings { $0.sleepMinutes = min(max(minutes, 0), Rules.maxSleepMinutes) }
    }

    func setEarliest(_ minutes: Int) {
        updateSettings { settings in
            settings.earliestMinutes = minutes
            if settings.latestMinutes < minutes {
                settings.latestMinutes = minutes
            }
        }
    }

    func setLatest(_ minutes: Int) {
        updateSettings { settings in
            settings.latestMinutes = minutes
            if settings.earliestMinutes > minutes {
                settings.earliestMinutes = minutes
            }
        }
    }

    func setWeekday(_ weekday: Int, active: Bool) {
        updateSettings { settings in
            if active {
                settings.weekdays.insert(weekday)
            } else {
                settings.weekdays.remove(weekday)
            }
        }
    }

    /// Pausiert die nächsten `days` Morgen. Eine gerade laufende Kette zählt nicht mit
    /// und läuft weiter.
    func pause(days: Int, now: Date = Date()) {
        let first = firstPausableMorning(now: now)
        let last = planner.addingDays(max(days, 1) - 1, to: first)
        updateSettings { settings in
            settings.pauseFrom = first
            settings.pauseThrough = last
        }
        addLog("Pause gestartet: " + pauseText(from: first, through: last))
    }

    func endPause() {
        updateSettings { settings in
            settings.pauseFrom = nil
            settings.pauseThrough = nil
        }
        addLog("Pause beendet")
    }

    func startTest(now: Date = Date()) {
        let start = now.addingTimeInterval(Rules.testStartDelay)
        state.test = ChainPlan(
            morning: planner.calendar.startOfDay(for: now),
            start: start,
            end: start.addingTimeInterval(Rules.testDuration),
            isTest: true,
            lastStop: nil
        )
        addLog("Testwecker gestellt: klingelt um \(Format.time(start))")
        save()
        Task { await refresh() }
    }

    func markSetupDone() {
        setupDone = true
        UserDefaults.standard.set(true, forKey: Self.setupKey)
    }

    func requestAlarmAuthorization() async {
        if manager.authorizationState == .notDetermined {
            _ = try? await manager.requestAuthorization()
        } else if manager.authorizationState == .denied,
                  let url = URL(string: UIApplication.openSettingsURLString) {
            _ = await UIApplication.shared.open(url)
        }
        authorization = manager.authorizationState
        await refresh()
    }

    func appBecameActive() async {
        signingExpiry = ProvisioningInfo.expirationDate()
        if let signingExpiry {
            await Reminders.scheduleExpiryReminders(expiry: signingExpiry)
        }
        await refresh()
    }

    /// Hört mit, solange die App läuft: Welche Wecker klingeln gerade? Hat sich die Erlaubnis geändert?
    func startObserving() {
        if alarmTask == nil {
            alarmTask = Task { [weak self] in
                for await alarms in AlarmManager.shared.alarmUpdates {
                    let ringing = Set(alarms.filter { $0.state == .alerting }.map { $0.id })
                    self?.alertingIDs = ringing
                }
            }
        }
        if authorizationTask == nil {
            authorizationTask = Task { [weak self] in
                for await newState in AlarmManager.shared.authorizationUpdates {
                    self?.authorization = newState
                    if newState == .authorized {
                        // Gerade erlaubt (z. B. in den Einstellungen): Wecker sofort stellen.
                        await self?.refresh()
                    }
                }
            }
        }
    }

    // MARK: - Für die Anzeige

    struct AlarmInfo {
        let title: String
        let detail: String
    }

    var isRinging: Bool {
        !alertingIDs.isEmpty
    }

    func isChainActive(now: Date) -> Bool {
        if let test = state.test, test.isRunning(at: now) {
            return true
        }
        if let current = state.current, current.isRunning(at: now), !isDismissed(current.morning) {
            return true
        }
        return false
    }

    func nextAlarmInfo() -> AlarmInfo? {
        guard let plan = state.current, !isDismissed(plan.morning) else { return nil }
        let title = "\(Format.day(plan.start)), \(Format.time(plan.start)) Uhr"
        let detail = reason(for: plan) + "\nKette bis \(Format.time(plan.end)) Uhr"
        return AlarmInfo(title: title, detail: detail)
    }

    var pauseDescription: String? {
        guard let from = settings.pauseFrom, let through = settings.pauseThrough else { return nil }
        return "Pausiert: " + pauseText(from: from, through: through)
    }

    func pausePreview(days: Int, now: Date) -> String {
        let first = firstPausableMorning(now: now)
        let last = planner.addingDays(max(days, 1) - 1, to: first)
        return "Vorschau: " + pauseText(from: first, through: last)
    }

    func isDismissed(_ morning: Date) -> Bool {
        state.dismissedMornings.contains(morning)
    }

    // MARK: - Planen und bei AlarmKit anmelden

    /// Rechnet alles neu und gleicht die Wecker bei AlarmKit ab.
    /// Läuft schon ein Durchgang, wird danach noch einer gemacht. Zurück geht es erst, wenn alles
    /// erledigt ist – wichtig, weil iOS die App nach einem Kurzbefehl oder Wecker-Knopf gleich wieder anhält.
    func refresh() async {
        guard storageReady() else { return }
        if let running = refreshTask {
            refreshAgain = true
            await running.value
            return
        }
        let task = Task {
            repeat {
                self.refreshAgain = false
                await self.performRefresh(now: Date())
            } while self.refreshAgain
            self.refreshTask = nil
        }
        refreshTask = task
        await task.value
    }

    private func performRefresh(now: Date) async {
        authorization = manager.authorizationState
        cleanUp(now: now)
        updatePlans(now: now)
        await syncAlarms(now: now)
        save()
    }

    private func cleanUp(now: Date) {
        let today = planner.calendar.startOfDay(for: now)

        if let through = settings.pauseThrough, through < today {
            var updated = settings
            updated.pauseFrom = nil
            updated.pauseThrough = nil
            settings = updated
            updated.save()
        }
        if let test = state.test, now >= test.end {
            state.test = nil
            addLog("Testwecker vorbei")
        }
        if let current = state.current, now >= current.end {
            if !isDismissed(current.morning) {
                addLog("Weckerkette \(Format.day(current.morning)) ist ohne QR-Code ausgelaufen")
            }
            state.current = nil
        }
        if let usageMorning = state.lastUsageMorning, usageMorning < today {
            state.lastUsage = nil
            state.lastUsageMorning = nil
        }
        let cutoff = planner.addingDays(-14, to: today)
        state.dismissedMornings.removeAll { $0 < cutoff }
        if state.log.count > 80 {
            state.log.removeFirst(state.log.count - 80)
        }
    }

    private func updatePlans(now: Date) {
        // Eine laufende Kette bleibt, wie sie ist: Pause, Wochentage oder neue Zeiten
        // ändern sie nicht mehr. Beenden geht nur per QR-Code oder Notfallcode.
        var keepCurrent = false
        if let current = state.current, current.isRunning(at: now), !isDismissed(current.morning) {
            keepCurrent = true
        }
        if !keepCurrent {
            let next = nextPlan(searchFrom: planner.calendar.startOfDay(for: now), now: now)
            if next?.morning != state.current?.morning || next?.start != state.current?.start {
                state.current = next
            }
        }
        // Zusätzlich schon den Morgen danach planen – falls die App einen Tag lang nicht läuft.
        if let current = state.current {
            followUp = nextPlan(searchFrom: planner.addingDays(1, to: current.morning), now: now)
        } else {
            followUp = nil
        }
    }

    private func nextPlan(searchFrom firstDay: Date, now: Date) -> ChainPlan? {
        let planner = self.planner
        var day = firstDay
        for _ in 0..<21 {
            if !isDismissed(day), planner.isActive(day) {
                let usage = (state.lastUsageMorning == day) ? state.lastUsage : nil
                let start = planner.wakeTime(on: day, lastUsage: usage)
                if start > now {
                    return ChainPlan(
                        morning: day,
                        start: start,
                        end: start.addingTimeInterval(Rules.chainDuration),
                        isTest: false,
                        lastStop: nil
                    )
                }
            }
            day = planner.addingDays(1, to: day)
        }
        return nil
    }

    private struct WantedAlarm {
        let date: Date
        let plan: ChainPlan
    }

    private func wantedAlarms(now: Date) -> [WantedAlarm] {
        var result: [WantedAlarm] = []
        for plan in [state.current, followUp, state.test].compactMap({ $0 }) {
            if !plan.isTest && isDismissed(plan.morning) { continue }
            if let date = plan.nextAlarm(after: now.addingTimeInterval(2)) {
                result.append(WantedAlarm(date: date, plan: plan))
            }
        }
        return result
    }

    private func syncAlarms(now: Date) async {
        guard authorization == .authorized else { return }
        var alarms = currentAlarms()

        // Nach einem iOS-Update alle Wecker neu anlegen: Es gab Fehler, bei denen vorher
        // gestellte Wecker nach dem Update stumm blieben. (Nicht, solange eine Kette läuft.)
        let osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        if state.scheduledOnOS != osVersion && !isChainActive(now: now) {
            for alarm in alarms where alarm.state != .alerting {
                try? manager.cancel(id: alarm.id)
            }
            state.scheduledOnOS = osVersion
            alarms = currentAlarms()
        }

        var byID: [UUID: Alarm] = [:]
        for alarm in alarms {
            byID[alarm.id] = alarm
        }

        // Einträge vergessen, die AlarmKit nicht mehr kennt (haben geklingelt oder wurden gestoppt).
        state.scheduled.removeAll { byID[$0.id] == nil }

        // Unbekannte Wecker (z. B. nach verlorenen Daten) löschen –
        // außer sie klingeln gerade oder sind genau jetzt fällig.
        let known = Set(state.scheduled.map { $0.id })
        for alarm in alarms where !known.contains(alarm.id) && alarm.state != .alerting {
            if let date = fireDate(of: alarm), abs(date.timeIntervalSince(now)) <= 60 { continue }
            try? manager.cancel(id: alarm.id)
        }

        var wanted = wantedAlarms(now: now)
        for record in state.scheduled {
            let isAlerting = byID[record.id]?.state == .alerting
            if let index = wanted.firstIndex(where: {
                abs($0.date.timeIntervalSince(record.date)) < 1 && $0.plan.isTest == record.plan.isTest
            }) {
                wanted.remove(at: index)   // passt schon, bleibt
            } else if record.date > now.addingTimeInterval(2), !isAlerting {
                // Wird nicht mehr gebraucht (z. B. neue Weckzeit). Fällige oder klingelnde Wecker
                // fassen wir nie an – die beendet nur QR-Code oder Notfallcode.
                try? manager.cancel(id: record.id)
                state.scheduled.removeAll { $0.id == record.id }
            } else if record.date < now.addingTimeInterval(-2 * 3600), !isAlerting {
                // Liegt Stunden zurück und hat nie geklingelt: aufräumen.
                try? manager.cancel(id: record.id)
                state.scheduled.removeAll { $0.id == record.id }
            }
        }

        for item in wanted {
            let id = UUID()
            let configuration = AlarmFactory.configuration(for: id, at: item.date, isTest: item.plan.isTest)
            do {
                _ = try await manager.schedule(id: id, configuration: configuration)
                state.scheduled.append(ScheduledAlarm(id: id, date: item.date, plan: item.plan))
            } catch {
                addLog("Wecker für \(Format.time(item.date)) konnte nicht gestellt werden: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Hilfsfunktionen

    /// Sind die gespeicherten Daten lesbar? Nach einem Neustart des iPhones geht das erst nach dem
    /// ersten Entsperren. Startet iOS die App vorher im Hintergrund (z. B. durch einen Wecker-Knopf),
    /// sähe sie nur leere Daten und würde damit die echten Wecker durcheinanderbringen.
    private func storageReady() -> Bool {
        if setupDone { return true }
        if UserDefaults.standard.bool(forKey: Self.setupKey) {
            // Die Daten sind inzwischen lesbar: frisch laden.
            settings = WeckerSettings.load()
            state = EngineState.load()
            setupDone = true
            return true
        }
        // Noch nicht eingerichtet: nur arbeiten, solange die App sichtbar ist.
        return UIApplication.shared.applicationState != .background
    }

    private func currentAlarms() -> [Alarm] {
        (try? manager.alarms) ?? []
    }

    private func fireDate(of alarm: Alarm) -> Date? {
        if case .fixed(let date)? = alarm.schedule {
            return date
        }
        return nil
    }

    /// Zu welcher noch nicht beendeten Kette gehört dieser Wecker?
    private func activePlan(forAlarm id: UUID?, now: Date) -> ChainPlan? {
        var candidate: ChainPlan?
        if let id, let record = state.scheduled.first(where: { $0.id == id }) {
            candidate = record.plan
            // Die gespeicherte Kette ist aktueller (kennt z. B. den letzten Stopp).
            if record.plan.isTest, let test = state.test, test.start == record.plan.start {
                candidate = test
            }
            if !record.plan.isTest, let current = state.current,
               current.morning == record.plan.morning, current.start == record.plan.start {
                candidate = current
            }
        } else if let test = state.test, test.isRunning(at: now) {
            candidate = test
        } else if let current = state.current, current.isRunning(at: now) {
            candidate = current
        }

        guard let plan = candidate, now < plan.end else { return nil }
        if plan.isTest {
            return state.test?.start == plan.start ? plan : nil
        }
        return isDismissed(plan.morning) ? nil : plan
    }

    private func isFinished(_ plan: ChainPlan) -> Bool {
        if plan.isTest {
            return state.test?.start != plan.start
        }
        return isDismissed(plan.morning)
    }

    /// Erster Morgen, den eine Pause betreffen würde: heute, solange der heutige Wecker
    /// noch nicht losgegangen ist – sonst morgen.
    private func firstPausableMorning(now: Date) -> Date {
        let planner = self.planner
        let today = planner.calendar.startOfDay(for: now)
        let tomorrow = planner.addingDays(1, to: today)
        if isDismissed(today) {
            return tomorrow
        }
        if let current = state.current, current.morning == today, current.isRunning(at: now) {
            return tomorrow
        }
        let usage = (state.lastUsageMorning == today) ? state.lastUsage : nil
        return now < planner.wakeTime(on: today, lastUsage: usage) ? today : tomorrow
    }

    private func pauseText(from: Date, through: Date) -> String {
        if planner.calendar.isDate(from, inSameDayAs: through) {
            return "kein Wecker am \(Format.day(from))"
        }
        return "kein Wecker von \(Format.day(from)) bis \(Format.day(through))"
    }

    private func reason(for plan: ChainPlan) -> String {
        guard state.lastUsageMorning == plan.morning, let usage = state.lastUsage else {
            return "Keine Handynutzung erfasst → späteste Weckzeit"
        }
        let target = usage.addingTimeInterval(TimeInterval(settings.sleepMinutes * 60))
        let base = "Handy zuletzt \(Format.time(usage)) + \(Format.duration(minutes: settings.sleepMinutes))"
        if target < planner.earliest(on: plan.morning) {
            return base + " → früheste Weckzeit"
        }
        if target > planner.latest(on: plan.morning) {
            return base + " → späteste Weckzeit"
        }
        return base
    }

    private func updateSettings(_ change: (inout WeckerSettings) -> Void) {
        var updated = settings
        change(&updated)
        guard updated != settings else { return }
        settings = updated
        updated.save()
        Task { await refresh() }
    }

    private func addLog(_ text: String, tag: String? = nil) {
        let entry = LogEntry(id: UUID(), date: Date(), text: text, tag: tag)
        if let tag, let last = state.log.last, last.tag == tag {
            state.log[state.log.count - 1] = entry
        } else {
            state.log.append(entry)
        }
    }

    private func save() {
        guard storageReady() else { return }
        state.save()
    }
}
