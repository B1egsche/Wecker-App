import SwiftUI
import AlarmKit

/// Einrichtung beim ersten Start: Erlaubnisse, Notfallcode, QR-Code.
struct SetupView: View {
    @EnvironmentObject private var engine: WeckerEngine
    @Environment(\.dismiss) private var dismiss
    @State private var emergencyCode: String?
    @State private var codeNoted = false
    @State private var notificationsAsked = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Vier kurze Schritte, dann ist der Wecker startklar.")
                }

                Section {
                    if engine.authorization == .authorized {
                        Label("Erlaubt", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Button("Wecker erlauben") {
                            Task { await engine.requestAlarmAuthorization() }
                        }
                    }
                } header: {
                    Text("1. Wecker erlauben")
                } footer: {
                    Text("Ohne diese Erlaubnis kann die App keine Wecker stellen.")
                }

                Section {
                    if notificationsAsked {
                        Label("Erledigt", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Button("Mitteilungen erlauben") {
                            Task {
                                _ = await Reminders.requestPermission()
                                notificationsAsked = true
                                await engine.appBecameActive()
                            }
                        }
                    }
                } header: {
                    Text("2. Erinnerung ans Neu-Aufspielen")
                } footer: {
                    Text("Mit kostenloser Apple-ID läuft die App nach 7 Tagen ab. Sie erinnert dich 24 und 12 Stunden vorher.")
                }

                Section {
                    if let code = emergencyCode {
                        Text(Format.groupedCode(code))
                            .font(.system(size: 40, weight: .bold, design: .monospaced))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                        Toggle("Ich habe ihn aufgeschrieben", isOn: $codeNoted)
                    } else if Secrets.hasEmergencyCode {
                        Label("Schon vorhanden", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Button("Notfallcode erzeugen") {
                            emergencyCode = Secrets.newEmergencyCode()
                        }
                    }
                } header: {
                    Text("3. Notfallcode notieren")
                } footer: {
                    Text("Für den Notfall, z. B. wenn der QR-Code weg ist. Schreib ihn auf und leg den Zettel weit weg vom Bett. Er wird nur dieses eine Mal angezeigt.")
                }

                Section {
                    NavigationLink("QR-Code anzeigen und drucken") {
                        QRCodeView()
                    }
                } header: {
                    Text("4. QR-Code ins Bad hängen")
                } footer: {
                    Text("Nur mit diesem QR-Code (oder dem Notfallcode) geht der Wecker morgens aus.")
                }

                Section {
                    Button("Fertig") {
                        engine.markSetupDone()
                        dismiss()
                    }
                    .font(.headline)
                    .disabled(!canFinish)
                }
            }
            .navigationTitle("Einrichtung")
        }
        .interactiveDismissDisabled()
    }

    private var canFinish: Bool {
        if emergencyCode != nil {
            return codeNoted
        }
        return Secrets.hasEmergencyCode
    }
}
