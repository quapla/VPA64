German version: LIESMICH.txt

VPA64 4.1.85 - VPA for Windows (64-bit), interim release towards version 4.0
============================================================================
As of: 23.12.2026. Based on the source code SRC_VPA.zip (version 3.83a),
compiled with Free Pascal 3.2.2 for Windows 64-bit.

Start
-----
       vpa64.exe 1 HS541612
from the command prompt. VPA64.MSG, VPA64.HLP, DISTTABL.DAT, VPA64.INI
and RESOURCE.PLN must be reachable.
The first line in the window always shows the version: "-= VPA64 4.1.85 - ...".
If it shows something else (e.g. "VGA Planets Assistant 3.83a"), an older
vpa.exe/winvpa.exe is still running.

PLEASE CONTINUE TESTING WITH A COPY OF THE GAME DIRECTORY.
- The generated TRN file has not yet been checked against a host,
  in particular not the WinPlan format (with REG.KEY).
- Tested under Wine, not on a real Windows.

New in 4.1.85
-------------
New features go into a modern port (Godot) for Windows and Linux; other systems may follow
later if there is demand. Important corrections are still possible here.

- planets.nu, a race that plays more than once (custom games): the second player of a race was taken for
  the first, so his ships looked like your own and his scores replaced yours. Now every player has a number and a
  name of his own, e.g. "The Feds 2", with the rules of his race. Ships, planets, mines, fights, scores,
  messages, primary enemy and diplomacy keep them apart, also when uploading.
- It needs c2nu.pl 0.4.45 (included) and works from the next turn fetched. Turns that are already in the
  database stay as they were. Up to 11 players; more cannot be told apart, c2nu says so.

New in 4.1.84
-------------
- Alt-Shift-E: escape over two turns (planets.nu). Shows only those escape points from which warp 9
  brings you into the warp well of a planet next turn, while an interceptor beside you cannot reach that well. A
  line leads to the planet. Enter sets waypoint and warp 9, Alt-E again brings both back.
- Mass of a foreign ship: C or N on its screen sets fuel and cargo in kt (shown yellow). The burn of a
  tow is counted with it. Empty input = as seen. It holds until VPA64 is closed, the database keeps the seen mass.
- Combat simulator without animation: if a ship is destroyed or captured in more than 74.9 percent of the
  fights (S, Shift-S, W, Shift-W), the explosion or the boarding party is shown at the end. Any key stops it.
  The percentage of captured planets was wrong (0.0) and is right now. W without two units does nothing.
- Planet screen: only K is left of the line of the planet manager, in the column of the C above: white =
  automatic, yellow = by hand, gray = whole game manual.
- Costs of a starbase are shown only on planets where they differ from the usual ones (debris disks).
- Fixed: possible crash when transferring to a ship without data; colour of the mining rate.

New in 4.1.83
-------------
- Planet manager: automatic mode (default). Every new turn all planets are set once when VPA64 is
  started: taxes, buildings, codes. K (planet screen or Alt-R) keeps a planet by hand, it then stays as
  it was last set. A in Alt-R switches the whole game to manual: nothing is set at the start, Enter
  applies the plan. What you change yourself stays in this turn. A turn that was already played with an
  older version is left alone, the automatic mode begins with the next turn (at once: Alt-R, Enter).
- Three ways to tax: money now, max money, growth (never under 70 while they grow). Start phase: the
  first 15 turns of every new planet have a way of their own (natives: money now). G sets the way for
  one planet.
- Rules of the races: tax rate (Federation), highest native tax and assimilation (Cyborg), desert
  advantage (Crystals) are counted and shown on pages 2 and 3. For the Cyborg the plan counts how the natives
  vanish.
- Buildings: few factories and mines where natives pay well (from 170 MC for 1 percent), sell supplies above
  a number, defense posts and fighters of the starbases.
- Map layer R (Shift-R) shows only what was changed in this turn, with the values (6>16%, f+m+d
  built): green = by the manager, yellow = by you.
- Suite 0.46 · window suite 0.60: the step "Optimise planets" (Randgen64, Randmax64) and the button
  randmax.ini are gone. An existing randmax.ini is read once by VPA64. Old lines in VPA64SUITE.INI do no harm.

New in 4.1.82
-------------
- Planet manager (Alt-R): taxes, buildings and friendly codes of all your planets in one go, in
  place of Randgen and Randmax. For every planet it tries all taxes over the next turns and takes the plan
  with the most money, by the rules of your host; early in the game money now counts more. The list shows
  now -> planned, the box below says why. Enter applies, Esc changes nothing, K keeps a planet by
  hand. Pages 2 to 5 are the rules. An existing randmax.ini is read once. The rules are kept in
  VPA64MGR<player>.DB in the game folder, defaults for new games in vpa64\VPA64MGR.DEF.
- Leave out step 2 ("Optimize planets") in the suite when you use the manager, and switch Randmax
  off in the game settings; both would set the same planets.
- Map layer R (Shift-R), below the L: green circle = tax changed this turn, yellow square = by
  hand, red triangle = happiness under 40.
- Moved keys: new random codes on all planets Alt-Q (was Alt-R), the same random code on planets or
  ships with the same code Ctrl-Q (was Ctrl-R), 6-turn range of ships q (was Shift-R; Shift-Q is
  taken). R alone stays.
- Simulation (+), towing: the red lines about tows on the map are gone. The ship screen tells it now:
  a foreign ship whose data you do not know is "assumed to be towed by 14" (also in the real turn); a sure
  tow stays "Being towed by 14". If a tow failed, the towing ship says why in red below its mission, e.g.
  "tow failed: one engine" or "tow of 45 broke: its warp 9".
- Small font: the small texts use the free font Little Character by S M Astrid Bin (SIL Open Font
  License 1.1) instead of the old Borland font. Same widths; umlauts and accents are now right. With
  "Font = VPA64RUS.FNT" in VPA64.INI the small font shows Cyrillic letters.
- Suite 0.45 · window suite 0.59, planets.nu: a turn that is marked done stays done. Before an upload
  the suite asks the server whether it was done already (also when marked in the browser) and marks it
  again afterwards. The list takes over "done" from the server, too.

New in 4.1.81
-------------
- Simulation (+), towing: a foreign ship in tow now comes along (before, the tow was dropped and the
  ship flew on), its mass counts for the fuel. A tow breaks by the rules of the host (planets.nu, PHost
  with its options, THost); ships with one engine or without fuel do not tow; several towers, chains and
  rings are resolved. A tower that fails moves alone. After the turn the towed ship has warp 0 and no
  waypoint. planets.nu: a tow stops before a debris disk or star cluster. Lines on the map of the
  simulated turn say which tow failed and which was only assumed to hold (foreign ship, data unknown).
  The forecast of the next turn (F'cast, Shift-F1, Shift-F2) uses the same rules.
- Simulation, planets.nu: Cloak+Intercept of the Bird Men follows its target like Intercept.
- Costs of a starbase: below the minerals a line in small letters shows what a starbase
  costs here (planets.nu: mining station and base in star radiation, too). Green = lies on the
  planet, yellow = with the cargo of your ships in orbit, red = missing. Supplies count as MC.
  While beaming, the line appears at minerals and money and includes what is being beamed.
- Debris disk (planets.nu): supplies beamed down together with clans now count. The display
  also gives the supplies eaten next turn, how many clans stay for good and with how many
  factories.
- Planet names on the map stand centred above their planets again; since 4.1.1 they were
  shifted to the left. Where planets are close together a name moves below, to the right or
  to the left instead of covering another one.
- Ground combat line (GC) is no longer cut off; behind it, small, the value with the
  defense posts there are now.
- Merlin (planets.nu): experience as in the client, 1 point for each 100 supplies used.
- Alt+E (planets.nu): fields of players to whom you give Safe Passage are no longer
  offered for sweeping, your ships do not sweep them.
- Rebels at 15 to 19 degrees: limit of 90000 clans also in simulation and growth table.
- Statistics by message work again between VPA64 and the DOS versions. Between two
  VPA64 both sides need 4.1.81.
- c2nu.pl 0.4.44: a tow mission with megacredits for a planet (or jettisoned) set in the web
  client went out with 0 MC; now the MC stay in the order. If the ship gets another transfer
  target in VPA64, they stay on board. The fields of the web client which VPA64 does not know
  (pods, pod target, development level, natives, target of the starbase mission) are now sent,
  too, unchanged from the fetched turn.

New in 4.1.80
-------------
- planets.nu, planetoids in debris disks: no growth is shown any more; the limit is 0
  clans, 500 with a mining station, and the loss per turn is given. Also in the simulation
  and the growth table. Losses by overpopulation follow the planets.nu client everywhere.
- Diplomacy (Alt+D), row of the Crystals: the colour shows how safe you are from their
  webs: green = safe, yellow = hits, red = hits and drain, white = unknown.
  planets.nu: at "they offer", PHost: sign in the column Mine. THost reports nothing on this.
- Crashes fixed: click on a foreign ship with an unknown hull; keys n, o, O, p on
  a planet without data; PHost commands (e.g. an alliance) when saving.
- Old DOS files with notes and statistics (VPANOTn.DAT, VPASTAn.DAT) are read
  correctly, VPA64 hung before. A damaged file is reported and kept as .BAD.
- Calculator (Alt+C): large and negative numbers, a message for division by 0, only
  Del clears.
- Ion storms: no more stray trail lines on the map.
- Scores (F10): build points of earlier turns appear also when a turn was saved twice.
- Unlimited fuel (planets.nu): looking at a damaged ship no longer changes its warp.
- Several small fixes: cursor and screen saver after midnight, key 0 in menus, fighters in
  "planet next turn".

New in 4.1.79
-------------
- Cancelling a build order: all parts built for it are sold again and the minerals
  and money are returned. This had not worked since 4.1.65.
- Merlin, Refinery and Aries (planets.nu): the Merlin converts in whole lots of
  9 supplies; alt/ald/alm/NAL count in upper and lower case; the Refinery
  uses duranium, molybdenum, tritanium in this order; NAL also stops the Aries.
- Too little fuel (planets.nu): the ship is shown as far as it really gets.
- Simulation, intercept: the interceptor moves after its target and flies to where
  the target is then; whole chains at planets.nu (by game setting) and in PHost.
- Mines (planets.nu): normal mine fields of a player who grants you Safe Passage or
  more no longer count as an obstacle when choosing a sweep point (Alt+E).
- Friendly codes (? + Enter, THost/PHost): the base codes (PB1-PB9, dmp)
  are now in the list there too.

New in 4.1.78
-------------
- planets.nu, Alt+B: Each race shows only the hulls it can build in this game
  (ship list settings of the game; your own race: the list of planets.nu). Before,
  it listed all variants of all games.
- planets.nu, F5: The hull choice shows only hulls that a race of this game can
  build; ships of the map still with Space. In all games the choice now goes by
  number: with the same beginning of the name the first hull was taken.
- Fuel (planets.nu): Super Transport Freighters with the value of the game
  (usually 70%), and all your ships with "Improved Fuel Economy".
- Game settings (planets.nu): web warnings know the immunity by diplomacy and
  the Sapphire, webs without a friendly code show none; the simulation knows planet
  immunity (scouts, gunboats) and chained intercept.
- Friendly codes (? + Enter, planets.nu): rb1-rb9, bdX and nad/nat/nam
  only where the game allows them; PB1-PB9 and dmp are now listed too.
- c2nu.pl 0.4.42: writes [RACEHULLS] by the rules of the game. This works from
  the next fetched turn; at once if you delete VPA64NU.INI in the game folder and
  start the game with the suite.

New in 4.1.77
-------------
- The full hull name (small font) only in the build screen; the ship screen
  shows the short name again, as before 4.1.75.
- Burn with cloak fuel shows the sum: "Burn: 44+24=68kt".

New in 4.1.76
-------------
- planets.nu cloak fuel as the planets.nu client: the movement fuel of each
  turn is computed with the cloak fuel still on board (D7c, 2 TWD, warp 9,
  213.5 ly: 45+24 = 69 kt, was 44+24 = 68). VPA64.INI [Interface]
  NuCloakFuelModel = Host: the old host order (cloak fuel first). Which
  model is right shows after the next host run in the fuel left in the
  ship (in the example 45 kt with the client model, 46 kt with the host
  model).
- Distance mode: C switches the cloak on/off (now in the help); no stray
  "C" right of the table when the ship does not cloak. Fixed: C in
  distance mode from a planet without data crashed.
- F'cast (cargo after the next turn): "?" for unknown values of foreign
  ships (was -1/ZERO). PHost/planets.nu: a ship short of fuel no longer
  ends with negative fuel in the forecast.

New in 4.1.75
-------------
- planets.nu: up to 255 hull types (was 232; room for new planets.nu hulls)
  and up to 255 buildable hulls per race (4.1.74: 48) - the list of a race
  is no longer cut. The build screen list scrolls in pages of 20 ("Hulls:
  41-60 of 60"). Needs c2nu.pl 0.4.41 (HULLSPEC.DAT with 255 records,
  [TRUEHULL] and VPA64BASEn.INI up to 255 places).
- The VPA64 database stays readable by 4.1.74 (it sees the places 21..48)
  and 4.1.73 (places 1..20). Simulation files of 4.1.74 and older are read;
  the new ones (version 3) only by 4.1.75 - an older VPA64 simply simulates
  again. Do not play a turn with more than 48 hulls with VPA64 4.1.74.
- planets.nu messages: a Dark Sense report on a planet with a long name
  ("...living on Iloinen Frost" / "Planet" / "ID#94") gave "Bad string
  position (VPA64.MSG line 328)" at the start and its minerals/owner were
  lost. VPA64.MSG can now search a line (new line forms "9+", "[text]+",
  "[text]+1"); the planets.nu rules for Dark Sense, Sensor Sweep,
  Exploration and colonists massacred no longer depend on fixed line
  numbers (long planet, ship or race names that wrap). Sensor Sweep
  "Substantial industrial activity" (wrapped) is read again.
- planets.nu: hulls with ids above 105 (e.g. D7c Painmaker) can choose the
  Cloak mission again: HULLFUNC.TXT (planets.nu hull ids) is mapped to the
  hull places of VPA64NU.INI.
- Cloak fuel is part of Burn/ETA, the fuel warnings and the simulations
  (shown as "Burn: 43+24=67kt" = movement + cloak). planets.nu: fuel =
  floor(xv*floor(mass/10)*dist/warp^2/10000) as the planets.nu client; no
  cloak fuel for advanced cloakers (Dark Wing, Resolute, 3033, 1047).
- F11 switches window/full screen like Alt-Enter on every screen; go to a
  saved turn is Alt-F2.
- The build screen shows the full hull name (small font when it is long;
  4.1.77: only there, the ship screen stays as before).

New in 4.1.74
-------------
- planets.nu: up to 48 (4.1.75: 255) buildable hulls per race (was 20; e.g. campaign
  games). The hull list in the build screen scrolls ("Hulls: 21-40 of 48");
  4.1.75: up to 255;
  ships of the places 21..48 can be built and hulls stored. Needs c2nu.pl
  0.4.40 (writes [TRUEHULL] into VPA64NU.INI and the storage of the places
  21..48 into VPA64BASEn.INI). TRUEHULL.DAT keeps its 20 places for other
  tools.
- If planets.nu lists more than 48 (4.1.75: 255) hulls, c2nu prints a WARNING, VPA64 warns
  at the start and shows "+n" in red in the build screen; the rest is cut
  off - those hulls can only be built in the planets.nu client.
- The VPA64 database stays readable by 4.1.73 (hull places 21..48 in an
  extra block). IMPORTANT: after using 4.1.74, do not play a planets.nu game
  with more than 20 hulls with an older VPA64 (before 4.1.74).
- Build screen: "n" (resources of the next turn) showed the whole hull
  catalogue of the race (Alt-B view, "Bird Men <-") instead of the hulls
  you can build. Fixed: Alt-B has a marker of its own, "n" shows the
  buildable hulls, read only.
- planets.nu: planets with ids above 500 (e.g. 501-508 in larger maps) are
  now drawn, can be clicked and found with F7, and count everywhere
  (simulation, lists, ship limit). Before, only their connection lines were
  shown.
- Future simulation: "+" on the real turn now asks "Simulate the next
  turn(s)?" every time, not only the first time.
- Messages (Alt-D, planets.nu): Esc asks "Save message? Y/N" as in F3; Y
  puts the message into the outbox, N throws it away. Ctrl-Enter no longer
  sends (new line).

New in 4.1.73
-------------
- Diplomacy for PHost and THost: Alt-D now also in PHost and THost games.
  PHost: alliance table like planets.nu (ally, ship, planet, minefield,
  combat and vision offers, conditional offers, enemies) from UTIL.DAT
  (records 22 and 54); changes go as PHost commands ("allies
  add/drop/config", "enemies add/drop") with the turn. THost: the alliance
  codes ffX/FFX/eeX are sent via your first ship, whose code is restored
  afterwards.
- Message editor PHost/THost compatible: new list of PHost commands (C in F3
  and in Alt-D) with templates (allies, enemies, remote, give, beamup,
  unload, transfer, show, refit, language, filter, send config ...).
  Outgoing THost/PHost messages are no longer padded to 20 lines (only the
  lines used, as PCC2ng); for WinPlan the editor shows the length (at most
  600 characters).
- Friendly codes: "?" and Enter lists the special codes (FCODES.TXT from
  PCC2, built in; a FCODES.TXT in the game or VPA64 directory replaces it,
  XTRFCODE.TXT of the game adds to it). R/Ctrl-Q never make a special code;
  warning for registered-only codes.
- PHost combat simulator (F5): planets with damage, beams, fighters and bays
  from defense and base, with PlanetsHaveTubes also tubes and base
  torpedoes; Lizards up to 150% damage; Fed bonus; ExtraFighterBays and
  engine shield bonus per player. X / Shift-X sets the experience level
  (PHost 4); real ships and planets bring their level from UTIL.DAT.
- PHost options per player: pconfig.src values (mine odds, decay, sweeping,
  cloak fuel, maximum income, recycle rate ...) are read for each player.
  Battle order follows the PHost/THost rules (negative codes only in
  PHost). A "% PCONFIG" section counts as PHost section;
  CrystalsPreferDeserts is read (the old wrong name still works). More
  than 256 configuration keys work now.
- UTIL.DAT (PHost): records 1, 2, 53, 58 (explosions, mine hits) are shown
  on the map with X; 14 (wormholes: position, mass, stability,
  one-way/bidirectional), 33 (host objects, also Ufos 101+ from SKOREn.DAT,
  also unpacked from the RST), 31/53 (minefields after sweeping/explosion),
  47 (planets that do not exist are hidden), 38/43/48/51 (PAL, minefield
  quota, host scores: PAL column and U on the score screen). Short records
  of older PHost versions are read correctly; "planet visited" no longer
  wipes other planet info.
- Experience (PHost 4): points, level name and "next level in about N turns"
  on the ship and planet screen. Ctrl-F1 explains a wormhole or the
  experience levels of a ship.
- Security: files sent in UTIL.DAT (records 34 and 59) are checked; paths,
  programs and game/VPA64 files are refused ("util.dat file transfer
  refused").
- PHost movement: ships flying west or south were predicted 1 ly short on a
  partial move (PHost rounds away from zero); now exact.
- Chunnel per host: PHost needs 51 kt fuel in the initiator, the mate needs
  fuel; THost minimum distance as the host computes it (100 ly); allied
  chunnels only with a ship alliance both ways.
- WinPlan turns no longer need VPH35.DLL (VPA64 computes the keys itself,
  as PCC2ng).
- Start: the console's Quick Edit is off while VPA64 runs (a click into the
  window no longer stops it); no DirectDraw scan at start; VPA64START.LOG
  counts from process start.
- Changed behaviour: PHost games without pconfig.src now use the PHost
  defaults (EngineShieldBonusRate 0% instead of 50%, MineSweepRange 10).
- planets.nu slices (Shift-B): Ctrl-J (was Ctrl-L) chooses the homeworld of
  the slice at the cursor among the planets inside its circle; for a slice
  with an X the circle lies around the expected place. No planet inside:
  "enlarge it with Ctrl-H". Ctrl-H sets the circle radius in ly (81 = warp 9,
  1-3000); the key C of 4.1.70 is gone. Ctrl-L shows the planet connections
  on layer Shift-B again.

New in 4.1.72
-------------
- Saved turns (so far F11) also with Alt-F2 - in some setups F11 switches
  the window like Alt-Enter (4.1.75: F11 always switches the window).
- Alt-F1: the help files (formerly VPAHELP.INI) are in the VPA64 Suite now
  ("Help files").
- Alt-D: a new message has at most 15 lines (as in F3); the older messages
  move up while writing and stay visible.
- Alt-E (escape points): zoom with Tab/mouse wheel, a click chooses.
- Start screen: "64-bit rewrite (c) 2026 by Steffen Frey".

New in 4.1.71
-------------
- PHost combat built in: combat recordings of PHost games play inside
  VPA64, PVCR.EXE is no longer needed. The combat simulator (F5), the
  combat statistics (N) and the simulation's combat forecast use the PHost
  rules and the pconfig.src values in PHost games. From PCC2ng (Stefan
  Reuther) through VPA-Linux (Pablo Romano Gomez).
- Ion storms in THost and PHost follow the host rules: speed (over 250 MeV
  warp 8, radius below 200 warp 6, else warp 2-4), heading change up to 10
  degrees (PHost before the move). S-Drag, Alt-I, the simulation and the
  map check the drag the same way. Alt-O shows the storms 1 and 2 turns
  ahead. planets.nu stays as it was.
- PHost repair reports (UTIL.DAT record 56) are kept per turn and shown in
  F3 as "HOST REPORTS".
- Databases of VPA-Linux are taken over at the first start (like old DOS
  databases; the old file stays as a backup).
- Russian help: complete and up to date with the English one, with a
  Cyrillic font in the help window. Switch on in VPA64.INI:
  [System] HelpFile = VPA64_RUS.HLP
- Fixes from VPA-Linux: Super Spy on a lost planet, Space Dock messages with
  planets of the same name, emergency save after a crash inside a menu,
  crashes with incomplete foreign ships and with ShowMaxPop, saving INI
  files, Ctrl-F10 colours, right panel after the fleet report.
- PHost build queue: the position is coloured by its share of all bases.
  New setting StickyMouseRange (VPA64.INI [Interface]).

New in 4.1.70
-------------
- Slices (Shift-B): every slice has its own homeworld circle, default
  81 ly. The Ctrl-L chooser shows "HW Circle: 81 ly"; C asks "Max.
  Distance" and changes the circle of this slice. Ctrl-L offers the
  planets in this circle (the 400 ly are gone).

New in 4.1.69
-------------
- End of the game: when the game is over (planets.nu says so, the win
  condition "all planets" is reached or - with every host - the others
  have neither planets nor ships left), VPA64 shows the final standings
  at the start, with a cup when you won: "VICTORY IS YOURS!". For
  planets.nu this needs c2nu.pl 0.4.39.
- Slices (Shift-B): each race is given to one slice only; races you set
  by hand and your own come first. Freighters hardly count any more (every
  race builds them). The name of a slice stands at its circle, the pointer
  on the name shows the panel; the panel shows the whole hull name of the
  first ship seen.
- Ctrl-L (homeworld of a slice): all planets within 400 ly, a click on the
  map chooses, a double click or Ctrl-Enter sets. The "Max. Distance"
  question no longer follows.
- Combat recordings: the jump goes to your own ship (else to the one seen
  this turn), no longer into empty space.

New in 4.1.68
-------------
- Super refit (Fed): Quantum torpedoes (planets.nu) are recognised; before,
  the next best tubes (e.g. Mark 1) were shown.

New in 4.1.67
-------------
- Fixed: crash at start with "Read past end of file" (error 217) when a
  new turn was not in the database yet.
- Simulation: in games without supplies the supplies produced are kept as
  MC (planets and ships); nothing to load any more.
- Common Mistakes (Shift-F11, Configure): every check can be switched off,
  new S-Seen, S-HypWell, S-Interd and P-Sweep; S-IonStorm now really
  switches the S-Drag group.
- Start screen: all texts centred, the whole version number underlined,
  with "64-bit rewrite 2026 by Steffen Frey".

New in 4.1.66
-------------
- Start: VPA64 starts with the normal screen again. On the right a line
  "Sim plan: Alt-S" or "Changes: Alt-S" tells whether Alt-S shows the plan
  of the last simulation or the changes since the turn before. The page
  no longer opens by itself.
- NU table (F10, N): + and - go through the turns (from now on each turn
  is stored in the database). Enter opens the mail page (Alt-D) of that
  player, P the player page. From Alt-D, F10 or N go back to the NU table
  (on the mail page F10).
- Own messages (Alt-D) show date and time when known (sent messages with
  the time they were sent).
- Homeworld slices (Shift-B): with the pointer in a homeworld circle the
  panel on the right shows the slice, the race (own name, map marker,
  first ship seen or seen most), the homeworld (guessed or set) and the
  keys. Ctrl-K: type the name in the panel. Ctrl-L: choose the homeworld
  from the planets by their distance (Enter sets, Del goes back to the
  guess). The race of a slice is now also guessed from the foreign ships
  seen (earliest turn, nearest) and shown like "Lizards? T7 LCC".
- Database: the game history is kept in the database - the NU scores of
  each turn and the working files of the turn (messages of the players,
  slice names and homeworlds, diplomacy, notes). Given only the database
  in an empty folder, VPA64 restores these files.
- Player page: the date of the profiles stands at the top under the line.
- Title lines of the screens: the line under the title goes to the right
  edge.
- What VPA64 writes into its own window also goes into VPA64CON.LOG (the
  window suite shows it while VPA64 runs).

New in 4.1.65
-------------
- Build yard: "-" no longer sells parts the build order of the base needs
  (planets.nu built with parts VPA64 showed as sold).
- VCR: the jump goes to the right object (before e.g. ship 24 instead of
  planet 24).
- Score page: with "all planets" it shows how many are still missing.
- Map: the sweep points of webs only in the Alt-E chooser.

New in 4.1.64
-------------
- Compare page (Alt-S, and by itself at a new turn): first the plan against
  the real turn (if there was a simulation), then a line, then the changes
  since the turn before (ships, planets, mine fields) - also without a
  simulation. Enter goes to the object; T takes over the selected orders,
  A all, N/Esc nothing.
- Combat simulator without animation: S computes N fights (N switches
  1, 10, 100, 1000, 10000) and shows the averages (average sign) and how
  often each side was destroyed or captured. The host knows only 119
  random seeds; beyond 119 fights only the Anti-LeftWin draw varies.
- Build screen (planets.nu with a ship limit per player): "Ships 23,
  limit 21: no build" when the limit is reached.

New in 4.1.63
-------------
- IMPORTANT, data bug fixed: since 4.1.61 the sweep calculation (mine
  fields on the map, Alt-E) wrote each ship's mission number into its
  molybdenum. It was saved for every ship changed in the session;
  planets.nu then refused the turn ("Mol value does not match"). Fetch
  affected turns again with 4.1.63.
- Alt-E in a mine field: points are offered also when the ship stands in
  a field or the way leads through one (a warning only). With the pointer
  in several foreign fields, the points of all of them are offered. Click
  chooses, Ctrl-Enter or a double click sets; then the distance mode ends
  (also for the escape points).
- Help: after the simulation help, F1 always showed it; fixed. The help of
  the compare page clears the screen first. General and ship help no
  longer overlap; the ship list symbols have their own page (O).
- Text in the info panel starts one character further right.

New in 4.1.62
-------------
- Aggregator Class Interdictor (planets.nu): Alt-E on an own interdictor
  shows per warp the radius, the mass limit and how many foreign ships
  (seen this turn) the field would hold; arrows choose, Enter sets the
  warp. Foreign ships in an own sure field get a red ring on the map and
  "held by n" in the ship screen. Alt-E on an own ship in a foreign field
  says that it can only stay, come closer, or leave by HYP or a chunnel.
  Hyperjumps and chunnels are exempt; cloaked ships are still held
  (note "cloaked").
- Simulation: the field holds ships and blocks towing.
- +: only "y" starts the simulation. Any other key, a mouse click or a
  mouse move cancels; the key is then executed as usual (+ itself does
  nothing).
- Black window: the picture is now shown again four times a second, also
  while VPA64 computes (e.g. at the start, or while working on the other
  screen). During the start the bottom line says what is happening; the
  times go to VPA64START.LOG in the game folder.

New in 4.1.61
-------------
- Alt-E: if the course to a sweep point crosses another foreign field, the
  point is no longer left out. It can be chosen; the info field says which
  field the course crosses and what is expected of it by then: swept away
  by your own sweepers (mission Mine Sweep in range), shrunk to which radius
  (course free then), or still in the way (dark yellow, with radius and
  turn).
- Simulation: Alt-S shows the evaluation of the last simulation again.
  + on the real turn now asks "Simulate the next turn(s)? (Y/N)" and starts
  it with Y; after that + goes on without asking.

New in 4.1.60
-------------
- Hyperjump ship (planets.nu): the warp well points that pull a jumping
  ship to the planet turn light blue as soon as the ship is chosen (also
  for the distance line with Space). Until now only after the next full
  redraw of the map, e.g. when zooming.

New in 4.1.59
-------------
- If a web has no sweep point outside it (large webs), Alt-E shows in red
  the points up to 1 ly inside the web from which the ship sweeps it; the
  course goes in only briefly at the end.
- Alt-E now offers the chooser for normal mine fields too: points dark
  gray (light cyan for two fields), they stay while zooming; Enter sets
  the waypoint.
- The info field only says what goes wrong: "no sweeping" (mission not
  Mine Sweep or no fuel) or how many mines are left after the first sweep.

New in 4.1.58
-------------
- Sweep points by the planets.nu host order (help.planets.nu: sweeping
  before decay, movement after; sweeping and mine hits refer to the
  circle before the decay). A ship arriving in host run k must stay
  outside the web after k-1 decays (else it is hit on arrival) and stand
  less than 1 ly outside the web after k decays (then it sweeps in the
  next run). The first condition was missing - so the point of ship 26
  (NU-FED-L9, turn 22) lay in the web. Large webs shrink more than 1 ly a
  turn: there is no sweep point from outside there, VPA64 says so.
- Points whose course leads through a foreign mine field or web are left
  out (ship 26 flew through W11 and was caught). If the ship itself stands
  in a field, VPA64 says so.
- Light cyan: points where a second field is swept at the same time.
- The chooser's data stand on the right in the info field; the
  coordinates at the top and distance/time/fuel below follow the point.
- In the distance display (Space) "Alt-E: sweep Wn" appears when the
  pointer is in a foreign field.
- Normal mine fields: the sweep ring by the same rule (sweep range 5 ly),
  light blue, light cyan for two fields.

New in 4.1.57
-------------
- Alt-E goes by the mouse pointer (ship selected, or the distance line
  drawn from the ship with Space):
  - pointer in a foreign web (planets.nu): the chooser of the sweep points
    the ship really reaches (yellow, the chosen one white). Arrows choose,
    Enter sets the waypoint. Tab, Shift-Tab and the mouse wheel zoom during
    the choice too; the line at the bottom gives the distance in ly. The
    light green points (today's web) are hidden meanwhile.
  - pointer in a foreign normal mine field: the safe sweep ring (outside
    the field, at most the sweep range from its edge) is shown light blue,
    for the ship's arrival turn.
  - otherwise the escape points as before.
- The chooser no longer comes by itself when a waypoint is set; Alt-W is
  gone.
- What the points mean: light green = sweep points of the web as it is
  today (a ship that stood there now). Yellow = only in the chooser,
  computed against the web of the arrival turn (it decays until then).

New in 4.1.56
-------------
- Super Refit (Federation): if a ship is built at the same base at the same
  time, the new ship takes its engines, beams and tubes from the storage
  first; the preview "New Equipment" counts only with the rest. Until now
  it showed parts the new ship already uses up.
- Combat simulator (F5): starts without animation, the result is there at
  once. V shows the last fight as a film, A switches the animation back on
  for this session.

New in 4.1.55
-------------
- Web sweep points (planets.nu): the light green points at the edge of a
  foreign web hold for the web of today. Until the ship arrives, the web
  decays a bit in every host run (for large webs more than 1 ly of radius
  per turn), and the point then lies outside - the ship sweeps nothing (as
  happened in NU-FED-L9). Now every point is checked against the web of its
  own arrival turn:
  - Setting a waypoint (Space, Ctrl+Enter) with a ship with beams close to
    such points: the chooser comes up as with the escape points (Alt-E) -
    all fitting points yellow, the chosen one white with the course. Arrow
    keys choose, PgUp/PgDn ten on, Enter takes it, Esc keeps the clicked
    point.
  - Alt-W on an own ship: the same chooser for the web near its present
    target.
  The line gives the arrival (T+n) and the web's radius then.
- Simulation: + no longer starts it by accident. Start it with Alt-S;
  afterwards (in this session) + - = work as before. In the simulation
  Alt-S shows the compare page. + without a simulation shows a hint.

New in 4.1.54
-------------
- Map: the mouse wheel zooms (forward closer, back farther away), like
  Tab and Shift-Tab. One step per notch, at most one every 0.35 seconds;
  further notches in that time do not count. It stops at the closest
  level or the whole map. Only on the map, not in windows and lists.

New in 4.1.53
-------------
- Build screen: The letters of the special abilities are now green like
  the other keys of the build screen (white in 4.1.52).

New in 4.1.52
-------------
- Starbase build screen: In the blue line with the special abilities of
  the hull, each ability has a white letter - the first one that is still
  free (B, T, N, S, U, Q, F are keys of the build screen, and each letter
  is used only once). The letter opens a short help on the ability; for
  planets.nu, below it is the text that planets.nu has for this hull
  (from c2nu.pl 0.4.37 on, after the next download).
  Applies to all game types (HULLFUNC/PHost and planets.nu).

New in 4.1.51
-------------
- Simulation, more accurate again:
  - Starbase orders after movement: Refuel (own ships at the planet are
    refueled with the planet's neutronium), Load Torpedoes (from the
    starbase storage), Repair Base (damage 0), Force a Surrender (foreign
    ships with the planet's friendly code or without fuel become yours).
  - Towing: The tow order stays in place, the towed ship keeps its own
    waypoint and warp for the following turns.
  - Mass is no longer corrected twice during movement (fuel consumption
    was too low).

New in 4.1.50
-------------
- Starbase orders: In the order list (o on the starbase page), "?" shows
  one or two sentences for each offered order on what it does (including
  the planets.nu orders). Bottom right is the hint "? - what they do".
- Simulation (4.1.48) corrected - the host calculation comes from the
  preview and made assumptions there that are wrong for real future turns:
  - Cargo of every own ship was counted onto the planet without
    subtracting it from the ship (minerals doubled). Now only with the
    starbase order "Unload Freighters", only unarmed own ships, and the
    cargo leaves the ship.
  - What a ship receives or gives at its starting planet (gather missions,
    bdm, unloading) was lost or doubled for ships that fly away.
  - Colonists dropped on own planets: no ground combat any more, they
    are added (also applies to the preview).
  - Colonize (mission 6) really takes over an unowned planet.
  - Recycling at the starbase before movement; Maximize Defense now
    raises the starbase defense (also preview); Super Refit takes the
    torpedoes from the starbase storage; Chunnel only takes ships of the
    chunnel ship along; fighter building allows no negative MC.
  - No longer in the simulation: cloning, pillage/RGA (no reliable
    rules) and the old mine calculation of the preview (the simulation
    lays its mines itself).

New in 4.1.49
-------------
- Diplomacy (Alt-D): A yellow envelope on the right of the line shows
  new messages from this player. Enter reads them, then the envelope
  disappears. Which messages have been read is stored in VPA64CHAT.SEE in
  the game directory; if the file does not exist yet, the messages of
  earlier turns count as read.

New in 4.1.48
-------------
- Future simulation (for all game types): "+" in the current turn
  calculates the next turn in advance with your orders (SIMULATION T+1,
  red at the top right and below the turn number), further "+" goes on to
  T+2, T+3 ..., "-" one turn back, "=" back to the real turn. In each
  simulated turn you give orders as in a real one; the turns after it are
  recalculated with your input.
  - Your own side is calculated: movement (towing, HYP, chunnel,
    intercept, gravity wells, ion storm drift), fuel, cargo, colonizing,
    taxes, happiness, growth, mining, structures, new starbases, new
    ships from build orders, laying mines, minefield decay, ion storms
    moving on. Foreign ships continue on their seen course (into a gravity
    well: onto the planet).
  - Combat: If an own ship is at a visible enemy (or as attacker at a
    foreign planet with defense), the combat simulator calculates 24
    fights. "FIGHT: dead 80%" in the ship line, a red cross with a
    percentage on the map, a skull in the object list. Unknown enemy
    armament counts in full (cautious).
  - Nothing is saved or sent in the simulation: F2, Alt-X, messages,
    notes and diplomacy (Alt-D) report "Simulation: not here". If VPA64
    crashes in the simulation, it switches back to the real turn and only
    that one is saved.
  - The simulation is stored in VPA64SIM<race>_<turn>.DB (one per turn,
    kept as a reference). When saving, VPA64 recalculates it with the
    final orders of the real turn.
- Reconciliation (Alt-S, automatically on the first start of a new turn):
  the real turn against the plan of the previous turn, largest
  deviations first. Space selects, A takes over all planned orders, Enter
  the selected ones, N or Esc none. What no longer fits is adjusted and
  listed (cargo as much as available, warp so that the fuel suffices,
  structures as many as affordable, taxes below the riot limit, intercept
  target gone: waypoint at its last location). The new simulation starts
  with the orders of the old one.
- Help: page "Simulation" (F1, then =).
- Limits: The simulation knows no enemy orders, no cloaked ships and no
  randomness; the further ahead, the coarser. New ships get the lowest
  free number and an empty tank. Mine sweeping is not calculated.

New in 4.1.47
-------------
- Umlauts in player messages: VPA64 works internally with the DOS
  character set (codepage 437), as the keyboard delivers it. c2nu.pl
  0.4.36 converts from planets.nu (UTF-8) to codepage 437 when
  downloading and back when uploading. The message reader (F3) now shows
  ae, oe, ue, ss and the capital umlauts correctly; previously a Russian
  character appeared there (the upper half of the screen font is
  Cyrillic).
  If you need the Cyrillic font: VPA64RUS.FNT is included; enter
  "Font = VPA64RUS.FNT" in VPA64.INI.
- Chat (Alt-D), writing: up to 20 lines of 40 characters, wrapped the way
  the message arrives. Enter starts a new line (paragraph), Ctrl-Enter
  puts the message into the outbox, Esc cancels (with a confirmation
  prompt if there is already text). Arrow keys, Home/End, Del and
  Backspace for editing. It remains a normal outgoing message (F3).
- Chat (Alt-D): capital Oe and Ue in their own, more readable form.
- Gravity wells: If an own ship with hyperdrive is selected (planets.nu),
  the points onto which a hyperjump is pulled are light blue; the points
  exactly 3 ly horizontally/vertically remain blue.

New in 4.1.46
-------------
- Escape points, Alt-E: shows all escape points for the selected ship's
  warp around it (warp 0: warp 9; gravitonic hulls double range) as
  yellow crosses on the map. Arrow keys select the point (white, with a
  line from the ship), Enter sets the waypoint, Esc cancels. Below are
  target, distance and whether a tow is broken. If an escape point is
  already set, Alt-E restores the old waypoint. The yellow line at the
  top that overwrote the preview no longer exists.
- planets.nu, hyperjump: If the jump ends exactly 3 ly horizontally or
  vertically next to a planet, the gravity well does not pull it to the
  planet (the planets.nu client calculates it the same way); everywhere
  else within 3 ly it does. Warning in the ship window "HYP: 3ly off
  #<planet>" and in Shift-F11 "S-HypWell".
- Cargo dialog: The colonist line again shows how the colonists on the
  planet develop with the entered amount (growth and maximum) - had
  accidentally been missing since 4.1.28. "Unload to <planet>" is
  dropped; the natives are shown in its place.

New in 4.1.45
-------------
- Shift-B, own ships: two sweep borders (200 ly) - actual (ships with
  mission Sensor Sweep) light green dashed, possible (every own ship that
  could sweep, i.e. without bioscanner) green with long gaps.

New in 4.1.44
-------------
- Shift-B: the sensor sweep (200 ly - who can find out who owns a
  planet) is now light red dashed instead of orange. The scan range of
  enemy planets is red dotted like that of the ships.
- The own sweep circle only around ships with the mission Sensor
  Sweep - without this mission a ship does not sweep.
  For enemy ships the mission is unknown; their circle shows where they
  could.

New in 4.1.43
-------------
- Who sees whom (planets.nu): Ships and planets see foreign ships within
  the game's scan range (usually 300 ly). Planets themselves are visible
  everywhere anyway (except in "Explore Map" games); their owner and
  contents are revealed only by a ship in orbit or by the sensor sweep
  (200 ly, only with more than 15 factories or 20 mines, below 16
  defense posts, not in a nebula).
- S-Seen (Shift-F11): an own ship in a nebula is only visible within the
  nebula visibility range at its location (4000 / (density+1) ly); a
  cloaked ship (mission Cloak, fuel on board) counts as invisible, in a
  nebula only with Advanced Cloak.
- P-Sweep: not for planets in a nebula - the sensor sweep does not work
  there.
- Shift-B: known enemy planets also get the outer scan border (light
  red dotted).

New in 4.1.42
-------------
- Alt-D, messages: what you write there becomes a completely normal
  outgoing message (F3, MESSn.DAT) - there it can be edited or deleted
  like any other. The chat shows the waiting ones (yellow) from the
  outbox, i.e. also changes from the message editor. In your own line
  the message goes to every other player.
  The text is wrapped into lines of 40; c2nu 0.4.34 joins them back into
  running text when sending.
- Profile page (P), "Played with you": fixed columns - year, game,
  player, "you: race place", "he: race place" (1st, 2nd, 7th ...).
- Shift-B: what the enemies see - around their ships of this turn the
  game's scan range red dotted (usually 300 ly), the sensor sweep orange
  dashed (200 ly). Likewise your own side: scan of own ships green, of
  own planets light green dotted, sensor sweep of own ships green
  dashed. With several ships/planets only the common outer border.
- Shift-F11 (common mistakes): S-Seen = own ship within sight of an
  enemy; P-Sweep = own planet in the sensor sweep range of an enemy
  ship which can be noticed under the NU rules: more than 15 factories
  or more than 20 mines and fewer than 16 defense posts (each post
  lowers the chance by almost 7 %).
- Shift-B: Ctrl-K names the slice under the cursor yourself (e.g.
  "Robots" or "Feds HW 1234"; empty = automatic again). Your own names
  are shown in white and take precedence; otherwise a map marker with a
  race name near the homeworld of the slice applies, otherwise the race
  whose planets are seen most there (with "?"). Stored in
  VPA64SECT<n>.INI.
- The letters "B" and "K" at the top right no longer leave remnants when
  switched off; the horizontal frame line ends before the "B".

New in 4.1.41
-------------
- Alt-D: players who have already played with you are shown with a white
  name; the profile page (P) shows "Played with you" - the games played
  together with races and places (green = you ahead, red = he ahead).
  Fetch profiles again with [S] or [I] of the suite.
- Shift-B: the slices get races - from your map markers (Ins, text with
  race names like "Robots", "HW? FED" near the homeworld of the slice)
  or, with "?", the race whose planets are seen most there. Your own
  homeworld is your own 50-degree world with the most colonists; foreign
  homeworlds with a known different climate are excluded; the distance
  to the center may differ considerably from your own (the angle counts
  more). Switching off deletes the layer completely.

New in 4.1.40
-------------
- Map layer Shift-B (planets.nu): homeworld sectors. With "homeworlds in
  a circle" the homeworlds are on a ring around the center, equally
  spaced from each other. VPA64 searches for the planets with the pattern
  of the game settings (verycloseplanets within 81 ly, closeplanets
  81-162 ly, then empty up to otherplanetsminhomeworlddist), places your
  own homeworld on the ring and divides the map into a pie slice per
  player: dashed borders, green circle = own homeworld (warp 9 range),
  red dashed = probable foreign homeworld, brown cross = expected, but
  no planet fits; at the edge "+1", "-1" ... = neighboring slices. An
  estimate - for the beginning and for border negotiations. Legend in
  the help (L).

New in 4.1.39
-------------
- Score screen (F10) and diplomacy (Alt-D): from one you go directly to
  the other with Alt-D or F10.

New in 4.1.38
-------------
- Diplomacy (Alt-D): your own line stays empty to the right of the stars.

New in 4.1.37
-------------
- planets.nu: Messages from the outbox (F3) are really sent with the
  upload (c2nu.pl 0.4.33) - previously they never arrived.
- Messages (Alt-D, Enter): your own sent messages stay visible in all
  turns, not only in the turn they were sent.

New in 4.1.36
-------------
- Score screen (F10), planets.nu: once the victory condition is reached,
  the line "Win" shows the countdown from the host message: green
  "reached - hold 2 more turns", red if an opponent holds it. The message
  reader stores this in VPA64WIN<n>.INI when reading in a new turn.

New in 4.1.35
-------------
- Diplomacy (Alt-D): your own player has a line (no relation to
  yourself, otherwise everything: profile, advantages, messages). Its
  messages: the public ones and all you wrote yourself; what you write
  there goes to all players.
- Messages: each one only once (previously some came twice - as a
  message and as a game message), ordered by time, your own on the right.

New in 4.1.34
-------------
- Player profiles (planets.nu): Alt-D shows an assessment of every player
  in the column "Exp" (1-5 stars). P opens his profile page: country
  according to flag and time zone, member since, last seen, turns played
  and missed, wins and podium places, drops, what he has achieved with
  the current race, and his last games. PgUp/PgDn changes the player.
  The suite fetches the data (once automatically, again with [I];
  c2nu.pl 0.4.32).

New in 4.1.33
-------------
- View ships of all races with Alt-B (previously Shift-B; Shift switches
  the map layers), on the map and in the build screen. It starts at the
  top with the race (your own or that of the selected ship): Left/Right
  changes it, the arrows blink as in the M.O.T.; arrow down goes into the
  hull list, arrow up on the first hull goes back to the race. For
  viewing only (costs, equipment, cargo). Esc leads back, from the build
  screen back into the build screen.
- The hulls are sorted by hull tech level; the list scrolls with
  up/down (also PgUp/PgDn) and stops at the bottom and top.
- planets.nu: all hulls a race may build, not only the player's 20
  (e.g. D7c of the Fury).
- The normal build screen is as before again.
- The blue line below the hull now also says "Cloak" if the hull can
  cloak; the frame lines next to it stay in place.
- Esc in the view-ships screen opened the Borgculator when a planet was
  selected.

New in 4.1.30
-------------
- Messages: planet names from planets.nu longer than 20 characters are
  recognized (previously "Actual planet name ... is unknown").
- Ctrl-O, Ctrl-U and Ctrl-W no longer exist in VPA64: VPA64.INI,
  VPA64ADDON.INI and the mistake list VPA64CM<player>.INI are edited by
  the VPA64 Suite with [O].
- Combat simulator: starts without sound and with speed 7 on every
  program start.
- Build screen (planets.nu): below the hull it says in blue which special
  abilities planets.nu gives it.
- Help: Shift-F11 jumps from the help back to the mistake list; credits
  with version number; combat simulator page fits into the frame; the
  page on the score explains the planets.nu table (N) and the advantages
  (A); the map legend shows web mines (hatched) and their approach
  points.
- Screen saver: VPA64.INI in the package with ScreenSaverTime = 5
  (minutes).
- View ships of other races (Shift-B): with a selected ship its hull
  appears, otherwise - now also with a selected planet - a list of the
  races with their players. The build screen then shows hull, equipment,
  cargo, mass, costs and minerals, but builds nothing. With R / Shift-R
  you switch there to the next / previous race, also in your own build
  screen (then for viewing only). With planets.nu the player was
  previously taken instead of the race, so Shift-B often found nothing.
- Planet window: The income is shown in yellow if the planet already
  pays the maximum (5000 MC) - more tax then brings nothing more.

New in 4.1.29
-------------
For planets.nu (2026 rules):
- Aggregator Class Interdictor: With the mission "Interdict" the ship
  holds a field with the radius warp^2 ly. Ships with less hull mass than
  the field strength cannot move away from it, and no ship can be towed
  inside the field. Strength = (warp of the engine)^4 / warp^2, e.g.
  transwarp at warp 9: 81 ly / 81 kt, at warp 7: 49 ly / 134 kt.
  * Ship window: green "Field 49ly <134kt" for your own interdictor, red
    "INTERDICTED by .." if an own ship wants to leave a foreign field,
    red "TOW BLOCKED" if towing is to take place inside the field. For
    foreign interdictors VPA64 knows neither mission nor engine: yellow
    "Interdict?" assuming transwarp.
  * Map: circle around the field (own solid, foreign dashed).
  * Shift-F11: "S-Interd" and "S-TowBlk".
- Hardened mines (game setting hardenedmines): fighters do not sweep
  mines of the Robots - the sweep preview no longer counts them.

For all hosts (THost and planets.nu):
- Escape points, Alt-E: If a foreign ship is at the same location, it
  can intercept or tow your own. The ship window then shows yellow
  "Enemy here: Alt-E". Alt-E sets a long waypoint in the direction of the
  previous one that ends on an escape point: a point slightly beyond
  warp^2 ly, which the pursuer with the same warp misses by 1 ly because
  of the rounding in the movement formula (warp 9: e.g. 76.30 instead of
  75.30). The long waypoint also breaks a tow if the ship has at least
  25 kt fuel and two engines and is not slower than the tower. Alt-E
  again restores the old waypoint.
  Gravitonic ships get their own escape points (double range). The
  points match the tables in McNimble's Toolkit (Kero van Gelder) for
  planets.nu. Not for PHost.

Help: new page "Ship warnings" (in the ship help with W) explains all
hints of the line below the ship status. The map legend shows the storm
preview, the drift line and the interdiction field, the mistake list page
the new S entries, the mine page the hardened mines.

New in 4.1.28
-------------
- Planet display: The single white "C" to the right above the colonists
  is the key for the ground attack estimate (C selects the attacking
  race). In front of it there is now a gray "GA-", so you can see what it
  belongs to. It no longer appears in the cargo display - there the key
  had no effect and the "C" stood next to the supplies line.
- Cargo display when unloading onto a foreign planet: The line with the
  natives was written twice on top of each other ("4975322 of Bovinoid"
  and "has 4975K of Bovinoid") - hence the garbled characters. Now only
  once.
- Ship display: The preview after the host run ("Beam'd", "Pill:",
  "Refit") erased the last equipment line and was cut off at the right
  edge ("Beam'c"). The heading is now on the right in the colonist line.

New in 4.1.27
-------------
- Ion storm drift (THost, PHost and planets.nu): Ion storms first move on
  by their speed and then shift every ship inside them by 0.75 x warp^2
  light years in their direction - before the ship's movement. VPA64 now
  calculates this in advance for the next turn:
  * Ship window, line below the status: red "ION DRAG 37ly 52%" -
    the ship will be in the storm next turn (class 4/5, from 150 MeV) and
    will be shifted; the percentage estimates how reliably the target is
    hit after the correction (storm course change +-10 degrees,
    gravitational field of the planets included). Yellow "Ion aimed": the
    waypoint is already shifted against the drift. Red "INTO ION STORM":
    the ship's target lies where the storm will then be - it will only be
    shifted in the turn after.
  * Alt-I on an own ship shifts the waypoint back by the drift, Alt-I
    again undoes that. If warp is at 0, VPA64 points this out. In
    distance mode (Space) Alt-I remains the drift prediction as before.
    The corrections are stored in VPA64ION<player>.INI in the game
    folder and apply only to this turn.
  * Map (ion storms on, key I): dashed circles show where the storms
    will be next turn; a line from the own ship shows the drift (red =
    not corrected, yellow = corrected).
  * Shift-F11: red "S-Drag" (not corrected, with x/y of the drift),
    yellow "S-DragFix", red "S-DANGER" from 400 MeV, red "S-IonIn" for
    ships flying into a storm, green "S-Ionstrm" for weak ones.
  In planets.nu clouds of several storms are added together
  (NU-NuIonStorms). Whether the correction works exactly like this in
  planets.nu has to be seen in a running game.

New in 4.1.26
-------------
- Bug: Shift-F11 ("common mistakes") crashed in planets.nu games with ion
  storms (access violation in MYMAX) when "NU-NuIonStorms" was on. The
  bug was already in VPA 3.83a. The cloud warning "I-Cloud" is only
  correct now. The second error
  on exit ("Updating game data ... 998") was just a consequence of it.

New in 4.1.25
-------------
- Bug: If the suite was in a deep folder (path longer than 79 characters,
  e.g. under Documents or OneDrive), VPA64 did not find RESOURCE.PLN in
  the main folder of the suite and aborted with "Can't read file
  RESOURCE.PLN", although the check [C] of the suite had found it. The
  same applied to the other shared files (PLANET.NM, HULLSPEC.DAT ...).
  The limit is gone. (GitHub issue #1)
- If a file is really missing, VPA64 now names the folders in which it
  searched.
- RESOURCE.PLN is included, in vpa64/ next to vpa64.exe: the pictures
  redrawn by the VPA team, as formerly in the VPA support files (MPL).

New in 4.1.24
-------------
planets.nu only:
- In the score screen (F10) the top now says "N - planets.nu table", so
  that the key can be found.
- Own help pages (F1) for the NU table, the diplomacy screen, the
  messages and the advantage list. The footers of these screens mention
  F1.

New in 4.1.23
-------------
planets.nu only.
NU table (F10, then N):
- new column "Score" (the score of the web board),
- the five victory bonuses (Technological Accumulator, Biggest Stockpile,
  Widest Reach, Greatest Warrior, Happy Beings) with owner, his value and
  your own value,
- the next goal ("Current Goal") with deadline turn and your own status
  per condition: green = reached, yellow = still missing.
Advantages: key A in the NU table or in the diplomacy screen (Alt-D)
shows the advantages of the selected race with points and description.
Left/right changes the race, Home jumps to your own. For your own race the
active ones are at the top (*), with point total. For the others only what
belongs to the race (B) is certain; which additional advantages a player
has chosen is not in the turn data.
The data is supplied by c2nu.pl 0.4.26, i.e. from the next downloaded turn.
Not checked: a game with awarded bonuses (only tested with a manually set
owner). VPA64 does not yet show the active hulls ("Active Hulls") as a
list.

New in 4.1.22
-------------
planets.nu only.
Score table: in the score screen (F10) the key N.
- Top: ships in the game against the ship limit, type of build queue
  (classic with build points, PQ or PPQ), your own points, your own
  starbases without a build order (with PQ/PPQ with the hint about the
  points per empty starbase).
  Classic with more than 20 points: hint about the PBx code.
- Table per race: planets, starbases, warships, freighters, military
  points and their change, build points and their change.
- Below the table for the selected race (arrow up/down): which hull of
  this race matches the increase in military points. This is an
  estimate: megacredits + 5 x minerals of hull, engines and weapons,
  between the cheapest and the best equipment. It cannot separate
  several ships, defense, fighters, torpedoes and mines.
Messages: in the diplomacy screen (Alt-D) Enter on a player.
- All messages from and to this player, your own on the right (green),
  the other's on the left (cyan), messages to all in gray. Plus the
  reports of the "Diplomatic Council". PgUp/PgDn pages.
- Enter writes a message (up to 228 characters). It waits in yellow in
  VPA64CHAT.OUT and goes to the server with the next upload.
- N writes your own note about this player (40 characters, VPA64NOTE.INI,
  kept across all turns).
The data is supplied by c2nu.pl 0.4.25, i.e. from the next downloaded turn.
NOT CHECKED: private messages from a real game (the test games only had
public ones), sending to the server, the assignment "from me / to me" for
private messages.
Help: N in the score screen, Alt-D "Diplomacy and messages".

New in 4.1.21
-------------
planets.nu only: diplomacy screen, key Alt-D.
- One line per player: race, player name, the six levels (Block, None,
  Amb., Safe, Intel, Ally) and on the right what the other offers us.
- Arrow up/down selects the player, left/right the level we offer. Esc
  leaves the screen and remembers the changes.
- [X] yellow = changed here, (x) gray = status at the host. Right green =
  both offer at least Safe Passage (peace), cyan = allied, red = the
  other blocks us.
- The limits of the game (Safe Passage, Share Intel, Full Alliance) are
  shown at the bottom; a level without a free slot cannot be selected. A
  higher level also occupies the slots of the lower ones.
- Before dissolving an existing alliance VPA64 asks for confirmation.
- The changes are stored in VPA64DIP.INI in the game directory and go to
  the server with the next upload (c2nu.pl 0.4.23, message "Diplomacy:
  ..."). They are independent of F2/saving.
- The data is supplied by c2nu.pl from 0.4.22, i.e. from the next
  downloaded turn.
NOT CHECKED: uploading to the real server. Please test first with a
harmless step (e.g. send an ambassador) and check in the web client. Also
unchecked: team games (alliances are fixed there).

Help (F1) extended: Shift-K (star map), Alt-D, +/- on the shield line in
the simulator, the new line in the score screen; map legend with the
planets.nu objects; credits with VPA64 and the GitHub address.

New in 4.1.20
-------------
planets.nu only, score screen (F10): a line below "Turn" shows
- Fight or Fail: "FoF 1 (+1 T30): you 7, safe" - planets required now,
  the turn of the next increase, your own planets. Green = safe, yellow =
  exactly at the limit (or below the limit that applies next turn), red =
  below. Yellow and red also appear at the top of the "common mistakes"
  (Shift+F11).
- the victory condition: "Win: 72/180 planets (90 with ally), 65 to go".
  With "Diplomatic Planets" 40 % of the planets alone, 10 % more per full
  ally; with "Total Planets" 50 %.
The victory condition is only supplied by c2nu.pl 0.4.22, i.e. from the
next downloaded turn. The calculation uses the number of planets from the
game settings; on maps with debris disks the real threshold is one or two
planets lower. Fight or Fail with acceleration only shows "(accelerating)"
without a turn.
Not checked: a game with Fight or Fail running (only tested with a
manually set value).

New in 4.1.19
-------------
planets.nu only, combat:
- Squadrons (Topaz/Imperial Topaz Gunboats, Ru25/Ru30 Gunboats): If one
  ship of the squadron is destroyed, the next one continues fighting - one
  beam less, no damage, shield and crew as at the start, both sides back
  at the starting distance, the fighters in space return first. Only when
  the last beam falls is the squadron lost. Applies in the simulator (hint
  "L squadron" / "R squadron") and when playing back recorded fights.
- Shield generator (Saber Class Shield Generator) in the simulator: On the
  line "Shield" of a ship, + / - counts the generators at the location
  (0, 1, 2); the display is "+1G" / "+2G". Per generator: shield of an
  undamaged ship up to 125 % / 150 %, combat mass plus half the price of
  an engine (transwarp 150 kt), 25 % shield back after the fight. Enter
  on the line enters the shield as a number as before.
- Recorded fights with shields above 100 % are no longer capped at 100 %.
Not checked: a real recorded squadron or generator fight, two squadrons
against each other, numerical comparison with the host. Whether two
generators really give 150 % is not clearly stated in the planets.nu help.

New in 4.1.18
-------------
- Randmax line at the planet: The key is now K (instead of Alt+F), the
  line in the planet panel is called "RK" with a white K: "RK keep ..."
  (yellow) or "RK auto ..." (gray). "fest" has become "keep" everywhere,
  the marking in randmax.ini is now also called "#keep" (Randgen64 2.2).
  Lines that 4.1.16 marked with "#fest" remain valid and are rewritten at
  the next change. The input line is in English:
  Enter = keep, empty + Enter = automatic, Esc = cancel.
- Help (F1 at the planet): new line  K - Randmax order "RK": Enter = keep,
  empty = auto. VPA64.HLP has been newly translated; the Russian help is
  unchanged.

New in 4.1.17
-------------
- The Randmax line in the planet panel starts with "R+" instead of "RM";
  the white "+" shows that the line can be changed (Alt+F).

New in 4.1.16
-------------
- Randmax line at the planet: In the planet panel, below "Funds", is the
  planet's line from the game's randmax.ini, e.g. "RM auto f m600 d21 n"
  (gray) or "RM fest f50 m10 d5" (yellow). Long lines are cut off there.
- Alt+F at an own planet (not in the starbase screen) opens the line at
  the bottom of the map for editing:
    Enter            the line applies as typed and is marked with
                     "#fest" - Randgen64 2.1 then leaves it unchanged
    empty + Enter    the marking is removed, Randgen64 calculates the
                     line itself again on the next run (automatic)
    Esc              change nothing
  A comment after the line is preserved. VPA64 changes only this one
  line; the previous file is then kept as randmax.vpa in the game
  directory. Without randmax.ini in the game directory nothing happens.
  Not together with the teleport add-on (the line in the planet panel is
  then occupied).

New in 4.1.15
-------------
planets.nu only.
- Combat: Four values per side that the host specifies for planets.nu are
  now calculated: charge rate of the beams, charge rate of the tubes,
  crew factor of the beams, crew protection.
- Recorded fights (F3, VCR) run with exactly the values that planets.nu
  supplies with each fight ([VCRS] in VPA64NU.INI), plus torpedo range,
  torpedo miss rate and fighter defense. Applies to the current turn;
  older turns run with the standard values as before.
- Simulator (F5):
  - Fascists selectable as owner ("+"/"-" on "Owning race", display
    "Fasc."); own ships and planets of the Fascists are taken over that
    way. With the game setting "fascistdoublebeams" their beams charge
    twice as fast (hint "L beams x2"). VPA64 can only check the
    restriction to own hulls if you are the Fascist yourself.
  - Squadron hulls (1065, 1071, 2065, 2071) lose no crew
    (hint "crew safe").
  - Hull 2050 against a planet not owned by the Federation:
    the planet has 2 fighter bays less (hint "planet bays -2").
  Not included: helper ships (Saber shield generators, Red Storm), the
  tidal shield of the Lizards, Horwasp, the second pass of a squadron.

New in 4.1.14
-------------
Everything for planets.nu only.
- Radiation of star clusters in "Common mistakes" (switch S-Radiation):
  red "S-Rad" = the whole crew dies (ghost ship), yellow = loss of crew
  and colonists. At the ship: "RADIATION: GHOST" or "Radiation: -N".
  Calculated as in the web client: every turn of the course counts, a
  towed ship takes the tower's path, a chunnel is safe, and a ship that
  stays at an own planet with a radiation-shielded starbase loses
  nothing.
- "S-NoMines" (yellow, switch S-Stellar): laying mines in the exclusion
  zone of a star cluster (core + 10 ly) or in a debris disk.
- Radiation-shielded starbase: planets in the radiation zone (not for
  the Robots) cost 145 D / 582 T / 380 M / 1100 MC; such starbases hold
  250 defense and 80 fighters. Mining stations on planetoids: 50 / 20,
  command center: 300 / 120.
- Simulator: On the field "Base", "+" toggles between Y and R if a
  starbase exists. R = radiation-shielded: +200 kt combat mass, limits
  250 / 80.
- Wormholes: now come from VPA64NU.INI and appear as wormholes (layer
  "U") instead of as markers: circle at the entrance, at the known exit,
  plus the dashed connection. Info panel: name, scan age,
  entrance/exit/both ways, target, length, stability with level and
  damage risk (100 - stability in %). The template "Wormholes NU" in
  VPA64.MSG is switched off; old square markers remain and can be
  deleted.
- Mission "Enter Wormhole" (24): At the ship "Wormhole: shield 0" or
  "Wormhole: NN% dmg", or "NO WORMHOLE ENTRY" if there is no entrance at
  the waypoint (without movement: at the location). In "Common mistakes"
  (switch S-Wormhole): red "S-Worm" = no entrance, yellow = stability 45
  or less. Assumption: The waypoint must lie exactly on the entrance.
- Hint lines at the ship shortened to 18 characters (e.g. "No mines near
  star", "Nebula: seen 267LY"), they were cut off at the edge.

New in 4.1.13
-------------
- planets.nu only: Debris disk again as in 4.1.11 (brown circle of layer
  "K", clicking on the edge selects the disk), the marker solution from
  4.1.12 is withdrawn. Markers created by 4.1.12 (brown, same position
  and same radius as a disk) are removed by VPA64 at startup.
- Less duplicate information: The info panel now only shows "Asteroid
  field", radius, carrying planet and the rules; center and "Debris disk"
  are dropped. The yellow line at the mouse pointer no longer names the
  disk.
- The yellow line at the mouse pointer (radiation, nebula, black hole) is
  two pixels higher; when erasing, the separator line below it was
  previously clipped.
- Build screen: Without a Quantum line the line below the torpedo column
  runs through to the right edge.

New in 4.1.12
-------------
- planets.nu only: The debris disk is now a normal radius marker (brown
  circle marker at the planetoid that carries the radius, e.g. planet 125
  with radius 36). VPA64 creates it at startup if it is missing, and
  saves it like any marker. It thus belongs to layer "A" (markers), no
  longer to "K". The info panel is that of the marker ("marker", "Radius:
  36"), below it "Asteroid field of planet 125" and the rules in short
  form. Changing the color is possible; a deleted marker is created again
  at the next start.
- planets.nu only: A click on the EDGE of a radius marker selects the
  marker (applies to all radius markers, including self-set ones).
  Shift+click selects it via the center as before.
- Build screen: Without a Quantum line the line below the torpedo column
  runs through to the right edge.

New in 4.1.11
-------------
planets.nu only:
- Debris disk: A simple click on the EDGE of the brown circle selects the
  disk (like a circle marker) and shows "Asteroid field" with radius. A
  click inside selects the nearest planetoid as before; Shift+click
  inside also selects the disk.
- Build screen and "Buy torps": The Quantum line only appears if it is
  buildable - Federation with the setting quantumtorpedos - or if the
  starbase has some in storage. Otherwise it stays at 10 lines.
- Amorphous natives eat 100 - new happiness clans, at least 5
  (THost/PHost unchanged: 95 - happiness).
- Crystals with the advantage "Improved Desert Habitation": growth with
  temperature x temperature / 4000 instead of temperature / 100.
- Checked, already correct: natives do not grow on uncolonized planets.

New in 4.1.10
-------------
planets.nu only, layer "K":
- Debris disk clickable like a circle marker: Shift+click into the disk
  shows "Asteroid field" on the right with center, radius, carrying
  planetoid and the rules. The simple click still selects the planetoid.
  The line at the mouse pointer also gives the radius ("Asteroid field
  R36").
- Black hole: The info panel lists "Warp 1 to 16 LY", "Warp 2 to 18 LY"
  ... - the highest warp with which a turn may end at this distance from
  the center.

New in 4.1.9
------------
planets.nu only, planet prediction according to "Taxes, Happiness and
Growth - Details" (planets.nu) and the calculator of vgaplanets.ca:
- Natives: +5 happiness if the planet lies in a nebula with less than
  50 ly visibility.
- Colonists above the maximum: supplies/4 (rounded) clans are supplied;
  of the rest one tenth dies (rounded up), consuming 1 + rest/400
  supplies. Previously the THost rule applied for planets.nu as well
  (climate death in percent, one clan per 40 supplies).
- Planetoids: no growth, maximum 0 clans, with mining station 500 - so
  the prediction shows the colonist deaths there.
Not checked in a game (no own overpopulated planet or planetoid in the
test games).

New in 4.1.8
------------
planets.nu only, layer "K": display at the mouse pointer as the web client
shows it on hover. A yellow line in the header panel below "turn" names
what the pointer is over:
  Star core / Black hole core     in the core
  BH band n warp<=n               ring of the black hole with allowed warp
  Rad NN                          radiation at this location
  Nebula vis NN LY                visibility in the nebula at this location
The radiation halo of a star is given rounded up as in planets.nu.

New in 4.1.7
------------
Black holes (planets.nu only), warning line at the ship and S-Stellar in
Common mistakes:
- Hyperjump (hull with hyperdrive, FCode HYP, warp > 0): the jump itself
  is checked - to the waypoint at 340-360 ly, otherwise 350 ly in its
  direction.
    HYP->BH: LOST / HYP->STAR: LOST   jump leads through a core (red)
    HYP bent by BH                    jump touches the ergosphere: the
                                      target point is bent (yellow).
                                      Where to is not in the client -
                                      cannot be calculated.
- Chunnel (hull with chunnel, warp 0, FCode = number of the target ship):
    CHUNNEL->BH: LOST                 connection leads through the core
                                      (red).
  Through a star cluster a chunnel is harmless and is not reported.
- Rings: As in the client, the end point of EVERY turn on the way to the
  waypoint is now checked (previously only the first): BH BAND n: WARP>n.
- Laying mines within range of a black hole (ergosphere + 50 ly):
    BH near: mines drift              minefields drift toward the hole
                                      (yellow). How fast is not in the
                                      client.
Not built in: prediction for existing minefields and ion storms drifting
toward the hole; the fuel gain in the ergosphere (in the client:
+ (10 - ring) % of the tank contents per turn).

New in 4.1.6
------------
- The circle of a clicked nebula disappears as soon as something else is
  clicked (it stayed until the next zoom change). It now belongs to the
  map layer "K".

New in 4.1.5
------------
- The map scrolls at the right edge only as long as the mouse pointer is
  at most 62 map pixels (in the enlarged window about 100 screen pixels)
  to the right of the border. Further right, over the info panel, it
  stops - so you can leave the window without the map continuing to
  scroll.
- Shift+K off: The targeted erasing from 4.1.2 painted beyond the map and
  left gaps in the frame of the info panel. It now stays within the map.
- The Shift, Ctrl and Alt keys are queried directly. Previously a release
  during the map drawing could get lost; the key then counted as pressed,
  and a click found neither planet nor ship (with Shift the click only
  searches minefields, storms, ufos and markers).

New in 4.1.4
------------
planets.nu only: Planetoids (planets in a debris disk) have no warp well.
- The well points (switch G) are no longer drawn around planetoids.
- A waypoint next to a planetoid is no longer pulled onto it (location
  information, automatic alignment of the waypoint, "Gravity well").
- Arrival: A ship only counts as having arrived at the planetoid if it
  ends exactly on its coordinates.
- Common mistakes S-InWarp and the automatic deletion of small waypoints
  in the well skip planetoids.

New in 4.1.3
------------
Comparison with the combat code of the planets.nu client (nu.js of
14.12.2026). planets.nu only.
- Combat simulator: A torpedo hits if the random value 1..100 at least
  reaches the miss rate - at 90 that is 11 out of 100 values (previously
  10). The hint line now names the miss rate ("torps miss 90%").
- Combat simulator: Fed frigates according to the client's hull list
  (previously: "Frigate" in the name).
- Combat simulator: The bonus mass against carriers applies from 140 kt
  (previously above 140).
- Web mines: crystalwebimmunity = 1 (immune to webs of non-Crystals) is
  taken into account; 0 and 2 as before.
Confirmed, without change: radiation, nebulae, black hole rings, deadly
courses, debris disks, planetoid rules, fighter defense, torpedo ranges,
mines per torpedo = type x type.
Still not reproduced: A gunboat squadron fights again after "destroyed"
with one beam less, damage 0 and full shield.

New in 4.1.2
------------
- The star map (4.1.1) requires VPA64NU.INI from c2nu.pl 0.4.15 or later.
  With an older file the layer "K" stayed empty. VPA64 now reports this at
  startup.
- Shift+K off: The layer is additionally erased in a targeted way, a
  clicked stellar object together with its info panel disappears too.
- Common mistakes, Configure: new switches P-Planetoid and S-Stellar.

New in 4.1.1
------------
Star map of planets.nu (Stellar Cartography) - planets.nu only, requires
VPA64NU.INI from c2nu.pl 0.4.15 or later (download again once).

Map layer, toggled with Shift+K; in the display at the top right a "K"
appears for it to the left of the "N". Ion storms stay on "I".
- Star clusters: core yellow (double line), radiation halo red dashed
  (extends to the square root of the mass). Neutron stars in cyan.
- Nebulae: a diamond at the center of each nebula circle.
- Black hole: core white, the 9 rings of the ergosphere as concentric
  circles (zoomed out only rings 3, 6 and 9).
- Debris disk: brown circle around the planetoid that carries the radius.
A click on a star, nebula diamond or black hole shows the data on the
right: star - core, halo, temperature, mass, highest radiation; nebula -
radius, intensity, density and visibility at the center (the clicked
circle is drawn too); black hole - core and outer radius of each ring
with the allowed warp. A star wins the click against the planet in its
core.

Warning line at your own ship (below the cargo, rules as in the web
client):
  STAR CORE: LOST / BLACK HOLE: LOST   course comes closer to the core
                                       than radius+1
  DEBRIS DISK: LOST   hull from 200 kt or hull 14, 17, 18, 109 with a
                      course through a debris disk (not for the Evil
                      Empire)
  BH BAND n: WARP>n   target point of this turn lies in ring n, warp is
                      higher
  Radiation: -NN      loss of crew and colonists on the way of this turn
                      (0 for Robots and shielded hulls, cloaked half,
                      with Advanced Cloak one third)
  BH band n: warp<=n  hint, as long as the warp fits
  Star <10LY: no mines / In debris: no mines   with mission Lay Mines
  Nebula: cloak fails / Nebula: seen <NN LY    target point lies in a
                                               nebula
The deadly cases (red) check the whole course to the waypoint, the
others the way of this turn (warp x warp, gravitonic double; without warp
well, hyperjump and tow).

Common mistakes (Shift+F11):
  S-Stellar:n     ship n with one of the red cases
  P-Planetoid:n   planetoid n has more clans than it carries (0, with
                  mining station 500; red without supplies, yellow with)

Planetoids (planets in a debris disk):
- Building a starbase costs 242 T, 70 D, 160 M, 480 mc (mining station).
- The build screen (b) does not open there: no shipyard, no tech levels.
- A mining station doubles the mining rate in the predictions.
Not built in: growth 0 and colonist deaths in the planet prediction, the
limits 50 defense / 20 fighters of the station, the shrinking of
minefields at the disk, visibility in the nebula, triple mine decay in
the nebula, wormholes and the new ion storms.
Checked with NU-NEWB: map, the three info panels, four test courses set
(star core, core and ring of the black hole, nebula) and S-Stellar. The
planetoid rules, the debris disk warning, the radiation and the mine
hints have not been checked in a game.

New in 4.1.0
------------
Torpedo type 11 (Quantum) in the starbase storage - planets.nu only.
- The starbase now has 11 slots for tubes and 11 for torpedoes. In the
  build screen Quantum tubes are selectable and buildable, "Buy
  torps/fighters" offers Quantum torpedoes, the starbase storage shows
  both, ships can load and unload Quantum torpedoes at the starbase.
- The eleventh slot is stored in VPA64BASEn.INI in the game directory;
  this needs c2nu.pl 0.4.14 or later. With an older c2nu.pl the storage
  for type 11 is empty, and orders for it do not go into the turn.
- Database VPA64_n.DB now has version 8. A version 7 database (VPA64 4.0.x) is still read without
  conversion and becomes version 8 on the first save; old turns in it
  remain unchanged. A VPAn.DB from VPA 3.x (version 6) is converted once
  as before (the original remains as VPA64_n.DB6) and is then also
  version 8. Going back to VPA64 4.0.x is no longer possible with a saved
  version 8 database - back it up first.
- Fixed: A ship with Quantum torpedoes at an own starbase overwrote a
  foreign table entry at startup (counter "torpedoes built").
- Known: In the build screen the eleventh line "Quantum" is at the height
  of the cost line and covers a piece of text there.
THost/PHost: unchanged.

New in 4.0.29
-------------
planets.nu only. Everything follows the settings of the game
(VPA64NU.INI). In a Classic game these rules are off, there everything
stays as before; the label "Standard" or "Classic" is not needed.

11 torpedo types (Quantum Torpedo) on the ship page:
- Combat simulator (F5): type 11 is selectable, also via + and the list.
- Combat display: explosive power and crew kill of type 11 are used
  (previously the values of the last fired type).
- Lists "lay/pick up mines", minefield info ("equal to") and the torpedo
  selection when planning minefields show 11 lines.
- Overview at location: torpedoes of type 11 were counted as fighters -
  fixed.
- Tech level for torpedoes built on ships takes type 11 into account.
NOT changed is the starbase storage: The starbase file (BDATA) has only
10 slots for tubes and 10 for torpedoes. Quantum tubes and torpedoes in
the starbase storage, and thus also building a ship with Quantum tubes,
are still only possible in the browser.

Combat simulator with the rules of the Standard games. A yellow line
"NU: ..." above the key help names what applies to this pair (L/R =
left/right ship):
- "torps hit 10%": torpedoes against an Elusive ship (gunboat squadrons;
  the single Topez and Ru25 gunboats if torpedomissrateforsinglegunboats
  is set) and Quantum torpedoes against Gravitonic ships (Br4, Br5,
  Meteor; quantumtorpedomissrateforgravitonics).
- "torp range 320/340": own combat range of the torpedo type (Light/Heavy
  Proton+ 320, Quantum 340 instead of 300).
- "fighters miss 50%": fighter shots at an Elusive ship
  (elusivefighterdefense) and at a frigate with Fed crew
  (fedfrigatefighterdefense; a hull with "Frigate" in its name counts as
  a frigate, "Fed bonus" must be on).
- "Gorbie fights from the left: swap": with galacticpower the Gorbie is
  always on the left in the host; swap with Tab.
Not reproduced: In the host, squadrons only lose one fighter per defeat
and attack again. The hit rolls use VPA's random sequence; whether
planets.nu rolls at the same point is not known - the statistics over
119 fights (w/W) are therefore an approximation. The playback of real
fights (VCR) is unchanged.
Ranges and hull abilities are written by c2nu.pl from 0.4.13 into
VPA64NU.INI ([TORPS], [HULLFLAGS]). With an older file 300 (Quantum 340)
and the known hull numbers apply.

Hiss only on own hulls (racehullsonlyhiss): As Lizard, the happiness
prediction no longer counts hissing ships on foreign hulls.

Web mines and Crystals (crystalwebimmunity): If the value is 0 (old rule,
Crystals immune to all webs), the sweep line from 4.0.28 shows "immune"
instead of "DRAIN" and the sweep points are dropped. With 2 (standard
since 2021, only immune to their own webs) it stays as in 4.0.28.

New in 4.0.28
-------------
planets.nu only: sweeping web minefields without being hit.
The basis is the rule from the NU help ("Minefields - Examples") and from
the overview "Web Minesweeping/Webdrain and Webmine Hit locations":
   in the web (sweep, scoop, drain possible):  distance - truncated radius < 1
   mine hit:                                   distance <= sqrt(units)
In between there is a ring less than 1 ly wide: there a ship sweeps the
web and yet stands outside the circle.
- Map: Around every foreign web field seen in this turn, the integer map
  points of this ring are marked as light green dots. They appear with
  the minefield display (key M) from the second zoom level on.
- Ship panel: If an own ship with mission "Mine Sweep" (with beams and
  fuel) is in a foreign web, a line below the cargo shows
     W<field> -<swept units> R<radius afterwards> ok / DRAIN
  The calculation follows the host's order: all own sweepers in this web
  sweep (beams x type x type x WEBSWEEPRATE), then decay, then the
  question whether the ship is still inside the reduced web (web drain,
  red) or not (green). Everything happens before movement, so the
  current location counts.
Not included: mines that the opponent lays in the same turn, and ion
storms. Checked with an inserted test field (400 units, ship with 4 X-Ray
lasers 20.2 ly from the center: "W1 -48 R18 ok"); it has not been
compared against a real host run.

New in 4.0.27
-------------
- Preview for "unload megacredits" (planets.nu only). Unloading MC is
  stored as mission + 900 (the amount is in the tow field; c2nu.pl
  subtracts the 900 again when creating the turn, the host gets the real
  mission). The preview considered such a mission unknown: "Beam Up
  Fuel" with unloaded money showed ZERO instead of the loaded fuel, the
  column "Beam'd" was missing. Now all previews calculate with the real
  mission. Checked with NU-NEWB, ship 14: 206 kt with and without money.
- The column "Beam'd" shows the fuel and only the cargo that changes
  through the mission (previously it also showed e.g. the unchanged stock
  of supplies).

New in 4.0.26
-------------
- Preview "Beam'd" in the ship panel now for all races. It shares the
  code with "Pill:" (Fascist) and "Refit" (Fed) and was therefore only
  calculated for ships of these two races. Now also for every own ship
  with a beam-up mission (Fuel, Duranium, Tritanium, Molybdenum,
  Supplies). Checked with a Privateer ship.
- Cargo panel (c) over a foreign planet: The line with the natives
  ("490 of Humanoid") was 6 pixels below "Unload to" and thus half in
  that line and half in the next. It now has its own line below,
  cleared beforehand.
- Numeric keypad: If Windows delivers no character for a digit or
  arithmetic key, VPA64 inserts it itself (0-9 . / * - +).

New in 4.0.25
-------------
- Version numbers with a dot instead of "a": 4.0.25 follows 4.0a24. The
  older entries below have been renamed accordingly (4.0a24 = 4.0.24
  etc.).
- New icon: map section from a real VPA64 picture (home planet with range
  circle, fleet, connected planets); at 16 to 40 pixels a drawn version
  with thicker lines.

New in 4.0.24
-------------
- Umlauts arrive again. Until now all characters above 127 were lost;
  this made these keys dead (on a German keyboard):
      ue  mark ship/planet as done and jump to the next one
          (like O)
      ae  set waypoint (like Ctrl+Enter)
      oe  right mouse button (like Space)
  as well as umlauts in text input.
- Characters with AltGr (@ \ [ ] { } | ~ on a German keyboard) are passed
  through as characters instead of being swallowed as an Alt
  combination. Not tested (there is no German keyboard here).
- Checked and OK: Enter (like the left mouse button: next object at the
  same location), "." and "," (next/previous active ship or planet), "/"
  (toggle active), all F keys and the Alt, Ctrl and Shift combinations.

New in 4.0.23
-------------
- Preview in the ship panel (green column "Beam'd", also "Pill:" and
  "Refit"): With a directly selected ship the loot or the whole column
  was missing; only via the planet and back was it correct. Two causes:
    * The planet was searched at the position of the map pointer, not
      where the ship is.
    * A planet whose neutronium is unknown (foreign or unowned planet of
      which only a part is reported) was discarded completely. Unknown
      stocks now count as nothing, the rest is calculated.
  Checked with NU-FED-L9, ship 1 over Procyon 9: 224 Ne / 98 Mo right on
  selection.

New in 4.0.22
-------------
- vpa64.exe has its own icon (star map with minefields); the program
  window shows it too.

New in 4.0.21
-------------
- VPA64 restores the console on exit to the state it had at startup, and
  discards keys still waiting. After VPA64, letters typed in the suite
  arrived late or as empty input.

New in 4.0.20
-------------
- planets.nu only: Host settings now come directly from VPA64NU.INI
  (it contains all settings that planets.nu sends with every turn). Those
  for which VPA keeps its own value are taken over:
      structuredecayrate -> STRUCTUREDECAY
      nowarpwells        -> GRAVITYWELLS (inverted)
      cloningenabled     -> CLONING
      nominefields       -> MINES (inverted)
  If a value differs, VPA64 reports this at startup ("planets.nu:
  STRUCTUREDECAY 1 -> 3") and saves it in HCONFIG.INI on exit.
  For HS541612 STRUCTUREDECAY was 1, planets.nu reports 3; MINES was YES,
  the game has no minefields.
  The remaining values (tax and mining rates per race, free fighters,
  cloak failure ...) come as before via the messages from c2nu.pl.

New in 4.0.19
-------------
Minefields (comparison with UFO4VPA):
- Fields not seen in this turn now appear aged: for each turn since the
  last sighting a decay according to the host's formula is subtracted.
  On the map they have a dash-dot line instead of the solid one; the info
  panel says "(n turns ago)" and "aged, estimate", radius and units are
  the aged values. A field that has fallen to 0 by calculation is no
  longer drawn. The database keeps the last seen values. Applies to
  THost, PHost and planets.nu.
  It remains an estimate: sweeping, re-laying and explosions in the
  meantime are unknown.
- Mine simulation: With THost and planets.nu the decay used the PHost
  formula (truncate). Now THost formula (subtract the rounded percentage,
  then one unit less). PHost unchanged.
- planets.nu only: The radius is truncated instead of rounded (323 units
  = radius 17, not 18), in map, info panel and "Next turn".

New in 4.0.18
-------------
- New switch /FF: full screen across the whole screen, without borders.
  The picture (640x480, i.e. 4:3) is stretched horizontally for this; on
  a 16:9 screen circles are then slightly wider than high.
  /FS and /FI keep the aspect ratio 4:3 and therefore have black borders
  on the left and right - at 1920x1080 the picture is 1440x1080 with /FS
  and 1280x960 with /FI, the difference is small there.
  Alt+Enter switches between window and full screen also with /FF.

New in 4.0.17
-------------
- The start line names the rewrite: "Rewrite (C) 2026 by Steffen Frey
  (Quapla)". The line with the original authors remains.
- Ship pictures in the build screen are correct with the real
  RESOURCE.PLN, the colors are right again after leaving.

New in 4.0.16
-------------
- Shared files (PLANET.NM, RACE.NM, STORM.NM, BEAMSPEC.DAT, TORPSPEC.DAT,
  ENGSPEC.DAT, HULLSPEC.DAT, TRUEHULL.DAT, RESOURCE.PLN, VPA64.HLP, the
  font file and the text files such as HULLFUNC.TXT) are now searched in
  four places, in this order:
    1. game directory
    2. current directory (from which VPA64 was started)
    3. directory of vpa64.exe
    4. the directory above it (for the suite: the main folder)
  Previously only 1 and 2 - as under DOS, where VPA was started from the
  main folder of VGA Planets. If you start vpa64.exe from a subfolder
  (vpa64\), it did not find the files in the main folder ("Can't read
  file PLANET.NM"). The error message now names the searched locations.

New in 4.0.15
-------------
- Holding down arrow keys: The selected ship/planet no longer loses the
  focus, and the mouse pointer no longer wanders off.
- Alt+Enter switches between window and full screen, at any time. The
  full screen is that of /FS (largest 4:3 picture) or /FI if started
  with it. The selection is kept when switching. Also works with /W.
- The window is refreshed four times per second, even if nothing is
  drawn (after resizing or being covered it otherwise stayed empty).

New in 4.0.14
-------------
- Map scrolling stutters less:
    * The map is only displayed when it has been drawn completely.
      Previously the window could show half-drawn pictures.
    * Scrolling with the mouse at the edge: many small steps (up to about
      50 per second) instead of one 20-ly jump every 110 ms. The speed
      has remained the same.

New in 4.0.13
-------------
- Full screen: switch /FS (largest picture in the ratio 4:3, at 1920x1080
  that is 1440x1080) or /FI (integer scaling, at 1920x1080 that is
  1280x960, but with an even font). The rest of the screen is black, the
  taskbar is covered as long as VPA64 is in front. With Alt+Tab you get
  to other programs. Call e.g.:  vpa64.exe 1 HS541612 /FS
  NOT tested on a real Windows, only under Wine.
- Combat animation (VCR and simulator): each speed level is four times as
  fast as before, and the waiting times are kept exactly.
- Sound: The tones of the PC speaker (combat, switch "Sound" in the
  simulator) are output via the sound card. NOT tested audibly - my test
  environment has no sound output. Without a sound device nothing
  happens.
- Combat rules for planets.nu (only if VPA64ADDON.INI has "NU = Yes";
  THost and PHost calculate as before):
    * Rounding in the combat formulas: 0.5 is rounded up (THost/PHost: to
      the even number). Applies to simulator and VCR playback.
    * Planet in the simulator: bays = truncated square root of the
      defense, fighters = rounded square root of (defense - 0.75).
    * Fed bonus: The 25 % shield is added after the fight, not before.
  The start values 1-119 of the simulator were already correct.
- Structure limits with planets.nu: The planet screen already truncated
  (Trunc instead of Round); now the planet simulator does too.

New in 4.0.12 (planets.nu only; THost/PHost and MISSION.INI unchanged)
----------------------------------------------------------------------
- Special missions (16-35) and starbase orders (7-23) are only offered
  if the planets.nu client would also offer them: according to hull,
  active advantages, game settings and situation (Trade Station within
  100 ly, at the planet, second ship at the location). The standard
  missions 1-15 are unchanged.
  The mission/order set for an object is always in the list.
- This requires c2nu.pl 0.4.10: it writes VPA64NU.INI (advantages, all
  game settings, hull numbers). If the file is missing, only a rough
  filter by race is applied, as in 4.0.11.
- "DullMissions = On" in VPA64.INI switches off the filters and shows
  everything; only then do "Mission nr." and "Order nr." still exist.
- With planets.nu the menu item is called "NU-Ext.Misn.".
- The mission file is called NU-MISSION.INI; MISSION.NU is still read.
- "Upgrade to CCC" and "Make Homeworld" (orders 14/15) can only be set
  with DullMissions via "Order nr.".

New in 4.0.11
-------------
- The special missions of planets.nu have names and are listed in the
  mission menu under "Ext. Misn." (numbers and names from the planets.nu
  client):
    16 Repair Ship (target)    23 Pull Minefield        30 Call to Hive
    17 Destroy Planet          24 Enter Wormhole        31 Stack Ships (target)
    18 Tantrum                 25 Load Artifact (T)     32 Send Money
    19 Send Fighters (target)  26 Xfer Artifact (I,T)   33 Receive Money
    20 Recv Fighters           27 Build Robots          34 Interdict
    21 Cloak+Intercpt (target) 28 Hide in Well          35 Build Ftrs
    22 Push Minefield          29 Hidden Mines
  VPA64 does not check whether your ship can carry out the mission (hull,
  advantage, game setting); the host decides that. "Mission nr." remains
  for everything not in the list (from 4.0.12 only with DullMissions).
  MISSION.NU is no longer necessary;
  a line in it replaces the built-in entry with the same number.
- Starbase: The orders 7-23 of planets.nu have names (Send/Recv
  Megacredits, Lay Mines, Lay Web Mines, Mine Sweep, Send/Receive
  Fighters, Send/Receive Duranium, Tritanium, Molybdenum, Supplies) and
  are in the menu. "Upgrade to CCC" (14) and "Make Homeworld" (15) are
  displayed, but can only be set via "Order nr.". VPA64 cannot specify a
  target for the order (Send Fighters to a specific starbase).

New in 4.0.10
-------------
- Ship pictures from RESOURCE.PLN are drawn: in the build screen and in
  the combat playback (VCR, message screen, key "v"), with the color
  palette of the picture. After leaving, the normal colors apply again.
- Start warning "Actual race name ("(Privateer) forces ...") is unknown":
  planets.nu writes the race name there in parentheses; this is now
  recognized.
- Mouse: Before every setting of the pointer by the program, older mouse
  movements are discarded so that they do not trigger scrolling.

New in 4.0.9
------------
- Database conversion no longer aborts if there are unreadable places in
  old turns ("VPA database is damaged, conversion not possible").
  Such places are skipped, the conversion continues at the next valid
  block of the same turn and reports how many bytes are missing in how
  many turns. The old VPAn.DB remains unchanged.

New in 4.0.8
------------
- Starbase, primary order above 6 (planets.nu): is displayed as "NU order
  8" instead of with garbage characters. In the menu ("o") there is, for
  planets.nu, the entry "Order nr.", via which a number can be entered.
  The value goes unchanged to c2nu.pl. I do not know the names of the
  orders above 6 for sure, therefore numbers are shown there.
- Ships, special missions (planets.nu): In the mission menu ("m") there
  is the entry "Mission nr.": enter the number, then I (first target) and
  T (second target). The number is the one VPA64 displays = planets.nu
  number + 1 (ship 53: "Mission 32" = planets.nu 31).
  For the targets to arrive at planets.nu too, c2nu.pl 0.4.8 is
  required.
- MISSION.NU in the game directory gives the special missions names and
  brings them into the menu as "Ext. Misn." (example:
  MISSION.NU.beispiel). Bug fixed: previously every special mission got
  the name from the first line of the file. Lines from number 16 on are
  now read (previously from 20).
- With planets.nu the PHost meanings of missions 20-38 no longer apply
  (e.g. planets.nu mission 31 was treated like a PHost mission in
  predictions).
- Mouse: If the program sets the pointer itself (switch to
  planet/ship/starbase, arrow keys) and it lands in a scroll zone, the
  map does not scroll. It only scrolls when you really move the mouse
  there.

New in 4.0.7
------------
- Large window: VPA64 starts in the largest integer scaling that fits on
  the screen (2x = 1280x960 at 1920x1080, 4x at 3840x2160), centered. If
  2x does not fit, the largest window in the ratio 4:3 is used.
  The maximize button stretches the picture across the whole screen
  (then distorted, because the screen is wider than 4:3); the window can
  also be dragged at the edge. A real full screen mode is not built in.
  With the switch /W the previous small 640x480 window starts.
- Scrolling the map with the mouse: the zone at the top edge is 14
  instead of 8 pixels high, the one at the bottom edge 14 instead of 2.
  Left and right unchanged.

New in 4.0.6
------------
- Crash fixed: "c" (cargo) for a ship over a planet that does not
  belong to you and for which VPA64 has no data.
- Second crash at the same place fixed: the
  population display in the cargo window calculated the movement of
  foreign ships with unknown engine/warp beyond the engine table.

New in 4.0.5
------------
- All VPA64 files are now called VPA64...:
    database             VPA64_n.DB       (previously VPAn.DB)
    program files        VPA64.INI, VPA64.MSG, VPA64.HLP, VPA64_RUS.HLP,
                         VPA64HELP.INI
    in game directory    VPA64CLRn.INI, VPA64DATn.INI, VPA64SCRn.INI,
                         VPA64CTLn.INI, VPA64CMn.INI, VPA64ADDON.INI,
                         VPA64VCR.INI, VPA64MSG.DAT, VPA64MSGn.DAT,
                         VPA64NOTn.DAT, VPA64SNMn.DAT, VPA64SNBn.DAT,
                         VPA64TSKn.DAT, VPA64STAn.DAT, VPA64TRN.TMP
  The exchange files VPADXC.. (format between players) and MAP.INI remain
  unchanged.
- Takeover: If a VPA64 file is missing and the old VPA file exists, the
  old one is copied once (message "taking over ..."). The old files are
  never changed; DOS VPA and VPA64 no longer get in each other's way.
  A VPAn.DB in the old format 6 is converted to format 7 as VPA64_n.DB
  in the process.
  VPAADDON.INI is additionally taken over again whenever it is newer than
  VPA64ADDON.INI (in case an older c2nu.pl still writes it).
  c2nu.pl 0.4.7 writes VPA64ADDON.INI directly.
- Start line and help text name "VPA64" and the version number.
- Race 1..12 at startup. ATTENTION: Playing as race 12 (Horwasp) yourself
  is only an experiment. With renamed test data the program starts, but
  the score table and the host's race settings only know 11 races, and
  the header shows a wrong race name. I did not have real Horwasp game
  data.
- "Enemy: ??????????" and the missing Horwasp in the Enemy menu came from
  an older program file (3.83a). With 4.0.5, ship 9 from HS541612 shows
  "Enemy: Horwasp", and "e" offers Horwasp as the 13th entry.

New in 4.0.4
------------
- In the ship screen Horwasp can now also be selected for "Enemy"
  (13 entries instead of 12). c2nu.pl passes the value correctly to
  planets.nu.

New in 4.0.3
------------
- Planets up to 2047 (previously 500). XYPLAN.DAT and PLANET.NM are read
  according to their actual length (500, 510 or more entries).
- Database format 7 with one-time conversion (see above). Tested with
  VPA1.DB from HS541612: all 7 turns are preserved.
- 232 hull types (previously 220). HULLSPEC.DAT is read according to its
  length; c2nu.pl currently writes 221 records.
- Bug fixed: the table "last built" was only half loaded.

New in 4.0.2
------------
- Twelve races: owner 12 is called "Horwasp"; "unknown" is 13 internally.
- In the message part number 12 remains the game master (host).

New in 4.0.1
------------
- Ship numbers up to 2047 instead of 999.

New in 4.0.0 (first 64-bit port)
--------------------------------
- VPA64 is the 64-bit Windows version of VGA Planets Assistant 3.x.
- Runs on current 64-bit Windows, without a DOS emulator.
- Same game files and database format as before.
- Its own window instead of a DOS screen.
- More ships (see 4.0.1).
- Rewrite (C) 2026 by Steffen Frey (Quapla).

Still open for 4.0
------------------
- Minefields above 500 (table is prepared, processing not yet).
- Own ships above 999, score for race 12: requires changes to c2nu.pl
  and to the file formats.
- Sound, external DOS programs.
