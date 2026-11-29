# Unser Plan

Ein Wochenkalender für iPhone (iOS 17+) und Mac (macOS 14+). Jede Person hat eine eigene Spalte. Die sieben Tageszeilen beginnen montags und folgen der lokalen Zeitzone. Das Datum steht einmal links und bleibt beim horizontalen Scrollen sichtbar. Auf dem iPhone horizontal zu weiteren Personen und vertikal zu weiteren Tagen wischen. Auf dem Mac mit dem Trackpad in beide Richtungen scrollen.

## Lokal starten

1. ZIP entpacken. Auf einem Mac mit Xcode 15 oder neuer **Familienwoche.xcodeproj** öffnen. Das technische Schema heißt **Familienwoche**, der Anzeigename auf beiden Geräten **Unser Plan**.
2. Als Ziel **My Mac** oder einen iPhone-Simulator wählen und ▶︎ drücken. Für ein eigenes iPhone unter *Signing & Capabilities* das eigene Team und eine eindeutige Bundle-ID einstellen, das Gerät als Ziel wählen und ausführen. Das Archiv enthält den Quellcode unter der MIT-Lizenz.
3. **Demo** zeigt sofort erfundene Termine. Die Demo hat separate, flüchtige Einstellungen. **Demo beenden** kehrt zur lokalen Ansicht zurück.
4. Für eigene Kalender **Kalenderzugriff erlauben** wählen. Unter **Spalten** eine Person aufklappen, umbenennen und einen oder mehrere Kalender auswählen. Konto und Kalendername helfen bei gleichen Namen. Zuordnungen sind je Gerät lokal. Die Pfeile wechseln die Woche, **Heute** springt zurück.
5. Fünf Personenspalten sind voreingestellt. **Person hinzufügen**, **Nach vorn**, **Nach hinten** und der Papierkorb verwalten beliebig viele Spalten ohne feste Obergrenze. **Gemeinsam anzeigen** ergänzt eine separat konfigurierbare Spalte. Zwei gleichzeitige Termine in einer Personenspalte erscheinen untereinander. Werden Kalender absichtlich mehreren Spalten zugeordnet, erscheinen ihre Termine in jeder dieser Spalten.

## Zugriff und Grenzen

Apple bietet zum Lesen von Kalenderereignissen keine reine Leseberechtigung. Die App fordert erst auf Tastendruck den systemweiten Kalender-Vollzugriff an. Die Auswahl pro Spalte ist ein Filter in der App. macOS verwendet App Sandbox und das Kalender-Entitlement. Bei Ablehnung bleibt die Demo nutzbar. Zugriff lässt sich in Datenschutz & Sicherheit → Kalender ändern. Bei einer Gerätesperre durch Verwaltung kann die zuständige Administration nötig sein. [Apples EventKit-Dokumentation](https://developer.apple.com/documentation/eventkit/accessing-the-event-store)

Die App fragt nur die ausgewählten Kalender für die dargestellte Woche ab. EventKit liefert die Vorkommen von Serien. Ganztägige und über Mitternacht laufende Ereignisse erscheinen an jedem betroffenen Tag, ihr Ende ist exklusiv. Die App übernimmt Kalender, die Apple lokal über EventKit anbietet, einschließlich synchronisierter iCloud-Kalender und verfügbarer abonnierter Kalender. Konten, Abos, Aktualisierungsintervalle und Änderungen an Terminen werden in Apple Kalender verwaltet. Bei neu eingerichteten Konten kann eine erneute Zuordnung nötig sein.

Termine bleiben im Arbeitsspeicher. Nur Spaltennamen, Reihenfolge, gemeinsame Spalte und Kalenderkennungen werden in den lokalen App-Einstellungen gespeichert. Es gibt keine eigenen Server, Netzwerkaufrufe, Analytik, Exporte oder direkte ICS-Anbindung. Die Kalender-Synchronisierung erfolgt durch das Betriebssystem.

## Prüfen

Im entpackten Ordner führt `swift test` die Foundation-Tests aus. Das Xcode-Projekt verknüpft dieselben Kerndateien direkt. Für eine lokale Bauprüfung:

```sh
xcodebuild -project Familienwoche.xcodeproj -scheme Familienwoche -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Familienwoche.xcodeproj -scheme Familienwoche -destination 'generic/platform=iOS Simulator' build
```

**Manueller Durchlauf in der Demo:** App starten → Demo → Montag prüfen: Person 1 und Person 3 haben gleichzeitig verschiedene Termine. Person 2 hat einen zweitägigen Ausflug. Die Nachtfahrt von Person 4 steht am Donnerstag bis 24:00 Uhr und am Freitag als Fortsetzung. Unter Spalten sechs, dann acht Personen anlegen, umbenennen und umsortieren, gemeinsam einblenden und wieder ausblenden. Über die Wochenpfeile und Heute navigieren. Im Hochformat zur letzten Spalte wischen und anschließend im Querformat prüfen. Demo beenden. Die privaten Spaltenzuordnungen müssen wieder erscheinen.

**EventKit-Integration:** Auf einem separaten Testgerät oder Simulator ausschließlich mit erfundenen Testkalendern prüfen: Ablehnen, in Einstellungen freigeben, leere Kalender, doppelte Kalendernamen, Terminänderungen in Apple Kalender, Serienausnahme, Abo-Aktualisierung und Widerruf. Linux kann Apple-Frameworks und Systemdialoge nicht ausführen.

## Tagesblatt auf iPhone und Mac

Das feste App-Symbol zeigt „So 29“ als Beispieldatum. Für Drittanbieter dokumentiert Apple auf dem iPhone vorkonfigurierte App-Symbole. Ein vom System täglich neu gezeichnetes Symbol wie bei Apple Kalender lässt sich darüber nicht bereitstellen. Unser Plan verwendet ein einziges primäres App-Symbol.

**iPhone:** Den Home-Bildschirm gedrückt halten, die Widget-Galerie öffnen, unter „Unser Plan“ das kleine Widget „Tagesblatt“ hinzufügen. Es zeigt Wochentag und lokale Tageszahl mit drei großen, farbigen Figuren auf weißem Grund. Das Widget braucht weder EventKit noch eine Kalenderfreigabe. Es plant den aktuellen Tag und sieben weitere lokale Tagesanfänge im Voraus. WidgetKit steuert die tatsächliche Anzeige und Aktualisierung; nach einem Zeitzonenwechsel kann das System die Darstellung verzögert anpassen.

**Mac:** Während die App läuft, setzt sie ihr Dock-Symbol beim Start und am nächsten lokalen Tagesanfang. Aufwachen, Änderungen an Uhrzeit, Zeitzone oder Region lösen eine Neuberechnung aus. Im Finder und bei beendeter App gilt das feste Symbol. Für iPhone-Signierung die Bundle-ID des Widget-Targets „Tagesblatt“ ebenfalls anpassen: Die App-ID muss ihr Präfix bleiben, etwa „meine.app“ und „meine.app.Tagesblatt“. Beide Targets mit demselben Team signieren.

**Manuell auf einem isolierten Apple-Testgerät prüfen:** Nach Installation die App einmal öffnen. Widget ohne Kalenderfreigabe hinzufügen, Datum und Wochentag prüfen. Am Mac Dock-Symbol beim Start, nach Mitternacht, nach Ruhezustand sowie nach Zeitzonenwechsel mit dem lokalen Datum vergleichen. Nach dem Beenden das feste Symbol prüfen.

Apple dokumentiert die verwendeten Schnittstellen unter [App-Symbole](https://developer.apple.com/documentation/xcode/configuring-your-app-to-use-alternate-app-icons), [Widget-Timelines](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date), [AppKit-Anwendungssymbol](https://developer.apple.com/documentation/appkit/nsapplication/applicationiconimage) und [Aufwachen aus dem Ruhezustand](https://developer.apple.com/documentation/appkit/nsworkspace/didwakenotification).
