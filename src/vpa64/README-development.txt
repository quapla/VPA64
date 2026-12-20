German version: LIESMICH-Entwicklung.txt

VPA64 4.1.72 - source code and development environment
======================================================
As of: 12.12.2026

Contents
--------
src/               The current source code of VPA64 4.1.72 (Free Pascal, Turbo
                   Pascal mode). This is the working state from now on: continue
                   development here. Every change against 3.83a is marked with
                   {PORT} (Windows port) or {4.0} (new limits, twelve races).
original-3.83a/    The unchanged sources from SRC_VPA.zip (only line endings set
                   to LF, file names in lower case) for comparison, e.g.
                   diff -ru original-3.83a src
laufzeit/          vpa64.exe (ready built) and the files the program needs:
                   VPA64.MSG, VPA64.HLP, VPA64_RUS.HLP, DISTTABL.DAT, VPA64.INI.
                   RESOURCE.PLN belongs to it as well (the picture file of VPA,
                   included in vpa64/).
build.sh           Builds out/vpa64.exe from src/.
setup-ubuntu.sh    Installs everything needed on Ubuntu 24.04 (also WSL2 under
                   Windows).
Dockerfile         The same environment as a container.
werkzeuge/port/    mkport.py and mk40.py: the scripts that generated src/ from
                   original-3.83a/ (a record of all changes), and files/ with
                   the newly written units (keyboard, mouse, helper routines,
                   compatibility).
c2nu/              Comparison of the c2nu versions and proposed change (patch).
werkzeuge/test/    dbdump.py (lists turns and blocks of a VPAn.DB),
                   starttest.sh (start under Wine with a screenshot), klib*.sh
                   (key presses and mouse clicks via xdotool), guardmm.pas
                   (checking memory manager, see below).

Setting up the environment and building
---------------------------------------
  sudo ./setup-ubuntu.sh        once
  ./build.sh                    produces out/vpa64.exe

Required: Free Pascal 3.2.2 with the units for Windows 64 bit, the
mingw-w64 binutils (GNU as for Windows object files) and sed. It has only
been built and tested this way, under Linux. Building directly under Windows
has not been tried; it needs the same three steps as in build.sh.

Why build.sh has three steps is explained in the script: VPA reads and writes
whole rows of adjacent global variables in one piece, so the variables must
lie one after another without gaps. Anyone who changes the script should
check this afterwards, e.g.:
  x86_64-w64-mingw32-nm out/vpa64.exe | grep -E 'SCREEN_\$\$_(RATION|X0|SHOWS)$'
RATION, X0 and SHOWS must be 1 and 5 apart.

Testing
-------
  werkzeuge/test/starttest.sh 1 /pfad/zu/HS541612
copies the game directory to testlauf/, starts the program under Wine and
stores testlauf/bildschirm.png. So far the program has only run under Wine,
not on a real Windows.

Hunting memory errors: copy guardmm.pas to src/unit/ and put it in
src/vpa/vpa.pas as the FIRST unit in the uses line. Every memory block then
ends at a locked page; writing or reading past the end of a block crashes
immediately at the offending line. Set "SmallFont = Off" in VPA64.INI while
doing this (the font loader of Free Pascal itself writes one byte too far).

Important rules in the code
---------------------------
- Compiler switches are in the first line of every file: {$V-}{$I-},
  {$PACKRECORDS 1} (the file formats need records without padding bytes) and
  {$CODEALIGN ...} (see above). New files need the same line.
- Type sizes as under Turbo Pascal: integer = 16 bit, longint = 32 bit.
  Pointers are 64 bit; pointers must not be written to files.
- Limits: NUM_SHIPS = 2047, NUM_PLANETS = 2047, NUM_MINES = 2047 (only the
  table size; minefields are processed up to 500), NUM_RACES = 12,
  RACE_UNKNOWN = 13, NUM_HULLS = 232 (all in src/vpa/vpadata.pas).
- Database: format 7. A VPAn.DB in format 6 is converted once at the first
  start (ConvertDatabase6 in vpadata.pas); the old file is kept as VPAn.DB6.
  Special files are read according to their actual length.
- In the message section, number 12 is the host (MsgRaceFull), elsewhere it
  is the Horwasp (RaceFull, RaceName).

Open points
-----------
- Minefields above 500: the table is large enough, but KOREn.DAT, messages
  and several loops still calculate with 500 (in the code as the number 500).
- Tables for race 12 (score etc.) need data from c2nu.pl.
- 4 assembler blocks in src/vpa/tcombat.pas (ship pictures, combat
  animation), marked with {PORT-TODO}; pictures are not yet drawn via
  PortPutPic.
- Sound, welcome texts, calling external DOS programs.
- Check the TRN file against the host or the DOS version, also the WinPlan
  format.

License
-------
According to the VPA FAQ, the source code has been under the Mozilla license
since version 3.60.

Addendum 4.0.5 (13.12.2026)
---------------------------
- File names VPA64...: the conversion is in werkzeuge/port/files/tpcompat.pas
  (V64, V64Newer: new name + one-time takeover of the old file by copying)
  and in step 5 of werkzeuge/port/mk40.py. OpenData, Exists, OpenRW and OpenW
  in vpadata.pas call V64 for every name that starts with VPA; VPADXC.. and
  names with a path stay unchanged.
  "filename" (strf.pas) is now string[24] instead of string[12].
- c2nu/ contains c2nu.pl 0.4.7 (writes VPA64ADDON.INI).
- Race 12 at startup: only permitted, not finished. Still open are all tables
  of type IArr11 (config.pas), ScoreList/Score2, imsn/vcrn/msgr and Race[12].

Addendum 4.0.7
--------------
- Window size: new unit src/unit/portwin.pas (werkzeuge/port/files). It
  selects the GDI output of PTC with "resizable window"; PTC stretches the
  640x480 picture to the window area and converts the mouse coordinates back.
- Scroll zones of the map: vpa2.pas, condition with MouseY<14 / MouseY>465.

Addendum 4.0.8
--------------
- All changes are in section "4.0.8" of werkzeuge/port/mk40.py:
  ChooseMission and SetBaseOrder (vpa3.pas), BaseOrdName (vpadata.pas),
  SayMission (vpa2.pas), ReadMIT (config.pas), ExtMissionsStartAt:=200 for NU
  (vpainit.pas).
- Mouse: MouseProgPos in werkzeuge/port/files/mouse.pas; query in vpa2.pas.
- c2nu/ contains c2nu.pl 0.4.8.

Addendum 4.0.9
--------------
- ConvertDatabase6 (vpadata.pas): invalid block header -> search for the next
  valid block of the same turn (GoodHdr), section "4.0.9" in mk40.py.

Addendum 4.0.10
---------------
- Ship pictures: LoadPic and SetPal (tcombat.pas) are translated from
  assembler to Pascal; PortPutPic (screen.pas) draws the Turbo Pascal bitmap
  format via PutImage of Free Pascal. PortSavePalette/PortRestorePalette
  restore the colors after the build and combat screens. All in
  werkzeuge/port/mkport.py, section "ship pictures". There are no assembler
  placeholders left.
- Mouse: FlushMouse in werkzeuge/port/files/mouse.pas.

Addendum 4.0.11
---------------
- planets.nu missions: built-in table in ReadMIT (config.pas, NuMission),
  starbase orders in NuBaseOrd (vpadata.pas), menu in SetBaseOrder
  (vpa3.pas). Source of the numbers: ShipMissions / StarbaseMissions in the
  planets.nu client.
- c2nu/ contains c2nu.pl 0.4.9.

Addendum 4.0.12
---------------
- New unit src/unit/nugame.pas (werkzeuge/port/files): reads VPA64NU.INI.
- Filters: NuMissionOK, NuOrderOK, NuTradeStationNear in vpa3.pas (section
  "4.0.12" in mk40.py). Conditions as in the planets.nu client (missions.js,
  starbase/state.js, Advantages.IsActive).
- c2nu/ contains c2nu.pl 0.4.10 (writes VPA64NU.INI).

Addendum 4.0.13
---------------
- New unit src/unit/pcspk.pas (sound via waveOut), called from auxf.pas.
- PreciseDelay in tpcompat.pas; tcombat.pas has its own Delay (one quarter).
- VRound in tcombat.pas, NU line-up in vcs.pas, building limits in
  plansim.pas: all only with Addon.NU (section "4.0.13" in mk40.py).
- Full screen: GoFullScreen and BackThread in portwin.pas, switches /FS and
  /FI.

Addendum 4.0.14
---------------
- LockScreen/UnlockScreen in mouse.pas (holds the drawing surface of PTC; the
  window thread shows nothing for that long); DrawMap in vpa2.pas calls
  DrawMap0 with it. ReadKey (keyboard.pas) and MoveMouse release the lock
  while waiting.
- Automatic scrolling: timing with MsTimer (tpcompat.pas), step width
  ScrollStep.

Addendum 4.0.28
---------------
- mouse.pas: IsProgMove discards the echo of pointer positions that the
  program set itself (ProgHist, 500 ms).
- portwin.pas: PortToggleFullScreen (EnterFull/LeaveFull); keyboard.pas
  intercepts Alt+Enter and refreshes the window four times per second.

Addendum 4.0.29
---------------
Section "4.0.29" in werkzeuge/port/mk40.py: 11 torpedo types on the ship page
(screen, vcs, tcombat, vpa2, vpa3, building), planets.nu combat rules in the
simulator (tcombat: NuTorpMiss, NuTorpDist, NuFtrDef; vcs: NuRules), Hiss only
on own hulls (building), crystal web immunity (vpa2). nugame.pas reads the new
sections [TORPS] and [HULLFLAGS] of VPA64NU.INI (c2nu.pl 0.4.13).
(Starbase storage for torpedo type 11 came with 4.1.0.)

Addendum 4.1.0
--------------
Section "4.1.0" in mk40.py: BRec.LL/TT have 11 slots, so BRec is no longer
the file format. Reading/writing BDATA goes through BaseFromDat/BaseToDat/
ReadBaseDat (vpadata); the eleventh slot through Base11Get/Base11Save and
VPA64BASEn.INI. Database version 8; B_TAG blocks with 154-byte records are
recognized by the record size. Test helpers: werkzeuge/port/rung.sh (NU
game), runp.sh (PHost game).

Addendum 4.1.1
--------------
Section "4.1.1" in mk40.py: star map. Data and formulas in nugame.pas (NuSt,
NuDebris, NuRadiationSeg, NuNebulaIntensity, NuBlackHoleBand,
NuCoreOnCourse), map layer DrawStellar, info field StellarInfo and
StellarWarning in vpa2, object type LockX, planetoid rules in vpadata
(NuPlanetoid, PlanetoidBaseCost).

Addendum 4.1.12
---------------
Debris disks are real radius markers: NuAddDebris (vpa2, called at the start
of DrawMap0) creates one mrkRCircle per disk in TEnd^.data^.mark if none with
the same position and the same radius exists. NuDebrisAt assigns a marker to
the planetoid (additional text in MarkInfo). The type stDebris in NuSt is no
longer filled. Edge click on radius markers in NearestObject (vpa4, only
Addon.NU). Build screen: the line and the clearing area of the torpedo column
depend on NuQuantumShown instead of Addon.NU.

Addendum 4.1.13
---------------
The marker solution from 4.1.12 has been withdrawn (mk40.py builds on the
state of 4.1.11 again; addendum 4.1.12 no longer applies). NuAddDebris removes
the markers created by 4.1.12. Build screen line depends on NuQuantumShown,
hover line in WriteCoord at y=50.

Addendum 4.1.14
---------------
nugame.pas: NuWorm[] ([WORMHOLES]), NuBaseType[] ([BASETYPES]),
NuRadiationPath (sum over the turns of a course like getPathRadiation in the
client). vpadata: NuBaseTypeOf, NuMaxBaseDef/NuMaxBaseFig, PlanetoidBaseCost
also for the radiation-shielded base. vpa2: StellarRadiation, WormCheck,
StellarNoMines; StellarWarning calls StellarWarning0 (previous content) and
adds the wormhole notice. NuAddWorms (called at the start of DrawMap0) fills
TEnd^.data^.worm: no. 2n-2 entrance, 2n-1 exit of the n-th wormhole;
WRec.stable carries the numeric value for planets.nu, NuWormInfo replaces
WormInfo. vpa4: switches S-Radiation, S-Wormhole; entries S-Rad, S-Worm,
S-NoMines. vcs: NuSimRad. Not checked: towing, limits 250/80, simulator "R".

Addendum 4.1.15
---------------
tcombat: NuBeamRate, NuTorpRate, NuBeamKill, NuCrewDef per side
(RechargeLasers, tube reloading, FireBeam, Hit). nugame: NuVcr[] from [VCRS].
messages: NuVcrRules before every Combat() of the recordings. vcs: NuRules
sets the values from the rules; owner 4 (Fascists) with Addon.NU. Reference
for comparison: vcrPlayer in the client (nu.js) and VCRPlr.bi of the Nu
Replayer (only read, no code taken over).

Addendum 4.1.16
---------------
vpadata: RmxGet/RmxPut read and write the planet line in the second section
of randmax.ini (AnsiString, copied line by line, old file as randmax.vpa).
vpa4: display in PlanetInfo at y=280. vpa2: RmxEdit, Alt+F.

Addendum 4.1.18 - compiling the help
------------------------------------
VPA64.HLP is created from src/vhlp/vpa.hhh with vhlpmake.pas (compile with the
same switches as VPA64 for Win64, then "vhlpmake vpa.hhh"). The source file
must have CR+LF line endings: the original mixes CR+LF and single CRs, and
without treating the single CRs as line ends, lines are missing. With
corrected line endings the unchanged vpa.hhh yields exactly the VPA.HLP of
3.83a (27378 bytes). vpa.hhh in the package now has CR+LF throughout and the
new line for K.

Addendum 4.1.48 - future simulation
-----------------------------------
New unit src/vpa/simul.pas (source werkzeuge/port/files/simul.pas; mk40.py
copies it into the tree). Specification: SIMULATION-SPECIFICATION.txt.
- A simulated turn is a deep copy of TurnData. While it is shown, it hangs
  on TEnd^.data, today/TEnd^.turn are T+k; the real data are in RealData,
  Changed/DataChg of the real turn are saved.
- Host per turn (HostStep): RunHost (building.pas, now in the interface)
  once without a planet for the ships, then once per own/involved planet
  (planet result directly in the working record, ship result from the
  target planet). In addition: intercept target in advance, laying mines,
  ion drift, foreign ships along their course, ion storms, minefield decay,
  BuildShips, RateFights. RunHost now also deducts mining from the core.
- Orders (ApplyOrders): whatever differs between S and E of a turn is
  applied to other data: unloading -> purchases of the planets/bases ->
  loading -> orders; the same for the takeover into the real turn
  (ChangeData) and the pre-filling of the next simulation.
- Write lock: VPAData.SimActive/SimBlock in SaveAll, SaveChanges, Alt-X,
  Alt-D, AddMessage/SaveMessage/DeleteMessage, SaveNote, EditNote,
  SecLabSave, RmxPut, IonFixSet, SaveStatData; LoadBDis returns the start
  of the simulated turn (SimBDisHook), PDis/BDis are converted.
- Combat: vcs.pas, SimLossPct calls CombatSimulation with SimFOn; the
  nested DoSimFights builds v/d like StartCombat and calls Combat without
  display with 24 distributed seed values.
- File VPA64SIM<p>_<t>.DB: 'VPA64SIM', version, player, turn, count,
  first turn to be recalculated; per turn S and E (eplan, newplan, xyplan
  and the pointer fields as count + (number, record)) and the combat risks.

Addendum 4.1.50
---------------
building.pas: SimRun (interface), set by Simul.HostStep; RunHost uses it to
switch off preview assumptions (unloading only with base order 4, cloning,
pillaging, MineSim). HostStep takes the ship result from the run of the start
planet. vpa3.pas: BaseOrdText/BaseOrdHelp, screen.pas: MenuQHook ("?" in
ChooseMenu).

Addendum 4.1.52
---------------
New unit werkzeuge/port/files/hullhelp.pas (HullFnText: short help per
ability, comparison ignoring spaces/characters). building.pas: FnMarks sets
the white letters in the blue line (TextWidth, also with SmallFont),
FnHelpKey shows the help. nugame.pas: [HULLSPECIALTEXT] -> NuHullText.

Addendum 4.1.53
---------------
FnMarks draws the letters in LightGreen instead of White, like the other
keys of the build screen.

Addendum 4.1.54
---------------
Mouse wheel: werkzeuge/port/files/mouse.pas recognises the wheel events of
PTC in PollMouse (PTCMouseButton4/5 as a press event) and puts $FB00 or
$FC00 into the key buffer - only while WheelZoom is set and at most one per
WheelPause (350 ms). vpa2.Main sets WheelZoom while the map waits for a key
and clears it after reading; there $FB00/$FC00 zoom with Zoom(1)/Zoom(255),
but only up to the closest level or the whole map (no wrap-around as with
Tab).

Addendum 4.1.55
---------------
vpa2.pas: WebUsable/WebTurns/WebUnitsAfter/OnWebRing/WebNear/WebPoints/
WebChoose/WebSweepKey. A sweep point counts if, in the web of its arrival
turn k (DecayMineUnits applied k times), it lies outside the circle
(d^2 > u) and still in the web (d < trunc(sqrt u)+1). SetWayPoint calls the
chooser for free points of a ship with beams; Alt-W ($1100) in Main.
Simulation: '+' starts only with Simul.SimWas (set in SimKey); Alt-S starts
it (vpa2), in the simulation Alt-S goes on to vpa.pas (SimComparePage).

Addendum 4.1.56
---------------
building.RunHost 7aaa: before the super refit the engines/beams/tubes of the
build order (cHl/cEl/cWl,cWn/cTl,cTn) are taken out of EE/WW/LL and put back
afterwards. vcs: VCSet bit 2 (no animation) is set at program start; InitVCS
keeps it for the session (anim0).

Addendum 4.1.57
---------------
vpa2.WebAltE (interface, asked by extfeat on Alt-E before EscapeShip):
ship = lock (LockS) or distlock (Space); pointer = Scr2Abs(MouseX,MouseY).
FieldAt finds the foreign web or mine field (seen this turn) that holds
the pointer. Web -> WebChoose (now zooms with Tab/Shift-Tab/Ctrl-Tab/wheel,
around the chosen point, distance in the line; WebChoosing hides
DrawWebSweetSpots). Mines -> MineSafeRing: points with d^2>u and
Trunc(d-Sqrt(u))<=SweepRange, u after the decays up to the arrival turn
(as in building.RunHost). WebSweepKey/Alt-W and the chooser in
SetWayPoint are gone.

Addendum 4.1.58
---------------
vpa2: FieldR/SweepSpot (point for arrival in run k: d > R(k-1 decays),
d - R(k decays) < range: web 1, mines SweepRange), FieldFoe, CourseField
(course per host run against that run's pre-decay circle, all foreign
fields), StartField, AlsoSwept (WebPO: second field), FieldPoints (web and
mines). Chooser texts in the info field (PanClear/PanLine), PanCoord,
LockDistTarget for the point; LockDistTarget shows "Alt-E: sweep"
(FieldAt).

Addendum 4.1.59
---------------
FieldPoints: second pass for webs without an outside point (WebPI, red):
rk-1 < d <= rk, course clear of other fields (CourseFieldX), ShortInside
(outside before, in the arrival run at most 1 ly more inside than needed).
WebChoose for webs and mines (MineSafeRing is gone), SweepUnits: shown only
for no sweeping or units left.

Addendum 4.1.60
---------------
screen.WellHypShip (chosen or distance-line ship with hyperdrive) and
WellHypDrawn (set in DrawMap); Main redraws the map when the two differ.

Addendum 4.1.61
---------------
CalcOwnSweep (OwnSw per field: own ships on Mine Sweep in range), FieldRunR
(radius in run j, optionally with own sweeping), CourseFieldX with a sweep
switch and CourseRun; FieldPoints keeps points whose course crosses a field
(WebPC/WebPR/WebPS). SimHint asks Y/N and starts the simulation; Alt-S is
only Exit again (compare page in vpa.pas).

Addendum 4.1.62
---------------
vpadata: SubspaceMove, HeldBy, TowBlockedBy, InterdictCatch; InterdictInfo
reports "held by" / "in field, too heavy" / "(cloaked)". simul: ForeignHeld
before HostStep, held own ships do not move, towing inside a field is
cancelled. vpa2: InterdictTable (Alt-E on an own interdictor), message in a
foreign field in WebAltE, red rings in DrawMap0. SimHint: only Y starts,
another key goes on via ForceKey, the mouse cancels. portwin: RefreshThread
(Lock/Unlock every 250 ms), PortBeforeCloseGraph stops it before
CloseGraph. vpadata StartLog writes VPA64START.LOG and shows the phase at
the bottom of the window (StartShow).

Addendum 4.1.63
---------------
vpa2 CalcOwnSweep: the local variable m inside "with ship[j]^ do" was the
field M (molybdenum) -> the mission number in M of every ship. Now without
with. Rule: in with blocks over SRec/PRec/BRec/MRec no local names that are
fields (m, t, d, n, x, y, fuel ...). FieldPoints with FPAppend/WebPF for
several fields; pass 2 a warning only. mouse.pas ClickKeys ($FD00).
VPA64SCRn.INI through ScrBuf (ScrToBuf/ScrFromBuf) instead of BlockRead into
the typed constants from ratioN on (it wrote over helpscr).

Addendum 4.1.64
---------------
simul: BuildChanges (real turn against TSearch(today-1)), TRow.kind 0 = a
line, 3 = mine field; SimStart shows the page at NewTurn also without a
plan. vcs: ManyFights/VCNum/VCQuiet. building: PlsLimitNote. Window suite
0.45 (main.gd): _messages_dialog, _log_new_messages,
_catchup_dialog/_do_catchup.

Addendum 4.1.65/4.1.66
----------------------
4.1.65: building sells with - only parts above the build order need;
nugame NuWinInfo case 5; DrawWebSweetSpots off.
4.1.66: vpadata NS_TAG 'NUSC' (NuScore+NuBonus per turn) and FL_TAG 'FILE'
(name length, name, bytes) for DBFileName(1..6): VPA64CHAT.TXT/.SNT/.SEE,
VPA64SECT<pl>.INI, VPA64DIP.INI, VPA64NOTE.INI. DBGetBlock reads blocks of
any turn, DBRestoreFiles restores missing files after ReadTurnList;
vpaexit KnownTagN=23. simul: no auto start of the check page,
DrawStartHint. scores: ScoreOpenNu/NuChatJump (F10-N <-> Alt-D), NuTable
+/- via DBGetBlock. vpa2: SecSet/SecPanel/SecHover/SecChooseHW (Ctrl-L only
in layer B), SecEvidence (first foreign ship per turn, weight by distance
and turn; auto=0 switches it off). portwin: Output also into VPA64CON.LOG.
c2nu.pl 0.4.38: SNT lines with "D<date>\t".

Addendum 4.1.67
---------------
vpadata DBGetBlock: {$I-} and a FileSize check - a new turn has fpos = end
of file (AddTurn in ReadTurnList); the BlockRead behind it was error 217 in
DBRestoreFiles. simul: ADDON.NUNS -> supplies of own planets and ships
become MC after the host run. vpa4 CMistakes: new seen, psweep, hypwell,
interd; S-IonStorm now Ships/boolinv and checked. vpainit StartC/StartL:
start screen centred (right panel 18 characters). Window suite 0.50:
_race_tag (Race from VPA64NU.INI), crash detection via VPA64CON.LOG.

Addendum 4.1.68
---------------
building RunHost 7aaa (super refit): tube loop 11 downto 1 (LL[11] =
Quantum, planets.nu).

Addendum 4.1.69
---------------
simul GameOverScreen (before DrawStartHint): NuStatus=3 (c2nu 0.4.39
Status, Winners as races), NuWinCond 5 reached or all others without
planets and ships (TRoot score as proof they existed). vpa2: SecBest/
SecTaken (greedy race->slice, hand/marker/own first), freighter weight 0.2,
SecLX/SecLY/SecLW + SecAtLabel, SecChooseHW 400 ly / 250 planets /
ClickKeys; Ctrl-L: ch:=0 and extfeat ShowConnections only outside layer B.
messages: VCR jump own ship > when=turn > any. nugame: NuStatus,
NuWinners. Suites: NuIniFormat 32.

Addendum 4.1.70
---------------
vpa2 SecRad[0..30] (r<slice>= in VPA64SECT<pl>.INI, default 81): circle in
DrawSectors, SecAtPoint, SecChooseHW (Build: planets in the circle, else
the nearest; key C = "Max. Distance").

Addendum 4.1.71
---------------
New sections now live in werkzeuge/port/sec/NN_name.py; mk40.py runs them in
order at its end (same helpers load/lit/save): 10_fixes (VPA-Linux fixes
B1-B13, build queue colours, StickyMouseRange), 20_pvcr (PHost combat:
port/files/pvcralg.pas from PCC2ng through VPA-Linux a2c358a, PCC II licence
in LICENSE-PCC2.txt; config.pas PvcrConfigKey, tcombat CombatPHost, messages
without PVCR.EXE, vcs F5/statistics/forecast when PHOST and not Addon.NU;
AnalysePic x,y int instead of word), 30_ion (IonWarpRange, IonNextPos,
IonDrags, IonDragHost, IonForecastHost; NU unchanged), 40_db (REPR block as in
VPA-Linux, UTIL 56 PHost only; VPA-Linux DBs are DOS format 6 and go through
ConvertDatabase6), 50_rus (CP866 8x8 font for the help window, HelpOutText),
99_version. Russian help: help/vpa_rus.hhh (CP866, CRLF) is now edited
directly; rus_tools/gen.py was the one-time translation.

Addendum 4.1.72
---------------
60_ui: start screen "(c) 2026"; Alt-F2 ($6900) = GoTurn; ShowRules (Alt-F1)
only shows the pointer to the suite; scores Chat lbot (list above the
editor), Write1 EY=312, 15 lines; extfeat EscapeShip: ClickKeys/WheelZoom,
Tab/Shift-Tab/wheel/click. 98_copyright adds the file header.
