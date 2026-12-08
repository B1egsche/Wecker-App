import Foundation
import SwiftUI
import AlarmKit

/// Zusatzdaten für den Wecker – wir brauchen keine, AlarmKit verlangt aber einen Typ dafür.
struct WeckerMetadata: AlarmMetadata {}

/// Baut die Beschreibung eines einzelnen Weckers für AlarmKit.
enum AlarmFactory {
    static func configuration(for id: UUID, at date: Date, isTest: Bool) -> AlarmManager.AlarmConfiguration<WeckerMetadata> {
        let title: LocalizedStringResource
        if isTest {
            title = "Testwecker – QR-Code scannen"
        } else {
            title = "Aufstehen! QR-Code im Bad scannen"
        }

        // Zweiter Knopf: öffnet die App direkt mit dem QR-Scanner.
        let scanButton = AlarmButton(text: "QR scannen", textColor: .white, systemImageName: "qrcode.viewfinder")

        // Den Stopp-Knopf stellt das System selbst bereit (ab iOS 26.1 nicht mehr anpassbar).
        let alert: AlarmPresentation.Alert
        if #available(iOS 26.1, *) {
            alert = AlarmPresentation.Alert(
                title: title,
                secondaryButton: scanButton,
                secondaryButtonBehavior: .custom
            )
        } else {
            alert = AlarmPresentation.Alert(
                title: title,
                stopButton: AlarmButton(text: "Stopp", textColor: .white, systemImageName: "stop.circle"),
                secondaryButton: scanButton,
                secondaryButtonBehavior: .custom
            )
        }

        let attributes = AlarmAttributes<WeckerMetadata>(
            presentation: AlarmPresentation(alert: alert, countdown: nil, paused: nil),
            metadata: WeckerMetadata(),
            tintColor: Color.orange
        )

        // Ohne Angabe nimmt AlarmKit den Standard-Weckton.
        return AlarmManager.AlarmConfiguration<WeckerMetadata>(
            countdownDuration: nil,
            schedule: Alarm.Schedule.fixed(date),
            attributes: attributes,
            stopIntent: AlarmStoppedIntent(alarmID: id.uuidString),
            secondaryIntent: ScanFromAlarmIntent(alarmID: id.uuidString)
        )
    }
}
