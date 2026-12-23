{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}
unit UtilExt;
{ VPA64 4.1.73: PHost UTIL.DAT extras.

  VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.

  The record layouts of util.dat (types 1, 2, 14, 15, 31, 33, 38, 43, 47, 48, 51, 53,
  58, 59), the SKORE file layout, the experience level rule (getExperienceLevelFromPoints),
  the turns-to-next-level estimate (getNumTurnsUntil), the planet experience growth and
  the defaults of the experience keys are derived from PCC2ng
  (C) Stefan Reuther & contributors, PCC II License Terms (see LICENSE-PCC2.txt):
  game/v3/structures.hpp, game/v3/udata/parser.cpp, game/v3/directoryloader.cpp,
  game/map/shipinfo.cpp, game/map/planetformula.cpp, game/config/hostconfiguration.cpp.
  The wormhole stability bands follow PDK worm.c (GPL, facts only).

  Everything here is kept in memory only: UTIL.DAT (and SKOREn.DAT) is read again at
  every start, so nothing has to go into the database. All data belongs to the most
  recent turn (today). }

interface

uses TPCompat, AuxF, VPAData;

const   MaxBang         = 600;          { explosions per turn }
        XUfoFirst       = 101;          { SKORE / util.dat 33 objects beyond KORE's 100 }
        XUfoLast        = 1000;
        MaxXScore       = 16;           { player score tables (util.dat 38/43/48/51) }
        MaxExpLevels    = 10;

        bkExplosion     = 1;            { util.dat 1: a ship exploded }
        bkMineHit       = 2;            { util.dat 2: a ship hit a mine }
        bkMineField     = 53;           { util.dat 53: a minefield exploded }
        bkMineHitNew    = 58;           { util.dat 58: explosion in a minefield (PHost 4.1+) }

type    BangRec         = record
                            x,y         : int;
                            kind        : int;          { bk* }
                            sid         : int;          { ship id, minefield id (53), 0 = unknown }
                            info        : int;          { damage (2), units (53) }
                            name        : string[20];
                          end;
        XScoreRec       = record
                            id          : int;
                            name        : string[50];
                            turnlimit   : int;
                            winlimit    : longint;
                            val         : array [1..11] of longint;     { -1 = unknown }
                          end;

var     UtilXTurn       : int;          { turn of the data below (0 = none) }
        NumBang         : int;
        Bang            : array [1..MaxBang] of BangRec;
        XUfo            : array [XUfoFirst..XUfoLast] of uptr;
        WormUfo         : array [0..199] of int;        { util.dat 14: Ufo id, -1 unknown }
        WormBidir       : array [0..199] of int;        { 1 bidirectional, 0 enter only, -1 unknown }
        NonExist        : array [1..NUM_PLANETS] of boolean;    { util.dat 47 }
        NumNonExist     : int;
        NumXScore       : int;
        XScore          : array [1..MaxXScore] of XScoreRec;
        PALOld,PALDecay,PALGain,PALTotal : longint;     { util.dat 38, own player; -1 unknown }
        ShipExpPts      : array [1..NUM_SHIPS] of longint;     { util.dat 49 score id 2, -1 unknown }
        PlanetExpPts    : array [1..NUM_PLANETS] of longint;   { util.dat 50 score id 2 }
        ShipExpGrowthId : int;          { last ship shown on the ship screen and its predicted growth }
        ShipExpGrowth   : int;
        LFName          : string;       { util.dat 59: file of the open multi-part transfer }
        LFOpen          : boolean;

        { PHost experience keys not read by Config (defaults of PHost 4 / PCC2ng) }
        ExpLevelPts     : array [1..MaxExpLevels] of longint;   { ExperienceLevels }
        ExperienceLimit : longint;
        EPPlanetAging   : int;
        EPPlanetGovernment : int;
        EPShipIonStorm100MEV : int;
        EPCombatKillScaling  : int;
        EPCombatDamageScaling : int;
        EPCombatBoostRate : array [1..MaxExpLevels] of int;
        EPCombatBoostLevel : array [1..MaxExpLevels] of int;
        EPRecrewScaling : int;
        ExactExperienceReports : boolean;

procedure UtilXBegin;                                   { start of a UTIL.DAT; clears on a new turn }
procedure UtilXAddBang (ax,ay,akind,asid,ainfo:int; const aname:string);
procedure UtilXSetUfo (id:int; const u:URec);           { util.dat 33 / SKORE }
procedure UtilXLoadSkore (pl:int);                      { SKOREn.DAT: Ufos 101+ }
function  UtilXFindScore (aid:int; create:boolean) : int;   { index in XScore, 0 = none }
procedure UtilXConfigLine (s:string; isPHost:boolean);  { one line of a config file }
function  UtilXIsPHost : boolean;                       { PHOST and not planets.nu }
function  StrIf (b:boolean; const a1,a2:string) : string;

{ experience }
function  ExpLevelFromPoints (pts:longint) : int;
function  ExpLevelName (lvl:int) : string;
function  ExpTurnsUntil (target,pts:longint; growth:int) : int;   { 0 = unknown / reached }
function  ShipExpPoints (id:int) : longint;             { -1 = unknown }
function  PlanetExpPoints (id:int) : longint;
function  ShipExpLevelX (id:int) : int;                 { -1 = unknown / experience not used }
function  PlanetExpLevelX (id:int) : int;
function  GetShipExpLevel (id:integer) : integer;       { 0 if unknown - for the combat simulator }
function  GetPlanetExpLevel (id:integer) : integer;
function  PlanetExpGrowth (p:pptr) : int;               { predicted points per turn }
function  ExpNextText (lvl:int; pts:longint; growth:int) : string;   { "L2 ~5t" = level 2 in about 5 turns }
function  ExpInfoLine (lvl:int; pts:longint; growth:int) : string;   { "Soldier 1234 EP, L2 ~5t" }

{ wormholes }
function  WormStabilityName (code:int) : string;        { PHost stability code 0..5 }

{ map and info screens }
function  BangKindName (k:int) : string;
function  MineQuotaText (owner:int) : string;           { "Fields 12/40" or '' }
procedure UtilXScorePage;                               { U on the score screen }
function  UtilXHaveScores : boolean;

implementation

uses StrF, ptcgraph, Keyboard, Mouse;

function UtilXIsPHost : boolean;
  begin
    UtilXIsPHost:=PHOST and not Addon.NU;
  end;

function StrIf (b:boolean; const a1,a2:string) : string;
  begin
    if b then StrIf:=a1 else StrIf:=a2;
  end;

procedure ClearAll;
  var i : int;
  begin
    NumBang:=0;
    for i:=XUfoFirst to XUfoLast do
      if XUfo[i]<>nil then begin Dispose(XUfo[i]); XUfo[i]:=nil end;
    for i:=0 to 199 do begin WormUfo[i]:=-1; WormBidir[i]:=-1 end;
    FillChar(NonExist,SizeOf(NonExist),0);
    NumNonExist:=0;
    NumXScore:=0;
    PALOld:=-1; PALDecay:=-1; PALGain:=-1; PALTotal:=-1;
    for i:=1 to NUM_SHIPS do ShipExpPts[i]:=-1;
    for i:=1 to NUM_PLANETS do PlanetExpPts[i]:=-1;
    ShipExpGrowthId:=0; ShipExpGrowth:=0;
    LFName:=''; LFOpen:=No;
  end;

procedure UtilXBegin;
  begin
    if UtilXTurn<>today then
    begin
      ClearAll;
      UtilXTurn:=today;
    end;
    LFOpen:=No;
  end;

procedure UtilXAddBang (ax,ay,akind,asid,ainfo:int; const aname:string);
  var i : int;
  begin
    if (ax<=0) or (ay<=0) then Exit;
    for i:=1 to NumBang do                      { read twice (allies, restart) - keep one }
      with Bang[i] do
        if (x=ax) and (y=ay) and (kind=akind) and (sid=asid) then Exit;
    if NumBang>=MaxBang then Exit;
    inc(NumBang);
    with Bang[NumBang] do
    begin
      x:=ax; y:=ay; kind:=akind; sid:=asid; info:=ainfo;
      name:=aname;
    end;
  end;

procedure UtilXSetUfo (id:int; const u:URec);
  begin
    if (id<XUfoFirst) or (id>XUfoLast) then Exit;
    if XUfo[id]=nil then New(XUfo[id]);
    XUfo[id]^:=u;
  end;

procedure UtilXLoadSkore (pl:int);
  var f   : file;
      hd  : record
              junk      : array [1..96] of char;
              sig       : array [1..5] of char;
              num       : int;
              ver       : int;
            end;
      u   : URec;
      i   : int;
      rc  : word;
  begin
    if not OpenRW(f,'SKORE'+NStr(pl)+'.DAT',No) then Exit;
    BlockRead(f,hd,SizeOf(hd),rc);
    if (rc=SizeOf(hd)) and (hd.sig='yAmsz') and (hd.ver>0) and (hd.num>100) then
      for i:=XUfoFirst to Min(hd.num,XUfoLast) do
      begin
        FillChar(u,SizeOf(u),0);
        BlockRead(f,u.color,URecordSize,rc);
        if rc<URecordSize then Break;
        if u.color<>0 then
        begin
          u.when:=today;
          FillChar(u.px1,8,$FF);
          UtilXSetUfo(i,u);
        end;
      end;
    CloseData(f);
  end;

function UtilXFindScore (aid:int; create:boolean) : int;
  var i : int;
  begin
    UtilXFindScore:=0;
    for i:=1 to NumXScore do
      if XScore[i].id=aid then begin UtilXFindScore:=i; Exit end;
    if (not create) or (NumXScore>=MaxXScore) then Exit;
    inc(NumXScore);
    with XScore[NumXScore] do
    begin
      id:=aid;
      case aid of
        2 : name:='Build points (PAL)';
        3 : name:='Minefields allowed';
        4 : name:='Minefields laid';
        else name:='Score '+NStr0(aid);
      end;
      turnlimit:=-1; winlimit:=-1;
      for i:=1 to 11 do val[i]:=-1;
    end;
    UtilXFindScore:=NumXScore;
  end;

function UtilXHaveScores : boolean;
  begin
    UtilXHaveScores:=(NumXScore>0) or (PALTotal>=0);
  end;

{ ---------------------------------------------------------------- config }

procedure SetDefaults;
  const DefLv : array [1..4] of longint = (750,1500,3000,6000);
  var i : int;
  begin
    for i:=1 to MaxExpLevels do
      if i<=4 then ExpLevelPts[i]:=DefLv[i] else ExpLevelPts[i]:=ExpLevelPts[i-1]*2;
    ExperienceLimit:=1000000;
    EPPlanetAging:=25;
    EPPlanetGovernment:=0;
    EPShipIonStorm100MEV:=80;
    EPCombatKillScaling:=800;
    EPCombatDamageScaling:=200;
    for i:=1 to MaxExpLevels do begin EPCombatBoostRate[i]:=100; EPCombatBoostLevel[i]:=0 end;
    EPRecrewScaling:=30;
    ExactExperienceReports:=No;
  end;

procedure UtilXConfigLine (s:string; isPHost:boolean);
  var k,v : string;
      i,n : int;
      a   : array [1..MaxExpLevels] of longint;
  procedure GetList;                    { comma list; a missing tail repeats the last value }
    var t : string;
        j : int;
        c : int;
        l : longint;
    begin
      n:=0;
      t:=v;
      while (t<>'') and (n<MaxExpLevels) do
      begin
        j:=Pos(',',t);
        if j=0 then j:=Length(t)+1;
        v:=Copy(t,1,j-1); Trim(v);
        Delete(t,1,j);
        Val(v,l,c);
        if c<>0 then Break;
        inc(n); a[n]:=l;
      end;
      for j:=n+1 to MaxExpLevels do
        if n>0 then a[j]:=a[n] else a[j]:=0;
    end;
  begin
    if not isPHost then Exit;
    i:=Pos('=',s); if i=0 then Exit;
    k:=Copy(s,1,i-1); Trim(k); Upper(k);
    v:=Copy(s,i+1,255);
    i:=Pos('#',v); if i<>0 then v:=Copy(v,1,i-1);
    Trim(v);
    if k='EXPERIENCELEVELS' then
    begin
      GetList;
      if n>0 then for i:=1 to MaxExpLevels do ExpLevelPts[i]:=a[i];
    end
    else if k='EXPERIENCELIMIT' then begin GetList; if n>0 then ExperienceLimit:=a[1] end
    else if k='EPPLANETAGING' then begin GetList; if n>0 then EPPlanetAging:=a[1] end
    else if k='EPPLANETGOVERNMENT' then begin GetList; if n>0 then EPPlanetGovernment:=a[1] end
    else if k='EPSHIPIONSTORM100MEV' then begin GetList; if n>0 then EPShipIonStorm100MEV:=a[1] end
    else if k='EPCOMBATKILLSCALING' then begin GetList; if n>0 then EPCombatKillScaling:=a[1] end
    else if k='EPCOMBATDAMAGESCALING' then begin GetList; if n>0 then EPCombatDamageScaling:=a[1] end
    else if k='EPCOMBATBOOSTRATE' then
    begin
      GetList;
      if n>0 then for i:=1 to MaxExpLevels do EPCombatBoostRate[i]:=a[i];
    end
    else if k='EPCOMBATBOOSTLEVEL' then
    begin
      GetList;
      if n>0 then for i:=1 to MaxExpLevels do EPCombatBoostLevel[i]:=a[i];
    end
    else if k='EPRECREWSCALING' then begin GetList; if n>0 then EPRecrewScaling:=a[1] end
    else if k='EXACTEXPERIENCEREPORTS' then
    begin
      Upper(v);
      ExactExperienceReports:=(v='YES') or (v='ON') or (v='TRUE') or (v='1');
    end;
  end;

{ ---------------------------------------------------------------- experience }

function ExpLevelFromPoints (pts:longint) : int;
  var lv : int;
  begin
    lv:=0;
    while (lv<NumExperienceLevels) and (lv<MaxExpLevels) and (pts>=ExpLevelPts[lv+1]) do inc(lv);
    ExpLevelFromPoints:=lv;
  end;

function ExpLevelName (lvl:int) : string;
  var s,t : string;
      i,j : int;
  begin
    s:=ExperienceLevelNames;
    t:='';
    for i:=0 to lvl do
    begin
      j:=Pos(',',s);
      if j=0 then begin t:=s; s:='' end
      else begin t:=Copy(s,1,j-1); Delete(s,1,j) end;
      if (t='') and (i=lvl) then Break;
    end;
    Trim(t);
    if t='' then t:='Level '+NStr0(lvl);
    ExpLevelName:=t;
  end;

function ExpTurnsUntil (target,pts:longint; growth:int) : int;
  begin
    if (pts<0) or (growth<=0) or (pts>=target) then ExpTurnsUntil:=0
    else ExpTurnsUntil:=(target-pts+growth-1) div growth;
  end;

function ShipExpPoints (id:int) : longint;
  begin
    ShipExpPoints:=-1;
    if (id<1) or (id>NUM_SHIPS) or (UtilXTurn<>today) then Exit;
    if (TTurn<>nil) and (TTurn<>TEnd) then Exit;        { only known for today }
    ShipExpPoints:=ShipExpPts[id];
  end;

function PlanetExpPoints (id:int) : longint;
  begin
    PlanetExpPoints:=-1;
    if (id<1) or (id>NUM_PLANETS) or (UtilXTurn<>today) then Exit;
    if (TTurn<>nil) and (TTurn<>TEnd) then Exit;
    PlanetExpPoints:=PlanetExpPts[id];
  end;

function ShipExpLevelX (id:int) : int;
  var i : int;
      p : longint;
  begin
    i:=-1;
    if (id>=1) and (id<=NUM_SHIPS) then
    begin
      i:=ShipExperience(id);
      if i<0 then
      begin
        p:=ShipExpPoints(id);
        if (p>=0) and (NumExperienceLevels>0) then i:=ExpLevelFromPoints(p);
      end;
    end;
    ShipExpLevelX:=i;
  end;

function PlanetExpLevelX (id:int) : int;
  var i : int;
      p : longint;
  begin
    i:=-1;
    if (id>=1) and (id<=NUM_PLANETS) then
    begin
      i:=PlanetExperience(id);
      if i<0 then
      begin
        p:=PlanetExpPoints(id);
        if (p>=0) and (NumExperienceLevels>0) then i:=ExpLevelFromPoints(p);
      end;
    end;
    PlanetExpLevelX:=i;
  end;

function GetShipExpLevel (id:integer) : integer;
  var i : int;
  begin
    i:=ShipExpLevelX(id);
    if i<0 then i:=0;
    if (NumExperienceLevels>0) and (i>NumExperienceLevels) then i:=NumExperienceLevels;
    GetShipExpLevel:=i;
  end;

function GetPlanetExpLevel (id:integer) : integer;
  var i : int;
  begin
    i:=PlanetExpLevelX(id);
    if i<0 then i:=0;
    if (NumExperienceLevels>0) and (i>NumExperienceLevels) then i:=NumExperienceLevels;
    GetPlanetExpLevel:=i;
  end;

function PlanetExpGrowth (p:pptr) : int;
  var h : int;
  begin
    h:=-1;
    if p<>nil then
    begin
      h:=p^.Cstat;
      if (p^.natives>0) and (p^.Nrace>0) and (p^.Nstat>=0) and (p^.Nstat<h) then h:=p^.Nstat;
    end;
    if h>0 then PlanetExpGrowth:=EPPlanetAging+longint(EPPlanetGovernment)*h div 100
           else PlanetExpGrowth:=EPPlanetAging;
  end;

function ExpNextText (lvl:int; pts:longint; growth:int) : string;
  var n : int;
  begin
    ExpNextText:='';
    if (pts<0) or (lvl<0) or (lvl>=NumExperienceLevels) or (lvl>=MaxExpLevels) then Exit;
    n:=ExpTurnsUntil(ExpLevelPts[lvl+1],pts,growth);
    if n>0 then ExpNextText:='L'+NStr0(lvl+1)+' ~'+NStr0(n)+'t';
  end;

function ExpInfoLine (lvl:int; pts:longint; growth:int) : string;
  var s,t : string;
  begin
    s:='';
    if lvl>=0 then s:=ExpLevelName(lvl);
    if pts>=0 then
    begin
      s:=s+' '+NStr0(pts)+' EP';
      t:=ExpNextText(lvl,pts,growth);
      if t<>'' then s:=s+', '+t;
    end;
    ExpInfoLine:=s;
  end;

{ ---------------------------------------------------------------- wormholes }

function WormStabilityName (code:int) : string;
  begin
    if (code>=0) and (code<=5) then
      WormStabilityName:=Stability[code+1]+' '+Stability2[code+1]
    else WormStabilityName:='Unknown stability';
  end;

{ ---------------------------------------------------------------- screens }

function BangKindName (k:int) : string;
  begin
    case k of
      bkExplosion  : BangKindName:='Ship explosion';
      bkMineHit    : BangKindName:='Mine hit';
      bkMineField  : BangKindName:='Minefield explosion';
      bkMineHitNew : BangKindName:='Ship exploded in a minefield';
      else BangKindName:='Explosion';
    end;
  end;

function MineQuotaText (owner:int) : string;
  var a,l : int;
  begin
    MineQuotaText:='';
    if (owner<1) or (owner>11) or (UtilXTurn<>today) then Exit;
    if (TTurn<>nil) and (TTurn<>TEnd) then Exit;
    a:=UtilXFindScore(3,No);
    l:=UtilXFindScore(4,No);
    if (a=0) or (XScore[a].val[owner]<0) then Exit;
    if (l<>0) and (XScore[l].val[owner]>=0) then
      MineQuotaText:='Fields: '+NStr0(XScore[l].val[owner])+'/'+NStr0(XScore[a].val[owner])
    else MineQuotaText:='Fields allowed: '+NStr0(XScore[a].val[owner]);
  end;

procedure UtilXScorePage;
  const CW = 9*8;                       { column width }
        X0 = 13*8;
  var i,j,n,y : int;
      s       : string;
      rn      : string[12];
  begin
    ClearDevice;
    SetColor(White);
    OutTextXY(640-34*8,0,'P H O S T   U T I L   S C O R E S');
    Line(640-34*8,9,639,9);
    SetColor(LightGray);
    OutTextXY(0,0,'Turn '+NStr0(today));
    n:=Min(NumXScore,7);
    y:=32;
    OutTextXY(0,y,'Race');
    for j:=1 to n do
    begin
      case XScore[j].id of
        2 : s:='PAL';
        3 : s:='MinesMax';
        4 : s:='MinesLaid';
        else s:=Copy(XScore[j].name,1,8);
      end;
      OutTextXY(X0+(j-1)*CW,y,s);
    end;
    Line(0,y+10,639,y+10);
    y:=y+16;
    for i:=1 to 11 do
    begin
      s:='';
      for j:=1 to n do if XScore[j].val[i]>=0 then s:='*';
      if s='' then Continue;
      rn:=''; for j:=1 to 12 do rn:=rn+RaceName[i,j];
      Trim(rn);
      SetColor(IIF(i=player,White,LightGray));
      OutTextXY(0,y,Copy(rn,1,12));
      for j:=1 to n do
        if XScore[j].val[i]>=0 then
        begin
          s:=NStr0(XScore[j].val[i]);
          OutTextXY(X0+(j-1)*CW+CW-8-Length(s)*8,y,s);
        end;
      if i=player then Rectangle(0,y-3,639,y+10);
      y:=y+14;
    end;
    SetColor(LightGray);
    Line(0,y,639,y);
    y:=y+8;
    for j:=1 to NumXScore do
      with XScore[j] do
      begin
        if y>440 then Break;
        s:=NStr0(id)+': '+name;
        if winlimit>=0 then
        begin
          s:=s+' - wins at '+NStr0(winlimit);
          if turnlimit>0 then s:=s+' for '+NStr0(turnlimit)+Proper(turnlimit,' turn');
        end;
        if j>n then s:=s+' (not in the table)';
        OutTextXY(0,y,Copy(s,1,79));
        y:=y+10;
      end;
    if PALTotal>=0 then
    begin
      y:=y+6;
      SetColor(White);
      OutTextXY(0,y,'Own PAL: '+NStr0(PALOld)+' -'+NStr0(PALDecay)+' decay +'+
                    NStr0(PALGain)+' new = '+NStr0(PALTotal));
    end;
    if (NumXScore=0) and (PALTotal<0) then
    begin
      SetColor(LightGray);
      OutTextXY(0,y,'No score records (38/43/48/51) in UTIL.DAT this turn.');
    end;
    SetColor(DarkGray);
    OutTextXY(0,470,'Any key - back');
    ReadKey;
  end;

var i : int;
begin
  UtilXTurn:=0;
  for i:=XUfoFirst to XUfoLast do XUfo[i]:=nil;
  ClearAll;
  SetDefaults;
end.
