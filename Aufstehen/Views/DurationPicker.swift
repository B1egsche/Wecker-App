import SwiftUI
import UIKit

/// Drehrad für eine Dauer in Stunden und Minuten – wie beim Timer der Uhr-App.
/// Minutengenau, höchstens `maxMinutes`.
struct DurationPicker: UIViewRepresentable {
    @Binding var minutes: Int
    let maxMinutes: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = .countDownTimer
        picker.preferredDatePickerStyle = .wheels
        picker.minuteInterval = 1
        picker.locale = Locale(identifier: "de_DE")
        picker.addTarget(context.coordinator, action: #selector(Coordinator.valueChanged(_:)), for: .valueChanged)

        // Bekannter iOS-Fehler: Setzt man den Wert sofort, meldet das Rad die erste Drehung nicht.
        // Deshalb den Startwert erst einen Moment später setzen.
        let coordinator = context.coordinator
        let start = Self.seconds(minutes)
        Task { @MainActor in
            picker.countDownDuration = start
            coordinator.isReady = true
        }
        return picker
    }

    func updateUIView(_ picker: UIDatePicker, context: Context) {
        context.coordinator.parent = self
        guard context.coordinator.isReady else { return }
        let wanted = Self.seconds(minutes)
        if abs(picker.countDownDuration - wanted) >= 30 {
            picker.countDownDuration = wanted
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIDatePicker, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? 320, height: 216)
    }

    /// Das Rad kennt keine 0 Minuten – mindestens 1 Minute.
    private static func seconds(_ minutes: Int) -> TimeInterval {
        TimeInterval(max(minutes, 1) * 60)
    }

    @MainActor
    final class Coordinator: NSObject {
        var parent: DurationPicker
        var isReady = false

        init(parent: DurationPicker) {
            self.parent = parent
        }

        @objc func valueChanged(_ picker: UIDatePicker) {
            let chosen = Int((picker.countDownDuration / 60).rounded())
            let allowed = min(chosen, parent.maxMinutes)
            if allowed != chosen {
                // Über dem Höchstwert: Rad zurückdrehen.
                picker.countDownDuration = TimeInterval(allowed * 60)
            }
            parent.minutes = allowed
        }
    }
}
