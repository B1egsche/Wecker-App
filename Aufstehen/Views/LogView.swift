import SwiftUI

/// Verlauf: Was die App wann gemacht hat (neueste oben).
struct LogView: View {
    @EnvironmentObject private var engine: WeckerEngine

    var body: some View {
        List {
            if engine.state.log.isEmpty {
                Text("Noch keine Einträge.")
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(engine.state.log.reversed())) { entry in
                VStack(alignment: .leading, spacing: 2) {
                    Text(Format.dayTime(entry.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(entry.text)
                }
            }
        }
        .navigationTitle("Verlauf")
    }
}
