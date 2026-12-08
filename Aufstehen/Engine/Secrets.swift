import Foundation
import CryptoKit

/// QR-Code-Inhalt und Notfallcode.
enum Secrets {
    private static let qrKey = "qrToken"
    private static let emergencyKey = "emergencyCodeHash"
    private static let qrPrefix = "AUFSTEHEN-WECKER:"

    /// Inhalt des QR-Codes. Wird beim ersten Aufruf zufällig erzeugt.
    static var qrPayload: String {
        let defaults = UserDefaults.standard
        if let token = defaults.string(forKey: qrKey) {
            return qrPrefix + token
        }
        let token = randomToken()
        defaults.set(token, forKey: qrKey)
        return qrPrefix + token
    }

    /// Neuer QR-Code – der alte Ausdruck gilt danach nicht mehr.
    static func renewQRCode() {
        UserDefaults.standard.set(randomToken(), forKey: qrKey)
    }

    static func isValidQR(_ scanned: String) -> Bool {
        scanned.trimmingCharacters(in: .whitespacesAndNewlines) == qrPayload
    }

    static var hasEmergencyCode: Bool {
        UserDefaults.standard.string(forKey: emergencyKey) != nil
    }

    /// Erzeugt einen neuen 8-stelligen Notfallcode. Gespeichert wird nur eine Prüfsumme,
    /// der Code selbst lässt sich danach nicht mehr anzeigen.
    static func newEmergencyCode() -> String {
        let code = String(format: "%08d", Int.random(in: 0..<100_000_000))
        UserDefaults.standard.set(digest(code), forKey: emergencyKey)
        return code
    }

    static func isValidEmergencyCode(_ input: String) -> Bool {
        guard let stored = UserDefaults.standard.string(forKey: emergencyKey) else { return false }
        return digest(digitsOnly(input)) == stored
    }

    static func digitsOnly(_ input: String) -> String {
        String(input.filter { $0.isASCII && $0.isNumber })
    }

    private static func randomToken() -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        var token = ""
        for _ in 0..<24 {
            token.append(alphabet.randomElement() ?? "A")
        }
        return token
    }

    private static func digest(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
