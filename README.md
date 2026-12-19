# VPA64 Suite 0.37 · window suite 0.42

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

- Your games are on the left; a click selects one. New turns and messages
  show up there by themselves.
- On the right, the five steps as buttons: **1 · Fetch turn**, **2 · Optimise
  planets**, **3 · Play in VPA64** (always uploaded afterwards),
  **4 · Upload**, **5 · Mark turn done** – or **All in a row**. A bar shows
  that work is going on; below it you see what the programs report.
- **Log in** asks for user name and password in a window; the password is
  not shown.
- **Settings**, **Game settings**, **randmax.ini** and **VPA64 settings**
  open the settings editor with help for every value, **Guide** (or `F1`)
  this guide.
- `Ctrl` + `+`/`-` (or `Ctrl` + mouse wheel) makes everything bigger or
  smaller.

Not in the window suite yet: reading messages, statistics, catching up on
missing turns and starting the combat simulator – use the existing
`vpa64suite.exe` for those.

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
| Click the destination on the map | `Space`, move the mouse to the destination, `Ctrl+Enter` |
| Warp slider | `w` |
| Choose mission | `m` (at the ship) |
| Primary enemy | `e` |
| Cargo between two ships | `t` (at the ship) |
| Unload cargo onto the planet | `u` (at the ship) |
| Set taxes | `t` (at the planet), `Ctrl+T` calculates ahead |
| Build factories, mines, defense | `a`, `m`, `d` (at the planet) |
| Friendly code of the planet | `f` (planet without base) |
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
- **Plan into the future:** `Alt+S` plays through the next turn as a trial
  (simulation); in it `+` goes one turn on, `-` back, `=` back to the real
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

The game is now in the list. With its number (e.g. `1`, Enter) you open
the **game menu**.

### 4. Log in (once per game)

In the game menu `L` and Enter, then enter your planets.nu user name and
password. **Attention:** The password is visible while typing. Afterwards the
suite only keeps an access key in the game folder (`c2nu.ini`) – never give
this file to anyone.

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

---

## Help with problems

- **The window is too small or the font too large:** `Alt+Enter` for
  full screen, or resize the window with the mouse.
- **"perl.exe not found" or errors when fetching:** Did you unpack the Perl ZIP
  into the same folder? `[C]` checks it.
- **Login doesn't work:** `[L]` once more; user name as on
  planets.nu, mind upper and lower case.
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
vpa64\                    VPA64 4.1.60 with help and message files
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

### New with VPA64 4.1.60

- Hyperjump ship: warp well points light blue as soon as it is chosen.

### New with VPA64 4.1.59

- Large webs: red sweep points up to 1 ly inside the web; normal mine
  fields get the same chooser (dark gray, stays while zooming).

### New with VPA64 4.1.58

- Sweep points by the planets.nu host order (decay and hits taken into
  account correctly); points whose course crosses a foreign mine field are
  left out; light cyan = two fields at once; data on the right in the info
  field (see vpa64\README.txt).

### New with VPA64 4.1.57

- `Alt+E` goes by the mouse pointer: in a foreign web the chooser of the
  sweep points (with zoom and distance), in a foreign mine field the safe
  sweep ring in light blue, otherwise the escape points. `Alt+W` is gone
  (see vpa64\README.txt).

### New: window suite 0.42

- `vpa64suite-gui.exe`, see “New: the window suite” above.
- The exe now carries the VPA64 icon and version details.
- Step 3 starts VPA64 in a window of its own (before, it ran invisibly without a console and ended at once); switches such as `/FF` are passed unchanged. If VPA64 ends right away, its window stays open with the message and nothing is uploaded.

### New in 0.37

- After `[V]` (play VPA64) the suite always uploads the turn right away, as
  with `[U]`. No forgotten uploads any more.

### New in 0.36 (with VPA64 4.1.56)

- VPA64 4.1.56: the super refit preview leaves out the parts of a new ship
  built at the same time; the combat simulator shows the result at once
  (V = as a film).

- VPA64 4.1.55: the simulation starts only with `Alt+S`; `Alt+W` and clicks
  next to web sweep points pick the point so that the ship really reaches it
  (see vpa64\README.txt).

- `[I]` (import games from a `VGAPSUIT.INI`) has been removed.

### New in 0.35

- Windows Terminal is now recognised also when the suite starts from a
  shortcut (then the `WT_SESSION` marker is missing). Until now the suite
  took the terminal for the classic console in that case and got the size
  wrong: the view was shifted and grey.

### New in 0.34

- Windows Terminal: the guide and the editor come up at the size of the
  window right away (in 0.32/0.33 the view was shifted there until you
  pressed `F11` twice). Full screen and text size are done by the terminal
  itself there: `F11` and `Ctrl` + `+`/`-`; the key line at the bottom says so.

### New in 0.32

- The suite starts in a normal window; only the guide and the settings
  editor make it as large as the screen.
- `+`/`-` in the guide and the editor: bigger or smaller text (remembered in
  `[Global] FontSize`).
- While the suite waits for planets.nu, a row of dots ("Please wait, the
  server is answering ......") shows that it is working.
- VPA64 4.1.54: the mouse wheel zooms the map (like `Tab`/`Shift+Tab`), one
  step per notch and at most one every 0.35 seconds; it stops at the closest
  level or the whole map instead of jumping around.

### New in 0.31

- German and English: choose the language on first start, `[L]` switches.
  All accompanying texts are now also available in English.
- This guide in its own viewer (`[H]`, in the game menu `[?]`), with
  the new section for people coming from planets.nu.
- Settings editor with help for every setting for `VPA64SUITE.INI`
  (`[P]`), `randmax.ini` (`[E]`), `VPA64.INI`, `VPA64ADDON.INI` and
  `VPA64CM<player>.INI` (`[O]`). The explanations are in `help\*.cat` and
  are meant to serve a Windows app later as well.
- Yes/no questions accept `J` and `Y`.

### New in 0.30

- `[S] Statistics`: who was ahead is decided by the ranks if both have one; "dropped out" is now only shown as a note.

### New in 0.29

- `[S] Statistics` in the game list: which players of your running planets.nu games you have played with before – year, game, races, ranks, who was ahead, plus the overall record. The data comes with the player profiles (c2nu `players`); on request `[S]` fetches them anew for all games.

### New in 0.28

- New messages from fellow players are shown right below the game list (up to three lines each, in full with `[M]`); they stay "new" until they have been read with `[M]` or in VPA64.

### New in 0.27

- Delete a game with `[A]`: without further questions – the game directory is first backed up completely as a ZIP to `games\old games` (can be restored from there), then deleted.

### New in 0.26

- `[#]` makes a backup in `ARCH` before catching up and after each fetched turn (`zug…-nachgeholt-17.zip` etc.), so you can trace what c2nu delivered for each turn. If planets.nu sends the current turn instead of the old one (some games don't keep old turns), it asks: overwrite and import, or cancel (then everything stays as it was).

### New in 0.25

- `[#]` fetches missing turns (hosted but never fetched): each turn is fetched and imported by VPA64 in batch mode (`/B`), oldest first, and at the end the current one again.

### New in 0.24

- Player profiles of fellow players (planets.nu): fetched once on the first fetch of a turn, anytime anew with `[I]`. Shown in VPA64 under Alt-D, key P.

### New in 0.23

- `VPA64NU.INI` is rewritten once so that VPA64 knows all hulls of every race, the names of the players and the cloaking of the hulls (c2nu 0.4.31).

### New in 0.21

- `[O]` edits the settings of VPA64: `VPA64.INI`, `VPA64ADDON.INI` and the mistake list `VPA64CM<player>.INI` (in VPA64 these were Ctrl-O, Ctrl-U, Ctrl-W).
- After `[T]` you return to the game list once the turn is marked as done.
- `VPA64NU.INI` is rewritten once so that VPA64 knows the special abilities of the hulls.

### New in 0.20

- `[M]` in the game menu shows the messages of your fellow players without starting VPA64: new ones in yellow with "NEW", plus the last 15; `[A]` shows all, `[D]` all without the messages of the diplomatic council. Afterwards they count as read. Reply as before in VPA64 with Alt-D, then Enter on the player.
- Status of a game: "played" (uploaded, not yet marked as done), "done" (marked as done with `[T]`), "changed" or "changed-done" (not yet uploaded after `[V]`). After `[V]` the suite does not upload by itself, but tells you that `[U]` is needed. If the turn was already marked as done, `[U]` marks it as done again afterwards; otherwise you get a hint about `[T]`.
- `[T]` first only marks the turn as done (c2nu `ready`) and then tries to start the host. If the server refuses (usually only the game master may do that), the turn still stays marked as done.
- `[K]` starts Kecupo's combat simulator if it is next to `vpa64suite.exe` (`Planets VCR Sim.exe` with the `.pck` next to it, or `Planets.VCR.Sim.exe`). For planets.nu games it gets the game's `c2rst.txt` (`-- --turn-file=…`) and shows the battles of the turn with the game's weapon and hull data. The suite does not wait for it.
- Game menu rearranged: `[H]`/`[R]` and `[V]`/`[U]` each in one line, blank lines between the groups.
- c2nu 0.4.27: In VPA64, growing ion storms appeared as "weakening" (planets.nu reports growth the other way round). New command `ready`.

### New in 0.19

- The turn check also asks for messages from fellow players. The overview shows "NEW MESSAGE" or "NEW: turn n +Msg", with sound and blinking like for a new turn. They are read in VPA64 with Alt-D, then Enter on the player; the turn does not need to be fetched again for that. A message counts as read as soon as VPA64 has been started for the game (file `VPA64CHAT.SEEN` in the game directory). Not yet tested against the real server.
- If uploading fails, the suite now reports it (c2nu 0.4.24).

### New in 0.18

- Randmax64 is always called with `-p<player>` if the `RandmaxOptions` don't name their own `-p`. Without `-p`, Randmax in planets.nu games also processed foreign planets that had merely been seen and aborted with "Runtime error 207".
- If Randmax64 aborts, the suite says so clearly.
- `[G]`: pause before starting VPA64, so that the output of fetching, Randgen64 and Randmax64 stays readable.

### New in 0.17

- Before Randgen64: if the game has no `randmax.ini` yet, the suite creates it from `randmax64/randmax.ini.example` (Federation: `ctr 200`/`ntr 200`, Cyborg: `mnt 20`/`bag` are switched on according to the game's race). An existing `randmax.ini` is never touched.
- Randgen64 runs with `-s5` if the game's `RandgenOptions` don't name their own `-s`.

### New in 0.15

- `[D]` in the overview deletes a game: either only from the list (all files stay) or together with the game directory. The directory is only deleted after its name has been typed in, and on request it is first backed up as a ZIP to `<GamesDir>\_geloescht` (including the access files, do not pass on). Only a directory of its own below the games folder that no other game uses is deleted. In `VPA64SUITE.INI` only the header line and the entries of the section disappear; comments above it stay in place.
- The overview asks planets.nu at startup and then every `AutoCheckMinutes` minutes (default 10, 0 = never) whether a new turn is ready. Then the line turns green, the status reads "NEW: turn n", there is a beep and the window blinks in the taskbar. `[A]` asks immediately. Only games with `Host=NU` in whose directory you have already logged in are checked.

`VPA64SUITE.INI.example` is the template with a comment on every line
(meaning and possible values). On the first start `VPA64SUITE.INI` is created from it.
After that the suite only changes individual values in it (status, count, new games,
the language); all other lines and your own comments stay unchanged.

### Status

Draft. Tested under Wine: menus, import of `VGAPSUIT.INI`,
time until the next host run, ZIP backup, start of Randmax64, the
assembled command lines, the start of both scripts with the bundled
Perl (help output, one TLS connection) and VPA64 with the shared files
in the main folder, plus in 0.31 the guide viewer and the
settings editor.

The ZIP backups in `<game>\ARCH` are complete, i.e. including `c2nu.ini` or
`c2connect.ini` (access data). They are meant for your own computer; with
`BackupKeyFiles=0` these files are left out. **Not** tested: the real
fetching and uploading via Perl, neither with planets.nu nor with PlanetsCentral,
and running on a real Windows.

## Authors

- VPA: (c) 1993-98 Alex V. Ivlev, 2002-23 VPA Team.
- Randmax: Steffen Pietsch and Thomas Voigt; V3.4 for planets.nu: Quapla.
- Randgen: Thomas Voigt, V1.4.11 Hantig Dacian.
- c2nu.pl, c2connect.pl: Stefan Reuther.
- 64-bit rewrite 2026 (VPA64, Randmax64, VPA64 Suite, extension for
  planets.nu): Steffen Frey and Claude.ai.

## Licenses

The package is under the **Mozilla Public License 2.0** (file `LICENSE`);
two parts keep their authors' license. Details: `LICENSES.md`.

- VPA64, VPA64 Suite, Randmax64: MPL 2.0. VPA 3.83a was under the MPL 1.1,
  which allows use under a later version. For Randmax the
  authors (Steffen Pietsch, Thomas Voigt) did not specify a license; Randmax64
  is published by the current maintainer under the MPL 2.0.
- Randgen/Randgen64: GPL version 2 (`randgen64/COPYING`) – stays GPL.
- c2nu.pl, c2connect.pl: MIT license, (c) Stefan Reuther (`c2nu/LICENSE-c2nu.txt`).
- Perl: Artistic License/GPL, OpenSSL: Apache 2.0 (`perl/licenses/`).
