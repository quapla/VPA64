German version: LIESMICH.txt

Randgen64 2.4 - Randgen as a 64-bit Windows program
===================================================
As of: 16.12.2026

Randgen creates and maintains the planet lines (second section) of
randmax.ini: factories, mines, defense and the taxation per planet.
It runs before Randmax. The old randmax.ini becomes randmax.bak.

Origin: Randgen by Thomas Voigt, version 1.4.11 by Hantig Dacian
(28.10.2004, C++), GPL version 2 (COPYING, licence.txt). randgen.doc is the
original description. Randgen64 is a rewrite in Pascal (Free Pascal 3.2.2,
Windows 64 bit), Rewrite (C) 2026 by Steffen Frey (Quapla), also under the
GPL.
Source code: src\randgen64 in the package, the original is there under
original\.

New in 2.4
----------
Early taxation: as long as there are few colonists on a planet, they limit
the income from the natives (at most as many MC as colonist clans). Growing
natives then bring nothing, but a small tax does. Instead of "n" (growth,
i.e. no tax) Randgen64 then writes "t70 xnN": tax, at most N %. N is the
rate whose last percent still brings at least 10 MC (option -eNNN, -e0
switches this off), and only if the colonists really limit at the next
percent, N is at most the rate of -s (default 3) and the natives stay at
at least 70 % happiness. Example: 79 clans, Bovinoids with 70 MC at 1 % -
2 % brought only 9 MC more, so "xn1". With more colonists Randgen64 writes
"n" again by itself in the next turn. Needs Randmax64 3.7.

New in 2.3
----------
Only your own planets get a line. The planet file of a planets.nu game also
contains merely seen planets (foreign or no owner); Randgen used to write
lines for those as well (e.g. "004 f m0 d21 t0 a40"). Such lines that are
already in randmax.ini stay - they do no harm, but can be deleted by hand.
The original writes these lines; the comparison against the original
therefore no longer matches for planets.nu games: 61 of 64 runs differ, and
only in the lines of planets that are not your own (they are missing or
stay as they were).

New in 2.2
----------
The marker for fixed lines is called "keep" ("140 f50 m10 d5 a70 #keep"),
set and removed by VPA64 4.1.18 with the K key at the planet. "fest" from
2.1 still works.

New in 2.1
----------
- Fixed lines: a planet line whose remark begins with "fest" stays exactly
  as it is on every run, even with -f. Only -n (completely new randmax.ini)
  discards it.
- Remarks in planet lines may begin with "#" (the character Randmax knows),
  not only with ";". Tip: use "#" - with ";" Randmax reports "Illegal
  numerical value".

Usage
-----
   randgen64 gamedirectory -p1 -d21
Switches with - or / (list: call randgen64 without game data, or see
randgen.doc). The only new one is -q (no output except errors).

Same result as the original
---------------------------
The computation is transferred line by line from randgen.cpp 1.4.11. For
comparison the original was built with g++ and run against Randgen64:
- 128 runs with your games HS541612 (players 1 and 5), NU546659 and the
  PHost test game, with and without an existing randmax.ini, 16 switch
  combinations
- 420 runs with randomly generated planet data (50 to 400 planets per run,
  all native types, 7 switch combinations)
All 548 result files are identical.

Deliberate differences from the original
----------------------------------------
- Planets up to number 2047 (before 500; lines for higher numbers were not
  recognized as planet lines by the original).
- Switches also with "/". The original only knew "-" and took "/p3" for the
  name of the game directory. CAUTION: VGAPSUIT.BAT contained
     randgen.exe %game% /p%nr% /d21 /o15 /a /n /s1
  With the original 1.4.11 all these switches had no effect. Randgen64
  would execute them - including /n (a new randmax.ini every time). Please
  choose the switches deliberately; the Suite only calls with -p<player> and
  the RandgenOptions of the game (default -d21).
- With -a an existing planet line stays exactly as it is. The original
  appended an empty line or the comment a second time on every run.
- Lines of randmax.ini may be longer than 99 characters; the original split
  them into pieces.
