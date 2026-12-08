# Anleitung: Wecker-App „Aufstehen“

Stand: 08-12-2026 · Version 1

Diese Anleitung führt dich Schritt für Schritt vom Code auf deinem PC bis zum fertigen Wecker auf dem iPhone. Du brauchst keinen Mac und kein Vorwissen. Plan beim ersten Mal etwa eine Stunde ein.

## Was die App macht

- **Weckzeit automatisch:** Eine Kurzbefehle-Automation meldet der App jedes Schließen und Öffnen deiner Abend-Apps. Zwischen 21 und 3 Uhr gilt das als „noch wach“. Der Wecker klingelt dann 8 Stunden nach deiner letzten Handynutzung.
  - Er klingelt aber nie vor der frühesten Weckzeit (Standard 7:00) und nie nach der spätesten (Standard 9:00).
  - Erfasst die App abends keine Nutzung, klingelt es zur spätesten Weckzeit.
- **Weckerkette:** Drückst du Stopp, klingelt es eine Minute später wieder, 30 Minuten lang ab dem ersten Wecker.
- **Ausschalten nur im Bad:** Den Wecker beendest du nur, indem du den QR-Code scannst. Für Notfälle gibt es einen 8-stelligen Notfallcode.
- **Pause und Wochentage:** Du kannst den Wecker für X Tage pausieren und festlegen, an welchen Wochentagen er klingelt.

---

## Teil A: Einmalig auf dem PC einrichten

- [ ] **GitHub Desktop** von [desktop.github.com](https://desktop.github.com) installieren und mit deinem GitHub-Konto anmelden.
- [ ] **iTunes und iCloud für Windows** installieren.
  - Nimm die Versionen direkt von Apple, **nicht** die aus dem Microsoft Store. Die passenden Links stehen auf [sideloadly.io](https://sideloadly.io) beim Download.
  - Sind die Store-Versionen schon installiert, deinstalliere sie vorher.
- [ ] **Sideloadly** von [sideloadly.io](https://sideloadly.io) installieren.

## Teil B: Code zu GitHub hochladen

1. GitHub Desktop öffnen → **File → Add local repository…**
2. Den Ordner `Projekte\Wecker-App` in deinem Jarvis-Ordner auswählen.
3. GitHub Desktop meldet, dass das noch kein Repository ist. Klick auf **„create a repository“** und dann auf **„Create repository“**. Den Namen „Wecker-App“ kannst du lassen.
4. Oben auf **„Publish repository“** klicken.
5. Den Haken bei **„Keep this code private“ entfernen** und auf **„Publish repository“** klicken.
   - Warum öffentlich: Nur dann stellt GitHub den Mac zum Bauen ohne Minutenlimit kostenlos bereit.
   - Im Code steht nichts Persönliches. QR-Code und Notfallcode entstehen erst auf deinem iPhone.

## Teil C: Fertige App-Datei (IPA) herunterladen

1. Auf [github.com](https://github.com) dein Repository „Wecker-App“ öffnen und den Reiter **„Actions“** anklicken.
2. Dort läuft automatisch **„IPA bauen“**:
   - gelber Punkt: läuft noch (ca. 5–15 Minuten)
   - grüner Haken: fertig
   - rotes X: Fehler (siehe Teil J)
3. Auf den fertigen Lauf klicken. Unten bei **„Artifacts“** auf **„Aufstehen-ipa“** klicken.
4. Die ZIP-Datei mit Rechtsklick **„Alle extrahieren…“** entpacken. Darin liegt `Aufstehen.ipa`.

## Teil D: App aufs iPhone spielen (Sideloadly)

1. iPhone per USB-C-Kabel an den PC anschließen und entsperren. Bei „Diesem Computer vertrauen?“ auf „Vertrauen“ tippen und deinen Code eingeben.
2. Sideloadly öffnen und `Aufstehen.ipa` in das Fenster ziehen.
3. Bei **Apple ID** deine Apple-ID eintragen und auf **Start** klicken. Passwort und Bestätigungscode tippst du selbst ein.
   - Willst du deine Haupt-Apple-ID nicht in ein fremdes Programm eingeben, leg dafür eine zweite, kostenlose Apple-ID an.
4. Warten, bis Sideloadly „Done“ meldet.
5. Auf dem iPhone: **Einstellungen → Allgemein → VPN und Geräteverwaltung**. Unter „Entwickler-App“ deine Apple-ID antippen und **„Vertrauen“** wählen.
6. Nur beim ersten Mal den Entwicklermodus einschalten:
   - **Einstellungen → Datenschutz & Sicherheit → Entwicklermodus** einschalten.
   - Das iPhone startet neu. Danach „Einschalten“ bestätigen.
   - Der Punkt erscheint erst, nachdem Sideloadly eine App installiert hat.

## Teil E: App einrichten

Beim ersten Öffnen führt dich die App durch vier Schritte:

- [ ] **Wecker erlauben**
- [ ] **Mitteilungen erlauben.** Die App erinnert dich dann rechtzeitig vor Ablauf der 7 Tage.
- [ ] **Notfallcode erzeugen und aufschreiben.**
  - Leg den Zettel weit weg vom Bett, z. B. in die Küche.
  - Der Code wird nur dieses eine Mal angezeigt.
- [ ] **QR-Code drucken und ins Bad hängen.** Über „Drucken, sichern oder teilen“ kannst du ihn direkt drucken oder an den PC schicken.

Danach die Zeiten prüfen: Schlafdauer 8 h, früheste Weckzeit 7:00, späteste Weckzeit 9:00. Außerdem die Wochentage.

## Teil F: Kurzbefehle-Automation einrichten

Diese Automation meldet der App, wann du dein Handy zuletzt benutzt hast.

1. App **Kurzbefehle** öffnen → unten **„Automation“** → **„+“** bzw. „Neue Automation“.
2. **„App“** wählen.
3. Bei „App“ auf **„Auswählen“** tippen und alle Apps markieren, die du abends im Bett nutzt, z. B. Instagram, TikTok, YouTube, WhatsApp, Safari, Netflix. Dann „Fertig“.
4. **„Ist geschlossen“ und „Ist geöffnet“** beide anhaken.
5. **„Sofort ausführen“** wählen. „Bei Ausführung benachrichtigen“ ausschalten. Dann „Weiter“.
6. **„Neue leere Automation“** → „Aktion hinzufügen“ → nach **„Aufstehen“** suchen → **„Handynutzung erfassen“** auswählen → „Fertig“.

**Kurz prüfen:** Öffne und schließe eine der gewählten Apps. In „Aufstehen“ muss unter **Status → „Automation zuletzt“** jetzt die aktuelle Uhrzeit stehen.

## Teil G: Testen (wichtig, bevor du dich darauf verlässt)

**Test 1: Weckerkette (jederzeit, dauert 5 Minuten)**

- [ ] In der App auf „Testwecker starten“ tippen und das iPhone sperren.
- [ ] Nach 1 Minute klingelt es. Drück Stopp. Klingelt es 1 Minute später wieder?
- [ ] Beim zweiten Klingeln auf **„QR scannen“** tippen. Öffnet sich die App mit dem Scanner?
- [ ] QR-Code scannen. Erscheint „Wecker aus“?
- [ ] Noch einen Testwecker starten und **nicht anfassen**. Klingelt er durchgehend weiter? Danach per QR-Code beenden.
- [ ] Zum Schluss den QR-Code scannen, während kein Wecker läuft. Die App muss nachfragen und den nächsten Wecker nennen. Tipp auf **„Abbrechen“**.

**Test 2: Zählt Sperren als „App geschlossen“? (zwischen 21 und 3 Uhr)**

- [ ] Instagram öffnen, eine Minute warten und das iPhone direkt aus Instagram heraus mit der Seitentaste sperren. Die Uhrzeit merken.
- [ ] Entsperren, „Aufstehen“ öffnen und unter Status bei **„Letzte erfasste Nutzung“** nachsehen:
  - **Uhrzeit des Sperrens:** Sperren zählt als Schließen. Ideal.
  - **Uhrzeit des Öffnens:** Sperren zählt nicht. Die App erfasst dann den Beginn deiner letzten App-Nutzung. Dafür ist „Ist geöffnet“ mit angehakt. Der Wecker kann dadurch etwas früher klingeln.

**Test 3: Die ersten echten Nächte**

- [ ] Stell dir die ersten 2–3 Nächte zusätzlich einen normalen iPhone-Wecker, etwas nach der spätesten Weckzeit, als Sicherheit.
- [ ] Schau morgens unter Status → **Verlauf** nach, was passiert ist.

## Teil H: Alle 7 Tage neu aufspielen

Mit einer kostenlosen Apple-ID läuft die App nach 7 Tagen ab und startet dann nicht mehr. Damit fallen auch die Automation und das Weiterklingeln nach Stopp weg.

- Das Ablaufdatum steht in der App unter **Status → „App läuft ab“**. 24 und 12 Stunden vorher kommt eine Erinnerung.
- **So geht's:** iPhone anschließen → Sideloadly → dieselbe `Aufstehen.ipa` → Start. Einstellungen, QR-Code und Notfallcode bleiben erhalten.
- Danach die App einmal öffnen.
- Sideloadly hat auch eine automatische Auffrischung. Dafür muss der PC an und im selben WLAN sein. Ob das zuverlässig läuft, musst du ausprobieren. Verlass dich am Anfang lieber auf die Erinnerung.

## Teil I: Wenn Jarvis den Code ändert

1. GitHub Desktop öffnen. Links stehen die geänderten Dateien.
2. Unten links eine kurze Beschreibung eintragen, z. B. „Update“, und auf **„Commit to main“** klicken.
3. Oben auf **„Push origin“** klicken.
4. GitHub baut automatisch eine neue IPA. Danach wie in Teil C und D installieren.

## Teil J: Wenn etwas nicht klappt

- **Rotes X bei „Actions“:** Den Lauf anklicken, den Schritt **„Fehler kurz anzeigen“** aufklappen und den Text an Jarvis schicken.
- **Fehler in Sideloadly:** Die Fehlermeldung kopieren oder abfotografieren und an Jarvis schicken.
- **„Wecker sind nicht erlaubt“:** Einstellungen → Apps → Aufstehen → Wecker erlauben.
- **„Automation zuletzt“ bleibt leer:** Prüfen, ob die Automation auf „Sofort ausführen“ steht und die richtigen Apps ausgewählt sind.

## Gut zu wissen

- **Jeder Stopp zählt:** Auch die Seitentaste und die Lautstärketasten stoppen den Wecker. Danach klingelt er eine Minute später wieder. 30 Minuten nach dem ersten Wecker ist Schluss.
- **Immer nur ein Wecker gleichzeitig:**
  - Laut Berichten anderer Entwickler macht ein neu auslösender AlarmKit-Wecker einen noch klingelnden stumm.
  - Mit 30 vorab geplanten Weckern wäre alles still geworden, sobald du die erste Minute verschläfst.
  - Deshalb stellt jeder Stopp erst den nächsten Wecker.
- **Nachts aufs Handy schauen** (z. B. um 2 Uhr) verschiebt den Wecker nach hinten, höchstens bis zur spätesten Weckzeit.
- **Ein laufender Wecker** lässt sich nicht pausieren und nicht über die Einstellungen abschalten, nur per QR-Code oder Notfallcode.
- **Vorher abstellen:** Klingelt gerade nichts, schaltet ein Scan des QR-Codes (oder der Notfallcode) jederzeit den nächsten geplanten Wecker ab. Vorher fragt die App nach und nennt Tag und Uhrzeit. Bestätigt lässt sich das nicht rückgängig machen.
- **App nicht ausblenden oder sperren:** Nutze bei „Aufstehen“ nicht die iOS-Funktion „App ausblenden“ oder „Face ID erforderlich“. Laut Apple schlagen Wecker solcher Apps lautlos fehl.
- **Nach einem Neustart des iPhones** einmal entsperren. Vorher kommt die App nicht an ihre gespeicherten Daten, und das Weiterklingeln nach Stopp funktioniert nicht.
- **Nach einem iOS-Update** die App einmal öffnen. Sie stellt dann alle Wecker neu. Hintergrund: Es gab einen iOS-Fehler, bei dem Wecker nach einem Update stumm blieben.
- **AlarmKit ist noch jung:** Es gibt vereinzelte Berichte über verspätete Wecker bei gesperrtem iPhone. Deshalb gibt es Test 3.
