German version: LIESMICH.txt

Randmax64 3.7 - as of 16.12.2026
==================================================
New in 3.7: new planet command "xnN" - at most N % tax for the natives of
this planet (Randgen64 2.4 writes it for early taxation, e.g. "t70 xn1").
In addition the minimum income (nmi, cmi) never worked: the tax was set to
0 and immediately overwritten again.

New in 3.6: Randmax64 now detects games without supplies (planets.nu
setting "nosupplies") by itself, from "NU-NoSupplies = Yes" in
VPA64ADDON.ini. There are no supplies there: factories yield megacredits,
and mines, factories and defense are paid with megacredits only (5 / 4 /
11 MC). So far this only applied with "nus" in randmax.ini or -y; without
it Randmax built nothing at all in such games, because it waited for
supplies.

New in 3.5: without -p, Randmax64 in a planets.nu game now only processes
the planets of your own player (race from VPA64NU.INI). The planet file
there also contains seen foreign planets with unknown values (-1); 3.4
stopped on them with "Runtime error 207". Planets with unknown population
are skipped in any case.

The basis is now Randmax V3.4 ("bugfixed & optimized for Planets.NU by
Quapla", sources from June 2023) instead of V3.0. Taken over from 3.4:
- Comment lines (#) in the third section of randmax.ini are skipped.
  V3.0 read them as commands. With your randmax.ini of HS541612 this changed
  the tax on 6 of 69 planets (e.g. planet 4: 44 % instead of 49 %), because
  the maximum population was computed wrongly. Cross-check: V3.0 without the
  comment lines gives exactly the same PDATA1.DAT as 3.4.
- -x / "unu": structure limits as in planets.nu (truncated). Randmax64 sets
  this by itself when it detects an NU game.
- -y / "nus": build structures with MC only, do not sell supplies.
- Crystal desert advantage in colonist happiness.
- Supplies are only sold if there are any left over.
- Yes/no values: also n, 0, false. Planets reported twice: warning instead
  of abort.
One deviation from 3.4: in the native happiness there was
"if DefaultUSENU then" before the formula; without -x the value stayed
undefined. The formula now applies to all hosts.
FIZZ.BIN no longer has to be present. A game freshly fetched from
planets.nu has none until VPA64 has run once; VPA64 creates it at every
start. (Tested: without FIZZ.BIN the same PDATA1.DAT.)
The DOS version 3.4 could not be started here for comparison (it needs
RTM.EXE and DPMI16BI.OVL from Borland Pascal).
randmax64-gegen-3.4.patch (with the sources) shows all changes compared to 3.4.

The following text describes the earlier versions.

Randmax64 - Randmax 3.0 as a 64-bit Windows program
===================================================
As of: 13.12.2026 (second version, with planets.nu detection). Basis: Randmax3_SRC.zip (Randmax v3.0, Steffen Pietsch /
Thomas Voigt), compiled with Free Pascal 3.2.2 for Windows 64 bit.

Contents
--------
randmax64.exe     Console program (corresponds to RANDMAX.EXE, not to the window
                  version randmax_win.exe)
randmax.htm       The original description (unchanged)
src/              Source code with the changes, places are marked with {RANDMAX64}
original-src/     The source code from Randmax3_SRC.zip (only line endings and file
                  names unified) for comparison
randmax64.patch   All changes compared to the original
build.sh          Compiling under Linux (Free Pascal with Windows 64 units)

Usage (as before)
-----------------
   randmax64 -d   gamedirectory          creates a randmax.ini with defaults
   randmax64 -p1 -v gamedirectory        processes the planets of player 1
The player number goes after -p; "randmax64 gamedirectory 1" is wrong.
The settings file is still called randmax.ini, so that existing files
remain valid. As before, Randmax creates *.bak copies of the files it changes.

Changed
-------
- 64 bit: release() replaced by dispose(), otherwise the code compiles unchanged.
- Planets and ships up to 2047 (before 500 / 999); XYPLAN.DAT is read according
  to its length (500, 510 or more entries).
- Records with numbers outside the tables are skipped instead of writing to
  foreign memory (the original does not check this).
- planets.nu detection: if VPA64NU.INI (from c2nu.pl 0.4.10 on) is in the game
  directory, or if VPA64ADDON.INI or VPAADDON.INI contains "NU = Yes",
  Randmax64 computes the maximum number of mines, factories and defense like
  planets.nu: the square root is truncated instead of rounded. Otherwise like
  THost/PHost. The second output line says what was detected.
- The first output line says "RANDMAX64 3.0 (Win64, ...)".

Tested
------
Turn 270 of HS541612, player 1 (69 planets), same randmax.ini, call
"-p1 -r -v": the original RANDMAX.EXE (in DOSBox) and randmax64.exe (under
Wine) give the same screen output (602 lines, except for the first) and all
80 files in the game directory are byte for byte identical afterwards (PDATA,
GEN, CONTRL, FIZZ.BIN and the *.bak).

Test of the planets.nu detection: without VPAADDON.INI the result is still
byte for byte identical to the original. With VPAADDON.INI planets.nu is
detected; in turn 270 of HS541612 this changes nothing on any of the 69
planets (none is currently at a limit where rounding and truncating differ).

Limits / not tested
-------------------
- Not run on a real Windows, only under Wine.
- The checksum file CONTRLn.DAT only knows planets/bases up to 500 and ships
  up to 999. For higher numbers Randmax64 writes no checksum; whether c2nu.pl
  or the host copes with that is untested (HS541612 has no own objects in
  this range).
- Still 11 players (-p1 .. -p11); race 12 is not built in.
- Other races/options than in the test (e.g. -c, -n, -t, -a, -s, -w) I have
  not checked individually.
- The window version (randmax_gui, Delphi forms) is not ported; that would
  need Lazarus. The files are in src/ unchanged.
