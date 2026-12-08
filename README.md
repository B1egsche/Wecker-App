# Aufstehen

Private iPhone-Wecker-App (iOS 26+, AlarmKit).

- Stellt den Wecker automatisch auf **letzte Handynutzung zwischen 21 und 3 Uhr + 8 Stunden**. Er klingelt nie vor der frühesten und nie nach der spätesten Weckzeit. Ohne erfasste Nutzung klingelt es zur spätesten Weckzeit.
- **Weckerkette:** Jeder Stopp lässt den Wecker eine Minute später erneut klingeln, 30 Minuten lang.
- **Ausschalten nur per QR-Code** (im Bad aufgehängt) oder per Notfallcode.
- Pause für X Tage, Auswahl der Wochentage, Testwecker und Verlauf.

Gebaut wird unsigniert über GitHub Actions (XcodeGen + Xcode auf `macos-26`). Installiert wird per Sideloadly mit kostenloser Apple-ID.

Schritt-für-Schritt-Anleitung: [Anleitung.md](Anleitung.md)
