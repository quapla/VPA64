# VPA64 Suite – Entwurf

Stand 13.12.2026. Dieses Papier beschreibt, was der erste Entwurf tut, wie er
aus der `VGAPSUIT.BAT` abgeleitet ist und was noch zu entscheiden ist.

## Ziel

Eine Stelle, an der alle laufenden Spiele stehen (wie die Spielauswahl in
c2ng), mit VPA64 als Spielprogramm und Randmax64 als Zusatz. Je Spiel:
Zug holen, optional Randmax64, spielen, Zug abgeben, Stand merken.

## Aufbau

- **vpa64suite.exe**: Konsolenprogramm in Free Pascal. Kein DOSBox, kein
  INIFILE.EXE, kein 7-Zip nötig (die Sicherung schreibt ZIP selbst).
- **VPA64SUITE.INI**: `[Global]` mit den Pfaden, `[Game1]`..`[GameN]` je Spiel.
- Die Netzwerkseite bleibt in den Perl-Skripten `c2nu.pl` und `c2connect.pl`;
  die Suite ruft sie im Spielverzeichnis auf, dort liegen auch deren
  Zustandsdateien mit dem Zugangsschlüssel.

## Abläufe

### planets.nu
1. `[L]` Anmelden: `perl c2nu.pl login <Benutzer> <Passwort>` (einmal je Spielverzeichnis)
2. `[H]` Holen: ZIP-Sicherung nach `ARCH`, dann `perl c2nu.pl --dropmines=0 unpack <Spielnummer>`.
   c2nu.pl schreibt dabei auch `VPA64NU.INI`; daraus liest die Suite die Zugnummer.
3. `[R]` Randmax64 (erkennt planets.nu selbst)
4. `[V]` VPA64
5. `[U]` Hochladen: `perl c2nu.pl maketurn`
   „Zug fertig" wird weiter auf der Webseite gesetzt.

### PlanetsCentral
1. `[L]` Anmelden: `perl c2connect.pl login <Benutzer> <Passwort>`
2. `[H]` Holen: `perl c2connect.pl rst <Pfad> <Spieler>`; die RST-Datei packt
   VPA64 beim Start selbst aus (`c2unpack.exe` wird nicht mehr gebraucht).
3. `[V]` VPA64 (schreibt die TRN-Datei beim Beenden)
4. `[U]` Hochladen: `perl c2connect.pl trn <Spieler>`

### Ergebnisdatei
`[H]` verschiebt die RST-Datei aus dem Eingangsordner ins Spielverzeichnis,
`[U]` kopiert `PLAYERn.TRN` in den Ausgangsordner.

## Was aus der VGAPSUIT.BAT übernommen ist – und was nicht

| VGAPSUIT.BAT | VPA64 Suite 0.3 |
|---|---|
| Spieleliste aus VGAPSUIT.INI | ja; `[I]` übernimmt die alte INI |
| `[NU]` Holen, Randmax, VPA | `[G]` |
| `[B]`/`[N]` Holen, `[U]` Hochladen, `[I]` Init, `[L]` Liste | `[H]`, `[U]`, `[L]`, `[S]` |
| `[K]` Randmax, `[ER]` randmax.ini | `[R]`, `[E]` |
| Sicherung mit 7-Zip | eingebaute ZIP-Sicherung, vollständig (mit `BackupKeyFiles=0` ohne die Schlüsseldateien) |
| Status, Hostzeiten | ja, mit „nächster Hostlauf in" |
| `[X]` gepackte RST entpacken | **noch nicht** (nur ungepackte .rst) |
| `[Y]` Ally spielen | **noch nicht** |
| `[#]` alte Züge holen | **noch nicht** |
| `[T]` Zug als gespielt markieren | bewusst nicht (auf der Webseite) |
| HSIM, PCC, PCC2, c2ng, JVC, Echoview, WinPlan, DOSBox, TP7, Randgen, UFO4VPA | nicht übernommen |
| EM/EA/EC (MAP.INI, VPAADDON.INI, Farben) | nur über den Editor von Hand |

## Entscheidungen vom 13.12.2026

- **Oberfläche:** Textmenü bleibt vorerst; Ziel ist eine optisch ansprechende
  Spielauswahl im Fenster von VPA64.
- **Perl:** liegt bei (`perl/`, verkleinertes Strawberry Perl). Keine
  Übertragung der Skripte nach Pascal.
- **RESOURCE.PLN:** liegt bei.
- **Lizenzen:** Nach Einschätzung von Steffen Frey kein Hindernis bei VPA, Randmax
  und RESOURCE.PLN; die ursprünglichen Autoren sind genannt, die Neufassung
  ist als „64-bit rewrite 2026 by Steffen Frey and Claude.ai“ vermerkt.
- **Sprache:** Deutsch; später umschaltbar auf Englisch.
- **Sicherungen:** vollständig, mit den Zugangsdateien (nur intern).
- **Suchpfad:** VPA64 4.0.16 findet gemeinsame Dateien auch im Hauptordner.

Die folgenden Punkte 1 bis 3 und 5 sind damit beantwortet und stehen nur noch
zur Erinnerung da, ebenso 4 (Lizenzen); offen ist 6 (Repository-Aufbau).

## Offene Punkte (Stand 0.1)

1. **Oberfläche:** Der Entwurf ist ein Textmenü wie die Batch. c2ng hat eine
   grafische Auswahl. Möglich wäre, die Spielauswahl in VPA64 selbst
   einzubauen (gleiches Fenster, gleiche Bedienung). Das ist deutlich mehr
   Arbeit und sollte erst kommen, wenn die Abläufe stimmen.
2. **Perl:** Die Suite braucht Perl für beide Server. Für ein Paket „wo alles
   drin ist" gibt es zwei Wege: ein portables Perl beilegen (groß, eigene
   Lizenz) oder c2nu.pl/c2connect.pl nach Pascal übertragen (kein Perl mehr,
   aber viel Arbeit und HTTPS im Programm).
3. **Sprache:** Menüs sind deutsch, VPA64 ist englisch. Für ein öffentliches
   Repository wäre Englisch üblich.
4. **Lizenzen vor der Veröffentlichung:**
   - Randmax: Die Quellen nennen Autoren, aber keine Lizenz. Ohne Zustimmung
     der Autoren sollte der Code nicht in ein öffentliches Repository.
   - VPA: Mozilla-Lizenz laut FAQ; der Lizenztext fehlt in den Quellen und
     sollte ins Repository.
   - c2nu.pl/c2connect.pl: MIT, unproblematisch; unsere Änderungen an c2nu.pl
     könnten als Pull Request zurück an Stefan Reuther.
   - RESOURCE.PLN: die Bilddatei von VPA (vom VPA-Team gezeichnet, MPL) liegt in vpa64/ bei (ab 4.1.25); nichts aus VGA Planets selbst.
5. **Geheimnisse:** `c2nu.ini`/`c2connect.ini` enthalten Zugangsschlüssel. Die
   `.gitignore` schließt `games/` und diese Dateien aus; die ZIP-Sicherung
   lässt sie ebenfalls weg. Das Passwort wird beim Anmelden wie bisher auf der
   Befehlszeile an Perl übergeben.
6. **Repository-Aufbau:** Ein Repository mit `src/suite`, `src/vpa64`,
   `src/randmax64`, `c2nu`, `docs`; die fertigen Programme als Release-Dateien,
   nicht im Quellbaum. Der VPA64-Quellbaum wird heute aus dem Original 3.83a
   durch zwei Skripte erzeugt; im Repository sollte der erzeugte Stand die
   Hauptquelle werden und die Skripte nur noch Geschichte sein.

## Nächste Schritte (Vorschlag)

1. Auf echtem Windows mit je einem NU- und einem PlanetsCentral-Spiel durchspielen.
2. Gepackte Ergebnisdateien, Ally-Züge, alte Züge nachziehen.
3. Entscheidung zu Perl und Oberfläche, dann Lizenzfragen klären und veröffentlichen.


## Nachtrag 0.31 (19.12.2026)

- Sprache Deutsch/Englisch: Unit `suitelang.pas`, jeder sichtbare Text als
  `T('deutsch','english')`; `[Global] Language=DE|EN`, beim ersten Start
  gefragt, `[L]` wechselt. Gespeicherte Werte (Status usw.) bleiben deutsch.
- Eigene Vollbild-Anzeigen über einen zweiten Konsolenpuffer (`suitecon.pas`):
  Markdown-Anzeige der Anleitung (`suiteview.pas`, LIESMICH.md/README.md) und
  Einstellungs-Editor (`suiteedit.pas`).
- Der Editor liest je Datei einen zweisprachigen Katalog `help\<Datei>.cat`
  (Format: `help\FORMAT.txt`) und ändert nur die Wertzeile. Dieselben Kataloge
  sollen später eine Windows-App bedienen.

## Nachtrag 0.32 (19.12.2026)

- Menüs im normalen Fenster (`ConNormalWindow`), Anleitung und Editor
  maximieren es (`ConOpen`) und geben es zurück (`ConClose`).
- `+`/`-` ändern dort die Schriftgröße (`ConZoom`, SetCurrentConsoleFontEx;
  Rasterschrift wird dabei Consolas); gemerkt in `[Global] FontSize`.
- Aufrufe von `*.pl` laufen über `RunDots`: Ausgabe gesammelt, alle 0,5 s ein
  Punkt, danach die Ausgabe. `RunCapture` (Zugprüfung) zeigt ebenso Punkte.

## Nachtrag 0.33 (19.12.2026)

- Windows Terminal (erkannt an `WT_SESSION`): kein Maximieren und keine
  Schriftänderung über die Konsolen-API; stattdessen drückt `ConOpen` `F11`
  (nur wenn das Fenster nicht schon den ganzen Bildschirm deckt) und
  `Strg+Ziffernblock-Plus` je Stufe aus `[Global] TerminalZoom`; `ConClose`
  drückt `Strg+0` und `F11` zurück. Größe immer aus dem aktiven Puffer.

## Nachtrag 0.34

- Windows Terminal: keine gedrückten Tasten mehr (das Terminal nahm `F11`
  und `Strg+Plus` von `keybd_event` nicht an). Größe beim Öffnen aus dem
  Fenster des alten Puffers, danach aus den Größenereignissen; die
  Tastenzeile nennt `F11` und `Strg+/-`. `TerminalZoom` entfällt.

## Nachtrag 0.35

- Terminal-Erkennung: `WT_SESSION` gesetzt **oder** das Konsolenfenster ist
  nicht `ConsoleWindowClass` (bei Start über eine Verknüpfung übergibt
  Windows 11 an das Terminal; das Fenster ist dann `PseudoConsoleWindow`).
  Maximieren und `GetLargestConsoleWindowSize` nur für die echte
  Konsole; beim Öffnen gilt die Fenstergröße nach dem Maximieren, die
  größte Größe nur nach einer Schriftänderung.
