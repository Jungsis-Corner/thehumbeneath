# The Hum Beneath – v1.12 Beta 2 (Pre-release)

**Deutsch** · [English](#english)

## Screenshots / Spielimpressionen

<table>
<tr><td><img src="https://raw.githubusercontent.com/Jungsis-Corner/thehumbeneath/v1.12-beta2/docs/img/en/title.png" alt="Title picture" width="400"></td><td><img src="https://raw.githubusercontent.com/Jungsis-Corner/thehumbeneath/v1.12-beta2/docs/img/en/game.png" alt="Game view" width="400"></td></tr>
<tr><td><img src="https://raw.githubusercontent.com/Jungsis-Corner/thehumbeneath/v1.12-beta2/docs/img/en/fight.png" alt="Fight" width="400"></td><td><img src="https://raw.githubusercontent.com/Jungsis-Corner/thehumbeneath/v1.12-beta2/docs/img/en/sheet.png" alt="Cat sheet" width="400"></td></tr>
<tr><td><img src="https://raw.githubusercontent.com/Jungsis-Corner/thehumbeneath/v1.12-beta2/docs/img/en/map.png" alt="Map" width="400"></td><td><img src="https://raw.githubusercontent.com/Jungsis-Corner/thehumbeneath/v1.12-beta2/docs/img/en/pack.png" alt="Pack" width="400"></td></tr>
</table>

*Titelbild, Spielansicht, Kampf, Katzentafel, Karte, Beutel – echte Bilder aus dem Spiel (Mode 8, 256 × 256). / Title picture, game view, fight, cat sheet, map, pack – real screens from the game (Mode 8, 256 × 256).*

## Deutsch

Ein rundenbasiertes Rollenspiel in der Ich-Perspektive für den Sinclair QL, komplett in 68000-Assembler. Mit dem Tauwetter kam das Summen: ein tiefer Ton unter dem Moor, den nur junge Katzen hören. Vier von ihnen steigen hinab – durch acht Ebenen mit Rätseln, Gefahren und mehreren Enden.

**Dies ist die erste öffentliche Betaversion von The Hum Beneath.** Es kann Fehler geben; bitte speichert oft.

### Das bietet The Hum Beneath
- Vier Katzen mit eigenen Rollen, Rängen und taktischen Spezialfähigkeiten, darunter der Ansprung
- Ein Dungeon-Crawler in der Ich-Perspektive: Gitterbewegung, rundenbasierte Kämpfe und Karte
- Acht Ebenen mit Rätseln, Fallen, Verstecken und Gefahren
- Wunden, Gift, Heilung, Kräuter und Rast, bei denen Vorbereitung und Vorsicht zählen
- Mehrere Enden und eine Ergebnisseite mit Punkten
- Speichern und Laden, Steuerung per Tastatur oder Joystick
- Komplett in Deutsch und Englisch spielbar (Auswahl im Titelmenü)
- Läuft auf dem Sinclair QL in Mode 8 und passt in 384 KB RAM

Ihr braucht keine Dungeon-Crawler-Erfahrung: Gerade auch Spieler, die so etwas noch nie gespielt haben, sind als Tester herzlich willkommen.

### Systemanforderungen
Sinclair QL (oder Emulator/FPGA) mit **mindestens 384 KB RAM**; am MiSTer das RAM auf 640 KB stellen. Getestet: sQLux unter Linux (384 und 640 KB). Q-emuLator 4.3.1 unter Windows (JS-ROM, 384 KB, Ordner als WIN1): Autostart, Spiel, Speichern/Laden, Sprachwechsel, Beenden und Neustart getestet; der direkte Betrieb des WIN-Images unter Q-emuLator ist ungeprüft. Am MiSTer lief ein früherer Entwicklungsstand; diese Fassung ist dort noch nicht geprüft. QPC2, QL-SD und echte QL-Hardware sind nicht getestet (Kompatibilität erwartet).

### Installation
- `thehum_v1.12-beta2.zip` – das vollständige Paket: `START_HERE.txt`, Ordner `Q-emuLator` (lose Spieldateien mit Autostart), `WIN-Image` und `Docs` mit Handbüchern (HTML und PDF, Deutsch und Englisch), Anleitung, Hilfeliste und Feedback-Vorlage
- `thehum_v1.12-beta2.win` – dasselbe Image wie im ZIP, für MiSTer, QPC2, QL-SD und sQLux (als WIN1 einbinden und booten)
- Prüfsummen: `SHA256SUMS`

### Spielstände
Speichert oft und sichert eure Spielstände vor jedem künftigen Update; arbeitet dabei an Kopien. Die Anleitung beschreibt die Übertragung mit qxltool.

### Bekannte Einschränkungen
Bisher nur im Emulator getestet; echter QL, MiSTer mit dieser Version und echte Joysticks/Gamepads sind ungeprüft. Der Schwierigkeitsgrad für Erstspieler ist noch nicht bewertet.

### Feedback
Wir freuen uns über Rückmeldungen: Die Datei `FEEDBACK_VORLAGE.txt` im Paket nennt die Fragen. Fehler und Eindrücke bitte als Issue in diesem Repository oder über www.jungsi.de.

Besonders willkommen sind Rückmeldungen von Spielern, die The Hum Beneath zum ersten Mal spielen. Ihr müsst das Spiel nicht vollständig durchspielen – auch eure Eindrücke aus der ersten halben Stunde helfen bei der weiteren Entwicklung.

---

## English

A turn-based first-person role playing game for the Sinclair QL, written entirely in 68000 assembler. With the thaw came the Hum: a deep sound below the moor that only young cats can hear. Four of them climb down – through eight levels with puzzles, dangers and several endings.

**This is the first public beta of The Hum Beneath.** There may be errors; please save often.

### Game features
- Four cats with their own roles, ranks and tactical special abilities, including the Pounce
- A first-person dungeon crawler: grid movement, turn-based combat and a map
- Eight levels with puzzles, traps, hiding places and dangers
- Wounds, poison, healing, herbs and resting, where preparation and caution matter
- Several endings and a results page with a score
- Saving and loading, controlled by keyboard or joystick
- Fully playable in German and English (chosen in the title menu)
- Runs on the Sinclair QL in Mode 8 and fits into 384 KB RAM

You don't need any dungeon-crawler experience: players who have never played this kind of game are very welcome as testers.

### System requirements
Sinclair QL (or an emulator / FPGA) with **at least 384 KB RAM**; on MiSTer set the RAM to 640 KB. Tested: sQLux on Linux (384 and 640 KB). Q-emuLator 4.3.1 on Windows (JS ROM, 384 KB, folder as WIN1): autostart, play, save/load, language switch, quit and restart tested; running the WIN image directly under Q-emuLator is untested. An earlier development build ran on MiSTer; this version has not been checked there yet. QPC2, QL-SD and real QL hardware are untested (expected to work).

### Installation
- `thehum_v1.12-beta2.zip` – the complete package: `START_HERE.txt`, folder `Q-emuLator` (loose game files with an autostart), `WIN-Image` and `Docs` with handbooks (HTML and PDF, German and English), manual, help list and feedback sheet
- `thehum_v1.12-beta2.win` – the same image as in the ZIP, for MiSTer, QPC2, QL-SD and sQLux (attach as WIN1 and boot)
- Checksums: `SHA256SUMS`

### Saves
Save frequently and back up your saves before any future update; work on copies. The manual describes moving them with qxltool.

### Known limitations
So far tested in an emulator only; a real QL, MiSTer with this version and real joysticks/gamepads are unchecked. The difficulty for first-time players is not yet assessed.

### Feedback
We welcome your reports: `FEEDBACK_VORLAGE.txt` in the package lists the questions. Please report errors and impressions as an issue in this repository or via www.jungsi.de.

Feedback from first-time players is especially welcome. You don't need to finish the game – even your impressions from the first 30 minutes will help shape its further development.
