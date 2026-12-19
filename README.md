<img src="assets/icon.svg" width="64" height="64" alt="">

# RollMonitor

RollMonitor zeigt bei Gruppenbeute in WoW Forever 1.60.1 für jeden Gegenstand, wer **Bedarf**, **Gier** oder **Passen** gewählt hat und wer noch überlegt. Halte die Maus über eine grüne Bedarfszeile, um die Beute mit der aktuell angelegten Ausrüstung dieses Spielers zu vergleichen.

## Mit WowUp installieren

1. Wähle in WowUp **WoW Forever** und öffne **Get Addons → Install from URL**.
2. Füge `https://github.com/hilman2/rollmonitor` ein. Über diesen [Repository-Link kann WowUp nach Updates suchen](https://wowup.io/guide/get-addons/overview).
3. Klicke auf **Import**, dann auf **Install** und starte WoW neu.

Zur manuellen Installation lade das ZIP mit der Endung `-forever.zip` aus dem [aktuellen Release](https://github.com/hilman2/rollmonitor/releases/latest) herunter. Entpacke es bei geschlossenem Spiel in `_forever_/Interface/AddOns/`. Dort sollte anschließend `RollMonitor/RollMonitor.toc` liegen.

## Ausprobieren

RollMonitor funktioniert eigenständig. Wenn du [Spoots Loots](https://www.curseforge.com/wow/addons/spoots-loots-loot-roll-window-need-greed-rolls) verwendest, kannst du es ebenfalls aktiviert lassen.

Gib im Spiel `/rollmonitor test` ein und halte die Maus auf deinen Namen. Die Vorschau verwendet deinen Ring oder deine Brustausrüstung als Beispiel. Gib denselben Befehl noch einmal ein, um die Vorschau zu schließen.

## Beim Würfeln

Das Fenster öffnet sich automatisch neben Spoots Loots. Du kannst es an der Titelleiste verschieben. RollMonitor merkt sich die Position. Mit `/rollmonitor reset` stellst du die automatische Platzierung wieder her.

- Halte die Maus über die Beute, um den Gegenstandstooltip zu lesen.
- Halte die Maus über **Bedarf**, um Name, Symbol und verfügbare Gegenstandsstufe der angelegten Ausrüstung zu sehen. Bei Ringen und Schmuckstücken erscheinen beide Plätze. Bei Waffen siehst du die betroffenen Hände.
- Deine Wahl triffst du wie bisher in Spoots Loots oder im WoW-Würfelfenster. RollMonitor würfelt nie selbst und sendet keine Chatnachrichten.
- Ein Haken markiert den Gewinner. Ergebnisse bleiben 15 Sekunden sichtbar. Solange die Maus im Fenster liegt, bleiben die Zeilen an ihrem Platz.

## Wenn die Ausrüstung fehlt

Bleib in Inspektionsreichweite und schließe ein geöffnetes Inspektionsfenster. Im Kampf wartet RollMonitor mit der Abfrage, solange du die Maus auf dem Namen lässt. Wenn WoW keine Antwort sendet, bewege die Maus vom Namen weg und dann wieder darauf.

„Kein Gegenstand gemeldet“ kann auch bedeuten, dass WoW für diesen Platz keine Daten geliefert hat. Der Vergleich zeigt den Stand beim Inspizieren. Er sagt nichts darüber aus, ob der Spieler den Gegenstand für eine andere Rolle oder ein anderes Ausrüstungsset braucht.
