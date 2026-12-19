# VPA64 Suite 0.37 · Fenster-Suite 0.42

**Deine planets.nu-Spiele auf dem eigenen Windows-PC spielen – mit VPA64, dem
klassischen VGA Planets Assistant in einer neuen 64-Bit-Fassung.**

English version: `README.md` (in der Suite: Taste `L` in dieser Anzeige).

Diese Anleitung zeigt die Suite beim ersten Start von selbst; später holst du
sie in der Spieleliste mit `[H]` zurück. In der Anzeige blätterst du mit den
Pfeiltasten und Bild↑/Bild↓ (oder dem Mausrad), `Tab` springt zum nächsten
Abschnitt, `C` zeigt das Inhaltsverzeichnis, `F` sucht, `Esc` schließt.
`+` und `-` machen die Schrift größer oder kleiner – hier und im
Einstellungs-Editor; die Suite merkt sich die Größe. Im Windows Terminal
(Windows 11) macht das Terminal selbst: `F11` Vollbild, `Strg` + `+`/`-` Schrift;
die unterste Zeile zeigt immer die passenden Tasten.

---

## Was ist das?

Die **VPA64 Suite** ist eine kleine Verwaltung für deine VGA-Planets-Spiele.
Sie holt deinen Zug von **planets.nu** (oder PlanetsCentral) auf den PC, lässt
auf Wunsch Routinearbeit automatisch erledigen, startet **VPA64** zum Spielen
und schickt den fertigen Zug zurück.

| Teil | Wozu |
|---|---|
| `vpa64suite.exe` | die Verwaltung: Spieleliste, Holen, Spielen, Hochladen |
| `vpa64\vpa64.exe` | **VPA64**, das eigentliche Spielprogramm (Karte, Schiffe, Planeten) |
| `randmax64\`, `randgen64\` | setzen auf Wunsch Steuern, Gebäude und Friendly Codes aller Planeten automatisch |
| `c2nu\c2nu.pl` | spricht mit planets.nu (holt und sendet den Zug) |
| `perl\` | ein mitgeliefertes Perl, das `c2nu.pl` braucht |

---

## Neu: die Fenster-Suite (Vorschau)

`vpa64suite-gui.exe` ist dieselbe Suite als richtiges Windows-Programm mit
Fenster und Maus – gebaut mit der freien Spiele-Engine Godot. Sie nutzt
dieselbe `VPA64SUITE.INI`, dieselben Spiele und dieselben Programme; beide
Suiten lassen sich nebeneinander verwenden.

- Links stehen deine Spiele, ein Klick wählt eines. Neue Züge und Nachrichten
  erscheinen dort von selbst.
- Rechts die fünf Schritte als Knöpfe: **1 · Zug holen**, **2 · Planeten
  optimieren**, **3 · In VPA64 spielen** (danach wird immer hochgeladen),
  **4 · Hochladen**, **5 · Zug fertig melden** – oder **Alles der Reihe nach**.
  Ein Balken zeigt, dass gearbeitet wird; darunter steht, was die Programme
  melden.
- **Anmelden** fragt Benutzername und Passwort in einem Fenster; das Passwort
  ist dabei nicht zu sehen.
- **Einstellungen**, **Spiel-Einstellungen**, **randmax.ini** und
  **VPA64-Einstellungen** öffnen den Einstellungs-Editor mit Hilfe zu jedem
  Wert, **Anleitung** (oder `F1`) diese Anleitung.
- `Strg` + `+`/`-` (oder `Strg` + Mausrad) macht alles größer oder kleiner.

Noch nicht in der Fenster-Suite: Nachrichten lesen, Statistik, fehlende Züge
nachholen und den Kampfsimulator starten – dafür die bisherige
`vpa64suite.exe`.

---

## Von planets.nu zu VPA64: was sich ändert

Wenn du bisher nur im Browser oder auf dem Handy gespielt hast, ist vieles neu.
Keine Sorge – du kannst nichts kaputt machen, und alles Wichtige steht hier.

### Dein Spiel bleibt auf planets.nu

- Das Spiel selbst läuft weiter auf planets.nu. Die Suite **holt** nur deinen
  aktuellen Zug auf den PC, du spielst ihn in VPA64, und die Suite **lädt** ihn
  wieder hoch. Für die anderen Spieler ändert sich nichts.
- Du kannst jederzeit zwischen Webclient und VPA64 wechseln. **Aber:** Beim
  Hochladen schickt die Suite deinen Zug, wie er in VPA64 steht. Hast du nach
  dem Holen noch im Webclient oder auf dem Handy etwas geändert, kann das
  dabei verloren gehen.
  Darum: Wer im Browser etwas ändert, holt den Zug danach neu (`[H]`).
- Nachrichten kannst du weiterhin auch auf dem Handy lesen und schreiben. Die
  Suite zeigt neue Nachrichten deiner Mitspieler sogar direkt in der Liste an.

### Was du brauchst

- Einen **Windows-PC oder -Laptop** mit Tastatur (Windows 10 oder 11). VPA64
  wird mit der Tastatur bedient, die Maus hilft auf der Karte.
- Auf dem **Handy oder einem Android-/iPad-Tablet** läuft VPA64 nicht. Dort
  bleibt der Webclient deine App für unterwegs; den Hauptzug machst du am PC.
  Ein Windows-Tablet mit angesteckter Tastatur geht.
- Dein **Benutzername und Passwort von planets.nu**, und die **Nummer** des
  Spiels.

### Keine Angst vor dem schwarzen Fenster

Die Suite ist ein „Konsolenprogramm“: ein schwarzes Fenster mit Text, ganz ohne
Knöpfe. So geht es:

- **Starten:** Doppelklick auf `vpa64suite.exe`.
- **Bedienen:** Jeder Menüpunkt hat einen Buchstaben in eckigen Klammern, zum
  Beispiel `[N] Neues Spiel`. Du tippst den Buchstaben (groß oder klein ist
  egal) und drückst **Enter** (die große Taste rechts, auch „Eingabe“ oder ↵).
- **Vertippt?** Macht nichts: Die Suite sagt „Unbekannte Eingabe“ und zeigt das
  Menü wieder. Mit der **Rücktaste** (←) löschst du, bevor du Enter drückst.
- **Zurück und Ende:** `[Z]` geht eine Stufe zurück, `[Q]` beendet die Suite.
- **Vollbild:** `Alt+Enter` (Alt-Taste festhalten, dann Enter) schaltet
  zwischen Fenster und Vollbild um – in der Suite genauso wie in VPA64.
- **Ausprobieren ohne Risiko:** `vpa64suite.exe /DRY` zeigt alle Befehle nur
  an, statt sie auszuführen.

Einige Bildschirme der Suite – diese Anleitung und der Einstellungs-Editor –
bedienst du direkt mit den Pfeiltasten, ohne Enter. Unten steht immer, welche
Tasten gerade gelten.

### Webclient und VPA64 im Vergleich

| Im Webclient | In VPA64 |
|---|---|
| Planet anklicken | anklicken, oder `F7`, Nummer, Enter |
| Schiff anklicken | anklicken, oder `F8`, Nummer, Enter |
| Ziel auf der Karte anklicken | `Leertaste`, mit der Maus zum Ziel, `Strg+Enter` |
| Warp-Regler | `w` |
| Mission wählen | `m` (beim Schiff) |
| Primärfeind | `e` |
| Fracht zwischen zwei Schiffen | `t` (beim Schiff) |
| Ladung auf den Planeten abladen | `u` (beim Schiff) |
| Steuern einstellen | `t` (beim Planeten), `Strg+T` rechnet vor |
| Fabriken, Minen, Abwehr bauen | `a`, `m`, `d` (beim Planeten) |
| Friendly Code des Planeten | `f` (Planet ohne Basis) |
| Sternenbasis öffnen, Schiff bauen | `b`, dann noch einmal `b` |
| Befehl der Sternenbasis | `o` (`?` erklärt jeden Befehl) |
| Nachrichten | `F3`; Diplomatie und Chat: `Alt+D` |
| Punktestand | `F10` |
| Speichern | `F2`; `Alt+X` beendet VPA64 und speichert |
| Hilfe | `F1` |
| Zoomen | `Tab` / `Umschalt+Tab`, oder das Mausrad |

### Was VPA64 zusätzlich kann

- **Vorhersage:** VPA64 rechnet vor, wo deine Schiffe nach dem Zug stehen,
  wie viel Treibstoff sie brauchen und was deine Planeten produzieren.
- **In die Zukunft planen:** `Alt+S` spielt den nächsten Zug probeweise durch
  (Simulation); darin geht `+` einen Zug weiter, `-` zurück, `=` wieder zum
  echten Zug. Nichts davon wird gesendet.
- **Minen räumen (planets.nu):** Schiff wählen, mit der Leertaste die
  Entfernungslinie ziehen, den Mauszeiger in ein fremdes Netz stellen und
  `Alt+E` drücken: VPA64 zeigt die Punkte am Rand, von denen aus das Schiff
  räumt, ohne getroffen zu werden – so, wie das Netz bei seiner Ankunft sein
  wird. In einem normalen Minenfeld zeigt `Alt+E` den gefahrlosen Räumring
  hellblau.
- **Häufige Fehler:** `Umschalt+F11` listet vergessene Dinge auf – Schiffe
  ohne Ziel, leere Frachter, Planeten ohne Steuern.
- **Automatik für Planeten:** Randgen64 und Randmax64 setzen vor jedem Spielen
  Steuern, Gebäude und Friendly Codes aller Planeten nach deinen Regeln.
- **Kampfsimulator:** `F5` in VPA64; in der Suite `[K]`, wenn Kecupos Planets
  VCR Sim daneben liegt.
- **Alle Spiele auf einen Blick:** Die Spieleliste meldet neue Züge und
  Nachrichten von selbst, mit Ton.
- **Sicherungen:** Vor jedem Holen packt die Suite das Spiel als ZIP weg.

---

## Dein erster Zug – Schritt für Schritt

### 1. Auspacken

1. Das ZIP der Suite in einen eigenen Ordner auspacken, zum Beispiel
   `C:\VPA64`.
2. Das ZIP mit Perl (`VPA64-Suite-Perl-…zip`) **in denselben Ordner**
   auspacken. Danach gibt es dort einen Ordner `perl\perl\`.
3. Windows kann beim ersten Start warnen („Der Computer wurde durch Windows
   geschützt“), weil das Programm nicht signiert ist. Dann „Weitere
   Informationen“ und „Trotzdem ausführen“ wählen. Meldet ein Virenscanner
   etwas, frag lieber nach, als ihn abzuschalten.

### 2. Starten und Sprache wählen

Doppelklick auf `vpa64suite.exe`. Beim allerersten Start fragt die Suite nach
der Sprache: `D` für Deutsch oder `E` für English, dann Enter. Danach erscheint
diese Anleitung; `Esc` bringt dich zur Spieleliste. Die Sprache wechselst du
später jederzeit mit `[L]`.

Tipp: `[C]` in der Spieleliste prüft, ob alle Teile gefunden werden.

### 3. Spiel anlegen

`N` und Enter. Die Suite fragt nacheinander:

- **Verzeichnis:** ein kurzer Name für den Ordner des Spiels, z. B. `HS541612`.
- **Host:** `N` für planets.nu.
- **Spielnummer:** die Nummer deines Spiels. Du findest sie im Webclient in
  der Adresszeile des Browsers, wenn das Spiel offen ist (die lange Zahl,
  z. B. `541612`), und in deiner Spieleliste.
- **Spielernummer:** dein Platz (Slot) im Spiel, 1 bis 11. Er steht im
  Webclient bei den Spielern neben deinem Namen.
- **Randmax64:** `J`, wenn die Planeten-Automatik laufen soll (siehe Schritt
  6), sonst `N`. Das lässt sich später ändern.

Das Spiel steht jetzt in der Liste. Mit seiner Nummer (z. B. `1`, Enter) öffnest
du das **Spielmenü**.

### 4. Anmelden (einmal pro Spiel)

Im Spielmenü `L` und Enter, dann Benutzername und Passwort von planets.nu
eingeben. **Achtung:** Das Passwort ist beim Tippen zu sehen. Die Suite merkt
sich danach nur einen Zugangsschlüssel im Spielordner (`c2nu.ini`) – diese
Datei gibst du nie weiter.

### 5. Zug holen

`G` und Enter macht alles der Reihe nach: holen, Planeten-Automatik, VPA64
starten, hochladen. Für den ersten Zug lohnt es sich, die Schritte einzeln zu
gehen: `H` holt nur den Zug. Die Suite legt vorher eine Sicherung an und meldet,
welcher Zug geholt wurde.

### 6. Optimieren (wenn du willst)

`R` lässt Randgen64 und Randmax64 laufen. Sie setzen auf allen deinen Planeten
Steuern (so, dass die Bevölkerung wächst und zufrieden bleibt), bauen Fabriken,
Minen und Abwehr und würfeln neue Friendly Codes. Die Regeln dafür stehen in
`randmax.ini`; `[E]` öffnet sie im Einstellungs-Editor, mit einer Erklärung zu
jeder Einstellung. Alles, was die Automatik macht, kannst du in VPA64 danach
von Hand ändern.

### 7. Spielen

`V` startet VPA64. Am Anfang siehst du die Karte. Die wichtigsten Tasten stehen
oben in der Vergleichstabelle; `F1` zeigt in jedem Bildschirm die Hilfe.

Ein guter erster Zug:

1. `Umschalt+F11` – was ist noch zu tun?
2. Planeten durchgehen (`F7`): Steuern (`t`), Gebäude (`a`, `m`, `d`).
3. Sternenbasis: `b`, `b` – ein Schiff bauen.
4. Schiffe durchgehen (`F8`): Ziel (`Leertaste`, `Strg+Enter`), Warp (`w`),
   Mission (`m`).
5. `F3` – die Nachrichten des Zugs lesen.
6. `Alt+X` – VPA64 beenden, der Zug wird gespeichert.

### 8. Abgeben

Zurück in der Suite lädt die Suite den Zug sofort hoch (nach `V` immer; `U`
macht es auch einzeln). Er ist damit auf planets.nu
gespeichert, aber noch **nicht fertig gemeldet** – du kannst ihn weiter ändern.
Wenn du fertig bist: `T` meldet „Zug fertig“ (wie der Knopf im Webclient).
Danach geht es zurück zur Spieleliste.

### 9. Der nächste Zug

Lass die Suite einfach offen: Sobald planets.nu den nächsten Zug gerechnet hat,
wird die Zeile des Spiels **grün**, und ein Ton erklingt. Dann wieder `G`.

---

## Einstellungen

Alle Einstellungen änderst du in der Suite, ohne Texteditor:

| Taste | Wo | Was |
|---|---|---|
| `[P]` | Spieleliste | Einstellungen der Suite (Ordner, Programme, Vollbild, Sprache) |
| `[P]` | Spielmenü | die Angaben dieses Spiels |
| `[E]` | Spielmenü | `randmax.ini`: Regeln der Planeten-Automatik |
| `[O]` | Spielmenü | VPA64: Farben, Bedienung, Zusätze, Liste der häufigen Fehler |

Im Editor wählst du mit ↑↓ eine Einstellung; daneben oder darunter steht, was
sie bewirkt und was sich im Spiel ändert. `Enter` ändert den Wert (Ein/Aus
schaltet direkt um, bei Auswahlen erscheint eine Liste), `Entf` setzt die
Vorgabe, `F1` zeigt die ganze Hilfe, `F2` erklärt die Datei, `S` speichert,
`Esc` beendet (mit Rückfrage, wenn etwas geändert ist). `X` öffnet die Datei im
normalen Texteditor. `+` und `-` vergrößern oder verkleinern die Schrift.

Die Spieleliste und die Menüs laufen in einem normalen Fenster; die Anleitung
und der Editor machen das Fenster für sich bildschirmgroß und geben es danach
zurück. Im **Windows Terminal** (unter Windows 11 die übliche Konsole) geht das
nicht – dort macht `F11` das Fenster bildschirmgroß (noch einmal `F11` wieder
klein), und `Strg` + `+` / `Strg` + `-` ändern die Schrift. Die Anleitung und der
Editor zeigen das unten in der Tastenzeile an.

Der Editor ändert in der Datei immer nur den einen Wert; deine eigenen
Bemerkungen bleiben stehen. Vor dem ersten Speichern legt er eine Kopie der
alten Datei an (`….suite-bak`).

---

## Hilfe bei Problemen

- **Das Fenster ist zu klein oder die Schrift zu groß:** `Alt+Enter` für
  Vollbild, oder die Fenstergröße mit der Maus ändern.
- **„perl.exe nicht gefunden“ oder Fehler beim Holen:** Ist das Perl-ZIP in
  denselben Ordner ausgepackt? `[C]` prüft es.
- **Anmeldung klappt nicht:** `[L]` noch einmal; Benutzername wie auf
  planets.nu, Groß- und Kleinschreibung beachten.
- **Im Webclient etwas geändert:** Zug neu holen (`[H]`), bevor du in VPA64
  weiterspielst.
- **Ein Zug ist schiefgegangen:** Im Spielordner unter `ARCH` liegt vor jedem
  Holen eine ZIP-Sicherung.
- **Fehlende alte Züge:** `[#]` im Spielmenü holt gehostete, aber nie geholte
  Züge nach.

---

## Für Fortgeschrittene

### Inhalt des Pakets

```
vpa64suite.exe            die Verwaltung (Konsolenprogramm)
vpa64suite-gui.exe        die Verwaltung als Fenster-Programm (Godot, Vorschau)
LIESMICH.md, README.md    diese Anleitung, deutsch und englisch
help\                     Erklärungen aller Einstellungen für den Editor
VPA64SUITE.INI.beispiel   Vorlage der Einstellungen (englisch: .example)
vpa64\                    VPA64 4.1.60 mit Hilfe- und Nachrichtendateien
perl\                     verkleinertes Strawberry Perl 5.40.2.2 für die beiden Skripte
                          (eigenes ZIP VPA64-Suite-Perl-5.40.2.2.zip, in denselben Ordner auspacken)
randmax64\                Randmax64 3.7 (mit planets.nu-Erkennung)
randgen64\                Randgen64 2.4 (pflegt die Planetenzeilen der randmax.ini, läuft vor Randmax64)
c2nu\                     c2nu.pl 0.4.37 (für VPA64 erweitert), c2connect.pl 0.3.7 (entpackt ohne gzip)
games\                    hier liegen die Spielverzeichnisse (nicht im Repository)
src\suite\                Quellcode der Verwaltung
src\suite-godot\          Quellcode der Fenster-Suite (Godot 4.3)
src\vpa64\                Quellcode und Bauumgebung von VPA64
src\randmax64\            Quellcode von Randmax64
src\randgen64\            Quellcode von Randgen64, mit dem C++-Original
docs\ENTWURF.md           Aufbau, Abläufe, offene Punkte
```

Die Begleittexte gibt es deutsch (`LIESMICH…`) und englisch (`README…`).

**RESOURCE.PLN** (Schiffs- und Planetenbilder, vom VPA-Team neu gezeichnet und
mit VPA unter der MPL veröffentlicht) liegt in `vpa64\`, neben `vpa64.exe`.
Ohne sie startet VPA64 nicht. Eine eigene RESOURCE.PLN kann sie ersetzen.

### Andere Server

| Host | Holen | Hochladen | Werkzeug |
|---|---|---|---|
| planets.nu (`NU`) | `c2nu.pl unpack <Spielnummer>` | `c2nu.pl maketurn` | Perl |
| PlanetsCentral (`PCC`) | `c2connect.pl rst <Pfad> <Spieler>` | `c2connect.pl trn <Spieler>` | Perl |
| Ergebnisdatei (`FILE`) | RST aus einem Eingangsordner | TRN in einen Ausgangsordner | – |


### Wo VPA64 Dateien sucht

Gemeinsame Dateien (`PLANET.NM`, `RACE.NM`, `STORM.NM`, `BEAMSPEC.DAT`,
`TORPSPEC.DAT`, `ENGSPEC.DAT`, `HULLSPEC.DAT`, `TRUEHULL.DAT`, `RESOURCE.PLN`)
sucht VPA64 ab 4.0.16 in dieser Reihenfolge: Spielverzeichnis, aktuelles
Verzeichnis, `vpa64\`, Hauptordner der Suite. Die Standarddateien aus dem alten
VGA-Planets-Hauptordner können also einmal in den Hauptordner der Suite kopiert
werden und gelten dann für alle Spiele, die keine eigenen haben. Bei planets.nu
schreibt `c2nu.pl` die Dateien bei jedem Holen selbst ins Spielverzeichnis.

`randmax64\randmax.ini.beispiel` ist ein Vorschlag für die randmax.ini eines
neuen planets.nu-Spiels; die Suite legt sie beim ersten Lauf von Randgen64 von
selbst an.

### Neu mit VPA64 4.1.60

- Hyperjump-Schiff: Warpbrunnen-Punkte sofort hellblau, sobald es gewählt ist.

### Neu mit VPA64 4.1.59

- Große Netze: rote Räumpunkte bis 1 ly im Netz; normale Minenfelder mit
  derselben Auswahl (dunkelgrau, bleibt beim Zoomen).

### Neu mit VPA64 4.1.58

- Räumpunkte nach der Hostreihenfolge von planets.nu (Zerfall und Treffer
  richtig berücksichtigt); Punkte mit Kurs durch ein fremdes Minenfeld
  fallen weg; hellcyan = zwei Felder auf einmal; Angaben rechts im
  Infofeld (siehe vpa64\LIESMICH.txt).

### Neu mit VPA64 4.1.57

- `Alt+E` richtet sich nach dem Mauszeiger: in einem fremden Netz die
  Auswahl der Räumpunkte (mit Zoom und Entfernung), in einem fremden
  Minenfeld der gefahrlose Räumring in Hellblau, sonst die Fluchtpunkte.
  `Alt+W` ist entfallen (siehe vpa64\LIESMICH.txt).

### Neu: Fenster-Suite 0.42

- `vpa64suite-gui.exe`, siehe oben „Neu: die Fenster-Suite“.
- Die exe trägt jetzt das VPA64-Symbol und Versionsangaben.
- Schritt 3 startet VPA64 in einem eigenen Fenster (vorher lief es unsichtbar ohne Konsole und beendete sich sofort); Schalter wie `/FF` werden unverändert übergeben. Beendet sich VPA64 gleich wieder, bleibt sein Fenster mit der Meldung offen und es wird nicht hochgeladen.

### Neu in 0.37

- Nach `[V]` (VPA64 spielen) lädt die Suite den Zug immer gleich hoch, wie
  mit `[U]`. Kein vergessenes Hochladen mehr.

### Neu in 0.36 (mit VPA64 4.1.56)

- VPA64 4.1.56: Super-Refit-Vorschau lässt die Teile eines gleichzeitigen
  Neubaus aus; Kampfsimulator zeigt das Ergebnis sofort (V = als Film).

- VPA64 4.1.55: Simulation nur noch mit `Alt+S` starten; `Alt+W` und Klicks
  neben Netz-Räumpunkten wählen den Punkt so, dass das Schiff ihn wirklich
  erreicht (siehe vpa64\LIESMICH.txt).

- `[I]` (Spiele aus einer `VGAPSUIT.INI` übernehmen) ist entfallen.

### Neu in 0.35

- Windows Terminal wird jetzt auch erkannt, wenn die Suite über eine
  Verknüpfung startet (dann fehlt die Kennung `WT_SESSION`). Bisher hielt sie
  das Terminal in diesem Fall für die klassische Konsole und berechnete die
  Größe falsch: die Anzeige war verschoben und grau.

### Neu in 0.34

- Windows Terminal: Anleitung und Editor erscheinen gleich richtig in der
  Größe des Fensters (in 0.32/0.33 war die Anzeige dort verschoben, bis man
  zweimal `F11` drückte). Vollbild und Schriftgröße macht dort das Terminal
  selbst: `F11` und `Strg` + `+`/`-`; die Tastenzeile unten sagt es.

### Neu in 0.32

- Die Suite startet in einem normalen Fenster; nur die Anleitung und der
  Einstellungs-Editor machen es bildschirmgroß.
- `+`/`-` in Anleitung und Editor: größere oder kleinere Schrift (gemerkt in
  `[Global] FontSize`).
- Während die Suite auf planets.nu wartet, zeigt eine Punktreihe
  („Bitte warten, der Server antwortet ......“), dass gearbeitet wird.
- VPA64 4.1.54: Das Mausrad zoomt die Karte (wie `Tab`/`Umschalt+Tab`), ein
  Schritt je Raste und höchstens einer alle 0,35 Sekunden; es hält bei der
  nächsten Stufe bzw. der ganzen Karte an, statt herumzuspringen.

### Neu in 0.31

- Deutsch und Englisch: Sprache beim ersten Start wählen, `[L]` wechselt.
  Alle Begleittexte gibt es zusätzlich englisch.
- Diese Anleitung in einer eigenen Anzeige (`[H]`, im Spielmenü `[?]`), mit
  dem neuen Abschnitt für Umsteiger von planets.nu.
- Einstellungs-Editor mit Hilfe zu jeder Einstellung für `VPA64SUITE.INI`
  (`[P]`), `randmax.ini` (`[E]`), `VPA64.INI`, `VPA64ADDON.INI` und
  `VPA64CM<Spieler>.INI` (`[O]`). Die Erklärungen liegen in `help\*.cat` und
  sollen später auch eine Windows-App bedienen.
- Ja/Nein-Fragen verstehen `J` und `Y`.

### Neu in 0.30

- `[S] Statistik`: wer vorn lag, entscheiden die Plätze, wenn beide einen haben; ausgestiegen steht nur noch als Hinweis dabei.

### Neu in 0.29

- `[S] Statistik` in der Spieleliste: mit welchen Mitspielern der laufenden planets.nu-Spiele du schon gespielt hast – Jahr, Spiel, Rassen, Plätze, wer vorn lag, dazu die Bilanz. Die Daten kommen mit den Spielerprofilen (c2nu `players`); auf Wunsch holt `[S]` sie für alle Spiele neu.

### Neu in 0.28

- Neue Nachrichten der Mitspieler stehen gleich unter der Spieleliste (je bis zu drei Zeilen, ganz mit `[M]`); sie bleiben „neu“, bis sie mit `[M]` oder in VPA64 gelesen sind.

### Neu in 0.27

- Spiel löschen mit `[A]`: ohne weitere Rückfragen – das Spielverzeichnis wird vorher vollständig als ZIP nach `games\old games` gesichert (von dort wiederherstellbar), dann gelöscht.

### Neu in 0.26

- `[#]` legt vor dem Nachholen und nach jedem geholten Zug eine Sicherung in `ARCH` an (`zug…-nachgeholt-17.zip` usw.), damit sich nachvollziehen lässt, was c2nu bei jedem Zug geliefert hat. Schickt planets.nu statt des alten Zugs den aktuellen (manche Spiele behalten keine alten Züge), fragt es: überschreiben und einlesen oder abbrechen (dann bleibt alles, wie es war).

### Neu in 0.25

- `[#]` holt fehlende Züge nach (gehostet, aber nie geholt): jeder Zug wird geholt und VPA64 im Stapelbetrieb (`/B`) eingelesen, der älteste zuerst, zum Schluss wieder der aktuelle.

### Neu in 0.24

- Spielerprofile der Mitspieler (planets.nu): werden beim ersten Holen eines Zugs einmal geholt, mit `[I]` jederzeit neu. Anzeige in VPA64 unter Alt-D, Taste P.

### Neu in 0.23

- `VPA64NU.INI` wird einmal neu geschrieben, damit VPA64 alle Rümpfe jeder Rasse, die Namen der Spieler und das Tarnen der Rümpfe kennt (c2nu 0.4.31).

### Neu in 0.21

- `[O]` bearbeitet die Einstellungen von VPA64: `VPA64.INI`, `VPA64ADDON.INI` und die Fehlerliste `VPA64CM<Spieler>.INI` (in VPA64 waren das Ctrl-O, Ctrl-U, Ctrl-W).
- Nach `[T]` geht es zurück zur Spieleliste, wenn der Zug fertig gemeldet ist.
- `VPA64NU.INI` wird einmal neu geschrieben, damit VPA64 die Sonderfähigkeiten der Rümpfe kennt.

### Neu in 0.20

- `[M]` im Spielmenü zeigt die Nachrichten der Mitspieler, ohne VPA64 zu starten: neue gelb mit „NEU“, dazu die letzten 15; `[A]` zeigt alle, `[D]` alle ohne die Meldungen des diplomatischen Rats. Danach gelten sie als gelesen. Antworten weiter in VPA64 mit Alt-D, dann Enter auf dem Spieler.
- Status eines Spiels: „gespielt“ (hochgeladen, noch nicht fertig gemeldet), „fertig“ (mit `[T]` fertig gemeldet), „geaendert“ bzw. „geaendert-fertig“ (nach `[V]` noch nicht hochgeladen). Nach `[V]` lädt die Suite nicht von selbst hoch, sondern sagt, dass `[U]` nötig ist. War der Zug schon fertig gemeldet, meldet `[U]` ihn danach wieder fertig, sonst kommt der Hinweis auf `[T]`.
- `[T]` meldet den Zug zuerst nur fertig (c2nu `ready`) und versucht dann, den Host zu starten. Lehnt der Server das ab (darf meist nur der Spielleiter), bleibt der Zug trotzdem fertig gemeldet.
- `[K]` startet Kecupos Kampfsimulator, wenn er neben `vpa64suite.exe` liegt (`Planets VCR Sim.exe` mit der `.pck` daneben, oder `Planets.VCR.Sim.exe`). Bei planets.nu-Spielen bekommt er `c2rst.txt` des Spiels (`-- --turn-file=…`) und zeigt die Kämpfe des Zugs mit den Waffen- und Rumpfdaten des Spiels. Die Suite wartet nicht darauf.
- Spielmenü neu geordnet: `[H]`/`[R]` und `[V]`/`[U]` in je einer Zeile, Leerzeilen zwischen den Gruppen.
- c2nu 0.4.27: In VPA64 erschienen wachsende Ionenstürme als „weakening“ (planets.nu meldet das Wachsen umgekehrt). Neuer Befehl `ready`.

### Neu in 0.19

- Die Zugprüfung fragt auch nach Nachrichten der Mitspieler. Die Übersicht zeigt „NEUE NACHRICHT“ oder „NEU: Zug n +Msg“, mit Ton und Blinken wie bei einem neuen Zug. Gelesen werden sie in VPA64 mit Alt-D, dann Enter auf dem Spieler; dafür muss der Zug nicht neu geholt werden. Als gelesen gilt eine Nachricht, sobald VPA64 für das Spiel gestartet wurde (Datei `VPA64CHAT.SEEN` im Spielverzeichnis). Gegen den echten Server noch nicht geprüft.
- Schlägt das Hochladen fehl, meldet die Suite das jetzt (c2nu 0.4.24).

### Neu in 0.18

- Randmax64 wird immer mit `-p<Spieler>` aufgerufen, wenn die `RandmaxOptions` kein eigenes `-p` nennen. Ohne `-p` bearbeitete Randmax in planets.nu-Spielen auch nur gesehene fremde Planeten und brach mit „Runtime error 207“ ab.
- Bricht Randmax64 ab, sagt die Suite das deutlich.
- `[G]`: Pause vor dem Start von VPA64, damit die Ausgaben von Holen, Randgen64 und Randmax64 lesbar bleiben.

### Neu in 0.17

- Vor Randgen64: Hat das Spiel noch keine `randmax.ini`, legt die Suite sie aus `randmax64/randmax.ini.beispiel` an (Föderation: `ctr 200`/`ntr 200`, Cyborg: `mnt 20`/`bag` werden nach der Rasse des Spiels eingeschaltet). Eine vorhandene `randmax.ini` wird nie angefasst.
- Randgen64 läuft mit `-s5`, wenn die `RandgenOptions` des Spiels kein eigenes `-s` nennen.

### Neu in 0.15

- `[D]` in der Übersicht löscht ein Spiel: entweder nur aus der Liste (alle Dateien bleiben) oder samt Spielverzeichnis. Das Verzeichnis wird erst gelöscht, wenn sein Name eingetippt wurde, und vorher auf Wunsch als ZIP nach `<GamesDir>\_geloescht` gesichert (mit den Zugangsdateien, nicht weitergeben). Gelöscht wird nur ein eigenes Verzeichnis unterhalb des Spieleordners, das kein anderes Spiel benutzt. In `VPA64SUITE.INI` verschwinden nur die Kopfzeile und die Einträge des Abschnitts; Bemerkungen darüber bleiben stehen.
- Die Übersicht fragt planets.nu beim Start und dann alle `AutoCheckMinutes` Minuten (Vorgabe 10, 0 = nie), ob ein neuer Zug bereitliegt. Dann wird die Zeile grün, der Status heißt „NEU: Zug n“, es gibt einen Signalton und das Fenster blinkt in der Taskleiste. `[A]` fragt sofort. Gefragt wird nur für Spiele mit `Host=NU`, in deren Verzeichnis schon angemeldet wurde.

`VPA64SUITE.INI.beispiel` ist die Vorlage mit einer Bemerkung zu jeder Zeile
(Bedeutung und mögliche Werte). Beim ersten Start wird daraus `VPA64SUITE.INI`.
Danach ändert die Suite darin nur einzelne Werte (Status, Count, neue Spiele,
die Sprache); alle anderen Zeilen und eigene Bemerkungen bleiben unverändert.

### Stand

Entwurf. Geprüft ist unter Wine: Menüs, Übernahme der `VGAPSUIT.INI`,
Zeit bis zum nächsten Hostlauf, ZIP-Sicherung, Start von Randmax64, die
zusammengesetzten Befehlszeilen, der Start beider Skripte mit dem beiliegenden
Perl (Hilfeausgabe, eine TLS-Verbindung) und VPA64 mit den gemeinsamen Dateien
im Hauptordner, dazu in 0.31 die Anzeige der Anleitung und der
Einstellungs-Editor.

Die ZIP-Sicherungen in `<Spiel>\ARCH` sind vollständig, also mit `c2nu.ini` bzw.
`c2connect.ini` (Zugangsdaten). Sie sind für den eigenen Rechner gedacht; mit
`BackupKeyFiles=0` bleiben diese Dateien draußen. **Nicht** geprüft: der echte
Abruf und das Hochladen über Perl, weder bei planets.nu noch bei PlanetsCentral,
und der Lauf auf einem echten Windows.

## Autoren

- VPA: (c) 1993-98 Alex V. Ivlev, 2002-23 VPA Team.
- Randmax: Steffen Pietsch und Thomas Voigt; V3.4 für planets.nu: Quapla.
- Randgen: Thomas Voigt, V1.4.11 Hantig Dacian.
- c2nu.pl, c2connect.pl: Stefan Reuther.
- 64-Bit-Neufassung 2026 (VPA64, Randmax64, VPA64 Suite, Erweiterung für
  planets.nu): Steffen Frey und Claude.ai.

## Lizenzen

Das Paket steht unter der **Mozilla Public License 2.0** (Datei `LICENSE`);
zwei Teile behalten die Lizenz ihrer Autoren. Einzelheiten: `LICENSES.md`.

- VPA64, VPA64 Suite, Randmax64: MPL 2.0. VPA 3.83a stand unter der MPL 1.1,
  die die Nutzung unter einer späteren Fassung erlaubt. Für Randmax haben die
  Autoren (Steffen Pietsch, Thomas Voigt) keine Lizenz angegeben; Randmax64
  veröffentlicht der heutige Betreuer unter der MPL 2.0.
- Randgen/Randgen64: GPL Version 2 (`randgen64/COPYING`) – bleibt GPL.
- c2nu.pl, c2connect.pl: MIT-Lizenz, (c) Stefan Reuther (`c2nu/LICENSE-c2nu.txt`).
- Perl: Artistic License/GPL, OpenSSL: Apache 2.0 (`perl/licenses/`).
