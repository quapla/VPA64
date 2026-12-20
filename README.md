# VPA64 Suite 0.41 · window suite 0.54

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

## What is this?

The **VPA64 Suite** is a small manager for your VGA Planets games.
It fetches your turn from **planets.nu** (or PlanetsCentral) to your PC, can
do routine work for you automatically if you like, starts **VPA64** for
playing and sends the finished turn back.

| Part | What for |
|---|---|
| `vpa64suite.exe` | the manager: game list, fetching, playing, uploading |
| `vpa64\vpa64.exe` | **VPA64**, the actual game program (map, ships, planets) |
| `randmax64\`, `randgen64\` | if you like, set taxes, buildings and friendly codes of all planets automatically |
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
- On the right, the five steps as buttons: **1 · Fetch turn**, **2 · Optimise
  planets**, **3 · Play and upload**,
  **4 · Upload**, **5 · Mark turn done** – or **All in a row**. A bar shows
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
- **Settings**, **Game settings**, **randmax.ini** and **VPA64 settings**
  open the settings editor with help for every value, **Guide** (or `F1`)
  this guide.
- `Ctrl` + `+`/`-` (or `Ctrl` + mouse wheel) makes everything bigger or
  smaller.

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
  between window and full screen – in the suite just like in VPA64.
- **Try it out without risk:** `vpa64suite.exe /DRY` only shows all commands
  instead of running them.

Some screens of the suite – this guide and the settings editor – are
operated directly with the arrow keys, without Enter. The bottom line always
shows which keys apply right now.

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
| Zoom | `Tab` / `Shift+Tab`, or the mouse wheel |

### What VPA64 can do in addition

- **Prediction:** VPA64 calculates where your ships will be after the turn,
  how much fuel they need and what your planets produce.
- **Plan into the future:** `+` on the real turn asks whether to play through
  the next turn as a trial (simulation, `Y`); in it `+` goes one turn on, `-` back, `=` back to the real
  turn. None of this is sent.
- **Sweeping mines (planets.nu):** select the ship, draw the distance line
  with Space, put the mouse pointer into a foreign web and press `Alt+E`:
  VPA64 shows the points at the edge from which the ship sweeps without being
  hit – as the web will be when the ship arrives. In a normal mine field
  `Alt+E` shows the safe sweep ring in light blue.
- **Common mistakes:** `Shift+F11` lists forgotten things – ships
  without a destination, empty freighters, planets without taxes.
- **Automation for planets:** Randgen64 and Randmax64 set taxes, buildings
  and friendly codes of all planets by your rules before each play session.
- **Combat simulator:** `F5` in VPA64; in the suite `[K]`, if Kecupo's Planets
  VCR Sim is placed next to it.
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
- **Randmax64:** `Y` if the planet automation should run (see step
  6), otherwise `N`. You can change this later.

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

### 6. Optimize (if you want)

`R` runs Randgen64 and Randmax64. On all your planets they set
taxes (so that the population grows and stays happy), build factories,
mines and defense and roll new friendly codes. The rules for this are in
`randmax.ini`; `[E]` opens it in the settings editor, with an explanation of
each setting. Anything the automation does you can change by hand in VPA64
afterwards.

### 7. Play

`V` starts VPA64. At the beginning you see the map. The most important keys
are in the comparison table above; `F1` shows the help on every screen.

A good first turn:

1. `Shift+F11` – what is still left to do?
2. Go through the planets (`F7`): taxes (`t`), buildings (`a`, `m`, `d`).
3. Starbase: `b`, `b` – build a ship.
4. Go through the ships (`F8`): destination (`Space`, `Ctrl+Enter`), warp (`w`),
   mission (`m`).
5. `F3` – read the messages of the turn.
6. `Alt+X` – quit VPA64, the turn is saved.

### 8. Submit

Back in the suite, the suite uploads the turn at once (always after `V`;
`U` does it on its own too). It is now saved on planets.nu, but
**not yet marked as done** – you can still change it.
When you are finished: `T` reports "turn done" (like the button in the web client).
After that you return to the game list.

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
| `[E]` | game menu | `randmax.ini`: rules of the planet automation |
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

### Help files (formerly Alt-F1 in VPA)

Your collection of help files (rules, tables, web pages) now lives in the
suite: `[F]` in the game list or **Help files …** in the window suite shows the
list; a number or a click opens the file. **Add a help file** (`[+]`) adds a
file, **Edit help files** (`[E]`) opens the settings editor. In
`VPA64SUITE.INI` it looks like this:

```
[Helps]
Count=2
Help1=Teleport|vpa64\Help\Teleport.txt
Help2=Rules|https://planets.nu/...
```

Paths are relative to the suite's folder. Files open with the program Windows
has for their kind, or with `HelpViewer=` in the `[Global]` section. If there is
no `[Helps]` section yet, the suite takes over the entries of `VPA64HELP.INI` or
`VPAHELP.INI` in the VPA64 folder on first use.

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
help\                     explanations of all settings for the editor
VPA64SUITE.INI.example    template of the settings (German: .beispiel)
vpa64\                    VPA64 4.1.72 with help and message files
perl\                     slimmed-down Strawberry Perl 5.40.2.2 for the two scripts
                          (separate ZIP VPA64-Suite-Perl-5.40.2.2.zip, unpack into the same folder)
randmax64\                Randmax64 3.7 (with planets.nu detection)
randgen64\                Randgen64 2.4 (maintains the planet lines of randmax.ini, runs before Randmax64)
c2nu\                     c2nu.pl 0.4.37 (extended for VPA64), c2connect.pl 0.3.7 (unpacks without gzip)
games\                    the game directories live here (not in the repository)
src\suite\                source code of the manager
src\suite-godot\          source code of the window suite (Godot 4.3)
src\vpa64\                source code and build environment of VPA64
src\randmax64\            source code of Randmax64
src\randgen64\            source code of Randgen64, with the C++ original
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

`randmax64\randmax.ini.example` is a suggestion for the randmax.ini of a
new planets.nu game; the suite creates it by itself on the first run of
Randgen64.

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

### 4.1.72

- Saved turns also with `Alt+F2` (F11 can switch the window).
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

- **Rewrite (C) 2026 by Steffen Frey (Quapla)** – VPA64, Randmax64, VPA64
  Suite, extension for planets.nu. Steffen Frey (Quapla) has maintained and
  developed VPA since [VPA 3.64 beta1](https://sourceforge.net/projects/vpa/files/VPA/VPA%203.64%20beta1/) of 2011-03-20.
- VPA: (c) 1993-98 Alex V. Ivlev, 2002-23 VPA Team.
- Randmax: Steffen Pietsch and Thomas Voigt; V3.4 for planets.nu: Quapla.
- Randgen: Thomas Voigt, V1.4.11 Hantig Dacian.
- c2nu.pl, c2connect.pl: Stefan Reuther.
- PHost combat (PCC2ng): Stefan Reuther & contributors; VPA-Linux: Pablo Romano Gómez.

## Licenses

The package is under the **Mozilla Public License 2.0** (file `LICENSE`);
two parts keep their authors' license. Details: `LICENSES.md`.

- VPA64, VPA64 Suite, Randmax64: MPL 2.0. VPA 3.83a was under the MPL 1.1,
  which allows use under a later version. For Randmax the
  authors (Steffen Pietsch, Thomas Voigt) did not specify a license; Randmax64
  is published by the current maintainer under the MPL 2.0.
- Randgen/Randgen64: GPL version 2 (`randgen64/COPYING`) – stays GPL.
- PHost combat in VPA64 (`pvcralg.pas`): PCC II License Terms (BSD-style),
  (c) Stefan Reuther & contributors, from PCC2ng through VPA-Linux
  (`src/vpa64/LICENSE-PCC2.txt`).
- Taken from VPA-Linux (fixes, ion storm rules, repair reports, Cyrillic help
  font): (c) 2026 Pablo Romano Gómez, MPL 2.0; every place is marked with the
  commit in the source.
- c2nu.pl, c2connect.pl: MIT license, (c) Stefan Reuther (`c2nu/LICENSE-c2nu.txt`).
- Perl: Artistic License/GPL, OpenSSL: Apache 2.0 (`perl/licenses/`).
