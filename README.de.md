# VPA64 Suite 0.20 (Entwurf)

Zentrale Verwaltung von VGA-Planets-Spielen rund um **VPA64**, mit **Randmax64**
als Zusatz. Sie ersetzt das Menü der `VGAPSUIT.BAT` für drei Arten von Spielen:

| Host | Holen | Hochladen | Werkzeug |
|---|---|---|---|
| planets.nu (`NU`) | `c2nu.pl unpack <Spielnummer>` | `c2nu.pl maketurn` | Perl |
| PlanetsCentral (`PCC`) | `c2connect.pl rst <Pfad> <Spieler>` | `c2connect.pl trn <Spieler>` | Perl |
| Ergebnisdatei (`FILE`) | RST aus einem Eingangsordner | TRN in einen Ausgangsordner | – |

## Inhalt

```
vpa64suite.exe            die Verwaltung (Konsolenprogramm)
VPA64SUITE.INI.beispiel   Beispiel für die Einstellungen
vpa64/                    VPA64 4.1.28 mit Hilfe- und Nachrichtendateien
perl/                     verkleinertes Strawberry Perl 5.40.2.2 für die beiden Skripte
                          (eigenes ZIP VPA64-Suite-Perl-5.40.2.2.zip, in denselben Ordner auspacken)
randmax64/                Randmax64 3.7 (mit planets.nu-Erkennung)
randgen64/                Randgen64 2.4 (pflegt die Planetenzeilen der randmax.ini, läuft vor Randmax64)
c2nu/                     c2nu.pl 0.4.27 (für VPA64 erweitert), c2connect.pl 0.3.7 (entpackt ohne gzip)
games/                    hier liegen die Spielverzeichnisse (nicht im Repository)
src/suite/                Quellcode der Verwaltung
src/vpa64/                Quellcode und Bauumgebung von VPA64
src/randmax64/            Quellcode von Randmax64
src/randgen64/            Quellcode von Randgen64, mit dem C++-Original
docs/ENTWURF.md           Aufbau, Abläufe, offene Punkte
```

**RESOURCE.PLN** (Schiffs- und Planetenbilder, vom VPA-Team neu gezeichnet und
mit VPA unter der MPL veröffentlicht) liegt in `vpa64/`, neben `vpa64.exe`.
Ohne sie startet VPA64 nicht. Eine eigene RESOURCE.PLN kann sie ersetzen.

## Wo VPA64 Dateien sucht

Gemeinsame Dateien (`PLANET.NM`, `RACE.NM`, `STORM.NM`, `BEAMSPEC.DAT`,
`TORPSPEC.DAT`, `ENGSPEC.DAT`, `HULLSPEC.DAT`, `TRUEHULL.DAT`, `RESOURCE.PLN`)
sucht VPA64 ab 4.0.16 in dieser Reihenfolge: Spielverzeichnis, aktuelles
Verzeichnis, `vpa64/`, Hauptordner der Suite. Die Standarddateien aus dem alten
VGA-Planets-Hauptordner können also einmal in den Hauptordner der Suite kopiert
werden und gelten dann für alle Spiele, die keine eigenen haben. Bei planets.nu
schreibt `c2nu.pl` die Dateien bei jedem Holen selbst ins Spielverzeichnis.

## Schnellstart

1. Ordner auspacken, für planets.nu und PlanetsCentral auch
   `VPA64-Suite-Perl-5.40.2.2.zip` in denselben Ordner (ergibt `perl\perl\…`;
   bei einem Update nur nötig, wenn Perl noch fehlt). Dann `vpa64suite.exe`
   in einer Eingabeaufforderung starten.
2. `[C]` prüft, ob VPA64, Randmax64, Perl, die Skripte und `RESOURCE.PLN`
   gefunden werden.
3. Spiele anlegen mit `[N]`, oder mit `[I]` aus einer vorhandenen
   `VGAPSUIT.INI` übernehmen. `GamesDir=` muss auf den Ordner mit den
   Spielverzeichnissen zeigen.
4. Im Spielmenü: `[L]` einmal anmelden, dann `[G]` = holen, Randgen64, Randmax64,
   spielen, hochladen. `[T]` meldet danach bei planets.nu den Zug als fertig und
   startet den Host (`c2nu.pl runhost`).
   `[Q]` beendet die Suite aus jedem Menü.

`vpa64suite.exe /DRY` zeigt alle Befehle nur an, ohne sie auszuführen.

`randmax64/randmax.ini.beispiel` ist ein Vorschlag für die randmax.ini eines neuen
planets.nu-Spiels (vor dem ersten Randgen64-Lauf ins Spielverzeichnis kopieren).

**Neu in 0.20**

- `[M]` im Spielmenü zeigt die Nachrichten der Mitspieler, ohne VPA64 zu starten: neue gelb mit „NEU“, dazu die letzten 15; `[A]` zeigt alle, `[D]` alle ohne die Meldungen des diplomatischen Rats. Danach gelten sie als gelesen. Antworten weiter in VPA64 mit Alt-D, dann Enter auf dem Spieler.
- Status eines Spiels: „gespielt“ (hochgeladen, noch nicht fertig gemeldet), „fertig“ (mit `[T]` fertig gemeldet), „geaendert“ bzw. „geaendert-fertig“ (nach `[V]` noch nicht hochgeladen). Nach `[V]` lädt die Suite nicht von selbst hoch, sondern sagt, dass `[U]` nötig ist. War der Zug schon fertig gemeldet, meldet `[U]` ihn danach wieder fertig, sonst kommt der Hinweis auf `[T]`.
- `[T]` meldet den Zug zuerst nur fertig (c2nu `ready`) und versucht dann, den Host zu starten. Lehnt der Server das ab (darf meist nur der Spielleiter), bleibt der Zug trotzdem fertig gemeldet.
- `[K]` startet Kecupos Kampfsimulator, wenn er neben `vpa64suite.exe` liegt (`Planets VCR Sim.exe` mit der `.pck` daneben, oder `Planets.VCR.Sim.exe`). Bei planets.nu-Spielen bekommt er `c2rst.txt` des Spiels (`-- --turn-file=…`) und zeigt die Kämpfe des Zugs mit den Waffen- und Rumpfdaten des Spiels. Die Suite wartet nicht darauf.
- Spielmenü neu geordnet: `[H]`/`[R]` und `[V]`/`[U]` in je einer Zeile, Leerzeilen zwischen den Gruppen.
- c2nu 0.4.27: In VPA64 erschienen wachsende Ionenstürme als „weakening“ (planets.nu meldet das Wachsen umgekehrt). Neuer Befehl `ready`.

**Neu in 0.19**

- Die Zugprüfung fragt auch nach Nachrichten der Mitspieler. Die Übersicht zeigt „NEUE NACHRICHT“ oder „NEU: Zug n +Msg“, mit Ton und Blinken wie bei einem neuen Zug. Gelesen werden sie in VPA64 mit Alt-D, dann Enter auf dem Spieler; dafür muss der Zug nicht neu geholt werden. Als gelesen gilt eine Nachricht, sobald VPA64 für das Spiel gestartet wurde (Datei `VPA64CHAT.SEEN` im Spielverzeichnis). Gegen den echten Server noch nicht geprüft.
- Schlägt das Hochladen fehl, meldet die Suite das jetzt (c2nu 0.4.24).

**Neu in 0.18**

- Randmax64 wird immer mit `-p<Spieler>` aufgerufen, wenn die `RandmaxOptions`
  kein eigenes `-p` nennen. Ohne `-p` bearbeitete Randmax in planets.nu-Spielen
  auch nur gesehene fremde Planeten und brach mit „Runtime error 207“ ab.
- Bricht Randmax64 ab, sagt die Suite das deutlich.
- `[G]`: Pause vor dem Start von VPA64, damit die Ausgaben von Holen, Randgen64
  und Randmax64 lesbar bleiben.

**Neu in 0.17**

- Vor Randgen64: Hat das Spiel noch keine `randmax.ini`, legt die Suite sie aus
  `randmax64/randmax.ini.beispiel` an (Föderation: `ctr 200`/`ntr 200`, Cyborg:
  `mnt 20`/`bag` werden nach der Rasse des Spiels eingeschaltet). Eine vorhandene
  `randmax.ini` wird nie angefasst.
- Randgen64 läuft mit `-s5`, wenn die `RandgenOptions` des Spiels kein eigenes
  `-s` nennen.

**Neu in 0.15**

- `[D]` in der Übersicht löscht ein Spiel: entweder nur aus der Liste (alle
  Dateien bleiben) oder samt Spielverzeichnis. Das Verzeichnis wird erst
  gelöscht, wenn sein Name eingetippt wurde, und vorher auf Wunsch als ZIP nach
  `<GamesDir>\_geloescht` gesichert (mit den Zugangsdateien, nicht weitergeben).
  Gelöscht wird nur ein eigenes Verzeichnis unterhalb des Spieleordners, das
  kein anderes Spiel benutzt. In `VPA64SUITE.INI` verschwinden nur die
  Kopfzeile und die Einträge des Abschnitts; Bemerkungen darüber bleiben stehen.
- Die Übersicht fragt planets.nu beim Start und dann alle `AutoCheckMinutes`
  Minuten (Vorgabe 10, 0 = nie), ob ein neuer Zug bereitliegt. Dann wird die
  Zeile grün, der Status heißt „NEU: Zug n“, es gibt einen Signalton und das
  Fenster blinkt in der Taskleiste. `[A]` fragt sofort. Gefragt wird nur für
  Spiele mit `Host=NU`, in deren Verzeichnis schon angemeldet wurde.

`VPA64SUITE.INI.beispiel` ist die Vorlage mit einer Bemerkung zu jeder Zeile
(Bedeutung und mögliche Werte). Beim ersten Start wird daraus `VPA64SUITE.INI`.
Danach ändert die Suite darin nur einzelne Werte (Status, Count, neue Spiele);
alle anderen Zeilen und eigene Bemerkungen bleiben unverändert.

## Stand

Entwurf. Geprüft ist unter Wine: Menüs, Übernahme der `VGAPSUIT.INI`,
Zeit bis zum nächsten Hostlauf, ZIP-Sicherung, Start von Randmax64, die
zusammengesetzten Befehlszeilen, der Start beider Skripte mit dem beiliegenden
Perl (Hilfeausgabe, eine TLS-Verbindung) und VPA64 mit den gemeinsamen Dateien
im Hauptordner.

Die ZIP-Sicherungen in `<Spiel>\ARCH` sind vollständig, also mit `c2nu.ini` bzw.
`c2connect.ini` (Zugangsdaten). Sie sind für den eigenen Rechner gedacht; mit
`BackupKeyFiles=0` bleiben diese Dateien draußen. **Nicht** geprüft: der echte Abruf und das
Hochladen über Perl, weder bei planets.nu noch bei PlanetsCentral, und der Lauf
auf einem echten Windows.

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
- Randgen/Randgen64: GPL Version 2 (`randgen64/COPYING`) - bleibt GPL.
- c2nu.pl, c2connect.pl: MIT-Lizenz, (c) Stefan Reuther (`c2nu/LICENSE-c2nu.txt`).
- Perl: Artistic License/GPL, OpenSSL: Apache 2.0 (`perl/licenses/`).
