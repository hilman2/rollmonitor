<img src="assets/icon.svg" width="64" height="64" alt="">

# RollMonitor

RollMonitor zeigt in WoW Forever 1.60.1 manuelle Raidwürfe und die Entscheidungen bei Gruppenbeute. Im Raid siehst du deinen eigenen Wurf und den aktuellen Höchstwurf. Bei Gruppenbeute kannst du die Ausrüstung der Spieler mit Bedarf vergleichen.

## Mit WowUp installieren

1. Wähle in WowUp **WoW Forever** und öffne **Get Addons → Install from URL**.
2. Füge `https://github.com/hilman2/rollmonitor` ein. Über diesen [Repository-Link kann WowUp nach Updates suchen](https://wowup.io/guide/get-addons/overview).
3. Klicke auf **Import**, dann auf **Install** und starte WoW neu.

Zur manuellen Installation lade das ZIP mit der Endung `-forever.zip` aus dem [aktuellen Release](https://github.com/hilman2/rollmonitor/releases/latest) herunter. Entpacke es bei geschlossenem Spiel in `_forever_/Interface/AddOns/`. Dort sollte anschließend `RollMonitor/RollMonitor.toc` liegen.

## Ausprobieren

RollMonitor funktioniert eigenständig. Wenn du [Spoots Loots](https://www.curseforge.com/wow/addons/spoots-loots-loot-roll-window-need-greed-rolls) verwendest, kannst du es ebenfalls aktiviert lassen.

- Mit `/rollmonitor raidtest` öffnest du die Raidvorschau. Klicke auf **Testwurf** und blättere durch die Ergebnisse. Der Test sendet keinen Wurf an den Raid.
- Mit `/rollmonitor test` öffnest du die Vorschau für Gruppenbeute. Halte die Maus auf deinen Namen, um deinen Ring oder deine Brustausrüstung zu sehen.

Gib denselben Befehl noch einmal ein, um die Vorschau zu schließen. Du kannst das Fenster an der Titelleiste verschieben. RollMonitor merkt sich die Position. Mit `/rollmonitor reset` stellst du die automatische Platzierung wieder her.

## Manuelle Raidwürfe

Wenn jemand im Raidchat, in einer Raidwarnung oder im Instanzchat des Raids einen einzelnen Gegenstand verlinkt, öffnet sich oben im Fenster eine Würfelrunde.

1. Prüfe den Gegenstand. Klicke auf **Würfeln** oder gib wie gewohnt `/roll` ein. Der Knopf würfelt einmal von 1 bis 100. Sobald dein Ergebnis eintrifft, steht es anstelle des Knopfs.
2. Der höchste Wurf ist **gold** markiert, dein Ergebnis **hellblau**. Bei Gleichstand markiert RollMonitor alle Spitzenwürfe. Die Verteilung entscheidet der Raid.
3. Ab sieben Würfen kannst du mit den Pfeilen blättern. Der Spitzenwurf und dein Ergebnis bleiben sichtbar. Mit **X** schließt du die Runde.

Pro Raidmitglied zählt der erste Wurf von 1 bis 100. Andere Würfelbereiche und Nachrichten mit mehreren Itemlinks bleiben unberücksichtigt. RollMonitor ordnet die Würfe dem zuletzt einzeln geposteten Gegenstand zu. Ein neuer Link startet eine neue Runde. Derselbe Link innerhalb von zwei Sekunden gilt als Doppelpost.

Nach 60 Sekunden ohne neuen gültigen Wurf endet die Erfassung. Das Ergebnis bleibt weitere 15 Sekunden sichtbar und länger, solange die Maus im Fenster liegt. Wenn WoW Chatnachrichten vor Addons verbirgt, kann RollMonitor diese Würfe oder Links nicht erfassen.

## Gruppenbeute

Das Fenster öffnet sich automatisch neben Spoots Loots. Es zeigt, wer **Bedarf**, **Gier** oder **Passen** gewählt hat und wer noch überlegt.

- Halte die Maus über die Beute, um den Gegenstandstooltip zu lesen.
- Halte die Maus über **Bedarf**, um Name, Symbol und verfügbare Gegenstandsstufe der angelegten Ausrüstung zu sehen. Bei Ringen und Schmuckstücken erscheinen beide Plätze. Bei Waffen siehst du die betroffenen Hände.
- Deine Wahl triffst du wie bisher in Spoots Loots oder im WoW-Würfelfenster. Der Würfelknopf für manuelle Raidwürfe hat darauf keinen Einfluss.
- Ein Haken markiert den Gewinner. Ergebnisse bleiben 15 Sekunden sichtbar. Solange die Maus im Fenster liegt, bleiben die Zeilen an ihrem Platz.

## Wenn die Ausrüstung fehlt

Bleib in Inspektionsreichweite und schließe ein geöffnetes Inspektionsfenster. Im Kampf wartet RollMonitor mit der Abfrage, solange du die Maus auf dem Namen lässt. Wenn WoW keine Antwort sendet, bewege die Maus vom Namen weg und dann wieder darauf.

„Kein Gegenstand gemeldet“ kann auch bedeuten, dass WoW für diesen Platz keine Daten geliefert hat. Der Vergleich zeigt den Stand beim Inspizieren. Er sagt nichts darüber aus, ob der Spieler den Gegenstand für eine andere Rolle oder ein anderes Ausrüstungsset braucht.
