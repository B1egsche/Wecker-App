import Foundation
import AlarmKit

/// Deutsche Texte für Uhrzeiten, Tage und Dauern.
enum Format {
    private static let locale = Locale(identifier: "de_DE")
    private static var formatters: [String: DateFormatter] = [:]

    private static func formatter(_ pattern: String) -> DateFormatter {
        if let existing = formatters[pattern] {
            return existing
        }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateFormat = pattern
        formatters[pattern] = formatter
        return formatter
    }

    /// 07:30
    static func time(_ date: Date) -> String {
        formatter("HH:mm").string(from: date)
    }

    /// Mittwoch, 09.12.
    static func day(_ date: Date) -> String {
        formatter("EEEE, dd.MM.").string(from: date)
    }

    /// Mi. 09.12., 07:30
    static func dayTime(_ date: Date) -> String {
        formatter("EE dd.MM., HH:mm").string(from: date)
    }

    /// 8 h 00 min
    static func duration(minutes: Int) -> String {
        let hours = minutes / 60
        let rest = minutes % 60
        return rest < 10 ? "\(hours) h 0\(rest) min" : "\(hours) h \(rest) min"
    }

    /// 1234 5678
    static func groupedCode(_ code: String) -> String {
        guard code.count == 8 else { return code }
        return String(code.prefix(4)) + " " + String(code.suffix(4))
    }

    /// Montag zuerst (Calendar: 1 = Sonntag … 7 = Samstag)
    static let weekdayOrder = [2, 3, 4, 5, 6, 7, 1]

    static func weekdayName(_ weekday: Int) -> String {
        let names = ["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"]
        return names[(max(weekday, 1) - 1) % 7]
    }

    static func date(minutesAfterMidnight minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
    }

    static func minutesAfterMidnight(_ date: Date) -> Int {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? 0) * 60 + (components.minute ?? 0)
    }

    static func authorization(_ state: AlarmManager.AuthorizationState) -> String {
        if state == .authorized { return "erlaubt" }
        if state == .denied { return "abgelehnt" }
        return "noch nicht gefragt"
    }
}
