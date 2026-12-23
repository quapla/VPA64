{ VPA64 - 64-bit rewrite 2026: (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}{$H+}
unit NuGame;
{ 4.0a12: what VPA64 knows about a planets.nu game beyond the VGAP3 files.
  c2nu.pl (0.4.10 and later) writes VPA64NU.INI into the game directory on every
  unpack: the advantages that are active for the player, all game settings and
  the planets.nu number of every hull.  Without the file NuInfo stays False
  and nothing is filtered. }

interface

const NuMaxHull = 255;   {4.1.75: was 232 - as VPAData.NUM_HULLS}

{ 4.1.21: diplomacy (c2nu 0.4.22 writes [RELATIONS]). Levels as planets.nu
  sends them: -1 block communications, 0 none, 1 ambassador, 2 safe passage,
  3 share intel, 4 full alliance. }
type  TNuRel = record
        known    : boolean;
        pid      : longint;         { player id at planets.nu }
        lto      : longint;         { level we offer, as the host knows it }
        lfrom    : longint;         { level the other player offers us }
        conflict : longint;
        relid    : longint;
        lnew     : longint;         { level chosen in VPA64, sent with the turn }
        name     : string[24];
      end;
var   NuRel       : array [1..12] of TNuRel;

var   NuInfo      : boolean;                         { VPA64NU.INI was read }
      NuAdv       : array [0..255] of boolean;       { advantage active for the player }
      NuHullId    : array [1..NuMaxHull] of longint; { hull place in VPA64 -> planets.nu hull number }
      NuArtifacts : longint;
      NuWormholes : longint;
      NuHasRel    : boolean;                         { 4.1.21: section [RELATIONS] was read }
      NuWinCond   : longint;
      NuVicTurns  : longint;                         { 4.1.36: victory countdown - turns still to hold (message reader, VPA64WIN<n>.INI) }
      NuVicMine   : boolean;                         {         we are the ones who hold }
      NuSrvTurn   : longint;                         {         turn of the game list of the server }
      NuWinColor  : longint;                         {         colour for NuWinInfo }
      NuMyPP      : longint;                         { 4.1.22: own priority points (c2nu 0.4.25) }
      NuStatus    : longint;                         { 4.1.68: game status (c2nu 0.4.39), 3 = finished }
      NuWinners   : string[60];                      { 4.1.68: the winning races, comma separated }
      NuHasScore  : boolean;                         { 4.1.22: section [SCORES] was read }
      { 4.1.22: score board: planets, starbases, war ships, freighters, military score,
        its change, priority points, their change }
      NuScore     : array [1..12,1..15] of longint;   { 4.1.23: 9 score, 10 its change, 11 technological accumulator,
                                                       12 widest reach, 13 greatest warrior, 14 happy beings, 15 victory score }
      NuBonus     : array [0..5] of longint;         { 4.1.23: race that holds bonus 1..5; [0] = victory points for each }
      NuGoalName  : string[40];                      { 4.1.23: the goal the player can reach next, '' = none }
      NuGoal      : array [1..8] of longint;         { level, end turn, achievement, planets, ships, starbases, military, battles won }
      NuIniName   : string;                          { 4.1.23: the file NuLoad read }                         { 4.1.20: win condition of the game (c2nu 0.4.22), 0 = not known }
      { 4.0.29: combat range of the 11 torpedo types and hull abilities that
        matter in combat (c2nu 0.4.13 writes [TORPS] and [HULLFLAGS]) }
      NuTorpRange : array [1..11] of longint;
      NuHullFlags : array [1..NuMaxHull] of byte;
      NuRaceHullN : array [1..12] of byte;                { 4.1.31: all hulls a race may build (c2nu 0.4.30 [RACEHULLS]) }
      NuRaceHull  : array [1..12,1..NuMaxHull] of word;   {         as places in HULLSPEC.DAT; 4.1.75: was 1..64 }
      NuPlName    : array [1..30] of string[20];          { 4.1.31: user names (c2nu 0.4.30 [PLAYERS]) }
      NuHullSpec  : array [1..NuMaxHull] of string[40];  { 4.1.30: short note of the abilities }
      NuHullTxt   : array [1..NuMaxHull] of string[250]; { 4.1.52: planets.nu's text of the abilities (c2nu 0.4.37) }    { 1 gravitonic, 2 elusive, 4 squadron, 8 planet immunity }
      NuHasFlags  : boolean;                          { section [HULLFLAGS] was read }

{ 4.1.1: stellar cartography (c2nu 0.4.15 writes [STARS], [NEBULAS], [BLACKHOLES], [DEBRIS]) }
const NuStMax    = 600;
      NuMaxPlan  = 2047;
      stStar     = 1;     { r1 core, r2 reach of the radiation (sqrt(mass)), a mass, b temperature }
      stNebula   = 2;     { r1 radius, a intensity, b gas }
      stBlackHole= 3;     { r1 core, a width of a band, r2 = r1+9*a }
      stDebris   = 4;     { 4.1.10: debris disk; r1 radius, a planet that carries it (added by VPA64, see NuDebrisAdded) }
type  TNuStellar = record
                     kind      : byte;
                     x,y,r1,r2 : longint;
                     a,b       : longint;
                     name      : string[20];
                   end;
const NuShowK   : boolean = True;        { map layer on (Shift+K) }
const NuShowB   : boolean = False;       { 4.1.40: map layer homeworld sectors (Shift+B) }
var   NuSt      : array [1..NuStMax] of TNuStellar;
      NuStN     : longint;
      NuDebris  : array [1..NuMaxPlan] of smallint;  { planet -> 0 no planetoid, 1 planetoid, >1 planetoid with the radius of its disk }
      NuDebrisN : longint;
      NuDebrisAdded : boolean;                     { 4.1.10: the debris disks stand in NuSt }
      NuHasStellar : boolean;                      { VPA64NU.INI has the section [STARS] (c2nu.pl 0.4.15 and later) }
{ 4.1.14: wormholes and kinds of starbases (c2nu 0.4.17 writes [WORMHOLES], [BASETYPES]) }
const NuWormMax = 100;
type  TNuWorm = record
                  id,x,y,tx,ty  : longint;   { tx,ty = 0,0: other end not known }
                  stab,turn     : longint;
                  name          : string[20];
                end;
var   NuWorm      : array [1..NuWormMax] of TNuWorm;
      NuWormN     : longint;
      NuHasWorm   : boolean;                         { section [WORMHOLES] was read }
      NuWormAdded : boolean;                         { VPA64 has put them into the turn data }
      NuBaseType  : array [1..NuMaxPlan] of shortint; { -1 not known, 0 normal, 1 radiation shielded, 2 mining station, 3 command center }
{ 4.1.15: the values planets.nu gives with every recorded fight ([VCRS], c2nu 0.4.19):
  for the left and the right side beam kill bonus, beam charge rate, torpedo
  charge rate, torpedo miss percent, crew defense percent }
const NuVcrMax = 600;
var   NuVcr  : array [1..NuVcrMax,0..9] of smallint;
      NuVcrN : longint;
function  NuRadiationPath (x1,y1,x2,y2:longint; speed:double) : longint;  { sum over the turns of a course, as the planets.nu client }
function  NuWormEntry (x,y:longint) : longint;                   { index in NuWorm of the wormhole that can be entered here, 0 none }
function  NuWormTwoWay (i:longint) : boolean;
function  NuNeutronStar (i:longint) : boolean;
function  NuRadiationAt (x,y:longint) : longint;                 { at a point; 0 inside a core is not handled here }
function  NuRadiationSeg (x1,y1,x2,y2:longint) : longint;        { highest along a straight course }
function  NuNebulaIntensity (x,y:longint) : longint;
function  NuNebulaVisibility (intensity:longint) : longint;      { -1 = unlimited }
function  NuBlackHoleBand (x,y:longint) : longint;               { -1 outside, 0 core, 1..9 }
function  NuCoreOnCourse (x1,y1,x2,y2:longint) : longint;        { index of the star or black hole whose core the course touches, 0 none }
function  NuSegDist (cx,cy,x1,y1,x2,y2:double) : double;         { distance of a point from a straight course }

procedure NuLoad (const fn:string);
function  NuSet (const key:string) : string;         { game setting as text, '' if unknown }
function  NuSetOn (const key:string) : boolean;
function  NuSetInt (const key:string) : longint;
{ 4.1.20: Fight or Fail and the win condition as one line each }
function  NuFofInfo (turn,planets:longint; var txt:shortstring) : longint;
function  NuWinInfo (planets:longint) : string;
{ 4.1.21: diplomacy changes made in VPA64 wait in VPA64DIP.INI for c2nu }
procedure NuRelLoad (const fn:string; turn:longint);
procedure NuRelSave (const fn:string; turn:longint);
function  NuRelUsed (level,exceptRace:longint) : longint;
function  NuRelName (level:longint) : shortstring;
function  NuIsRaceHull (nuhull:longint) : boolean;   { hull belongs to the player's race }
function  NuHullOf (place:longint) : longint;
function  NuHullGravitonic (place:longint) : boolean;   { 4.0.29 }
function  NuHullInterdictor (place:longint) : boolean;  { 4.1.29: Aggregator Class Interdictor (2026) }
function  NuHullSpecial (place:longint) : string;        { 4.1.30: '' if none }
function  NuHullText (place:longint) : string;           { 4.1.52: '' if none }
function  NuHullElusive (place:longint) : boolean;      { 4.0.29: squadron hulls and, where the game says so, single gunboats }

implementation

uses SysUtils;

const MaxSet = 400;
      MaxRH  = NuMaxHull;   { 4.1.75: was 100 }
type  TKey = string[48];
      TVal = string[100];
var   SetKey   : array [1..MaxSet] of TKey;
      SetVal   : array [1..MaxSet] of TVal;
      SetCount : longint;
      RaceHull : array [1..MaxRH] of longint;
      RHCount  : longint;

procedure Reset0;
  var i : longint;
  begin
    NuInfo:=False;
    FillChar(NuAdv,SizeOf(NuAdv),0);
    for i:=1 to NuMaxHull do if i<=105 then NuHullId[i]:=i else NuHullId[i]:=0;
    NuArtifacts:=0; NuWormholes:=0; NuWinCond:=0; NuMyPP:=0;
    NuVicTurns:=0; NuVicMine:=False; NuSrvTurn:=0; NuStatus:=0; NuWinners:='';
    NuHasScore:=False; FillChar(NuScore,SizeOf(NuScore),0);
    FillChar(NuBonus,SizeOf(NuBonus),0); NuGoalName:=''; FillChar(NuGoal,SizeOf(NuGoal),0);
    NuHasRel:=False; FillChar(NuRel,SizeOf(NuRel),0);
    for i:=1 to 11 do NuTorpRange[i]:=300;
    NuTorpRange[11]:=340;                 { Quantum Torpedo }
    FillChar(NuHullFlags,SizeOf(NuHullFlags),0);
    FillChar(NuHullSpec,SizeOf(NuHullSpec),0);
    FillChar(NuHullTxt,SizeOf(NuHullTxt),0);
    FillChar(NuRaceHullN,SizeOf(NuRaceHullN),0); FillChar(NuRaceHull,SizeOf(NuRaceHull),0);
    FillChar(NuPlName,SizeOf(NuPlName),0);
    NuHasFlags:=False;
    NuStN:=0; NuDebrisN:=0; NuHasStellar:=False; NuDebrisAdded:=False;
    NuWormN:=0; NuHasWorm:=False; NuWormAdded:=False;
    NuVcrN:=0;
    FillChar(NuBaseType,SizeOf(NuBaseType),$FF);
    FillChar(NuDebris,SizeOf(NuDebris),0);
    SetCount:=0; RHCount:=0;
  end;

function NuHullOf (place:longint) : longint;
  begin
    if (place>=1) and (place<=NuMaxHull) then NuHullOf:=NuHullId[place] else NuHullOf:=0;
  end;

function IsOn (const v:string) : boolean;
  var u : string;
  begin
    u:=UpperCase(Trim(v));
    IsOn:=(u='1') or (u='YES') or (u='TRUE') or (u='ON');
  end;

{ next number of a list "a,b,c,name" - removes it from v }
function CutNum (var v:string) : longint;
  var p,code : longint;
      n      : longint;
  begin
    p:=Pos(',',v);
    if p=0 then p:=Length(v)+1;
    Val(Trim(Copy(v,1,p-1)),n,code);
    if code<>0 then n:=0;
    Delete(v,1,p);
    CutNum:=n;
  end;

procedure AddStellar (k:byte; v:string);
  begin
    if NuStN>=NuStMax then Exit;
    Inc(NuStN);
    with NuSt[NuStN] do
    begin
      kind:=k;
      x:=CutNum(v); y:=CutNum(v); r1:=CutNum(v);
      a:=0; b:=0; r2:=r1;
      case k of
        stStar      : begin a:=CutNum(v); b:=CutNum(v); r2:=Trunc(Sqrt(a)); if r2*r2<a then Inc(r2) end; { 4.1.8: rounded up, as planets.nu shows it }
        stNebula    : begin a:=CutNum(v); b:=CutNum(v) end;
        stBlackHole : begin a:=CutNum(v); r2:=r1+9*a end;
      end;
      name:=Copy(Trim(v),1,20);
    end;
  end;

procedure AddWorm (const k:string; v:string);
  var n,code : longint;
  begin
    Val(k,n,code);
    if (code<>0) or (NuWormN>=NuWormMax) then Exit;
    Inc(NuWormN);
    with NuWorm[NuWormN] do
    begin
      id:=n;
      x:=CutNum(v); y:=CutNum(v); tx:=CutNum(v); ty:=CutNum(v);
      stab:=CutNum(v); turn:=CutNum(v);
      name:=Copy(Trim(v),1,20);
    end;
  end;

function NuWormEntry (x,y:longint) : longint;
  var i : longint;
  begin
    NuWormEntry:=0;
    for i:=1 to NuWormN do
      if (NuWorm[i].x=x) and (NuWorm[i].y=y) then begin NuWormEntry:=i; Exit end;
  end;

function NuWormTwoWay (i:longint) : boolean;
  var j : longint;
  begin
    NuWormTwoWay:=False;
    if (i<1) or (i>NuWormN) then Exit;
    for j:=1 to NuWormN do
      if (j<>i) and (NuWorm[j].name=NuWorm[i].name) and
         (NuWorm[j].x=NuWorm[i].tx) and (NuWorm[j].y=NuWorm[i].ty) then NuWormTwoWay:=True;
  end;

function NuNeutronStar (i:longint) : boolean;
  begin
    NuNeutronStar:=(i>=1) and (i<=NuStN) and (NuSt[i].kind=stStar) and (NuSt[i].r1>=5) and (NuSt[i].r1<=10);
  end;

function CeilL (v:double) : longint;
  var n : longint;
  begin
    n:=Trunc(v);
    if v>n then Inc(n);
    CeilL:=n;
  end;

function NuSegDist (cx,cy,x1,y1,x2,y2:double) : double;
  var dx,dy,l2,t : double;
  begin
    dx:=x2-x1; dy:=y2-y1;
    l2:=dx*dx+dy*dy;
    if l2<=0 then t:=0
    else begin
      t:=((cx-x1)*dx+(cy-y1)*dy)/l2;
      if t<0 then t:=0 else if t>1 then t:=1;
    end;
    NuSegDist:=Sqrt(Sqr(cx-(x1+t*dx))+Sqr(cy-(y1+t*dy)));
  end;

function NuRadiationAt (x,y:longint) : longint;
  var i,r : longint;
      d,rr : double;
  begin
    r:=0;
    for i:=1 to NuStN do
      if (NuSt[i].kind=stStar) and not NuNeutronStar(i) and (NuSt[i].a>0) then
      begin
        rr:=Sqrt(NuSt[i].a);
        d:=Sqrt(Sqr(1.0*x-NuSt[i].x)+Sqr(1.0*y-NuSt[i].y));
        if d<=rr then Inc(r,CeilL(NuSt[i].b/100*(1-d/rr)));
      end;
    NuRadiationAt:=r;
  end;

function NuRadiationSeg (x1,y1,x2,y2:longint) : longint;
  var i,r : longint;
      d,rr : double;
  begin
    r:=0;
    for i:=1 to NuStN do
      if (NuSt[i].kind=stStar) and not NuNeutronStar(i) and (NuSt[i].a>0) then
      begin
        rr:=Sqrt(NuSt[i].a);
        d:=NuSegDist(NuSt[i].x,NuSt[i].y,x1,y1,x2,y2);
        if d<=rr+1 then Inc(r,CeilL(NuSt[i].b/100*(1-d/rr)));
      end;
    if r<0 then r:=0;
    NuRadiationSeg:=r;
  end;

{ 4.1.14: the radiation of a whole course - one value for every turn on the
  way, added up (getPathRadiation of the planets.nu client) }
function NuRadiationPath (x1,y1,x2,y2:longint; speed:double) : longint;
  var cx,cy,nx,ny,d,dx,dy : double;
      r,n                 : longint;
  begin
    NuRadiationPath:=0;
    if NuStN=0 then Exit;
    if ((x1=x2) and (y1=y2)) or (speed<=0) then
      begin NuRadiationPath:=NuRadiationSeg(x1,y1,x1,y1); Exit end;
    r:=0; n:=0;
    cx:=x1; cy:=y1;
    d:=Sqrt(Sqr(1.0*x2-x1)+Sqr(1.0*y2-y1));
    dx:=x2-x1; dy:=y2-y1;
    repeat
      if Sqrt(Sqr(x2-cx)+Sqr(y2-cy))<speed+0.5 then begin nx:=x2; ny:=y2 end
      else begin nx:=cx+dx*speed/d; ny:=cy+dy*speed/d end;
      Inc(r,NuRadiationSeg(Round(cx),Round(cy),Round(nx),Round(ny)));
      cx:=nx; cy:=ny;
      Inc(n);
    until ((cx=x2) and (cy=y2)) or (n>=200);
    NuRadiationPath:=r;
  end;

function NuNebulaIntensity (x,y:longint) : longint;
  var i,n : longint;
      d   : double;
  begin
    n:=0;
    for i:=1 to NuStN do
      if (NuSt[i].kind=stNebula) and (NuSt[i].r1>0) then
      begin
        d:=Sqrt(Sqr(1.0*x-NuSt[i].x)+Sqr(1.0*y-NuSt[i].y));
        if d<NuSt[i].r1 then Inc(n,CeilL(NuSt[i].a*(1-d/NuSt[i].r1)));
      end;
    if (n>0) and (n<15) then n:=15;
    NuNebulaIntensity:=n;
  end;

function NuNebulaVisibility (intensity:longint) : longint;
  begin
    if intensity>0 then NuNebulaVisibility:=4000 div (intensity+1) else NuNebulaVisibility:=-1;
  end;

function NuBlackHoleBand (x,y:longint) : longint;
  var i : longint;
      d : double;
  begin
    NuBlackHoleBand:=-1;
    for i:=1 to NuStN do
      if (NuSt[i].kind=stBlackHole) and (NuSt[i].a>0) then
      begin
        d:=Sqrt(Sqr(1.0*x-NuSt[i].x)+Sqr(1.0*y-NuSt[i].y));
        if d<=NuSt[i].r2 then
        begin
          if d<=NuSt[i].r1 then NuBlackHoleBand:=0
          else NuBlackHoleBand:=CeilL((d-NuSt[i].r1)/NuSt[i].a);
          Exit;
        end;
      end;
  end;

function NuCoreOnCourse (x1,y1,x2,y2:longint) : longint;
  var i : longint;
  begin
    NuCoreOnCourse:=0;
    for i:=1 to NuStN do
      if NuSt[i].kind in [stStar,stBlackHole] then
        if NuSegDist(NuSt[i].x,NuSt[i].y,x1,y1,x2,y2)<=NuSt[i].r1+1 then
          begin NuCoreOnCourse:=i; Exit end;
  end;

{ 4.1.21: takes the first number off a comma separated list }
function RelNum (var v:string) : longint;
  var p,n,code : longint;
  begin
    p:=Pos(',',v);
    if p=0 then p:=Length(v)+1;
    Val(Trim(Copy(v,1,p-1)),n,code);
    if code<>0 then n:=0;
    Delete(v,1,p);
    RelNum:=n;
  end;

procedure NuLoad (const fn:string);
  var t        : text;
      line,sec : string;
      k,v      : string;
      p,n,code : longint;
      fm       : byte;
  begin
    Reset0;
    NuIniName:=fn;
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(t,fn); {$I-} Reset(t); {$I+}
    FileMode:=fm;
    if IOResult<>0 then Exit;
    sec:='';
    while not Eof(t) do
    begin
      {$I-} ReadLn(t,line); {$I+}
      if IOResult<>0 then Break;
      line:=Trim(line);
      if (line='') or (line[1]=';') then Continue;
      if line[1]='[' then
      begin
        p:=Pos(']',line);
        if p>0 then sec:=UpperCase(Copy(line,2,p-2));
        if sec='STARS' then NuHasStellar:=True;
        if sec='WORMHOLES' then NuHasWorm:=True;
        if sec='RELATIONS' then NuHasRel:=True;
        if sec='SCORES' then NuHasScore:=True;
        Continue;
      end;
      p:=Pos('=',line);
      if p=0 then Continue;
      k:=Trim(Copy(line,1,p-1));
      v:=Copy(line,p+1,Length(line));     { 4.1.75: was 255 - [RACEHULLS] and RaceHulls can be longer }
      if sec<>'SETTINGS' then
      begin
        n:=Pos(';',v);
        if n>0 then v:=Copy(v,1,n-1);     { comment behind the value }
      end;
      v:=Trim(v);
      if sec='BONUSES' then                 { 4.1.23 }
      begin
        Val(k,n,code);
        if (code=0) and (n>=0) and (n<=5) then begin Val(v,p,code); if code=0 then NuBonus[n]:=p end;
      end
      else
      if sec='GOAL' then                    { 4.1.23 }
      begin
        k:=UpperCase(k);
        if k='NAME' then NuGoalName:=Copy(v,1,40)
        else begin
          Val(v,p,code);
          if code<>0 then p:=0;
          if k='LEVEL' then NuGoal[1]:=p else if k='ENDTURN' then NuGoal[2]:=p
          else if k='ACHIEVEMENT' then NuGoal[3]:=p else if k='PLANETS' then NuGoal[4]:=p
          else if k='SHIPS' then NuGoal[5]:=p else if k='STARBASES' then NuGoal[6]:=p
          else if k='MILITARY' then NuGoal[7]:=p else if k='BATTLESWON' then NuGoal[8]:=p;
        end;
      end
      else
      if sec='SCORES' then                  { 4.1.22: race = eight numbers }
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=12) then
          for p:=1 to 15 do NuScore[n,p]:=RelNum(v);
      end
      else
      if sec='RELATIONS' then               { 4.1.21: race = player id, to, from, conflict, relation id ; user name }
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=12) then
          with NuRel[n] do
          begin
            known:=True;
            pid:=RelNum(v); lto:=RelNum(v); lfrom:=RelNum(v); conflict:=RelNum(v); relid:=RelNum(v);
            lnew:=lto;
            p:=Pos(';',line);
            if p>0 then name:=Trim(Copy(line,p+1,24)) else name:='';
          end;
      end
      else
      if sec='ADVANTAGES' then
      begin
        Val(k,n,code);
        if (code=0) and (n>=0) and (n<=255) then NuAdv[n]:=IsOn(v);
      end
      else if sec='HULLS' then
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=NuMaxHull) then
        begin
          Val(v,p,code);
          if code=0 then NuHullId[n]:=p;
        end;
      end
      else if sec='STARS' then AddStellar(stStar,v)
      else if sec='NEBULAS' then AddStellar(stNebula,v)
      else if sec='BLACKHOLES' then AddStellar(stBlackHole,v)
      else if sec='VCRS' then
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=NuVcrMax) then
        begin
          for p:=0 to 9 do NuVcr[n,p]:=CutNum(v);
          if n>NuVcrN then NuVcrN:=n;
        end;
      end
      else if sec='WORMHOLES' then AddWorm(k,v)
      else if sec='BASETYPES' then
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=NuMaxPlan) then
        begin
          Val(v,p,code);
          if (code=0) and (p>=0) and (p<=3) then NuBaseType[n]:=p;
        end;
      end
      else if sec='DEBRIS' then
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=NuMaxPlan) then
        begin
          Val(v,p,code);
          if (code=0) and (p>0) then begin NuDebris[n]:=p; Inc(NuDebrisN) end;
        end;
      end
      else if sec='TORPS' then
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=11) then
        begin
          Val(v,p,code);
          if (code=0) and (p>0) then NuTorpRange[n]:=p;
        end;
      end
      else if sec='RACEHULLS' then          { 4.1.31, c2nu.pl 0.4.30: race = place,place,... }
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=12) then
          while (Trim(v)<>'') and (NuRaceHullN[n]<NuMaxHull) do   { 4.1.75: was 64 }
          begin
            p:=CutNum(v);
            if (p>=1) and (p<=NuMaxHull) then
            begin
              Inc(NuRaceHullN[n]);
              NuRaceHull[n,NuRaceHullN[n]]:=p;
            end;
          end;
      end
      else if sec='PLAYERS' then            { 4.1.31, c2nu.pl 0.4.30: player = user name }
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=30) then NuPlName[n]:=Copy(Trim(v),1,20);
      end
      else if sec='HULLSPECIALTEXT' then    { 4.1.52, c2nu.pl 0.4.37 }
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=NuMaxHull) then NuHullTxt[n]:=Copy(v,1,250);
      end
      else if sec='HULLSPECIAL' then        { 4.1.30, c2nu.pl 0.4.29 }
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=NuMaxHull) then NuHullSpec[n]:=Copy(v,1,40);
      end
      else if sec='HULLFLAGS' then
      begin
        NuHasFlags:=True;
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=NuMaxHull) then
        begin
          v:=UpperCase(v);
          NuHullFlags[n]:=0;
          if Pos('G',v)>0 then NuHullFlags[n]:=NuHullFlags[n] or 1;
          if Pos('E',v)>0 then NuHullFlags[n]:=NuHullFlags[n] or 2;
          if Pos('S',v)>0 then NuHullFlags[n]:=NuHullFlags[n] or 4;
          if Pos('P',v)>0 then NuHullFlags[n]:=NuHullFlags[n] or 8;
          if Pos('I',v)>0 then NuHullFlags[n]:=NuHullFlags[n] or 16;   { 4.1.29 }
        end;
      end
      else if sec='SETTINGS' then
      begin
        if SetCount<MaxSet then
        begin
          Inc(SetCount);
          SetKey[SetCount]:=LowerCase(k);
          SetVal[SetCount]:=v;
        end;
      end
      else if sec='GAME' then
      begin
        k:=UpperCase(k);
        if k='ARTIFACTS' then begin Val(v,n,code); if code=0 then NuArtifacts:=n end
        else if k='WORMHOLES' then begin Val(v,n,code); if code=0 then NuWormholes:=n end
        else if k='WINCONDITION' then begin Val(v,n,code); if code=0 then NuWinCond:=n end
        else if k='SERVERTURN' then begin Val(v,n,code); if code=0 then NuSrvTurn:=n end
        else if k='MYPP' then begin Val(v,n,code); if code=0 then NuMyPP:=n end
        else if k='STATUS' then begin Val(v,n,code); if code=0 then NuStatus:=n end   { 4.1.68 }
        else if k='WINNERS' then NuWinners:=','+v+','
        else if k='RACEHULLS' then
        begin
          { the list can be longer than 255 characters: read it from the raw line }
          v:=v+',';
          while (v<>'') and (RHCount<MaxRH) do
          begin
            p:=Pos(',',v);
            if p=0 then Break;
            Val(Trim(Copy(v,1,p-1)),n,code);
            if code=0 then begin Inc(RHCount); RaceHull[RHCount]:=n end;
            Delete(v,1,p);
          end;
        end;
      end;
    end;
    Close(t);
    NuInfo:=True;
  end;

function NuSet (const key:string) : string;
  var i : longint;
      k : string;
  begin
    NuSet:='';
    k:=LowerCase(key);
    for i:=1 to SetCount do
      if SetKey[i]=k then begin NuSet:=SetVal[i]; Exit end;
  end;

function NuSetOn (const key:string) : boolean;
  begin NuSetOn:=IsOn(NuSet(key)); end;

function NuSetInt (const key:string) : longint;
  var n,code : longint;
  begin
    Val(Trim(NuSet(key)),n,code);
    if code<>0 then n:=0;
    NuSetInt:=n;
  end;

{ 4.1.20: Fight or Fail. settings.fightorfail is the number of planets a
  player must own now, fofincrement the number of turns after which it rises
  by one. Result: 0 = not played with Fight or Fail, 1 = safe, 2 = exactly at
  the limit or below the limit of the next rise, 3 = below the limit. }
function NuFofInfo (turn,planets:longint; var txt:shortstring) : longint;
  var fof,step,nxt : longint;
      s1,s2 : string;
  begin
    NuFofInfo:=0; txt:='';
    if not NuInfo then Exit;
    fof:=NuSetInt('fightorfail');
    step:=NuSetInt('fofincrement');
    if fof<=0 then
    begin
      if step>0 then begin NuFofInfo:=1; txt:='FoF: not active yet' end;
      Exit;
    end;
    Str(fof,s1);
    txt:='FoF '+s1;
    nxt:=0;
    if (NuSetInt('fofaccelstartturn')>0) and (turn>=NuSetInt('fofaccelstartturn')) then
      txt:=txt+' (accelerating)'
    else if step>0 then
    begin
      nxt:=(turn div step+1)*step;
      Str(nxt,s2);
      txt:=txt+' (+1 T'+s2+')';
    end;
    Str(planets,s1);
    txt:=txt+': you '+s1;
    if planets<fof then begin NuFofInfo:=3; txt:=txt+', FAIL' end
    else if (planets=fof) or ((nxt>0) and (nxt-turn<=1) and (planets<fof+1)) then
      begin NuFofInfo:=2; txt:=txt+', at limit' end
    else begin NuFofInfo:=1; txt:=txt+', safe' end;
  end;

{ 4.1.20: the win condition. Diplomatic planets: 40 % of the planets alone,
  10 % more for each full ally; total planets: 50 % alone. }
function NuWinInfo (planets:longint) : string;
  var np,solo,ally,ma : longint;
      s1,s2,s3 : string;
  begin
    NuWinInfo:='';
    NuWinColor:=7;                               { LightGray }
    if not NuInfo then Exit;
    np:=NuSetInt('numplanets');
    case NuWinCond of
      1,2 : if np>0 then
            begin
              if NuWinCond=1 then solo:=(np*4+9) div 10 else solo:=(np+1) div 2;
              Str(solo,s1); Str(np,s2);
              s3:='Win: '+s1+'/'+s2+' planets';
              ma:=NuSetInt('maxallies');
              if (NuWinCond=1) and (ma>0) then
              begin
                if ma>6 then ma:=6;
                ally:=(np*(4+ma)+9) div 10;
                Str(ally,s1); Str(ma,s2);
                if ma=1 then s3:=s3+' ('+s1+' with ally)' else s3:=s3+' ('+s1+' with '+s2+' allies)';
              end;
              if planets>=solo then s3:=s3+', reached'
              else begin Str(solo-planets,s1); s3:=s3+', '+s1+' to go' end;
              { 4.1.36: the victory countdown of planets.nu }
              if NuVicTurns>0 then
              begin
                Str(NuVicTurns,s1);
                Str(solo,s2);
                if NuVicMine then
                begin
                  s3:='Win: '+s2+' planets reached - hold '+s1+' more turn';
                  if NuVicTurns>1 then s3:=s3+'s';
                  NuWinColor:=10;               { LightGreen }
                end
                else begin
                  s3:='Win: '+s2+' planets - ENEMY WINS IN '+s1+' TURN';
                  if NuVicTurns>1 then s3:=s3+'S';
                  NuWinColor:=12;               { LightRed }
                end;
              end;
              NuWinInfo:=s3;
            end;
      3 : NuWinInfo:='Win: military score';
      4 : NuWinInfo:='Win: fixed number of turns';
      5 : if np>0 then                         { 4.1.65: how many are missing }
          begin
            Str(planets,s1); Str(np,s2);
            s3:='Win: all planets, '+s1+'/'+s2;
            if planets>=np then s3:=s3+', reached'
            else begin Str(np-planets,s1); s3:=s3+', '+s1+' to go' end;
            NuWinInfo:=s3;
          end
          else NuWinInfo:='Win: all planets';
      6 : NuWinInfo:='Win: no winner';
      7 : NuWinInfo:='Win: last players standing';
      8 : NuWinInfo:='Win: victory score';
    end;
  end;

{ 4.1.21: number of players we offer at least this level, without one race }
function NuRelUsed (level,exceptRace:longint) : longint;
  var i,n : longint;
  begin
    n:=0;
    for i:=1 to 12 do
      if NuRel[i].known and (i<>exceptRace) and (NuRel[i].lnew>=level) then Inc(n);
    NuRelUsed:=n;
  end;

function NuRelName (level:longint) : shortstring;
  begin
    case level of
      -1 : NuRelName:='Blocked';
       0 : NuRelName:='None';
       1 : NuRelName:='Ambassador';
       2 : NuRelName:='Safe Passage';
       3 : NuRelName:='Share Intel';
       4 : NuRelName:='Full Alliance';
      else NuRelName:='?';
    end;
  end;

{ 4.1.21: VPA64DIP.INI holds the levels chosen in VPA64 for one turn:
  "Turn = n" and "race = level". c2nu sends them with the turn. A file of
  another turn is ignored. }
procedure NuRelLoad (const fn:string; turn:longint);
  var t        : text;
      line,k,v : string;
      p,n,l,code,ft : longint;
      fm       : byte;
  begin
    for n:=1 to 12 do NuRel[n].lnew:=NuRel[n].lto;
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(t,fn); {$I-} Reset(t); {$I+}
    FileMode:=fm;
    if IOResult<>0 then Exit;
    ft:=-1;
    while not Eof(t) do
    begin
      {$I-} ReadLn(t,line); {$I+}
      if IOResult<>0 then Break;
      line:=Trim(line);
      if (line='') or (line[1]=';') or (line[1]='[') then Continue;
      p:=Pos('=',line);
      if p=0 then Continue;
      k:=UpperCase(Trim(Copy(line,1,p-1)));
      v:=Trim(Copy(line,p+1,255));
      if k='TURN' then begin Val(v,ft,code); if code<>0 then ft:=-1 end
      else if ft=turn then
      begin
        Val(k,n,code);
        if (code=0) and (n>=1) and (n<=12) and NuRel[n].known then
        begin
          Val(v,l,code);
          if (code=0) and (l>=-1) and (l<=4) then NuRel[n].lnew:=l;
        end;
      end;
    end;
    Close(t);
  end;

procedure NuRelSave (const fn:string; turn:longint);
  var t : text;
      n : longint;
      any : boolean;
  begin
    any:=False;
    for n:=1 to 12 do
      if NuRel[n].known and (NuRel[n].lnew<>NuRel[n].lto) then any:=True;
    if IOResult<>0 then ;
    Assign(t,fn);
    if not any then
    begin
      {$I-} Erase(t); {$I+}
      if IOResult<>0 then ;
      Exit;
    end;
    {$I-} Rewrite(t); {$I+}
    if IOResult<>0 then Exit;
    WriteLn(t,'; diplomacy levels chosen in VPA64 (Alt-D) - c2nu sends them with the turn');
    WriteLn(t,'; race = level: -1 block communications, 0 none, 1 ambassador, 2 safe passage, 3 share intel, 4 full alliance');
    WriteLn(t,'[DIPLOMACY]');
    WriteLn(t,'Turn = ',turn);
    for n:=1 to 12 do
      if NuRel[n].known and (NuRel[n].lnew<>NuRel[n].lto) then
        WriteLn(t,n,' = ',NuRel[n].lnew);
    Close(t);
  end;

function NuHullGravitonic (place:longint) : boolean;
  var h : longint;
  begin
    NuHullGravitonic:=False;
    if (place<1) or (place>NuMaxHull) then Exit;
    if NuHasFlags then NuHullGravitonic:=(NuHullFlags[place] and 1<>0)
    else begin
      h:=NuHullId[place];                 { older VPA64NU.INI: the three classic hulls }
      NuHullGravitonic:=(h=44) or (h=45) or (h=46);
    end;
  end;

{ 4.1.29: the hull can set the Interdict mission - flag I from c2nu.pl 0.4.28,
  else hull 123 of planets.nu, the Aggregator Class Interdictor }
function NuHullInterdictor (place:longint) : boolean;
  begin
    NuHullInterdictor:=False;
    if (place<1) or (place>NuMaxHull) then Exit;
    NuHullInterdictor:=(NuHullFlags[place] and 16<>0) or (NuHullId[place]=123);
  end;

function NuHullText (place:longint) : string;
  begin
    NuHullText:='';
    if (place>=1) and (place<=NuMaxHull) then NuHullText:=NuHullTxt[place];
  end;

function NuHullSpecial (place:longint) : string;
  begin
    NuHullSpecial:='';
    if (place>=1) and (place<=NuMaxHull) then NuHullSpecial:=NuHullSpec[place];
  end;

function NuHullElusive (place:longint) : boolean;
  var h : longint;
  begin
    NuHullElusive:=False;
    if (place<1) or (place>NuMaxHull) then Exit;
    h:=NuHullId[place];
    if NuHasFlags then NuHullElusive:=(NuHullFlags[place] and 2<>0)
    else NuHullElusive:=(h=1065) or (h=1071) or (h=2065) or (h=2071);
    { Topez Class Gunboat and Ru25 Gunboat: elusive where the game sets a miss rate }
    if ((h=65) or (h=71)) and (NuSetInt('torpedomissrateforsinglegunboats')>0) then NuHullElusive:=True;
  end;

function NuIsRaceHull (nuhull:longint) : boolean;
  var i : longint;
  begin
    NuIsRaceHull:=False;
    for i:=1 to RHCount do
      if RaceHull[i]=nuhull then begin NuIsRaceHull:=True; Exit end;
  end;

begin
  Reset0;
end.
