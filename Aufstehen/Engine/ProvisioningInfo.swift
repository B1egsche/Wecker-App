import Foundation

/// Liest aus, wann die Signatur der App abläuft. Bei einer kostenlosen Apple-ID sind das
/// 7 Tage nach dem Aufspielen mit Sideloadly. Danach startet die App nicht mehr.
enum ProvisioningInfo {
    static func expirationDate() -> Date? {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), options: [], in: start.lowerBound..<data.endIndex)
        else {
            return nil
        }
        let plistData = data.subdata(in: start.lowerBound..<end.upperBound)
        guard let object = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil),
              let plist = object as? [String: Any]
        else {
            return nil
        }
        return plist["ExpirationDate"] as? Date
    }
}
