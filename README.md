# THE HUM BENEATH

**Ein Dungeon-Abenteuer für den Sinclair QL – komplett in 68000-Assembler.**
**A dungeon adventure for the Sinclair QL – written entirely in 68000 assembler.**

![THE HUM BENEATH – Spielansicht / game view](docs/img/en/game.png)

[Deutsch](#deutsch) · [English](#english)

---

## Deutsch

> **Beta-Status:** Version 1.12 (beta2) ist als Testversion für unabhängige Spieletester gedacht. Es kann Fehler geben; bitte oft speichern. **Download:** [v1.12-beta2 (Pre-release)](https://github.com/Jungsis-Corner/thehumbeneath/releases/tag/v1.12-beta2) – Image (`.win`), ZIP und `SHA256SUMS`.

Mit dem Tauwetter kam das Summen: ein tiefer Ton unter dem Moor, den nur die jungen Katzen hören.
Vier von ihnen schleichen sich nachts aus dem Lager. Die Kellertür des verlassenen Hofs steht offen.

### Das Spiel

- rundenbasiertes Rollenspiel in der Ich-Perspektive, Schritt für Schritt durch 8 Ebenen
  mit eigenen Wänden, Böden, Gegnern und Rätseln
- eine Gruppe aus vier Katzen mit eigenen Rollen (Kämpfer, Heiler, Späher, Jäger), Rängen, Wunden, Moos und Kräutern
- Kratzzeichen an den Wänden erzählen eine Geschichte; es gibt mehrere Enden
- jedes neue Spiel verteilt Gegner, Gegenstände und Fallen neu
- Automap, Klänge und kurze Melodien, Bilder zu Intro und Enden
- Deutsch und Englisch, im Titelmenü umschaltbar
- Tastatur, Joystick (CTL1/CTL2) und MiSTer-Gamepads; drei Speicherplätze und automatisches Speichern

Komplett in 68000-Assembler geschrieben, Mode 8 (256x256, 8 Farben).

### Systemanforderungen

Sinclair QL (oder Emulator/FPGA) mit **mindestens 384 KB RAM**; am MiSTer das RAM auf 640 KB stellen.

| | Status |
|---|---|
| sQLux (Linux), QL-Betriebssystem Minerva, 384 und 640 KB, als Verzeichnis und als QXL.WIN-Image | **getestet** (Entwicklung) |
| Q-emuLator (Windows) | Version 4.3.1 (JS-ROM, 384 KB) **getestet**: Autostart, Spiel, Speichern/Laden, Sprache, Beenden und Neustart; direkter Betrieb des WIN-Images ungeprüft |
| MiSTer QL-Core mit QL-SD-ROM, 640 KB | ein früherer Entwicklungsstand lief dort; diese Fassung noch nicht auf dem MiSTer geprüft |
| QPC2, QL-SD | erwartet kompatibel, nicht getestet |
| echter QL mit Speichererweiterung | erwartet kompatibel, nicht getestet |

Berichte von echter Hardware und anderen Emulatoren sind besonders willkommen.

### Installation und Start

Das ZIP enthält `START_HERE.txt` (Kurzanleitung), den Ordner `WIN-Image` (`thehum.win`), den Ordner `Q-emuLator` (lose Spieldateien
mit Autostart) und den Ordner `Docs` mit Handbüchern (HTML und PDF, Deutsch und Englisch), Anleitung, Hilfenliste und Feedback-Vorlage.
Kurz: Q-emuLator unter Windows – Ordner `Q-emuLator` als WIN1 einbinden, mindestens 384 KB RAM, neu starten (sonst
`LRUN win1_LOADER_bas`). MiSTer, QPC2 – `thehum.win` als WIN1 einbinden und booten. sQLux – Verzeichnis oder Image einbinden.

### Feedback

Dem Paket liegt eine kurze Feedback-Vorlage bei (`FEEDBACK_VORLAGE.txt`). Fehlermeldungen und Eindrücke bitte an die Stelle senden, von der ihr das Paket habt (www.jungsi.de), oder als Issue in diesem Repository (github.com/Jungsis-Corner/thehumbeneath).

### Selbst bauen

```
cd src && ./make.sh      # braucht vasm, Python 3 (Pillow), für das WIN-Image qxltool (32 Bit)
```
`tools/setup_tools.sh` baut vasm, den Emulator sQLux und qxltool, `tools/dist.sh` packt das Release.

---

## English

> **Beta status:** version 1.12 (beta2) is a test version for independent play testers. There may be errors; please save often. **Download:** [v1.12-beta2 (pre-release)](https://github.com/Jungsis-Corner/thehumbeneath/releases/tag/v1.12-beta2) – image (`.win`), ZIP and `SHA256SUMS`.

With the thaw came the Hum: a deep sound below the moor that only the young cats can hear.
Four of them slip out of the camp one night. The cellar door of the abandoned farmstead is open.

### The game

- turn-based role playing game in first person view, step by step through 8 levels
  with their own walls, floors, enemies and puzzles
- a party of four cats with their own roles (fighter, healer, scout, hunter), ranks, wounds, moss and herbs
- Scratch-Marks on the walls tell a story; there are several endings
- every new game places enemies, items and traps anew
- automap, sound effects and short tunes, pictures for the intro and the endings
- English and German, switchable in the title menu
- keyboard, joystick (CTL1/CTL2) and MiSTer gamepads; three save slots and automatic saving

Written entirely in 68000 assembler, Mode 8 (256x256, 8 colours).

### System requirements

Sinclair QL (or an emulator / FPGA) with **at least 384 KB RAM**; on MiSTer set the RAM to 640 KB.

| | Status |
|---|---|
| sQLux (Linux), Minerva OS, 384 and 640 KB, as a directory and as a QXL.WIN image | **tested** (development) |
| Q-emuLator (Windows) | version 4.3.1 (JS ROM, 384 KB) **tested**: autostart, play, save/load, language, quit and restart; running the WIN image directly untested |
| MiSTer QL core with the QL-SD ROM, 640 KB | an earlier development build ran there; this version not yet checked on MiSTer |
| QPC2, QL-SD | expected to work, not tested |
| real QL with a memory expansion | expected to work, not tested |

Reports from real hardware and other emulators are especially welcome.

### Installation and start

The ZIP contains `START_HERE.txt` (quick start), the folder `WIN-Image` (`thehum.win`), the folder `Q-emuLator` (loose game files
with an autostart) and the folder `Docs` with handbooks (HTML and PDF, German and English), manual, help list and feedback sheet.
In short: Q-emuLator on Windows – attach the folder `Q-emuLator` as WIN1, at least 384 KB RAM, restart (otherwise
`LRUN win1_LOADER_bas`). MiSTer, QPC2 – attach `thehum.win` as WIN1 and boot. sQLux – attach the directory or the image.

### Feedback

The package includes a short feedback sheet (`FEEDBACK_VORLAGE.txt`). Please send reports and impressions to where you got the package from (www.jungsi.de), or as an issue in this repository.

### Building

```
cd src && ./make.sh      # needs vasm, Python 3 (Pillow), qxltool (32 bit) for the WIN image
```
`tools/setup_tools.sh` builds vasm, the sQLux emulator and qxltool, `tools/dist.sh` packs the release.

---

## Screenshots

| | |
|---|---|
| ![Titel / title](docs/img/en/title.png) | ![Spielansicht / game view](docs/img/en/game.png) |
| ![Karte / map](docs/img/en/map.png) | ![Kampf / fight](docs/img/en/fight.png) |
| ![Katzen / the party](docs/img/en/sheet.png) | ![Beutel / pack](docs/img/en/pack.png) |
| ![Menü / menu](docs/img/en/menu.png) | ![Tasten / keys](docs/img/en/help1.png) |

---

Idee / Idea: Jungsi · Code: Claude & Jungsi · **[www.jungsi.de](https://www.jungsi.de)**

Das Spiel entstand in Zusammenarbeit mit der KI Claude (Anthropic): Jungsi gab Idee, Richtung und alle Entscheidungen, Claude schrieb Code, Texte und Dokumentation und testete im Emulator. / The game was made together with the AI Claude (Anthropic): Jungsi set the idea, direction and every decision; Claude wrote code, texts and documentation and tested in the emulator.

Lizenz / License: [MIT](LICENSE)
