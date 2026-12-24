# VPA 3.67 → 3.83a: what changed

VPA-Linux started from VPA 3.67. The public SourceForge repository ends with 3.71 (July 2016); versions 3.72 to
3.83a were never committed there. This branch closes the gap, one commit per step, on top of the very same
3.67 source VPA-Linux was imported from.

The changes are by Steffen Frey (Quapla). They may be used under the MPL 2.0, like VPA64.

## For classic games (THost / PHost)

| Version | Change |
|---|---|
| 3.68 | Simulation of the Orbiter add-on: `i` on a planet, mostly accurate |
| 3.70 | Crash after cloning a ship fixed |
| 3.71 | Pillage calculation (`Pill:`) fixed; small changes in the planet connections |
| 3.71 | Ion storms are read from UTILx.DAT |
| 3.72 | Hull functions are written better on the starbase build screen |
| 3.72 | Change of experience on the ship screen; most experience parameters are read from PCONFIG.SRC |
| 3.72 | Forecast: Merlin alchemy without a friendly code makes T, D and M correctly |
| 3.72 | Forecast: movement knows the extended missions 24 and 32 (only the cargo on board, no gathering) |
| 3.72 | Reading natives from bioscans fixed |
| 3.72 | UTILx.DAT: surrendered ships and visited planets (bases) are read; 3.73: with the right base |
| 3.74 | Minefield simulation redesigned; fuel use and forecast while scooping mines (experimental) |
| 3.75 | RGA / pillage after the movement: colonists and happiness are right again |
| 3.75 | Common Mistakes: wrong `S-LayMin` warnings for the Crystals fixed |
| 3.76 | Minefield simulation is not called too often; the forecast is shown more often |
| 3.77 | Experience levels in the fleet view (`Ctrl-F11`) and on the mission screen; ship functions with `Shift-Q` on the build screen |
| 3.77 | PHost: chunnelling ships shown and forecast by experience (experimental); mission Training handled in forecast and chunnel |
| 3.77 | Memory bug in the minefield forecast (`Shift-F10`) fixed |
| 3.78 | Minefield simulation knows again when you are inside a field |
| 3.78 | The latest data of allied planets is shown (UTILx.DAT, not Dark Sense); nothing is read twice when VPA is restarted in the same turn |
| 3.78b | Mineral density of allied planets is shown again |
| 3.78b | Simulation of an enemy sweeping: `S` on the ship screen changes the beams |
| 3.78b | Repair with supplies fixed; experience for mission 18 (training) fixed |
| 3.80 | Heap memory bug in the missions fixed |
| 3.80 | Smallest map size 500 instead of 1000; natives of unowned planets are shown when unloading |
| 3.82 | Common Mistakes shows dangerous ion storms; ion storm calculator (`Alt-I`) redesigned and corrected |
| 3.83 | Right path for ships that are towed while others chunnel |
| 3.83a | Web mines are drawn hatched; help edited |

## Only for planets.nu

You can leave these out; almost all of it is guarded by `ADDON.NU`.

| Version | Change |
|---|---|
| 3.70 | Host type planets.nu (`Ctrl-U`), its fuel use, limits for mines / factories / defense, first messages in VPA.MSG, explore map |
| 3.71 | Distance 81.5 ly at warp 9 |
| 3.72 | Foreign bases are recognised; UTILx.DAT is kept |
| 3.75 | Common Mistakes: too many structures (built by Randmax) |
| 3.78 | Mining rates; web mines with c2nu.pl |
| 3.80 | No supplies, unlimited fuel and ammunition, cash to planets, `lfm`, Quantum torpedoes (display), 220 hulls, MISSION.NU |
| 3.81 | Cash to planets as an extended mission; overdrive with unlimited fuel marked |
| 3.82 | Ion clouds in Common Mistakes and in `Alt-I`; `trg` needs no fuel |
| 3.83a | `Alt-O` shows moving ion clouds |

## How well does it fit VPA-Linux?

Tested with VPA-Linux 019c943 (2026-12-23): a three-way merge per file (`git merge-file`, base 3.67) merges about
500 changed places by itself and leaves 15 conflicts:

BUILDING 2, CONFIG 1, EXTFEAT 3, MSGREAD 1, VPA2 2, VPA3 1, VPADATA 2, VPAINIT 2, CHANGE.TXT 1.

Only the text merge was tested. The result was not compiled, and new code still has to pass your preport step.
Expect an overlap at the ion storms: `Alt-I` and `Alt-O` exist in both, and yours is newer.
VPA/VPA.MSG has many planets.nu entries; for classic games you may prefer to keep your own file.

## How to get it

    git fetch https://github.com/quapla/VPA64 vpa-classic:vpa-classic
    git log --stat vpa-classic
    git show <commit>                 # one version
    git diff <3.67 commit> vpa-classic -- VPA/BUILDING.PAS

Merge one file (the first commit of the branch is 3.67):

    base=$(git rev-list --max-parents=0 vpa-classic)
    git show $base:VPA/BUILDING.PAS > base.pas
    git show vpa-classic:VPA/BUILDING.PAS > new.pas
    git merge-file VPA/BUILDING.PAS base.pas new.pas

All sources have LF line ends, upper-case names and the
original code page; the CVS `$Id$` lines are emptied. If your working copy has filled `$Id: ...$` lines, one more
conflict per file is possible there.

The later versions (VPA64 4.x, with many more fixes for THost and PHost) are in https://github.com/quapla/VPA64.

This branch has nothing in common with the branch main (VPA64) and is not developed further.
