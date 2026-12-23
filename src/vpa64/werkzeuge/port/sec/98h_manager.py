# ==== 4.1.82: the planet manager (backlog 71, draft A) and the keys R -> Q ====
# (C) 2026 by Steffen Frey, MPL 2.0.
import shutil as _sh82
_sh82.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'files', 'manager.pas'),
           os.path.join(T, 'vpa', 'manager.pas'))

f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "{PlanetEconomy}\n", """{PlanetEconomy}
function NativeGrowth(p: pptr; num: int): long;                              {4.1.82: for the planet manager}
function ColonistGrowth(p: pptr; num: int; var supplEaten: long): long;
""", s)
save(f, s)

f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, "Report,VCS,Simul,VPAData,", "Report,VCS,Simul,Manager,VPAData,", s)
s = lit(f, "{~s}\t$1F00\t: SimComparePage(No);     {4.1.48}\n",
           "{~s}\t$1F00\t: SimComparePage(No);     {4.1.48}\n{~r}\t$1300\t: ManagerPages;          {4.1.82}\n", s)
s = lit(f, "    if not GameOverScreen then         {4.1.68: the final standings}\n    DrawStartHint;                     {4.1.66: in the start screen, not the page}\n",
           "    if not GameOverScreen then         {4.1.68: the final standings}\n    begin\n      DrawStartHint;                   {4.1.66: in the start screen, not the page}\n      MgrAuto;                         {4.1.83: the planet manager sets a new turn}\n    end;\n", s)
save(f, s)

f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "  RST_TRN,\n", "  RST_TRN,Manager, {4.1.82}\n", s)
s = lit(f, "    ExtFeatReadDataHook;\n  end;\n", "    ExtFeatReadDataHook;\n    if RWMode then MgrTurnStart;        {4.1.82: the taxes at the start of the turn}\n  end;\n", s)
save(f, s)

f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "    NewTurn:=ReadMsg or (TTurn=nil) or (TTurn<>TEnd) or (TurnVer<>VerNum);\n",
           "    NewTurn:=ReadMsg or (TTurn=nil) or (TTurn<>TEnd) or (TurnVer<>VerNum);\n    MgrFresh:=(TTurn=nil) or (TTurn<>TEnd);        {4.1.83: for the automatic mode of the planet manager}\n", s)
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "    {ExtFeat: added showL}\n    SetColor(IIF(showL,White,DarkGray));\n",
           "    Clear(632,16,639,23);\n    SetColor(IIF(showR3,White,DarkGray));      {4.1.82: planet manager}\n    OutTextXY(632,16,'R');\n    {ExtFeat: added showL}\n    SetColor(IIF(showL,White,DarkGray));\n", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "        Simul,  {4.1.48}\n", "        Simul,  {4.1.48}\n        Manager, {4.1.82}\n", s)
s = lit(f, "{_r}    ord('R'): DrawRange;\n", "{q}     ord('q'): DrawRange;            {4.1.82: was Shift-R (Shift-Q = functions of the ship)}\n{_r}    ord('R'): begin showR3:=not showR3; WriteShows; MouseMove; DrawMap(Yes) end;   {4.1.82: layer of the planet manager}\n", s)
s = lit(f, "{^r}    18      : if RWMode and", "{^q}    17      : if RWMode and", s)
s = lit(f, "{~r}    $1300   : if RWMode and (ltype=LockP) and (lplan<>nil) and (lbase=nil) then RandAllPCodes;",
"""{~q}    $1000   : if RWMode and (ltype=LockP) and (lplan<>nil) and (lbase=nil) then RandAllPCodes;   {4.1.82: was Alt-R}
{~r}    $1300   : Exit;                 {4.1.82: planet manager}""", s)
s = lit(f, "(lbase=nil) then RmxEdit;   {4.1.18", """(lbase=nil) then
                    if not MgrOn then RmxEdit             {4.1.82: K = by hand, when the planet manager is in use}
                    else if (lplan^.owner=player) and (turn=today) then begin MgrToggleKeep(lock and LockLo); PlanetInfo; if showR3 then DrawMap(Yes) end;   {4.1.18""", s)
s = lit(f, "      if showV and Addon.Teleport then begin         {View Teleport}", "      if showR3 then MgrDrawLayer;                 {4.1.82}\n      if showV and Addon.Teleport then begin         {View Teleport}", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "uses UtilExt, {4.1.73: A3}\n", "uses UtilExt, {4.1.73: A3}\n     Manager, {4.1.82}\n", s)
s = lit(f, "        if (owner=player) and (not ADDON.TELEPORT) and RmxGet(number,rmo,rmf) then       {4.1.16: Randmax line, yellow = fixed}\n",
"""        if (owner=player) and (not ADDON.TELEPORT) and MgrOn then       {4.1.82: planet manager}
        begin
          if MgrWord(number)='automatic' then SetColor(White)       {4.1.84: only the K, below the C of GA-C}
          else if MgrWord(number)='manual' then SetColor(Yellow) else SetColor(DarkGray);
          OutTextXY(MX0+17*8,280,'K');
        end
        else if (owner=player) and (not ADDON.TELEPORT) and RmxGet(number,rmo,rmf) then       {4.1.16: Randmax line, yellow = fixed}
""", s)
save(f, s)
