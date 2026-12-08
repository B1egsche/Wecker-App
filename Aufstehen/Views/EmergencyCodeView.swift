import SwiftUI

/// Notfallcode eingeben, um den Wecker ohne QR-Code zu beenden.
struct EmergencyCodeView: View {
    @EnvironmentObject private var engine: WeckerEngine
    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @State private var message: String?
    @State private var done = false
    @State private var pendingStart: Date?
    @State private var confirmShown = false
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("8-stelliger Code", text: $input)
                        .keyboardType(.numberPad)
                        .font(.system(.title2, design: .monospaced))
                        .focused($focused)
                } footer: {
                    Text(message ?? "Beendet den klingelnden Wecker. Klingelt gerade keiner, schaltet der Code nach einer Rückfrage den nächsten geplanten Wecker ab.")
                }
                Section {
                    Button("Wecker beenden") {
                        submit()
                    }
                    .disabled(done || Secrets.digitsOnly(input).count != 8)
                }
            }
            .navigationTitle("Notfallcode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                focused = true
            }
            .alert("Wecker abstellen?", isPresented: $confirmShown, presenting: pendingStart) { _ in
                Button("Abstellen", role: .destructive) {
                    finish(upcomingConfirmed: true)
                }
                Button("Abbrechen", role: .cancel) {
                    done = false
                    message = "Nichts abgestellt."
                }
            } message: { start in
                Text(DismissResult.confirmationText(start))
            }
        }
    }

    private func submit() {
        // Doppeltippen darf nicht gleich noch den Wecker danach abschalten.
        guard !done else { return }
        guard Secrets.isValidEmergencyCode(input) else {
            message = "Falscher Code."
            return
        }
        done = true
        finish(upcomingConfirmed: false)
    }

    /// Wecker beenden. Klingelt nichts, kommt erst die Rückfrage (siehe `.alert` oben).
    private func finish(upcomingConfirmed: Bool) {
        Task {
            let result = await engine.dismiss(method: "Notfallcode", upcomingConfirmed: upcomingConfirmed)
            if case .needsConfirmation(let start) = result {
                pendingStart = start
                confirmShown = true
                return
            }
            message = result.message
            if result.endedSomething {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                dismiss()
            } else {
                done = false
            }
        }
    }
}

/// Zeigt einen neu erzeugten Notfallcode genau einmal an.
struct NewCodeView: View {
    let code: String
    @Environment(\.dismiss) private var dismiss
    @State private var noted = false

    var body: some View {
        VStack(spacing: 24) {
            Text("Dein neuer Notfallcode")
                .font(.title2.bold())
            Text(Format.groupedCode(code))
                .font(.system(size: 44, weight: .bold, design: .monospaced))
            Text("Schreib ihn auf und leg den Zettel weit weg vom Bett. Er wird nur dieses eine Mal angezeigt.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Toggle("Ich habe ihn aufgeschrieben", isOn: $noted)
            Button("Fertig") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .disabled(!noted)
        }
        .padding(32)
        .interactiveDismissDisabled(!noted)
    }
}
