German version: LIESMICH-c2nu.txt

c2nu.pl 0.4.45 and c2connect.pl 0.3.7-vpa64.3 for VPA64
=======================================================
As of: 23.12.2026

New in c2nu.pl 0.4.45
---------------------
- A race that plays more than once: every player gets a number of his own for
  VPA64 (1..11). We and the first player of a race keep the race number, the
  others get a free one. The table is in [SLOTS] of VPA64NU.INI, the names in
  race.nm ("The Feds 2"). All files, VPA64PLAYERS.INI and the upload (primary
  enemy, messages, diplomacy) use it. Games without such a race: unchanged.

New in c2nu.pl 0.4.44
---------------------
- Tow mission with megacredits for a planet (or jettisoned), set in the web
  client: the MC went out as 0. Now they stay in the order, also when cargo,
  towed ship or mission are changed in VPA64. VPA64 cannot show them while
  towing; maketurn says "Ship N: X megacredits set for transfer in the web
  client are kept". If the ship gets another transfer target in VPA64, the MC
  stay on board (WARNING).
- All fields of the web client which VPA64 does not know are sent now, with the
  value of the fetched turn: ship PodHullId, PodCargo; planet PodHullId,
  PodCargo, PodSpeed, NativeClans, TargetX, TargetY, DevelopmentLevel; starbase
  Mission1Target. A field missing in the fetched turn is left out, as before.
  If the starbase mission 12 (send fighters) is newly set, target 0 (all
  receivers) goes out, as in the web client.

New in c2nu.pl 0.4.43
---------------------
- Everything goes to planets.nu encrypted (https, port 443); the certificate and
  the server name are checked. "--api=NAME" and the stored "api=api.planets.nu"
  now mean https. Not encrypted only on request: --api=http://NAME or
  --api=NAME:PORT (own tests, "serve"). This needs the Perl modules
  IO::Socket::SSL, Net::SSLeay and Mozilla::CA; the Perl of the suite has them.
  Without them there is an error message - c2nu never falls back to http.
- Time limits: 15 s for the connection, 30 s without data from the server
  (before, c2nu waited forever).
- Without a valid answer (HTTP error, no JSON, success=false) info, activity,
  list, query, login, players and fetching end with one line "ERROR: ..." and
  an exit code that is not 0. An existing c2rst.txt then stays as it is.
- Transfer ship -> ship: the ship's order was incomplete (receiver, target,
  warp, mission, fcode were missing), the supplies were wrong. Megacredits for
  a ship set in the web client went out as jettison. Both fixed.
- If a value for an order is missing, maketurn stops with "ERROR: ..." and
  sends nothing (before, a shortened order was sent).
- Umlauts in ship names and fcodes as well as + and % arrive correctly; "=" and
  "&" in ship names as in the web client.
- --backups=0/1 (as in the help) now works like --backup=0/1.

New in c2nu.pl 0.4.42
---------------------
- VPA64NU.INI [RACEHULLS]: only the hulls each race can build in this game
  (basehulls + ship list settings, as the planets.nu client; own race:
  rst.racehulls). Campaign/preset lists: for the other races all hulls of the
  race, as before. NuIniFormat stays 32.

New in c2nu.pl 0.4.41
---------------------
- For VPA64 4.1.75: hullspec.dat has 255 records (was 232) - room for new
  planets.nu hull types; a hull that would need a slot above 255 gets
  "WARNING: no free hull slot for hull N (...); VPA64 handles 255 hull
  types" and cannot be shown or built in VPA64.
- Up to 255 buildable hulls of your race (0.4.40: 48): [TRUEHULL], the
  storage in VPA64BASEn.INI [HULLNOW]/[HULLOLD] (places 21..255) and the
  build orders. More than 255: WARNING, the rest is cut off (HullsCut).
  NuIniFormat stays 32.
- VPA64 4.1.74 reads only the first 48 places of these files; with more than
  48 hulls use VPA64 4.1.75.

New in c2nu.pl 0.4.40
---------------------
- planets.nu races may build more than 20 hulls (e.g. campaign games).
  For VPA64 4.1.74 c2nu now handles up to 48 (0.4.41: 255) buildable hulls of your race:
  VPA64NU.INI gets the section [TRUEHULL] ("race = place,place,...", the
  places in HULLSPEC.DAT, up to 48) and in [GAME] HullSlots and HullsCut.
  TRUEHULL.DAT and BDATA keep their 20 places (classic format).
- The storage of the hull places 21..48 of every starbase goes to
  VPA64BASEn.INI, [HULLNOW] (as ordered) and [HULLOLD] (at the beginning of
  the turn), "planet=hulls of the places 21,22,...". When sending, stored
  hulls and build orders of the places 21..48 go to planets.nu as well.
- More than 48 (0.4.41: 255) hulls: "WARNING: planets.nu lists N hulls your race can
  build - VPA64 handles only the first 48"; the rest is cut off (build those
  in the planets.nu client). VPA64 4.1.74 warns at the start as well.
- Do not play a planets.nu game with more than 20 hulls with a VPA64 older
  than 4.1.74 after using 4.1.74.

New in c2connect.pl 0.3.7-vpa64.3
---------------------------------
- "rst": if the download fails, the script ends with code 1 and says that
  the game path (as "list" shows it, e.g. u/NAME/GAME) or the login is
  wrong. The suite no longer reports "Fetched" then. The suite (0.41/0.54)
  looks the path up in "list" itself when the game number holds only the
  number or the name, and stores it.

New in c2connect.pl 0.3.7-vpa64.2
---------------------------------
- Logging in to PlanetsCentral failed with the Perl of VPA64 ("ERROR:
  unable to connect SSL"): the script opened the encrypted connection
  without the server name; newer IO::Socket::SSL refuse that. Now the name
  is sent (SNI) and the certificate is checked against it.
- "login" ends with code 1 on a wrong user name or password and leaves
  c2connect.ini unchanged (before: code 0 and a c2connect.ini without an
  access key).

New in c2nu.pl 0.4.37
---------------------
- VPA64NU.INI gets the section [HULLSPECIALTEXT]: the full text from
  planets.nu on the special abilities of each hull (VPA64 4.1.52 shows it
  on the build screen with the white letter of the ability).

New in c2nu.pl 0.4.36
---------------------
- Umlauts: planets.nu sends and expects UTF-8, VPA64 works with the DOS
  character set (code page 437). c2nu.pl now converts exactly at this
  boundary: all texts from the server (messages, chat, names) are written in
  code page 437 when unpacking, outgoing messages and player names are
  converted to UTF-8 when uploading. Typographic characters (quotation
  marks, dashes) become ASCII; characters that do not exist in code page 437
  become "?".
- Unpacking creates VPA64CP437.FLG in the game directory. From it c2nu.pl
  knows that the game files are already in code page 437 (older game states
  in Latin-1 are still converted correctly when uploading).
- Bug fixed: characters from code page position 243 on (e.g. the degree
  sign, superscript 2) corrupted the file when written to the inbox.
- Text given as \u00fc (JSON) or &#252; / &uuml; (HTML) is also converted
  to umlauts.

New in c2nu.pl 0.4.35
---------------------
- All player messages also in the message reader (F3): messages written by
  other players are delivered by planets.nu only through the activity list;
  so far they were therefore only in the chat (Alt-D). Now they also go into
  the VGAP inbox mdata<n>.dat, as "<<< Subspace Message >>>" with the
  sender's race (VPA offers "Reply"), player name, turn and time.
  - unpack: the messages of the previous turn and of the current turn (as
    in VGAP, where a message written in turn N arrives with turn N+1).
  - activity (the Suite uses it to ask for new messages): new messages of
    the running turn are added.
  - Each one ends with "NU message #<number>"; none appears twice in the
    same turn. Long messages are split into parts (1/2), (2/2) ..., because
    VPA shows at most 20 lines of 40 characters per message.
  - Afterwards VPA's cache VPA64MSG.DAT is deleted, so that VPA64 counts the
    messages anew (otherwise it resets the old number).
- Typographic quotation marks, apostrophes, dashes and "..." no longer
  appear as "?" (chat and inbox).

New in c2nu.pl 0.4.34
---------------------
- Outgoing VPA messages (MESSn.DAT, including those from the Alt-D chat):
  the 40-character lines are joined into running text. A full line (the
  next word would not have fit) continues in the next one, a short or empty
  line ends the paragraph.

New in c2nu.pl 0.4.33
---------------------
- players: for each other player, the games you have already played
  together (Together, T1..: game, year, races, places) - for [S] of the
  Suite.
- activity no longer counts your own messages as new ones (otherwise the
  Suite reported your own reply as NEW MESSAGE).
- maketurn now also sends the messages from the VPA64 outbox (F3,
  MESSn.DAT) to the other players; before, they stayed behind and were lost
  at the next fetch. Sent ones are then in VPA64CHAT.SNT (diplomacy
  screen), unsent ones stay in the outbox, and unpack no longer empties an
  outbox that holds unsent messages.
- If an old turn is requested and planets.nu sends a different one, c2nu
  stops (code 3) without overwriting anything; with --anyturn before the
  command it takes it anyway.
- Warning when planets.nu delivers a different turn than the server's game
  list names (then parts are often missing, e.g. your own ships - fetch
  again later). In VPA64NU.INI: ServerTurn.
- VPA64CHAT.TXT: your own messages that come back as a game message are
  listed as "from us to ..." with the recipient instead of with us.
- Messages from your own line in VPA64 go to all other players.

New in c2nu.pl 0.4.32
---------------------
Command "players": fetches the public profiles and game histories of the
other players (/account/loadprofile, /account/history, without key) and
writes VPA64PLAYERS.INI with experience, reliability, placings, games with
the current race and an assessment (1-5 stars).
The country comes from the flag in the profile.

New in c2nu.pl 0.4.31
---------------------
[HULLSPECIAL] names "Cloak" if a hull can cloak (planets.nu does not write
that in 'special'); [GAME] NuIniFormat = 32 (0.4.39: Status, StatusName, Winners). For VPA64 4.1.32 and newer.

New in c2nu.pl 0.4.30
---------------------
In VPA64NU.INI: [RACEHULLS] all hulls each race may build (as slot in
HULLSPEC.DAT), and [PLAYERS] the names of the players, for VPA64 4.1.32.

New in c2nu.pl 0.4.29
---------------------
[HULLSPECIAL] in VPA64NU.INI: the names of the special abilities of each
hull (the part of 'special' before " - "), for VPA64 4.1.30.

New in c2nu.pl 0.4.28
---------------------
In VPA64NU.INI, [HULLFLAGS] marks the Aggregator Class Interdictor with "I"
(from the special abilities text of the hull), for VPA64 4.1.29.

New in c2nu.pl 0.4.27
---------------------
- Ion storms: planets.nu reports isgrowing=false for growing storms (the
  web client shows "strengthening"). The "ION Advisory" message was right,
  but the value went unchanged into the storm data for VPA64 (util.dat),
  where 1 = growing. VPA64 therefore showed "weakening" instead of "growing"
  and did not count growing storms from 143 MeV on as dangerous. Applies
  from the next fetched turn.
- New command "ready": reports the turn as ready without starting the host
  (for the VPA64 Suite).

New in c2nu.pl 0.4.26
---------------------
VPA64NU.INI for VPA64 4.1.23: [SCORES] extended by Score and the bonus
values; new [BONUSES] (who holds which victory bonus), [RACEADV] (which
advantages each race can have), [ADVINFO] (points and description of each
advantage) and [GOAL] (the next goal not yet reached).

New in c2nu.pl 0.4.25
---------------------
- VPA64NU.INI: section [SCORES] (score board of the turn with military
  score and build points per race) and "MyPP" (your own build points) for
  the score table of VPA64 4.1.22.
- VPA64CHAT.TXT: the players' messages from the turn (activity list and
  "mymessages"), one line per message, for the diplomacy screen.
- Command "activity": fetches the messages fresh, rewrites VPA64CHAT.TXT
  (game files and orders stay untouched) and names the number of the newest
  message. The VPA64 Suite 0.19 calls it when checking for turns.
- "maketurn" sends, after the orders and the diplomacy, the messages
  written in VPA64 (VPA64CHAT.OUT) one by one; sent ones move to
  VPA64CHAT.SNT, rejected ones stay where they are.
Confirmed (0.4.24, real game): uploading diplomacy one by one works.
Not yet tested against the real server: "activity" and sending messages.

New in c2nu.pl 0.4.24
---------------------
Bug from 0.4.23: diplomacy and orders went to the server in one request. If
the server rejected the diplomacy ("An API error has occurred"), the whole
turn was not uploaded. Now the orders go first on their own, then each
diplomacy change in a request of its own - the way the web client saves
them. If one is rejected, the orders are uploaded anyway, and c2nu says
which change did not arrive.
In addition "maketurn" now ends with error code 1 if the server does not
accept the orders; the VPA64 Suite then reports "Upload failed" instead of
"Uploaded".

New in c2nu.pl 0.4.23
---------------------
Uploading diplomacy: "maketurn" reads VPA64DIP.INI (written by VPA64 4.1.21,
Alt-D) and sends each level that differs from the host's state as a
"Relation" command - just like the web client. A file from another turn is
not sent. [RELATIONS] in VPA64NU.INI now also names the number of the
relation. Not yet tested against the real server.

New in c2nu.pl 0.4.22
---------------------
VPA64NU.INI: "WinCondition" in section [GAME] (for the victory line in the
score screen of VPA64 4.1.20) and a new section [RELATIONS] with the
diplomacy towards each other player: what we offer, what the other one
offers (-1 block, 0 nothing, 1 ambassador, 2 Safe Passage, 3 Share Intel,
4 full alliance). [RELATIONS] is so far only written, not yet used and not
sent back to the server.

New in c2nu.pl 0.4.21
---------------------
Ship pictures (RESOURCE.PLN): HULLSPEC.DAT now gets the picture numbers
from c2nu itself. Before, they were only in it if a HULLSPEC.DAT with
pictures had been in the game directory beforehand; in a newly created game
VPA64 showed the same picture for every hull when building. Hulls 1-105 get
the numbers of the standard list. A planets.nu hull above 105 gets the
picture of the hull it is derived from (e.g. Ru25 Gunboats like hull 71), a
hull without a model gets the picture of the standard hull of the same kind
(carrier, torpedo ship, beam ship, freighter) with the closest mass.
A picture number that is already in slots 1-105 stays.
Combat (VCR): each side gets its own picture (before always picture 1, a
planet); a planet gets a planet picture according to its temperature.
Takes effect from the next fetched turn or after "c2nu.pl unpack2".

New in c2nu.pl 0.4.20
---------------------
Foreign planets (UTIL record 12): the owner is written as race, no longer
as the planets.nu player number. In games where the two do not match (e.g.
Robots as player 2), VPA64 showed the wrong race ("Lizard"). Unknown
temperature and unknown natives are written as "not known" (before "Cool
-1" and "no native life").
Takes effect from the next fetched turn; the turn VPA64 has already read
keeps the old display.

New in c2nu.pl 0.4.19
---------------------
VPA64NU.INI gets [VCRS]: for each recorded combat (order as in VCRx.DAT),
for left and right: crew factor of the beams, recharge rate of the beams
and of the tubes, torpedo miss rate, crew protection - the values
planets.nu supplies. VPA64 4.1.15 plays back the combats with them.

New in c2nu.pl 0.4.18
---------------------
"info [GAME] --brief": prints turn number, status and the players' "ready"
reports as lines "info.NAME=VALUE", without other output. The VPA64 Suite
0.15 uses it to ask whether a new turn is available.

New in c2nu.pl 0.4.17
---------------------
VPA64NU.INI gets two sections for VPA64 4.1.14:
[WORMHOLES]  id = x,y,target x,target y,stability,turn of last scan,name
             (target 0,0 = other end not known)
[BASETYPES]  planet = type of starbase (0 normal, 1 radiation shielded,
             2 mining station, 3 command center)

New in c2nu.pl 0.4.16
---------------------
New command "nuini": rewrites VPA64NU.INI from the stored turn (c2rst.txt)
without unpacking - game files and orders stay as they are. Meant for
switching to a newer VPA64 version in the middle of a turn.

New in c2nu.pl 0.4.15
---------------------
VPA64NU.INI gets the star map for VPA64 4.1.1: [STARS], [NEBULAS],
[BLACKHOLES] and [DEBRIS] (planetoids with the value "debrisdisk").
Star clusters are no longer written as Ufo (of those only a circle
remained in VPA).

New in c2nu.pl 0.4.14
---------------------
Tubes and torpedoes of type 11 (Quantum) in the starbase storage:
- unpack writes VPA64BASEn.INI ([NOW] and [OLD]: planet=tubes,torpedoes),
  because BDATAn.DAT has only 10 slots. Build costs and built torpedoes of
  type 11 are accounted for like the other types.
- maketurn reads [NOW] and sends the storage and the built torpedoes of
  type 11 along (before, Quantum torpedoes loaded at the base got lost).
  Without the file the storage stays as planets.nu sent it.
Belongs to VPA64 4.1.0.

New in c2nu.pl 0.4.13
---------------------
VPA64NU.INI gets two sections for the combat simulator of VPA64 4.0.29:
[TORPS]      combat range of torpedo types 1-11 (from "combatrange")
[HULLFLAGS]  hull abilities from the text "special": G Gravitonic,
             E Elusive, S Squadron, P Planet Immunity

New in c2nu.pl 0.4.12
---------------------
- VPA64NU.INI now names the next host run in section [GAME], as planets.nu
  sends it with the turn: HostDays, HostTime, NextHost, LastHost (all in
  the server's time), TimeToHost, TimeToHostShort and NextHostUnix.
  NextHostUnix is the next host run in seconds since 1970 (UTC), computed
  from the remaining time (nexthost minus lastloadeddate, both server time)
  and the clock of this computer - i.e. independent of the server's time
  zone. 0 = no fixed date (e.g. "On Ready").
  From it the VPA64 Suite enters NextHost= for the game after each fetch.

New in c2nu.pl 0.4.11 / c2connect.pl 0.3.7-vpa64.1
--------------------------------------------------
- The program "gzip" is no longer needed. The server sends the data
  compressed; so far both scripts called an external gzip for it ("Der
  Befehl gzip ist entweder falsch geschrieben oder konnte nicht gefunden
  werden" ('gzip' is not recognized as a command), followed by "JSON syntax
  error"). Now Perl unpacks by itself (IO::Uncompress::Gunzip, included in
  every Perl from 5.10 on). Only if the module is missing is gzip called as
  before.
- c2nu.pl: the warnings of newer Perl versions ("Redundant argument in
  sprintf", "Use of uninitialized value $scores[11]") are gone.
- c2connect.pl is therefore no longer the unchanged version by Stefan
  Reuther; the change is in c2connect-0.3.7-vpa64.patch.

The following text describes c2nu.pl 0.4.10 (the patch files for it are in
the development package of VPA64).


Files
-----
c2nu.pl                          Finished file, version 0.4.10 =
                                 upstream (github.com/stefanreuther/c2nu, as of 03.11.2024)
                                 + all changes of your 0.4.5
                                 + the changes for VPA64 (see below)
c2nu-upstream-auf-0.4.10.patch    The same as a patch against the upstream state
                                 (e.g. for a pull request)
c2nu-0.4.5-vpa64.patch           Only the VPA64 changes, as a patch against your 0.4.5
All files have LF line endings.

Changes for VPA64
-----------------
1. $USE_Hulls 220 -> 232, $USE_Planets 510 -> 2047.
2. Hull numbers are preserved. Hulls 1..105 keep their number. Each
   planets.nu hull above 105 gets a slot of its own in 106..232; a slot once
   assigned (stored in c2nu.ini) is used again in every turn, even if
   planets.nu adds hulls or changes the order of its list.
   Before, the slots were reassigned in order on every run.
3. Fixed: so far only the first 116 hulls above 105 had a slot of their own
   (106..221). The remaining 11 pointed to slots that were already taken, or
   had none. In HS541612 this also affects your own ships 8, 43 and 53:
   "Galactic Trade Station" and "Trade Station" were on the slots of
   "Enlighten Class Research Vessel" (217) and "D9 Usva Class Stealth Raider"
   (218) and were shown with their hull data. These 11 hulls now get slots
   222..232; all 116 others keep their number.
4. New in 0.4.7: the settings file for VPA64 is called VPA64ADDON.INI (before
   VPAADDON.INI). An existing VPAADDON.INI is taken over once as
   VPA64ADDON.INI on the first run and itself stays unchanged. VPA64 4.0.5
   also copes with an older c2nu.pl: if VPAADDON.INI is newer than
   VPA64ADDON.INI, VPA64 takes it over at startup.
5. New in 0.4.8: special missions of planets.nu keep both their targets.
   Before, with all missions except Tow and Intercept the targets were lost:
   when unpacking they did not arrive in VPA, and when writing back
   Mission1Target/Mission2Target = 0 was sent - even if you had not touched
   the ship in VPA at all.
   Now for planets.nu missions from 15 on (in VPA number 16 and higher):
   Mission1Target appears in VPA as "I", Mission2Target as "T", and both go
   back that way. Exception: if the MC transfer (+900) runs at the same time,
   the amount occupies field "T"; then the second target of an unchanged
   mission is taken from the Nu data.
   The primary order of the starbase (also values above 6) was already
   passed through unchanged in both directions before.
6. New in 0.4.9: clear message when a game has not started yet (status
   "Joining"): "game '...' has not started yet (... slots still open)"
   instead of "result does not contain player name". Tested with the stored
   fetch of NU-NEWB (691670).
   Not included: the target of a starbase order (e.g. Send Fighters to a
   particular base) is not transferred; VPA64 has no field for it.
7. New in 0.4.10: on every unpack VPA64NU.INI is written to the game
   directory (completely new, do not edit by hand):
     [GAME]        game number, turn, player, race, hulls of your own race,
                   number of artifacts and wormholes
     [ADVANTAGES]  all advantages of the game: number = Yes/No ; name
                   (Yes = active for you, same rule as in the planets.nu client)
     [SETTINGS]    all game settings as planets.nu supplies them
                   (without password)
     [HULLS]       hull number in VPA64 = hull number at planets.nu
   VPA64 4.0.12 uses it to show special missions and base orders as fitting.
   Tested offline (unpack2) with HS541612: 86 advantages, 243 settings,
   232 hulls; all other generated files are the same as with 0.4.9
   (except for the version string in the configuration message).
   The commands "ready"/"unready" are NOT included.

When merging with upstream there were two conflicts, both in the message
"Game Settings (3)": your text lines (FOF details, NU-Ionstorms) were taken
over in the new upstream notation (%y for Yes/No). The message texts are
therefore unchanged.

Tested
------
Offline with "unpack2" on the stored turn 270 of HS541612:
- Your unchanged 0.4.5 produces exactly the files from the game directory
  (baseline for comparison).
- 0.4.6 produces the same files as the patched 0.4.5; the only difference is
  the version string in the configuration message.
- hullspec.dat has 232 records, each hull name is in its assigned slot;
  xyplan.dat and planet.nm have 2047 entries. A second run assigns the
  same slots.
- VPA64 4.0.3 starts with these files and shows ship 8 as "Trade Station".
- 0.4.7 produces the same files as 0.4.6 (difference only the version string
  in the configuration message) and in addition VPA64ADDON.INI with the
  content of the previous VPAADDON.INI.
- 0.4.8: unpack2 produces the same files as 0.4.7 (in turn 270 no special
  mission has a target). Way back offline with maketurn1: ship 53 set in
  VPA64 to mission 32 with I=7, T=9 -> sent is mission 31, Mission1Target 7,
  Mission2Target 9; ship 8 unchanged -> mission 32; starbase 1 -> mission 8.

NOT tested: login and fetch at planets.nu, maketurn/upload, the new
upstream commands serve and query.

Not yet included (also needs changes to the file formats in VPA64)
------------------------------------------------------------------
- race.nm for 12 races, scores for owner 12
- own ships above 999 (checksums, shipxy)
