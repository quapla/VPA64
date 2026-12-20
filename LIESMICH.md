# VPA64 Suite 0.41 · Fenster-Suite 0.54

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

- Links stehen deine Spiele (mit deiner Rasse, z. B. „(FED)“), ein Klick wählt eines. Neue Züge und Nachrichten
  erscheinen dort von selbst.
- Rechts die fünf Schritte als Knöpfe: **1 · Zug holen**, **2 · Planeten
  optimieren**, **3 · Spielen und hochladen**,
  **4 · Hochladen**, **5 · Zug fertig melden** – oder **Alles der Reihe nach**.
  Ein Balken zeigt, dass gearbeitet wird; darunter steht, was die Programme
  melden.
- **Neues Spiel** fragt gleich nach dem Zugang: entweder Benutzername und
  Passwort (das Passwort ist nicht zu sehen und wird nicht gespeichert) oder
  „Zugang aus … übernehmen“ – alle planets.nu-Spiele desselben Kontos haben
  denselben Zugang.
- **An-/Ummelden** (bei planets.nu- und PlanetsCentral-Spielen immer da)
  meldet ein Spiel jederzeit neu an oder wechselt das Konto: Benutzername und
  Passwort, bei planets.nu auch „Zugang aus … übernehmen“. Klappt die
  Anmeldung nicht, bleibt der alte Zugang.
- **Hilfen …** (links unten) öffnet deine Sammlung von Hilfedateien – siehe
  „Hilfen“ unter Einstellungen.
- **Aus der Liste nehmen** fragt: **Archivieren** (ZIP nach `old games` im
  Spieleordner bzw. nach `OldGamesDir`, dann wird der Spielordner gelöscht),
  **Löschen** (ohne Sicherung, mit zweiter Rückfrage), **Nur aus der Liste**
  oder **Abbrechen**.
- **Einstellungen**, **Spiel-Einstellungen**, **randmax.ini** und
  **VPA64-Einstellungen** öffnen den Einstellungs-Editor mit Hilfe zu jedem
  Wert, **Anleitung** (oder `F1`) diese Anleitung.
- `Strg` + `+`/`-` (oder `Strg` + Mausrad) macht alles größer oder kleiner.

Noch nicht in der Fenster-Suite: Statistik und den Kampfsimulator starten –
dafür die bisherige `vpa64suite.exe`.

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
| Ziel auf der Karte anklicken | `Leertaste`, mit der Maus zum Ziel, `Strg+Enter` oder Maus-Doppelklick |
| Warp-Regler | `w` |
| Mission wählen | `m` (beim Schiff) |
| Primärfeind | `e` |
| Fracht zwischen zwei Schiffen | `t` (beim Schiff) |
| Ladung auf den Planeten abladen | `u` alles, `c` Auswahl (beim Schiff) |
| Steuern einstellen | `t` (beim Planeten), `Strg+T` rechnet vor |
| Fabriken, Minen, Abwehr bauen | `a`, `m`, `d` (beim Planeten) |
| Friendly Code | `f` (Schiff oder Planet) |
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
- **In die Zukunft planen:** `+` im echten Zug fragt, ob der nächste Zug
  probeweise durchgespielt werden soll (Simulation, `Y`); darin geht `+` einen Zug weiter, `-` zurück, `=` wieder zum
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

Gleich danach geht es um den Zugang (Schritt 4). Dann steht das Spiel in der
Liste. Mit seiner Nummer (z. B. `1`, Enter) öffnest du das **Spielmenü**.

### 4. Anmelden (einmal pro Spiel)

Hast du schon ein anderes planets.nu-Spiel in der Liste, bietet die Suite an,
dessen Zugang zu übernehmen – Nummer eingeben, fertig. Sonst fragt sie gleich
nach Benutzername und Passwort von planets.nu (bzw. PlanetsCentral). Das
Passwort ist beim Tippen nicht zu sehen und wird nicht gespeichert. Die Suite
merkt sich danach nur einen Zugangsschlüssel im Spielordner (`c2nu.ini` bzw.
`c2connect.ini`) – diese Datei gibst du nie weiter.

Neu anmelden oder das Konto wechseln geht jederzeit im Spielmenü mit `[L]`
**An-/Ummelden** (Fenster-Suite: Knopf **An-/Ummelden**). Bei planets.nu kann
man dort auch den Zugang eines anderen Spiels übernehmen. Schlägt die
Anmeldung fehl, bleibt der alte Zugang erhalten.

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

### Hilfen (früher Alt-F1 in VPA)

Deine Sammlung von Hilfedateien (Regeln, Tabellen, Webseiten) steht jetzt in
der Suite: `[F]` in der Spieleliste bzw. **Hilfen …** in der Fenster-Suite
zeigt die Liste, eine Nummer bzw. ein Klick öffnet die Datei. **Hilfe
hinzufügen** (`[+]`) trägt eine Datei ein, **Hilfen bearbeiten** (`[E]`) öffnet
den Einstellungs-Editor. In `VPA64SUITE.INI` sieht das so aus:

```
[Helps]
Count=2
Help1=Teleport|vpa64\Help\Teleport.txt
Help2=Regeln|https://planets.nu/...
```

Pfade gelten relativ zum Ordner der Suite. Geöffnet wird mit dem Programm, das
Windows für die Dateiart vorsieht, oder mit `HelpViewer=` im Abschnitt
`[Global]`. Gibt es noch keinen Abschnitt `[Helps]`, übernimmt die Suite beim
ersten Aufruf die Einträge aus `VPA64HELP.INI` bzw. `VPAHELP.INI` im Ordner von
VPA64.

---

## Hilfe bei Problemen

- **Das Fenster ist zu klein oder die Schrift zu groß:** `Alt+Enter` für
  Vollbild, oder die Fenstergröße mit der Maus ändern.
- **„perl.exe nicht gefunden“ oder Fehler beim Holen:** Ist das Perl-ZIP in
  denselben Ordner ausgepackt? `[C]` prüft es.
- **Anmeldung klappt nicht:** `[L]` noch einmal; Benutzername wie auf
  planets.nu bzw. PlanetsCentral, Groß- und Kleinschreibung beachten.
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
vpa64\                    VPA64 4.1.72 mit Hilfe- und Nachrichtendateien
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

Bei PlanetsCentral ist die „Spielnummer“ der Pfad des Spiels auf dem Server,
z. B. `u/quapla/northstar20` (so zeigt ihn „Spieleliste vom Server“). Steht dort
nur die Nummer oder der Name, sucht die Suite den Pfad beim ersten Holen selbst
und speichert ihn. Bei Ergebnisdateien ist `Up-Down` im Hauptordner der
voreingestellte Ein- und Ausgangsordner; er wird bei Bedarf angelegt.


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

### Vorlagen und Sicherungen

`VPA64SUITE.INI.beispiel` ist die Vorlage mit einer Bemerkung zu jeder Zeile
(Bedeutung und mögliche Werte). Beim ersten Start wird daraus `VPA64SUITE.INI`.
Danach ändert die Suite darin nur einzelne Werte (Status, Count, neue Spiele,
die Sprache); alle anderen Zeilen und eigene Bemerkungen bleiben unverändert.

Die ZIP-Sicherungen in `<Spiel>\ARCH` sind vollständig, also mit `c2nu.ini` bzw.
`c2connect.ini` (Zugangsdaten). Sie sind für den eigenen Rechner gedacht; mit
`BackupKeyFiles=0` bleiben diese Dateien draußen.

---

## Was in VPA64 neu ist

Was sich in VPA64 selbst geändert hat, das Neueste zuerst. Ausführlich steht
alles in `vpa64\LIESMICH.txt`.

### 4.1.72

- Gespeicherte Züge auch mit `Alt+F2` (F11 kann das Fenster umschalten).
- `Alt+F1`: Die Hilfedateien stehen jetzt in der Suite („Hilfen“).
- `Alt+D`: neue Nachricht höchstens 15 Zeilen, die alten bleiben darüber sichtbar.
- `Alt+E` (Fluchtpunkte): Zoom mit Tab/Mausrad, Klick wählt.
- Startbildschirm mit „(c) 2026“.

### 4.1.71

- **PHost-Kampf eingebaut:** Kampfaufzeichnungen von PHost-Spielen laufen in
  VPA64 selbst ab, PVCR.EXE ist nicht mehr nötig. Kampfsimulator (`F5`),
  Kampfstatistik und die Kampfprognose der Simulation rechnen bei PHost mit
  den PHost-Regeln und `pconfig.src`.
- **Ionenstürme bei THost und PHost** nach den Host-Regeln (Geschwindigkeit,
  Kurswechsel); S-Drag, `Alt+I`, Simulation und Karte prüfen gleich; `Alt+O`
  zeigt 1 und 2 Züge voraus. planets.nu bleibt wie bisher.
- **PHost-Reparaturberichte** werden je Zug gespeichert und in `F3` als
  „HOST REPORTS“ gezeigt.
- **Datenbanken von VPA-Linux** werden beim ersten Start übernommen.
- **Russische Hilfe** vollständig und aktuell, mit kyrillischer Schrift;
  einschalten mit `HelpFile = VPA64_RUS.HLP` in der VPA64.INI.
- **Fehlerbehebungen** aus VPA-Linux (Super Spy, Space Dock, Notspeichern,
  Abstürze, INI-Speichern, Ctrl-F10-Farben), Farben der
  PHost-Bauwarteschlange, Einstellung `StickyMouseRange`.

### 4.1.70

- **Slices** (`Shift+B`): Jeder Slice hat seinen eigenen Heimatwelt-Kreis,
  Standard 81 ly. In der Auswahl mit `Strg+L` steht „HW Circle: 81 ly“; `C`
  ändert ihn („Max. Distance“). Angeboten werden die Planeten in diesem Kreis.

### 4.1.69

- **Spielende:** Ist das Spiel aus (planets.nu meldet es, die Siegbedingung
  „alle Planeten“ ist erreicht oder – bei jedem Host – die anderen haben
  weder Planeten noch Schiffe mehr), zeigt VPA64 beim Start den Endstand,
  beim Sieg mit Pokal: „VICTORY IS YOURS!“. Die Suite zeigt das Spiel als
  „gewonnen!“ bzw. „beendet“.
- **Slices** (`Shift+B`): Jede Rasse steht nur noch bei einem Slice; von
  Hand vergebene Rassen und die eigene zuerst. Frachter zählen kaum noch.
  Der Name steht an seinem Kreis, der Zeiger auf dem Namen zeigt das Panel
  mit dem vollen Rumpfnamen.
- **Ctrl+L** (Heimatwelt eines Slices): alle Planeten im Umkreis von
  400 ly; Klick wählt, Doppelklick oder `Strg+Enter` setzt. Die Abfrage
  „Max. Distance“ kommt danach nicht mehr.
- **Kampfaufzeichnung:** Der Sprung führt zum eigenen Schiff, nicht mehr
  in den leeren Raum.

### 4.1.68

- **Super Refit** (Fed): Quantum-Torpedos (planets.nu) werden erkannt;
  vorher wurden die nächstbesten Rohre (z. B. Mark 1) angezeigt.

### 4.1.67

- **Behoben:** Absturz beim Start mit „Read past end of file“ (Fehler 217),
  sobald ein neuer Zug noch nicht in der Datenbank stand.
- **Simulation:** In Spielen ohne Supplies werden produzierte Supplies als
  MC geführt; es wird nichts mehr zum Laden angeboten.
- **Common Mistakes** (`Shift+F11`, Configure): Alle Prüfungen lassen sich
  abschalten, neu S-Seen, S-HypWell, S-Interd und P-Sweep; S-IonStorm
  schaltet jetzt wirklich die S-Drag-Gruppe.
- **Startbildschirm:** alle Texte zentriert, die ganze Versionsnummer
  unterstrichen, mit „64-bit rewrite 2026 by Steffen Frey“.

### 4.1.66

- **Start:** VPA64 beginnt wieder mit dem normalen Bildschirm. Rechts steht
  eine Zeile „Sim plan: Alt-S“ oder „Changes: Alt-S“: Sie sagt, ob du mit
  `Alt+S` den Plan der letzten Simulation oder die Änderungen seit dem Zug
  davor ansehen kannst. Die Seite öffnet sich nicht mehr von selbst.
- **NU-Tabelle** (`F10`, `N`): `+` und `-` blättern durch die Züge (jeder Zug
  wird ab jetzt in der Datenbank gespeichert). `Enter` öffnet die
  Nachrichtenseite (`Alt+D`) dieses Spielers, `P` seine Profilseite. Von
  `Alt+D` geht es mit `F10` oder `N` zurück zur NU-Tabelle (auf der
  Nachrichtenseite mit `F10`).
- **Eigene Nachrichten** (`Alt+D`) zeigen Datum und Uhrzeit, wenn bekannt
  (gesendete mit der Zeit des Sendens).
- **Heimatwelt-Scheiben** (`Umschalt+B`): Steht der Zeiger in einem
  Heimatwelt-Kreis, zeigt das Feld rechts die Scheibe, die Rasse (eigener
  Name, Kartenmarker, erstes oder am häufigsten gesehenes Schiff), die
  Heimatwelt (geschätzt oder festgelegt) und die Tasten. `Strg+K`: Namen
  rechts im Feld eintippen. `Strg+L`: die Heimatwelt aus den Planeten nach
  ihrem Abstand wählen (`Enter` setzt, `Entf` zurück zur Schätzung). Die Rasse
  einer Scheibe wird jetzt auch aus gesehenen fremden Schiffen geschätzt
  (frühester Zug, nächstes Schiff) und so gezeigt: „Lizards? T7 LCC“.
- **Datenbank:** Die Spielgeschichte bleibt in der Datenbank – die NU-Punkte
  jedes Zugs und die Arbeitsdateien des Zugs (Nachrichten der Spieler, Namen
  und Heimatwelten der Scheiben, Diplomatie, Notizen). Liegt nur die
  Datenbank in einem leeren Ordner, stellt VPA64 diese Dateien wieder her.
- Spielerseite: Das Datum der Profile steht oben unter dem Strich.
- Titelzeilen der Bildschirme: Der Strich unter dem Titel geht bis zum
  rechten Rand.
- Was VPA64 in sein eigenes Fenster schreibt, steht auch in `VPA64CON.LOG`
  (die Fenster-Suite zeigt es, während VPA64 läuft).

### 4.1.65

- Bauhof: `-` verkauft keine Teile mehr, die der Bauauftrag der Basis braucht.
- Kampfaufzeichnung (VCR): Der Sprung geht zum richtigen Objekt.
- Punkteseite: Bei „alle Planeten“ steht, wie viele noch fehlen.
- Karte: Die Räumpunkte der Netze erscheinen nur noch in der `Alt+E`-Auswahl.

### 4.1.64

- Prüfseite (`Alt+S`): zuerst Plan gegen echten Zug, dann die Änderungen seit
  dem Zug davor (Schiffe, Planeten, Minenfelder), auch ohne Simulation.
  `Enter` springt zum Objekt, `T` übernimmt die markierten Befehle.
- Kampfsimulator ohne Animation: `S` rechnet 1 bis 10000 Kämpfe und zeigt
  Durchschnittswerte.
- Baubildschirm: Hinweis, wenn das Schiffslimit erreicht ist.

### 4.1.63

- **Wichtig:** Seit 4.1.61 landete die Missionsnummer jedes geänderten Schiffs
  in seinem Molybdän; planets.nu lehnte solche Züge ab („Mol value does not
  match“). Behoben – betroffene Züge neu holen.
- `Alt+E` im Minenfeld: Punkte auch, wenn das Schiff selbst in einem Feld
  steht oder der Weg durch eines führt (nur Warnung); die Punkte aller Felder
  am Zeiger; `Strg+Enter` oder Doppelklick setzt.
- Hilfe (`F1`) wieder richtig; die Symbole der Schiffsliste auf eigener Seite.

### 4.1.62

- Aggregator Class Interdictor: `Alt+E` zeigt je Warp Radius, Massengrenze und
  wie viele fremde Schiffe das Feld festhielte; festgehaltene fremde Schiffe
  rot markiert; ein eigenes Schiff im fremden Feld wird gewarnt.
- Simulation: Das Feld hält auch dort Schiffe fest. `+` startet sie nur mit
  `y`, jede andere Taste bricht ab.
- Kein schwarzes Fenster mehr, während VPA64 rechnet; beim Start steht unten,
  was gerade geschieht.

### 4.1.61

- `Alt+E`: Punkte mit Kurs durch ein anderes fremdes Feld bleiben wählbar, mit
  Warnung und Vorhersage (weggeräumt, geschrumpft oder noch im Weg).
- Simulation: `+` im echten Zug fragt vor dem Start; `Alt+S` zeigt wieder die
  Auswertung.

### 4.1.60

- Hyperjump-Schiff: Die Warpbrunnen-Punkte werden sofort hellblau, sobald das
  Schiff gewählt ist.

### 4.1.59

- Große Netze: rote Räumpunkte bis 1 Lj im Netz, wenn es außen keinen gibt.
- `Alt+E` gilt auch für normale Minenfelder als Auswahl; das Infofeld nennt
  nur noch, was schiefgeht.

### 4.1.58

- Räumpunkte nach der Reihenfolge des planets.nu-Hosts (Zerfall und Treffer
  richtig berücksichtigt); Punkte mit Kurs durch ein fremdes Feld fallen weg;
  hellcyan = zwei Felder auf einmal; die Angaben stehen rechts im Infofeld.

### 4.1.57

- `Alt+E` richtet sich nach dem Mauszeiger: in einem fremden Netz die Auswahl
  der Räumpunkte, in einem fremden Minenfeld der gefahrlose Räumring, sonst
  die Fluchtpunkte. `Alt+W` ist entfallen.

### 4.1.56

- Super Refit: Die Vorschau lässt Teile aus, die ein gleichzeitiger Neubau
  an derselben Basis verbraucht.
- Kampfsimulator: Das Ergebnis steht sofort da, `V` zeigt den Kampf als Film.

### 4.1.55

- Netz-Räumpunkte werden gegen das Netz zur Ankunft des Schiffs geprüft (es
  schrumpft bis dahin).
- Die Simulation startet nicht mehr aus Versehen mit `+`.

### 4.1.54

- Das Mausrad zoomt die Karte, wie `Tab`/`Umschalt+Tab`.

### 4.1.52 – 4.1.53

- Bauschirm: Jede Sonderfähigkeit des Rumpfs hat einen Buchstaben, der eine
  kurze Hilfe öffnet, bei planets.nu mit dem Text von planets.nu (4.1.52);
  die Buchstaben sind grün wie die übrigen Tasten (4.1.53).

### 4.1.51

- Simulation genauer: Basisbefehle nach dem Flug (Tanken, Torpedos laden,
  Reparatur, Kapern), Schleppen über mehrere Züge, Treibstoffverbrauch.

### 4.1.50

- Basisbefehle: `?` in der Befehlsliste erklärt jeden Befehl.
- Simulation korrigiert: Fracht, Kolonisieren, Basisbefehle und mehr.

### 4.1.49

- Diplomatie (`Alt+D`): Ein gelber Briefumschlag zeigt neue Nachrichten eines
  Spielers.

### 4.1.48

- **Zukunftssimulation:** `+` rechnet den nächsten Zug mit deinen Befehlen
  voraus (T+1, T+2 …), `-` geht zurück, `=` zum echten Zug. Kämpfe werden
  geschätzt. Nichts davon wird gesendet.
- Abgleich (`Alt+S`): der echte Zug gegen den Plan; geplante Befehle lassen
  sich übernehmen.

### 4.1.47

- Umlaute in Spielernachrichten werden richtig angezeigt.
- Chat (`Alt+D`): mehrzeilig schreiben; `Strg+Enter` legt die Nachricht in den
  Postausgang.
- Hyperjump: Die Punkte, auf die ein Sprung zum Planeten gezogen wird, sind
  hellblau.

### 4.1.46

- Fluchtpunkte (`Alt+E`) als Auswahl auf der Karte: Pfeile wählen, `Enter`
  setzt.
- Hyperjump (planets.nu): Warnung, wenn der Sprung genau 3 Lj neben einem
  Planeten endet und nicht zu ihm gezogen wird.
- Ladedialog: Die Entwicklung der Kolonisten steht wieder da.

### 4.1.43 – 4.1.45

- Wer sieht wen nach den planets.nu-Regeln, mit Nebel und Tarnung (4.1.43).
- `Umschalt+B`: Sensor Sweep hellrot, Sweep-Kreis nur bei Mission Sensor Sweep
  (4.1.44); tatsächliche und mögliche Sweep-Ränder der eigenen Schiffe
  (4.1.45).

### 4.1.42

- `Alt+D`: Was du schreibst, wird eine normale ausgehende Nachricht (`F3`).
- Profilseite: „Played with you“ in festen Spalten.
- `Umschalt+B`: was die Gegner sehen (Scan und Sensor Sweep) und was du siehst;
  `Strg+K` benennt eine Heimatwelt-Scheibe.
- `Umschalt+F11`: neue Einträge S-Seen (eigenes Schiff in Sicht eines
  Gegners) und P-Sweep (eigener Planet kann auffallen).

### 4.1.41

- `Alt+D`: Wer schon mit dir gespielt hat, steht weiß; die Profilseite zeigt
  die gemeinsamen Spiele.
- `Umschalt+B`: Die Scheiben bekommen Rassen (aus Kartenmarkern oder den dort
  gesehenen Planeten).

### 4.1.40

- Neue Kartenebene `Umschalt+B` (planets.nu): Heimatwelt-Scheiben bei
  „Heimatwelten im Kreis“ – eine Schätzung für den Anfang und für
  Grenzverhandlungen.

### 4.1.38 – 4.1.39

- Diplomatie: Die eigene Zeile bleibt rechts leer (4.1.38).
- `F10` und `Alt+D` wechseln direkt ineinander (4.1.39).

### 4.1.37

- planets.nu: Nachrichten aus dem Postausgang (`F3`) werden beim Hochladen
  wirklich verschickt (vorher kamen sie nie an).
- Eigene gesendete Nachrichten bleiben in allen Zügen sichtbar.

### 4.1.36

- Punkteschirm (`F10`): Countdown der Siegbedingung.

### 4.1.35

- Diplomatie: Du hast selbst eine Zeile (öffentliche und eigene Nachrichten).
- Nachrichten erscheinen nur noch einmal, nach der Zeit geordnet.

### 4.1.34

- Spielerprofile: `Alt+D` zeigt eine Einschätzung jedes Mitspielers
  (1–5 Sterne), `P` seine Profilseite.

### 4.1.31 – 4.1.33

- Schiffe aller Rassen ansehen mit `Alt+B` (vorher `Umschalt+B`), nach
  Techstufe sortiert; bei planets.nu alle Rümpfe, die eine Rasse bauen darf.
- Die Rumpfzeile im Baubildschirm nennt auch „Cloak“.

### 4.1.30

- `Strg+O`, `Strg+U` und `Strg+W` gibt es in VPA64 nicht mehr; diese
  Einstellungen änderst du in der Suite mit `[O]`.
- Baubildschirm (planets.nu): die Sonderfähigkeiten des Rumpfs in Blau.
- Planetenfenster: Das Einkommen steht gelb, wenn der Planet schon das
  Höchste zahlt (5000 MC).
- Hilfe ergänzt; Bildschirmschoner nach 5 Minuten.

### 4.1.29

- Aggregator Class Interdictor (planets.nu): Feld auf der Karte, Warnungen am
  Schiff und in `Umschalt+F11`.
- Gehärtete Minen der Robots werden beim Räumen mit Jägern beachtet.
- Fluchtpunkte (`Alt+E`): einem Verfolger am selben Ort entkommen und ein
  Schleppen brechen.
- Neue Hilfeseite „Ship warnings“.

### 4.1.28

- Anzeigefehler in Planeten-, Fracht- und Schiffsanzeige behoben.

### 4.1.27

- Ionensturm-Drift wird vorausberechnet; `Alt+I` verschiebt den Wegpunkt
  gegen die Drift; Warnungen am Schiff und in `Umschalt+F11`.

### 4.1.26

- Absturz von `Umschalt+F11` in planets.nu-Spielen mit Ionenstürmen behoben.

### 4.1.25

- VPA64 findet seine Dateien auch, wenn die Suite in einem tiefen Ordner
  liegt; fehlt eine Datei, nennt es die durchsuchten Ordner.
- `RESOURCE.PLN` (Schiffs- und Planetenbilder) liegt bei.

### 4.1.24

- Punkteschirm: Hinweis auf die Taste `N`; eigene Hilfeseiten für NU-Tabelle,
  Diplomatie, Nachrichten und Vorteile.

### 4.1.23

- NU-Tabelle: Punktzahl, Sieg-Boni und das nächste Ziel; `A` zeigt die
  Vorteile jeder Rasse.

### 4.1.22

- Neue NU-Punktetabelle (`F10`, `N`).
- `Alt+D`, `Enter` auf einem Spieler: alle Nachrichten mit ihm; Nachrichten
  schreiben und eigene Notizen zu jedem Spieler.

### 4.1.21

- Neuer Diplomatieschirm (`Alt+D`, planets.nu): Beziehungen ansehen und
  anbieten.

### 4.1.20

- Punkteschirm (planets.nu): Fight or Fail und der Stand der Siegbedingung.

### 4.1.19

- Kampf (planets.nu): Gunboat-Staffeln kämpfen weiter, bis der letzte fällt;
  Schildgeneratoren im Simulator.

### 4.1.16 – 4.1.18

- Randmax-Zeile am Planeten: zeigt die Zeile der `randmax.ini` (4.1.16, „R+“
  ab 4.1.17); mit `K` änderst du sie und hältst sie fest („keep“) oder gibst
  sie der Automatik zurück (4.1.18).

### 4.1.15

- Kampf (planets.nu): die Kampfwerte des Hosts; aufgezeichnete Kämpfe laufen
  mit genau den Werten von planets.nu. Simulator: Faschisten, Staffeln und
  weitere planets.nu-Regeln.

### 4.1.14

- planets.nu: Strahlung der Sternhaufen, strahlungsgeschützte Basen, echte
  Wurmlöcher auf der Karte und Warnungen zur Mission „Enter Wormhole“.

### 4.1.10 – 4.1.13

- Trümmerscheiben lassen sich anklicken (4.1.10 bis 4.1.13).
- Schwarzes Loch: erlaubter Warp je Abstand im Infofeld (4.1.10).
- Quantum-Zeile im Bauschirm nur, wenn baubar (4.1.11); Regeln für amorphe
  Natives und Kristalle (4.1.11).
- Kleinere Anzeigefehler behoben (4.1.12, 4.1.13).

### 4.1.9

- Planetenvorhersage nach den planets.nu-Regeln (Natives im Nebel,
  Überbevölkerung, Planetoiden).

### 4.1.8

- Gelbe Zeile am Mauszeiger: Strahlung, Sichtweite im Nebel, Ringe des
  Schwarzen Lochs.

### 4.1.7

- Schwarze Löcher: Warnungen für Hyperjump, Chunnel, jeden Zug auf dem Weg
  und Minenlegen.

### 4.1.5 – 4.1.6

- Die Karte rollt am rechten Rand nicht mehr über dem Infofeld weiter;
  `Umschalt`, `Strg` und `Alt` werden sicher erkannt (4.1.5).
- Der Kreis eines angeklickten Nebels verschwindet wieder (4.1.6).

### 4.1.4

- planets.nu: Planetoiden haben keinen Warp-Well.

### 4.1.3

- Kampfsimulator an den planets.nu-Client angeglichen (Torpedotreffer,
  Fregatten, Trägerbonus, Web-Immunität).

### 4.1.1 – 4.1.2

- Sternkarte von planets.nu mit `Umschalt+K`: Sternhaufen, Nebel, Schwarze
  Löcher, Trümmerscheiben; Warnungen am Schiff; neue Einträge in
  `Umschalt+F11`; Regeln für Planetoiden.

### 4.1.0

- planets.nu: Quantum-Torpedos und -Rohre im Lager der Sternenbasis.
- Die Datenbank hat Version 8. Zurück zu VPA64 4.0.x geht es danach nicht
  mehr – vorher sichern.

### 4.0.29

- planets.nu: 11 Torpedoarten auf den Schiffen; Kampfsimulator mit den Regeln
  der Standard-Spiele; Hiss nur auf eigenen Rümpfen; Web-Immunität der
  Kristalle.

### 4.0.28

- planets.nu: Web-Minenfelder räumen, ohne getroffen zu werden (Punkte auf
  der Karte, Zeile am Schiff).

### 4.0.26 – 4.0.27

- Vorschau „Beam'd“ für alle Rassen, auch beim Entladen von Megacredits.
- Ladefeld richtig; die Zehnertastatur geht.

### 4.0.22 – 4.0.25

- Eigenes Programmsymbol (4.0.22, neu gezeichnet 4.0.25); Versionsnummern mit
  Punkt statt „a“ (4.0.25).
- Umlaut-Tasten und `AltGr`-Zeichen gehen (4.0.24).
- Vorschau im Schiffsfeld gleich beim Anwählen richtig (4.0.23).

### 4.0.20 – 4.0.21

- planets.nu: Host-Einstellungen kommen direkt aus den Spieldaten (4.0.20).
- Nach dem Beenden kommen keine verspäteten Tasten mehr an (4.0.21).

### 4.0.19

- Nicht gesehene Minenfelder erscheinen gealtert (geschätzt).

### 4.0.17 – 4.0.18

- Startzeile: „Rewrite (C) 2026 by Steffen Frey (Quapla)“ (4.0.17).
- Schalter `/FF`: Vollbild über den ganzen Bildschirm (4.0.18).

### 4.0.16

- Gemeinsame Dateien werden an vier Stellen gesucht (siehe oben „Wo VPA64
  Dateien sucht“).

### 4.0.13 – 4.0.15

- Vollbild mit `/FS` oder `/FI`, `Alt+Enter` wechselt jederzeit (4.0.13,
  4.0.15).
- Schnellere Kampfanimation, Ton über die Soundkarte, Kampfregeln von
  planets.nu (4.0.13).
- Die Karte rollt ruhiger (4.0.14); gehaltene Pfeiltasten verlieren das
  gewählte Objekt nicht mehr (4.0.15).

### 4.0.11 – 4.0.12

- planets.nu: Sondermissionen und Basisbefehle mit Namen; angeboten wird nur,
  was der planets.nu-Client auch anbietet.

### 4.0.8 – 4.0.10

- Schiffsbilder im Baubildschirm und in der Kampfaufzeichnung (4.0.10).
- Die Umwandlung alter Datenbanken bricht nicht mehr ab (4.0.9).
- planets.nu: Sondermissionen und Basisbefehle als Nummer eingeben (4.0.8).
- Die Karte rollt nicht mehr ungewollt (4.0.8, 4.0.10).

### 4.0.6 – 4.0.7

- Zwei Abstürze im Frachtfenster behoben (4.0.6).
- Großes Fenster: VPA64 startet so groß, wie es auf den Bildschirm passt;
  `/W` für das kleine Fenster (4.0.7).

### 4.0.5

- Alle Dateien heißen jetzt `VPA64…`; die Dateien des alten VPA werden einmal
  übernommen und nie verändert, beide kommen sich nicht in die Quere.

### 4.0.2 – 4.0.4

- Zwölf Rassen mit Horwasp, auch als Primärfeind wählbar (4.0.2, 4.0.4).
- Planeten bis 2047, 232 Rumpftypen, neues Datenbankformat mit einmaliger
  Umwandlung (4.0.3).

### 4.0.1

- Schiffsnummern bis 2047 statt 999.

### 4.0.0 (erster 64-Bit-Port)

- VPA64 ist die 64-Bit-Fassung des VGA Planets Assistant 3.x für Windows.
- Läuft auf aktuellem 64-Bit-Windows, ohne DOS-Emulator.
- Dieselben Spieldateien und dasselbe Datenbankformat wie bisher.
- Eigenes Fenster statt DOS-Bildschirm.
- Mehr Schiffe (siehe 4.0.1).
- Rewrite (C) 2026 by Steffen Frey (Quapla).

## Autoren

- **Rewrite (C) 2026 by Steffen Frey (Quapla)** – VPA64, Randmax64, VPA64
  Suite, Erweiterung für planets.nu. Steffen Frey (Quapla) betreut und
  entwickelt VPA seit [VPA 3.64 beta1](https://sourceforge.net/projects/vpa/files/VPA/VPA%203.64%20beta1/) vom 20.03.2011.
- VPA: (c) 1993-98 Alex V. Ivlev, 2002-23 VPA Team.
- Randmax: Steffen Pietsch und Thomas Voigt; V3.4 für planets.nu: Quapla.
- Randgen: Thomas Voigt, V1.4.11 Hantig Dacian.
- c2nu.pl, c2connect.pl: Stefan Reuther.
- PHost-Kampf (PCC2ng): Stefan Reuther & Mitwirkende; VPA-Linux: Pablo Romano Gómez.

## Lizenzen

Das Paket steht unter der **Mozilla Public License 2.0** (Datei `LICENSE`);
zwei Teile behalten die Lizenz ihrer Autoren. Einzelheiten: `LICENSES.md`.

- VPA64, VPA64 Suite, Randmax64: MPL 2.0. VPA 3.83a stand unter der MPL 1.1,
  die die Nutzung unter einer späteren Fassung erlaubt. Für Randmax haben die
  Autoren (Steffen Pietsch, Thomas Voigt) keine Lizenz angegeben; Randmax64
  veröffentlicht der heutige Betreuer unter der MPL 2.0.
- Randgen/Randgen64: GPL Version 2 (`randgen64/COPYING`) – bleibt GPL.
- PHost-Kampf in VPA64 (`pvcralg.pas`): PCC II License Terms (BSD-artig),
  (c) Stefan Reuther & Mitwirkende, aus PCC2ng über VPA-Linux
  (`src/vpa64/LICENSE-PCC2.txt`).
- Übernahmen aus VPA-Linux (Fehlerkorrekturen, Ionensturm-Regeln,
  Reparaturberichte, kyrillische Hilfeschrift): (c) 2026 Pablo Romano Gómez,
  MPL 2.0; jede Stelle ist im Quellcode mit dem Commit gekennzeichnet.
- c2nu.pl, c2connect.pl: MIT-Lizenz, (c) Stefan Reuther (`c2nu/LICENSE-c2nu.txt`).
- Perl: Artistic License/GPL, OpenSSL: Apache 2.0 (`perl/licenses/`).
