THE HUM BENEATH - ein Dungeon-Abenteuer fuer den Sinclair QL
=============================================================
(English version below)

Vier junge Katzen folgen einem tiefen Summen unter dem Moor: ein
rundenbasiertes Rollenspiel in der Ich-Perspektive, Schritt fuer Schritt
durch acht Ebenen. Komplett in 68000-Assembler, Mode 8 (256x256, 8 Farben).
Braucht einen QL mit mindestens 384K RAM (beim MiSTer RAM auf 640K
stellen). Deutsch und Englisch, im Titelmenue umschaltbar.

Idee: Jungsi - Code: Claude und Jungsi - www.jungsi.de

BETA-VERSION
  Dies ist die erste oeffentliche Betaversion (v1.12-beta2) und eine
  Testversion. Es kann Fehler geben. Speichert oft, am besten auf
  mehreren Plaetzen (ESC - Speichern), und sichert eure Spielstaende,
  bevor ihr eine neue Version einspielt. Erfahrung mit Dungeon-Crawlern
  braucht ihr nicht; auch Eindruecke aus der ersten halben Stunde helfen.
  FEEDBACK_VORLAGE.txt sagt, was uns interessiert.
  Getestet: sQLux unter Linux (384 und 640 KB). Q-emuLator 4.3.1 unter
  Windows (JS-ROM, 384 KB, Ordner als WIN1): Autostart, Spiel, Speichern und
  Laden, Sprachwechsel, Beenden und Neustart sind getestet. Das WIN-Image
  direkt unter Q-emuLator ist ungeprueft. Ein frueherer
  Entwicklungsstand lief am MiSTer; diese Fassung ist dort noch nicht
  geprueft. QPC2, echte QL-Hardware und QL-SD sind nicht getestet
  (Kompatibilitaet erwartet). Ein echter Joystick wurde nicht
  getestet.

PAKET UND DATEIEN
  START_HERE.txt          Kurzanleitung (Deutsch und Englisch)
  LICENSE                 Lizenz
  WIN-Image/thehum.win    QL-SD/QXL.WIN-Image mit BOOT und Spiel (MiSTer,
                          QPC2, QL-SD; auch fuer sQLux)
  Q-emuLator/             alle Spieldateien lose, mit BOOT fuer Q-emuLator;
                          als WIN1 oder Verzeichnis einbindbar
  Docs/                   Handbuecher (HTML und PDF, Deutsch und Englisch),
                          diese Anleitung, Hilfenliste, Rueckmeldebogen
  Dateien im Ordner Q-emuLator:
    boot            Autostart (LRUN win1_LOADER_bas)
    thehum          Spiel mit XTcc-Trailer (EXEC)
    hum_bin         rohes Binary ohne Dateiheader (fuer LBYTES/CALL)
    hum_txt         Texte (Englisch)        hum_tde  Texte (Deutsch)
    hum_l1..hum_l8  die Ebenen              hum_w1..8  Waende und Boeden
    hum_s1..hum_s8  Gegnerbilder            hum_scr    Titelbild
    hum_p0..hum_p3  Bilder zu Intro und Enden
    INSTALL_bas     erzeugt per SEXEC eine startbare Datei und startet sie
    LOADER_bas      Start ueber RESPR/LBYTES/CALL
  Docs/HILFEN_REMEDIES.txt  was gegen Wunden, Gift und Gefahren hilft,
                  Kartenlegende
  Alle Spieldateien muessen auf demselben Laufwerk liegen. Das Spiel sucht
  sie im Standardverzeichnis, dann auf win1_, flp1_ und mdv1_.

STARTEN
  Q-emuLator (Windows):
    1. ZIP entpacken, Q-emuLator starten
    2. den Ordner Q-emuLator als WIN1 einbinden
    3. mindestens 384 KB RAM einstellen
    4. den emulierten QL neu starten, F1 oder F2 druecken - das Spiel
       startet ueber BOOT von selbst
    Falls nicht:   LRUN win1_LOADER_bas
    oder:          LRUN win1_INSTALL_bas
    EXEC_W win1_thehum funktionierte in der getesteten Konfiguration
    nicht und wird dort nicht empfohlen. Nach dem Beenden den emulierten
    QL vor einem neuen Start neu starten (der Loader reserviert Speicher).
  MiSTer (braucht ein OS-ROM mit QL-SD-Treiber, das Standard-ROM
  kennt kein win1_ und meldet "not found"):
    1. https://www.kilgus.net/soft/MiSTer_QL_OS_qlsd109.zip laden,
       entpacken und alle Dateien nach /media/fat/QL kopieren
    2. WIN-Image/thehum.win ebenfalls nach /media/fat/QL kopieren
    3. MiSTer starten, den QL-Core waehlen
    4. F12 - RAM auf 640K stellen
    5. F12 - "Mount HD image": thehum.win waehlen
    6. F12 - "Load OS ROM": js_qlsdxxx oder minerva_xxx_qlsdxxx waehlen
    7. F1 oder F2 druecken - das Spiel startet von win1_
  QPC2: WIN-Image/thehum.win als WIN1 einbinden, mindestens 384 KB RAM,
  neu starten (nicht getestet, erwartet kompatibel).
  sQLux: den Inhalt des Ordners Q-emuLator in ein Verzeichnis legen, es
  als Laufwerk einbinden und EXEC_W thehum (RAMTOP 384 oder mehr; bei
  einem anderen Laufwerk dessen Namen statt mdv1_), oder das WIN-Image
  mit DEVICE = WIN1,/pfad/thehum.win,qdos-fs einbinden.
  Originalhardware: QL mit mindestens 384 KB und Massenspeicher mit
  QL-SD-/QXL.WIN-Treiber (nicht getestet).

  Fehlt der Datei nach dem Kopieren vom PC der QDOS-Header, meldet EXEC
  "bad parameter". Dann INSTALL_bas einmal starten (Laufwerk in Zeile 30
  anpassen) oder per CALL starten:
      a=RESPR(28672):LBYTES win1_hum_bin,a:CALL a+20

STEUERUNG
  Hoch / Runter        einen Schritt vor / zurueck
  Links / Rechts       drehen
  SHIFT+Links/Rechts   zur Seite treten
  LEER                 Menue: Beutel, Katzen, Spiel
  I  Beutel   C  Katzen (Werte, Ruestung)   M  Karte
  S  Schleichen an/aus  H  Tasten, H H  Faehigkeiten  ESC  Spielmenue
  In Menues: Hoch/Runter waehlen, LEER/ENTER/Rechts nehmen,
  Links/ESC zurueck.
  Joystick (eingebaut, mit einem echten Joystick nicht getestet):
  CTL1 wie die Cursortasten mit LEER als Feuer, oder CTL2 (F1-F5). Am MiSTer meldet der Core das erste Gamepad als F1-F5,
  das zweite als Cursortasten - beide funktionieren.

DAS SPIEL
  Die vier Katzen haben eigene Rollen:
    Kaempfer  viele Lebenspunkte, starker Angriff; Gegner greifen ihn
              in der vorderen Reihe bevorzugt an; geht er in Deckung,
              zieht er alle Angriffe auf sich und schuetzt die anderen;
              wer in Deckung ist, wird nicht verwundet (nur verletzt)
    Heiler    Moos, Kraeuter, der Sternzauber, der die Gruppe schuetzt,
              und der Sternenruf, der eine gefallene Katze aufrichtet
    Spaeher   flink, warnt vor Fallen bis zu 2 Schritte weit (Laterne:
              3, in alle Richtungen, nicht durch Waende) und
              meldet Gegner bis zu zwei Felder voraus; ab dem Rang Moorgaenger im
              Kampf einmal "Luecke finden": die Abwehr des Gegners
              sinkt um 2 (vier Runden)
    Jaeger    ab dem Rang Springer "Ansprung": einmal je Kampf, trifft zu 95 %,
              1,5facher Angriff minus halbe Abwehr (nur vorne);
              spuert ausserhalb von Kaempfen Beute auf (danach ist sie
              eine Weile scheu)
  Jede Katze kann Deckung halten, nur der Kaempfer schuetzt dabei die
  anderen. Die Faehigkeiten stehen im Spiel auf der zweiten Hilfeseite.
  Die ersten beiden Katzen stehen im Kampf vorne, die anderen hinten.
  Wer in eine Gegnergruppe laeuft (oder von ihr erwischt wird), kaempft.
  Jede Katze waehlt pro Runde: Angriff, Deckung, Faehigkeit, Gegenstand
  oder Flucht. Oben rechts zeigt ein Kasten den Gegner: Name, Lebens-
  punkte, Bild, Angriff und Abwehr und was er kann; er verschwindet
  nach dem Kampf. Manche Gruppen haben einen Anfuehrer anderer Art.
  Starke Gegner holen manchmal weit aus (ein "!" hinter ihren
  Lebenspunkten): Ihr naechster Schlag trifft sicher und doppelt so
  hart - Zeit fuer Deckung, den Schutz des Kaempfers oder Heilung.
  Wunden bluten weiter, Schritt fuer Schritt: Kratzer, Riss, tiefe Wunde.
  Moos stillt die Blutung - beim Heiler am besten. Kraeuter heilen Gift.
  Beim Gehen kommt langsam Lebenskraft zurueck; Rastplaetze heilen
  alles, aber jeder nur 3 Mal (vorher wird gefragt). Eine blutende
  Katze warnt, wenn sie bald faellt. Sind ihre hoechsten LP gesenkt,
  steht "Geschwaecht" statt "Unverletzt".
  Ein Kratzer blutet nach dem Kampf weiter und hoert nach zwei
  Wundticks (8 Schritte ohne Kampf) von selbst auf; ein neuer Kampf
  beginnt die Zaehlung von vorn. Moos stillt ihn sofort.
  Eine gefallene Katze bleibt liegen: Der Sternenruf der Heilerin
  (2 Moos) richtet sie auf; ist die Heilerin selbst gefallen, weckt
  das Sternvolk sie nach einem gewonnenen Kampf. Von allein steht
  eine gefallene Katze weder durch Gehen noch durch Warten auf: nur der
  Sternenruf, die Sternvolkfeder oder ein Rastplatz richten sie auf.
  Hat eine Katze mehr als einen Zustand (z. B. Riss und Gift), steht auf
  der Tafel ein "+" hinter dem wichtigsten (Riss+); Taste C nennt alle.
  Erfahrung bringt neue Raenge (Taste C zeigt, wie viele EP noch fehlen).
  Bei jedem Aufstieg bekommt die Katze 3 Lebenspunkte und 1 Angriff dazu
  (keine Vollheilung); Wunden, Gift und gesenkte hoechste LP bleiben, und
  eine gefallene Katze steht dadurch nicht auf.
  An den Waenden haben die verschollenen Tiefenwaechter Kratzzeichen
  hinterlassen - sie erzaehlen, was unten geschah.
  Die Karte (Taste M) zeigt nur, was die Gruppe gesehen hat, und keine
  Gegner. Solange sie offen ist, wird nicht gelaufen: eine Pfeiltaste
  schliesst sie.
  In der stillen Ebene hilft Schleichen (Taste S): langsamer, aber leise.
  Im Wasser kommt man nur zaeh voran: die Gegner bekommen bei jedem
  Schritt im Wasser einen zusaetzlichen Zug.
  Jedes neue Spiel legt Gegner, Gegenstaende und Fallen an andere Stellen.
  Es gibt drei verschiedene Enden.
  Nach dem Ende zaehlt das Spiel Punkte: fuer die Reise (Tiefe, Erkundung,
  Zeichen, Waechter), das Ende selbst, Gnade statt Kampf gegen die
  Blassen, jede Katze, die noch steht, und die Erfahrung. Dazu kommt ein
  Rastbonus: 300 Punkte ohne Rast, 150 mit einer, 50 mit zweien, ab drei
  keiner.

SPEICHERN
  ESC - Speichern: drei Plaetze. Dazu speichert das Spiel automatisch,
  abwechselnd in "Auto 1" und "Auto 2" (so bleibt immer der vorletzte
  Stand als Rueckfall). Wann, stellt ESC - AUTOSPEICHERN ein: EBENE (bei
  jedem Ebenenwechsel, Standard), KAMPF (auch nach jedem gewonnenen
  Kampf), 100 SCHRITTE (auch alle 100 Schritte) oder AUS. Das Lademenue
  zeigt den neuesten Auto-Stand oben; jede Zeile zeigt die Ebene und
  wie viel des Spiels geschafft ist. Spielstaende (hum_sv0..hum_sv4)
  und Einstellungen (hum_cfg) liegen auf dem Laufwerk des Spiels.
  ESC - Ton: Klaenge an oder aus.

NEUE VERSION, SPIELSTAENDE BEHALTEN
  Spielstaende und Einstellungen (hum_sv0..hum_sv4, hum_cfg) liegen auf
  dem Laufwerk des Spiels, also im Image oder im Ordner. Ein neues Paket
  hat keine. Sichert sie vor jedem Wechsel und arbeitet an Kopien. Beim
  MiSTer das neue Image als thehum.win nach /media/fat/QL kopieren und
  im OSD neu einbinden (oder den Core neu laden): sonst laeuft weiter die
  alte Version. Die Versionsnummer steht auf der Hilfeseite (Taste H).
  Bei einem Ordner genuegt es, hum_sv0..hum_sv4 und hum_cfg zu kopieren.
  Mit qxltool geht die Uebertragung zwischen Images von Hand:
      echo "cp hum_sv1 > hum_sv1" | qxltool -w altes_thehum.win
      echo "write hum_sv1 hum_sv1" | qxltool -w neues_thehum.win
  (ebenso fuer hum_sv0, hum_sv2, hum_sv3, hum_sv4 und hum_cfg).

BAUEN
  In src/: ./make.sh  (braucht vasm und Python 3 mit Pillow; fuer
  thehum.win zusaetzlich qxltool, als 32-Bit-Programm uebersetzt).
  tools/setup_tools.sh baut vasm, den Emulator sQLux und qxltool.
  tools/dist.sh packt das Release (ZIP und WIN-Image) nach dist/.
  Die Ebenen stehen als Text in data/levels/, alle Texte in
  data/text.txt und data/text_de.txt, Grafik wird von tools/gfxc.py,
  tools/deco.py und tools/pics.py erzeugt.

----------------------------------------------------------------------

THE HUM BENEATH - a dungeon adventure for the Sinclair QL
=========================================================

Four young cats follow a deep hum below the moor: a turn-based role
playing game in first person view, step by step through eight levels.
Written entirely in 68000 assembler, Mode 8 (256x256, 8 colours).
Needs a QL with at least 384K RAM (on MiSTer set RAM to 640K).
English and German, switchable in the title menu.

Idea: Jungsi - Code: Claude and Jungsi - www.jungsi.de

BETA VERSION
  This is the first public beta (v1.12-beta2) and a test version. There
  may be errors. Save frequently, preferably using multiple save slots (ESC - Save), and
  back up your saves before you install a new version. You do not need
  any dungeon-crawler experience; impressions from the first half hour
  help as well. FEEDBACK_VORLAGE.txt says what we are interested in.
  Tested: sQLux on Linux (384 and 640 KB). Q-emuLator 4.3.1 on
  Windows (JS ROM, 384 KB, folder as WIN1): autostart, play, save and load,
  language switch, quit and restart are tested. The WIN image directly
  under Q-emuLator is untested. An earlier development
  build ran on the MiSTer; this version has not been checked there yet.
  QPC2, real QL hardware and QL-SD are untested (expected to work). A
  real joystick has not been tested.

PACKAGE AND FILES
  START_HERE.txt          quick start (German and English)
  LICENSE                 licence
  WIN-Image/thehum.win    QL-SD/QXL.WIN image with BOOT and game (MiSTer,
                          QPC2, QL-SD; also for sQLux)
  Q-emuLator/             all game files loose, with a BOOT for Q-emuLator;
                          attach as WIN1 or as a directory
  Docs/                   handbooks (HTML and PDF, German and English),
                          this manual, help list, feedback sheet
  Files in the folder Q-emuLator:
    boot            autostart (LRUN win1_LOADER_bas)
    thehum          game with XTcc trailer (EXEC)
    hum_bin         raw binary without file header (for LBYTES/CALL)
    hum_txt         texts (English)          hum_tde  texts (German)
    hum_l1..hum_l8  the levels               hum_w1..8  walls and floors
    hum_s1..hum_s8  enemy pictures           hum_scr    title picture
    hum_p0..hum_p3  pictures of the intro and the endings
    INSTALL_bas     creates an executable file with SEXEC and runs it
    LOADER_bas      starts the game via RESPR/LBYTES/CALL
  Docs/HILFEN_REMEDIES.txt  what helps against wounds, poison and dangers,
                  map legend
  All game files must be on the same drive. The game looks for them in
  the default directory, then on win1_, flp1_ and mdv1_.

RUNNING
  Q-emuLator (Windows):
    1. unpack the ZIP, start Q-emuLator
    2. attach the folder Q-emuLator as WIN1
    3. set at least 384 KB of RAM
    4. restart the emulated QL, press F1 or F2 - the game starts by
       itself through BOOT
    If it does not:   LRUN win1_LOADER_bas
    or:               LRUN win1_INSTALL_bas
    EXEC_W win1_thehum did not work in the tested configuration and is
    not recommended there. After quitting, restart the emulated QL
    before starting again (the loader reserves memory).
  MiSTer (needs an OS ROM with the QL-SD driver; the standard ROM
  does not know win1_ and reports "not found"):
    1. download https://www.kilgus.net/soft/MiSTer_QL_OS_qlsd109.zip,
       extract it and copy all files to /media/fat/QL
    2. copy WIN-Image/thehum.win to /media/fat/QL as well
    3. start the MiSTer, choose the QL core
    4. F12 - set RAM to 640K
    5. F12 - "Mount HD image": choose thehum.win
    6. F12 - "Load OS ROM": choose js_qlsdxxx or minerva_xxx_qlsdxxx
    7. press F1 or F2 - the game starts from win1_
  QPC2: attach WIN-Image/thehum.win as WIN1, at least 384 KB RAM,
  restart (untested, expected to work).
  sQLux: put the contents of the folder Q-emuLator in a directory,
  attach it as a drive and EXEC_W thehum (RAMTOP 384 or more; with
  another drive use its name instead of mdv1_), or attach the WIN image
  with DEVICE = WIN1,/path/thehum.win,qdos-fs.
  Original hardware: a QL with at least 384 KB and mass storage with a
  QL-SD/QXL.WIN driver (untested).

  If the QDOS header got lost while copying from a PC, EXEC reports
  "bad parameter". Run INSTALL_bas once (change the drive in line 30) or
  start via CALL:
      a=RESPR(28672):LBYTES win1_hum_bin,a:CALL a+20

CONTROLS
  Up / Down            one step forward / back
  Left / Right         turn
  SHIFT+Left/Right     step aside
  SPACE                menu: pack, cats, game
  I  pack   C  cats (stats, gear)   M  map
  S  sneak on/off   H  keys, H H  skills   ESC  game menu
  In menus: up/down choose, SPACE/ENTER/right take it, left/ESC back.
  Joystick (built in, not tested with a real joystick): CTL1 like
  the cursor keys with SPACE as fire, or CTL2 (F1-F5). On MiSTer the core reports the first gamepad as F1-F5 and
  the second as cursor keys - both work.

THE GAME
  The four cats have their own roles:
    Fighter  many hit points, a strong attack; enemies prefer it in the
             front row; when it keeps guard it draws every attack and
             shields the others; a cat that keeps guard is not wounded
             (it still takes damage)
    Healer   moss, herbs, the Starfolk Charm that shields the party, and
             the Starfolk Call that raises a fallen cat
    Scout    quick, warns of traps up to 2 steps away (lantern: 3,
             every direction, not through walls) and tells of
             enemies up to two cells ahead; from the rank Fenwalker, once per
             fight "Find the Gap": the enemy's defence is 2 lower
             (four rounds)
    Hunter   from the rank Pounce, "Pounce": once per fight, hits 95 %,
             1.5 x attack minus half defence (front row only);
             tracks prey outside fights (then the prey is wary for a
             while)
  Every cat can keep guard, only the fighter shields the others. The
  skills are listed on the second help page in the game.
  The first two cats stand in the front row of a fight, the others behind.
  Walk into an enemy group (or let it catch you) and you fight. Every cat
  chooses each round: attack, defend, skill, item or flee. A box at the
  top right shows the enemy: name, hit points, picture, attack and
  defence and what it can do; it goes away after the fight. Some groups
  have a leader of another kind. Strong enemies sometimes wind up a blow
  (a "!" after their hit points): their next blow hits for sure and twice
  as hard - time to keep guard, let the fighter shield the others, or heal.
  Wounds keep bleeding, step by step: scratch, gash, deep wound. Moss
  stops the bleeding - best in the healer's paws. Herbs cure poison.
  Walking slowly brings strength back; resting places heal everything,
  but each only 3 times (the party is asked first). A bleeding cat warns
  when it is about to fall. When its maximum hit points are lowered it
  shows "Worn" instead of "Unhurt".
  A scratch keeps bleeding after the fight and stops by itself after
  two wound ticks (8 steps without a fight); a new fight restarts the
  count. Moss stops it at once. A fallen cat stays down:
  the healer's Starfolk Call (2 moss) raises it; a fallen healer is
  woken by the Starfolk after a won fight. A fallen cat does not
  get up by walking or waiting: only the Call, the Feather or a
  resting place raise it.
  If a cat has more than one state (e.g. a gash and poison) the panel
  shows a "+" behind the main one (Gash+); key C lists them all.
  Experience brings new ranks (key C shows how many XP are still missing).
  With every new rank the cat gains 3 hit points and 1 attack (no full
  heal); wounds, poison and lowered maximum HP stay, and a promotion does
  not raise a fallen cat.
  The lost Deepwardens left Scratch-Marks on the walls - they tell what
  happened down there.
  The map (key M) shows only what the party has seen, and no enemies.
  While it is open the party does not walk: a cursor key closes it.
  In the silent level sneaking helps (key S): slower, but quiet.
  In water you only make slow headway: the enemies get an extra move
  for every step in the water.
  Every new game puts enemies, items and traps in other places.
  There are three different endings.
  After the ending the game counts points: for the journey (depth,
  exploring, marks, guardians), the ending itself, mercy instead of a
  fight with the Pale Ones, every cat still standing, and experience. A
  rest bonus is added: 300 points with no rest, 150 with one, 50 with two,
  none from three on.

SAVING
  ESC - Save: three slots. The game also saves by itself, by turns into
  "Auto 1" and "Auto 2" (so the save before the last one is always
  there to fall back on). When, is set in ESC - AUTOSAVE: LEVEL (on
  every change of level, the default), FIGHTS (also after every won
  fight), 100 STEPS (also every 100 steps) or OFF. The load menu shows
  the newest automatic save on top; every line shows the level and how
  much of the game is done. Saves (hum_sv0..hum_sv4) and settings
  (hum_cfg) are kept on the drive of the game.
  ESC - Sound: sound on or off.

NEW VERSION, KEEPING THE SAVES
  Saves and settings (hum_sv0..hum_sv4, hum_cfg) live on the game's
  drive, that is, in the image or in the folder. A new package has none.
  Back them up before any change and work on copies. On the MiSTer copy
  the new image to /media/fat/QL as thehum.win and mount it again in the
  OSD (or reload the core): else the old version keeps running. The help
  page (key H) shows the version. With a folder it is enough to copy
  hum_sv0..hum_sv4 and hum_cfg. With qxltool the saves can be moved
  between images by hand:
      echo "cp hum_sv1 > hum_sv1" | qxltool -w old_thehum.win
      echo "write hum_sv1 hum_sv1" | qxltool -w new_thehum.win
  (the same for hum_sv0, hum_sv2, hum_sv3, hum_sv4 and hum_cfg).

BUILDING
  In src/: ./make.sh  (needs vasm and Python 3 with Pillow; for
  thehum.win also qxltool, compiled as a 32-bit program).
  tools/setup_tools.sh builds vasm, the sQLux emulator and qxltool.
  tools/dist.sh packs the release (ZIP and WIN image) into dist/.
  The levels are text files in data/levels/, all texts are in
  data/text.txt and data/text_de.txt, the graphics are made by
  tools/gfxc.py, tools/deco.py and tools/pics.py.
