# VPA64 Suite 0.46 · window suite 0.60

**Play your planets.nu games on your own Windows PC – with VPA64, the
classic VGA Planets Assistant in a new 64-bit version.**

German version: `LIESMICH.md` (in the suite: key `L` in this viewer).

The suite shows this guide by itself the first time you start it; later you
can bring it back from the game list with `[H]`. In the viewer you scroll with
the arrow keys and PgUp/PgDn (or the mouse wheel), `Tab` jumps to the next
section, `C` shows the table of contents, `F` searches, `Esc` closes.
`+` and `-` make the text bigger or smaller – here and in the settings
editor; the suite remembers the size. In Windows Terminal (Windows 11) the
terminal does this itself: `F11` full screen, `Ctrl` + `+`/`-` text size; the
bottom line always shows the right keys.

---

## Outlook

VPA64 is complete as a Windows program. It stays available here, and important corrections are still possible;
new features go into its successor.

The successor is a modern port of VPA64 and the suite, built with the free game engine Godot. It is meant for
Windows and **Linux** first and brings everything together in one program. Because Godot runs on many systems, it
could be extended later if there is demand: Steam Deck, Raspberry Pi 5, Mac, Android, iPhone/iPad, browser.
These are possibilities, not promises, and there is no date yet.

---

## What is this?

The **VPA64 Suite** is a small manager for your VGA Planets games.
It fetches your turn from **planets.nu** (or PlanetsCentral) to your PC, can
do routine work for you automatically if you like, starts **VPA64** for
playing and sends the finished turn back.

| Part | What for |
|---|---|
| `vpa64suite.exe` | the manager: game list, fetching, playing, uploading |
| `vpa64\vpa64.exe` | **VPA64**, the actual game program (map, ships, planets) |
| `c2nu\c2nu.pl` | talks to planets.nu (fetches and sends the turn) |
| `perl\` | a bundled Perl that `c2nu.pl` needs |

---

## New: the window suite (preview)

`vpa64suite-gui.exe` is the same suite as a proper Windows program with a
window and the mouse – built with the free game engine Godot. It uses the
same `VPA64SUITE.INI`, the same games and the same programs; both suites
can be used side by side.

- Your games are on the left (with your race, e.g. “(FED)”); a click selects one. New turns and messages
  show up there by themselves.
- On the right, the four steps as buttons: **1 · Fetch turn**, **2 · Play and
  upload**, **3 · Upload**, **4 · Mark turn done** – or **All in a row**. A bar shows
  that work is going on; below it you see what the programs report.
- **New game** asks for the access right away: either user name and
  password (the password is not shown and not stored) or “access of …” –
  all planets.nu games of the same account share the same access.
- **Log in / switch account** (always there for planets.nu and PlanetsCentral
  games) logs a game in again or switches the account at any time: user name
  and password, for planets.nu also “access of …”. If the login fails, the
  old access stays.
- **Help files …** (bottom left) opens your collection of help files – see
  “Help files” under Settings.
- **Remove from list** asks: **Archive** (a ZIP to `old games` in the games
  folder or to `OldGamesDir`, then the game folder is deleted), **Delete**
  (without a backup, asked twice), **Only off the list** or **Cancel**.
- **Settings**, **Game settings** and **VPA64 settings**
  open the settings editor with help for every value, **Guide** (or `F1`)
  this guide.
- `Ctrl` + `+`/`-` (or `Ctrl` + mouse wheel) makes everything bigger or
  smaller.

The window suite saves energy: it keeps neither Windows nor the screen awake,
only redraws when something changes and never wakes the PC. While the PC sleeps
it asks no server; afterwards it makes the due check at once.

Not in the window suite yet: statistics and starting the combat simulator –
use the existing `vpa64suite.exe` for those.

---

## From planets.nu to VPA64: what changes

If you have only played in the browser or on your phone so far, a lot is new.
Don't worry – you can't break anything, and everything important is here.

### Your game stays on planets.nu

- The game itself keeps running on planets.nu. The suite only **fetches** your
  current turn to your PC, you play it in VPA64, and the suite **uploads** it
  again. Nothing changes for the other players.
- You can switch between the web client and VPA64 at any time. **But:** When
  uploading, the suite sends your turn as it stands in VPA64. If you changed
  something in the web client or on your phone after fetching, that can get
  lost.
  So: if you change something in the browser, fetch the turn again afterwards (`[H]`).
- You can still read and write messages on your phone. The suite even shows
  new messages from your fellow players right in the list.

### What you need

- A **Windows PC or laptop** with a keyboard (Windows 10 or 11). VPA64
  is operated with the keyboard; the mouse helps on the map.
- VPA64 does not run on a **phone or an Android/iPad tablet**. There the
  web client remains your app on the go; you make the main turn on the PC.
  A Windows tablet with an attached keyboard works.
- Your **planets.nu user name and password**, and the **number** of the
  game.

### Don't be afraid of the black window

The suite is a "console program": a black window with text, without any
buttons. Here is how it works:

- **Start:** double-click `vpa64suite.exe`.
- **Use:** Every menu item has a letter in square brackets, for
  example `[N] New game`. You type the letter (upper or lower case doesn't
  matter) and press **Enter** (the big key on the right, also marked ↵).
- **Typo?** No problem: the suite says "Unknown input" and shows the
  menu again. With **Backspace** (←) you delete before you press Enter.
- **Back and exit:** `[Z]` goes back one level, `[Q]` quits the suite.
- **Full screen:** `Alt+Enter` (hold down the Alt key, then Enter) switches
  between window and full screen – in the suite just like in VPA64 (there
  also `F11`).
- **Try it out without risk:** `vpa64suite.exe /DRY` only shows all commands
  instead of running them.

Some screens of the suite – this guide and the settings editor – are
operated directly with the arrow keys, without Enter. The bottom line always
shows which keys apply right now.

When VPA64 starts, the suite writes "starting VPA64 …" into the report
(console: into the window). If there is no output after 10 s, Windows or the
virus scanner is usually still checking the program – clicking into the black
window may help. If VPA64 needed more than 5 s, the suite tells the time
afterwards ("VPA64 took N s until first output", with the moment the program
was already running) – this helps finding the cause. Since 4.1.73 a click
into the VPA64 window no longer stops it (the console's "Quick Edit" is off
while VPA64 runs).

### Web client and VPA64 compared

| In the web client | In VPA64 |
|---|---|
| Click a planet | click it, or `F7`, number, Enter |
| Click a ship | click it, or `F8`, number, Enter |
| Click the destination on the map | `Space`, move the mouse to the destination, `Ctrl+Enter` or a double click |
| Warp slider | `w` |
| Choose mission | `m` (at the ship) |
| Primary enemy | `e` |
| Cargo between two ships | `t` (at the ship) |
| Unload cargo onto the planet | `u` everything, `c` choose (at the ship) |
| Set taxes | `t` (at the planet), `Ctrl+T` calculates ahead |
| Build factories, mines, defense | `a`, `m`, `d` (at the planet) |
| Friendly code | `f` (ship or planet) |
| Open starbase, build ship | `b`, then `b` again |
| Starbase order | `o` (`?` explains each order) |
| Messages | `F3`; diplomacy and chat: `Alt+D` |
| Score | `F10` |
| Save | `F2`; `Alt+X` quits VPA64 and saves |
| Help | `F1` |
| Window / full screen | `F11` or `Alt+Enter` |
| Zoom | `Tab` / `Shift+Tab`, or the mouse wheel |

### What VPA64 can do in addition

- **Prediction:** VPA64 calculates where your ships will be after the turn,
  how much fuel they need and what your planets produce.
- **Plan into the future:** `+` on the real turn asks every time whether to play through
  the next turn as a trial (simulation, `Y`); in it `+` goes one turn on, `-` back, `=` back to the real
  turn. None of this is sent.
- **Sweeping mines (planets.nu):** select the ship, draw the distance line
  with Space, put the mouse pointer into a foreign web and press `Alt+E`:
  VPA64 shows the points at the edge from which the ship sweeps without being
  hit – as the web will be when the ship arrives. In a normal mine field
  `Alt+E` shows the safe sweep ring in light blue.
- **Common mistakes:** `Shift+F11` lists forgotten things – ships
  without a destination, empty freighters, planets without taxes.
- **Planet manager:** `Alt-R` in VPA64 plans taxes, buildings and friendly codes
  of all planets by your rules and says why.
  In automatic mode this happens at the start of every new turn.
- **Combat simulator:** `F5` in VPA64; in the suite `[K]`, if Kecupo's Planets
  VCR Sim is placed next to it. In PHost games `F5` uses the PHost rules and
  `pconfig.src`: planets with damage, torpedo tubes and base torpedoes,
  Lizards up to 150% damage, Fed bonus, ExtraFighterBays and engine shield
  bonus per player; `X` sets the experience level (PHost 4).
- **Friendly codes:** `?` and Enter at `f` lists the special codes (from
  PCC2, file `vpa64\FCODES.TXT`); random codes (`R`, `Ctrl+Q`) are never
  special.
- **Also for THost and PHost:** there `Alt+D` shows the alliances like on
  planets.nu (PHost: ally, ships, planets, minefields, combat, vision,
  conditional offers, enemies – changes go as PHost commands with the turn;
  THost: ffX/FFX/eeX via your first ship). `C` in `F3` or `Alt+D` manages the
  PHost command messages with templates. PHost data from `UTIL.DAT` shows up
  on the map (explosions, mine hits with `X`, wormholes, Ufos), on the score
  screen (`U`: build points/PAL, minefield quota) and at ships and planets
  (experience, level, "next level in about N turns"); `Ctrl+F1` explains a
  wormhole or the experience levels.
- **All games at a glance:** The game list reports new turns and
  messages by itself, with a sound.
- **Backups:** Before every fetch the suite packs the game away as a ZIP.

---

## Your first turn – step by step

### 1. Unpack

1. Unpack the suite ZIP into its own folder, for example
   `C:\VPA64`.
2. Unpack the Perl ZIP (`VPA64-Suite-Perl-…zip`) **into the same folder**.
   Afterwards there is a folder `perl\perl\` there.
3. Windows may warn you on the first start ("Windows protected your PC"),
   because the program is not signed. Then choose "More info" and
   "Run anyway". If a virus scanner reports something, better ask
   than switch it off.

### 2. Start and choose the language

Double-click `vpa64suite.exe`. On the very first start the suite asks for
the language: `D` for Deutsch or `E` for English, then Enter. After that this
guide appears; `Esc` takes you to the game list. You can change the language
later at any time with `[L]`.

Tip: `[C]` in the game list checks whether all parts are found.

### 3. Add a game

`N` and Enter. The suite asks, one after the other:

- **Directory:** a short name for the game's folder, e.g. `HS541612`.
- **Host:** `N` for planets.nu.
- **Game number:** the number of your game. You find it in the web client in
  the browser's address bar when the game is open (the long number,
  e.g. `541612`), and in your game list.
- **Player number:** your place (slot) in the game, 1 to 11. It is shown in the
  web client in the player list next to your name.

Right after that comes the access (step 4). Then the game is in the list.
With its number (e.g. `1`, Enter) you open the **game menu**.

### 4. Log in (once per game)

If another planets.nu game is already in the list, the suite offers to take
over its access – enter its number, done. Otherwise it asks for your
planets.nu (or PlanetsCentral) user name and password right away. The
password is not shown while typing and is not stored. Afterwards the suite
only keeps an access key in the game folder (`c2nu.ini` or `c2connect.ini`) –
never give this file to anyone.

To log in again or switch the account, use `[L]` **Log in / switch account** in
the game menu at any time (window suite: the **Log in / switch account**
button). For planets.nu you can also take over the access of another game
there. If the login fails, the old access is kept.

### 5. Fetch the turn

`G` and Enter does everything in order: fetch, planet automation, start
VPA64, upload. For your first turn it is worth going through the steps one
by one: `H` only fetches the turn. The suite makes a backup first and reports
which turn was fetched.

### 6. Planets

VPA64 itself sets taxes, buildings and friendly codes at the start of every new turn. `Alt-R` shows what was set
and why, and holds the rules; `K` leaves a planet to you. Everything can be changed by hand afterwards.

### 7. Play

`V` starts VPA64. At the beginning you see the map. The most important keys
are in the comparison table above; `F1` shows the help on every screen.

A good first turn:

1. Give orders to all ships: mission (`m`), warp (`w`) and destination (`Space` →
   choose the target with mouse or keyboard → `Ctrl+Enter` or double click). Next
   ship with an arrow key, or `Shift+O` (`ü` on a German keyboard) for “mark as
   done” → as above.
2. Go through all planets: change taxes (`t`, `n`) and structures (`a`, `m`, `d`),
   continue as with the ships.
3. On planets with a base, `b` lets you give orders to the base (`o`, `f`, `d`) or,
   with `b`, build orders. Configure a ship with the arrow keys and build it (`s`).
4. Common mistakes are shown with `Shift+F11`.
5. Read and write messages with `F3` or in the diplomacy centre `Alt+D`.
6. `Alt+X` – quit VPA64, the turn is saved.
7. Tip: all keys you can use are shown bright. The context is mostly clear by
   itself; `F1` has more help for each screen.

### 8. Submit

Back in the suite, the suite uploads the turn at once (always after `V`;
`U` does it on its own too). It is now saved on planets.nu, but
**not yet marked as done** – you can still change it.
When you are finished: `T` reports "turn done" (like the button in the web client).
After that you return to the game list.

For games with a classic host (THost, PHost, PlanetsCentral) the suite checks
the turn with **c2check** from PCC2ng (`tools\c2check.exe`, with the standard
specifications in `tools\specs`; ship lists in the game folder take
precedence) before uploading it. The result is shown in the report, the details
are in `check.log` in the game folder. On errors the suite asks: **Upload
anyway** or **Cancel** (console: `Y`/`N`). If c2check cannot check a game (e.g.
an extended ship list with more than 105 hulls), the suite says so and uploads
unchecked. Without `tools\c2check.exe` there is no check.

### 9. The next turn

Simply leave the suite open: as soon as planets.nu has run the next turn,
the game's line turns **green** and a sound plays. Then `G` again.

---

## Settings

You change all settings in the suite, without a text editor:

| Key | Where | What |
|---|---|---|
| `[P]` | game list | settings of the suite (folders, programs, full screen, language) |
| `[P]` | game menu | the details of this game |
| `[O]` | game menu | VPA64: colors, controls, add-ons, list of common mistakes |

In the editor you choose a setting with ↑↓; next to it or below it you see
what it does and what changes in the game. `Enter` changes the value (on/off
toggles directly, for choices a list appears), `Del` restores the
default, `F1` shows the full help, `F2` explains the file, `S` saves,
`Esc` exits (asking first if something was changed). `X` opens the file in a
normal text editor. `+` and `-` make the text bigger or smaller.

The game list and the menus run in a normal window; the guide and the editor
make the window as large as the screen and give it back afterwards. In
**Windows Terminal** (the usual console on Windows 11) that is not possible –
there `F11` makes the window as large as the screen (`F11` again makes it
small), and `Ctrl` + `+` / `Ctrl` + `-` change the text size. The guide and the
editor show this in the key line at the bottom.

The editor always changes only that one value in the file; your own
comments stay in place. Before saving for the first time it makes a copy of the
old file (`….suite-bak`).

`VPA64CM<player>.INI` and `VPA64ADDON.INI` only exist once they were saved –
VPA64 writes them only when you save in Shift-F11 / Configure (for planets.nu
the suite also writes `VPA64ADDON.INI` when fetching). If one is missing, the
editor shows VPA64's defaults (list of common mistakes: all checks on, add-ons:
all off) and creates the file on saving exactly as VPA64 writes it. VPA64 never
creates `VPA64.INI` itself; if it is missing the defaults apply, and the editor
creates it with the changed entries.

### Help files (formerly Alt-F1 in VPA)

`[F]` in the game list or **Help files …** in the window suite shows your
collection of help files and web pages; a number or a click opens one.
**Tips and tricks** (`[T]`) is always at the top. **Add a help file** (`[+]`) and
**Edit help files** (`[E]`) ask for two fields: 1. name, 2. target – a file or a
web address. **×** (`[-]`) deletes an entry. In `VPA64SUITE.INI` it looks like this:

```
[Helps]
Defaults=1
Count=2
Help1=Friendly-Codes|https://www.donovansvgap.com/help/friendlycodes.htm
Help2=Rules|D:\VGAP\Help\rules.htm
```

Paths are relative to the suite's folder. Web addresses open in the browser,
files with the Windows default program or with `HelpViewer=` in `[Global]`. The
suite sets `Defaults=1` as soon as you change the list; it then applies exactly
as it stands. Without this line the suite shows its six defaults and your own
entries (including those of `VPA64HELP.INI` or `VPAHELP.INI`).

---

## Help with problems

- **The window is too small or the font too large:** `Alt+Enter` for
  full screen, or resize the window with the mouse.
- **"perl.exe not found" or errors when fetching:** Did you unpack the Perl ZIP
  into the same folder? `[C]` checks it.
- **Login doesn't work:** `[L]` once more; user name as on
  planets.nu or PlanetsCentral, mind upper and lower case.
- **Changed something in the web client:** fetch the turn again (`[H]`) before you
  continue playing in VPA64.
- **A turn went wrong:** In the game folder under `ARCH` there is a ZIP backup
  from before each fetch.
- **Missing old turns:** `[#]` in the game menu fetches turns that were hosted
  but never fetched.

---

## For advanced users

### Package contents

```
vpa64suite.exe            the manager (console program)
vpa64suite-gui.exe        the manager as a window program (Godot, preview)
LIESMICH.md, README.md    this guide, German and English
TIPPS.md, TIPS.md         tips and tricks (German, English)
help\                     explanations of all settings for the editor
VPA64SUITE.INI.example    template of the settings (German: .beispiel)
vpa64\                    VPA64 4.1.85 with help and message files
vpa64\FCODES.TXT          list of the special friendly codes (from PCC2, replaceable)
perl\                     slimmed-down Strawberry Perl 5.40.2.2 for the two scripts
                          (separate ZIP VPA64-Suite-Perl-5.40.2.2.zip, unpack into the same folder)
c2nu\                     c2nu.pl 0.4.45 (extended for VPA64), c2connect.pl 0.3.7 (unpacks without gzip)
games\                    the game directories live here (not in the repository)
src\suite\                source code of the manager
src\suite-godot\          source code of the window suite (Godot 4.3)
src\vpa64\                source code and build environment of VPA64
tools\                    place for c2check.exe, the turn checker of PCC2ng (Stefan Reuther); not included,
                          build it with src\c2check - without it turns are uploaded unchecked
tools\specs\              standard ship list for c2check
tools\LICENSE-PCC2.txt    licence of c2check (PCC II License Terms)
src\c2check\              build script for tools\c2check.exe (mingw-w64)
docs\DESIGN.md            structure, workflows, open points
```

The accompanying texts exist in German (`LIESMICH…`) and English (`README…`).

**RESOURCE.PLN** (ship and planet pictures, redrawn by the VPA team and
released with VPA under the MPL) is located in `vpa64\`, next to `vpa64.exe`.
VPA64 does not start without it. Your own RESOURCE.PLN can replace it.

### Other servers

| Host | Fetch | Upload | Tool |
|---|---|---|---|
| planets.nu (`NU`) | `c2nu.pl unpack <game number>` | `c2nu.pl maketurn` | Perl |
| PlanetsCentral (`PCC`) | `c2connect.pl rst <path> <player>` | `c2connect.pl trn <player>` | Perl |
| Result file (`FILE`) | RST from an inbox folder | TRN into an outbox folder | – |

With PlanetsCentral the "game number" is the game's path on the server, e.g.
`u/quapla/northstar20` (as "Game list from server" shows it). If only the number
or the name is there, the suite looks the path up at the first fetch and stores
it. For result files, `Up-Down` in the main folder is the default in and out
folder; it is created when needed.


### Where VPA64 looks for files

Since 4.0.16, VPA64 looks for shared files (`PLANET.NM`, `RACE.NM`, `STORM.NM`,
`BEAMSPEC.DAT`, `TORPSPEC.DAT`, `ENGSPEC.DAT`, `HULLSPEC.DAT`, `TRUEHULL.DAT`,
`RESOURCE.PLN`) in this order: game directory, current directory, `vpa64\`,
main folder of the suite. So the standard files from the old VGA Planets main
folder can be copied once into the suite's main folder and then apply to all
games that don't have their own. For planets.nu, `c2nu.pl` writes the files
into the game directory itself on every fetch.

### Templates and backups

`VPA64SUITE.INI.example` is the template with a comment on every line
(meaning and possible values). On the first start `VPA64SUITE.INI` is created from it.
After that the suite only changes individual values in it (status, count, new games,
the language); all other lines and your own comments stay unchanged.

The ZIP backups in `<game>\ARCH` are complete, i.e. including `c2nu.ini` or
`c2connect.ini` (access data). They are meant for your own computer; with
`BackupKeyFiles=0` these files are left out.

---

## What is new in VPA64

What changed in VPA64 itself, newest first. All details are in
`vpa64\README.txt`.

### 4.1.85 · c2nu 0.4.45

- **planets.nu, a race that plays more than once** (custom games): the second player of a race was taken for
  the first, so his ships looked like your own and his scores replaced yours. Now every player has a number and a
  name of his own, e.g. "The Feds 2", with the rules of his race. Ships, planets, mines, fights, scores,
  messages, primary enemy and diplomacy keep them apart, also when uploading.
- It needs **c2nu.pl 0.4.45** (included) and works from the next turn fetched. Turns that are already in the
  database stay as they were. Up to 11 players; more cannot be told apart, c2nu says so.

### 4.1.84

- **`Alt-Shift-E`: escape over two turns** (planets.nu). Shows only those escape points from which warp 9
  brings you into the warp well of a planet next turn, while an interceptor beside you cannot reach that well. A
  line leads to the planet. `Enter` sets waypoint and warp 9, `Alt-E` again brings both back.
- **Mass of a foreign ship:** `C` or `N` on its screen sets fuel and cargo in kt (shown yellow). The burn of a
  tow is counted with it. Empty input = as seen. It holds until VPA64 is closed, the database keeps the seen mass.
- **Combat simulator without animation:** if a ship is destroyed or captured in more than 74.9 percent of the
  fights (`S`, `Shift-S`, `W`, `Shift-W`), the explosion or the boarding party is shown at the end. Any key stops it.
  The percentage of captured planets was wrong (0.0) and is right now. `W` without two units does nothing.
- **Planet screen:** only `K` is left of the line of the planet manager, in the column of the `C` above: white =
  automatic, yellow = by hand, gray = whole game manual.
- **Costs of a starbase** are shown only on planets where they differ from the usual ones (debris disks).
- **Fixed:** possible crash when transferring to a ship without data; colour of the mining rate.

### 4.1.83 · suite 0.46 · window suite 0.60

- **Planet manager: automatic mode (default).** Every new turn all planets are set once when VPA64 is
  started: taxes, buildings, codes. `K` (planet screen or `Alt-R`) keeps a planet by hand, it then stays as
  it was last set. `A` in `Alt-R` switches the whole game to manual: nothing is set at the start, `Enter`
  applies the plan. What you change yourself stays in this turn. A turn that was already played with an
  older version is left alone, the automatic mode begins with the next turn (at once: `Alt-R`, `Enter`).
- **Three ways to tax:** money now, max money, growth (never under 70 while they grow). **Start phase:** the
  first 15 turns of every new planet have a way of their own (natives: money now). `G` sets the way for
  one planet.
- **Rules of the races:** tax rate (Federation), highest native tax and assimilation (Cyborg), desert
  advantage (Crystals) are counted and shown on pages 2 and 3. For the Cyborg the plan counts how the natives
  vanish.
- **Buildings:** few factories and mines where natives pay well (from 170 MC for 1 percent), sell supplies above
  a number, defense posts and fighters of the starbases.
- **Map layer `R` (`Shift-R`)** shows only what was changed in this turn, with the values (6>16%, f+m+d
  built): green = by the manager, yellow = by you.
- **Suite 0.46 · window suite 0.60:** the step "Optimise planets" (Randgen64, Randmax64) and the button
  randmax.ini are gone. An existing randmax.ini is read once by VPA64. Old lines in VPA64SUITE.INI do no harm.

### 4.1.82 · suite 0.45 · window suite 0.59

- **Planet manager (`Alt-R`):** taxes, buildings and friendly codes of all your planets in one go, in
  place of Randgen and Randmax. For every planet it tries all taxes over the next turns and takes the plan
  with the most money, by the rules of your host; early in the game money now counts more. The list shows
  now -> planned, the box below says why. `Enter` applies, `Esc` changes nothing, `K` keeps a planet by
  hand. Pages 2 to 5 are the rules. An existing randmax.ini is read once. The rules are kept in
  `VPA64MGR<player>.DB` in the game folder, defaults for new games in `vpa64\VPA64MGR.DEF`.
- **Leave out step 2** ("Optimize planets") in the suite when you use the manager, and switch Randmax
  off in the game settings; both would set the same planets.
- **Map layer `R` (`Shift-R`)**, below the `L`: green circle = tax changed this turn, yellow square = by
  hand, red triangle = happiness under 40.
- **Moved keys:** new random codes on all planets `Alt-Q` (was `Alt-R`), the same random code on planets or
  ships with the same code `Ctrl-Q` (was `Ctrl-R`), 6-turn range of ships `q` (was `Shift-R`; `Shift-Q` is
  taken). `R` alone stays.
- **Simulation (+), towing:** the red lines about tows on the map are gone. The ship screen tells it now:
  a foreign ship whose data you do not know is "assumed to be towed by 14" (also in the real turn); a sure
  tow stays "Being towed by 14". If a tow failed, the towing ship says why in red below its mission, e.g.
  "tow failed: one engine" or "tow of 45 broke: its warp 9".
- **Small font:** the small texts use the free font Little Character by S M Astrid Bin (SIL Open Font
  License 1.1) instead of the old Borland font. Same widths; umlauts and accents are now right. With
  "Font = VPA64RUS.FNT" in VPA64.INI the small font shows Cyrillic letters.
- **Suite 0.45 · window suite 0.59, planets.nu:** a turn that is marked done stays done. Before an upload
  the suite asks the server whether it was done already (also when marked in the browser) and marks it
  again afterwards. The list takes over "done" from the server, too.

### 4.1.81

- **Simulation (+), towing:** a foreign ship in tow now comes along (before, the tow was dropped and the
  ship flew on), its mass counts for the fuel. A tow breaks by the rules of the host (planets.nu, PHost
  with its options, THost); ships with one engine or without fuel do not tow; several towers, chains and
  rings are resolved. A tower that fails moves alone. After the turn the towed ship has warp 0 and no
  waypoint. planets.nu: a tow stops before a debris disk or star cluster. Lines on the map of the
  simulated turn say which tow failed and which was only assumed to hold (foreign ship, data unknown).
  The forecast of the next turn (F'cast, Shift-F1, Shift-F2) uses the same rules.
- **Simulation, planets.nu:** Cloak+Intercept of the Bird Men follows its target like Intercept.
- **Costs of a starbase:** below the minerals a line in small letters shows what a starbase
  costs here (planets.nu: mining station and base in star radiation, too). Green = lies on the
  planet, yellow = with the cargo of your ships in orbit, red = missing. Supplies count as MC.
  While beaming, the line appears at minerals and money and includes what is being beamed.
- **Debris disk (planets.nu):** supplies beamed down together with clans now count. The display
  also gives the supplies eaten next turn, how many clans stay for good and with how many
  factories.
- **Planet names on the map** stand centred above their planets again; since 4.1.1 they were
  shifted to the left. Where planets are close together a name moves below, to the right or
  to the left instead of covering another one.
- **Ground combat line (`GC`)** is no longer cut off; behind it, small, the value with the
  defense posts there are now.
- **Merlin (planets.nu):** experience as in the client, 1 point for each 100 supplies used.
- **`Alt+E` (planets.nu):** fields of players to whom you give Safe Passage are no longer
  offered for sweeping, your ships do not sweep them.
- **Rebels at 15 to 19 degrees:** limit of 90000 clans also in simulation and growth table.
- **Statistics by message** work again between VPA64 and the DOS versions. Between two
  VPA64 both sides need 4.1.81.
- **c2nu.pl 0.4.44:** a tow mission with megacredits for a planet (or jettisoned) set in the web
  client went out with 0 MC; now the MC stay in the order. If the ship gets another transfer
  target in VPA64, they stay on board. The fields of the web client which VPA64 does not know
  (pods, pod target, development level, natives, target of the starbase mission) are now sent,
  too, unchanged from the fetched turn.

### 4.1.80

- **planets.nu, planetoids in debris disks:** no growth is shown any more; the limit is 0
  clans, 500 with a mining station, and the loss per turn is given. Also in the simulation
  and the growth table. Losses by overpopulation follow the planets.nu client everywhere.
- **Diplomacy (`Alt+D`), row of the Crystals:** the colour shows how safe you are from their
  webs: green = safe, yellow = hits, red = hits and drain, white = unknown.
  planets.nu: at “they offer”, PHost: sign in the column Mine. THost reports nothing on this.
- **Crashes fixed:** click on a foreign ship with an unknown hull; keys `n`, `o`, `O`, `p` on
  a planet without data; PHost commands (e.g. an alliance) when saving.
- **Old DOS files** with notes and statistics (`VPANOTn.DAT`, `VPASTAn.DAT`) are read
  correctly, VPA64 hung before. A damaged file is reported and kept as `.BAD`.
- **Calculator (`Alt+C`):** large and negative numbers, a message for division by 0, only
  `Del` clears.
- **Ion storms:** no more stray trail lines on the map.
- **Scores (`F10`):** build points of earlier turns appear also when a turn was saved twice.
- **Unlimited fuel (planets.nu):** looking at a damaged ship no longer changes its warp.
- Several small fixes: cursor and screen saver after midnight, key `0` in menus, fighters in
  “planet next turn”.

### 4.1.79

- **Cancelling a build order:** all parts built for it are sold again and the minerals
  and money are returned. This had not worked since 4.1.65.
- **Merlin, Refinery and Aries (planets.nu):** the Merlin converts in whole lots of
  9 supplies; `alt`/`ald`/`alm`/`NAL` count in upper and lower case; the Refinery
  uses duranium, molybdenum, tritanium in this order; `NAL` also stops the Aries.
- **Too little fuel (planets.nu):** the ship is shown as far as it really gets.
- **Simulation, intercept:** the interceptor moves after its target and flies to where
  the target is then; whole chains at planets.nu (by game setting) and in PHost.
- **Mines (planets.nu):** normal mine fields of a player who grants you Safe Passage or
  more no longer count as an obstacle when choosing a sweep point (`Alt+E`).
- **Friendly codes (`?` + Enter, THost/PHost):** the base codes (`PB1`–`PB9`, `dmp`)
  are now in the list there too.

### 4.1.78

- **planets.nu, `Alt+B`:** Each race shows only the hulls it can build in this game
  (ship list settings of the game; your own race: the list of planets.nu). Before,
  it listed all variants of all games.
- **planets.nu, `F5`:** The hull choice shows only hulls that a race of this game can
  build; ships of the map still with Space. In all games the choice now goes by
  number: with the same beginning of the name the first hull was taken.
- **Fuel (planets.nu):** Super Transport Freighters with the value of the game
  (usually 70%), and all your ships with "Improved Fuel Economy".
- **Game settings (planets.nu):** web warnings know the immunity by diplomacy and
  the Sapphire, webs without a friendly code show none; the simulation knows planet
  immunity (scouts, gunboats) and chained intercept.
- **Friendly codes (`?` + Enter, planets.nu):** `rb1`–`rb9`, `bdX` and `nad`/`nat`/`nam`
  only where the game allows them; `PB1`–`PB9` and `dmp` are now listed too.
- **c2nu.pl 0.4.42:** writes `[RACEHULLS]` by the rules of the game. This works from
  the next fetched turn; at once if you delete `VPA64NU.INI` in the game folder and
  start the game with the suite.

### 4.1.77

- The full hull name in the small font is shown only in the **build screen**;
  the ship screen shows the short name again, as before 4.1.75.
- Burn with cloak fuel shows the sum: `Burn: 44+24=68kt`.

### 4.1.76

- **planets.nu cloak fuel as the planets.nu client:** the movement fuel of
  each turn is computed with the cloak fuel still on board (D7c, 2 TWD, warp
  9, 213.5 ly: 45+24 = 69 kt, was 44+24 = 68). `VPA64.INI` `[Interface]`
  `NuCloakFuelModel = Host` gives the old host order. Which model is right
  shows after the next host run in the fuel left in the ship (in the example
  45 kt with the client model, 46 kt with the host model).
- **Distance mode:** `C` switches the cloak on/off (now also in the help); no
  stray “C” right of the table when the ship does not cloak. Fixed: `C` in
  distance mode from a planet without data crashed.
- **F'cast** (cargo after the next turn): “?” for unknown values of foreign
  ships (was -1/ZERO). PHost/planets.nu: a ship short of fuel no longer ends
  with negative fuel in the forecast.

### 4.1.75

- **planets.nu: up to 255 hull types and 255 hulls per race** (4.1.74: 232
  types, 48 hulls per race) – the list of a race is never cut any more; the
  build screen list scrolls (“Hulls: 41-60 of 60”). Needs c2nu.pl 0.4.41. The
  database stays readable by 4.1.74/4.1.73; do not play a turn with more than
  48 hulls with 4.1.74.
- **Messages:** the rules in `VPA64.MSG` are robust against long planet, ship
  or race names that wrap (new line forms `9+`, `[text]+`, `[text]+1`). A Dark
  Sense report on a planet with a long name no longer gives “Bad string
  position” at the start; Sensor Sweep, Exploration and “colonists massacred”
  are read again with wrapped names.
- **Cloak mission for planets.nu hulls** (e.g. D7c Painmaker): offered by the
  hull functions (`HULLFUNC.TXT` with the planets.nu hull ids).
- **Cloak fuel** counts in Burn/ETA, the fuel warnings and the simulation, shown
  as `Burn: 43+24=67kt` (movement + cloak). planets.nu: fuel uses floor(mass/10)
  as the planets.nu client; no cloak fuel for advanced cloakers.
- **`F11` switches window/full screen** like `Alt+Enter` on every screen; go to
  a saved turn is `Alt+F2`.
- The build screen shows the **full hull name** (small font when it is long;
  4.1.77: build screen only, the ship screen stays as before).
- **c2nu.pl 0.4.41:** `hullspec.dat` with 255 records, hulls of the own race
  up to 255 (`[TRUEHULL]`, storage and build orders of the places 21–255).

### 4.1.74

- **planets.nu: up to 48 hulls per race** (4.1.75: 255; was 20; e.g. campaign games). The
  hull list in the build screen scrolls (“Hulls: 21-40 of 48”; 4.1.75: 255); ships of the
  places 21–48 (4.1.75: 21–255) can be built and hulls stored. Needs c2nu.pl 0.4.40. If
  planets.nu lists more than 48 hulls (4.1.75: 255), c2nu and VPA64 warn at the start, the
  build screen shows “+n” in red and the rest is cut off – build those in the
  planets.nu client.
- **Important:** after using 4.1.74, do not play a planets.nu game with more
  than 20 hulls with an older VPA64 (before 4.1.74). The database stays
  readable, but the older version does not know the places 21–48 (4.1.75: 21–255).
- **Build screen `n`** (resources of the next turn) showed the hull catalogue
  of the race (Alt-B view) instead of the hulls you can build. Fixed: `n`
  shows the buildable hulls, read only.
- **planets.nu: planets above id 500** (e.g. 501–508 on larger maps) are
  drawn, can be clicked and found with `F7` and count everywhere (simulation,
  lists, ship limit). Before, only their connection lines were shown.
- **`+` (simulation) always asks** “Simulate the next turn(s)?”, not only the
  first time.
- **Messages (`Alt+D`, planets.nu):** `Esc` asks “Save message? Y/N” as in
  `F3`; `Y` puts it into the outbox, `N` throws it away. `Ctrl+Enter` no
  longer sends (new line).
- **c2nu.pl 0.4.40:** hulls 21–48 (0.4.41: 21–255; storage and build orders), `[TRUEHULL]`
  in `VPA64NU.INI`, warning for more than 48 hulls
  (0.4.41: 255).

### 4.1.73

- **Diplomacy for PHost and THost:** `Alt+D` also in PHost and THost games.
  PHost: alliance table like planets.nu (ally, ship, planet, minefield,
  combat and vision offers, conditional offers, enemies) from `UTIL.DAT`;
  changes go as PHost commands with the turn. THost: the alliance codes
  ffX/FFX/eeX are sent via your first ship.
- **Message editor and PHost commands:** new list of PHost commands (`C` in
  `F3` and in `Alt+D`) with templates (allies, enemies, remote, give, beamup,
  unload, transfer, show, refit, language, filter, send config …). Outgoing
  THost/PHost messages are no longer padded to 20 lines; for WinPlan the
  editor shows the length (at most 600 characters).
- **Friendly codes:** `?` lists the special codes (list from PCC2,
  `FCODES.TXT`, own codes from `XTRFCODE.TXT` in the game folder); random
  codes are never special; warning for registered-only codes.
- **PHost combat simulator:** planets with damage, tubes and base torpedoes,
  Lizard 150% damage limit, Fed bonus, ExtraFighterBays and engine shield
  bonus per player as PHost; `X` sets the experience level (PHost 4), real
  ships and planets bring their level along.
- **PHost options per player:** `pconfig.src` values such as mine odds,
  decay, sweeping, cloak fuel, maximum income, recycle rate are read for each
  player; battle order follows the PHost/THost rules (negative codes only in
  PHost). A `% PCONFIG` section counts as PHost section;
  `CrystalsPreferDeserts` is read.
- **UTIL.DAT:** explosions and mine hits with `X` on the map, wormholes
  (position, mass, stability, direction), Ufos also from `SKOREn.DAT`,
  minefields after sweeping, planets that do not exist are hidden, PAL,
  minefield quota and host scores (`U` on the score screen). Short records of
  older PHost versions are read correctly; "planet visited" no longer wipes
  other planet data.
- **Experience (PHost 4):** points, level and "next level in about N turns"
  on the ship and planet screen; `Ctrl+F1` explains a wormhole or the
  experience levels of a ship.
- **Security:** files sent through `UTIL.DAT` are checked; paths, programs
  and game or VPA64 files are refused ("util.dat file transfer refused").
- **PHost movement and chunnel:** ships flying west or south no longer end
  1 ly short on a partial move; chunnel by the rules of each host (PHost
  51 kt fuel, THost 100 ly minimum distance, allied chunnels only with a ship
  alliance both ways).
- **WinPlan turns** no longer need `VPH35.DLL`.
- **Start:** a click into the window no longer stops VPA64, no DirectDraw
  scan at start (faster); `VPA64START.LOG` counts from process start.
- **Changed behaviour:** PHost games without `pconfig.src` now use the PHost
  defaults (engine shield bonus 0% instead of 50%, MineSweepRange 10).
- **planets.nu slices (Shift-B):** `Ctrl+J` (was `Ctrl+L`) chooses the
  homeworld of the slice at the pointer, among the planets inside its circle;
  for a slice with an X the circle lies around the expected place. No planet
  inside: "enlarge it with Ctrl+H". `Ctrl+H` sets the circle radius in ly
  (81 = warp 9, 1-3000); the key `C` of 4.1.70 is gone. `Ctrl+L` shows the
  planet connections on layer Shift-B again.

### Suite 0.44 · window suite 0.58

- **New turns:** a question without an answer no longer blocks the window suite, it ends
  after 55 seconds and the other games are asked all the same. Games without an answer are
  named below “last asked at”, the reason is in the log.
- The window suite also asks while VPA64 runs or the guide and settings are open.
- **New icons** for both suites, made from the star chart of VPA64.
- **c2nu.pl 0.4.43:** talks to planets.nu encrypted only (https) and checks the certificate;
  it never falls back to http. Time limits: 15 s for the connection, 30 s without data.
  Without a valid answer the queries end with “ERROR: …” and an exit code that is not 0, the
  existing c2rst.txt stays. Fixed: a transfer from ship to ship made the ship's order
  incomplete, and megacredits for a ship set in the web client went out as jettison. If a
  value is missing, nothing is sent instead of a shortened order. Umlauts, + and % in ship
  names and friendly codes arrive correctly. `--backups=0/1` works like `--backup=0/1`.
- **Randmax64 3.8:** the last line of randmax.ini counts even without a closing `***`.
  `-d` writes randmax.ini into the game folder, leaves an existing one alone and ends.

### Suite 0.43 · window suite 0.57

- **Help files:** new defaults (planets.nu, Donovan's Super Site, friendly codes,
  PHost in English and German, planets.nu host order). The old defaults, which
  no longer worked, are gone; entries you added or changed stay. Editing now has
  two fields: name and target (file or web address).
- **Tips and tricks:** fixed entry in "Help files" with the general friendly code
  rules, each marked with where it holds: THost, PHost or planets.nu.
- **Settings editor of the window suite:** `randmax.ini` stayed empty and the
  explanations were missing for all files – fixed. The button **randmax.ini**
  (console: `[E]`) only appears when the game folder has the file.

### Suite 0.42 · window suite 0.56

- **Turn check before submitting:** for THost, PHost and PlanetsCentral games
  the suite checks the turn with **c2check**, the turn checker of PCC2ng by
  Stefan Reuther (`tools\c2check.exe`), before uploading it. If it finds errors
  the suite asks whether to upload anyway; the details are in the report and in
  `check.log` in the game folder. planets.nu turns are no TRN files and are not
  checked.
- **VPA64 settings, new files:** if `VPA64CM<player>.INI` (list of common
  mistakes) or `VPA64ADDON.INI` is missing, the editor opens it anyway – with
  VPA64's defaults – and creates it on saving the way VPA64 writes it. The wrong
  note "VPA64 creates it on its first start" is gone: VPA64 writes these files
  only when you save in Shift-F11 / Configure, and never writes `VPA64.INI`.
- **Starting VPA64:** the report shows "starting VPA64 …"; if nothing comes
  within 10 s it says that Windows or the virus scanner is probably still
  checking the program (clicking into the window may help). If VPA64 needed
  more than 5 s until its first output, the suite tells the time.
- **Energy saving:** the window suite no longer keeps Windows and the screen
  awake and only works when something changes. After sleep it asks the servers
  at once when the time has come (console suite: within 5 s).

### 4.1.72

- Saved turns also with `Alt+F2` (F11 can switch the window; 4.1.75: F11
  always switches the window).
- `Alt+F1`: the help files are in the suite now (“Help files”).
- `Alt+D`: a new message has at most 15 lines, the older ones stay visible above.
- `Alt+E` (escape points): zoom with Tab/mouse wheel, a click chooses.
- Start screen with “(c) 2026”.

### 4.1.71

- **PHost combat built in:** combat recordings of PHost games play inside
  VPA64, PVCR.EXE is no longer needed. Combat simulator (`F5`), combat
  statistics and the simulation's combat forecast use the PHost rules and
  `pconfig.src` in PHost games.
- **Ion storms in THost and PHost** follow the host rules (speed, heading);
  S-Drag, `Alt+I`, simulation and map check alike; `Alt+O` shows 1 and 2
  turns ahead. planets.nu stays as it was.
- **PHost repair reports** are kept per turn and shown in `F3` as
  “HOST REPORTS”.
- **Databases of VPA-Linux** are taken over at the first start.
- **Russian help** complete and current, with a Cyrillic font; switch on
  with `HelpFile = VPA64_RUS.HLP` in VPA64.INI.
- **Fixes** from VPA-Linux (Super Spy, Space Dock, emergency save, crashes,
  saving INI files, Ctrl-F10 colours), colours of the PHost build queue,
  setting `StickyMouseRange`.

### 4.1.70

- **Slices** (`Shift+B`): every slice has its own homeworld circle, default
  81 ly. The `Ctrl+L` chooser shows “HW Circle: 81 ly”; `C` changes it
  (“Max. Distance”). The planets in this circle are offered.

### 4.1.69

- **End of the game:** when the game is over (planets.nu says so, the win
  condition “all planets” is reached or – with every host – the others have
  neither planets nor ships left), VPA64 shows the final standings at the
  start, with a cup when you won: “VICTORY IS YOURS!”. The suite shows the
  game as “won!” or “finished”.
- **Slices** (`Shift+B`): each race stands at one slice only; races you set
  by hand and your own come first. Freighters hardly count any more. The
  name stands at its circle, the pointer on the name shows the panel with
  the whole hull name.
- **Ctrl+L** (homeworld of a slice): all planets within 400 ly; a click
  chooses, a double click or `Ctrl+Enter` sets. The “Max. Distance”
  question no longer follows.
- **Combat recordings:** the jump goes to your own ship, no longer into
  empty space.

### 4.1.68

- **Super refit** (Fed): Quantum torpedoes (planets.nu) are recognised;
  before, the next best tubes (e.g. Mark 1) were shown.

### 4.1.67

- **Fixed:** crash at start with “Read past end of file” (error 217) when a
  new turn was not in the database yet.
- **Simulation:** in games without supplies the supplies produced are kept
  as MC; nothing is offered for loading any more.
- **Common Mistakes** (`Shift+F11`, Configure): every check can be switched
  off, new S-Seen, S-HypWell, S-Interd and P-Sweep; S-IonStorm now really
  switches the S-Drag group.
- **Start screen:** all texts centred, the whole version number underlined,
  with “64-bit rewrite 2026 by Steffen Frey”.

### 4.1.66

- **Start:** VPA64 starts with the normal screen again. On the right a line
  "Sim plan: Alt-S" or "Changes: Alt-S" tells you whether `Alt+S` shows the
  plan of the last simulation or the changes since the turn before. The page
  no longer opens by itself.
- **NU table** (`F10`, `N`): `+` and `-` go through the turns (from now on
  each turn is stored in the database). `Enter` opens the mail page
  (`Alt+D`) of that player, `P` the player page. From `Alt+D`, `F10` or `N`
  go back to the NU table (on the mail page `F10`).
- **Own messages** (`Alt+D`) show date and time when known (sent messages
  with the time they were sent).
- **Homeworld slices** (`Shift+B`): with the pointer in a homeworld circle the
  panel on the right shows the slice, the race (own name, map marker, first
  ship seen or seen most), the homeworld (guessed or set) and the keys.
  `Ctrl+K`: type the name in the panel. `Ctrl+L`: choose the homeworld from
  the planets by their distance (`Enter` sets, `Del` goes back to the guess).
  The race of a slice is now also guessed from the foreign ships seen
  (earliest turn, nearest) and shown like "Lizards? T7 LCC".
- **Database:** the game history is kept in the database – the NU scores of
  each turn and the working files of the turn (messages of the players,
  slice names and homeworlds, diplomacy, notes). Given only the database in
  an empty folder, VPA64 restores these files.
- Player page: the date of the profiles stands at the top under the line.
- Title lines of the screens: the line under the title goes to the right
  edge.
- What VPA64 writes into its own window also goes into `VPA64CON.LOG` (the
  window suite shows it while VPA64 runs).

### 4.1.65

- Build yard: `-` no longer sells parts the build order of the base needs.
- Combat recording (VCR): the jump goes to the right object.
- Score page: with "all planets" it says how many are still missing.
- Map: the sweep points of webs only appear in the `Alt+E` selection.

### 4.1.64

- Check page (`Alt+S`): first plan against real turn, then the changes since
  the turn before (ships, planets, minefields), also without a simulation.
  `Enter` jumps to the object, `T` takes over the marked orders.
- Combat simulator without animation: `S` calculates 1 to 10000 fights and
  shows averages.
- Build screen: a hint when the ship limit is reached.

### 4.1.63

- **Important:** since 4.1.61 the mission number of every changed ship ended
  up in its molybdenum; planets.nu rejected such turns ("Mol value does not
  match"). Fixed – fetch affected turns again.
- `Alt+E` in a minefield: points also when the ship itself is in a field or
  its way leads through one (warning only); the points of all fields at the
  pointer; `Ctrl+Enter` or double click sets.
- Help (`F1`) correct again; the ship list symbols on their own page.

### 4.1.62

- Aggregator Class Interdictor: `Alt+E` shows radius, mass limit and how
  many foreign ships the field would hold for each warp; held foreign ships
  marked red; an own ship in a foreign field is warned.
- Simulation: the field holds ships there too. `+` only starts it with `y`,
  any other key cancels.
- No more black window while VPA64 is calculating; at startup the bottom
  line shows what is going on.

### 4.1.61

- `Alt+E`: points whose course leads through another foreign field stay
  selectable, with a warning and a forecast (swept away, shrunk or still in
  the way).
- Simulation: `+` in the real turn asks before starting; `Alt+S` shows the
  evaluation again.

### 4.1.60

- Hyperjump ship: the warp well points turn light blue as soon as the ship
  is selected.

### 4.1.59

- Large webs: red sweep points up to 1 ly inside the web when there is none
  outside.
- `Alt+E` also works as a selection for normal minefields; the info panel
  only says what goes wrong.

### 4.1.58

- Sweep points follow the order of the planets.nu host (decay and hits
  handled correctly); points whose course leads through a foreign field are
  dropped; light cyan = two fields at once; the details are on the right in
  the info panel.

### 4.1.57

- `Alt+E` follows the mouse pointer: in a foreign web the selection of sweep
  points, in a foreign minefield the safe sweep ring, otherwise the escape
  points. `Alt+W` is gone.

### 4.1.56

- Super Refit: the preview leaves out parts that a new ship built at the
  same base at the same time uses up.
- Combat simulator: the result is there at once, `V` shows the fight as a
  film.

### 4.1.55

- Web sweep points are checked against the web at the ship's arrival (it
  shrinks until then).
- The simulation no longer starts by accident with `+`.

### 4.1.54

- The mouse wheel zooms the map, like `Tab`/`Shift+Tab`.

### 4.1.52 – 4.1.53

- Build screen: every special ability of the hull has a letter that opens a
  short help, for planets.nu with the planets.nu text (4.1.52); the letters
  are green like the other keys (4.1.53).

### 4.1.51

- Simulation more exact: starbase orders after movement (refuel, load
  torpedoes, repair, force a surrender), towing over several turns, fuel
  use.

### 4.1.50

- Starbase orders: `?` in the order list explains each order.
- Simulation corrected: cargo, colonizing, starbase orders and more.

### 4.1.49

- Diplomacy (`Alt+D`): a yellow envelope shows new messages of a player.

### 4.1.48

- **Future simulation:** `+` calculates the next turn ahead with your orders
  (T+1, T+2 …), `-` goes back, `=` to the real turn. Fights are estimated.
  None of it is sent.
- Comparison (`Alt+S`): the real turn against the plan; planned orders can
  be taken over.

### 4.1.47

- Umlauts in player messages are shown correctly.
- Chat (`Alt+D`): write several lines; `Ctrl+Enter` puts the message into the
  outbox.
- Hyperjump: the points from which a jump is pulled to the planet are light
  blue.

### 4.1.46

- Escape points (`Alt+E`) as a selection on the map: arrows choose, `Enter`
  sets.
- Hyperjump (planets.nu): warning when the jump ends exactly 3 ly next to a
  planet and is not pulled to it.
- Cargo dialog: the development of the colonists is shown again.

### 4.1.43 – 4.1.45

- Who sees whom by the planets.nu rules, with nebulae and cloaking (4.1.43).
- `Shift+B`: sensor sweep light red, sweep circle only with the mission
  Sensor Sweep (4.1.44); actual and possible sweep edges of your own ships
  (4.1.45).

### 4.1.42

- `Alt+D`: what you write becomes a normal outgoing message (`F3`).
- Player page: "Played with you" in fixed columns.
- `Shift+B`: what the enemies see (scan and sensor sweep) and what you see;
  `Ctrl+K` names a homeworld slice.
- `Shift+F11`: new entries S-Seen (own ship in sight of an enemy) and
  P-Sweep (own planet may be noticed).

### 4.1.41

- `Alt+D`: who has played with you before is shown in white; the player page
  shows your common games.
- `Shift+B`: the slices get races (from map markers or the planets seen
  there).

### 4.1.40

- New map layer `Shift+B` (planets.nu): homeworld slices for "homeworlds in a
  circle" – an estimate for the start and for border talks.

### 4.1.38 – 4.1.39

- Diplomacy: your own line stays empty on the right (4.1.38).
- `F10` and `Alt+D` switch directly into each other (4.1.39).

### 4.1.37

- planets.nu: messages from the outbox (`F3`) are really sent with the upload
  (before, they never arrived).
- Your own sent messages stay visible in all turns.

### 4.1.36

- Score screen (`F10`): countdown of the win condition.

### 4.1.35

- Diplomacy: you have a line of your own (public and own messages).
- Messages appear only once, sorted by time.

### 4.1.34

- Player profiles: `Alt+D` shows a rating of each fellow player (1–5 stars),
  `P` the player page.

### 4.1.31 – 4.1.33

- View the ships of all races with `Alt+B` (before `Shift+B`), sorted by tech
  level; for planets.nu all hulls a race may build.
- The hull line in the build screen also says "Cloak".

### 4.1.30

- `Ctrl+O`, `Ctrl+U` and `Ctrl+W` no longer exist in VPA64; you change these
  settings in the suite with `[O]`.
- Build screen (planets.nu): the special abilities of the hull in blue.
- Planet window: the income is yellow when the planet already pays the
  maximum (5000 MC).
- Help extended; screen saver after 5 minutes.

### 4.1.29

- Aggregator Class Interdictor (planets.nu): field on the map, warnings at
  the ship and in `Shift+F11`.
- Hardened mines of the Robots are respected when sweeping with fighters.
- Escape points (`Alt+E`): escape a pursuer at the same place and break a
  tow.
- New help page "Ship warnings".

### 4.1.28

- Display errors in the planet, cargo and ship panels fixed.

### 4.1.27

- Ion storm drift is calculated ahead; `Alt+I` moves the waypoint against the
  drift; warnings at the ship and in `Shift+F11`.

### 4.1.26

- Crash of `Shift+F11` in planets.nu games with ion storms fixed.

### 4.1.25

- VPA64 finds its files even when the suite is in a deep folder; if a file
  is missing, it names the folders it searched.
- `RESOURCE.PLN` (ship and planet pictures) is included.

### 4.1.24

- Score screen: hint to the key `N`; own help pages for the NU table,
  diplomacy, messages and advantages.

### 4.1.23

- NU table: score, victory bonuses and the current goal; `A` shows the
  advantages of each race.

### 4.1.22

- New NU score table (`F10`, `N`).
- `Alt+D`, `Enter` on a player: all messages with him; write messages and
  your own notes on each player.

### 4.1.21

- New diplomacy screen (`Alt+D`, planets.nu): view and offer relations.

### 4.1.20

- Score screen (planets.nu): Fight or Fail and the state of the win
  condition.

### 4.1.19

- Combat (planets.nu): gunboat squadrons fight on until the last one falls;
  shield generators in the simulator.

### 4.1.16 – 4.1.18

- Randmax line at the planet: shows the line of `randmax.ini` (4.1.16, "R+"
  from 4.1.17); with `K` you change it and keep it ("keep") or give it back
  to the automatic (4.1.18).

### 4.1.15

- Combat (planets.nu): the host's combat values; recorded fights run with
  exactly the planets.nu values. Simulator: Fascists, squadrons and more
  planets.nu rules.

### 4.1.14

- planets.nu: radiation of star clusters, radiation-shielded starbases, real
  wormholes on the map and warnings for the mission "Enter Wormhole".

### 4.1.10 – 4.1.13

- Debris disks can be clicked (4.1.10 to 4.1.13).
- Black hole: allowed warp per distance in the info panel (4.1.10).
- Quantum line in the build screen only when buildable (4.1.11); rules for
  amorphous natives and crystals (4.1.11).
- Smaller display errors fixed (4.1.12, 4.1.13).

### 4.1.9

- Planet forecast by the planets.nu rules (natives in nebulae,
  overpopulation, planetoids).

### 4.1.8

- Yellow line at the mouse pointer: radiation, visibility in nebulae, black
  hole rings.

### 4.1.7

- Black holes: warnings for hyperjump, chunnel, every turn on the way and
  mine laying.

### 4.1.5 – 4.1.6

- The map no longer keeps scrolling over the info panel at the right edge;
  `Shift`, `Ctrl` and `Alt` are recognized reliably (4.1.5).
- The circle of a clicked nebula disappears again (4.1.6).

### 4.1.4

- planets.nu: planetoids have no warp well.

### 4.1.3

- Combat simulator matched to the planets.nu client (torpedo hits, frigates,
  carrier bonus, web immunity).

### 4.1.1 – 4.1.2

- Star map of planets.nu with `Shift+K`: star clusters, nebulae, black holes,
  debris disks; warnings at the ship; new entries in `Shift+F11`; rules for
  planetoids.

### 4.1.0

- planets.nu: Quantum torpedoes and tubes in the starbase storage.
- The database has version 8. Going back to VPA64 4.0.x is no longer
  possible afterwards – back it up first.

### 4.0.29

- planets.nu: 11 torpedo types on ships; combat simulator with the rules of
  standard games; hiss only on own hulls; web immunity of the Crystals.

### 4.0.28

- planets.nu: sweep web minefields without being hit (points on the map, a
  line at the ship).

### 4.0.26 – 4.0.27

- Preview "Beam'd" for all races, also when unloading megacredits.
- Cargo panel correct; the numeric keypad works.

### 4.0.22 – 4.0.25

- Own program icon (4.0.22, redrawn in 4.0.25); version numbers with a dot
  instead of "a" (4.0.25).
- Umlaut keys and `AltGr` characters work (4.0.24).
- Preview in the ship panel correct right on selection (4.0.23).

### 4.0.20 – 4.0.21

- planets.nu: host settings come directly from the game data (4.0.20).
- No more delayed keys after quitting (4.0.21).

### 4.0.19

- Minefields not seen this turn appear aged (estimated).

### 4.0.17 – 4.0.18

- Start line: "Rewrite (C) 2026 by Steffen Frey (Quapla)" (4.0.17).
- Switch `/FF`: full screen across the whole screen (4.0.18).

### 4.0.16

- Shared files are searched in four places (see "Where VPA64 looks for
  files" above).

### 4.0.13 – 4.0.15

- Full screen with `/FS` or `/FI`, `Alt+Enter` switches at any time (4.0.13,
  4.0.15).
- Faster combat animation, sound through the sound card, planets.nu combat
  rules (4.0.13).
- The map scrolls more smoothly (4.0.14); held arrow keys no longer lose the
  selected object (4.0.15).

### 4.0.11 – 4.0.12

- planets.nu: special missions and starbase orders with names; only what the
  planets.nu client would offer is offered.

### 4.0.8 – 4.0.10

- Ship pictures in the build screen and in the combat recording (4.0.10).
- Converting old databases no longer aborts (4.0.9).
- planets.nu: enter special missions and starbase orders by number (4.0.8).
- The map no longer scrolls unintentionally (4.0.8, 4.0.10).

### 4.0.6 – 4.0.7

- Two crashes in the cargo window fixed (4.0.6).
- Large window: VPA64 starts as large as fits on the screen; `/W` for the
  small window (4.0.7).

### 4.0.5

- All files are now called `VPA64…`; the files of the old VPA are taken over
  once and never changed, so the two no longer get in each other's way.

### 4.0.2 – 4.0.4

- Twelve races with the Horwasp, also selectable as primary enemy (4.0.2,
  4.0.4).
- Planets up to 2047, 232 hull types, new database format with a one-time
  conversion (4.0.3).

### 4.0.1

- Ship numbers up to 2047 instead of 999.

### 4.0.0 (first 64-bit port)

- VPA64 is the 64-bit Windows version of VGA Planets Assistant 3.x.
- Runs on current 64-bit Windows, without a DOS emulator.
- Same game files and database format as before.
- Its own window instead of a DOS screen.
- More ships (see 4.0.1).
- Rewrite (C) 2026 by Steffen Frey (Quapla).

## Authors

- **Rewrite (C) 2026 by Steffen Frey (Quapla)** – VPA64, VPA64
  Suite, extension for planets.nu. Steffen Frey (Quapla) has maintained and
  developed VPA since [VPA 3.64 beta1](https://sourceforge.net/projects/vpa/files/VPA/VPA%203.64%20beta1/) of 2011-03-20.
- VPA: (c) 1993-98 Alex V. Ivlev, 2002-23 VPA Team.
- Randmax: Steffen Pietsch and Thomas Voigt; V3.4 for planets.nu: Quapla.
- Randgen: Thomas Voigt, V1.4.11 Hantig Dacian.
- The planet manager follows the idea of Randmax and Randgen, without their code.
- Small font: Little Character, (c) 2025 S M Astrid Bin, SIL OFL 1.1.
- c2nu.pl, c2connect.pl: Stefan Reuther.
- PHost combat, c2check and the other PHost parts (PCC2/PCC2ng): Stefan Reuther
  & contributors; VPA-Linux: Pablo Romano Gómez.

## Licenses

The package is under the **Mozilla Public License 2.0** (file `LICENSE`);
some parts keep their authors' license. Details: `LICENSES.md`.

- VPA64, VPA64 Suite: MPL 2.0. VPA 3.83a was under the MPL 1.1,
  which allows use under a later version.
- Randmax64 and Randgen64 are no longer part of the package (last in 4.1.72).
- PHost combat in VPA64 (`pvcralg.pas`): PCC II License Terms (BSD-style),
  (c) Stefan Reuther & contributors, from PCC2ng through VPA-Linux
  (`src/vpa64/LICENSE-PCC2.txt`).
- Parts of VPA64 4.1.73 derived from PCC2/PCC2ng (friendly code list
  `FCODES.TXT`, diplomacy, turn signature, `UTIL.DAT` records, PHost rules for
  simulator, movement and chunnel): also PCC II License Terms.
- Turn checker c2check (not included, `src\c2check` builds it): PCC II License Terms, (c) Stefan
  Reuther & contributors, from PCC2ng/afl
  (`tools/LICENSE-PCC2.txt`).
- Taken from VPA-Linux (fixes, ion storm rules, repair reports, Cyrillic help
  font): (c) 2026 Pablo Romano Gómez, MPL 2.0; every place is marked with the
  commit in the source.
- c2nu.pl, c2connect.pl: MIT license, (c) Stefan Reuther (`c2nu/LICENSE-c2nu.txt`).
- Perl: Artistic License/GPL, OpenSSL: Apache 2.0 (`perl/licenses/`).
