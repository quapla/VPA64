German version: ENTWURF.md

# VPA64 Suite - Design

As of 13.12.2026. This paper describes what the first draft does, how it is
derived from `VGAPSUIT.BAT` and what is still to be decided.

## Goal

One place where all running games are listed (like the game selection in
c2ng), with VPA64 as the game program and Randmax64 as an add-on. Per game:
fetch the turn, optionally Randmax64, play, submit the turn, remember the
state.

## Structure

- **vpa64suite.exe**: console program in Free Pascal. No DOSBox, no
  INIFILE.EXE, no 7-Zip needed (the backup writes ZIP itself).
- **VPA64SUITE.INI**: `[Global]` with the paths, `[Game1]`..`[GameN]` per game.
- The network side stays in the Perl scripts `c2nu.pl` and `c2connect.pl`;
  the Suite calls them in the game directory, where their state files with
  the access key are kept as well.

## Workflows

### planets.nu
1. `[L]` Log in: `perl c2nu.pl login <user> <password>` (once per game directory)
2. `[H]` Fetch: ZIP backup to `ARCH`, then `perl c2nu.pl --dropmines=0 unpack <game number>`.
   c2nu.pl also writes `VPA64NU.INI`; the Suite reads the turn number from it.
3. `[R]` Randmax64 (detects planets.nu by itself)
4. `[V]` VPA64
5. `[U]` Upload: `perl c2nu.pl maketurn`
   "Turn ready" is still set on the website.

### PlanetsCentral
1. `[L]` Log in: `perl c2connect.pl login <user> <password>`
2. `[H]` Fetch: `perl c2connect.pl rst <path> <player>`; VPA64 unpacks the
   RST file itself at startup (`c2unpack.exe` is no longer needed).
3. `[V]` VPA64 (writes the TRN file when quitting)
4. `[U]` Upload: `perl c2connect.pl trn <player>`

### Result file
`[H]` moves the RST file from the inbox folder to the game directory,
`[U]` copies `PLAYERn.TRN` to the outbox folder.

## What is taken over from VGAPSUIT.BAT - and what is not

| VGAPSUIT.BAT | VPA64 Suite 0.3 |
|---|---|
| Game list from VGAPSUIT.INI | yes; `[I]` imports the old INI |
| `[NU]` fetch, Randmax, VPA | `[G]` |
| `[B]`/`[N]` fetch, `[U]` upload, `[I]` init, `[L]` list | `[H]`, `[U]`, `[L]`, `[S]` |
| `[K]` Randmax, `[ER]` randmax.ini | `[R]`, `[E]` |
| Backup with 7-Zip | built-in ZIP backup, complete (with `BackupKeyFiles=0` without the key files) |
| Status, host times | yes, with "next host run in" |
| `[X]` unpack packed RST | **not yet** (only unpacked .rst) |
| `[Y]` play ally | **not yet** |
| `[#]` fetch old turns | **not yet** |
| `[T]` mark turn as played | deliberately not (on the website) |
| HSIM, PCC, PCC2, c2ng, JVC, Echoview, WinPlan, DOSBox, TP7, Randgen, UFO4VPA | not taken over |
| EM/EA/EC (MAP.INI, VPAADDON.INI, colors) | only by hand via the editor |

## Decisions of 13.12.2026

- **User interface:** the text menu stays for now; the goal is an attractive
  game selection in the VPA64 window.
- **Perl:** is included (`perl/`, slimmed-down Strawberry Perl). No porting
  of the scripts to Pascal.
- **RESOURCE.PLN:** is included.
- **Licenses:** in Steffen Frey's assessment no obstacle for VPA, Randmax
  and RESOURCE.PLN; the original authors are named, the new version is
  marked as "64-bit rewrite 2026 by Steffen Frey and Claude.ai".
- **Language:** German; later switchable to English.
- **Backups:** complete, including the access files (internal only).
- **Search path:** VPA64 4.0.16 also finds shared files in the main folder.

Points 1 to 3 and 5 below are thereby answered and remain only as a
reminder, as does 4 (licenses); 6 (repository layout) is still open.

## Open points (as of 0.1)

1. **User interface:** the draft is a text menu like the batch file. c2ng
   has a graphical selection. It would be possible to build the game
   selection into VPA64 itself (same window, same operation). That is
   considerably more work and should only come once the workflows are right.
2. **Perl:** the Suite needs Perl for both servers. For a package "with
   everything included" there are two ways: include a portable Perl (large,
   own license) or port c2nu.pl/c2connect.pl to Pascal (no more Perl, but a
   lot of work and HTTPS in the program).
3. **Language:** menus are German, VPA64 is English. For a public repository
   English would be customary.
4. **Licenses before publication:**
   - Randmax: the sources name authors but no license. Without the authors'
     consent the code should not go into a public repository.
   - VPA: Mozilla license according to the FAQ; the license text is missing
     from the sources and should go into the repository.
   - c2nu.pl/c2connect.pl: MIT, unproblematic; our changes to c2nu.pl
     could go back to Stefan Reuther as a pull request.
   - RESOURCE.PLN: the picture file of VPA (drawn by the VPA team, MPL) is
     included in vpa64/ (from 4.1.25); nothing from VGA Planets itself.
5. **Secrets:** `c2nu.ini`/`c2connect.ini` contain access keys. The
   `.gitignore` excludes `games/` and these files; the ZIP backup leaves
   them out as well. The password is passed to Perl on the command line
   when logging in, as before.
6. **Repository layout:** one repository with `src/suite`, `src/vpa64`,
   `src/randmax64`, `c2nu`, `docs`; the finished programs as release files,
   not in the source tree. Today the VPA64 source tree is generated from the
   original 3.83a by two scripts; in the repository the generated state
   should become the main source and the scripts only history.

## Next steps (proposal)

1. Play through on real Windows with one NU and one PlanetsCentral game each.
2. Add packed result files, ally turns, old turns.
3. Decide on Perl and user interface, then clarify licensing questions and
   publish.


## Addendum 0.31 (19 Dec 2026)

- German/English: unit `suitelang.pas`, every visible text as
  `T('german','english')`; `[Global] Language=DE|EN`, asked at the first
  start, `[L]` switches. Stored values (status etc.) stay German.
- Full-screen views of their own through a second console buffer
  (`suitecon.pas`): a Markdown viewer for the guide (`suiteview.pas`,
  README.md/LIESMICH.md) and the settings editor (`suiteedit.pas`).
- The editor reads a bilingual catalogue `help\<file>.cat` per file (format:
  `help\FORMAT.txt`) and changes only the value line. The same catalogues are
  meant to drive a Windows application later.

## Addendum 0.32 (19 Dec 2026)

- Menus in a normal window (`ConNormalWindow`); the guide and the editor
  maximize it (`ConOpen`) and give it back (`ConClose`).
- `+`/`-` change the font size there (`ConZoom`, SetCurrentConsoleFontEx; a
  raster font becomes Consolas); remembered in `[Global] FontSize`.
- Calls of `*.pl` go through `RunDots`: output collected, a dot every
  0.5 s, then the output. `RunCapture` (turn check) shows dots as well.

## Addendum 0.33 (19 Dec 2026)

- Windows Terminal (detected by `WT_SESSION`): no maximizing and no font
  change through the console API; instead `ConOpen` presses `F11` (only if
  the window does not already cover the whole screen) and `Ctrl+numpad plus`
  per step from `[Global] TerminalZoom`; `ConClose` presses `Ctrl+0` and
  `F11` back. Size always from the active buffer.

## Addendum 0.34

- Windows Terminal: no pressed keys any more (the terminal did not take
  `F11` and `Ctrl+Plus` from `keybd_event`). Size at opening from the window
  of the old buffer, afterwards from the size events; the key line names
  `F11` and `Ctrl+/-`. `TerminalZoom` is gone.

## Addendum 0.35

- Terminal detection: `WT_SESSION` set **or** the console window is not
  `ConsoleWindowClass` (started from a shortcut, Windows 11 hands over to
  the terminal; the window is then `PseudoConsoleWindow`). Maximizing and
  `GetLargestConsoleWindowSize` only for the real console; on opening the
  window size after maximizing applies, the largest size only after a font
  change.
