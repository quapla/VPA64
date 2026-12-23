{ VPA64 - 64-bit rewrite 2026: (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}
unit Simul;
{ VPA64 4.1.48: the future simulation.

  "+" beyond the current turn lets the host work one turn after the other
  with the player's own orders; in every simulated turn the orders can be
  changed as in a real one. "-" goes one turn back, "=" back to the real
  turn. Only the own side is computed: foreign ships go on along their seen
  course, the rest of the others stays as known. Visible fights are rated
  with the combat simulator ("dead 80%").

  The simulation of the real turn tno is kept in VPA64SIM<p>_<tno>.DB: for every
  simulated turn the computed start (S) and the state with the player's
  orders (E); the orders are what differs between the two. When the next
  real turn comes, the compare page (also Alt-S) shows how far the plan was
  off and takes over the orders of the planned turn - all, none or the
  selected objects; what does not fit any more is adapted and listed. The
  new simulation is filled with the orders of the old one.

  While a simulated turn is on screen, nothing is written but this file:
  VPAData.SimBlock stops every other writer. }

interface

uses TPCompat, AuxF, VPAData;

procedure SimKey (dir:int);            { +1 one turn on, -1 one back, 0 = back to the real turn }

var   SimWas : boolean;                { 4.1.55: starts False;: the simulation was used in this session (4.1.74: + asks anyway) }
function  SimStart : boolean;          { at the start; 4.1.66: never shows the page, sets StartHint }
var   StartHint : byte;                { 4.1.66: 1 = a plan of the turn before (Alt-S), 2 = changes (Alt-S) }
procedure DrawStartHint;
function  GameOverScreen : boolean;   { 4.1.68: Yes = it was shown }
procedure SimComparePage (auto:boolean);   { Alt-S }
function  SimTowNote (id:int; var c:byte) : string;    { 4.1.82: how the tow of ship id went before the shown simulated turn }

implementation

uses StrF, ptcgraph, Screen, Keyboard, Mouse, Building, ExtFeat, VCS, VPA2, VPA3, NuGame;

const SimMax  = 99;
      SimVer  = 3;               {4.1.74: base records with MAX_RH hull places (1 is read as well); 4.1.75: 3 = 255 places (1 and 2 = 20 and 48 are read)}
      SimTag  : string[8] = 'VPA64SIM';
      NoRisk  = -1;
      HelpSimPage = 22;            { page of VPA64.HLP }

type  PRisk   = ^SimRiskArr;
      TSimT   = record
                  S,E : tdptr;          { computed start / with the orders }
                  R   : PRisk;          { combat risk of the own ships, % }
                end;
      TPtrArr = array [0..4095] of pointer;
      PPtrArr = ^TPtrArr;
      TBoolS  = array [1..NUM_SHIPS] of boolean;
      TBoolP  = array [1..NUM_PLANETS] of boolean;

var   ST        : array [1..SimMax] of TSimT;   { the simulation of this turn }
      SimN      : int;                  { turns simulated }
      SimDirty  : int;                  { first turn whose start must be computed again }
      SimT0     : int;                  { the real turn }
      PV        : TSimT;                { turn 1 of the simulation of the turn before }
      PVHave    : boolean;
      RealData  : tdptr;                { the real turn while a simulated one is shown }
      RealStart : tdptr;                { the real turn as it was loaded }
      RealChg   : array [xtype,0..(NUM_SHIPS+1) div 8] of byte;
      RealDataChg : boolean;
      RealHash  : longint;
      PDisReal  : ^PDArr;
      BDisReal  : ^BDArr;
      SimReady  : boolean;
      SimLog    : array [1..300] of string[78];
      SimLogN   : int;
      UseSel    : boolean;              { take over only the selected objects }
      SelS      : ^TBoolS;
      SelP      : ^TBoolP;
      Takeover  : boolean;              { ApplyOrders works on the real turn }
      SimTookS,SimTookP : int;          { objects with orders taken over }

{ --------------------------------------------------------------------- }
{ helpers                                                               }

procedure Log (const s:string);
  begin
    if SimLogN<300 then begin inc(SimLogN); SimLog[SimLogN]:=Copy(s,1,78) end;
  end;

function IIFS (b:boolean; const a1,a2:string) : string;
  begin
    if b then IIFS:=a1 else IIFS:=a2;
  end;

function SameFC (const a,b:fcstr) : boolean;
  begin
    SameFC:=(a[1]=b[1]) and (a[2]=b[2]) and (a[3]=b[3]);
  end;

function ShipName (s:sptr) : string;
  var n : string[20];
      i : int;
  begin
    n:='';
    if s<>nil then
      for i:=1 to 20 do if s^.name[i] in [' '..#126] then n:=n+s^.name[i];
    while (n<>'') and (n[Length(n)]=' ') do Delete(n,Length(n),1);
    ShipName:=n;
  end;

function PlName (p:int) : string;
  var n : string[20];
      i : int;
  begin
    n:='';
    if (PlanName<>nil) and (p>=1) and (p<=NUM_PLANETS) then
      for i:=1 to 20 do if PlanName^[p,i] in [' '..#126] then n:=n+PlanName^[p,i];
    while (n<>'') and (n[Length(n)]=' ') do Delete(n,Length(n),1);
    PlName:=n;
  end;

function SimFileName (tno:int) : string;
  var s : string[5];
  begin
    Str(tno,s);
    while Length(s)<3 do s:='0'+s;
    SimFileName:=addir+'VPA64SIM'+plstr+'_'+s+'.DB';
  end;

function FileThere (const fn:string) : boolean;
  var f : file;
  begin
    if IOResult<>0 then ;
    Assign(f,fn);
    FileMode:=0 or $40;
    Reset(f,1);
    FileMode:=2 or $40;
    FileThere:=IOResult=0;
    Close(f);
    if IOResult<>0 then ;
  end;

{ the planet at a place (of the given data) }
function PlanetAt (d:tdptr; x,y:int) : int;
  var i : int;
  begin
    PlanetAt:=0;
    with d^ do
      for i:=1 to NUM_PLANETS do
        if (xyplan[i,1]=x) and (xyplan[i,2]=y) and (x<>-1) then begin PlanetAt:=i; Exit end;
  end;

{ a planet within 3 ly (its gravity well) }
function WellPlanet (d:tdptr; x,y:int) : int;
  var i : int;
  begin
    WellPlanet:=0;
    with d^ do
      for i:=1 to NUM_PLANETS do
        if (xyplan[i,1]<>-1) and (Abs(xyplan[i,1]-x)<=3) and (Abs(xyplan[i,2]-y)<=3) and
           (Sqr(1.0*(xyplan[i,1]-x))+Sqr(1.0*(xyplan[i,2]-y))<=9.0) then
        begin WellPlanet:=i; Exit end;
  end;

function MyRaceRow : int;
  begin
    if TrueHullByRace then MyRaceRow:=Race[player] else MyRaceRow:=player;
  end;

{ --------------------------------------------------------------------- }
{ turn data: copy, free, hash, file                                      }

function CopyTD (src:tdptr) : tdptr;
  var d : tdptr;
      i : int;
  begin
    CopyTD:=nil;
    if src=nil then Exit;
    New(d);
    d^:=src^;
    with d^ do
    begin
      for i:=1 to NUM_PLANETS do
      begin
        if planet[i]<>nil then begin New(planet[i]); planet[i]^:=src^.planet[i]^ end;
        if base[i]<>nil then begin New(base[i]); base[i]^:=src^.base[i]^ end;
      end;
      for i:=1 to NUM_SHIPS do
        if ship[i]<>nil then begin New(ship[i]); ship[i]^:=src^.ship[i]^ end;
      for i:=1 to NUM_MINES do
        if mines[i]<>nil then begin New(mines[i]); mines[i]^:=src^.mines[i]^ end;
      for i:=1 to 50 do
        if ion[i]<>nil then begin New(ion[i]); ion[i]^:=src^.ion[i]^ end;
      for i:=0 to 199 do
        if worm[i]<>nil then begin New(worm[i]); worm[i]^:=src^.worm[i]^ end;
      for i:=1 to 100 do
        if ufo[i]<>nil then begin New(ufo[i]); ufo[i]^:=src^.ufo[i]^ end;
      if (mark<>nil) and (nmark>0) then
      begin
        GetMem(mark,nmark*SizeOf(MapMark));
        Move(src^.mark^,mark^,nmark*SizeOf(MapMark));
      end
      else begin mark:=nil; nmark:=0 end;
      if (mtext<>nil) and (mtsize>0) then
      begin
        GetMem(mtext,mtsize);
        Move(src^.mtext^,mtext^,mtsize);
      end
      else begin mtext:=nil; mtsize:=0 end;
      if shipexp<>nil then begin New(shipexp); shipexp^:=src^.shipexp^ end;
      if planetexp<>nil then begin New(planetexp); planetexp^:=src^.planetexp^ end;
      if buildQ<>nil then begin New(buildQ); buildQ^:=src^.buildQ^ end;
      if (repair<>nil) and (repnum>0) then       {4.1.71}
      begin
        GetMem(repair,long(repnum)*SizeOf(RepairRec));
        Move(src^.repair^,repair^,long(repnum)*SizeOf(RepairRec));
      end
      else begin repair:=nil; repnum:=0 end;
    end;
    CopyTD:=d;
  end;

procedure FreeTD (var p:tdptr);
  var i : int;
  begin
    if p=nil then Exit;
    with p^ do
    begin
      for i:=1 to NUM_PLANETS do
      begin
        if planet[i]<>nil then Dispose(planet[i]);
        if base[i]<>nil then Dispose(base[i]);
      end;
      for i:=1 to NUM_SHIPS do if ship[i]<>nil then Dispose(ship[i]);
      for i:=1 to NUM_MINES do if mines[i]<>nil then Dispose(mines[i]);
      for i:=1 to 50 do if ion[i]<>nil then Dispose(ion[i]);
      for i:=0 to 199 do if worm[i]<>nil then Dispose(worm[i]);
      for i:=1 to 100 do if ufo[i]<>nil then Dispose(ufo[i]);
      if mark<>nil then FreeMem(mark,nmark*SizeOf(MapMark));
      if mtext<>nil then FreeMem(mtext,mtsize);
      if shipexp<>nil then Dispose(shipexp);
      if planetexp<>nil then Dispose(planetexp);
      if buildQ<>nil then Dispose(buildQ);
      if repair<>nil then FreeMem(repair,long(repnum)*SizeOf(RepairRec));   {4.1.71}
    end;
    Dispose(p);
    p:=nil;
  end;

procedure FreeRisk (var r:PRisk);
  begin
    if r<>nil then Dispose(r);
    r:=nil;
  end;

{ the own objects, to see whether the real turn was changed }
function HashTD (p:tdptr) : longint;
  var h : longint;
      i : int;
  procedure Add (const buf; n:int);
    var b : array [0..999] of byte absolute buf;
        k : int;
    begin
      for k:=0 to n-1 do h:=(h shl 5) xor (h shr 27) xor b[k];
    end;
  begin
    h:=0;
    with p^ do
    begin
      for i:=1 to NUM_SHIPS do
        if (ship[i]<>nil) and (ship[i]^.owner=player) then begin Add(i,2); Add(ship[i]^,SizeOf(SRec)) end;
      for i:=1 to NUM_PLANETS do
      begin
        if (planet[i]<>nil) and (planet[i]^.owner=player) then begin Add(i,2); Add(planet[i]^,SizeOf(PRec)) end;
        if (base[i]<>nil) and (base[i]^.owner=player) then begin Add(i,2); Add(base[i]^,SizeOf(BRec)) end;
      end;
    end;
    HashTD:=h;
  end;

procedure WrPtrs (var f:file; var arr; lo,hi:int; size:word);
  var a : PPtrArr;
      i,n : int;
  begin
    a:=@arr;
    n:=0;
    for i:=lo to hi do if a^[i-lo]<>nil then inc(n);
    BlockWrite(f,n,SizeOf(n));
    for i:=lo to hi do
      if a^[i-lo]<>nil then
      begin
        BlockWrite(f,i,SizeOf(i));
        BlockWrite(f,a^[i-lo]^,size);
      end;
  end;

function RdPtrs (var f:file; var arr; lo,hi:int; size:word) : boolean;
  var a : PPtrArr;
      i,n,k : int;
  begin
    RdPtrs:=No;
    a:=@arr;
    for i:=lo to hi do a^[i-lo]:=nil;
    BlockRead(f,n,SizeOf(n));
    if (IOResult<>0) or (n<0) or (n>hi-lo+1) then Exit;
    for k:=1 to n do
    begin
      BlockRead(f,i,SizeOf(i));
      if (IOResult<>0) or (i<lo) or (i>hi) then Exit;
      GetMem(a^[i-lo],size);
      BlockRead(f,a^[i-lo]^,size);
      if IOResult<>0 then Exit;
    end;
    RdPtrs:=Yes;
  end;

procedure WrTD (var f:file; p:tdptr);
  begin
    with p^ do
    begin
      BlockWrite(f,eplan,SizeOf(eplan));
      BlockWrite(f,newplan,SizeOf(newplan));
      BlockWrite(f,xyplan,SizeOf(xyplan));
      WrPtrs(f,planet,1,NUM_PLANETS,SizeOf(PRec));
      WrPtrs(f,base,1,NUM_PLANETS,SizeOf(BRec));
      WrPtrs(f,ship,1,NUM_SHIPS,SizeOf(SRec));
      WrPtrs(f,mines,1,NUM_MINES,SizeOf(MRec));
      WrPtrs(f,ion,1,50,SizeOf(IRec));
      WrPtrs(f,worm,0,199,SizeOf(WRec));
      WrPtrs(f,ufo,1,100,SizeOf(URec));
    end;
  end;

{ 4.1.74: bases of a version 1 file (20 hull places); 4.1.75: version 2 (48 places) too }
const SimBPl : int = 0;              {4.1.75: hull places of the base records in the file, 0 = SizeOf(BRec) (was SimOldB)}
function RdBasesOld (var f:file; var arr) : boolean;
  var a : PPtrArr;
      i,n,k : int;
      ob : array [1..SizeOf(BRec)] of byte;   {4.1.75: was OldBRec}
  begin
    RdBasesOld:=No;
    a:=@arr;
    for i:=1 to NUM_PLANETS do a^[i-1]:=nil;
    BlockRead(f,n,SizeOf(n));
    if (IOResult<>0) or (n<0) or (n>NUM_PLANETS) then Exit;
    for k:=1 to n do
    begin
      BlockRead(f,i,SizeOf(i));
      if (IOResult<>0) or (i<1) or (i>NUM_PLANETS) then Exit;
      BlockRead(f,ob,OldBRecSize+(SimBPl-20)*2);   {4.1.75}
      if IOResult<>0 then Exit;
      GetMem(a^[i-1],SizeOf(BRec));
      BaseFromN(ob,SimBPl,bptr(a^[i-1])^);         {4.1.75: was BaseFromOld}
    end;
    RdBasesOld:=Yes;
  end;

{ the rest (messages, marks, ...) is taken from the real turn }
function RdTD (var f:file) : tdptr;
  var p : tdptr;
      ok : boolean;
  begin
    RdTD:=nil;
    New(p);
    FillChar(p^,SizeOf(TurnData),0);
    with p^ do
    begin
      BlockRead(f,eplan,SizeOf(eplan));
      BlockRead(f,newplan,SizeOf(newplan));
      BlockRead(f,xyplan,SizeOf(xyplan));
      ok:=(IOResult=0) and
          RdPtrs(f,planet,1,NUM_PLANETS,SizeOf(PRec)) and
          (((SimBPl>0) and RdBasesOld(f,base)) or ((SimBPl=0) and RdPtrs(f,base,1,NUM_PLANETS,SizeOf(BRec)))) and   {4.1.74}
          RdPtrs(f,ship,1,NUM_SHIPS,SizeOf(SRec)) and
          RdPtrs(f,mines,1,NUM_MINES,SizeOf(MRec)) and
          RdPtrs(f,ion,1,50,SizeOf(IRec)) and
          RdPtrs(f,worm,0,199,SizeOf(WRec)) and
          RdPtrs(f,ufo,1,100,SizeOf(URec));
    end;
    if not ok then begin FreeTD(p); Exit end;
    RdTD:=p;
  end;

{ messages, marks and the like of the real turn into simulated data }
procedure TakeRealExtras (p:tdptr);
  var r : tdptr;
  begin
    r:=RealData;
    if r=nil then r:=TEnd^.data;
    if (p=nil) or (r=nil) then Exit;
    with p^ do
    begin
      ipos:=r^.ipos; opos:=r^.opos; vpos:=r^.vpos;
      inum:=r^.inum; onum:=r^.onum; vnum:=r^.vnum;
      mopos:=r^.mopos;
      if mark<>nil then FreeMem(mark,nmark*SizeOf(MapMark));
      mark:=nil; nmark:=0;
      if (r^.mark<>nil) and (r^.nmark>0) then
      begin
        nmark:=r^.nmark;
        GetMem(mark,nmark*SizeOf(MapMark));
        Move(r^.mark^,mark^,nmark*SizeOf(MapMark));
      end;
      if mtext<>nil then FreeMem(mtext,mtsize);
      mtext:=nil; mtsize:=0;
      if (r^.mtext<>nil) and (r^.mtsize>0) then
      begin
        mtsize:=r^.mtsize;
        GetMem(mtext,mtsize);
        Move(r^.mtext^,mtext^,mtsize);
      end;
      if (shipexp=nil) and (r^.shipexp<>nil) then begin New(shipexp); shipexp^:=r^.shipexp^ end;
      if (planetexp=nil) and (r^.planetexp<>nil) then begin New(planetexp); planetexp^:=r^.planetexp^ end;
    end;
  end;

procedure SaveDB (tno:int; n,dirty:int; var arr: array of TSimT);
  var f : file;
      k : int;
      b : byte;
      s8: string[8];
  begin
    if IOResult<>0 then ;
    Assign(f,SimFileName(tno));
    Rewrite(f,1);
    if IOResult<>0 then Exit;
    s8:=SimTag;
    BlockWrite(f,s8[1],8);
    k:=SimVer; BlockWrite(f,k,SizeOf(k));
    k:=player; BlockWrite(f,k,SizeOf(k));
    BlockWrite(f,tno,SizeOf(tno));
    BlockWrite(f,n,SizeOf(n));
    BlockWrite(f,dirty,SizeOf(dirty));
    for k:=1 to n do
    begin
      WrTD(f,arr[k-1].S);
      WrTD(f,arr[k-1].E);
      b:=IIF(arr[k-1].R<>nil,1,0);
      BlockWrite(f,b,1);
      if b=1 then BlockWrite(f,arr[k-1].R^,SizeOf(SimRiskArr));
    end;
    Close(f);
    if IOResult<>0 then ;
  end;

{ maxn: how many turns to keep (the others are read over) }
function LoadDB (tno:int; var arr: array of TSimT; maxn:int; var n,dirty:int) : boolean;
  var f : file;
      k,v,pl,tt,nn : int;
      b : byte;
      s8: array [1..8] of char;
      S,E : tdptr;
      R : PRisk;
  begin
    LoadDB:=No;
    n:=0; dirty:=1;
    if IOResult<>0 then ;
    Assign(f,SimFileName(tno));
    FileMode:=0 or $40;
    Reset(f,1);
    FileMode:=2 or $40;
    if IOResult<>0 then Exit;
    BlockRead(f,s8,8);
    BlockRead(f,v,SizeOf(v));
    BlockRead(f,pl,SizeOf(pl));
    BlockRead(f,tt,SizeOf(tt));
    BlockRead(f,nn,SizeOf(nn));
    BlockRead(f,dirty,SizeOf(dirty));
    if (IOResult<>0) or (s8<>'VPA64SIM') or ((v<>SimVer) and (v<>1) and (v<>2)) or (pl<>player) or (tt<>tno) or
       (nn<0) or (nn>SimMax) then
    begin Close(f); if IOResult<>0 then ; Exit end;
    if v=1 then SimBPl:=20 else if v=2 then SimBPl:=48 else SimBPl:=0;   {4.1.74: bases with 20 hull places; 4.1.75: 48 (4.1.74)}
    for k:=1 to nn do
    begin
      S:=RdTD(f);
      E:=nil; R:=nil;
      if S<>nil then E:=RdTD(f);
      BlockRead(f,b,1);
      if (IOResult=0) and (b=1) then
      begin
        New(R);
        BlockRead(f,R^,SizeOf(SimRiskArr));
      end;
      if (S=nil) or (E=nil) or (IOResult<>0) then
      begin
        FreeTD(S); FreeTD(E); FreeRisk(R);
        Break;
      end;
      if k<=maxn then
      begin
        TakeRealExtras(S); TakeRealExtras(E);
        arr[k-1].S:=S; arr[k-1].E:=E; arr[k-1].R:=R;
        n:=k;
      end
      else begin FreeTD(S); FreeTD(E); FreeRisk(R) end;
    end;
    Close(f);
    SimBPl:=0;                         {4.1.74; 4.1.75}
    if IOResult<>0 then ;
    if dirty<1 then dirty:=1;
    LoadDB:=Yes;
  end;

{ --------------------------------------------------------------------- }
{ global state: VPA looks at TEnd^.data, today and turn                  }

type  TGlob = record
                data    : tdptr;
                tendturn,today_,turn_ : int;
                tturn,tprev : tptr;
                lplan_  : pptr;
                lbase_  : bptr;
                lship_  : sptr;
                ltype_,lock_ : int;
              end;

procedure SaveGlob (var g:TGlob);
  begin
    g.data:=TEnd^.data; g.tendturn:=TEnd^.turn; g.today_:=today; g.turn_:=turn;
    g.tturn:=TTurn; g.tprev:=TPrev;
    g.lplan_:=lplan; g.lbase_:=lbase; g.lship_:=lship; g.ltype_:=ltype; g.lock_:=lock;
  end;

procedure RestGlob (const g:TGlob);
  begin
    TEnd^.data:=g.data; TEnd^.turn:=g.tendturn; today:=g.today_; turn:=g.turn_;
    TTurn:=g.tturn; TPrev:=g.tprev;
    lplan:=g.lplan_; lbase:=g.lbase_; lship:=g.lship_; ltype:=g.ltype_; lock:=g.lock_;
    GSOP[1]:=-1;
  end;

{ make p the data of turn tno for VPA's routines }
procedure UseData (p:tdptr; tno:int);
  begin
    TEnd^.data:=p; TEnd^.turn:=tno; today:=tno; turn:=tno;
    TTurn:=TEnd; TPrev:=nil;
    GSOP[1]:=-1;
  end;

{ --------------------------------------------------------------------- }
{ the host: one turn                                                     }

function RandFC : fcstr;
  var f : fcstr;
      i : int;
  begin
    for i:=1 to 3 do f[i]:=chr(ord('a')+Random(26));
    RandFC:=f;
  end;

procedure MoveBy (var x,y:int; heading,warp:int);
  var d : long;
  begin
    if (warp<=0) or (heading<0) or (heading>360) then Exit;
    d:=long(warp)*warp;
    x:=x+Round(Sin(heading*Pi/180.0)*d);
    y:=y+Round(Cos(heading*Pi/180.0)*d);
  end;

{ 4.1.78: planets.nu client HasPlanetImmunity: planets with ATT/NUK do not fire on hull 69,
  on squadrons and - setting scoutsplanetimmunity - on scouts and gunboats }
function NuPlanetImmune (hull:int) : boolean;
  begin
    NuPlanetImmune:=No;
    if (not ADDON.NU) or (hull<1) or (hull>NuMaxHull) then Exit;
    case NuHullOf(hull) of
      69,1065,1071,2065,2071      : NuPlanetImmune:=Yes;
      1,27,57,65,71,73,91,98,2085 : NuPlanetImmune:=NuSetOn('scoutsplanetimmunity');
    end;
  end;

{ % of fights an own ship loses: against foreign ships at its place and a
  foreign planet with defence or base there }
procedure RateFights (w:tdptr; r:PRisk);
  var i,j,p,loss : int;
      keep : double;
      sh,e : sptr;
      armed : boolean;
  begin
    for i:=1 to NUM_SHIPS do r^[i]:=NoRisk;
    with w^ do
    for i:=1 to NUM_SHIPS do
    begin
      sh:=ship[i];
      if (sh=nil) or (sh^.owner<>player) or (sh^.hull<1) then Continue;
      keep:=1.0;
      armed:=(sh^.weapons>0) or (sh^.bays>0) or (sh^.launchers>0);
      for j:=1 to NUM_SHIPS do
      begin
        e:=ship[j];
        if (j=i) or (e=nil) or (e^.owner=player) or (e^.owner<1) or (e^.owner>NUM_RACES) then Continue;
        if (e^.x<>sh^.x) or (e^.y<>sh^.y) or (e^.hull<1) or (e^.when<turn) then Continue;
        if IsAllied(2,player,e^.owner) then Continue;
        if not ((e^.weapons<>0) or (e^.bays<>0) or (e^.launchers<>0) or armed) then Continue;
        loss:=SimLossPct(sh,e,nil,nil,24);
        keep:=keep*(1.0-loss/100.0);
      end;
      p:=PlanetAt(w,sh^.x,sh^.y);
      if (p>0) and (planet[p]<>nil) and (planet[p]^.owner>0) and (planet[p]^.owner<>player) and
         (planet[p]^.owner<=NUM_RACES) and not IsAllied(2,player,planet[p]^.owner) then
        if ((planet[p]^.defense>0) or (base[p]<>nil) or
            ((planet[p]^.defense<0) and (planet[p]^.colonists>0))) and
           ((sh^.mission=4) or (sh^.enemy=planet[p]^.owner) or
            (((planet[p]^.fcode='ATT') or (planet[p]^.fcode='NUK')) and not NuPlanetImmune(sh^.hull))) then   {4.1.78}
        begin       { the planet fights: kill mission, primary enemy or its code }
          loss:=SimLossPct(sh,nil,planet[p],base[p],24);
          keep:=keep*(1.0-loss/100.0);
        end;
      if keep<0.995 then r^[i]:=Round((1.0-keep)*100);
    end;
  end;

{ the own ships lay mines (before they move) }
procedure LayMines (src,w:tdptr);
  var i,j,best,free,anz,tweb : int;
      s : sptr;
      m : mptr;
      d,bd : double;
      units : long;
  begin
    for i:=1 to NUM_SHIPS do
    begin
      s:=src^.ship[i];
      if (s=nil) or (s^.owner<>player) or (w^.ship[i]=nil) then Continue;
      if (s^.launchers<=0) or (s^.fuel<=0) or (s^.TFnum<=0) or (s^.Tl<1) or (s^.Tl>11) then Continue;
      tweb:=-1;
      if s^.mission=3 then tweb:=0
      else if (Race[player]=7) and (s^.mission in [9,ExtMissionsStartAt+11]) then tweb:=1;
      if tweb<0 then Continue;
      anz:=s^.TFnum;
      if s^.fcode='mdq' then anz:=s^.TFnum div 4;
      if s^.fcode='mdh' then anz:=s^.TFnum div 2;
      if (s^.fcode[1]='m') and (s^.fcode[2]='d') and (s^.fcode[3] in ['1'..'9']) then
        anz:=Min((ord(s^.fcode[3])-ord('0'))*10,s^.TFnum);
      if s^.fcode='md0' then anz:=Min(100,s^.TFnum);
      if anz<=0 then Continue;
      units:=Round(long(anz)*s^.Tl*s^.Tl*UnitsPerTorpRate[player]/100.0);
      best:=0; free:=0; bd:=1e9;
      for j:=1 to NUM_MINES do
      begin
        m:=w^.mines[j];
        if m=nil then begin if free=0 then free:=j; Continue end;
        if (m^.owner<>player) or ((m^.web and 1)<>tweb) then Continue;
        d:=Sqrt(Sqr(1.0*(m^.x-s^.x))+Sqr(1.0*(m^.y-s^.y)));
        if (d<=Sqrt(1.0*m^.units)) and (d<bd) then begin best:=j; bd:=d end;
      end;
      if best=0 then
      begin
        if free=0 then Continue;
        New(w^.mines[free]);
        best:=free;
        with w^.mines[best]^ do
        begin
          when:=turn; x:=s^.x; y:=s^.y; owner:=player; units:=0; web:=tweb;
        end;
      end;
      inc(w^.mines[best]^.units,units);
      w^.mines[best]^.when:=turn;
      dec(w^.ship[i]^.TFnum,anz);
      if w^.ship[i]^.TFnum<0 then w^.ship[i]^.TFnum:=0;
    end;
  end;

{ refuel, load torpedoes, repair base, force a surrender (Maximize Defense
  and Unload Freighters are in RunHost) }
procedure BaseOrders (w:tdptr);
  var p,i,x,y : int;
      b : bptr;
      pl : pptr;
      s : sptr;
      amt : long;
  begin
    for p:=1 to NUM_PLANETS do
    begin
      b:=w^.base[p]; pl:=w^.planet[p];
      if (b=nil) or (pl=nil) or (b^.owner<>player) or (pl^.owner<>player) then Continue;
      if not (b^.order in [1,3,5,6]) then Continue;
      x:=w^.xyplan[p,1]; y:=w^.xyplan[p,2];
      if b^.order=5 then begin b^.damage:=0; Continue end;
      for i:=1 to NUM_SHIPS do
      begin
        s:=w^.ship[i];
        if (s=nil) or (s^.x<>x) or (s^.y<>y) or (s^.hull<1) or (s^.hull>NUM_HULLS) then Continue;
        case b^.order of
          1 : if (s^.owner=player) and (s^.fuel>=0) then
              begin
                amt:=MinL(Hulls[s^.hull].fuel-s^.fuel,pl^.N);
                if amt>0 then begin inc(s^.fuel,amt); dec(pl^.N,amt); SetShipMass(s^) end;
              end;
          3 : if (s^.owner=player) and (s^.launchers>0) and (s^.Tl in [1..11]) and (s^.TFnum>=0) then
              begin
                amt:=MinL(b^.TT[s^.Tl],long(Hulls[s^.hull].cargo)-s^.T-s^.D-s^.M-s^.Sup-s^.colonists-s^.TFnum);
                if amt>0 then begin inc(s^.TFnum,amt); dec(b^.TT[s^.Tl],amt); SetShipMass(s^) end;
              end;
          6 : if (s^.owner>0) and (s^.owner<>player) and not IsAllied(2,player,s^.owner) and
                 ((s^.fuel=0) or SameFC(s^.fcode,pl^.fcode)) then
              begin
                s^.owner:=player;
                Log('Ship '+NStr0(i)+' surrenders at '+PlName(p));
              end;
        end;
      end;
    end;
  end;

{ a ship from the build order of a base }
procedure BuildShips (w:tdptr; tno:int);
  var p,h,id,k : int;
      b : bptr;
      s : sptr;
      ok : boolean;
  begin
    for p:=1 to NUM_PLANETS do
    begin
      b:=w^.base[p];
      if (b=nil) or (b^.owner<>player) or (b^.cHl<1) or (b^.cHl>MAX_RH) then Continue;   {4.1.74: was 20}
      if (w^.planet[p]=nil) or (w^.planet[p]^.owner<>player) then Continue;
      h:=RaceHull[MyRaceRow,b^.cHl];
      if (h<1) or (h>NUM_HULLS) then Continue;
      ok:=(b^.HH[b^.cHl]>=1) and (b^.cEl>=1) and (b^.cEl<=9) and (b^.EE[b^.cEl]>=Hulls[h].engines);
      if ok and (b^.cWn>0) then ok:=(b^.cWl>=1) and (b^.cWl<=10) and (b^.WW[b^.cWl]>=b^.cWn);
      if ok and (b^.cTn>0) then ok:=(b^.cTl>=1) and (b^.cTl<=11) and (b^.LL[b^.cTl]>=b^.cTn);
      if not ok then Continue;
      id:=0;
      for k:=1 to NUM_SHIPS do if w^.ship[k]=nil then begin id:=k; Break end;
      if id=0 then Continue;
      dec(b^.HH[b^.cHl]);
      dec(b^.EE[b^.cEl],Hulls[h].engines);
      if b^.cWn>0 then dec(b^.WW[b^.cWl],b^.cWn);
      if b^.cTn>0 then dec(b^.LL[b^.cTl],b^.cTn);
      New(s);
      FillChar(s^,SizeOf(SRec),0);
      with s^ do
      begin
        when:=tno; owner:=player; fcode:=RandFC; warp:=0; wx:=0; wy:=0;
        x:=w^.xyplan[p,1]; y:=w^.xyplan[p,2];
        El:=b^.cEl; hull:=h;
        Wl:=IIF(b^.cWn>0,b^.cWl,0); weapons:=b^.cWn;
        bays:=Hulls[h].bays;
        Tl:=IIF(b^.cTn>0,b^.cTl,0); launchers:=b^.cTn;
        TFnum:=0; mission:=0; enemy:=0; tow_ship:=0; damage:=0;
        crew:=Hulls[h].crew; colonists:=0;
        FillChar(name,20,' ');
        Move(Hulls[h].name[1],name[1],18);
        fuel:=0; T:=0; D:=0; M:=0; Sup:=0;
        intr_ship:=0; credits:=0;
        FillChar(px1,4*SizeOf(int),$FF);
        ship_id:=id;
      end;
      SetShipMass(s^);
      w^.ship[id]:=s;
      b^.cHl:=0; b^.cEl:=0; b^.cWl:=0; b^.cWn:=0; b^.cTl:=0; b^.cTn:=0; b^.cBn:=0;
      Log('New ship '+NStr0(id)+' at '+PlName(p));
    end;
  end;

{ the start of turn tno+1 from the data of turn tno (src stays as it is) }
{ 4.1.62: a foreign ship (current data) in the field of an own interdictor,
  lighter than its strength, whose move (heading, warp) leads away: held }
function ForeignHeld (i:int) : boolean;
  var s,o : sptr;
      k,tx,ty : int;
      r,st : longint;
      sure : boolean;
      d0 : long;
  begin
    ForeignHeld:=No;
    s:=TTurn^.data^.ship[i];
    if (s=nil) or (s^.hull<1) or (s^.hull>NUM_HULLS) or (s^.warp<=0) then Exit;
    for k:=1 to NUM_SHIPS do
      if (k<>i) and InterdictField(k,r,st,sure) and sure then
      begin
        o:=TTurn^.data^.ship[k];
        d0:=Distance(s^.x,s^.y,o^.x,o^.y);
        if (d0>r) or (Hulls[s^.hull].mass>=st) then Continue;
        tx:=s^.x; ty:=s^.y;
        MoveBy(tx,ty,s^.enemy,s^.warp);
        if Distance(tx,ty,o^.x,o^.y)>d0 then begin ForeignHeld:=Yes; Exit end;
      end;
  end;

{ 4.1.79: the move of foreign ship i (seen in this turn) of the data w from x,y; dx,dy = the
  part of a known waypoint }
procedure ForeignMoveD (w:tdptr; i:int; var x,y,dx,dy:int);
  var s : sptr;
      p : int;
  begin
    s:=w^.ship[i];
    dx:=0; dy:=0;
    if s^.mission=-1 then
    begin
      if not ForeignHeld(i) then MoveBy(x,y,s^.enemy,s^.warp);    {4.1.62: held by an own field}
      p:=WellPlanet(w,x,y);           { the gravity well pulls it to the planet }
      if (p>0) and (s^.warp>1) then begin x:=w^.xyplan[p,1]; y:=w^.xyplan[p,2] end;
    end
    else if (s^.warp>0) and ((s^.wx<>0) or (s^.wy<>0)) then
    begin
      dx:=s^.wx; dy:=s^.wy;
      if Sqrt(Sqr(1.0*dx)+Sqr(1.0*dy))>long(s^.warp)*s^.warp then
      begin
        dx:=Round(dx*long(s^.warp)*s^.warp/Sqrt(Sqr(1.0*s^.wx)+Sqr(1.0*s^.wy)));
        dy:=Round(dy*long(s^.warp)*s^.warp/Sqrt(Sqr(1.0*s^.wx)+Sqr(1.0*s^.wy)));
      end;
      inc(x,dx); inc(y,dy);
    end;
  end;

procedure ForeignMove (w:tdptr; i:int; var x,y:int);
  var dx,dy : int;
  begin
    ForeignMoveD(w,i,x,y,dx,dy);
  end;

{ 4.1.82: the tows of a simulated turn that failed or stopped early: shown on the screen of the
  towing ship (SimTowNote; before: all tows on the map).  An assumed tow is told on the screen of
  the towed ship (VPA2.SayMoving).  Only in memory }
const MaxNote = 500;
type  TNote = string[32];                    { small font: at most 144 pixels }
var   TowNote  : array [1..MaxNote] of record t,id:int; c:byte; s:TNote end;
      TowNoteN : int;

procedure NoteTow (tno,id:int; c:byte; const s:TNote; const long_:string);     { s='' : only the log }
  begin
    Log('Ship '+NStr0(id)+long_);
    if (s='') or (TowNoteN>=MaxNote) then Exit;
    inc(TowNoteN);
    TowNote[TowNoteN].t:=tno; TowNote[TowNoteN].id:=id;
    TowNote[TowNoteN].c:=c;   TowNote[TowNoteN].s:=s;
  end;

procedure ClearNotes (tno:int);
  var i,n : int;
  begin
    n:=0;
    for i:=1 to TowNoteN do
      if TowNote[i].t<>tno then begin inc(n); TowNote[n]:=TowNote[i] end;
    TowNoteN:=n;
  end;

function SimTowNote (id:int; var c:byte) : string;
  var i : int;
  begin
    SimTowNote:=''; c:=LightRed;
    if not SimActive or (turn<>today) then Exit;
    for i:=1 to TowNoteN do                   { the last one: the end of the order after an early stop }
      if (TowNote[i].t=today) and (TowNote[i].id=id) then
      begin SimTowNote:=TowNote[i].s; c:=TowNote[i].c end;
  end;

{ 4.1.81: missions that follow a ship: Intercept, planets.nu Cloak and Intercept of the Bird Men }
function IntMission (m:int) : boolean;
  begin
    IntMission:=(m=8) or (ADDON.NU and (m=21) and ((Race[player]=3) or NuAdvOn(63)));
  end;

function HostStep (src:tdptr; tno:int; risk:PRisk) : tdptr;
  var g     : TGlob;
      tRes  : array [1..NUM_SHIPS] of byte;          {4.1.81: how the tows went (Building.tr...)}
      tStop : array [1..NUM_SHIPS] of byte;
      tBy   : array [1..NUM_SHIPS] of int;           {        the towed ship: its (own) tower}
      tEnd  : array [1..NUM_SHIPS] of record x,y,warp,wx,wy:int end;
      towoff : array [1..NUM_SHIPS] of boolean;      {4.1.62: tow stopped by an interdiction field}
      w     : tdptr;
      buf,pre : ^shipTable;
      endp  : ^TBoolS;
      endpl : array [1..NUM_SHIPS] of int;
      startpl : array [1..NUM_SHIPS] of int;
      inP   : ^TBoolP;
      i,j,p,q : int;
      orig  : PRec;
      origB : BRec;
      hadB  : boolean;
      s,e   : sptr;
      idr   : TIonDrag;
      ic1,ic2 : int;    {4.1.71}
      tx,ty : int;
  function OwnInt (n:int) : boolean;                 {4.1.78: own ship that intercepts a known ship}
    var t : int;
    begin
      OwnInt:=No;
      if (n<1) or (n>NUM_SHIPS) then Exit;
      if pre^[n]=nil then Exit;
      if (pre^[n]^.owner<>player) or not IntMission(pre^[n]^.mission) then Exit;   {4.1.81}
      t:=pre^[n]^.intr_ship;
      if (t>=1) and (t<=NUM_SHIPS) then OwnInt:=(pre^[t]<>nil);
    end;
  procedure Fill;
    var k : int;
    begin
      for k:=1 to NUM_SHIPS do
        if buf^[k]<>nil then buf^[k]^:=pre^[k]^;
    end;
  procedure TakeTows (p:int);     {4.1.81: the tows of the last RunHost: all, or of the ships that start at planet p}
    var k,t : int;
    begin
      for k:=1 to NUM_SHIPS do
        if pre^[k]<>nil then
          if (pre^[k]^.owner=player) and (TowTgt[k]<>0) and ((p=0) or (startpl[k]=p)) then
          begin
            t:=TowTgt[k];
            if tBy[t]=k then tBy[t]:=0;
          end;
      for k:=1 to NUM_SHIPS do
        if pre^[k]<>nil then
          if (pre^[k]^.owner=player) and (TowTgt[k]<>0) and ((p=0) or (startpl[k]=p)) then
          begin
            tRes[k]:=TowRes[k]; tStop[k]:=TowStop[k];
            t:=TowTgt[k];
            if (tRes[k] in [trHold..trFree]) and (buf^[t]<>nil) then
            begin
              tBy[t]:=k;
              tEnd[t].x:=buf^[t]^.x; tEnd[t].y:=buf^[t]^.y; tEnd[t].warp:=buf^[t]^.warp;
              tEnd[t].wx:=buf^[t]^.wx; tEnd[t].wy:=buf^[t]^.wy;
            end;
          end;
    end;
  procedure SayTow (i,j:int);     {4.1.81; 4.1.82: a short text for the ship screen}
    var b : string[12];
        t : string[24];
    procedure Fail (const s:TNote; const l:string);
      begin NoteTow(tno+1,i,LightRed,s,l) end;
    begin
      b:=NStr0(j); t:=': tow of '+b;
      case tRes[i] of
        trAssume : NoteTow(tno+1,i,0,'',' tows '+b+' (foreign, data unknown: assumed to hold)');
        trFree   : Fail('no fuel left: '+b+' broke free',': no fuel left, '+b+' breaks free and flies on');
        trWarp   : Fail('tow of '+b+' broke: its warp '+NStr0(pre^[j]^.warp),
                        t+' breaks: its warp '+NStr0(pre^[j]^.warp)+', far waypoint');
        trStrong : Fail('tow of '+b+' broke: too strong',t+' breaks: it is not weaker');
        trEngine : Fail('tow failed: one engine',': one engine, cannot tow');
        trFuel   : Fail('tow failed: no fuel',': no fuel, cannot tow');
        trLost   : Fail('tow of '+b+' lost: other tower',t+' lost: another ship tows it');
        trSelf   : Fail('tow failed: is towed itself',': is towed itself, does not tow '+b);
        trHere   : Fail('tow failed: '+b+' not here',': ship '+b+' not here, no tow');
        trHull   : Fail(b+' cannot be towed',': ship '+b+' cannot be towed');
        trHyp    : Fail('tow failed: hyperjump',': hyperjump, does not tow '+b);
        trCloak  : Fail('tow failed: '+b+' cloaks',': ship '+b+' cloaks, no tow');
        trLoop   : Fail('tow failed: ring of tows',t+' fails: that ship tows in a ring');
      end;
      if tStop[i]=1 then NoteTow(tno+1,i,Yellow,'tow stopped: debris disk',': tow stops before the debris disk');
      if tStop[i]=2 then NoteTow(tno+1,i,Yellow,'tow stopped: star cluster',': tow stops before the star cluster');
    end;
  begin
    SaveGlob(g);
    w:=CopyTD(src);
    UseData(w,tno);
    SetSPlan;
    turn:=tno+1;
    ltype:=LockP; lock:=0; lship:=nil;
    New(buf); New(pre); New(endp); New(inP);
    FillChar(endp^,SizeOf(TBoolS),0);
    FillChar(inP^,SizeOf(TBoolP),0);
    FillChar(endpl,SizeOf(endpl),0);
    FillChar(startpl,SizeOf(startpl),0);
    FillChar(tRes,SizeOf(tRes),0); FillChar(tStop,SizeOf(tStop),0); FillChar(tBy,SizeOf(tBy),0);   {4.1.81}
    ClearNotes(tno+1);
    SimRun:=Yes;
    { the ships as the host gets them }
    for i:=1 to NUM_SHIPS do
      if src^.ship[i]=nil then begin buf^[i]:=nil; pre^[i]:=nil end
      else begin
        New(buf^[i]); New(pre^[i]);
        pre^[i]^:=src^.ship[i]^;
        with pre^[i]^ do
        begin
          if (owner=player) and (mission>=900) then
          begin       { planets.nu: megacredits unloaded (they are off the ship already) }
            p:=PlanetAt(w,x,y);
            if (p>0) and (w^.planet[p]<>nil) and (w^.planet[p]^.funds>=0) then
              inc(w^.planet[p]^.funds,tow_ship);
            Dec(mission,900);
            tow_ship:=0;
          end;
          if when=tno then when:=tno+1;
        end;
      end;
    { intercept: the waypoint to where the target will be }
    for i:=1 to NUM_SHIPS do
    begin
      s:=pre^[i];
      if (s=nil) or (s^.owner<>player) or not IntMission(s^.mission) then Continue;   {4.1.81: 21 too}
      j:=s^.intr_ship;
      if (j<1) or (j>NUM_SHIPS) or (src^.ship[j]=nil) then Continue;
      e:=src^.ship[j];
      tx:=e^.x; ty:=e^.y;
      if e^.owner=player then
      begin       { 4.1.79: RunHost sets the place after the move (Building.SimIntercept) }
        if (e^.warp>0) and ((e^.wx<>0) or (e^.wy<>0)) then begin tx:=e^.x+e^.wx; ty:=e^.y+e^.wy end;
      end
      else if e^.when=tno then ForeignMove(w,j,tx,ty);    {4.1.79: as the foreign ship itself is moved below}
      s^.wx:=tx-s^.x; s^.wy:=ty-s^.y;
    end;
    { 4.1.62: planets.nu interdiction fields - a held own ship stays where it
      is, a tow inside a field does not work (the towed ship stays too) }
    FillChar(towoff,SizeOf(towoff),0);
    for i:=1 to NUM_SHIPS do
    begin
      s:=pre^[i];
      if (s=nil) or (s^.owner<>player) then Continue;
      if HeldBy(i,j) then
      begin
        s^.wx:=0; s^.wy:=0;
        Log('Ship '+NStr0(i)+' held by the interdictor '+NStr0(j));
      end;
      if TowBlockedBy(i)>0 then
      begin
        towoff[i]:=Yes; s^.mission:=0;
        NoteTow(tno+1,i,LightRed,'tow failed: interdictor '+NStr0(TowBlockedBy(i)),     {4.1.82}
                ': tow blocked by the field of '+NStr0(TowBlockedBy(i)));
      end;
    end;
    { 4.1.79: own interceptors: RunHost moves them after the other ships, to the place where
      their own target is then.  Not certain, so the waypoint above stays: THost with an own
      interceptor as target, planets.nu when its settings are not known }
    for i:=1 to NUM_SHIPS do
    begin
      SimInt[i]:=0; SimAim[i]:=No;
      if OwnInt(i) then
      begin
        j:=pre^[i]^.intr_ship;
        if j=i then Continue;
        if HeldBy(i,p) then Continue;        {4.1.81: stays where it is, also if its target is towed}
        SimInt[i]:=j;
        SimWx[i]:=src^.ship[i]^.wx; SimWy[i]:=src^.ship[i]^.wy;     {4.1.81: for the tow}
        if (pre^[j]^.owner=player) and not HeldBy(i,p) then
          SimAim[i]:=not OwnInt(j) or (ADDON.NU and NuInfo) or (PHOST and not ADDON.NU);
      end;
    end;
    { mines are laid before the ships move }
    LayMines(src,w);
    for i:=1 to NUM_SHIPS do
      if (pre^[i]<>nil) and (w^.ship[i]<>nil) then pre^[i]^.TFnum:=w^.ship[i]^.TFnum;

    { run A: the ships alone }
    lplan:=nil; lbase:=nil;
    Fill;
    RunHost(0,@buf^);
    for i:=1 to NUM_SHIPS do
      if (buf^[i]<>nil) and (src^.ship[i]^.owner=player) and (w^.ship[i]<>nil) then
      begin
        w^.ship[i]^:=buf^[i]^;
        p:=PlanetAt(w,buf^[i]^.x,buf^[i]^.y);
        endpl[i]:=p;
        if p>0 then inP^[p]:=Yes;
        q:=PlanetAt(w,src^.ship[i]^.x,src^.ship[i]^.y);
        startpl[i]:=q;
        if q>0 then inP^[q]:=Yes;
      end;
    TakeTows(0);                              {4.1.81}
    for p:=1 to NUM_PLANETS do
      if (w^.planet[p]<>nil) and (w^.planet[p]^.owner=player) then inP^[p]:=Yes;

    { one run for every planet of interest }
    for p:=1 to NUM_PLANETS do
    begin
      if (not inP^[p]) or (w^.planet[p]=nil) then Continue;
      orig:=w^.planet[p]^;
      hadB:=w^.base[p]<>nil;
      if hadB then origB:=w^.base[p]^;
      with w^.planet[p]^ do
        if owner<>player then
        begin
          if N<0 then N:=0; if T<0 then T:=0; if D<0 then D:=0; if M<0 then M:=0;
          if supplies<0 then supplies:=0; if funds<0 then funds:=0;
          if colonists<0 then colonists:=0;
          if Nc<0 then Nc:=0; if Tc<0 then Tc:=0; if Dc<0 then Dc:=0; if Mc<0 then Mc:=0;
          if Nm<0 then Nm:=0; if Tm<0 then Tm:=0; if Dm<0 then Dm:=0; if Mm<0 then Mm:=0;
          if mines<0 then mines:=0; if factories<0 then factories:=0; if defense<0 then defense:=0;
        end;
      lplan:=w^.planet[p];
      lbase:=w^.base[p];
      Fill;
      RunHost(p,@buf^);
      { the ship as the run of its starting planet leaves it: what the planet
        gives or takes before the move (gather, dump, ...) is in it }
      for i:=1 to NUM_SHIPS do
        if (startpl[i]=p) and (buf^[i]<>nil) and (w^.ship[i]<>nil) then w^.ship[i]^:=buf^[i]^;
      TakeTows(p);                            {4.1.81}
      if (w^.planet[p]^.owner<>player) and (orig.owner<>player) and (orig.owner<>0) then
      begin
        w^.planet[p]^:=orig;
        if hadB then w^.base[p]^:=origB;
      end
      else with w^.planet[p]^ do
      begin
        when:=tno+1;
        w^.newplan[p]:=NP_See_It;
        if (build=1) and (w^.base[p]=nil) and (owner=player) then
        begin       { the base ordered last turn is there }
          New(w^.base[p]);
          FillChar(w^.base[p]^,SizeOf(BRec),0);
          with w^.base[p]^ do
          begin
            owner:=player; El:=1; Hl:=1; Wl:=1; Tl:=1;
          end;
          build:=0;
        end;
      end;
    end;

    if ADDON.NUNS then          {4.1.67: no supplies in this game - NU pays MC}
    begin
      for p:=1 to NUM_PLANETS do
        if (w^.planet[p]<>nil) and (w^.planet[p]^.owner=player) then
          with w^.planet[p]^ do
            if supplies>0 then begin inc(funds,supplies); supplies:=0 end;
      for i:=1 to NUM_SHIPS do
        if (w^.ship[i]<>nil) and (w^.ship[i]^.owner=player) then
          with w^.ship[i]^ do
            if Sup>0 then begin inc(credits,Sup); Sup:=0 end;
    end;

    { the own ships after the turn }
    for i:=1 to NUM_SHIPS do
    begin
      s:=w^.ship[i];
      if (s=nil) or (src^.ship[i]=nil) or (src^.ship[i]^.owner<>player) then Continue;
      p:=endpl[i];
      if (pre^[i]^.mission=6) and (p>0) and (w^.planet[p]<>nil) and (w^.planet[p]^.owner in [0,player]) then
      begin       { colonised / taken apart over the planet }
        Dispose(w^.ship[i]); w^.ship[i]:=nil;
        Log('Ship '+NStr0(i)+' colonises '+PlName(p));
        Continue;
      end;
      q:=startpl[i];
      if (q>0) and (src^.base[q]<>nil) and (src^.base[q]^.owner=player) and
         (src^.base[q]^.fOp=2) and (src^.base[q]^.fShip=i) then
      begin       { recycled }
        Dispose(w^.ship[i]); w^.ship[i]:=nil;
        Continue;
      end;
      if (p>0) and (p<>startpl[i]) and (w^.base[p]<>nil) and (w^.base[p]^.owner=player) and
         (w^.base[p]^.order=4) and (w^.planet[p]^.owner=player) and
         (s^.weapons+s^.launchers+s^.bays=0) then
        with s^ do begin T:=0; D:=0; M:=0; credits:=0; Sup:=0 end;    { unloaded there (base order 4) }
      with s^ do
      begin
        CN:=0; CT:=0; CD:=0; CM:=0; CC:=0; CS:=0; CPl:=0;
        TN:=0; TT:=0; TD:=0; TM:=0; TC:=0; TS:=0; TSh:=0;
        when:=tno+1;
      end;
      { ion storm drag }
      UseData(src,tno);
      if IonDragAt(src^.ship[i]^.x,src^.ship[i]^.y,1,idr) and ((idr.prob>=50) or not Addon.NU) then   {4.1.71: THost/PHost always}
      begin
        inc(s^.x,idr.dx); inc(s^.y,idr.dy);
      end;
      UseData(w,tno);
    end;
    { 4.1.62: a tow that failed in a field stays ordered for the next turn }
    for i:=1 to NUM_SHIPS do
      if towoff[i] and (pre^[i]<>nil) then
      begin
        pre^[i]^.mission:=7;
        if w^.ship[i]<>nil then w^.ship[i]^.mission:=7;
      end;
    { 4.1.81: towing: the order stays while the tow holds; the towed ship has warp 0 and its place
      as waypoint, as the hosts leave it (before: its own waypoint and warp) }
    for i:=1 to NUM_SHIPS do
    begin
      if (pre^[i]=nil) or (pre^[i]^.owner<>player) or (pre^[i]^.mission<>7) then Continue;
      j:=pre^[i]^.tow_ship;
      if (tRes[i]<>trNone) and (j>=1) and (j<=NUM_SHIPS) then SayTow(i,j);
      if w^.ship[i]=nil then Continue;
      with w^.ship[i]^ do
      begin
        mission:=7;
        if (tRes[i] in [trNone..trFree,trFuel]) and (tBy[i]=0) then tow_ship:=j else tow_ship:=0;
        if ADDON.NU and (tRes[i] in [trHold..trAssume]) and (fuel<=0) and (Race[owner]<>12) and
           not NuSetOn('unlimitedfuel') then
        begin                                 { client MoveShip }
          warp:=0; mission:=1; tow_ship:=0;
          NoteTow(tno+1,i,LightRed,'no fuel left: tow order ended',': no fuel left, the tow order ends');   {4.1.82}
        end;
      end;
    end;

    { the primary orders of the own starbases (after the move) }
    BaseOrders(w);

    { a base fixing or recycling a ship of the same planet: fShip goes }
    for p:=1 to NUM_PLANETS do
      if (w^.base[p]<>nil) and (w^.base[p]^.owner=player) then
        with w^.base[p]^ do begin fOp:=0; fShip:=0 end;

    { foreign ships go on along their course }
    UseData(w,tno);                     {4.1.62: ForeignHeld reads the current data}
    for i:=1 to NUM_SHIPS do
    begin
      s:=w^.ship[i];
      if (s=nil) or (src^.ship[i]=nil) or (src^.ship[i]^.owner=player) then Continue;
      if src^.ship[i]^.when<>tno then Continue;
      if tBy[i]<>0 then                       {4.1.81: towed by an own ship: where the tower is}
        if w^.ship[tBy[i]]<>nil then
        begin
          s^.x:=tEnd[i].x; s^.y:=tEnd[i].y; s^.warp:=tEnd[i].warp; s^.wx:=tEnd[i].wx; s^.wy:=tEnd[i].wy;
          if (tRes[tBy[i]]<>trFree) and (tBy[tBy[i]]=0) then begin s^.x:=w^.ship[tBy[i]]^.x; s^.y:=w^.ship[tBy[i]]^.y end;   { + ion storm drag }
          if s^.mission=7 then s^.tow_ship:=0;
          s^.when:=tno+1;
          Continue;
        end;
      with s^ do
      begin
        ForeignMoveD(w,i,x,y,tx,ty);             {4.1.79: was here}
        dec(wx,tx); dec(wy,ty);
        when:=tno+1;
      end;
    end;
    { ion storms }
    for i:=1 to 50 do
      if w^.ion[i]<>nil then
        with w^.ion[i]^ do
        begin
          if not Addon.NU then warp:=IonWarpRange(w^.ion[i],ic1,ic2);   {4.1.71: THost/PHost speed rules}
          MoveBy(x,y,heading,warp);
        end;
    { minefields decay }
    for i:=1 to NUM_MINES do
      if w^.mines[i]<>nil then
        with w^.mines[i]^ do
        begin
          units:=MaxL(DecayMineUnits(units,(web and 1)=1),0);
          if units<=0 then begin Dispose(w^.mines[i]); w^.mines[i]:=nil end
          else if owner=player then when:=tno+1;
        end;
    { new ships }
    BuildShips(w,tno+1);
    { fights }
    turn:=tno+1;
    if risk<>nil then RateFights(w,risk);

    for i:=1 to NUM_SHIPS do
    begin
      if buf^[i]<>nil then Dispose(buf^[i]);
      if pre^[i]<>nil then Dispose(pre^[i]);
    end;
    Dispose(buf); Dispose(pre); Dispose(endp); Dispose(inP);
    SimRun:=No;
    RestGlob(g);
    SetSPlan;
    HostStep:=w;
  end;

{ --------------------------------------------------------------------- }
{ orders: what differs between S and E is applied to other data         }

function Pay (p:pptr; mc,tno,d,m:long) : boolean;
  begin
    Pay:=No;
    if (p^.funds+p^.supplies<mc) or (p^.T<tno) or (p^.D<d) or (p^.M<m) then Exit;
    dec(p^.funds,mc);
    if p^.funds<0 then begin inc(p^.supplies,p^.funds); p^.funds:=0 end;
    dec(p^.T,tno); dec(p^.D,d); dec(p^.M,m);
    Pay:=Yes;
  end;

function ShipOrdersDiffer (a,b:sptr) : boolean;
  begin
    ShipOrdersDiffer:=Yes;
    if (a=nil) or (b=nil) then begin ShipOrdersDiffer:=(a<>b); Exit end;
    if not SameFC(a^.fcode,b^.fcode) then Exit;
    if a^.warp<>b^.warp then Exit;
    if (a^.x+a^.wx<>b^.x+b^.wx) or (a^.y+a^.wy<>b^.y+b^.wy) then Exit;
    if (a^.mission<>b^.mission) or (a^.enemy<>b^.enemy) or (a^.tow_ship<>b^.tow_ship) or
       (a^.intr_ship<>b^.intr_ship) then Exit;
    if (a^.fuel<>b^.fuel) or (a^.T<>b^.T) or (a^.D<>b^.D) or (a^.M<>b^.M) or (a^.Sup<>b^.Sup) or
       (a^.colonists<>b^.colonists) or (a^.credits<>b^.credits) or (a^.TFnum<>b^.TFnum) then Exit;
    if (a^.CN<>b^.CN) or (a^.CT<>b^.CT) or (a^.CD<>b^.CD) or (a^.CM<>b^.CM) or (a^.CC<>b^.CC) or
       (a^.CS<>b^.CS) or (a^.TN<>b^.TN) or (a^.TT<>b^.TT) or (a^.TD<>b^.TD) or (a^.TM<>b^.TM) or
       (a^.TC<>b^.TC) or (a^.TS<>b^.TS) then Exit;
    if a^.name<>b^.name then Exit;
    ShipOrdersDiffer:=No;
  end;

function PlanOrdersDiffer (a,b:pptr; ba,bb:bptr) : boolean;
  begin
    PlanOrdersDiffer:=Yes;
    if (a=nil) or (b=nil) then begin PlanOrdersDiffer:=(a<>b); Exit end;
    if not SameFC(a^.fcode,b^.fcode) then Exit;
    if (a^.mines<>b^.mines) or (a^.factories<>b^.factories) or (a^.defense<>b^.defense) then Exit;
    if (a^.Ctax<>b^.Ctax) or (a^.Ntax<>b^.Ntax) or (a^.build<>b^.build) then Exit;
    if (ba<>nil) and (bb<>nil) then
      if (CompareByte(ba^,bb^,SizeOf(BRec))<>0) then Exit;
    PlanOrdersDiffer:=No;
  end;

{ field of a ship / planet by number: 1 fuel/N, 2 T, 3 D, 4 M, 5 supplies,
  6 colonists, 7 credits/funds }
function ShipF (s:sptr; k:int) : long;
  begin
    case k of
      1 : ShipF:=s^.fuel;
      2 : ShipF:=s^.T;
      3 : ShipF:=s^.D;
      4 : ShipF:=s^.M;
      5 : ShipF:=s^.Sup;
      6 : ShipF:=s^.colonists;
      7 : ShipF:=s^.credits+IIF(s^.mission>=900,s^.tow_ship,0);
    else ShipF:=0 end;
  end;

{ what the ship holds including what it gives away this turn }
function ShipAll (s:sptr; k:int) : long;
  begin
    case k of
      1 : ShipAll:=long(s^.fuel)+s^.CN+s^.TN;
      2 : ShipAll:=long(s^.T)+s^.CT+s^.TT;
      3 : ShipAll:=long(s^.D)+s^.CD+s^.TD;
      4 : ShipAll:=long(s^.M)+s^.CM+s^.TM;
      5 : ShipAll:=long(s^.Sup)+s^.CS+s^.TS;
      6 : ShipAll:=long(s^.colonists)+s^.CC+s^.TC;
      7 : ShipAll:=ShipF(s,7);
    else ShipAll:=0 end;
  end;

procedure ShipAdd (s:sptr; k:int; v:long);
  begin
    case k of
      1 : inc(s^.fuel,v);
      2 : inc(s^.T,v);
      3 : inc(s^.D,v);
      4 : inc(s^.M,v);
      5 : inc(s^.Sup,v);
      6 : inc(s^.colonists,v);
      7 : inc(s^.credits,v);
    end;
  end;

function PlanF (p:pptr; k:int) : long;
  begin
    case k of
      1 : PlanF:=p^.N;
      2 : PlanF:=p^.T;
      3 : PlanF:=p^.D;
      4 : PlanF:=p^.M;
      5 : PlanF:=p^.supplies;
      6 : PlanF:=p^.colonists;
      7 : PlanF:=p^.funds;
    else PlanF:=0 end;
  end;

procedure PlanAdd (p:pptr; k:int; v:long);
  begin
    case k of
      1 : inc(p^.N,v);
      2 : inc(p^.T,v);
      3 : inc(p^.D,v);
      4 : inc(p^.M,v);
      5 : inc(p^.supplies,v);
      6 : inc(p^.colonists,v);
      7 : inc(p^.funds,v);
    end;
  end;

const FName : array [1..7] of string[9] =
        ('fuel','tritanium','duranium','molybden','supplies','clans','MC');

function FreeRoom (s:sptr; k:int) : long;
  begin
    if (s^.hull<1) or (s^.hull>NUM_HULLS) then begin FreeRoom:=0; Exit end;
    case k of
      1 : FreeRoom:=Hulls[s^.hull].fuel-s^.fuel;
      7 : FreeRoom:=10000-s^.credits;
    else FreeRoom:=long(Hulls[s^.hull].cargo)-s^.T-s^.D-s^.M-s^.Sup-s^.colonists-IIF(s^.TFnum>0,s^.TFnum,0);
    end;
  end;

procedure Touch (xt:xtype; n:int);
  begin
    if Takeover then ChangeData(xt,n);
  end;

{ the orders between a (start) and b (with the orders), applied to d.
  The real host counts what a planet buys before the ships load. }
procedure ApplyOrders (a0,b0,d0:tdptr; tno:int);
  var g : TGlob;
      i,p,k,lv,x : int;
      a,b,d : sptr;
      pa,pb,pd : pptr;
      bsA,bsB,bsD : bptr;
      delta,amt,want : long;
      net : array [1..NUM_SHIPS,1..7] of long;
      selS_,selP_ : boolean;
      c : TFullPrice;
      h,lvl0 : int;
      oldtax : int;
      tow : sptr;
      tsh : SRec;
  function SOk (i:int) : boolean;
    begin
      SOk:=(not UseSel) or SelS^[i];
    end;
  function POk (p:int) : boolean;
    begin
      POk:=(not UseSel) or SelP^[p];
    end;
  function Partner (s:sptr) : int;       { own planet where the ship is }
    var q : int;
    begin
      Partner:=0;
      q:=PlanetAt(d0,s^.x,s^.y);
      if (q>0) and (d0^.planet[q]<>nil) and (d0^.planet[q]^.owner=player) then Partner:=q;
    end;
  begin
    SaveGlob(g);
    UseData(d0,tno);
    FillChar(net,SizeOf(net),0);

    { 1. what each ship gives or takes; unloading first }
    for i:=1 to NUM_SHIPS do
    begin
      a:=a0^.ship[i]; b:=b0^.ship[i]; d:=d0^.ship[i];
      if (a=nil) or (b=nil) or (a^.owner<>player) or (b^.owner<>player) or not SOk(i) then Continue;
      if not ShipOrdersDiffer(a,b) then Continue;
      if (d=nil) or (d^.owner<>player) then
      begin
        Log('Ship '+NStr0(i)+' '+ShipName(b)+': no longer yours - skipped');
        Continue;
      end;
      for k:=1 to 7 do net[i,k]:=ShipAll(b,k)-ShipAll(a,k);
      p:=Partner(d);
      for k:=1 to 7 do
        if net[i,k]<0 then
        begin
          if p=0 then
          begin
            Log('Ship '+NStr0(i)+': no own planet here, '+FName[k]+' not unloaded');
            net[i,k]:=0;
            Continue;
          end;
          amt:=MinL(-net[i,k],ShipF(d,k)-IIF(k=7,IIF(d^.mission>=900,d^.tow_ship,0),0));
          if amt<0 then amt:=0;
          if amt<-net[i,k] then Log('Ship '+NStr0(i)+': only '+NStr0(amt)+' '+FName[k]+' unloaded');
          ShipAdd(d,k,-amt); PlanAdd(d0^.planet[p],k,amt);
          Touch(Sh,i); Touch(Pl,p);
          net[i,k]:=0;
        end;
    end;

    { 2. planets and bases }
    for p:=1 to NUM_PLANETS do
    begin
      pa:=a0^.planet[p]; pb:=b0^.planet[p]; pd:=d0^.planet[p];
      bsA:=a0^.base[p]; bsB:=b0^.base[p]; bsD:=d0^.base[p];
      if (pa=nil) or (pb=nil) or (pa^.owner<>player) or (pb^.owner<>player) or not POk(p) then Continue;
      if not PlanOrdersDiffer(pa,pb,bsA,bsB) then Continue;
      if (pd=nil) or (pd^.owner<>player) then
      begin
        Log('Planet '+NStr0(p)+' '+PlName(p)+': no longer yours - skipped');
        Continue;
      end;
      Touch(Pl,p);
      inc(SimTookP);
      if not SameFC(pa^.fcode,pb^.fcode) then pd^.fcode:=pb^.fcode;
      { structures }
      for k:=1 to 3 do
      begin
        case k of
          1 : begin delta:=pb^.mines-pa^.mines; want:=MaxPlanetStruct(pd,200)-pd^.mines; x:=4 end;
          2 : begin delta:=pb^.factories-pa^.factories; want:=MaxPlanetStruct(pd,100)-pd^.factories; x:=3 end;
        else begin delta:=pb^.defense-pa^.defense; want:=MaxPlanetStruct(pd,50)-pd^.defense; x:=10 end;
        end;
        if delta<=0 then Continue;
        amt:=MinL(delta,want);
        while (amt>0) and ((pd^.funds+pd^.supplies<amt*x+amt) or (pd^.supplies<amt)) do dec(amt);
        if amt>0 then
        begin
          Pay(pd,amt*x,0,0,0);
          dec(pd^.supplies,amt);
          case k of
            1 : inc(pd^.mines,amt);
            2 : inc(pd^.factories,amt);
            3 : inc(pd^.defense,amt);
          end;
        end;
        if amt<delta then
          Log('Planet '+NStr0(p)+': only '+NStr0(amt)+' of '+NStr0(delta)+' '+
              IIFS(k=1,'mines',IIFS(k=2,'factories','defence posts'))+' built');
      end;
      { a new base }
      if (pb^.build=1) and (pa^.build<>1) and (bsD=nil) and (pd^.build<>1) then
      begin
        if Addon.NU and NuPlanetoid(p) then PlanetoidBaseCost(pd,c) else GetBaseCost(player,c);
        if Pay(pd,c.MC,c.Tri,c.Dur,c.Mol) then pd^.build:=1
        else Log('Planet '+NStr0(p)+': starbase not affordable - not ordered');
      end;
      { the base }
      if (bsA<>nil) and (bsB<>nil) and (bsD<>nil) and (bsD^.owner=player) then
      begin
        Touch(Ba,p);
        { tech }
        for lv:=1 to 4 do
        begin
          case lv of
            1 : begin lvl0:=bsA^.El; h:=bsB^.El end;
            2 : begin lvl0:=bsA^.Hl; h:=bsB^.Hl end;
            3 : begin lvl0:=bsA^.Wl; h:=bsB^.Wl end;
          else begin lvl0:=bsA^.Tl; h:=bsB^.Tl end;
          end;
          if h<=lvl0 then Continue;
          case lv of
            1 : x:=bsD^.El; 2 : x:=bsD^.Hl; 3 : x:=bsD^.Wl;
          else x:=bsD^.Tl end;
          while (x<h) and Pay(pd,long(x)*100,0,0,0) do inc(x);
          case lv of
            1 : bsD^.El:=x; 2 : bsD^.Hl:=x; 3 : bsD^.Wl:=x;
          else bsD^.Tl:=x end;
          if x<h then Log('Base '+NStr0(p)+': tech '+IIFS(lv=1,'engines',IIFS(lv=2,'hulls',
                          IIFS(lv=3,'beams','torpedoes')))+' only to '+NStr0(x)+' (money)');
        end;
        { parts }
        for k:=1 to 9 do
        begin
          delta:=bsB^.EE[k]-bsA^.EE[k];
          amt:=0;
          while (amt<delta) and (Engines[k].tech<=bsD^.El) and
                Pay(pd,Engines[k].cost,Engines[k].T,Engines[k].D,Engines[k].M) do inc(amt);
          inc(bsD^.EE[k],amt);
          if amt<delta then Log('Base '+NStr0(p)+': '+NStr0(amt)+' of '+NStr0(delta)+' engines '+NStr0(k)+' bought');
        end;
        for k:=1 to MAX_RH do            {4.1.74: was 20}
        begin
          delta:=bsB^.HH[k]-bsA^.HH[k];
          h:=RaceHull[MyRaceRow,k];
          if (delta<=0) or (h<1) or (h>NUM_HULLS) then Continue;
          amt:=0;
          while (amt<delta) and (Hulls[h].tech<=bsD^.Hl) and
                Pay(pd,Hulls[h].cost,Hulls[h].T,Hulls[h].D,Hulls[h].M) do inc(amt);
          inc(bsD^.HH[k],amt);
          if amt<delta then Log('Base '+NStr0(p)+': '+NStr0(amt)+' of '+NStr0(delta)+' hulls bought');
        end;
        for k:=1 to 10 do
        begin
          delta:=bsB^.WW[k]-bsA^.WW[k];
          amt:=0;
          while (amt<delta) and (Beams[k].tech<=bsD^.Wl) and
                Pay(pd,Beams[k].cost,Beams[k].T,Beams[k].D,Beams[k].M) do inc(amt);
          inc(bsD^.WW[k],amt);
          if amt<delta then Log('Base '+NStr0(p)+': '+NStr0(amt)+' of '+NStr0(delta)+' beams bought');
        end;
        for k:=1 to 11 do
        begin
          delta:=bsB^.LL[k]-bsA^.LL[k];
          amt:=0;
          while (amt<delta) and (Torps[k].tech<=bsD^.Tl) and
                Pay(pd,Torps[k].tcost,Torps[k].T,Torps[k].D,Torps[k].M) do inc(amt);
          inc(bsD^.LL[k],amt);
          if amt<delta then Log('Base '+NStr0(p)+': '+NStr0(amt)+' of '+NStr0(delta)+' launchers bought');
        end;
        { defence, fighters, torpedoes: what was bought (minus what ships loaded) }
        delta:=bsB^.defense-bsA^.defense;
        amt:=0;
        while (amt<delta) and (bsD^.defense+amt<GetMaxDefenseOnBase(player)) and Pay(pd,10,0,1,0) do inc(amt);
        inc(bsD^.defense,amt);
        if amt<delta then Log('Base '+NStr0(p)+': defence +'+NStr0(amt)+' of '+NStr0(delta));
        delta:=bsB^.fighters-bsA^.fighters;
        for i:=1 to NUM_SHIPS do
          if (a0^.ship[i]<>nil) and (b0^.ship[i]<>nil) and (a0^.ship[i]^.owner=player) and
             (PlanetAt(a0,a0^.ship[i]^.x,a0^.ship[i]^.y)=p) and (a0^.ship[i]^.bays>0) then
            inc(delta,b0^.ship[i]^.TFnum-a0^.ship[i]^.TFnum);
        GetFighterCost(player,c);
        amt:=0;
        while (amt<delta) and (bsD^.fighters+amt<GetMaxFightersOnBase(player)) and
              Pay(pd,c.MC,c.Tri,c.Dur,c.Mol) do
        begin
          if c.Supplies>0 then
          begin
            if pd^.supplies<c.Supplies then begin inc(pd^.funds,c.MC); inc(pd^.T,c.Tri); inc(pd^.D,c.Dur); inc(pd^.M,c.Mol); Break end;
            dec(pd^.supplies,c.Supplies);
          end;
          inc(amt);
        end;
        inc(bsD^.fighters,amt);
        if amt<delta then Log('Base '+NStr0(p)+': '+NStr0(amt)+' of '+NStr0(delta)+' fighters bought');
        for k:=1 to 11 do
        begin
          delta:=bsB^.TT[k]-bsA^.TT[k];
          for i:=1 to NUM_SHIPS do
            if (a0^.ship[i]<>nil) and (b0^.ship[i]<>nil) and (a0^.ship[i]^.owner=player) and
               (PlanetAt(a0,a0^.ship[i]^.x,a0^.ship[i]^.y)=p) and (a0^.ship[i]^.launchers>0) and
               (a0^.ship[i]^.Tl=k) then
              inc(delta,b0^.ship[i]^.TFnum-a0^.ship[i]^.TFnum);
          amt:=0;
          while (amt<delta) and Pay(pd,Torps[k].cost,1,1,1) do inc(amt);
          inc(bsD^.TT[k],amt);
          if amt<delta then Log('Base '+NStr0(p)+': '+NStr0(amt)+' of '+NStr0(delta)+' torpedoes '+NStr0(k)+' bought');
        end;
        { build order, mission, fix/recycle }
        if (bsB^.cHl<>bsA^.cHl) or (bsB^.cEl<>bsA^.cEl) or (bsB^.cWl<>bsA^.cWl) or (bsB^.cWn<>bsA^.cWn) or
           (bsB^.cTl<>bsA^.cTl) or (bsB^.cTn<>bsA^.cTn) then
        begin
          h:=0;
          if (bsB^.cHl>=1) and (bsB^.cHl<=MAX_RH) then h:=RaceHull[MyRaceRow,bsB^.cHl];   {4.1.74: was 20}
          if (bsB^.cHl=0) or
             ((h>0) and (bsD^.HH[bsB^.cHl]>=1) and (bsB^.cEl in [1..9]) and (bsD^.EE[bsB^.cEl]>=Hulls[h].engines) and
              ((bsB^.cWn=0) or ((bsB^.cWl in [1..10]) and (bsD^.WW[bsB^.cWl]>=bsB^.cWn))) and
              ((bsB^.cTn=0) or ((bsB^.cTl in [1..11]) and (bsD^.LL[bsB^.cTl]>=bsB^.cTn)))) then
          begin
            bsD^.cHl:=bsB^.cHl; bsD^.cEl:=bsB^.cEl; bsD^.cWl:=bsB^.cWl; bsD^.cWn:=bsB^.cWn;
            bsD^.cTl:=bsB^.cTl; bsD^.cTn:=bsB^.cTn; bsD^.cBn:=bsB^.cBn;
          end
          else Log('Base '+NStr0(p)+': ship not affordable - build order not set');
        end;
        if bsB^.order<>bsA^.order then bsD^.order:=bsB^.order;
        if (bsB^.fOp<>bsA^.fOp) or (bsB^.fShip<>bsA^.fShip) then
        begin
          if (bsB^.fOp=0) or ((bsB^.fShip>=1) and (bsB^.fShip<=NUM_SHIPS) and (d0^.ship[bsB^.fShip]<>nil) and
             (PlanetAt(d0,d0^.ship[bsB^.fShip]^.x,d0^.ship[bsB^.fShip]^.y)=p)) then
          begin bsD^.fOp:=bsB^.fOp; bsD^.fShip:=bsB^.fShip end
          else Log('Base '+NStr0(p)+': ship '+NStr0(bsB^.fShip)+' not here - no fix/recycle');
        end;
      end;
      { taxes: not into riots }
      if (pb^.Ctax<>pa^.Ctax) then
      begin
        pd^.Ctax:=pb^.Ctax;
        GSOP[1]:=-1;
        if (pd^.colonists>0) and (pd^.Cstat+CHappyChange(p,Yes)<40) then
        begin
          oldtax:=pd^.Ctax;
          while (pd^.Ctax>0) and (pd^.Cstat+CHappyChange(p,Yes)<40) do dec(pd^.Ctax);
          if pd^.Ctax<>oldtax then Log('Planet '+NStr0(p)+': colonist tax '+NStr0(oldtax)+'% -> '+
                                     NStr0(pd^.Ctax)+'% (riots)');
        end;
      end;
      if (pb^.Ntax<>pa^.Ntax) then
      begin
        pd^.Ntax:=pb^.Ntax;
        GSOP[1]:=-1;
        if (pd^.natives>0) and (pd^.Nstat+NHappyChange(p,Yes)<40) then
        begin
          oldtax:=pd^.Ntax;
          while (pd^.Ntax>0) and (pd^.Nstat+NHappyChange(p,Yes)<40) do dec(pd^.Ntax);
          if pd^.Ntax<>oldtax then Log('Planet '+NStr0(p)+': native tax '+NStr0(oldtax)+'% -> '+
                                     NStr0(pd^.Ntax)+'% (riots)');
        end;
      end;
    end;

    { 3. ships load and get their orders }
    for i:=1 to NUM_SHIPS do
    begin
      a:=a0^.ship[i]; b:=b0^.ship[i]; d:=d0^.ship[i];
      if (a=nil) or (b=nil) or (d=nil) or (a^.owner<>player) or (b^.owner<>player) or
         (d^.owner<>player) or not SOk(i) then Continue;
      if not ShipOrdersDiffer(a,b) then Continue;
      Touch(Sh,i);
      inc(SimTookS);
      p:=Partner(d);
      for k:=1 to 7 do
        if net[i,k]>0 then
        begin
          if p=0 then
          begin
            Log('Ship '+NStr0(i)+': no own planet here, '+FName[k]+' not loaded');
            Continue;
          end;
          amt:=MinL(net[i,k],MinL(PlanF(d0^.planet[p],k),FreeRoom(d,k)));
          if amt<0 then amt:=0;
          if amt<net[i,k] then Log('Ship '+NStr0(i)+': only '+NStr0(amt)+' of '+NStr0(net[i,k])+' '+FName[k]+' loaded');
          ShipAdd(d,k,amt); PlanAdd(d0^.planet[p],k,-amt);
          Touch(Pl,p);
        end;
      { torpedoes / fighters from the base }
      delta:=long(b^.TFnum)-a^.TFnum;
      if (delta<>0) and (p>0) and (d0^.base[p]<>nil) and (d^.TFnum>=0) then
      begin
        bsD:=d0^.base[p];
        if delta>0 then
        begin
          if d^.bays>0 then amt:=MinL(delta,MinL(bsD^.fighters,FreeRoom(d,2)))
          else if (d^.launchers>0) and (d^.Tl in [1..11]) then amt:=MinL(delta,MinL(bsD^.TT[d^.Tl],FreeRoom(d,2)))
          else amt:=0;
          if amt<0 then amt:=0;
          if amt<delta then Log('Ship '+NStr0(i)+': only '+NStr0(amt)+' of '+NStr0(delta)+' torpedoes/fighters loaded');
          inc(d^.TFnum,amt);
          if d^.bays>0 then dec(bsD^.fighters,amt) else if d^.Tl in [1..11] then dec(bsD^.TT[d^.Tl],amt);
        end
        else begin
          amt:=MinL(-delta,d^.TFnum);
          dec(d^.TFnum,amt);
          if d^.bays>0 then inc(bsD^.fighters,amt) else if d^.Tl in [1..11] then inc(bsD^.TT[d^.Tl],amt);
        end;
        Touch(Ba,p);
      end;
      { orders }
      if not SameFC(a^.fcode,b^.fcode) then d^.fcode:=b^.fcode;
      if a^.name<>b^.name then d^.name:=b^.name;
      if (a^.x+a^.wx<>b^.x+b^.wx) or (a^.y+a^.wy<>b^.y+b^.wy) then
      begin
        d^.wx:=b^.x+b^.wx-d^.x;
        d^.wy:=b^.y+b^.wy-d^.y;
      end;
      if b^.warp<>a^.warp then d^.warp:=b^.warp;
      if (a^.mission<>b^.mission) or (a^.enemy<>b^.enemy) or (a^.tow_ship<>b^.tow_ship) or
         (a^.intr_ship<>b^.intr_ship) then
      begin
        d^.enemy:=b^.enemy;
        if b^.mission>=900 then
        begin       { planets.nu: megacredits to unload }
          amt:=MinL(b^.tow_ship,d^.credits);
          dec(d^.credits,amt);
          d^.mission:=b^.mission; d^.tow_ship:=amt;
        end
        else begin
          d^.mission:=b^.mission; d^.tow_ship:=b^.tow_ship; d^.intr_ship:=b^.intr_ship;
        end;
        if (b^.mission=8) and ((b^.intr_ship<1) or (b^.intr_ship>NUM_SHIPS) or (d0^.ship[b^.intr_ship]=nil)) then
        begin
          if (b^.intr_ship>=1) and (b^.intr_ship<=NUM_SHIPS) and (b0^.ship[b^.intr_ship]<>nil) then
          begin
            d^.wx:=b0^.ship[b^.intr_ship]^.x-d^.x;
            d^.wy:=b0^.ship[b^.intr_ship]^.y-d^.y;
          end;
          d^.mission:=0; d^.intr_ship:=0;
          Log('Ship '+NStr0(i)+': intercept target gone - waypoint to its last place');
        end;
        if (b^.mission=7) and ((b^.tow_ship<1) or (b^.tow_ship>NUM_SHIPS) or (d0^.ship[b^.tow_ship]=nil) or
           (d0^.ship[b^.tow_ship]^.x<>d^.x) or (d0^.ship[b^.tow_ship]^.y<>d^.y)) then
        begin
          d^.mission:=0; d^.tow_ship:=0;
          Log('Ship '+NStr0(i)+': ship to tow not here - no tow');
        end;
      end;
      { unload to a foreign planet / give to a ship }
      if (b^.CN<>a^.CN) or (b^.CT<>a^.CT) or (b^.CD<>a^.CD) or (b^.CM<>a^.CM) or (b^.CC<>a^.CC) or (b^.CS<>a^.CS) then
      begin
        amt:=MinL(b^.CN,d^.fuel); dec(d^.fuel,amt); d^.CN:=amt;
        amt:=MinL(b^.CT,d^.T); dec(d^.T,amt); d^.CT:=amt;
        amt:=MinL(b^.CD,d^.D); dec(d^.D,amt); d^.CD:=amt;
        amt:=MinL(b^.CM,d^.M); dec(d^.M,amt); d^.CM:=amt;
        amt:=MinL(b^.CC,d^.colonists); dec(d^.colonists,amt); d^.CC:=amt;
        amt:=MinL(b^.CS,d^.Sup); dec(d^.Sup,amt); d^.CS:=amt;
        d^.CPl:=b^.CPl;
      end;
      if (b^.TN<>a^.TN) or (b^.TT<>a^.TT) or (b^.TD<>a^.TD) or (b^.TM<>a^.TM) or (b^.TC<>a^.TC) or (b^.TS<>a^.TS) then
      begin
        if (b^.TSh>=1) and (b^.TSh<=NUM_SHIPS) and (d0^.ship[b^.TSh]<>nil) and
           (d0^.ship[b^.TSh]^.x=d^.x) and (d0^.ship[b^.TSh]^.y=d^.y) then
        begin
          amt:=MinL(b^.TN,d^.fuel); dec(d^.fuel,amt); d^.TN:=amt;
          amt:=MinL(b^.TT,d^.T); dec(d^.T,amt); d^.TT:=amt;
          amt:=MinL(b^.TD,d^.D); dec(d^.D,amt); d^.TD:=amt;
          amt:=MinL(b^.TM,d^.M); dec(d^.M,amt); d^.TM:=amt;
          amt:=MinL(b^.TC,d^.colonists); dec(d^.colonists,amt); d^.TC:=amt;
          amt:=MinL(b^.TS,d^.Sup); dec(d^.Sup,amt); d^.TS:=amt;
          d^.TSh:=b^.TSh;
        end
        else Log('Ship '+NStr0(i)+': ship '+NStr0(b^.TSh)+' not here - nothing handed over');
      end;
      SetShipMass(d^);
      { fuel: a warp that the tank allows }
      if (d^.warp>0) and ((d^.wx<>0) or (d^.wy<>0)) then
      begin
        tow:=nil;
        if (d^.mission=7) and (d^.tow_ship>=1) and (d^.tow_ship<=NUM_SHIPS) then tow:=d0^.ship[d^.tow_ship];
        tsh:=d^;
        CalcMove(tsh,tow,No);
        if tsh.fuel<0 then
        begin
          x:=d^.warp;
          repeat
            dec(d^.warp);
            tsh:=d^;
            if d^.warp>0 then CalcMove(tsh,tow,No);
          until (d^.warp<=0) or (tsh.fuel>=0);
          if d^.warp<0 then d^.warp:=0;
          Log('Ship '+NStr0(i)+': fuel - warp '+NStr0(x)+' -> '+NStr0(d^.warp));
        end;
      end;
    end;
    RestGlob(g);
  end;

{ --------------------------------------------------------------------- }
{ the simulation                                                        }

procedure SetDis (k:int);    { the baseline of what may be undone: the start of turn k }
  var i,id,j,q : int;
      S : tdptr;
  begin
    if (PDis=nil) and (BDis=nil) then Exit;
    if k=0 then
    begin
      if (PDis<>nil) and (PDisReal<>nil) then Move(PDisReal^,PDis^,PDisN*SizeOf(PDRec));
      if (BDis<>nil) and (BDisReal<>nil) then Move(BDisReal^,BDis^,BDisN*SizeOf(BDRec));
      Exit;
    end;
    S:=ST[k].S;
    if PDis<>nil then
      for i:=1 to PDisN do
      begin
        id:=PDis^[i].id;
        if (id<1) or (id>NUM_PLANETS) or (S^.planet[id]=nil) then Continue;
        PDis^[i].mines:=S^.planet[id]^.mines;
        PDis^[i].factories:=S^.planet[id]^.factories;
        PDis^[i].defense:=S^.planet[id]^.defense;
        PDis^[i].supplies:=S^.planet[id]^.supplies;
        for j:=1 to NUM_SHIPS do
          if (S^.ship[j]<>nil) and (S^.ship[j]^.owner=player) and
             (S^.ship[j]^.x=S^.xyplan[id,1]) and (S^.ship[j]^.y=S^.xyplan[id,2]) then
            inc(PDis^[i].supplies,S^.ship[j]^.Sup);
      end;
    if BDis<>nil then
      for i:=1 to BDisN do
      begin
        id:=BDis^[i].id;
        if (id<1) or (id>NUM_PLANETS) or (S^.base[id]=nil) then Continue;
        BDis^[i].TF[0]:=S^.base[id]^.fighters;
        for q:=1 to 11 do BDis^[i].TF[q]:=S^.base[id]^.TT[q];
        for j:=1 to NUM_SHIPS do
          if (S^.ship[j]<>nil) and (S^.ship[j]^.owner=player) and
             (S^.ship[j]^.x=S^.xyplan[id,1]) and (S^.ship[j]^.y=S^.xyplan[id,2]) and (S^.ship[j]^.TFnum>0) then
            if S^.ship[j]^.bays>0 then inc(BDis^[i].TF[0],S^.ship[j]^.TFnum)
            else if S^.ship[j]^.Tl in [1..11] then inc(BDis^[i].TF[S^.ship[j]^.Tl],S^.ship[j]^.TFnum);
      end;
  end;

function SimBDis (id:int; var b:BRec) : boolean;
  begin
    SimBDis:=No;
    if (not SimActive) or (SimK<1) or (SimK>SimN) or (ST[SimK].S=nil) then Exit;
    if (id<1) or (id>NUM_PLANETS) or (ST[SimK].S^.base[id]=nil) then Exit;
    b:=ST[SimK].S^.base[id]^;
    SimBDis:=Yes;
  end;

{ turn j (1..) from the data before it; the orders of the old pair stay }
procedure Compute (j:int);
  var src,S,E : tdptr;
      R : PRisk;
  begin
    if j=1 then src:=RealData else src:=ST[j-1].E;
    New(R);
    S:=HostStep(src,SimT0+j-1,R);
    E:=CopyTD(S);
    if (j<=SimN) and (ST[j].S<>nil) and (ST[j].E<>nil) then
    begin
      Takeover:=No; UseSel:=No;
      ApplyOrders(ST[j].S,ST[j].E,E,SimT0+j);
    end;
    if j<=SimN then
    begin
      FreeTD(ST[j].S); FreeTD(ST[j].E); FreeRisk(ST[j].R);
    end;
    ST[j].S:=S; ST[j].E:=E; ST[j].R:=R;
    if j>SimN then SimN:=j;
  end;

procedure Ensure (k:int);
  var g : TGlob;
  begin
    SaveGlob(g);
    if RealData=nil then RealData:=TEnd^.data;
    while (SimDirty<=SimN) and (SimDirty<=k) do
    begin
      Compute(SimDirty);
      inc(SimDirty);
    end;
    while SimN<k do
    begin
      Compute(SimN+1);
      if SimDirty<=SimN then SimDirty:=SimN+1;
    end;
    RestGlob(g);
  end;

procedure NoteEdits;
  begin
    if SimActive and DataChg then
    begin
      if SimDirty>SimK+1 then SimDirty:=SimK+1;
      DataChg:=No;
    end;
    if SimActive then FillChar(Changed,SizeOf(Changed),0);
  end;

{ the data back to the real turn, nothing drawn (also from SaveAll) }
procedure LeaveData;
  begin
    if not SimActive then Exit;
    NoteEdits;
    TEnd^.data:=RealData;
    TEnd^.turn:=SimT0;
    today:=SimT0;
    Move(RealChg,Changed,SizeOf(Changed));
    DataChg:=RealDataChg;
    SetDis(0);
    SimActive:=No;
    SimK:=0;
    SimRisk:=nil;
    SetTurn(today);
    lship:=nil; lplan:=nil; lbase:=nil;
  end;

procedure SaveSim;
  begin
    if SimN<1 then Exit;
    SaveDB(SimT0,SimN,SimDirty,ST);
  end;

procedure SimLeaveNow;      { SaveAll in a simulated turn (a crash) }
  begin
    if not SimActive then Exit;
    LeaveData;
    SaveSim;
  end;

{ SaveAll: the plan follows the final orders of the real turn }
procedure SimSaveNow;
  var g : TGlob;
  begin
    if SimActive or (SimN<1) or (RealData=nil) and (TEnd=nil) then Exit;
    if not SimReady then Exit;
    SaveGlob(g);
    RealData:=TEnd^.data;
    if HashTD(RealData)<>RealHash then
    begin
      SimDirty:=1;
      RealHash:=HashTD(RealData);
    end;
    Ensure(SimN);
    RestGlob(g);
    SaveSim;
  end;

procedure Redraw;
  var l : int;
  begin
    l:=lock;
    DrawRightScreen;
    TimeShift(0);
    if l=0 then ClearInfo;
  end;

procedure Show (k:int);
  begin
    SimK:=k;
    UseData(ST[k].E,SimT0+k);
    SimRisk:=ST[k].R;
    SetDis(k);
    DataChg:=No;
    FillChar(Changed,SizeOf(Changed),0);
    SetTurn(today);
  end;

{ the shown simulated turn on the map: a note and the ships at risk }
procedure SimDrawMap;
  var i,xx,yy : int;
  begin
    SetViewPort(0,0,479,479,ClipOn);
    SetLineStyle(SolidLn,0,NormWidth);
    SetColor(LightRed);
    OutTextXY(479-15*8,24,'SIMULATION T+'+NStr0(SimK));
    if SimRisk<>nil then
      with TTurn^.data^ do
        for i:=1 to NUM_SHIPS do
          if (SimRisk^[i]>0) and (ship[i]<>nil) then
            if Abs2Scr(ship[i]^.x,ship[i]^.y,xx,yy) then
            begin
              Line(xx-4,yy-4,xx+4,yy+4);
              Line(xx-4,yy+4,xx+4,yy-4);
              OutTextXY(xx+6,yy-3,NStr0(SimRisk^[i])+'%');
            end;
    SetViewPort(0,0,639,479,ClipOn);
  end;

procedure Busy;
  begin
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,236,479,251);
    SetColor(LightRed);
    OutTextXY(240-12*8,240,'simulating ...');
  end;

procedure SimKey (dir:int);
  var k : int;
  begin
    if not SimReady then Exit;
    if not SimActive then
    begin
      if dir<>1 then Exit;
      if turn<>today then Exit;
      SimWas:=True;                       {4.1.55}
      RealData:=TEnd^.data;
      Move(Changed,RealChg,SizeOf(Changed));
      RealDataChg:=DataChg;
      if HashTD(RealData)<>RealHash then
      begin
        SimDirty:=1;
        RealHash:=HashTD(RealData);
      end;
      if PDis<>nil then
      begin
        if PDisReal=nil then GetMem(PDisReal,PDisN*SizeOf(PDRec));
        Move(PDis^,PDisReal^,PDisN*SizeOf(PDRec));
      end;
      if BDis<>nil then
      begin
        if BDisReal=nil then GetMem(BDisReal,BDisN*SizeOf(BDRec));
        Move(BDis^,BDisReal^,BDisN*SizeOf(BDRec));
      end;
      Busy;
      Ensure(1);
      SimActive:=Yes;
      Show(1);
      Redraw;
      Exit;
    end;
    NoteEdits;
    if dir=0 then
    begin
      LeaveData;
      SaveSim;
      Redraw;
      Exit;
    end;
    k:=SimK+dir;
    if k<1 then
    begin
      LeaveData;
      SaveSim;
      Redraw;
      Exit;
    end;
    if k>SimMax then Exit;
    if (k>SimN) or (SimDirty<=k) then
    begin
      Busy;
      UseData(RealData,SimT0);
      Ensure(k);
    end;
    Show(k);
    Redraw;
  end;

{ --------------------------------------------------------------------- }
{ the compare page                                                      }

type  TRow = record
               kind  : byte;       { 1 ship, 2 planet, 3 mine field (4.1.64), 0 a line (4.1.64) }
               id    : int;
               score : long;
               orders: boolean;
               sel   : boolean;
               txt   : string[70];
             end;
const MaxRows = 600;
type  TRows = array [1..MaxRows] of TRow;
var   Rows : ^TRows;
      NRows : int;

procedure AddRow (kind:byte; id:int; score:long; orders:boolean; const txt:string);
  begin
    if NRows>=MaxRows then Exit;
    inc(NRows);
    Rows^[NRows].kind:=kind; Rows^[NRows].id:=id; Rows^[NRows].score:=score;
    Rows^[NRows].orders:=orders; Rows^[NRows].sel:=orders; Rows^[NRows].txt:=txt;
  end;

function Sgn (v:long) : string;
  begin
    if v>0 then Sgn:='+'+NStr0(v) else Sgn:=NStr0(v);
  end;

procedure BuildRows;
  var i,p : int;
      a,r : sptr;
      pa,pr : pptr;
      dpos,dfuel,dcargo,ddam,score : long;
      s : string;
      ord_ : boolean;
      tmp : TRow;
      j : int;
  begin
    NRows:=0;
    for i:=1 to NUM_SHIPS do
    begin
      a:=PV.S^.ship[i]; r:=RealStart^.ship[i];
      if ((a=nil) or (a^.owner<>player)) and ((r=nil) or (r^.owner<>player)) then Continue;
      ord_:=(a<>nil) and (a^.owner=player) and ShipOrdersDiffer(a,PV.E^.ship[i]);
      if (a=nil) or (a^.owner<>player) then
      begin
        AddRow(1,i,500,No,'new ship (not in the plan)');
        Continue;
      end;
      if (r=nil) or (r^.owner<>player) then
      begin
        AddRow(1,i,1000,ord_,'lost (planned as there)');
        Continue;
      end;
      dpos:=Round(Sqrt(Sqr(1.0*(a^.x-r^.x))+Sqr(1.0*(a^.y-r^.y))));
      dfuel:=long(r^.fuel)-a^.fuel;
      dcargo:=long(r^.T)+r^.D+r^.M+r^.Sup+r^.colonists-(long(a^.T)+a^.D+a^.M+a^.Sup+a^.colonists);
      ddam:=long(r^.damage)-a^.damage;
      score:=dpos*10+Abs(dfuel)+Abs(dcargo)+Abs(ddam)*5;
      if (score<5) and not ord_ then Continue;
      s:='';
      if dpos<>0 then s:=s+NStr0(dpos)+'ly off ';
      if dfuel<>0 then s:=s+'fuel '+Sgn(dfuel)+' ';
      if dcargo<>0 then s:=s+'cargo '+Sgn(dcargo)+' ';
      if ddam<>0 then s:=s+'damage '+Sgn(ddam)+' ';
      if s='' then s:='as planned ';
      AddRow(1,i,score,ord_,s);
    end;
    for p:=1 to NUM_PLANETS do
    begin
      pa:=PV.S^.planet[p]; pr:=RealStart^.planet[p];
      if ((pa=nil) or (pa^.owner<>player)) and ((pr=nil) or (pr^.owner<>player)) then Continue;
      ord_:=(pa<>nil) and (pa^.owner=player) and
            PlanOrdersDiffer(pa,PV.E^.planet[p],PV.S^.base[p],PV.E^.base[p]);
      if (pa=nil) or (pa^.owner<>player) then
      begin
        AddRow(2,p,500,No,'new planet (not in the plan)');
        Continue;
      end;
      if (pr=nil) or (pr^.owner<>player) then
      begin
        AddRow(2,p,1000,ord_,'lost (planned as yours)');
        Continue;
      end;
      dpos:=long(pr^.colonists)-pa^.colonists;
      dfuel:=long(pr^.funds)-pa^.funds;
      dcargo:=long(pr^.N)+pr^.T+pr^.D+pr^.M-(long(pa^.N)+pa^.T+pa^.D+pa^.M);
      ddam:=long(pr^.mines)+pr^.factories+pr^.defense-(long(pa^.mines)+pa^.factories+pa^.defense);
      score:=Abs(dpos) div 10+Abs(dfuel) div 10+Abs(dcargo) div 10+Abs(ddam)+Abs(long(pr^.Cstat)-pa^.Cstat)*2;
      if (score<5) and not ord_ then Continue;
      s:='';
      if dpos<>0 then s:=s+'clans '+Sgn(dpos)+' ';
      if dfuel<>0 then s:=s+'MC '+Sgn(dfuel)+' ';
      if dcargo<>0 then s:=s+'min. '+Sgn(dcargo)+' ';
      if ddam<>0 then s:=s+'struct. '+Sgn(ddam)+' ';
      if pr^.Cstat<>pa^.Cstat then s:=s+'happy '+Sgn(long(pr^.Cstat)-pa^.Cstat)+' ';
      if s='' then s:='as planned ';
      AddRow(2,p,score,ord_,s);
    end;
    for i:=1 to NRows-1 do
      for j:=i+1 to NRows do
        if Rows^[j].score>Rows^[i].score then
        begin tmp:=Rows^[i]; Rows^[i]:=Rows^[j]; Rows^[j]:=tmp end;
  end;

{ 4.1.64: the changes of the real turn against the turn before }
procedure BuildChanges (now,old:tdptr; first:int);
  var i,p,j : int;
      a,r : sptr;
      pa,pr : pptr;
      ma,mr : mptr;
      d,score : long;
      s : string;
      tmp : TRow;
  procedure Add (var s:string; const what:string; v:long);
    begin
      if v<>0 then s:=s+what+' '+Sgn(v)+' ';
    end;
  begin
    for i:=1 to NUM_SHIPS do
    begin
      a:=old^.ship[i]; r:=now^.ship[i];
      if (a<>nil) and ((a^.owner<>player) or (a^.when<>today-1)) then a:=nil;
      if (r<>nil) and ((r^.owner<>player) or (r^.when<>today)) then r:=nil;
      if (a=nil) and (r=nil) then Continue;
      if a=nil then begin AddRow(1,i,800,No,'new ship'); Continue end;
      if r=nil then begin AddRow(1,i,1000,No,'gone'); Continue end;
      s:='';
      d:=Round(Sqrt(Sqr(1.0*(r^.x-a^.x))+Sqr(1.0*(r^.y-a^.y))));
      if d<>0 then s:=s+'moved '+NStr0(d)+'ly ';
      score:=d;
      Add(s,'fuel',long(r^.fuel)-a^.fuel);        inc(score,Abs(long(r^.fuel)-a^.fuel));
      Add(s,'Tr',long(r^.T)-a^.T);                inc(score,Abs(long(r^.T)-a^.T));
      Add(s,'Du',long(r^.D)-a^.D);                inc(score,Abs(long(r^.D)-a^.D));
      Add(s,'Mo',long(r^.M)-a^.M);                inc(score,Abs(long(r^.M)-a^.M));
      Add(s,'sup',long(r^.Sup)-a^.Sup);           inc(score,Abs(long(r^.Sup)-a^.Sup));
      Add(s,'clans',long(r^.colonists)-a^.colonists); inc(score,Abs(long(r^.colonists)-a^.colonists));
      Add(s,'MC',long(r^.credits)-a^.credits);    inc(score,Abs(long(r^.credits)-a^.credits) div 10);
      if (r^.TFnum>=0) and (a^.TFnum>=0) then
      begin Add(s,IIFS(r^.bays>0,'ftr','torps'),long(r^.TFnum)-a^.TFnum); inc(score,Abs(long(r^.TFnum)-a^.TFnum)) end;
      Add(s,'damage',long(r^.damage)-a^.damage);  inc(score,Abs(long(r^.damage)-a^.damage)*5);
      Add(s,'crew',long(r^.crew)-a^.crew);        inc(score,Abs(long(r^.crew)-a^.crew) div 10);
      if s='' then Continue;
      AddRow(1,i,score,No,s);
    end;
    for p:=1 to NUM_PLANETS do
    begin
      pa:=old^.planet[p]; pr:=now^.planet[p];
      if (pa<>nil) and ((pa^.owner<>player) or (pa^.when<>today-1)) then pa:=nil;
      if (pr<>nil) and ((pr^.owner<>player) or (pr^.when<>today)) then pr:=nil;
      if (pa=nil) and (pr=nil) then Continue;
      if pa=nil then begin AddRow(2,p,800,No,'new planet'); Continue end;
      if pr=nil then begin AddRow(2,p,1000,No,'lost'); Continue end;
      s:='';
      Add(s,'clans',long(pr^.colonists)-pa^.colonists); score:=Abs(long(pr^.colonists)-pa^.colonists) div 10;
      Add(s,'MC',long(pr^.funds)-pa^.funds);      inc(score,Abs(long(pr^.funds)-pa^.funds) div 10);
      Add(s,'sup',long(pr^.supplies)-pa^.supplies); inc(score,Abs(long(pr^.supplies)-pa^.supplies) div 10);
      Add(s,'N',long(pr^.N)-pa^.N);               inc(score,Abs(long(pr^.N)-pa^.N) div 10);
      Add(s,'T',long(pr^.T)-pa^.T);               inc(score,Abs(long(pr^.T)-pa^.T) div 10);
      Add(s,'D',long(pr^.D)-pa^.D);               inc(score,Abs(long(pr^.D)-pa^.D) div 10);
      Add(s,'M',long(pr^.M)-pa^.M);               inc(score,Abs(long(pr^.M)-pa^.M) div 10);
      d:=long(pr^.mines)+pr^.factories+pr^.defense-(long(pa^.mines)+pa^.factories+pa^.defense);
      Add(s,'struct.',d);                         inc(score,Abs(d));
      Add(s,'happy',long(pr^.Cstat)-pa^.Cstat);   inc(score,Abs(long(pr^.Cstat)-pa^.Cstat)*2);
      if (pr^.natives>=0) and (pa^.natives>=0) then
      begin Add(s,'natives',long(pr^.natives)-pa^.natives); inc(score,Abs(long(pr^.natives)-pa^.natives) div 10) end;
      if s='' then Continue;
      AddRow(2,p,score,No,s);
    end;
    for i:=1 to NUM_MINES do
    begin
      ma:=old^.mines[i]; mr:=now^.mines[i];
      if (ma<>nil) and (ma^.when<>today-1) then ma:=nil;
      if (mr<>nil) and (mr^.when<>today) then mr:=nil;
      if (ma=nil) and (mr=nil) then Continue;
      if (ma<>nil) and (mr<>nil) and (ma^.owner<>mr^.owner) then ma:=nil;
      if ma=nil then
      begin
        if mr^.owner=player then AddRow(3,i,300,No,'new, '+NStr0(mr^.units)+' units')
        else AddRow(3,i,600,No,'new, '+NStr0(mr^.units)+' units ('+IIFS(mr^.web and 1=1,'web','mines')+')');
        Continue;
      end;
      if mr=nil then
      begin
        if old^.mines[i]^.owner=player then AddRow(3,i,300,No,'gone') else AddRow(3,i,100,No,'not seen any more');
        Continue;
      end;
      d:=mr^.units-ma^.units;
      if d=0 then Continue;
      AddRow(3,i,Abs(d) div 20,No,'units '+Sgn(d)+' ('+NStr0(mr^.units)+', r '+NStr0(Trunc(Sqrt(1.0*mr^.units)))+')');
    end;
    for i:=first to NRows-1 do
      for j:=i+1 to NRows do
        if Rows^[j].score>Rows^[i].score then
        begin tmp:=Rows^[i]; Rows^[i]:=Rows^[j]; Rows^[j]:=tmp end;
  end;

procedure DoTakeover (all:boolean);
  var i : int;
  begin
    New(SelS); New(SelP);
    FillChar(SelS^,SizeOf(TBoolS),0);
    FillChar(SelP^,SizeOf(TBoolP),0);
    for i:=1 to NRows do
      if (all or Rows^[i].sel) and Rows^[i].orders then                {4.1.64: only plan rows}
        if Rows^[i].kind=1 then SelS^[Rows^[i].id]:=Yes else if Rows^[i].kind=2 then SelP^[Rows^[i].id]:=Yes;
    UseSel:=not all;
    Takeover:=Yes;
    SimLogN:=0;
    SimTookS:=0; SimTookP:=0;
    ApplyOrders(PV.S,PV.E,TEnd^.data,today);
    Takeover:=No; UseSel:=No;
    Dispose(SelS); Dispose(SelP); SelS:=nil; SelP:=nil;
    SimDirty:=1;
  end;

procedure SimComparePage (auto:boolean);
  const Y0 = 40; LH = 10; NV = 40;
  var top,cur,i,n : int;
      k : word;
      done,took : boolean;
      s : string;
      nowD,oldD : tdptr;              {4.1.64: the changes since the turn before}
      tp : tptr;
      plan : boolean;
      nplan : int;
  procedure KeyHelp (x,y:int; const k,t:string);
    begin
      SetColor(Yellow);
      OutTextXY(x,y,k);
      SetColor(LightGray);
      OutTextXY(x+(Length(k)+1)*8,y,'- '+t);
    end;
  procedure Draw;
    var i,y : int;
    begin
      Clear(0,0,639,479);
      SetColor(White);
      if plan then
      begin
        OutTextXY(0,0,'S I M U L A T I O N   turn '+NStr0(today)+' - the plan of turn '+NStr0(today-1));
        SetColor(LightGray);
        OutTextXY(0,14,'Plan against the real turn, then the changes since turn '+NStr0(today-1)+'. [x] = take over.');
        SetColor(DarkGray);
        OutTextXY(0,26,'    object                             difference to the plan');
      end
      else begin
        OutTextXY(0,0,'C H A N G E S   turn '+NStr0(today)+' against turn '+NStr0(today-1));
        SetColor(LightGray);
        OutTextXY(0,14,'No plan of the turn before - the changes, the largest first.');
        SetColor(DarkGray);
        OutTextXY(0,26,'    object                             change since the turn before');
      end;
      for i:=0 to NV-1 do
      begin
        if top+i>NRows then Break;
        y:=Y0+i*LH;
        with Rows^[top+i] do
        if kind=0 then
        begin                                     {4.1.64: the line between plan and changes}
          if top+i=cur then begin SetFillStyle(SolidFill,Blue); Bar(0,y-1,639,y+8) end;
          SetColor(DarkGray);
          Line(0,y+4,30,y+4); Line(40+Length(txt)*8,y+4,639,y+4);
          SetColor(LightGray);
          OutTextXY(36,y,txt);
        end
        else
        begin
          if top+i=cur then
          begin
            SetFillStyle(SolidFill,Blue);
            Bar(0,y-1,639,y+8);
          end;
          if orders then
          begin
            SetColor(Yellow);
            if sel then OutTextXY(0,y,'[x]') else OutTextXY(0,y,'[ ]');
          end;
          SetColor(IIF(kind=1,LightCyan,IIF(kind=2,LightGreen,LightMagenta)));
          if kind=1 then s:='Ship '+NStr0(id)+' '+ShipName(nowD^.ship[id])
          else if kind=2 then s:='Planet '+NStr0(id)+' '+PlName(id)
          else s:='Mines '+NStr0(id);
          if (kind=1) and (s='Ship '+NStr0(id)+' ') and plan and (PV.S^.ship[id]<>nil) then
            s:=s+ShipName(PV.S^.ship[id]);
          if (kind=1) and (s='Ship '+NStr0(id)+' ') and (oldD<>nil) then
            s:=s+ShipName(oldD^.ship[id]);
          OutTextXY(4*8,y,Copy(s,1,30));
          if top+i>nplan then SetColor(IIF(score>=600,LightRed,IIF(score>=100,Yellow,LightGray)))   {4.1.64: changes}
          else SetColor(IIF(score>=100,LightRed,IIF(score>=20,Yellow,LightGray)));
          OutTextXY(35*8,y,Copy(txt,1,45));
        end;
      end;
      if NRows=0 then
      begin
        SetColor(LightGreen);
        if plan then OutTextXY(4*8,Y0,'Everything as planned, no orders to take over.')
        else OutTextXY(4*8,Y0,'No changes.');
      end;
      if plan then
      begin
        KeyHelp(0,456,'Space','select');
        KeyHelp(16*8,456,'A','take all');
        KeyHelp(30*8,456,'T','take the selected');
        KeyHelp(56*8,456,'N/Esc','nothing');
      end
      else KeyHelp(0,456,'Esc','back');
      KeyHelp(0,468,'Up/Down PgUp/PgDn','move');
      KeyHelp(30*8,468,'Enter','go to it');
      KeyHelp(52*8,468,'F1','help');
    end;
  procedure ShowLog;
    var i : int;
    begin
      Clear(0,0,639,479);
      SetColor(White);
      OutTextXY(0,0,'S I M U L A T I O N   -   orders taken over');
      SetColor(LightGray);
      OutTextXY(0,14,'Orders of '+NStr0(SimTookS)+IIFS(SimTookS=1,' ship',' ships')+' and '+
                     NStr0(SimTookP)+IIFS(SimTookP=1,' planet',' planets')+' taken over.');
      if SimLogN=0 then OutTextXY(0,24,'Everything as planned.')
      else OutTextXY(0,24,'What did not fit any more was adapted:');
      SetColor(Yellow);
      for i:=1 to Min(SimLogN,40) do OutTextXY(0,32+i*10,SimLog[i]);
      if SimLogN>40 then OutTextXY(0,32+41*10,'... and '+NStr0(SimLogN-40)+' more');
      SetColor(LightGray);
      OutTextXY(0,468,'Save with F2 as always. Any key ...');
      ReadKey;
    end;
  begin
    if SimActive then begin SimKey(0) end;
    plan:=PVHave and (PV.S<>nil) and (PV.E<>nil) and (RealStart<>nil);
    if plan then nowD:=RealStart else nowD:=TEnd^.data;
    oldD:=nil;
    tp:=TSearch(today-1);
    if (tp<>nil) and ((tp^.data<>nil) or LoadTurnData(tp)) then oldD:=tp^.data;
    if (not plan) and (oldD=nil) then
    begin
      if not auto then
      begin
        Clear(0,468,479,479);
        SetColor(LightRed);
        OutTextXY(0,468,'No turn before to compare with.');
        ReadKey;
        Clear(0,468,479,479);
      end;
      Exit;
    end;
    MouseOff;
    SetViewPort(0,0,639,479,ClipOn);
    New(Rows);
    NRows:=0;
    if plan then BuildRows;
    nplan:=NRows;
    if oldD<>nil then
    begin
      if plan then AddRow(0,0,0,No,'changes since turn '+NStr0(today-1));
      BuildChanges(nowD,oldD,NRows+1);
    end;
    top:=1; cur:=1; done:=No; took:=No;
    repeat
      if cur<top then top:=cur;
      if cur>top+NV-1 then top:=cur-NV+1;
      Draw;
      k:=ReadKey;
      case k of
        $4800 : if cur>1 then dec(cur);
        $5000 : if cur<NRows then inc(cur);
        $4900 : cur:=Max(1,cur-NV);
        $5100 : cur:=Max(1,Min(NRows,cur+NV));
        ord(' '): if (NRows>0) and Rows^[cur].orders then
                  begin
                    Rows^[cur].sel:=not Rows^[cur].sel;
                    if cur<NRows then inc(cur);
                  end;
        ord('a'),ord('A') : if plan then begin DoTakeover(Yes); took:=Yes; done:=Yes end;
        ord('t'),ord('T') : if plan then
             begin
               n:=0;
               for i:=1 to NRows do if Rows^[i].sel and Rows^[i].orders then inc(n);
               if n>0 then begin DoTakeover(No); took:=Yes end;
               done:=Yes;
             end;
        13 : if NRows>0 then                      {4.1.64: to the object}
             with Rows^[cur] do
               if (kind=1) and (TEnd^.data^.ship[id]<>nil) then begin force:=id or LockS; ForceKey:=13; done:=Yes end
               else if (kind=2) and (TEnd^.data^.planet[id]<>nil) then begin force:=id or LockP; ForceKey:=13; done:=Yes end
               else if (kind=3) and (TEnd^.data^.mines[id]<>nil) then begin force:=id or LockM; ForceKey:=13; done:=Yes end;
        ord('n'),ord('N'),27 : done:=Yes;
        $3B00 : begin i:=helpscr; helpscr:=HelpSimPage; ClearDevice; Help; helpscr:=i; ClearDevice; Draw end;   {4.1.63}
      end;
    until done;
    if took then ShowLog;
    Dispose(Rows);
    ClearDevice;
    DrawRightScreen;
    ch:=2;
    MouseOn;
  end;

{ --------------------------------------------------------------------- }

procedure DrawStartHint;               {4.1.66}
  begin
    if StartHint=0 then Exit;
    SetViewPort(0,0,639,479,ClipOn);
    SetColor(Yellow);                      {4.1.67: centred, below the credits}
    if StartHint=1 then OutTextXY(MX0+(640-MX0-15*8) div 2,26*8+138,'Sim plan: Alt-S')
    else OutTextXY(MX0+(640-MX0-14*8) div 2,26*8+138,'Changes: Alt-S');
  end;

{ 4.1.68: planets.nu says the game is finished, the win condition "all
  planets" is reached, or (every host) all the others have neither planets
  nor ships left while they had some at the start: the final standings,
  with a cup for the winner }
function GameOverScreen : boolean;
  var r,i,j,n,np,cx,cy,y : int;
      pl,sh,ml : array [1..11] of longint;
      ord_ : array [1..11] of int;
      alive : array [1..11] of boolean;
      won,over,others : boolean;
      s,t : string;
      kk : word;
  function Pad (const a:string; w:int) : string;
    var b : string;
    begin b:=a; while Length(b)<w do b:=b+' '; Pad:=b end;
  function Win (r:int) : int;            { the winners of planets.nu first }
    begin
      Win:=0;
      if Addon.NU and (NuWinners<>'') and (Pos(','+NStr0(r)+',',NuWinners)>0) then Win:=1;
    end;
  function LPad (const a:string; w:int) : string;
    var b : string;
    begin b:=a; while Length(b)<w do b:=' '+b; LPad:=b end;
  begin
    GameOverScreen:=No;
    if (TTurn=nil) or (TRoot=nil) or (player<1) or (player>11) then Exit;
    for r:=1 to 11 do
    begin
      if Addon.NU and NuHasScore then
      begin
        pl[r]:=NuScore[r,1]; sh[r]:=NuScore[r,3]+NuScore[r,4]; ml[r]:=NuScore[r,5];
      end
      else begin
        pl[r]:=TTurn^.score[r][1]; sh[r]:=TTurn^.score[r][2]+TTurn^.score[r][3]; ml[r]:=0;
      end;
      alive[r]:=(TRoot^.score[r][1]>0) or (pl[r]>0) or (sh[r]>0);
    end;
    over:=No;
    if Addon.NU and NuInfo then
    begin
      if NuStatus=3 then over:=Yes;
      np:=NuSetInt('numplanets');
      if (NuWinCond=5) and (np>0) and (pl[player]>=np) then over:=Yes;
    end;
    others:=No;
    for r:=1 to 11 do
      if (r<>player) and (TRoot^.score[r][1]>0) then others:=Yes;
    if others and ((pl[player]>0) or (sh[player]>0)) then
    begin
      j:=0;
      for r:=1 to 11 do
        if (r<>player) and ((pl[r]>0) or (sh[r]>0)) then inc(j);
      if j=0 then over:=Yes;
    end;
    if not over then Exit;
    n:=0;
    for r:=1 to 11 do
      if alive[r] then begin inc(n); ord_[n]:=r end;
    for i:=1 to n-1 do
      for j:=i+1 to n do
        if (Win(ord_[j])>Win(ord_[i])) or ((Win(ord_[j])=Win(ord_[i])) and
           ((pl[ord_[j]]>pl[ord_[i]]) or ((pl[ord_[j]]=pl[ord_[i]]) and
           (ml[ord_[j]]+sh[ord_[j]]>ml[ord_[i]]+sh[ord_[i]])))) then
        begin r:=ord_[i]; ord_[i]:=ord_[j]; ord_[j]:=r end;
    if Addon.NU and (NuWinners<>'') then won:=Pos(','+NStr0(player)+',',NuWinners)>0
    else won:=(n>0) and (ord_[1]=player);
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,0,639,479);
    cx:=320; cy:=24;
    if won then
    begin                                   { the cup: bowl, handles, stem, foot, laurel }
      SetColor(Yellow);
      Ellipse(cx,cy+6,0,360,44,7);
      Line(cx-44,cy+6,cx-36,cy+50); Line(cx+44,cy+6,cx+36,cy+50);
      Ellipse(cx,cy+50,180,360,36,26);
      Ellipse(cx-44,cy+26,90,270,14,16);
      Ellipse(cx+44,cy+26,270,360,14,16); Ellipse(cx+44,cy+26,0,90,14,16);
      Line(cx-6,cy+76,cx-6,cy+96); Line(cx+6,cy+76,cx+6,cy+96);
      Line(cx-26,cy+96,cx+26,cy+96); Line(cx-30,cy+108,cx+30,cy+108);
      Line(cx-26,cy+96,cx-30,cy+108); Line(cx+26,cy+96,cx+30,cy+108);
      SetFillStyle(SolidFill,Yellow);
      FloodFill(cx,cy+40,Yellow);
      SetColor(Green);
      for i:=0 to 5 do
      begin
        Ellipse(cx-74-i*3,cy+90-i*16,0,360,7,4);
        Ellipse(cx+74+i*3,cy+90-i*16,0,360,7,4);
      end;
      SetColor(LightGreen);
      Arc(cx-20,cy+60,110,230,80);
      Arc(cx+20,cy+60,310,360,80); Arc(cx+20,cy+60,0,70,80);
    end;
    SetTextStyle(DefaultFont,HorizDir,3);
    if won then begin SetColor(Yellow); t:='VICTORY IS YOURS!' end
    else begin SetColor(LightRed); t:='GAME OVER' end;
    OutTextXY(cx-Length(t)*12,150,t);
    SetTextStyle(DefaultFont,HorizDir,1);
    SetColor(White);
    if won then t:='Congratulations - you have won this game!'
    else begin
      s:=RaceName[ord_[1]]; Trim(s);
      t:='The winner: '+s;
    end;
    OutTextXY(cx-Length(t)*4,188,t);
    SetColor(LightGray);
    t:='Turn '+NStr0(TTurn^.turn)+' - final standings';
    OutTextXY(cx-Length(t)*4,202,t);
    y:=230;
    SetColor(Cyan);
    if Addon.NU and NuHasScore then t:=Pad('Rank',6)+Pad('Race',22)+LPad('Planets',8)+LPad('Military',12)
    else t:=Pad('Rank',6)+Pad('Race',22)+LPad('Planets',8)+LPad('Ships',12);
    OutTextXY(cx-24*8,y,t);
    Line(cx-24*8,y+10,cx+24*8,y+10);
    for i:=1 to n do
    begin
      r:=ord_[i];
      y:=y+16;
      if y>440 then Break;
      if r=player then SetColor(White) else SetColor(LightGray);
      s:=RaceName[r]; Trim(s);
      if Addon.NU and NuHasScore then t:=Pad(NStr0(i),6)+Pad(Copy(s,1,21),22)+LPad(NStr0(pl[r]),8)+LPad(NStr0(ml[r]),12)
      else t:=Pad(NStr0(i),6)+Pad(Copy(s,1,21),22)+LPad(NStr0(pl[r]),8)+LPad(NStr0(sh[r]),12);
      OutTextXY(cx-24*8,y,t);
    end;
    SetColor(DarkGray);
    t:='Press any key';
    OutTextXY(cx-Length(t)*4,462,t);
    kk:=ReadKey;
    Clear(0,0,639,479);
    DrawRightScreen;
    DrawMap(Yes);
    GameOverScreen:=Yes;
  end;

function SimStart : boolean;
  var n,dirty,k : int;
      arr : array [1..SimMax] of TSimT;
      havecur : boolean;
  begin
    SimStart:=No;
    SimReady:=No;
    SimN:=0; SimDirty:=1; PVHave:=No;
    FillChar(ST,SizeOf(ST),0);
    FillChar(PV,SizeOf(PV),0);
    if (TEnd=nil) or (TEnd^.data=nil) or Batch then Exit;
    SimLeaveHook:=SimLeaveNow;
    SimSaveHook:=SimSaveNow;
    SimBDisHook:=SimBDis;
    SimDrawHook:=SimDrawMap;
    SimT0:=today;
    RealData:=TEnd^.data;
    RealHash:=HashTD(RealData) xor $5A5A;    { compute at the first + }
    SimReady:=Yes;
    havecur:=FileThere(SimFileName(SimT0));
    if havecur then
    begin
      LoadDB(SimT0,ST,SimMax,SimN,SimDirty);
      SimDirty:=1;           { the real turn may have changed since }
    end;
    if havecur then
    begin
      if not FileThere(SimFileName(SimT0-1)) then Exit;
    end
    else if not FileThere(SimFileName(SimT0-1)) then
    begin                                       {4.1.66: only the hint in the start screen}
      if TSearch(today-1)<>nil then StartHint:=2;
      Exit;
    end;
    if TSearch(today-1)<>nil then StartHint:=2;
    FillChar(arr,SizeOf(arr),0);
    if not LoadDB(SimT0-1,arr,SimMax,n,dirty) then Exit;
    if n<1 then Exit;
    PV:=arr[1];
    PVHave:=Yes;
    if not havecur then StartHint:=1;
    RealStart:=CopyTD(TEnd^.data);
    if havecur then
    begin
      for k:=2 to n do begin FreeTD(arr[k].S); FreeTD(arr[k].E); FreeRisk(arr[k].R) end;
      Exit;
    end;
    { the new simulation takes the orders of the old one }
    for k:=2 to n do ST[k-1]:=arr[k];
    SimN:=n-1;
    SimDirty:=1;
    SimStart:=Yes;                             {4.1.66: the page waits for Alt-S}
    SaveDB(SimT0,SimN,1,ST);
    if SimN=0 then SaveDB(SimT0,0,1,ST);
  end;

end.
