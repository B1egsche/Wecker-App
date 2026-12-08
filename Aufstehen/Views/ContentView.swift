import SwiftUI
import Combine
import AlarmKit

/// Hauptbildschirm: nächster Wecker, Einstellungen, Codes, Test und Status.
struct ContentView: View {
    @EnvironmentObject private var engine: WeckerEngine
    @Environment(\.scenePhase) private var scenePhase
    @State private var now = Date()
    @State private var sheet: ActiveSheet?
    @State private var confirmNewCode = false
    @State private var pauseDays = 1
    @State private var sleepPickerOpen = false

    private let ticker = Timer.publish(every: 10, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            List {
                if engine.isRinging || engine.isChainActive(now: now) {
                    ringingSection
                }
                nextAlarmSection
                timesSection
                weekdaySection
                pauseSection
                codesSection
                testSection
                statusSection
            }
            .navigationTitle("Aufstehen")
        }
        .fullScreenCover(isPresented: $engine.showScanner) {
            ScannerView()
                .environmentObject(engine)
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .setup:
                SetupView()
                    .environmentObject(engine)
            case .emergency:
                EmergencyCodeView()
                    .environmentObject(engine)
            case .newCode(let code):
                NewCodeView(code: code)
            }
        }
        .confirmationDialog("Neuen Notfallcode erzeugen?", isPresented: $confirmNewCode, titleVisibility: .visible) {
            Button("Neuen Code erzeugen", role: .destructive) {
                sheet = .newCode(Secrets.newEmergencyCode())
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Der alte Notfallcode funktioniert danach nicht mehr.")
        }
        .onReceive(ticker) { date in
            now = date
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            now = Date()
            engine.startObserving()
            Task { await engine.appBecameActive() }
            if !engine.setupDone && sheet == nil {
                sheet = .setup
            }
        }
    }

    // MARK: - Abschnitte

    private var ringingSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Label("Wecker läuft", systemImage: "alarm.waves.left.and.right.fill")
                    .font(.title2.bold())
                    .foregroundStyle(.orange)
                Text("Geh ins Bad und scanne den QR-Code. Nach jedem Stopp klingelt es eine Minute später erneut.")
                    .font(.subheadline)
            }
            .padding(.vertical, 4)
            Button {
                engine.showScanner = true
            } label: {
                Label("QR-Code scannen", systemImage: "qrcode.viewfinder")
                    .font(.headline)
            }
            Button {
                sheet = .emergency
            } label: {
                Label("Notfallcode eingeben", systemImage: "number")
            }
        }
    }

    private var nextAlarmSection: some View {
        Section {
            if engine.authorization != .authorized {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Wecker sind nicht erlaubt", systemImage: "exclamationmark.triangle.fill")
                        .font(.headline)
                        .foregroundStyle(.red)
                    Text("Ohne diese Erlaubnis klingelt nichts.")
                        .font(.subheadline)
                    Button("Jetzt erlauben") {
                        Task { await engine.requestAlarmAuthorization() }
                    }
                }
                .padding(.vertical, 4)
            }
            if let info = engine.nextAlarmInfo() {
                VStack(alignment: .leading, spacing: 4) {
                    Text(info.title)
                        .font(.title3.bold())
                    Text(info.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
            } else {
                Text("Kein Wecker geplant")
                    .font(.headline)
            }
            if let pause = engine.pauseDescription {
                Label(pause, systemImage: "pause.circle")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Nächster Wecker")
        }
    }

    private var timesSection: some View {
        Section {
            DisclosureGroup(isExpanded: $sleepPickerOpen) {
                DurationPicker(minutes: sleepBinding, maxMinutes: Rules.maxSleepMinutes)
            } label: {
                LabeledContent("Schlafdauer", value: Format.duration(minutes: engine.settings.sleepMinutes))
            }
            if engine.settings.sleepMinutes != Rules.defaultSleepMinutes {
                Button("Auf Standard (8 h) zurücksetzen") {
                    engine.setSleepMinutes(Rules.defaultSleepMinutes)
                }
            }
            DatePicker("Früheste Weckzeit", selection: earliestBinding, displayedComponents: .hourAndMinute)
            DatePicker("Späteste Weckzeit", selection: latestBinding, displayedComponents: .hourAndMinute)
        } header: {
            Text("Zeiten")
        } footer: {
            Text("Weckzeit = letzte Handynutzung zwischen 21 und 3 Uhr + Schlafdauer, aber nie vor der frühesten und nie nach der spätesten Weckzeit. Ohne erfasste Nutzung klingelt es zur spätesten Weckzeit.")
        }
    }

    private var weekdaySection: some View {
        Section {
            ForEach(Format.weekdayOrder, id: \.self) { weekday in
                Toggle(Format.weekdayName(weekday), isOn: Binding(
                    get: { engine.settings.weekdays.contains(weekday) },
                    set: { engine.setWeekday(weekday, active: $0) }
                ))
            }
        } header: {
            Text("Wochentage")
        } footer: {
            Text("Gemeint ist der Tag, an dem du aufwachst.")
        }
    }

    private var pauseSection: some View {
        Section {
            if let pause = engine.pauseDescription {
                Text(pause)
                Button("Pause beenden", role: .destructive) {
                    engine.endPause()
                }
            } else {
                Stepper(value: $pauseDays, in: 1...30) {
                    LabeledContent("Pausieren für", value: pauseDays == 1 ? "1 Tag" : "\(pauseDays) Tage")
                }
                Text(engine.pausePreview(days: pauseDays, now: now))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button("Pause starten") {
                    engine.pause(days: pauseDays)
                }
            }
        } header: {
            Text("Pause")
        } footer: {
            Text("Ein Wecker, der schon läuft, lässt sich nicht pausieren – nur per QR-Code oder Notfallcode beenden.")
        }
    }

    private var codesSection: some View {
        Section {
            NavigationLink {
                QRCodeView()
            } label: {
                Label("QR-Code anzeigen und drucken", systemImage: "qrcode")
            }
            Button {
                engine.showScanner = true
            } label: {
                Label("QR-Code scannen", systemImage: "qrcode.viewfinder")
            }
            Button {
                sheet = .emergency
            } label: {
                Label("Notfallcode eingeben", systemImage: "number")
            }
            Button {
                confirmNewCode = true
            } label: {
                Label("Neuen Notfallcode erzeugen", systemImage: "arrow.triangle.2.circlepath")
            }
        } header: {
            Text("QR-Code und Notfallcode")
        } footer: {
            Text("Ausschalten geht nur damit. Klingelt gerade nichts, schaltest du damit jederzeit den nächsten geplanten Wecker ab – nach einer Rückfrage.")
        }
    }

    private var testSection: some View {
        Section {
            Button {
                engine.startTest()
            } label: {
                Label("Testwecker starten", systemImage: "alarm")
            }
            if let test = engine.state.test, test.end > now {
                Text("Test läuft: klingelt ab \(Format.time(test.start)) Uhr, endet spätestens \(Format.time(test.end)) Uhr.")
                    .font(.footnote)
            }
        } header: {
            Text("Test")
        } footer: {
            Text("Klingelt nach 1 Minute. Sperr das iPhone und warte. Drückst du Stopp, klingelt es 1 Minute später erneut – bis du den QR-Code scannst (höchstens 5 Minuten lang).")
        }
    }

    private var statusSection: some View {
        Section {
            LabeledContent("Wecker-Erlaubnis", value: Format.authorization(engine.authorization))
            LabeledContent("Automation zuletzt", value: engine.state.lastAutomationRun.map { Format.dayTime($0) } ?? "noch nie")
            LabeledContent("Letzte erfasste Nutzung", value: engine.state.lastUsage.map { Format.dayTime($0) } ?? "–")
            if let expiry = engine.signingExpiry {
                LabeledContent("App läuft ab", value: Format.dayTime(expiry))
                    .foregroundStyle(expiry.timeIntervalSince(now) < 2 * 86_400 ? Color.red : Color.primary)
            }
            LabeledContent("Angemeldete Wecker", value: "\(engine.state.scheduled.count)")
            NavigationLink("Verlauf") {
                LogView()
            }
        } header: {
            Text("Status")
        } footer: {
            Text("„Automation zuletzt“ zeigt, wann die Kurzbefehle-Automation die App zuletzt aufgerufen hat. „Letzte erfasste Nutzung“ zählt nur zwischen 21 und 3 Uhr.")
        }
    }

    // MARK: - Bindungen

    private var sleepBinding: Binding<Int> {
        Binding(
            get: { engine.settings.sleepMinutes },
            set: { engine.setSleepMinutes($0) }
        )
    }

    private var earliestBinding: Binding<Date> {
        Binding(
            get: { Format.date(minutesAfterMidnight: engine.settings.earliestMinutes) },
            set: { engine.setEarliest(Format.minutesAfterMidnight($0)) }
        )
    }

    private var latestBinding: Binding<Date> {
        Binding(
            get: { Format.date(minutesAfterMidnight: engine.settings.latestMinutes) },
            set: { engine.setLatest(Format.minutesAfterMidnight($0)) }
        )
    }
}

/// Welches Blatt gerade offen ist (immer nur eins gleichzeitig).
enum ActiveSheet: Identifiable {
    case setup
    case emergency
    case newCode(String)

    var id: String {
        switch self {
        case .setup:
            return "setup"
        case .emergency:
            return "emergency"
        case .newCode(let code):
            return "code-\(code)"
        }
    }
}
