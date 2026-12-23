{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{
*******************************************************************
* VPA 2 - Main Part Display
*
* $Id: vpa2.pas,v 1.100 2016/06/25 05:20:07 sfplanets Exp $
*
*
*******************************************************************
}

{$I switches.inc}
Unit    VPA2;           (* VPA Main Part - Display *)
{DEFINE DEBUG}  (* include TurnsInMemory *)

Interface

uses TPCompat,    AuxF,VPAData,Building;

const   ListY   = 362;
        BL1     = 208;
        BL2     = 312;
        CY0     = 256;
        DistanceDigits = 1;

const   dline   : boolean = Off;
        radius0 : int = 0;
        ShowMassDiff : boolean = On;

var     ObjN,PlanN,ShipN: int;
        ObjL0,Obj0      : int;
        dlx,dly         : int;

procedure DrawMap (clr:boolean);
function  GoToShipXY (var h:sptr; x,y,k:int) : int;   { find k-th ship at (x,y), return ID or LockS }
function  GoToShipXYSorted (var h:sptr; x,y,k:int) : int;
procedure MouseMove;
function  NuWebColor (r:int) : byte;     {4.1.80: Alt-D, protection from the webs of Crystal player r}
function  WebAltE : boolean;    {4.1.57: Alt-E in a web or a mine field; No = escape points}
procedure DrawWLine (x1,y1,x2,y2:int; FindMin:boolean);
procedure DrawWCircle (x,y,r:int);
function  StellarWarning (sh:sptr; var fatal:boolean) : string;   {4.1.1}
function  StellarFatal (sh:sptr) : boolean;
function  StellarRadiation (sh:sptr) : long;     {4.1.14: crew and clans the radiation of star clusters kills on the course}
function  StellarNoMines (sh:sptr) : boolean;    {4.1.14: lays mines where none can lie}
function  WormCheck (sh:sptr; var k:int) : int;  {4.1.14: 0 no wormhole mission, 1 fine, 2 no entry at the destination, 3 unstable}
procedure DrawWXCircle (x,y,r:int);
procedure DrawMark (x,y:int; c:byte; t:MarkType);       { XREF to VPA 3 }
procedure DrawPath;
procedure SayMoving;

{ procedure PlanetInfo; -> Moved to VPA4.PAS due to too lang segment-code}
{ procedure BaseInfo; -> Moved to VPA4.PAS }

procedure ShipInfo;
function  ForeignLoad : boolean;      {4.1.84}
procedure MineInfo;
procedure InitObjList;
procedure ObjList;
function  CheckClone (baseId:int) : int;
function  ShipNumXY (h:sptr; x,y:int) : word;
{moved to interface section for ExtFeat}
procedure GetObjectCoord (obj:int; var lx,ly:int);
procedure CenterMap (x,y:int; forced:boolean);
procedure Zoom (k:byte);
procedure LockDistTarget (xx,yy:int);
{ function  NewShipControler(sid:int):int; }
procedure ResetMouseAndVideo;

procedure Main;

Implementation

uses    UtilExt, {4.1.73: A3}
        NuGame, {4.0.29}
        Simul,  {4.1.48}
        Manager, {4.1.82}
        ptcgraph,Screen,Mouse,StrF,Keyboard,VPA3,
{$IFDEF TASKS}
        Tasks,
{$ENDIF}
        UtilFmt,Plansim,ExtFeat,Ini,config,VPA4
{$IFDEF VPACC},
        PHostM,VPACC,Hullfunc
{$ENDIF};

(*moved Var-defs VPADATA.PAS
var     mt0,mt1         : longint;
        MineN,IonN,WormN,UfoN,MarkN   : int;
        BL0             : int;
        bOver           : boolean;
        AllH,eAllH,hOver: boolean;
        ScanH           : int;
        lsxy            : array [1..2,1..2] of int;
        dlship          : SRec;
{       dlf0            : long;
        dlw,dlc         : byte;}
        dlf             : long;
        dlt             : int;
        dlc             : byte;
        mEv0            : word;

const   iBeam : int = 10;


var     DScolorR: byte;
        DScolorO: byte;
        DScolorT: byte;
        DSwm    : byte;
const   DSdrawn : boolean = No;
        SRdrawn : boolean = No;
        forceDL : boolean = No;
var     SRradius: word;

const
        ShipSortTablePtr      : ^ShipSortArray = nil;
var
        ShipSortTableIndex    : word;
        ShipSortTableLock     : boolean;
moved to PADATA.PAS*)

procedure DrawDistLine;
  var   vp      : ViewPortType;
        p0      : int;
  begin
    MouseOff;
    GetViewSettings(vp);
    SetViewPort(0,0,479,479,ClipOn);
    SetLineStyle(DashedLn,0,NormWidth);
    SetColor(cmDist);
    p0:=GetPixel(lsxy[1,1],lsxy[1,2]);
    SetWriteMode(XORPut);
    Line(lsxy[1,1],lsxy[1,2],lsxy[2,1],lsxy[2,2]);
    SetWriteMode(NormalPut);
    PutPixel(lsxy[1,1],lsxy[1,2],p0);
    SetViewPort(vp.x1,vp.y1,vp.x2,vp.y2,vp.clip);
    MouseOn;
    dline:=not dline;
  end;

procedure DrawDistLock;
  var   xx,yy   : int;
  begin
    if distlock<0 then Exit;
    MouseOff;
    Abs2Scr(dlx,dly,xx,yy);
    if xx<476 then PutImage(xx-4,yy-4,BrownC^,XORPut);
    MouseOn;
  end;

procedure DrawWLine (x1,y1,x2,y2:int; FindMin:boolean);
  procedure DrawLine (x1,y1,x2,y2:int);
    var p1,p2   : byte;
        outta   : boolean;
    begin
      outta:=No; {PORT: the clipping test here was computed but never used}
      {if outta then Exit;}
      p1:=GetPixel(x1,y1); p2:=GetPixel(x2,y2);
      Line(x1,y1,x2,y2);
      PutPixel(x1,y1,p1); PutPixel(x2,y2,p2);
    end;
  begin
    if MapWrap and FindMin then
    begin
      if long(Abs(x2-x1))>MapSSize div 2 then dec(x2,MapSSize*Sign(x2-x1));
      if long(Abs(y2-y1))>MapSSize div 2 then dec(y2,MapSSize*Sign(y2-y1));
    end;
    DrawLine(x1,y1,x2,y2);
    if MapWrap  then
    begin
      if (x1<0) or (x2<0) then DrawLine(x1+MapSSize,y1,x2+MapSSize,y2)
      else if (x1>479) or (x2>479) then DrawLine(x1-MapSSize,y1,x2-MapSSize,y2);
      if (y1<0) or (y2<0) then DrawLine(x1,y1+MapSSize,x2,y2+MapSSize)
      else if (y1>479) or (y2>479) then DrawLine(x1,y1-MapSSize,x2,y2-MapSSize);

      if ((y1<0) or (y2<0))and((x1<0) or (x2<0)) then DrawLine(x1+MapSSize,y1+MapSSize,x2+MapSSize,y2+MapSSize);
      if ((y1>479) or (y2>479))and((x1>479) or (x2>MapSSize)) then DrawLine(x1-MapSSize,y1-MapSSize,x2-MapSSize,y2-MapSSize);
      if ((y1<0) or (y2<0))and((x1>479) or (x2>479)) then DrawLine(x1-MapSSize,y1+MapSSize,x2-MapSSize,y2+MapSSize);
      if ((y1>479) or (y2>479))and((x1<0) or (x2<0)) then DrawLine(x1+MapSSize,y1-MapSSize,x2+MapSSize,y2-MapSSize);
    end;
  end;

procedure DrawCircle (x,y,r:int);
  var   x1,y1   : int;
  begin
    if (x<-r) or (x>479+r) or (y<-r) or (y>479+r) then Exit; {completely outside}
    x1:=x-IIF(x<240,479,0);
    y1:=y-IIF(y<240,479,0);
    if long(r)*r>long(x1)*x1+long(y1)*y1 then Exit;     {completely inside}
    Circle(x,y,r);
  end;

procedure DrawWCircle (x,y,r:int);
  var   xw,yw   : boolean;
  begin
    DrawCircle(x,y,r);
    if MapWrap and (ratioN=1) then
    begin
      xw:=(x-r<0) or (x+r>479);
      yw:=(y-r<0) or (y+r>479);
      if xw then DrawCircle(x-Sign(x-r)*480,y,r);
      if yw then DrawCircle(x,y-Sign(y-r)*480,r);
      if xw and yw then DrawCircle(x-Sign(x-r)*480,y-Sign(y-r)*480,r);
    end;
  end;

{ 4.0.29: planets.nu, crystalwebimmunity = 0 (classic rule): a Crystal player
  is immune to all web mines; 2 (standard since 2021): only to his own }
{ 4.1.3, after the planets.nu client: 0 immune to all webs, 1 immune to the
  webs of non-Crystal players, 2 immune only to the own webs }
{ 4.1.78: the web owner's level towards us, from the setting webdiplomacylevel on
  (0 = Safe Passage, 100 = never), protects every race (client MoveShip) }
function NuWebLevel (webowner,need:int) : boolean;
  begin
    if need<=0 then need:=2;
    NuWebLevel:=ADDON.NU and (webowner>=1) and (webowner<=12) and NuRel[webowner].known and
                (NuRel[webowner].lfrom>=need);
  end;

function NuWebImmune (webowner:int) : boolean;
  var lv : int;
  begin
    NuWebImmune:=NuWebLevel(webowner,NuSetInt('webdiplomacylevel'));    {4.1.78: was No}
    if (not ADDON.NU) or (Race[player]<>7) then Exit;
    lv:=NuSetInt('crystalwebimmunity');
    if lv=0 then NuWebImmune:=Yes
    else if (lv=1) and (webowner>=1) and (webowner<=NUM_RACES) then NuWebImmune:=(Race[webowner]<>7);
  end;

{ 4.1.78: hull 110 (Sapphire) is free of webs unless the setting sapphirenowebimmunity is on }
function NuSapphire (h:sptr) : boolean;
  begin
    NuSapphire:=ADDON.NU and (h<>nil) and (NuHullOf(h^.hull)=110) and not NuSetOn('sapphirenowebimmunity');
  end;

{ 4.1.78: ship h cannot hit a web: a Sapphire or the ship that tows one }
function NuWebFree (h:sptr) : boolean;
  var m : int;
  begin
    NuWebFree:=NuSapphire(h);
    if (not ADDON.NU) or (h=nil) then Exit;
    m:=h^.mission; if m>=900 then dec(m,900);
    if (m=7) and (h^.tow_ship>=1) and (h^.tow_ship<=NUM_SHIPS) then
      if NuSapphire(TTurn^.data^.ship[h^.tow_ship]) then NuWebFree:=Yes;
  end;

{ 4.1.80: the web owner's level towards us is enough for no drain (was in NuNoDrain) }
function NuDrainLevel (webowner:int) : boolean;
  var lv : int;
  begin
    lv:=NuSetInt('webdraindiplomacylevel');
    NuDrainLevel:=NuWebImmune(webowner) or ((lv>0) and NuWebLevel(webowner,lv));
  end;

{ 4.1.80: the webs of player r for us: green = no hit and no drain, yellow = hits but no
  drain, red = hits and drain, white = relation or settings not known }
function NuWebColor (r:int) : byte;
  begin
    NuWebColor:=White;
    if not (ADDON.NU and NuInfo) or (r<1) or (r>12) then Exit;
    if not NuRel[r].known or (NuSet('webdiplomacylevel')='') then Exit;
    if (Race[player]=7) and (NuSet('crystalwebimmunity')='') then Exit;
    if NuWebImmune(r) then NuWebColor:=LightGreen
    else if NuSet('webdraindiplomacylevel')='' then Exit
    else if NuDrainLevel(r) then NuWebColor:=Yellow
    else NuWebColor:=LightRed;
  end;

{ 4.1.78: no web drain for ship h: immune to the web, the level of the setting
  webdraindiplomacylevel (0 = as the web immunity), or a Sapphire at its place }
function NuNoDrain (h:sptr; webowner:int) : boolean;
  var i    : int;
      o    : sptr;
  begin
    NuNoDrain:=Yes;
    if NuDrainLevel(webowner) then Exit;       {4.1.80: own function}
    for i:=1 to NUM_SHIPS do
    begin
      o:=TTurn^.data^.ship[i];
      if NuSapphire(o) then
        if (o^.when=turn) and (o^.x=h^.x) and (o^.y=h^.y) then Exit;
    end;
    NuNoDrain:=No;
  end;

{ 4.1.78: mine field n is a web without a friendly code (setting nowebfriendlycodes) }
function NuWebNoFC (n:int) : boolean;
  begin
    NuWebNoFC:=ADDON.NU and (TTurn^.data^.mines[n]^.web and 1=1) and NuSetOn('nowebfriendlycodes');
  end;

{ 4.1.55: web sweep points the ship really reaches.  The ring of sweep points
  (DrawWebSweetSpots) belongs to the web as it is now.  A ship that arrives
  in k turns finds it after k more host runs, each one decaying the web
  (DecayMineUnits): the ring is then smaller, and a point of the ring of
  today lies outside - the ship is not in the web and sweeps nothing (the
  miss seen in a game).  So every point is checked against the web
  of its own arrival turn: there the ship must stand outside the circle
  (no hit after the movement) and still in the web (it sweeps at the start
  of the next host run). }
var   WebPX, WebPY : array [1..4000] of int;
      WebPA        : array [1..4000] of single;
      WebPN        : int;
      WebChoosing  : boolean;   { 4.1.57: the chooser runs - DrawMap leaves out the green points }

function WebUsable (i:int) : boolean;
  begin
    WebUsable:=No;
    if (i<1) or (i>NUM_MINES) then Exit;
    with TTurn^.data^ do
      if mines[i]<>nil then
        WebUsable:=(mines[i]^.web and 1=1) and (mines[i]^.when=turn) and (mines[i]^.owner<>player) and
                   (mines[i]^.units>0) and not NuWebImmune(mines[i]^.owner);
  end;

{ host runs until a ship at warp w covers dx,dy (at least 1) }
function WebTurns (h:sptr; w,dx,dy:int) : int;
  var tr : long;
      d  : double;
      k  : long;
  begin
    if (w<1) or (w>9) then w:=9;
    tr:=long(w)*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    d:=Sqrt(1.0*dx*dx+1.0*dy*dy);
    k:=Trunc((d+tr-0.001)/tr);
    if k<1 then k:=1;
    if k>60 then k:=60;
    WebTurns:=k;
  end;

function WebUnitsAfter (u:long; k:int) : long;
  begin
    while (k>0) and (u>0) do begin u:=DecayMineUnits(u,Yes); dec(k) end;
    WebUnitsAfter:=u;
  end;

function OnWebRing (cx,cy,px,py:int; u:long) : boolean;
  var d2,r1 : long;
  begin
    OnWebRing:=No;
    if u<=0 then Exit;
    d2:=long(px-cx)*(px-cx)+long(py-cy)*(py-cy);
    r1:=Trunc(Sqrt(u))+1;
    OnWebRing:=(d2>u) and (d2<r1*r1);
  end;

{ the web whose ring (of the arrival turn) passes nearest to tx,ty, at most
  rad ly from it; 0 = none }
function WebNear (h:sptr; w,tx,ty,rad:int) : int;
  var i,k,best : int;
      d,bd,ra  : double;
      u        : long;
  begin
    WebNear:=0;
    if not ADDON.NU then Exit;
    bd:=1e9; best:=0;
    for i:=1 to NUM_MINES do
      if WebUsable(i) then
        with TTurn^.data^.mines[i]^ do
        begin
          k:=WebTurns(h,w,tx-h^.x,ty-h^.y);
          u:=WebUnitsAfter(units,k);
          if u<=0 then Continue;
          ra:=Sqrt(1.0*u)+0.5;
          d:=Abs(Sqrt(1.0*Sqr(1.0*tx-x)+Sqr(1.0*ty-y))-ra);
          if (d<=rad) and (d<bd) then begin bd:=d; best:=i end;
        end;
    WebNear:=best;
  end;

{ 4.1.58: radius of a field of u0 units after j host runs (j decays) }
function FieldR (u0:long; j:int; web:boolean) : double;
  begin
    while (j>0) and (u0>0) do begin u0:=DecayMineUnits(u0,web); dec(j) end;
    if u0<0 then u0:=0;
    FieldR:=Sqrt(1.0*u0);
  end;

{ 4.1.58: point px,py where a ship arriving in host run k sweeps the field
  (units u0 now, centre cx,cy) without a hit: outside the circle of run k
  (pre-decay = units after k-1 decays), less than range ly outside the
  circle of run k+1 (units after k decays) }
function SweepSpot (cx,cy,px,py:int; u0:long; k:int; web:boolean; range:double) : boolean;
  var d,rk : double;
  begin
    d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
    rk:=FieldR(u0,k,web);
    SweepSpot:=(rk>0) and (d>FieldR(u0,k-1,web)) and (d-rk<range);
  end;

{ 4.1.58: a foreign mine field seen this turn (a web only where the race is
  caught in webs) }
function FieldFoe (i:int) : boolean;
  begin
    FieldFoe:=No;
    if (i<1) or (i>NUM_MINES) then Exit;
    with TTurn^.data^ do
      if mines[i]<>nil then
        with mines[i]^ do
          if (when=turn) and (owner<>player) and (units>0) then
            if web and 1=1 then FieldFoe:=not NuWebImmune(owner)
            else FieldFoe:=Yes;
  end;

function FieldIsWeb (i:int) : boolean;
  begin
    FieldIsWeb:=(TTurn^.data^.mines[i]^.web and 1=1);
  end;

{ the distance outside the field from which it is swept: web 1 ly (the
  square of the ship touches the circle), mines the sweep range }
function FieldRange (i:int) : double;
  begin
    if FieldIsWeb(i) then FieldRange:=1.0 else FieldRange:=SweepRange;
  end;

{ 4.1.81: planets.nu client SweepMines: nobody sweeps the mines or webs of a player to whom
  he gives Safe Passage or more himself }
function FieldSpared (i:int) : boolean;
  var o : int;
  begin
    o:=TTurn^.data^.mines[i]^.owner;
    FieldSpared:=ADDON.NU and (o>=1) and (o<=12) and NuRel[o].known and (NuRel[o].lto>=2);
  end;

{ 4.1.79: planets.nu client MoveShip/SafePassage: normal mines of a player whose level towards
  us is Safe Passage or higher do not hit us.  Only for the course; FieldFoe (sweeping) is as before }
function FieldSafe (i:int) : boolean;
  begin
    FieldSafe:=ADDON.NU and not FieldIsWeb(i) and NuWebLevel(TTurn^.data^.mines[i]^.owner,2);
  end;

function FieldName (i:int) : string;
  begin
    if FieldIsWeb(i) then FieldName:='W'+NStr0(i) else FieldName:='M'+NStr0(i);
  end;

{ 4.1.58: the straight course of ship h at warp w to px,py touches a foreign
  mine field (each host run's stretch against that run's pre-decay circle):
  a web would stop the ship, mines may hit it; 0 = free, else the field }
{ 4.1.61: what the own ships on Mine Sweep near field i (in its sweep range
  now) take from it per host run; set by CalcOwnSweep }
var   OwnSw     : array [1..NUM_MINES] of long;
      CourseRun : int;                  { host run in which CourseFieldX met the field }

procedure CalcOwnSweep;
  var i,j,mi : int;     {4.1.63: no "with ship^" here - a local m was the ship's M (molybdenum)!}
      dm    : double;
      sh    : sptr;
  begin
    for i:=1 to NUM_MINES do
    begin
      OwnSw[i]:=0;
      if FieldFoe(i) and not FieldSpared(i) then   {4.1.81}
        for j:=1 to NUM_SHIPS do
        begin
          sh:=TTurn^.data^.ship[j];
          if sh=nil then Continue;
          mi:=sh^.mission; if mi>=900 then dec(mi,900);
          if (sh^.owner<>player) or (sh^.when<>turn) or (mi<>2) or (sh^.fuel<=0) or (sh^.weapons<=0) or (sh^.Wl<=0) then Continue;
          with TTurn^.data^.mines[i]^ do
            dm:=Sqrt(Sqr(1.0*sh^.x-x)+Sqr(1.0*sh^.y-y))-Sqrt(1.0*units);
          if TTurn^.data^.mines[i]^.web and 1=1 then
          begin
            if dm<1 then inc(OwnSw[i],long(sh^.weapons)*sh^.Wl*sh^.Wl*WebSweepRate);
          end
          else if dm<SweepRange then inc(OwnSw[i],long(sh^.weapons)*sh^.Wl*sh^.Wl*SweepRate);
        end;
    end;
  end;

{ 4.1.61: radius of field i a ship meets while moving in host run j: before
  that run's decay; with sweep also minus the own sweeping of runs 1..j }
function FieldRunR (i,j:int; sweep:boolean) : double;
  var u : long;
      r : int;
      wb : boolean;
  begin
    u:=TTurn^.data^.mines[i]^.units; wb:=(TTurn^.data^.mines[i]^.web and 1=1);
    FieldRunR:=0;
    for r:=1 to j do
    begin
      if sweep then dec(u,OwnSw[i]);
      if u<=0 then Exit;
      if r<j then u:=DecayMineUnits(u,wb);
      if u<=0 then Exit;
    end;
    FieldRunR:=Sqrt(1.0*u);
  end;

function CourseFieldX (h:sptr; w,px,py,skip:int; sweep:boolean) : int;
  var i,j,k : int;
      tr,len,ux,uy,s0,s1,t,dx,dy,r : double;
  begin
    CourseFieldX:=0; CourseRun:=0;
    if (w<1) or (w>9) then w:=9;
    tr:=1.0*w*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    len:=Sqrt(Sqr(1.0*px-h^.x)+Sqr(1.0*py-h^.y));
    if len<0.001 then Exit;
    ux:=(px-h^.x)/len; uy:=(py-h^.y)/len;
    k:=WebTurns(h,w,px-h^.x,py-h^.y);
    for i:=1 to NUM_MINES do
      if (i<>skip) and FieldFoe(i) and not FieldSafe(i) and not (FieldIsWeb(i) and NuWebFree(h)) then   {4.1.78; 4.1.79}
        with TTurn^.data^.mines[i]^ do
          for j:=1 to k do
          begin
            s0:=(j-1)*tr; s1:=j*tr; if s1>len then s1:=len;
            t:=(x-h^.x)*ux+(y-h^.y)*uy;            { nearest point of the stretch }
            if t<s0 then t:=s0; if t>s1 then t:=s1;
            dx:=h^.x+t*ux-x; dy:=h^.y+t*uy-y;
            r:=FieldRunR(i,j,sweep);
            if (r>0) and (dx*dx+dy*dy<=r*r) then begin CourseFieldX:=i; CourseRun:=j; Exit end;
          end;
  end;

function CourseField (h:sptr; w,px,py:int) : int;
  begin
    CourseField:=CourseFieldX(h,w,px,py,0,No);
  end;

{ 4.1.58: a point inside field i: the course to it stays outside i until
  the last host run and runs at most 1 ly more inside i than needed
  (straight in from the edge) }
function ShortInside (h:sptr; w,px,py,i:int) : boolean;
  var k : int;
      tr,len,ux,uy,t,dx,dy,r,c2,q,din : double;
  begin
    ShortInside:=No;
    if (w<1) or (w>9) then w:=9;
    tr:=1.0*w*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    len:=Sqrt(Sqr(1.0*px-h^.x)+Sqr(1.0*py-h^.y));
    if len<0.001 then Exit;
    ux:=(px-h^.x)/len; uy:=(py-h^.y)/len;
    k:=WebTurns(h,w,px-h^.x,py-h^.y);
    with TTurn^.data^.mines[i]^ do
    begin
      if k>1 then                         { earlier runs: outside their circles }
      begin
        t:=(x-h^.x)*ux+(y-h^.y)*uy;
        if t>(k-1)*tr then t:=(k-1)*tr; if t<0 then t:=0;
        dx:=h^.x+t*ux-x; dy:=h^.y+t*uy-y;
        r:=FieldR(units,k-2,web and 1=1);
        if dx*dx+dy*dy<=r*r then Exit;
      end;
      r:=FieldR(units,k-1,web and 1=1);       { the circle the ship meets on arrival }
      t:=(x-h^.x)*ux+(y-h^.y)*uy;              { entry: first crossing of that circle }
      c2:=Sqr(1.0*h^.x-x)+Sqr(1.0*h^.y-y)-r*r;
      q:=t*t-c2;
      if q<0 then Exit;
      din:=len-(t-Sqrt(q));                    { way inside the circle }
      ShortInside:=din<=r-Sqrt(Sqr(1.0*px-x)+Sqr(1.0*py-y))+1.0;
    end;
  end;

{ 4.1.58: the foreign field the ship stands in now, 0 = none }
function StartField (h:sptr) : int;
  var i : int;
  begin
    StartField:=0;
    for i:=1 to NUM_MINES do
      if FieldFoe(i) and not FieldSafe(i) then   {4.1.79}
        with TTurn^.data^.mines[i]^ do
          if Sqr(1.0*h^.x-x)+Sqr(1.0*h^.y-y)<=units then begin StartField:=i; Exit end;
  end;

{ 4.1.58: another foreign field swept from px,py at the same time (arrival
  in host run k), 0 = none }
function AlsoSwept (i,px,py,k:int) : int;
  var j : int;
  begin
    AlsoSwept:=0;
    for j:=1 to NUM_MINES do
      if (j<>i) and FieldFoe(j) and not FieldSpared(j) then   {4.1.81}
        with TTurn^.data^.mines[j]^ do
          if SweepSpot(x,y,px,py,units,k,web and 1=1,FieldRange(j)) then begin AlsoSwept:=j; Exit end;
  end;

{ all sweep points of field i (web or mines) for ship h at warp w, each
  checked against the field of its own arrival turn (by the host order) and
  only with a course outside every foreign field; sorted by the angle.
  A web without such a point: the points up to 1 ly inside it where the
  ship sweeps it (WebPI: red - the ship enters the web) }
var   WebPBlocked : int;                        { points whose course crosses a field (4.1.61: kept) }
      WebPO       : array [1..4000] of int;     { the second field swept there }
      WebPI       : array [1..4000] of boolean; { inside the web }
      WebPC       : array [1..4000] of int;     { 4.1.61: field in the course, 0 = none }
      WebPR       : array [1..4000] of int;     { 4.1.61: host run in which it is met }
      WebPS       : array [1..4000] of boolean; { 4.1.61: still in the way after own sweeping }
      WebPF       : array [1..4000] of int;     { 4.1.63: the field of the point }
      FPAppend    : boolean;                    { 4.1.63: FieldPoints adds to the points there are (globals start False) }

procedure FieldPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b,pass,bl,br,n0 : int;
      u0 : long;
      rg,d,rk : double;
      wb,bo,st,inI : boolean;
      t : single;
  begin
    if not FPAppend then
    begin
      WebPBlocked:=0;
      WebPN:=0;
    end;
    n0:=WebPN;
    CalcOwnSweep;
    cx:=TTurn^.data^.mines[i]^.x;
    cy:=TTurn^.data^.mines[i]^.y;
    u0:=TTurn^.data^.mines[i]^.units;
    wb:=FieldIsWeb(i); rg:=FieldRange(i);
    r:=Trunc(Sqrt(u0))+Trunc(rg)+2;
    inI:=Sqr(1.0*h^.x-cx)+Sqr(1.0*h^.y-cy)<=u0;       {4.1.63: the ship stands in this field}
    for pass:=1 to 2 do
    begin
      if (pass=2) and ((WebPN>n0) or not wb) then Break;
      for px:=cx-r to cx+r do
        for py:=cy-r to cy+r do
        begin
          if WebPN>=4000 then Break;
          k:=WebTurns(h,w,px-h^.x,py-h^.y);
          if pass=1 then
          begin
            if not SweepSpot(cx,cy,px,py,u0,k,wb,rg) then Continue;
            bl:=CourseFieldX(h,w,px,py,0,No); br:=CourseRun; st:=No;      {4.1.61: a warning only}
            if bl<>0 then begin inc(WebPBlocked); st:=CourseFieldX(h,w,px,py,0,Yes)<>0 end;
          end
          else begin
            d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
            rk:=FieldR(u0,k,wb);                   { the web when it is swept }
            if (rk<=0) or (d>rk) or (d<=rk-1) then Continue;
            if not inI and not ShortInside(h,w,px,py,i) then Continue;
            bl:=CourseFieldX(h,w,px,py,i,No); br:=CourseRun; st:=No;      {4.1.63: a warning only}
            if bl<>0 then begin inc(WebPBlocked); st:=CourseFieldX(h,w,px,py,i,Yes)<>0 end;
          end;
          inc(WebPN);
          WebPX[WebPN]:=px; WebPY[WebPN]:=py;
          WebPA[WebPN]:=EscAngle(px-cx,py-cy);
          WebPO[WebPN]:=AlsoSwept(i,px,py,k);
          WebPI[WebPN]:=(pass=2);
          WebPC[WebPN]:=bl; WebPR[WebPN]:=br; WebPS[WebPN]:=st;
          WebPF[WebPN]:=i;
        end;
    end;
    for a:=n0+2 to WebPN do                   { by the angle, within this field }
    begin
      b:=a;
      while (b>n0+1) and (WebPA[b-1]>WebPA[b]) do
      begin
        t:=WebPA[b]; WebPA[b]:=WebPA[b-1]; WebPA[b-1]:=t;
        k:=WebPX[b]; WebPX[b]:=WebPX[b-1]; WebPX[b-1]:=k;
        k:=WebPY[b]; WebPY[b]:=WebPY[b-1]; WebPY[b-1]:=k;
        k:=WebPO[b]; WebPO[b]:=WebPO[b-1]; WebPO[b-1]:=k;
        bo:=WebPI[b]; WebPI[b]:=WebPI[b-1]; WebPI[b-1]:=bo;
        k:=WebPC[b]; WebPC[b]:=WebPC[b-1]; WebPC[b-1]:=k;
        k:=WebPR[b]; WebPR[b]:=WebPR[b-1]; WebPR[b-1]:=k;
        bo:=WebPS[b]; WebPS[b]:=WebPS[b-1]; WebPS[b-1]:=bo;
        dec(b);
      end;
    end;
  end;

{ 4.1.58: text in the info field on the right (where the ship data stand),
  one line after the other from the top; words wrap at its width }
var   PanY : int;

procedure PanClear;
  begin
    Clear(MX0-8,72,639,dll-3);
    PanY:=76;
  end;

procedure PanLine (c:byte; const s:string);
  var t,w : string;
      p   : int;
  begin
    t:=s;
    repeat
      if Length(t)<=18 then begin w:=t; t:='' end       {4.1.63: from MX0, 18 characters}
      else begin
        p:=19; while (p>1) and (t[p]<>' ') do dec(p);
        if p<=1 then p:=19;
        w:=Copy(t,1,p-1); t:=Copy(t,p+1,255);
      end;
      if PanY+8<dll-3 then begin SetColor(c); OutTextXY(MX0,PanY,w) end;
      inc(PanY,10);
    until t='';
  end;

{ the coordinates at the top right, as for the pointer }
procedure PanCoord (x,y:int);
  var sx,sy : string[4];
  begin
    Str(x:4,sx); Str(y:4,sy);
    SetColor(LightGray);
    Clear(MX0-13,0,MX0-13+10*8-1,7);
    OutTextXY(MX0-8,0,sx+','+sy);
  end;

{ 4.1.58: what ship h sweeps of field i per host run (mission Mine Sweep,
  fuel, beams); 0 = nothing }
function SweepUnits (h:sptr; i:int) : long;
  var m : int;
  begin
    SweepUnits:=0;
    m:=h^.mission; if m>=900 then dec(m,900);
    if (m<>2) or (h^.fuel<=0) or (h^.weapons<=0) or (h^.Wl<=0) then Exit;
    if FieldIsWeb(i) then SweepUnits:=long(h^.weapons)*h^.Wl*h^.Wl*WebSweepRate
    else SweepUnits:=long(h^.weapons)*h^.Wl*h^.Wl*SweepRate;
  end;

{ the chooser, like the escape points (Alt-E), for a web or normal mines:
  the points yellow (mines: dark gray), light cyan where a second field is
  swept too, red up to 1 ly inside a web when there is none outside; the
  chosen one white; arrows choose, PgUp/PgDn ten at a time, Tab/wheel zoom,
  Enter takes it (tx,ty = that point), Esc keeps tx,ty as it was.  Only
  what goes wrong is said: no sweeping, or the field is not swept away.
  Result Yes = a point was taken }
var   FldN : int;                              { 4.1.63: the fields at the pointer }
      Fld  : array [1..16] of int;

function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var rk : double;
      k,j,sx,sy,x2,y2,nt,n2,fi,ax,ay,lk : int;
      d,bd,su,ul : long;
      kk : word;
      c  : byte;
      take : boolean;
      lt : longint;
      fs : string;
  begin
    WebChoose:=No;
    if FldN=0 then begin FldN:=1; Fld[1]:=i end;
    if (w<1) or (w>9) then w:=9;
    WebPBlocked:=0; WebPN:=0;
    FPAppend:=Yes;
    for j:=1 to FldN do
      if FieldFoe(Fld[j]) then FieldPoints(h,w,Fld[j]);
    FPAppend:=No;
    if WebPN=0 then Exit;
    fs:='';
    for j:=1 to FldN do fs:=fs+' '+FieldName(Fld[j]);
    lk:=0; lt:=0; take:=No;
    k:=1; bd:=MaxLongint; n2:=0;
    for j:=1 to WebPN do
    begin
      d:=long(WebPX[j]-tx)*(WebPX[j]-tx)+long(WebPY[j]-ty)*(WebPY[j]-ty);
      if d<bd then begin bd:=d; k:=j end;
      if WebPO[j]>0 then inc(n2);
    end;
    WebChoosing:=Yes;
    ClickKeys:=Yes;
    repeat
      fi:=WebPF[k];
      su:=SweepUnits(h,fi);
      DrawMap(Yes);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(h^.x,h^.y,sx,sy);
      for j:=1 to WebPN do
        if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then
        begin
          if WebPI[j] then c:=LightRed
          else if WebPS[j] then c:=Brown                   {4.1.61: course still through a field}
          else if WebPO[j]>0 then c:=LightCyan
          else if FieldIsWeb(WebPF[j]) then c:=Yellow
          else c:=DarkGray;
          PutPixel(x2,y2,c);
        end;
      Abs2Scr(WebPX[k],WebPY[k],x2,y2);
      SetColor(White);
      if distlock=0 then                    { else the distance line shows the course }
      begin
        SetLineStyle(DottedLn,0,NormWidth);
        Line(sx,sy,x2,y2);
        SetLineStyle(SolidLn,0,NormWidth);
      end;
      Circle(x2,y2,4);
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      if distlock<>0 then LockDistTarget(WebPX[k],WebPY[k]);   { distance, time and fuel }
      PanCoord(WebPX[k],WebPY[k]);
      nt:=WebTurns(h,w,WebPX[k]-h^.x,WebPY[k]-h^.y);
      PanClear;
      if FieldIsWeb(fi) then PanLine(Yellow,'Sweep web '+FieldName(fi))
                        else PanLine(Yellow,'Sweep mines '+FieldName(fi));
      if FldN>1 then PanLine(LightGray,'fields:'+fs);
      PanLine(LightGray,'point '+NStr0(k)+' of '+NStr0(WebPN));
      PanLine(White,NStr0(WebPX[k])+','+NStr0(WebPY[k]));
      PanLine(LightGray,NStr0(Round(Sqrt(Sqr(1.0*WebPX[k]-h^.x)+Sqr(1.0*WebPY[k]-h^.y))))+' ly, arrives T+'+NStr0(nt));
      if WebPO[k]>0 then PanLine(LightCyan,'also sweeps '+FieldName(WebPO[k]));
      if WebPC[k]>0 then                                                        {4.1.61}
      begin
        rk:=FieldRunR(WebPC[k],WebPR[k],Yes);
        if WebPS[k] then PanLine(LightRed,'course through '+FieldName(WebPC[k])+' (T+'+NStr0(WebPR[k])+', R'+NStr0(Round(rk))+' then)')
        else if rk<=0 then PanLine(Yellow,'course through '+FieldName(WebPC[k])+': swept away by your sweepers by then')
        else PanLine(Yellow,'course through '+FieldName(WebPC[k])+': shrinks to R'+NStr0(Round(rk))+', course free');
      end;
      if su=0 then PanLine(LightRed,'no sweeping: mission is not Mine Sweep (or no fuel)')
      else begin
        ul:=WebUnitsAfter(TTurn^.data^.mines[fi]^.units,nt);      { the field when it is swept }
        if not FieldIsWeb(fi) then
        begin
          ul:=TTurn^.data^.mines[fi]^.units; j:=nt;
          while (j>0) and (ul>0) do begin ul:=DecayMineUnits(ul,No); dec(j) end;
        end;
        if ul>su then PanLine(Yellow,FieldName(fi)+': '+NStr0(ul-su)+' units left after the first sweep');
      end;
      if StartField(h)>0 then                                                   {4.1.63: a warning}
        PanLine(LightRed,'the ship stands in '+FieldName(StartField(h))+': the way out may hit');
      inc(PanY,6);
      if WebPI[k] then PanLine(LightRed,'red: inside the web');
      if n2>0 then PanLine(LightCyan,'cyan: 2 fields');
      if WebPBlocked>0 then PanLine(Brown,'dark: course through a field');
      inc(PanY,6);
      PanLine(LightGray,'<- -> choose');
      PanLine(LightGray,'PgUp/PgDn: 10');
      PanLine(LightGray,'Tab, wheel: zoom');
      PanLine(LightGray,'Click: choose');
      PanLine(LightGray,'Ctrl-Enter, double click: take');
      PanLine(LightGray,'Esc: back');
      WheelZoom:=Yes;                   { the wheel zooms here too }
      kk:=ReadKey;
      WheelZoom:=No;
      if (kk=13) or (kk=10) then take:=Yes;
      if kk=$FD00 then                  {4.1.63: a click chooses the nearest point; again, or with Ctrl: take}
      begin
        Scr2Abs(MouseX,MouseY,ax,ay);
        j:=k; bd:=MaxLongint;
        for nt:=1 to WebPN do
        begin
          d:=long(WebPX[nt]-ax)*(WebPX[nt]-ax)+long(WebPY[nt]-ay)*(WebPY[nt]-ay);
          if d<bd then begin bd:=d; j:=nt end;
        end;
        if (KbdFlags and KbdCtrl<>0) or ((j=lk) and (MsTimer-lt>=0) and (MsTimer-lt<500)) then take:=Yes;
        k:=j; lk:=j; lt:=MsTimer;
      end;
      if (kk=9) or (kk=$0F00) or (kk=$9400) or (kk=$FB00) or (kk=$FC00) then
        if Abs2Scr(WebPX[k],WebPY[k],x2,y2) then begin MouseX:=x2; MouseY:=y2 end;   { zoom around the chosen point }
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=WebPN;
        $4D00,$5000 : if k<WebPN then inc(k) else k:=1;
        $4900       : begin dec(k,10); while k<1 do inc(k,WebPN) end;
        $5100       : begin inc(k,10); while k>WebPN do dec(k,WebPN) end;
        9,$FB00     : if ratioN<NRatios then Zoom(1);
        $0F00,$FC00 : if ratioN>1 then Zoom(255);
        $9400       : Zoom(0);
      end;
    until take or (kk=27);
    ClickKeys:=No;
    WebChoosing:=No;
    PanClear;
    if take then
    begin
      tx:=WebPX[k]; ty:=WebPY[k];
      WebChoose:=Yes;
    end;
  end;

{ 4.1.57: the foreign mine field seen this
  turn whose circle holds px,py (webs=Yes: a web, No: normal mines), the one
  with the nearest centre; 0 = none }
function FieldAt (px,py:int; webs:boolean) : int;
  var i,best : int;
      d,bd   : double;
  begin
    best:=0; bd:=1e18;
    for i:=1 to NUM_MINES do
      with TTurn^.data^ do
        if mines[i]<>nil then
          with mines[i]^ do
            if (when=turn) and (owner<>player) and (units>0) and ((web and 1=1)=webs) then
            begin
              d:=Sqr(1.0*px-x)+Sqr(1.0*py-y);
              if (d<=units) and (d<bd) then begin bd:=d; best:=i end;
            end;
    FieldAt:=best;
  end;

{ 4.1.57: Alt-E on an own ship (selected, or measured from with Space while
  the pointer moves), by the pointer: in a foreign web or mine field the
  sweep point chooser (4.1.58: for normal mines too).  No = neither (or the
  escape point is set: Alt-E takes it back) - then the escape points come }
{ 4.1.62: Alt-E on an own Aggregator Class Interdictor: per warp the radius,
  the mass limit and the foreign ships (seen this turn) the field would hold;
  arrows choose, Enter sets the warp, Esc leaves }
procedure InterdictTable (n:int);
  var hs : sptr;
      k,j,e,xx,yy,nh : int;
      r,st : longint;
      kk : word;
      ln : string;
      s1,s2,s3 : string[6];
  begin
    hs:=TTurn^.data^.ship[n];
    e:=hs^.El; if (e<1) or (e>9) then e:=9;
    k:=hs^.warp; if (k<1) or (k>e) then k:=e;
    repeat
      DrawMap(Yes);
      InterdictCatch(n,k,r,st);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(hs^.x,hs^.y,xx,yy);
      SetColor(White);
      DrawWCircle(xx,yy,r*ratio2 div ratio1);
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      PanClear;
      PanLine(Yellow,'Interdict field');
      PanLine(LightGray,'W   ly    kt held');
      for j:=1 to e do
      begin
        nh:=InterdictCatch(n,j,r,st);
        Str(r:3,s1); Str(st:5,s2); Str(nh:3,s3);
        ln:=NStr0(j)+' '+s1+' '+s2+'  '+s3;
        PanLine(IIF(j=k,White,DarkGray),ln);
      end;
      if hs^.mission<>34 then PanLine(LightRed,'mission is not Interdict');
      if hs^.fuel<=0 then PanLine(LightRed,'no fuel');
      PanLine(LightGray,'Up/Down: warp');
      PanLine(LightGray,'Enter: set, Esc');
      kk:=ReadKey;
      case kk of
        $4800,$4B00 : if k>1 then dec(k);
        $5000,$4D00 : if k<e then inc(k);
      end;
    until (kk=13) or (kk=27);
    PanClear;
    if kk=13 then
    begin
      hs^.warp:=k;
      ChangeData(Sh,n);
    end;
    DrawMap(Yes);
    force:=n or LockS;
    ForceKey:=13;
  end;

function WebAltE : boolean;
  var n,w,tx,ty,i,ox,oy : int;
      hs : sptr;
      r,st : longint;
      sure : boolean;
  procedure Say (c:byte; const s1:string);
    begin
      PanClear;
      PanLine(c,s1);
    end;
  begin
    WebAltE:=No;
    if (turn<>today) or not RWMode or not ADDON.NU then Exit;
    if ltype=LockS then n:=lock and LockLo                        { the ship selected }
    else if (distlock>0) and (distlock and LockHi=LockS) then n:=distlock and LockLo   { the ship of the distance line (Space) }
    else Exit;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    if IonFixed(n+10000,ox,oy) then Exit;
    if NuHullInterdictor(hs^.hull) then                          {4.1.62: the field table}
    begin
      WebAltE:=Yes;
      InterdictTable(n);
      Exit;
    end;
    for i:=1 to NUM_SHIPS do                                     {4.1.62: held by a foreign field}
      if (i<>n) and InterdictField(i,r,st,sure) then
        if (TTurn^.data^.ship[i]^.owner<>player) and
           (Distance(hs^.x,hs^.y,TTurn^.data^.ship[i]^.x,TTurn^.data^.ship[i]^.y)<=r) and
           (Hulls[hs^.hull].mass<st) then
        begin
          WebAltE:=Yes;
          Say(LightRed,'In the field of ship '+NStr0(i)+' ('+NStr0(r)+' ly, <'+NStr0(st)+' kt'+Copy(', assumed',1,10*Ord(not sure))+
              '): the ship can only stay or come closer - escape points do not help. Out: hyperjump (HYP) or a chunnel.');
          Exit;
        end;
    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);
    if i=0 then i:=FieldAt(tx,ty,No);
    if i=0 then Exit;
    WebAltE:=Yes;
    if FieldFoe(i) and FieldSpared(i) then                       {4.1.81: another field here that can be swept?}
    begin
      ox:=0;
      for oy:=1 to NUM_MINES do
        if (ox=0) and FieldFoe(oy) then
          if not FieldSpared(oy) then
            with TTurn^.data^.mines[oy]^ do
              if Sqr(1.0*tx-x)+Sqr(1.0*ty-y)<=units then ox:=oy;
      if ox=0 then
      begin
        Say(Yellow,FieldName(i)+': you give its owner Safe Passage - your ships do not sweep it');
        Exit;
      end;
      i:=ox;
    end;
    if not FieldFoe(i) then begin Say(Yellow,'Web '+FieldName(i)+': your race is not caught in it'); Exit end;
    FldN:=1; Fld[1]:=i;                                          {4.1.63: every foreign field at the pointer}
    for ox:=1 to NUM_MINES do
      if (ox<>i) and FieldFoe(ox) and (FldN<16) then if not FieldSpared(ox) then   {4.1.81}
        with TTurn^.data^.mines[ox]^ do
          if Sqr(1.0*tx-x)+Sqr(1.0*ty-y)<=units then begin inc(FldN); Fld[FldN]:=ox end;
    if (hs^.weapons=0) or (hs^.Wl=0) then begin Say(LightRed,'This ship has no beams: it sweeps nothing'); Exit end;
    if WebChoose(hs,w,tx,ty,i) then
    begin
      FldN:=0;
      hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
      if hs^.warp=0 then hs^.warp:=w;
      ChangeData(Sh,n);
      if distlock<>0 then begin distlock:=0; Clear(483,dll-1,639,479) end;   {4.1.63: the distance mode ends}
      DrawMap(Yes);
      force:=n or LockS;
      ForceKey:=13;
    end
    else begin
      FldN:=0;
      DrawMap(Yes);
      if WebPN=0 then
        if StartField(hs)>0 then Say(Yellow,'The ship stands in '+FieldName(StartField(hs))+' (it sweeps it from there); every course out may hit')
        else Say(Yellow,FieldName(i)+': no sweep point at warp '+NStr0(w)+' with a course outside the fields');
    end;
  end;

{ 4.0.28: the map points around a web mine field (centre x,y in map
  coordinates) on which a ship sweeps the web but stands outside the circle }
procedure DrawWebSweetSpots (x,y:int; units:long; color:byte);
  var   dx,dy,px,py,rt : int;
        n,lim          : long;
  begin
    if units<=0 then Exit;
    rt:=Trunc(Sqrt(units));
    lim:=long(rt+1)*(rt+1);
    for dx:=-(rt+1) to rt+1 do
    begin
      n:=units-long(dx)*dx;
      if n<0 then dy:=0 else dy:=Trunc(Sqrt(n));
      repeat
        n:=long(dx)*dx+long(dy)*dy;
        if n>=lim then Break;
        if n>units then
        begin
          if Abs2Scr(x+dx,y+dy,px,py) then PutPixel(px,py,color);
          if dy<>0 then if Abs2Scr(x+dx,y-dy,px,py) then PutPixel(px,py,color);
        end;
        Inc(dy);
      until False;
    end;
  end;

{ 4.0a19: circle with a dash-dot outline, for aged mine fields }
procedure DashDotCircle (x,y,r:int);
  var   x1,y1,n,i,k : int;
        a,p         : real;
  begin
    if (x<-r) or (x>479+r) or (y<-r) or (y>479+r) then Exit; {completely outside}
    x1:=x-IIF(x<240,479,0);
    y1:=y-IIF(y<240,479,0);
    if long(r)*r>long(x1)*x1+long(y1)*y1 then Exit;     {completely inside}
    if r<3 then begin Circle(x,y,r); Exit end;
    n:=Round(2*Pi*r/14);                        {one dash and one dot every 14 pixels}
    if n<6 then n:=6;
    if n>700 then n:=700;
    p:=2*Pi/n;
    for i:=0 to n-1 do
    begin
      a:=i*p;
      for k:=0 to 3 do                          {dash: 55 % of the period}
        Line(x+Round(r*Cos(a+p*0.55*k/4)),    y+Round(r*Sin(a+p*0.55*k/4)),
             x+Round(r*Cos(a+p*0.55*(k+1)/4)),y+Round(r*Sin(a+p*0.55*(k+1)/4)));
      x1:=x+Round(r*Cos(a+p*0.78)); y1:=y+Round(r*Sin(a+p*0.78));   {dot}
      Line(x1,y1,x1,y1);
    end;
  end;

procedure DashDotWCircle (x,y,r:int);
  var   xw,yw   : boolean;
  begin
    DashDotCircle(x,y,r);
    if MapWrap and (ratioN=1) then
    begin
      xw:=(x-r<0) or (x+r>479);
      yw:=(y-r<0) or (y+r>479);
      if xw then DashDotCircle(x-Sign(x-r)*480,y,r);
      if yw then DashDotCircle(x,y-Sign(y-r)*480,r);
      if xw and yw then DashDotCircle(x-Sign(x-r)*480,y-Sign(y-r)*480,r);
    end;
  end;

procedure DrawXCircle (x,y,r:int);
  { Draw circle by several line segments to allow XOR-Mode }
  var   x0,y0,x1,y1,i,w : int;
        f : int;
  begin
    if (x<-r) or (x>479+r) or (y<-r) or (y>479+r) then Exit; {completely outside}
    x1:=x-IIF(x<240,479,0);
    y1:=y-IIF(y<240,479,0);
    if long(r)*r>long(x1)*x1+long(y1)*y1 then Exit;     {completely inside}
    if (r<1) then Exit;
    if (r>50) then f:=9 else f:=18;
    x0:=x+r;
    y0:=y;
    w:=0;
    while (w<360) do begin
      w:=w+f;
      if w>360 then w:=360;
      x1:=x+round(r*cos(w*pi/180));
      y1:=y+round(r*sin(w*pi/180));
      line(x0,y0,x1,y1);
      x0:=x1;
      y0:=y1;
    end;
  end;

procedure DrawWXCircle (x,y,r:int);
  var   xw,yw   : boolean;
  begin
    DrawXCircle(x,y,r);
    if MapWrap and (ratioN=1) then
    begin
      xw:=(x-r<0) or (x+r>479);
      yw:=(y-r<0) or (y+r>479);
      if xw then DrawXCircle(x-Sign(x-r)*480,y,r);
      if yw then DrawXCircle(x,y-Sign(y-r)*480,r);
      if xw and yw then DrawXCircle(x-Sign(x-r)*480,y-Sign(y-r)*480,r);
    end;
  end;

procedure HatchCircle(x, y, radius, nul: Integer);
var
  lineSpacing: Integer;
  halfLineSpacing: Integer;
begin
  lineSpacing := radius div 2;
  halfLineSpacing := round( lineSpacing / pi)-1;

  Line(x - radius , y, x + radius, y);
  Line(x, y - radius , x, y + radius );

  Line(x - radius + halfLineSpacing, y - lineSpacing, x + radius - halfLineSpacing, y - lineSpacing);
  Line(x - radius + halfLineSpacing, y + lineSpacing, x + radius - halfLineSpacing, y + lineSpacing);

  Line(x - lineSpacing, y - radius + halfLineSpacing, x - lineSpacing, y + radius - halfLineSpacing);
  Line(x + lineSpacing, y - radius + halfLineSpacing, x + lineSpacing, y + radius - halfLineSpacing);
end;
procedure HatchWCircle(x, y, r, lineSpacing: int);
  var   xw,yw   : boolean;
  begin
    HatchCircle(x,y,r, lineSpacing);
    if MapWrap and (ratioN=1) then
    begin
      xw:=(x-r<0) or (x+r>479);
      yw:=(y-r<0) or (y+r>479);
      if xw then HatchCircle(x-Sign(x-r)*480,y,r,lineSpacing);
      if yw then HatchCircle(x,y-Sign(y-r)*480,r,lineSpacing);
      if xw and yw then HatchCircle(x-Sign(x-r)*480,y-Sign(y-r)*480,r,lineSpacing);
    end;
  end;

procedure DrawFlyPath (h:sptr; sx1,sy1,heading,warp,wx,wy:int; c:byte; var DrawChunnel: boolean);
  var   sx2,sy2         : int;
        i,xx,yy,fc,fa   : int;
        fh,fh1          : sptr;
        if1             : boolean;
        hk              : single;
        _fuel,_eta      : int;
  begin
      DrawChunnel := False;
      sx2:=sx1; sy2:=sy1;
      if heading=-2 then
      begin
        if {(warp>0) and} (wx or wy<>0) then
        begin
          inc(sx2,long(wx)*ratio2 div ratio1);
          dec(sy2,long(wy)*ratio2 div ratio1);
        end;
        CalcMovement(h,StdTowPtr(h^),_fuel,_eta);
        if Chunnel and chuns and (ltype=LockS) and (_eta<=1) then { check for chunnel }
        begin
          xx:=h^.x; yy:=h^.y;
          if warp>0 then begin inc(xx,wx); inc(yy,wy) end;          
          if warp>1 then
          begin
            Location(xx,yy);
            xx:=LocationX;
            yy:=LocationY;
          end;
          if (UnderTow(h^.ship_id)<>0) then xx:=999;            {Ship may be towed away}
          if1:=(h^.warp=0) or
               ShipIsCloaking(h^.owner, h^.mission) or
               (h^.fuel=0) or
               (h^.fuel=_fuel)or
               ((Phost)and(AllowAlliedChunneling));
          
          for i:=1 to NUM_SHIPS do                                           {Can chunnel from}
          begin
            fh:=TTurn^.data^.ship[i];
            with fh^ do
            if (fh<>nil) and (when=turn) and (x=xx) and (y=yy) and
               (warp=0) and (fuel>=ChunnelMinFuel) and (damage<DamageLevelForChunnelFail) and {4.1.73}
               (IsShipFunc3(fh^,SPC_Chunneling,SPC_ChunnelOthers,IIF(i=h^.ship_id,SPC_ChunnelSelf,-1))) and
               (UnderTow(i)=0) and (mission<>ExtMissionsStartAt+18) and
               ((owner=h^.owner) or (h^.fcode=fcode) or if1) then
            begin
              Val(fcode,fc,fa);
              if (fa=0) and (fc>0) and (fc<=NUM_SHIPS) then                  {FC set on target?}
              begin
                fh1:=TTurn^.data^.ship[fc];
                { When fuel>0 we are sure that RST with this ship was loaded,
                  so it is an ally to player.
                }
                with fh1^ do                                            {can chunnel to target fh1?}
                if (fh1<>nil) and (when=turn) and (warp=0) and (fuel>0) and
                  ChunnelOwnerOK(fh^.owner,owner) and                                {4.1.73}
                   (damage<DamageLevelForChunnelFail) and
                   (IsShipFunc3(fh1^,SPC_Chunneling,SPC_ChunnelTarget,-1)) and (UnderTow(fc)=0) and
                   ChunnelDistOK(Distance2(xx,yy,x,y))
                   then
                begin
                  SetColor(IIF(showT,DScolorO xor DScolorR,DScolorO));
                  SetLineStyle(SolidLn,0,NormWidth);
                  Abs2Scr(xx,yy,xx,yy);
                  Abs2Scr(x,y,fc,fa);
                  DrawWLine(xx,yy,fc,fa,Yes);
                  DrawChunnel := True;
                  Break;
                end;
              end;
            end;
          end;
      { Chunnel to Ship impemented 26.2.11 by Quapla sfplanets@gmx.de}
        if (IsShipFunc3(h^,SPC_Chunneling,SPC_ChunnelTarget,-1)) then                       {Ship can chunnel-to?}
          begin
            with h^ do 
                if (when=turn) and (warp=0) and (fuel>0)  and
                   (UnderTow(ship_id)=0) 
                then begin
                xx:=h^.x; yy:=h^.y;
                Abs2Scr(xx,yy,xx,yy);                      { Set screen position of destination } 
                for i:=1 to NUM_SHIPS do 
                  begin
                  fh:=TTurn^.data^.ship[i];
                  if (fh<>NIL) then begin
                    with fh^ do begin
                      Val(fcode,fc,fa);
                      if (h^.ship_id=fc) and (when=turn) and
                      (warp=0) and (fuel>=ChunnelMinFuel)  and (damage<DamageLevelForChunnelFail) and {4.1.73}
                      { (IsShipFunc(fh^,hfChunneling)) and  // changed back 30.12.17 Quapla}
                      (IsShipFunc3(fh^,SPC_Chunneling,SPC_ChunnelSelf,-1)) and (mission<>ExtMissionsStartAt+18) and
                      (UnderTow(i)=0) and ChunnelDistOK(Distance2(h^.x,h^.y,x,y)) and {4.1.73} 
                      ChunnelOwnerOK(owner,h^.owner) and ((h^.damage<DamageLevelForChunnelFail) or Addon.NU) then {4.1.73}
                        begin                                        {fh chunnels to h}
                          SetColor(IIF(showT,DScolorO xor DScolorR,DScolorO));
                          SetLineStyle(DottedLn,0,NormWidth);
                          Abs2Scr(fh^.x,fh^.y,fc,fa);                { Set screen position of origin }
                          DrawWLine(xx,yy,fc,fa,Yes);
                          DrawChunnel := True;
                        end;
                      end;
                    end;
                  end;
                end; 
          end;
        end;
        { Hyperjump implemented by Quapla}
        if (IsShipFunc(h^,hfHyperDrive)) then begin                      {Ship can HYP?}
          with h^ do begin
            if (warp>0) and (fcode='HYP') and (fuel>=50) then begin            {Ships does Jump}
              SetColor(IIF(showT,DScolorO xor DScolorR,DScolorO));
              if (Distance(0,0,wx,wy)>=340) and (Distance(0,0,wx,wy)<=360) then 
                SetLineStyle(SolidLn,0,NormWidth)
              else
                  SetLineStyle(DottedLn,0,NormWidth);
              DrawWLine(sx1,sy1,sx2,sy2,Yes);
              DrawChunnel := True;
            end else if (Addon.Unity) and (warp>0) and (fcode='AHP') and (fuel>=60) then begin            {Ships does Jump}
              SetColor(IIF(showT,DScolorO xor DScolorR,DScolorO));
              if (Distance(0,0,wx,wy)>=690) and (Distance(0,0,wx,wy)<=710) then 
                SetLineStyle(SolidLn,0,NormWidth)
              else
                  SetLineStyle(DottedLn,0,NormWidth);
              DrawWLine(sx1,sy1,sx2,sy2,Yes);
              DrawChunnel := True;
            end;
          end;
        end;
      end
      
      else if warp>0 then
      begin
        hk:=long(warp*warp)*ratio2/ratio1;
        if (h<>nil) then if (IsShipFunc(h^,hfGravitonic)) then hk:=hk*2;
        inc(sx2,Round(hk*Sin(heading*Pi/180.0)));
        dec(sy2,Round(hk*Cos(heading*Pi/180.0)));
      end;
      if (sx2<>sx1) or (sy2<>sy1) then
      begin
        SetColor(c);
        if warp>0 then 
          SetLineStyle(SolidLn,0,NormWidth)
        else
          SetLineStyle(DottedLn,0,NormWidth);
      DrawWLine(sx1,sy1,sx2,sy2,No);
      end;
  end;

procedure DrawPath;
  var   x,y,px1,py1,px2,py2,wx,wy,heading,warp  : int;
        sx1,sy1,sx2,sy2 : int;
        p1,p2           : byte;
        mdr             : boolean;
        DrawChunnel     : boolean;
        vp              : ViewPortType;
        h               : sptr;
        is              : iptr;
        u               : uptr;
  function NearBy (x1,y1,x2,y2:int) : boolean;
    begin
      NearBy:=(Abs(x1-x2)<=3) and (Abs(y1-y2)<=3);
    end;
  begin
    if {showT or} ((ltype<>LockS) and (ltype<>LockI)) then Exit;
    mdr:=mdraw;
    MouseOff;
    SetWriteMode(DSwm);
    GetViewSettings(vp);
    SetViewPort(0,0,479,479,ClipOn);
    repeat      { try }
      if ltype=LockS then
      begin
        h:=TTurn^.data^.ship[lock and LockLo];
        if h=nil then Break;
        x:=h^.x; y:=h^.y;
        px1:=h^.px1; py1:=h^.py1;
        px2:=h^.px2; py2:=h^.py2;
        wx:=h^.wx; wy:=h^.wy;
        heading:=IIF(h^.mission=-1,h^.enemy,-2);
        warp:=h^.warp;
      end else
      if ltype=LockI then
      begin
        is:=TTurn^.data^.ion[lock and LockLo];
        if is=nil then Break;
        x:=is^.x; y:=is^.y;
        px1:=is^.px1; py1:=is^.py1;
        px2:=is^.px2; py2:=is^.py2;
        wx:=-1; wy:=-1;
        heading:=is^.heading;
        warp:=is^.warp;
        h:=nil; { needed for DrawFlyPath }
      end else
      if ltype=LockU then
      begin
        u:=TTurn^.data^.ufo[lock and LockLo];
        if u=nil then Break;
        x:=u^.x; y:=u^.y;
        px1:=u^.px1; py1:=u^.py1;
        px2:=u^.px2; py2:=u^.py2;
        wx:=-1; wy:=-1;
        heading:=u^.heading;
        warp:=u^.warp;
        h:=nil; { needed for DrawFlyPath }
      end;
      Abs2Scr(x,y,sx1,sy1);
      DrawChunnel := False;
      if heading<>-1 then DrawFlyPath(h,sx1,sy1,heading,warp,wx,wy,IIF(showT,8,DScolorR),DrawChunnel);
      if ltype=LockS then
      begin
        sx2:=UnderTow(lock and LockLo);
        if (sx2<>0) and ((h^.mission<>7) or (lock and LockLo>sx2)) then
        begin
          h:=TTurn^.data^.ship[sx2];    { h is changed !!! }
          if (not DrawChunnel) then
            DrawFlyPath(h,sx1,sy1,-2,h^.warp,h^.wx,h^.wy,IIF(showT,DScolorO xor DScolorR,DScolorO), DrawChunnel);
        end;
      end;
      SetColor(IIF(showT,8,DScolorT));
      if (px1<>-1) and (not NearBy(x+wx,y+wy,px1,py1)) then
      begin
        SetLineStyle(UserBitLn,$6666,NormWidth);
        Abs2Scr(px1,py1,sx2,sy2);
        if (px1<>x+wx) or (py1<>y+wy) then DrawWLine(sx1,sy1,sx2,sy2,Yes);
        sx1:=sx2; sy1:=sy2;
      end;
      if (px2<>-1) and ((px2<>x) or (py2<>y)) and (not NearBy(x+wx,y+wy,px2,py2)) then
      begin
        SetLineStyle(UserBitLn,$8888,NormWidth);
        Abs2Scr(px2,py2,sx2,sy2);
        DrawWLine(sx1,sy1,sx2,sy2,Yes);
      end;
    until True; { finally }
    SetViewPort(vp.x1,vp.y1,vp.x2,vp.y2,vp.clip);
    SetWriteMode(NormalPut);
    if mdr then MouseOn;
    DSdrawn:=not DSdrawn;
  end;

procedure DrawShipRange;
  var  vp      : ViewPortType;
        xx,yy   : int;
        i2,ee,ww,ff,mm,n1       : int;
        h1      : sptr;
  begin
    Exit;
    { DrawShipRange formulas totally wrong! }
    with lship^ do begin
      if (ltype<>LockS) or (hull<=0) or (mass<=0) then Exit;
      MouseOff;
      GetViewSettings(vp);
      SetViewPort(0,0,479,479,ClipOn);
      SetLineStyle(SolidLn,0,NormWidth);
      SetColor(LightGray);
      SetWriteMode(XORPut);
      if not SRdrawn then
      begin
        ee:=IIF(El>0,El,9);
        ww:=IIF(El>0,IIF(warp=0,GetOptimalWarp(lship),warp),9);
        ff:=IIF(fuel=-1,mass-Hulls[hull].mass,fuel);
        mm:=mass;
        n1:=IIF(mission=7,tow_ship,0);
        if (n1<>-1) and (n1<>0) then               { tow }
        begin
          h1:=TTurn^.data^.ship[n1];
          if (h1<>nil) then if (h1^.mass<>-1) then mm:=mm+h1^.mass;
        end;
        i2:=ww*ww;
        if (IsShipFunc(lship^,hfGravitonic)) then i2:=i2*2;
        SRradius:=Round(Ln(ff/mm)/Ln(1-Engines[ee].burn[ww]/100000)*i2);
      end;
      Abs2Scr(x,y,xx,yy);
      DrawWXCircle(xx,yy,long(SRradius)*ratio2 div ratio1);
      SetWriteMode(NormalPut);
      SetViewPort(vp.x1,vp.y1,vp.x2,vp.y2,vp.clip);
      MouseOn;
    end;
    SRdrawn:=not SRdrawn;
  end;

function MarkOffsetX(t:MarkType) : int;
  begin
    MarkOffsetX:=0;
    if (t=mrkFlag) or (t=mrkFlag1) or (t=mrkFlag2) or (t=mrkFlag3)  then  begin
        MarkOffsetX:=-1;
      end;
  end;

function MarkOffsetY(t:MarkType) : int;
  begin
    MarkOffsetY:=0;
    if (t=mrkFlag) or (t=mrkGrave) or (t=mrkCactus) or
       (t=mrkFlag1) or (t=mrkFlag2) or (t=mrkFlag3) or
       (t=mrkNe) or (t=mrkTr) or (t=mrkDu) or (t=mrkMo) or (t=mrkSkull) then
      begin
        MarkOffsetY:=3;
      end;
  end;

procedure DrawMark (x,y:int; c:byte; t:MarkType);       { XREF to VPA 3 }
  begin
    if t=mrkDLine then SetLineStyle(UserBitLn,$5B5B,NormWidth)
                  else SetLineStyle(SolidLn,0,NormWidth);
    SetWriteMode(NormalPut);
    SetColor(c);
    case t of
      mrkFlag   : begin Line(x,y,x,y-7);
                        Line(x,y-6,x+3,y-5);
                        Line(x+3,y-5,x,y-4)     end;
      mrkCircle : Circle(x,y,2); { not DrawCircle! they can be on the right screen }
      mrkCross  : begin Line(x-2,y-2,x+2,y+2);
                        Line(x-2,y+2,x+2,y-2)   end;
      mrkSquare : Rectangle(x-2,y-2,x+2,y+2);
      mrkRhombe : begin Line(x-2,y,x,y-2);
                        Line(x,y-2,x+2,y);
                        Line(x+2,y,x,y+2);
                        Line(x,y+2,x-2,y)       end;
      mrkPoint  : PutPixel(x,y,c);
      mrkRCircle: Circle(x,y,3); { not DrawCircle! they can be on the right screen }
      mrkLine,
      mrkDLine  : Line(x-3,y-3,x+3,y+3);
      mrkGrave  : begin Line(x,y,x,y-6);
                        Line(x-2,y-5,x+2,y-5);
                        Line(x-1,y-1,x+1,y-2);  end;
      mrkCactus : begin Line(x,y,x,y-6);
                        Line(x-2,y-4,x-2,y-5);
                        Line(x-1,y-3,x+1,y-2);
                        Line(x+2,y-3,x+2,y-5);  end;
      mrkFlag1  : begin Line(x,y,x,y-7);
                        Line(x,y-7,x+4,y-7);
                        Line(x+4,y-7,x+4,y-4);
                        Line(x+4,y-4,x,y-4)     end;
      mrkFlag2  : begin Line(x,y,x,y-7);
                        Line(x,y-7,x+3,y-7);
                        Line(x,y-6,x+3,y-6);
                        Line(x,y-5,x+3,y-5);
                        Line(x,y-4,x+3,y-4);    end;
      mrkFlag3  : begin Line(x,y,x,y-8);
                        Line(x,y-8,x+4,y-8);
                        Line(x,y-4,x+4,y-4);
                        Line(x,y-7,x+3,y-7);
                        Line(x,y-5,x+3,y-5);
                        Line(x,y-6,x+2,y-6);    end;
      mrkArrow1 : begin Line(x,y-2,x,y+3);
                        Line(x,y-4,x+2,y-2);
                        Line(x,y-4,x-2,y-2);    end;
      mrkArrow2 : begin Line(x-3,y+3,x+1,y-1);
                        Line(x+3,y-3,x,y-3);
                        Line(x+3,y-3,x+3,y);    end;
      mrkArrow3 : begin Line(x-3,y,x+1,y);
                        Line(x+3,y,x+1,y-2);
                        Line(x+3,y,x+1,y+2);    end;
      mrkArrow4 : begin Line(x+1,y+1,x-3,y-3);
                        Line(x+3,y+3,x,y+3);
                        Line(x+3,y+3,x+3,y);    end;
      mrkArrow5 : begin Line(x,y-3,x,y+2);
                        Line(x,y+4,x+2,y+2);
                        Line(x,y+4,x-2,y+2);    end;
      mrkArrow6 : begin Line(x+3,y-3,x-1,y+1);
                        Line(x-3,y+3,x,y+3);
                        Line(x-3,y+3,x-3,y);    end;
      mrkArrow7 : begin Line(x-1,y,x+3,y);
                        Line(x-3,y,x-1,y-2);
                        Line(x-3,y,x-1,y+2);    end;
      mrkArrow8 : begin Line(x+3,y+3,x-1,y-1);
                        Line(x-3,y-3,x,y-3);
                        Line(x-3,y-3,x-3,y);    end;
      mrkNe     : begin Line(x-3,y,x-3,y-6);
                        Line(x-2,y-2,x-2,y-4);
                        Line(x-1,y,x-1,y-6);
                        Line(x+3,y-2,x+3,y-3);
                        PutPixel(x+2,y,c);
                        PutPixel(x+2,y-4,c);
                        Line(x+1,y-1,x+1,y-3)   end;
      mrkTr     : begin Line(x-3,y-6,x-1,y-6);
                        Line(x-2,y,x-2,y-6);
                        Line(x,y,x,y-3);
                        Line(x+1,y-4,x+2,y-4);  end;
      mrkDu     : begin Line(x-3,y,x-3,y-5);
                        Line(x-1,y-1,x-1,y-5);
                        Line(x-3,y-6,x-2,y-6);
                        Line(x-3,y,x-2,y);
                        Line(x+1,y-1,x+1,y-4);
                        Line(x+3,y-1,x+3,y-4);
                        Line(x+1,y,x+2,y);      end;
      mrkMo     : begin Line(x-3,y,x-3,y-6);
                        Line(x-1,y,x-1,y-6);
                        Line(x-2,y-4,x-2,y-5);
                        Line(x+3,y-1,x+3,y-3);
                        PutPixel(x+2,y,c);
                        PutPixel(x+2,y-4,c);
                        Line(x+1,y-1,x+1,y-3)   end;
      mrkSkull  : begin Line(x-2,y-7,x+2,y-7);
                        Line(x-3,y-3,x-3,y-6);
                        Line(x+3,y-3,x+3,y-6);
                        PutPixel(x-2,y-3,c);
                        PutPixel(x+2,y-3,c);
{Line(x-1,y-3,x+1,y-3);}
                        PutPixel(x-1,y-5,c);
                        PutPixel(x+1,y-5,c);
{PutPixel(x,y-4,c);}
                        PutPixel(x-1,y-2,c);
                        PutPixel(x+1,y-2,c);
                        Line(x-3,y+1,x+3,y-1);
                        Line(x+3,y+1,x-3,y-1);

                                                end;

    end;
  end;

{ 4.1.1: planets.nu stellar cartography.
  star cluster: core (yellow, double line) and the reach of its radiation
                (red dash-dot); a neutron star in cyan
  nebula:       a marker in the centre of every circle - click it for the data
  black hole:   core and the bands of the ergosphere as concentric circles
  debris disk:  brown circle around the planetoid that carries the radius }
const NuNebOn : int = 0;                 {4.1.6: nebula whose circle is on the map, 0 = none}

{ 4.1.10: the debris disks become stellar objects (kind stDebris), so that they
  can be clicked like a circle marker (Shift+click, the planetoid in the centre
  keeps the plain click) and show their radius }
procedure NuAddDebris;
  var i,k : int;
  begin
    if NuDebrisAdded or (TTurn=nil) then Exit;
    NuDebrisAdded:=Yes;
    { 4.1.13: 4.1.12 stored the disks as brown radius markers - take them out again }
    if (NuDebrisN>0) and (TEnd<>nil) and (TEnd^.data<>nil) then
      with TEnd^.data^ do
      for i:=1 to nmark do
        if (mark^[i].mtype=mrkRCircle) and (mark^[i].color=Brown) and (mark^[i].bind=0) then
          for k:=1 to NUM_PLANETS do
            if (k<=NuMaxPlan) and (NuDebris[k]>1) and (NuDebris[k]=mark^[i].radius) and
               (xyplan[k,1]=mark^[i].x) and (xyplan[k,2]=mark^[i].y) then
            begin mark^[i].mtype:=mrkNone; DataChg:=Yes; Break end;
    if NuDebrisN>0 then
      with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (i<=NuMaxPlan) and (NuDebris[i]>1) and (NuStN<NuStMax) and (xyplan[i,1]>=0) then
        begin
          Inc(NuStN);
          with NuSt[NuStN] do
          begin
            kind:=stDebris; x:=xyplan[i,1]; y:=xyplan[i,2];
            r1:=NuDebris[i]; r2:=r1; a:=i; b:=0;
            name:='Asteroid field';
          end;
        end;
  end;

var   SecDone  : boolean;                          {4.1.40: homeworld sectors, computed once}
      SecOK    : boolean;
      SecN     : int;
      SecCX,SecCY,SecR0,SecA0,SecRMax : double;
      SecHW    : array [0..30] of int;
      SecWhy   : string[60];
      SecLab   : array [0..30] of string[20];         {4.1.42: names the player gave}
      SecSet   : array [0..30] of int;                {4.1.66: homeworld set by hand (Ctrl-L), 0 = the guess}
      SecRad   : array [0..30] of int;                {4.1.70: radius of the homeworld circle, ly (81)}
      SecPanK  : int;                                 {4.1.66: the slice shown in the panel + 1, 0 none}
      SecEvOK  : boolean;                             {4.1.66: the evidence of the ships seen is computed}
      SecNoAuto: boolean;                             {4.1.66: VPA64SECTn.INI auto=0 - no guess from ships}
      SecEv    : array [0..30,1..11] of double;       {4.1.66: weight of each race in each slice}
      SecEvT   : array [0..30,1..11] of int;          {4.1.66: first turn a ship of it was seen there}
      SecEvH   : array [0..30,1..11] of int;          {4.1.66: its hull}
      SecBest  : array [0..30] of int;                {4.1.68: the race of the slice - each race in one slice}
      SecTaken : array [1..11] of boolean;            {4.1.68: race given (by hand or the evidence)}
      SecLX,SecLY,SecLW : array [0..30] of int;       {4.1.68: where the slice names are on the screen}

{4.1.42: VPA64SECT<n>.INI - "slice=name", slice 1..30 counted from our own}
procedure SecLabLoad;
  var t : text;
      l : string;
      p,k,code : int;
  begin
    for k:=0 to 30 do begin SecLab[k]:=''; SecSet[k]:=0; SecRad[k]:=81 end;
    SecNoAuto:=No;
    if IOResult<>0 then ;
    Assign(t,addir+'VPA64SECT'+plstr+'.INI');
    {$I-} Reset(t); {$I+}
    if IOResult<>0 then Exit;
    while not Eof(t) do
    begin
      {$I-} ReadLn(t,l); {$I+}
      if IOResult<>0 then Break;
      p:=Pos('=',l);
      if (p<2) or (l[1]=';') then Continue;
      if (Copy(l,1,5)='auto=') or (Copy(l,1,5)='AUTO=') then begin SecNoAuto:=(Copy(l,6,1)='0'); Continue end;   {4.1.66}
      if (Length(l)>2) and (UpCase(l[1])='H') and (UpCase(l[2])='W') then                {4.1.66: hw<slice>=planet}
      begin
        Val(Copy(l,3,p-3),k,code);
        if (code=0) and (k>=1) and (k<=30) then begin Val(Copy(l,p+1,6),SecSet[k],code); if code<>0 then SecSet[k]:=0 end;
        Continue;
      end;
      if (Length(l)>1) and (UpCase(l[1])='R') and (l[2] in ['0'..'9']) then             {4.1.70: r<slice>=radius}
      begin
        Val(Copy(l,2,p-2),k,code);
        if (code=0) and (k>=0) and (k<=30) then
        begin
          Val(Copy(l,p+1,5),SecRad[k],code);
          if (code<>0) or (SecRad[k]<1) or (SecRad[k]>3000) then SecRad[k]:=81;   {4.1.73: A6 - any radius 1..3000}
        end;
        Continue;
      end;
      Val(Copy(l,1,p-1),k,code);
      if (code=0) and (k>=1) and (k<=30) then SecLab[k]:=Copy(l,p+1,20);
    end;
    Close(t);
  end;

procedure SecLabSave;
  var t : text;
      k : int;
  begin
    if SimBlock then Exit;      {4.1.48}
    if IOResult<>0 then ;
    Assign(t,addir+'VPA64SECT'+plstr+'.INI');
    {$I-} Rewrite(t); {$I+}
    if IOResult<>0 then Exit;
    WriteLn(t,'; VPA64 Shift-B: the names you gave the slices (Ctrl-K), slice=name;');
    WriteLn(t,'; slice 1 is +1 on the map, the last one is -1; yours is not named');
    for k:=1 to 30 do
      if SecLab[k]<>'' then WriteLn(t,k,'=',SecLab[k]);
    for k:=1 to 30 do                                  {4.1.66: homeworlds set by hand}
      if SecSet[k]>0 then WriteLn(t,'hw',k,'=',SecSet[k]);
    for k:=0 to 30 do                                  {4.1.70: circles not 81 ly}
      if SecRad[k]<>81 then WriteLn(t,'r',k,'=',SecRad[k]);
    if SecNoAuto then WriteLn(t,'auto=0');
    Close(t);
  end;

function SecAT2 (y,x:double) : double;   { ArcTan2 }
  begin
    if x>0 then SecAT2:=ArcTan(y/x)
    else if x<0 then begin if y>=0 then SecAT2:=ArcTan(y/x)+Pi else SecAT2:=ArcTan(y/x)-Pi end
    else if y>0 then SecAT2:=Pi/2
    else if y<0 then SecAT2:=-Pi/2
    else SecAT2:=0;
  end;

function MaxR (a,b:double) : double;
  begin
    if a>b then MaxR:=a else MaxR:=b;
  end;

{4.1.41: a race named in a text (a map marker): its short name, '' = none}
function SecRaceText (s:string) : string;
  const K : array [1..15] of string[6] = ('fed','liz','bird','fury','fasc','priv','cyb','borg','crys',
                                          'emp','rob','reb','col','horw','klin');
        N : array [1..15] of string[10] = ('Feds','Lizards','Bird Men','Fury','Fury','Privateers','Cyborg','Cyborg',
                                           'Crystals','Empire','Robots','Rebels','Colonies','Horwasp','Fury');
  var i : int;
  begin
    SecRaceText:='';
    for i:=1 to Length(s) do s[i]:=LowerCase(s[i]);
    for i:=1 to 15 do
      if Pos(K[i],s)>0 then begin SecRaceText:=N[i]; Exit end;
  end;

{4.1.68: the race a text names (slice name, map marker), 0 none }
function SecRaceId (s:string) : int;
  const K : array [1..15] of string[6] = ('fed','liz','bird','fury','fasc','priv','cyb','borg','crys',
                                          'emp','rob','reb','col','horw','klin');
        R : array [1..15] of int = (1,2,3,4,4,5,6,6,7,8,9,10,11,0,4);
  var i,q : int;
      n   : string;
  begin
    SecRaceId:=0;
    for i:=1 to Length(s) do s[i]:=LowerCase(s[i]);
    for i:=1 to 15 do
      if Pos(K[i],s)>0 then
      begin
        SecRaceId:=R[i];
        if Addon.NU then                         {4.1.85: "feds 2" - the second player of the race}
          for q:=1 to 11 do
            if (q<>R[i]) and (Race[q]=R[i]) then
            begin
              n:=RaceName[q]; Trim(n);
              if (n<>'') and (n[Length(n)] in ['2'..'9']) and (Pos(n[Length(n)],s)>0) then SecRaceId:=q;
            end;
        Exit;
      end;
  end;

{4.1.40: the pattern of the planets around a homeworld}
procedure SecCompute;
  var i,j,k,vc,cl,od,c81,c162,cother,own,best,minx,maxx,miny,maxy,np : int;
      d,dx,dy,a,ak,da,db,r,step : double;
      cand : array [1..NUM_PLANETS] of boolean;
      ok   : array [1..NUM_PLANETS] of boolean;
      bl,vl : longint;
  begin
    SecDone:=Yes; SecOK:=No; SecWhy:='';
    FillChar(SecHW,SizeOf(SecHW),0);
    SecLabLoad;                                    {4.1.42}
    vc:=NuSetInt('verycloseplanets'); cl:=NuSetInt('closeplanets');
    od:=NuSetInt('otherplanetsminhomeworlddist');
    if vc+cl=0 then begin SecWhy:='no homeworld pattern in the game settings'; Exit end;
    minx:=32000; maxx:=-32000; miny:=32000; maxy:=-32000; np:=0;
    for i:=1 to NUM_PLANETS do
    begin
      ok[i]:=(TTurn^.data^.xyplan[i,1]>0) and (TTurn^.data^.xyplan[i,1]<>-1) and not NuPlanetoid(i);
      if ok[i] then
      begin
        inc(np);
        if TTurn^.data^.xyplan[i,1]<minx then minx:=TTurn^.data^.xyplan[i,1];
        if TTurn^.data^.xyplan[i,1]>maxx then maxx:=TTurn^.data^.xyplan[i,1];
        if TTurn^.data^.xyplan[i,2]<miny then miny:=TTurn^.data^.xyplan[i,2];
        if TTurn^.data^.xyplan[i,2]>maxy then maxy:=TTurn^.data^.xyplan[i,2];
      end;
    end;
    if np<10 then begin SecWhy:='too few planets'; Exit end;
    SecCX:=(minx+maxx)/2; SecCY:=(miny+maxy)/2;
    for i:=1 to NUM_PLANETS do
    begin
      cand[i]:=No;
      if not ok[i] then Continue;
      c81:=0; c162:=0; cother:=0;
      for j:=1 to NUM_PLANETS do
        if ok[j] and (j<>i) then
        begin
          dx:=TTurn^.data^.xyplan[j,1]-TTurn^.data^.xyplan[i,1]; dy:=TTurn^.data^.xyplan[j,2]-TTurn^.data^.xyplan[i,2];
          d:=Sqrt(dx*dx+dy*dy);
          if d<=81 then inc(c81);
          if d<=162 then inc(c162)
          else if d<od then inc(cother);
        end;
      cand[i]:=(c81>=vc) and (c162=vc+cl) and (cother=0);
    end;
        { 4.1.41: a homeworld has always 50 degrees - known planets with another
      climate are none; ours is the one with the most colonists (at 50 degrees) }
    for i:=1 to NUM_PLANETS do
      if cand[i] and (TTurn^.data^.planet[i]<>nil) and (TTurn^.data^.planet[i]^.climate>=0) and
         (TTurn^.data^.planet[i]^.climate<>50) then cand[i]:=No;
    own:=0; bl:=-1;
    for i:=1 to NUM_PLANETS do
      if ok[i] and (TTurn^.data^.planet[i]<>nil) and (TTurn^.data^.planet[i]^.owner=player) then
      begin
        vl:=TTurn^.data^.planet[i]^.colonists;
        if TTurn^.data^.planet[i]^.climate=50 then vl:=vl+1000000000;
        if vl>bl then begin bl:=vl; own:=i end;
      end;
    if own=0 then begin SecWhy:='own homeworld not found'; Exit end;
    SecN:=0;
    for i:=1 to 30 do if NuPlName[i]<>'' then inc(SecN);
    if SecN<2 then SecN:=11;
    if SecN>30 then SecN:=30;
    dx:=TTurn^.data^.xyplan[own,1]-SecCX; dy:=TTurn^.data^.xyplan[own,2]-SecCY;
    SecR0:=Sqrt(dx*dx+dy*dy); SecA0:=SecAT2(dy,dx);
    SecRMax:=0;
    for i:=1 to NUM_PLANETS do
      if ok[i] then
      begin
        dx:=TTurn^.data^.xyplan[i,1]-SecCX; dy:=TTurn^.data^.xyplan[i,2]-SecCY;
        d:=Sqrt(dx*dx+dy*dy);
        if d>SecRMax then SecRMax:=d;
      end;
    SecRMax:=SecRMax+40;
    step:=2*Pi/SecN;
    SecHW[0]:=own;
    for k:=1 to SecN-1 do
    begin
      ak:=SecA0+k*step;
      best:=0; db:=1e9;
      for i:=1 to NUM_PLANETS do
        if cand[i] and (i<>own) then
        begin
          dx:=TTurn^.data^.xyplan[i,1]-SecCX; dy:=TTurn^.data^.xyplan[i,2]-SecCY;
          r:=Sqrt(dx*dx+dy*dy);
          a:=SecAT2(dy,dx)-ak;
          while a>Pi do a:=a-2*Pi;
          while a<-Pi do a:=a+2*Pi;
          { 4.1.41: the ring is not exact - planets.nu puts homeworlds some
            hundred ly nearer or farther; the angle counts most }
          if (Abs(r-SecR0)<=MaxR(SecR0*0.4,180)) and (Abs(a)<=step*0.45) then
          begin
            da:=Abs(a)/step*2+Abs(r-SecR0)/MaxR(SecR0*0.4,180);
            if da<db then begin db:=da; best:=i end;
          end;
        end;
      SecHW[k]:=best;
      if (SecSet[k]>0) and (SecSet[k]<=NUM_PLANETS) then SecHW[k]:=SecSet[k];   {4.1.66: set by hand}
    end;
    SecOK:=Yes;
    SecEvOK:=No;                                 {4.1.66: computed again when needed}
  end;

{4.1.41: the race seen most in each slice (planets with a known owner) }
procedure SecOwners (var who:array of int);
  var i,k,o,best : int;
      a,step,dx,dy,hx,hy : double;
      cnt : array [0..30,0..11] of int;
  begin
    FillChar(cnt,SizeOf(cnt),0);
    step:=2*Pi/SecN;
    for i:=1 to NUM_PLANETS do
    with TTurn^.data^ do
    begin
      o:=0;
      if planet[i]<>nil then o:=planet[i]^.owner;
      if (o<=0) and (eplan[i].owner>0) then o:=eplan[i].owner;
      if (o<1) or (o>11) or (o=player) or (xyplan[i,1]<=0) then Continue;
      dx:=xyplan[i,1]-SecCX; dy:=xyplan[i,2]-SecCY;
      if Sqrt(dx*dx+dy*dy)<SecR0*0.4 then Continue;      { the middle belongs to nobody }
      a:=SecAT2(dy,dx)-SecA0;
      while a<-step/2 do a:=a+2*Pi;
      while a>=2*Pi-step/2 do a:=a-2*Pi;
      k:=Round(a/step);
      if (k<0) or (k>=SecN) then Continue;
      { near the homeworld of the slice (162 ly - its own cluster) counts 10 times }
      if SecHW[k]>0 then begin hx:=xyplan[SecHW[k],1]; hy:=xyplan[SecHW[k],2] end
      else begin hx:=SecCX+SecR0*Cos(SecA0+k*step); hy:=SecCY+SecR0*Sin(SecA0+k*step) end;
      dx:=xyplan[i,1]-hx; dy:=xyplan[i,2]-hy;
      if Sqrt(dx*dx+dy*dy)<=162 then inc(cnt[k,o],10) else inc(cnt[k,o]);
    end;
    for k:=0 to SecN-1 do
    begin
      who[k]:=0; best:=0;
      for o:=1 to 11 do
        if cnt[k,o]>best then begin best:=cnt[k,o]; who[k]:=o end;
      { the homeworld found there decides, when we know its owner }
      if (SecHW[k]>0) and (TTurn^.data^.planet[SecHW[k]]<>nil) and
         (TTurn^.data^.planet[SecHW[k]]^.owner in [1..11]) and (TTurn^.data^.planet[SecHW[k]]^.owner<>player) then
        who[k]:=TTurn^.data^.planet[SecHW[k]]^.owner;
    end;
  end;

{4.1.41: a map marker with a race name near the homeworld of slice k}
function SecMarkRace (k:int) : string;
  var i : int;
      hx,hy,dx,dy,step : double;
      rn : string;
  begin
    SecMarkRace:='';
    step:=2*Pi/SecN;
    with TTurn^.data^ do
    begin
      if SecHW[k]>0 then begin hx:=xyplan[SecHW[k],1]; hy:=xyplan[SecHW[k],2] end
      else begin hx:=SecCX+SecR0*Cos(SecA0+k*step); hy:=SecCY+SecR0*Sin(SecA0+k*step) end;
      if mark=nil then Exit;
      for i:=1 to nmark do
        if mark^[i].mtype<>mrkNone then
        begin
          dx:=mark^[i].x-hx; dy:=mark^[i].y-hy;
          if Sqrt(dx*dx+dy*dy)>200 then Continue;
          rn:=SecRaceText(GetMarkText(i));
          if rn<>'' then begin SecMarkRace:=rn; Exit end;
        end;
    end;
  end;

{4.1.66: the initials of a hull: Lizard Class Cruiser - LCC }
function HullShort (h:int) : string;
  var s,r : string;
      i : int;
  begin
    r:='';
    if (h<1) or (h>NUM_HULLS) then begin HullShort:='?'; Exit end;
    s:=' '+Hulls[h].name;
    for i:=2 to Length(s) do
      if (s[i-1]=' ') and (s[i]<>' ') and (Length(r)<4) then r:=r+UpCase(s[i]);
    HullShort:=r;
  end;

{4.1.66: which race came from which slice - every foreign ship the first time
  it was seen (all turns in the database). A ship seen in turn t can be at
  most 81 ly x t from its homeworld; the nearer and the earlier, the more it
  counts. }
procedure SecEvidence;
  var t : tptr;
      i,k,r,h,tu : int;
      seen : array [1..NUM_SHIPS] of byte;
      hx,hy,d,lim,w,step : double;
      loaded : boolean;
      fixed : array [0..30] of boolean;
      bw : double;
      bk,br : int;
  begin
    SecEvOK:=Yes;
    FillChar(SecBest,SizeOf(SecBest),0);
    FillChar(SecTaken,SizeOf(SecTaken),0);
    FillChar(SecEv,SizeOf(SecEv),0);
    FillChar(SecEvT,SizeOf(SecEvT),0);
    FillChar(SecEvH,SizeOf(SecEvH),0);
    if SecNoAuto or not SecOK then Exit;
    FillChar(seen,SizeOf(seen),0);
    step:=2*Pi/SecN;
    t:=TRoot;
    while t<>nil do
    begin
      loaded:=No;
      if t^.data=nil then loaded:=LoadTurnData(t);
      if t^.data<>nil then
        for i:=1 to NUM_SHIPS do
          with t^.data^ do
            if (ship[i]<>nil) and (ship[i]^.owner>=1) and (ship[i]^.owner<=11) and (ship[i]^.owner<>player)
               and (ship[i]^.when=t^.turn) and (seen[i]<>ship[i]^.owner) then
            begin
              seen[i]:=ship[i]^.owner;
              r:=ship[i]^.owner; h:=ship[i]^.hull; tu:=t^.turn; if tu<1 then tu:=1;
              lim:=81.0*tu+81;
              for k:=1 to SecN-1 do
              begin
                if SecHW[k]>0 then begin hx:=xyplan[SecHW[k],1]; hy:=xyplan[SecHW[k],2] end
                else begin hx:=SecCX+SecR0*Cos(SecA0+k*step); hy:=SecCY+SecR0*Sin(SecA0+k*step) end;
                d:=Sqrt(Sqr(ship[i]^.x-hx)+Sqr(ship[i]^.y-hy));
                if d>=lim then Continue;
                w:=(1-d/lim)/tu;
                if (h>=1) and (h<=NUM_HULLS) and (Hulls[h].weapons=0) and (Hulls[h].launchers=0) and
                   (Hulls[h].bays=0) then w:=w*0.2;      {4.1.68: freighters - every race has them}
                SecEv[k,r]:=SecEv[k,r]+w;
                if (SecEvT[k,r]=0) or (tu<SecEvT[k,r]) then begin SecEvT[k,r]:=tu; SecEvH[k,r]:=h end;
              end;
            end;
      if loaded and (t<>TEnd) and (t<>TTurn) then DisposeTurnData(t);
      t:=t^.next;
    end;
    { 4.1.68: each race in one slice only - the races you gave a slice (name,
      map marker) and your own first, then the strongest evidence }
    FillChar(fixed,SizeOf(fixed),0);
    if (player>=1) and (player<=11) then SecTaken[player]:=Yes;
    for k:=1 to SecN-1 do
    begin
      if SecLab[k]<>'' then begin fixed[k]:=Yes; r:=SecRaceId(SecLab[k]) end
      else r:=SecRaceId(SecMarkRace(k));
      if (r>=1) and (r<=11) then begin SecTaken[r]:=Yes; fixed[k]:=Yes end;
    end;
    repeat
      bw:=0; bk:=0; br:=0;
      for k:=1 to SecN-1 do
        if (not fixed[k]) and (SecBest[k]=0) then
          for r:=1 to 11 do
            if (not SecTaken[r]) and (SecEv[k,r]>bw) then begin bw:=SecEv[k,r]; bk:=k; br:=r end;
      if bk>0 then begin SecBest[bk]:=br; SecTaken[br]:=Yes end;
    until bk=0;
  end;

{4.1.66: the race the ships point to for slice k: "Lizards? T7 LCC", '' none }
function SecEvText (k:int; var rn:string) : boolean;
  var r,best : int;
      tot : double;
      s : string;
  begin
    SecEvText:=No; rn:='';
    if not SecEvOK then SecEvidence;
    if (k<1) or (k>30) then Exit;
    best:=SecBest[k];                    {4.1.68: each race in one slice}
    tot:=0;
    if (best<1) or (best>11) then Exit;
    s:=RaceName[best]; Trim(s);
    rn:=s+'? T'+NStr0(SecEvT[k,best])+' '+HullShort(SecEvH[k,best]);
    SecEvText:=Yes;
  end;

procedure DrawSectors (erase:boolean);   {4.1.40: Shift-B}
  const SXMax = 1500;
  var k,xx,yy,x2,y2,r : int;
      ne,nep,nos,nsw,ncap,np,lo,hi,pass,a,j : int;              {4.1.42}
      sx,sy : array [1..SXMax] of int;
      inside : boolean;
      ak,step : double;
      t : string[30];
      rn : string;
      who : array [0..30] of int;
  procedure SC (c:byte);
    begin
      if erase then SetColor(Black) else SetColor(c);
    end;
  begin
    if not SecDone then SecCompute;
    if not SecOK then
    begin
      SC(LightRed);
      OutTextXY(4,466,'Shift-B: '+SecWhy);
      Exit;
    end;
    SetViewPort(0,0,479,479,ClipOn);
    step:=2*Pi/SecN;
    SecOwners(who);                                {4.1.41}
    { 4.1.42: who sees what - scan range dotted, sensor sweep 200 ly dashed; of several
      objects only the outline. Enemy ships of this turn: red / orange. Ours: ships
      green, planets light green (scan), our ships green dashed (sweep) }
    ne:=0;
    for k:=1 to NUM_SHIPS do
      with TTurn^.data^ do
        if (ne<SXMax) and (ship[k]<>nil) and (ship[k]^.owner>0) and (ship[k]^.owner<>player)
           and (ship[k]^.when=TTurn^.turn) then
        begin
          inc(ne);
          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[ne],sy[ne]);
        end;
    nep:=ne;                                       {4.1.43: known enemy planets}
    for k:=1 to NuMaxPlan do
      with TTurn^.data^ do
        if (nep<SXMax) and (planet[k]<>nil) and (planet[k]^.owner>0) and (planet[k]^.owner<=11)
           and (planet[k]^.owner<>player) and (xyplan[k,1]>=0) then
        begin
          inc(nep);
          Abs2Scr(xyplan[k,1],xyplan[k,2],sx[nep],sy[nep]);
        end;
    nos:=nep;
    for k:=1 to NUM_SHIPS do
      with TTurn^.data^ do
        if (nos<SXMax) and (ship[k]<>nil) and (ship[k]^.owner=player) and (ship[k]^.when=TTurn^.turn)
           and (ship[k]^.mission=5) then           {4.1.44: first the sweeping ones}
        begin
          inc(nos);
          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[nos],sy[nos]);
        end;
    nsw:=nos; ncap:=nos;
    for pass:=1 to 2 do                            {4.1.45: then those that could sweep, then the rest}
      for k:=1 to NUM_SHIPS do
        with TTurn^.data^ do
          if (nos<SXMax) and (ship[k]<>nil) and (ship[k]^.owner=player) and (ship[k]^.when=TTurn^.turn)
             and (ship[k]^.mission<>5) and
             ((pass=1)<>IsShipFunc3(ship[k]^,SPC_Bioscan,SPC_FullBioscan,-1)) then
          begin
            inc(nos);
            Abs2Scr(ship[k]^.x,ship[k]^.y,sx[nos],sy[nos]);
            if pass=1 then ncap:=nos;
          end;
    np:=nos;
    for k:=1 to NuMaxPlan do
      with TTurn^.data^ do
        if (np<SXMax) and (planet[k]<>nil) and (planet[k]^.owner=player) and (xyplan[k,1]>=0) then
        begin
          inc(np);
          Abs2Scr(xyplan[k,1],xyplan[k,2],sx[np],sy[np]);
        end;
    for pass:=1 to 5 do
    begin
      case pass of
        1 : begin lo:=1;     hi:=nep; r:=long(NuShipScan)*ratio2 div ratio1 end;
        2 : begin lo:=1;     hi:=ne;  r:=long(200)*ratio2 div ratio1 end;
        3 : begin lo:=nep+1; hi:=np;  r:=long(NuShipScan)*ratio2 div ratio1 end;
        4 : begin lo:=nep+1; hi:=nsw; r:=long(200)*ratio2 div ratio1 end;   {4.1.44: on Sensor Sweep}
        5 : begin lo:=nep+1; hi:=ncap; r:=long(200)*ratio2 div ratio1 end;  {4.1.45: could sweep}
      end;
      if r<2 then Continue;
      for k:=lo to hi do
      begin
        case pass of
          1 : SC(Red);                              {4.1.44}
          2 : SC(LightRed);
          3 : if k<=nos then SC(Green) else SC(LightGreen);
          4 : SC(LightGreen);
          5 : SC(Green);
        end;
        if (sx[k]+r<0) or (sx[k]-r>479) or (sy[k]+r<0) or (sy[k]-r>479) then Continue;
        for a:=0 to 179 do
        begin
          ak:=a*Pi/90;
          xx:=sx[k]+Round(r*Cos(ak)); yy:=sy[k]+Round(r*Sin(ak));
          inside:=No;
          for j:=lo to hi do
            if (j<>k) and (Sqr(long(xx-sx[j]))+Sqr(long(yy-sy[j]))<Sqr(long(r)-1)) then
            begin inside:=Yes; Break end;
          if inside then Continue;
          if pass=5 then
          begin
            if (a mod 6=0) then
            begin
              ak:=(a+2)*Pi/90;
              Line(xx,yy,sx[k]+Round(r*Cos(ak)),sy[k]+Round(r*Sin(ak)));
            end;
          end
          else if odd(pass) then
          begin
            if (a mod 2=0) and (xx>=0) and (xx<=479) and (yy>=0) and (yy<=479) then PutPixel(xx,yy,GetColor);
          end
          else if (a div 3) mod 2=0 then
          begin
            ak:=(a+1)*Pi/90;
            Line(xx,yy,sx[k]+Round(r*Cos(ak)),sy[k]+Round(r*Sin(ak)));
          end;
        end;
      end;
    end;
    for k:=0 to SecN-1 do
    begin
      { border between slice k and k+1 }
      ak:=SecA0+(k+0.5)*step;
      Abs2Scr(Round(SecCX),Round(SecCY),xx,yy);
      Abs2Scr(Round(SecCX+SecRMax*Cos(ak)),Round(SecCY+SecRMax*Sin(ak)),x2,y2);
      SetLineStyle(DashedLn,0,NormWidth);
      SC(DarkGray);
      Line(xx,yy,x2,y2);
      SetLineStyle(SolidLn,0,NormWidth);
      { the homeworld of slice k: found (circle of warp 9 = 81 ly) or expected (cross) }
      ak:=SecA0+k*step;
      r:=MinL(30000,long(SecRad[k])*ratio2 div ratio1);   {4.1.70; 4.1.73: A6 - large circles}
      if SecHW[k]>0 then
      begin
        Abs2Scr(TTurn^.data^.xyplan[SecHW[k],1],TTurn^.data^.xyplan[SecHW[k],2],xx,yy);
        if k=0 then SC(LightGreen) else SC(LightRed);
        if (k=0) or (SecSet[k]>0) then DrawWCircle(xx,yy,r) else DashDotWCircle(xx,yy,r);   {4.1.66: set by hand - solid}
      end
      else begin
        Abs2Scr(Round(SecCX+SecR0*Cos(ak)),Round(SecCY+SecR0*Sin(ak)),xx,yy);
        SC(Brown);
        Line(xx-4,yy-4,xx+4,yy+4); Line(xx-4,yy+4,xx+4,yy-4);
      end;
      { slice number seen from us, outside on the rim }
      if k=0 then t:='you'
      else if k<=SecN div 2 then t:='+'+NStr0(k)
      else t:='-'+NStr0(SecN-k);
      rn:='';
      if (k>0) and (SecLab[k]<>'') then t:=t+' '+SecLab[k]     {4.1.42: your own name for it first}
      else begin
      if k>0 then rn:=SecMarkRace(k);              {4.1.41: your map marker decides}
      if rn<>'' then t:=t+' '+rn
      else if (k>0) and SecEvText(k,rn) then t:=t+' '+rn     {4.1.66: the ships seen}
      else if (k>0) and (who[k]>0) and ((who[k]>11) or not SecTaken[who[k]]) then   {4.1.41: else the race seen most there; 4.1.68 not given elsewhere}
      begin
        rn:=RaceName[who[k]]; Trim(rn);
        t:=t+' '+rn+'?';
      end;
      end;
      if SecHW[k]>0 then                           {4.1.68: the name at its own circle}
      begin
        Abs2Scr(TTurn^.data^.xyplan[SecHW[k],1],TTurn^.data^.xyplan[SecHW[k],2],xx,yy);
        yy:=yy-r-8;
      end
      else begin
        Abs2Scr(Round(SecCX+SecR0*Cos(ak)),Round(SecCY+SecR0*Sin(ak)),xx,yy);
        yy:=yy-12;
      end;
      if (k>0) and (SecLab[k]<>'') then SC(White) else SC(IIF(k=0,LightGreen,Brown));
      xx:=xx-Length(t)*4;                          {4.1.42: the whole name inside the map}
      if xx+Length(t)*8>477 then xx:=477-Length(t)*8;
      if xx<2 then xx:=2;
      if yy<6 then yy:=6;
      if yy>470 then yy:=470;
      SecLX[k]:=xx; SecLY[k]:=yy-4; SecLW[k]:=Length(t)*8;   {4.1.68}
      OutTextXY(xx,yy-4,t);
      t:='';
      OutTextXY(xx-Length(t)*4,yy-4,t);
    end;
    SetViewPort(0,0,639,479,ClipOn);
  end;

{4.1.66: the slice whose homeworld circle (81 ly) holds the point, -1 none }
function SecAtPoint (ax,ay:int) : int;
  var k : int;
      hx,hy,step : double;
  begin
    SecAtPoint:=-1;
    if not SecDone then SecCompute;
    if not SecOK then Exit;
    step:=2*Pi/SecN;
    for k:=0 to SecN-1 do
    begin
      if SecHW[k]>0 then begin hx:=TTurn^.data^.xyplan[SecHW[k],1]; hy:=TTurn^.data^.xyplan[SecHW[k],2] end
      else begin hx:=SecCX+SecR0*Cos(SecA0+k*step); hy:=SecCY+SecR0*Sin(SecA0+k*step) end;
      if Sqr(ax-hx)+Sqr(ay-hy)<=1.0*SecRad[k]*SecRad[k] then begin SecAtPoint:=k; Exit end;   {4.1.70}
    end;
  end;

{4.1.68: the slice whose name is under the pointer, -1 none }
function SecAtLabel : int;
  var k : int;
  begin
    SecAtLabel:=-1;
    if not SecOK then Exit;
    for k:=0 to SecN-1 do
      if (SecLW[k]>0) and (MouseX>=SecLX[k]) and (MouseX<SecLX[k]+SecLW[k]) and
         (MouseY>=SecLY[k]-2) and (MouseY<=SecLY[k]+9) then begin SecAtLabel:=k; Exit end;
  end;

function SecName (k:int) : string;          {4.1.66: "+2", "-1", "you"}
  begin
    if k=0 then SecName:='you'
    else if k<=SecN div 2 then SecName:='+'+NStr0(k)
    else SecName:='-'+NStr0(SecN-k);
  end;

{4.1.66: the panel on the right for slice k }
procedure SecPanel (k:int);
  var rn,src : string;
      who : array [0..30] of int;
      p : int;
  begin
    PanClear;
    PanLine(Yellow,'Slice '+SecName(k));
    if k>0 then
    begin
      rn:=''; src:='';
      if SecLab[k]<>'' then begin rn:=SecLab[k]; src:='your name' end
      else begin
        rn:=SecMarkRace(k);
        if rn<>'' then src:='map marker'
        else if SecEvText(k,rn) then src:='first ship seen'
        else begin
          SecOwners(who);
          if (who[k]>0) and ((who[k]>11) or not SecTaken[who[k]]) then begin rn:=RaceName[who[k]]; Trim(rn); rn:=rn+'?'; src:='seen most' end;
        end;
      end;
      if rn<>'' then PanLine(White,rn) else PanLine(DarkGray,'race unknown');
      if src<>'' then PanLine(DarkGray,'('+src+')');
      if (src='first ship seen') and (SecBest[k]>=1) and (SecEvH[k,SecBest[k]]>=1) and (SecEvH[k,SecBest[k]]<=NUM_HULLS) then
      begin                                        {4.1.68: the whole hull name}
        rn:=Hulls[SecEvH[k,SecBest[k]]].name; Trim(rn);
        PanLine(DarkGray,'T'+NStr0(SecEvT[k,SecBest[k]])+' '+Copy(rn,1,15));
      end;
    end;
    p:=SecHW[k];
    if p>0 then
    begin
      PanLine(LightGray,'HW: planet '+NStr0(p));
      if k=0 then PanLine(DarkGray,'(your homeworld)')
      else if SecSet[k]>0 then PanLine(LightGreen,'(set by hand)')
      else PanLine(DarkGray,'(a guess)');
    end
    else PanLine(DarkGray,'HW: not found');
    PanLine(DarkGray,'HW circle: '+NStr0(SecRad[k])+' ly');   {4.1.70}
    if k>0 then
    begin
      PanLine(LightGray,'Ctrl-K: name');
      PanLine(LightGray,'Ctrl-J: homeworld');   {4.1.73: A6 - was Ctrl-L}
    end;
    PanLine(LightGray,'Ctrl-H: circle');        {4.1.73: A6}
  end;

{4.1.66: from MouseMove - the panel follows the pointer on layer B }
procedure SecHover;
  var ax,ay,k : int;
  begin
    if not (Addon.NU and NuShowB) or (lock<>0) or WebChoosing then
    begin
      if SecPanK>0 then begin PanClear; SecPanK:=0 end;
      Exit;
    end;
    Scr2Abs(MouseX,MouseY,ax,ay);
    k:=SecAtLabel;                                 {4.1.68: the name counts too}
    if k<0 then k:=SecAtPoint(ax,ay);
    if k+1=SecPanK then Exit;
    SecPanK:=k+1;
    if k<0 then PanClear else SecPanel(k);
  end;

{4.1.73: A6 - Ctrl-J and Ctrl-Enter both come as 10 (ptccrt): it is Ctrl-J only while the
  J key is held and Enter is not (GetAsyncKeyState); else Ctrl-Enter as before}
{$IFDEF WINDOWS}
function SecAsyncKey (vk:longint) : smallint; stdcall; external 'user32.dll' name 'GetAsyncKeyState';
{$ENDIF}
function SecCtrlJ : boolean;
  begin
{$IFDEF WINDOWS}
    SecCtrlJ:=((SecAsyncKey(Ord('J')) and $8000)<>0) and ((SecAsyncKey($0D) and $8000)=0);
{$ELSE}
    SecCtrlJ:=No;
{$ENDIF}
  end;

{4.1.73: A6 - Ctrl-H and Backspace both come as 8: Ctrl-H while Ctrl or the H key is held
  (and Backspace is not)}
function SecCtrlH : boolean;
  begin
{$IFDEF WINDOWS}
    SecCtrlH:=((KbdFlags and KbdCtrl<>0) or ((SecAsyncKey(Ord('H')) and $8000)<>0)) and
              ((SecAsyncKey($08) and $8000)=0);
{$ELSE}
    SecCtrlH:=KbdFlags and KbdCtrl<>0;
{$ENDIF}
  end;

{4.1.73: A6 - the slice for Ctrl-J / Ctrl-H: its name or circle under the pointer; with
  angle also the slice the pointer is in by its direction from the centre; -1 none }
function SecUnderPtr (angle:boolean) : int;
  var ax,ay,k : int;
      a,step  : double;
  begin
    SecUnderPtr:=-1;
    if not SecDone then SecCompute;
    if not SecOK then Exit;
    Scr2Abs(MouseX,MouseY,ax,ay);
    k:=SecAtLabel;
    if k<0 then k:=SecAtPoint(ax,ay);
    if (k<0) and angle then
    begin
      step:=2*Pi/SecN;
      a:=SecAT2(ay-SecCY,ax-SecCX)-SecA0;
      while a<-step/2 do a:=a+2*Pi;
      while a>=2*Pi-step/2 do a:=a-2*Pi;
      k:=Round(a/step);
      if (k<0) or (k>=SecN) then k:=-1;
    end;
    SecUnderPtr:=k;
  end;

{4.1.73: A6 - the centre of the circle of slice k: the homeworld found, else the X}
procedure SecCentre (k:int; var cx,cy:double);
  begin
    if SecHW[k]>0 then begin cx:=TTurn^.data^.xyplan[SecHW[k],1]; cy:=TTurn^.data^.xyplan[SecHW[k],2] end
    else begin cx:=SecCX+SecR0*Cos(SecA0+k*2*Pi/SecN); cy:=SecCY+SecR0*Sin(SecA0+k*2*Pi/SecN) end;
  end;

{4.1.73: A6 - the circle of slice k on the map (white, solid)}
procedure SecDrawCircle (k:int);
  var cx,cy : double;
      xx,yy : int;
  begin
    SecCentre(k,cx,cy);
    SetViewPort(0,0,479,479,ClipOn);
    Abs2Scr(Round(cx),Round(cy),xx,yy);
    SetColor(White);
    DrawWCircle(xx,yy,MinL(30000,long(SecRad[k])*ratio2 div ratio1));
    SetViewPort(0,0,639,479,ClipOn);
  end;

{4.1.73: A6 - Ctrl-H: the radius of the circle of slice k, typed in the panel; Yes = changed}
function SecEditRad (k:int) : boolean;
  var ss : string;
      v,code : int;
  begin
    SecEditRad:=No;
    PanLine(Yellow,'HW circle [ly]:');
    ss:=GetStrMore(MX0,PanY,4,NStr0(SecRad[k]));
    if GetStrKey=27 then Exit;
    Trim(ss);
    Val(ss,v,code);
    if (code<>0) or (v<1) or (v>3000) then Exit;
    if v=SecRad[k] then Exit;
    SecRad[k]:=v;
    SecLabSave;
    SecEditRad:=Yes;
  end;

{4.1.73: A6 - Ctrl-H on layer B with the pointer in a slice circle (or on its name)}
procedure SecCircle;
  var k : int;
  begin
    k:=SecUnderPtr(No);
    if k<0 then Exit;
    DrawMap(Yes);
    SecDrawCircle(k);
    SecPanel(k);
    SecEditRad(k);
    SecPanK:=0;
    PanClear;
    DrawMap(Yes);
  end;

{4.1.66: Ctrl-L - the homeworld of the slice under the pointer by hand.
 4.1.73: A6 - now Ctrl-J, and only the planets INSIDE the circle of the slice (around the
  homeworld found, else around the X) can be chosen: arrows or a click choose, Enter,
  Ctrl-Enter or a double click set, Del back to the guess, Ctrl-H the circle, Esc back }
procedure SecChooseHW;
  const NMax = 250;
  var ax,ay,k,i,j,n,cur,top,xx,yy : int;
      cx,cy,d,td : double;
      pl : array [1..NMax] of int;
      dd : array [1..NMax] of double;
      kk : word;
      lt : longint;
  procedure Build;                     {the planets within the circle, nearest first}
    var q,jj,tq : int;
    begin
      n:=0;
      for q:=1 to NUM_PLANETS do
        with TTurn^.data^ do
          if (xyplan[q,1]>=0) and not NuPlanetoid(q) then
          begin
            d:=Sqrt(Sqr(xyplan[q,1]-cx)+Sqr(xyplan[q,2]-cy));
            if d>SecRad[k] then Continue;
            if n<NMax then inc(n) else if d>=dd[n] then Continue;
            pl[n]:=q; dd[n]:=d;
            jj:=n;
            while (jj>1) and (dd[jj-1]>dd[jj]) do
            begin tq:=pl[jj]; pl[jj]:=pl[jj-1]; pl[jj-1]:=tq; td:=dd[jj]; dd[jj]:=dd[jj-1]; dd[jj-1]:=td; dec(jj) end;
          end;
      cur:=1; top:=1;
      for q:=1 to n do if pl[q]=SecHW[k] then cur:=q;
    end;
  begin
    k:=SecUnderPtr(Yes);
    if k<0 then Exit;
    if k=0 then
    begin
      Clear(0,464,479,479);
      SetColor(Yellow);
      OutTextXY(4,466,'Ctrl-J: your own slice - put the cursor into another');
      Exit;
    end;
    lt:=0;
    SecCentre(k,cx,cy);
    Build;
    ClickKeys:=Yes;
    repeat
      DrawMap(Yes);
      SecDrawCircle(k);
      SetViewPort(0,0,479,479,ClipOn);
      if n>0 then
      begin
        Abs2Scr(TTurn^.data^.xyplan[pl[cur],1],TTurn^.data^.xyplan[pl[cur],2],xx,yy);
        SetColor(Yellow);
        Circle(xx,yy,7);
      end
      else begin
        Clear(0,464,479,479);
        SetColor(Yellow);
        OutTextXY(4,466,'No planet in the circle - enlarge it with Ctrl-H');
      end;
      SetViewPort(0,0,639,479,ClipOn);
      PanClear;
      PanLine(Yellow,'Slice '+SecName(k)+': homeworld');
      PanLine(LightGray,'HW circle: '+NStr0(SecRad[k])+' ly');
      if n=0 then
      begin
        PanLine(LightRed,'No planet in the');
        PanLine(LightRed,'circle - enlarge');
        PanLine(LightRed,'it with Ctrl-H');
      end;
      if cur<top then top:=cur;
      if cur>top+9 then top:=cur-9;
      for i:=top to Min(n,top+9) do
        PanLine(IIF(i=cur,White,DarkGray),NStr0(pl[i])+'  '+NStr0(Round(dd[i]))+' ly'+Copy(' *',1,2*Ord(pl[i]=SecSet[k])));
      if n>0 then
      begin
        PanLine(LightGray,'Up/Down, click:');
        PanLine(LightGray,'  planet');
        PanLine(LightGray,'Enter, Ctrl-Enter,');
        PanLine(LightGray,'double click: set');
      end;
      PanLine(LightGray,'Ctrl-H: circle');
      PanLine(LightGray,'Del: the guess');
      PanLine(LightGray,'Esc: back');
      kk:=ReadKey;
      if (kk=8) and SecCtrlH then         {Ctrl-H (not Backspace): the circle}
      begin
        ClickKeys:=No;
        if SecEditRad(k) then Build;
        ClickKeys:=Yes;
        kk:=0;
      end;
      if kk=10 then kk:=13;
      if (kk=13) and (n=0) then kk:=0;
      if (kk=$FD00) and (n>0) then       {a click picks the nearest planet in the circle; again or with Ctrl: set}
      begin
        Scr2Abs(MouseX,MouseY,ax,ay);
        if Sqr(1.0*ax-cx)+Sqr(1.0*ay-cy)<=Sqr(1.0*SecRad[k]+5) then
        begin
          j:=cur; d:=1E12;
          for i:=1 to n do
          begin
            td:=Sqr(1.0*TTurn^.data^.xyplan[pl[i],1]-ax)+Sqr(1.0*TTurn^.data^.xyplan[pl[i],2]-ay);
            if td<d then begin d:=td; j:=i end;
          end;
          if (j=cur) and ((KbdFlags and KbdCtrl<>0) or ((MsTimer-lt>=0) and (MsTimer-lt<500))) then kk:=13;
          cur:=j; lt:=MsTimer;
        end;
      end;
      if n>0 then
        case kk of
          $4800 : if cur>1 then dec(cur);
          $5000 : if cur<n then inc(cur);
          $4900 : cur:=Max(1,cur-10);
          $5100 : cur:=Min(n,cur+10);
        end;
    until (kk=13) or (kk=27) or (kk=$5300);
    ClickKeys:=No;
    if kk<>27 then
    begin
      if kk=13 then SecSet[k]:=pl[cur] else SecSet[k]:=0;
      SecLabSave;
      SecDone:=No;
    end;
    SecPanK:=0;
    PanClear;
    DrawMap(Yes);
  end;

{4.1.42: Ctrl-K - the player names the slice under the cursor}
procedure SecLabel;
  var ax,ay,k : int;
      a,step  : double;
      s       : string[40];
  begin
    if not SecDone then SecCompute;
    if not SecOK then Exit;
    Scr2Abs(MouseX,MouseY,ax,ay);
    step:=2*Pi/SecN;
    a:=SecAT2(ay-SecCY,ax-SecCX)-SecA0;
    while a<-step/2 do a:=a+2*Pi;
    while a>=2*Pi-step/2 do a:=a-2*Pi;
    k:=Round(a/step);
    if SecAtLabel>=0 then k:=SecAtLabel                 {4.1.68: the name or the circle under the pointer first}
    else if SecAtPoint(ax,ay)>=0 then k:=SecAtPoint(ax,ay);
    if (k<0) or (k>=SecN) then Exit;
    Clear(0,464,479,479);
    SetColor(Yellow);
    if k=0 then
    begin
      OutTextXY(4,466,'Ctrl-K: this is your own slice - put the cursor into another');
      Exit;
    end;
    Clear(0,464,479,479);
    SecPanel(k);                                   {4.1.66: typed in the panel on the right}
    PanLine(Yellow,'Name (empty: auto):');
    s:=GetStrMore(MX0,PanY,16,SecLab[k]);
    SecPanK:=0;
    if GetStrKey=27 then begin PanClear; Exit end;
    Trim(s);
    DrawSectors(Yes);
    SecLab[k]:=s;
    SecLabSave;
    Clear(0,0,479,479);
  end;

procedure DrawStellar (erase:boolean);   {4.1.2: erase = paint everything black}
  var   i,k,xx,yy,r,st : int;
  procedure SC (c:byte);
    begin
      if erase then SetColor(Black) else SetColor(c);
    end;
  begin
    NuAddDebris;
    SetLineStyle(SolidLn,0,NormWidth);
    for i:=1 to NuStN do
    with NuSt[i] do
    begin
      Abs2Scr(x,y,xx,yy);
      case kind of
        stDebris :                      {4.1.10}
          begin
            SC(Brown);
            DrawWCircle(xx,yy,long(r1)*ratio2 div ratio1);
          end;
        stStar :
          begin
            r:=long(r1)*ratio2 div ratio1;
            SC(IIF(NuNeutronStar(i),LightCyan,Yellow));
            DrawWCircle(xx,yy,r);
            if r>3 then DrawWCircle(xx,yy,r-1);
            SC(IIF(NuNeutronStar(i),Cyan,LightRed));
            DashDotWCircle(xx,yy,long(r2)*ratio2 div ratio1);
          end;
        stNebula :
          if (xx>=4) and (xx<=475) and (yy>=4) and (yy<=475) then
          begin
            SC(LightMagenta);
            Line(xx-3,yy,xx,yy-3); Line(xx,yy-3,xx+3,yy);
            Line(xx+3,yy,xx,yy+3); Line(xx,yy+3,xx-3,yy);
            PutPixel(xx,yy,IIF(erase,Black,LightMagenta));
          end;
        stBlackHole :
          begin
            SC(White);
            r:=long(r1)*ratio2 div ratio1;
            DrawWCircle(xx,yy,r);
            if r>3 then DrawWCircle(xx,yy,r-1);
            if long(a)*ratio2 div ratio1>=3 then st:=1 else st:=3;
            k:=st;
            while k<=9 do
            begin
              SC(IIF(k=9,LightGray,DarkGray));
              DrawWCircle(xx,yy,long(r1+k*a)*ratio2 div ratio1);
              Inc(k,st);
            end;
          end;
      end;
    end;
    if erase or (ltype<>LockX) then NuNebOn:=0     {4.1.6: circle of the nebula that is clicked}
    else begin
      i:=lock and LockLo;
      if (i>=1) and (i<=NuStN) and (NuSt[i].kind=stNebula) then NuNebOn:=i else NuNebOn:=0;
    end;
    if NuNebOn>0 then
    begin
      Abs2Scr(NuSt[NuNebOn].x,NuSt[NuNebOn].y,xx,yy);
      SetColor(Magenta);
      DrawWCircle(xx,yy,long(NuSt[NuNebOn].r1)*ratio2 div ratio1);
    end;
  end;

{ 4.1.1: what the course of a ship means near stellar objects.  The rules are
  those of the planets.nu client: a course that comes closer than radius+1 to
  the core of a star or black hole is lethal; so is a debris disk for hulls
  of 200 kt and more and four freighters (not warned for the Evil Empire); in
  the ergosphere the warp must not be higher than the number of the band the
  ship ends in; radiation = Ceil(temp/100*(1-distance/Sqrt(mass))), highest
  value along this turn's way. }
{ 4.1.14: the radiation a ship takes, as getPathRadiation and radiationEffect
  of the planets.nu client: every turn of the course counts, a towed ship goes
  the way of its tug, a ship that stays at an own planet with a radiation
  shielded starbase is safe, a chunnel is safe. }
function StellarRadiation (sh:sptr) : long;
  const Shielded : array [1..29] of int =
          (6,33,34,35,36,37,38,39,40,41,68,93,1068,1093,1033,1006,2006,3033,2033,1041,
           1039,107,120,1034,1038,2038,1058,2048,2034);
  var   mv           : sptr;
        i,id,h,mis   : long;
        rad,x2,y2    : long;
        d,spd        : double;
        code,tgt     : long;
        fcs          : string[3];
  begin
    StellarRadiation:=0;
    if (not Addon.NU) or (sh=nil) or (NuStN=0) then Exit;
    if (sh^.hull<1) or (sh^.x<0) then Exit;
    if (sh^.owner>=1) and (sh^.owner<=NUM_RACES) then if Race[sh^.owner]=9 then Exit;
    h:=NuHullOf(sh^.hull);
    for i:=1 to 29 do if h=Shielded[i] then Exit;
    mis:=sh^.mission; if mis>=900 then Dec(mis,900);
    mv:=sh; id:=0;
    with TTurn^.data^ do
    begin
      for i:=1 to NUM_SHIPS do if ship[i]=sh then begin id:=i; Break end;
      if id>0 then
        for i:=1 to NUM_SHIPS do
          if (ship[i]<>nil) and (i<>id) then
            if (ship[i]^.mission mod 900=7) and (ship[i]^.tow_ship=id) and
               (ship[i]^.x=sh^.x) and (ship[i]^.y=sh^.y) and (ship[i]^.warp>0) then begin mv:=ship[i]; Break end;
    end;
    if (mv=sh) and (sh^.warp=0) and IsShipFunc(sh^,hfChunneling) then
    begin                                       { a chunnel is safe }
      fcs:=sh^.fcode;
      while (Length(fcs)>0) and (fcs[Length(fcs)]=' ') do Delete(fcs,Length(fcs),1);
      Val(fcs,tgt,code);
      if (fcs<>'') and (code=0) and (tgt>=1) and (tgt<=NUM_SHIPS) then
        if TTurn^.data^.ship[tgt]<>nil then Exit;
    end;
    d:=Sqrt(Sqr(1.0*mv^.wx)+Sqr(1.0*mv^.wy));
    if (mv^.warp<=0) or (d=0) then
    begin
      with TTurn^.data^ do
        for i:=1 to NUM_PLANETS do
          if (xyplan[i,1]=sh^.x) and (xyplan[i,2]=sh^.y) then
            if (planet[i]<>nil) and (base[i]<>nil) then
              if (planet[i]^.owner=player) and (NuBaseTypeOf(i)=1) then Exit;
      rad:=NuRadiationPath(sh^.x,sh^.y,sh^.x,sh^.y,0);
    end
    else begin
      x2:=mv^.x+mv^.wx; y2:=mv^.y+mv^.wy;
      spd:=Sqr(1.0*mv^.warp);
      if NuHullGravitonic(mv^.hull) then spd:=2*spd;
      if (mv=sh) and HyperDrive and IsShipFunc(sh^,hfHyperDrive) and (sh^.fcode='HYP') then
      begin
        if (d<340) or (d>360) then
        begin
          x2:=sh^.x+Round(sh^.wx*350.0/d);
          y2:=sh^.y+Round(sh^.wy*350.0/d);
        end;
        spd:=1000;
      end;
      rad:=NuRadiationPath(sh^.x,sh^.y,x2,y2,spd);
    end;
    if rad>0 then
      if (mis=10) or ((mis=9) and (Race[sh^.owner]=3)) then
        if (h=29) or (h=31) then rad:=Round(rad/3) else rad:=Round(rad/2);
    StellarRadiation:=rad;
  end;

{ 4.1.14: mission "Enter Wormhole" (24): the wormhole must have an entry
  where the ship is after its move (its waypoint) }
function WormCheck (sh:sptr; var k:int) : int;
  var mis : long;
  begin
    WormCheck:=0; k:=0;
    if (not Addon.NU) or (sh=nil) or (not NuHasWorm) then Exit;
    if (sh^.hull<1) or (sh^.x<0) then Exit;
    mis:=sh^.mission; if mis>=900 then Dec(mis,900);
    if mis<>24 then Exit;
    if sh^.warp>0 then k:=NuWormEntry(sh^.x+sh^.wx,sh^.y+sh^.wy)
                  else k:=NuWormEntry(sh^.x,sh^.y);
    if k=0 then WormCheck:=2
    else if NuWorm[k].stab<=45 then WormCheck:=3
    else WormCheck:=1;
  end;

const StNoMines : boolean = No;     { set by StellarWarning0 }

function StellarWarning0 (sh:sptr; var fatal:boolean) : string; forward;

function StellarWarning (sh:sptr; var fatal:boolean) : string;
  var t : string;
      k : int;
  begin
    t:=StellarWarning0(sh,fatal);
    if t='' then
      case WormCheck(sh,k) of
        1,3 : if NuWorm[k].stab<100 then t:='Wormhole: '+NStr0(100-NuWorm[k].stab)+'% dmg'
                                    else t:='Wormhole: shield 0';
        2   : t:='NO WORMHOLE ENTRY';
      end;
    StellarWarning:=t;
  end;

function StellarNoMines (sh:sptr) : boolean;
  var f : boolean;
      t : string;
  begin
    t:=StellarWarning0(sh,f);
    StellarNoMines:=StNoMines;
  end;

function StellarWarning0 (sh:sptr; var fatal:boolean) : string;
  const Shielded : array [1..29] of int =
          (6,33,34,35,36,37,38,39,40,41,68,93,1068,1093,1033,1006,2006,3033,2033,1041,
           1039,107,120,1034,1038,2038,1058,2048,2034);
  var   x2,y2,ex,ey,i,k,band,rad,h,mis : long;
        d,spd,dd                       : double;
        big,hyp,chun                   : boolean;
        px,py,code,tgt                 : long;
        fcs                            : string[3];
  begin
    StellarWarning0:=''; fatal:=No; StNoMines:=No;
    if (not Addon.NU) or (sh=nil) or ((NuStN=0) and (NuDebrisN=0)) then Exit;
    if (sh^.hull<1) or (sh^.x<0) then Exit;
    x2:=sh^.x; y2:=sh^.y;
    if sh^.warp>0 then begin x2:=sh^.x+sh^.wx; y2:=sh^.y+sh^.wy end;
    h:=NuHullOf(sh^.hull);
    mis:=sh^.mission; if mis>=900 then Dec(mis,900);
    fcs:=sh^.fcode;
    { 4.1.7: hyperjump - the way is the jump itself: to the waypoint if it is
      340..360 LY away, else 350 LY in its direction }
    d:=Sqrt(Sqr(1.0*sh^.wx)+Sqr(1.0*sh^.wy));
    hyp:=HyperDrive and IsShipFunc(sh^,hfHyperDrive) and (fcs='HYP') and (sh^.warp>0) and (d>0);
    if hyp and ((d<340) or (d>360)) then
    begin
      x2:=sh^.x+Round(sh^.wx*350.0/d);
      y2:=sh^.y+Round(sh^.wy*350.0/d);
    end;
    { 4.1.7: chunnel - a ship with the device, warp 0 and the number of the
      target ship as friendly code.  A chunnel through the core of a black
      hole is lethal (through a star cluster it is safe). }
    chun:=No;
    if (not hyp) and (sh^.warp=0) and IsShipFunc(sh^,hfChunneling) then
    begin
      while (Length(fcs)>0) and (fcs[Length(fcs)]=' ') do Delete(fcs,Length(fcs),1);
      Val(fcs,tgt,code);
      if (fcs<>'') and (code=0) and (tgt>=1) and (tgt<=NUM_SHIPS) then
        if TTurn^.data^.ship[tgt]<>nil then
          if TTurn^.data^.ship[tgt]^.x>=0 then
          begin
            chun:=Yes;
            x2:=TTurn^.data^.ship[tgt]^.x; y2:=TTurn^.data^.ship[tgt]^.y;
          end;
    end;
    k:=NuCoreOnCourse(sh^.x,sh^.y,x2,y2);
    if chun then
    begin
      k:=0;
      for i:=1 to NuStN do
        if NuSt[i].kind=stBlackHole then
          if NuSegDist(NuSt[i].x,NuSt[i].y,sh^.x,sh^.y,x2,y2)<=NuSt[i].r1+1 then k:=i;
    end;
    if k>0 then
    begin
      fatal:=Yes;
      if NuSt[k].kind=stStar then StellarWarning0:='STAR CORE: LOST'
                             else StellarWarning0:='BLACK HOLE: LOST';
      if hyp then
        if NuSt[k].kind=stStar then StellarWarning0:='HYP->STAR: LOST'
                               else StellarWarning0:='HYP->BH: LOST';
      if chun then StellarWarning0:='CHUNNEL->BH: LOST';
      Exit;
    end;
    if chun then Exit;
    big:=(Hulls[sh^.hull].mass>=200) or (h=14) or (h=17) or (h=18) or (h=109);
    if big and (NuDebrisN>0) and (sh^.owner>=1) and (sh^.owner<=NUM_RACES) then
    if Race[sh^.owner]<>8 then
      with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (i<=NuMaxPlan) and (NuDebris[i]>1) then
          if NuSegDist(xyplan[i,1],xyplan[i,2],sh^.x,sh^.y,x2,y2)<=NuDebris[i]+1 then
          begin
            fatal:=Yes;
            StellarWarning0:='DEBRIS DISK: LOST';
            Exit;
          end;
    { where the ship is after this turn }
    spd:=Sqr(1.0*sh^.warp);
    if NuHullGravitonic(sh^.hull) then spd:=2*spd;
    d:=Sqrt(Sqr(1.0*sh^.wx)+Sqr(1.0*sh^.wy));
    if (sh^.warp<=0) or (d=0) then begin ex:=sh^.x; ey:=sh^.y end
    else if d<=spd then begin ex:=x2; ey:=y2 end
    else begin ex:=sh^.x+Round(sh^.wx*spd/d); ey:=sh^.y+Round(sh^.wy*spd/d) end;
    if hyp then begin ex:=x2; ey:=y2 end;
    band:=NuBlackHoleBand(ex,ey);
    if hyp then
    begin                               { 4.1.7: the ergosphere bends a jump - where it ends is not known }
      band:=-1;
      for i:=1 to NuStN do
        if NuSt[i].kind=stBlackHole then
          if NuSegDist(NuSt[i].x,NuSt[i].y,sh^.x,sh^.y,x2,y2)<=NuSt[i].r2 then
            begin StellarWarning0:='HYP bent by BH'; Exit end;
    end
    else if (sh^.warp>0) and (d>0) and (spd>0) then
    begin                               { 4.1.7, as the client: the end point of every turn on the way }
      dd:=spd; k:=0;
      repeat
        if dd>=d then begin px:=x2; py:=y2 end
        else begin px:=sh^.x+Round(sh^.wx*dd/d); py:=sh^.y+Round(sh^.wy*dd/d) end;
        i:=NuBlackHoleBand(px,py);
        if (i>=0) and (sh^.warp>i) then
        begin
          fatal:=Yes;
          StellarWarning0:='BH BAND '+NStr0(i)+': WARP>'+NStr0(i);
          Exit;
        end;
        Inc(k);
        if dd>=d then Break;
        dd:=dd+spd;
      until k>=40;
    end;
    if mis=3 then                       {4.1.14: for "common mistakes", whatever else is shown}
    begin
      for i:=1 to NuStN do
        if NuSt[i].kind=stStar then
          if Sqrt(Sqr(1.0*ex-NuSt[i].x)+Sqr(1.0*ey-NuSt[i].y))<=NuSt[i].r1+10 then StNoMines:=Yes;
      if NuDebrisN>0 then
        with TTurn^.data^ do
        for i:=1 to NUM_PLANETS do
          if (i<=NuMaxPlan) and (NuDebris[i]>1) then
            if Sqrt(Sqr(1.0*ex-xyplan[i,1])+Sqr(1.0*ey-xyplan[i,2]))<=NuDebris[i] then StNoMines:=Yes;
    end;
    rad:=StellarRadiation(sh);          {4.1.14}
    if rad>0 then
    begin
      if (sh^.crew>0) and (rad>=sh^.crew) then StellarWarning0:='RADIATION: GHOST'
                                          else StellarWarning0:='Radiation: -'+NStr0(rad);
      Exit;
    end;
    if band>0 then begin StellarWarning0:='BH band '+NStr0(band)+': warp<='+NStr0(band); Exit end;
    if mis=3 then                       { Lay Mines }
    begin
      for i:=1 to NuStN do              { 4.1.7: mine fields drift towards a black hole }
        if NuSt[i].kind=stBlackHole then
          if Sqrt(Sqr(1.0*ex-NuSt[i].x)+Sqr(1.0*ey-NuSt[i].y))<=NuSt[i].r2+50 then
            begin StellarWarning0:='BH: mines drift'; Exit end;
      for i:=1 to NuStN do
        if NuSt[i].kind=stStar then
          if Sqrt(Sqr(1.0*ex-NuSt[i].x)+Sqr(1.0*ey-NuSt[i].y))<=NuSt[i].r1+10 then
            begin StellarWarning0:='No mines near star'; Exit end;
      if NuDebrisN>0 then
        with TTurn^.data^ do
        for i:=1 to NUM_PLANETS do
          if (i<=NuMaxPlan) and (NuDebris[i]>1) then
            if Sqrt(Sqr(1.0*ex-xyplan[i,1])+Sqr(1.0*ey-xyplan[i,2]))<=NuDebris[i] then
              begin StellarWarning0:='Debris: no mines'; Exit end;
    end;
    k:=NuNebulaIntensity(ex,ey);
    if k>0 then
    begin
      if mis=10 then StellarWarning0:='Nebula: no cloak'
                else StellarWarning0:='Nebula: seen '+NStr0(NuNebulaVisibility(k))+'LY';
    end;
  end;

function StellarFatal (sh:sptr) : boolean;
  var f : boolean;
  begin
    if StellarWarning(sh,f)='' then ;
    StellarFatal:=f;
  end;

{ 4.1.14: the wormholes planets.nu reports become the wormhole objects of VPA
  (layer "U"): number 2n-2 the entry of the n-th wormhole, 2n-1 its other end
  if that is known and no entry of its own }
procedure NuAddWorms;
  var i : int;
  procedure Put (n,wx,wy,st,tn:int);
    begin
      with TEnd^.data^ do
      begin
        if worm[n]=nil then begin CheckMem(SizeOf(WRec)); New(worm[n]) end;
        worm[n]^.when:=tn; worm[n]^.x:=wx; worm[n]^.y:=wy;
        worm[n]^.mass:=1; worm[n]^.stable:=st;
      end;
    end;
  begin
    if NuWormAdded or (TEnd=nil) or (TEnd^.data=nil) then Exit;
    NuWormAdded:=Yes;
    if not NuHasWorm then Exit;
    with TEnd^.data^ do
      for i:=0 to 199 do
        if worm[i]<>nil then begin Dispose(worm[i]); worm[i]:=nil end;
    for i:=1 to NuWormN do
      with NuWorm[i] do
      begin
        Put(2*i-2,x,y,stab,turn);
        if ((tx<>0) or (ty<>0)) and (NuWormEntry(tx,ty)=0) then Put(2*i-1,tx,ty,stab,turn);
      end;
  end;

procedure DrawMap0 (clr:boolean); forward;

{ 4.1.81: planet names on the map.  A name stands above its planet; where it would cover the
  point of another planet or a name written before, it goes below, to the right or to the left
  of its own planet - the place that covers the least, points of planets first }
type  TNameBox = record x1,y1,x2,y2 : int end;
var   NameN  : int;                                      { names written }
      NameB  : array [1..NUM_PLANETS] of TNameBox;
      NamePN : int;                                      { planets on the screen }
      NamePX,NamePY,NamePI : array [1..NUM_PLANETS] of int;

procedure NamesStart (nat:boolean);
  var i,xx,yy,w : int;
  begin
    NameN:=0; NamePN:=0;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if xyplan[i,1]<>-1 then
          if Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then
          begin
            inc(NamePN);
            NamePX[NamePN]:=xx; NamePY[NamePN]:=yy; NamePI[NamePN]:=i;
            if nat and (planet[i]<>nil) then
              if planet[i]^.natives>0 then             { two lines above the point: they stay there }
              begin
                w:=Max(TextWidth(PlName(i,No)),TextWidth('9999'+#39+' Amorp (100%)')) div 2;
                inc(NameN);
                with NameB[NameN] do begin x1:=xx-w; x2:=xx+w; y2:=yy-5; y1:=yy-13-TextHeight('H') end;
              end;
          end;
  end;

procedure NamePut (id,xx,yy:int; const nm:string);
  var w,h,k,j,bk : int;
      cost,best  : longint;
      b,bb       : TNameBox;
  begin
    w:=TextWidth(nm); h:=TextHeight('H');
    best:=MaxLongint; bk:=1;
    for k:=1 to 4 do
    begin
      case k of
        1 : begin b.x1:=xx-w div 2; b.y2:=yy-4 end;          { above, as ever }
        2 : begin b.x1:=xx-w div 2; b.y2:=yy+4+h end;        { below }
        3 : begin b.x1:=xx+5;       b.y2:=yy+h div 2 end;    { right }
        4 : begin b.x1:=xx-5-w;     b.y2:=yy+h div 2 end;    { left }
      end;
      b.x2:=b.x1+w; b.y1:=b.y2-h;
      cost:=0;
      if k>1 then
        if (b.x1<0) or (b.x2>479) or (b.y1<0) or (b.y2>479) then cost:=5000;
      for j:=1 to NamePN do
        if NamePI[j]<>id then
          if (NamePX[j]>=b.x1-1) and (NamePX[j]<=b.x2+1) and (NamePY[j]>=b.y1) and (NamePY[j]<=b.y2+1) then cost:=cost+1000;
      for j:=1 to NameN do
        with NameB[j] do
          if (b.x1<x2) and (b.x2>x1) and (b.y1<y2) and (b.y2>y1) then
            cost:=cost+Min(b.x2,x2)-Max(b.x1,x1)+20;
      if cost<best then begin best:=cost; bk:=k; bb:=b end;
      if cost=0 then Break;
    end;
    if NameN<NUM_PLANETS then begin inc(NameN); NameB[NameN]:=bb end;
    if bk=1 then OutTextXY(xx,yy-4,nm)
    else begin
      SetTextJustify(LeftText,BottomText);
      OutTextXY(bb.x1,bb.y2,nm);
      SetTextJustify(CenterText,BottomText);
    end;
  end;

procedure DrawMap (clr:boolean);        {4.0a14: draw with the window locked}
  begin
    LockScreen;
    DrawMap0(clr);
    if SimActive and Assigned(SimDrawHook) then SimDrawHook;     {4.1.48}
    UnlockScreen;
  end;

procedure DrawMap0 (clr:boolean);
  var   xx,yy     : int;
        oxx,oyy   : int;
        x2,y2     : int;
        i,r       : int;
        l0,l1   : int;
        c       : byte;
        sh0     : boolean;
        s       : str20;
        ls      : byte absolute s;
        mc      : String[1];
        mexptr  : MineExplosionRecordPtr;
        idr     : TIonDrag;   {4.1.27}
        ifr,ifs : longint;    {4.1.29}
        ifsure  : boolean;
        itx     : string;     {4.1.29}
        itc     : int;
  begin
    if Addon.NU then NuAddWorms; {4.1.14}
    MouseOff;
    MouseDisabled:=Yes;
    SetViewPort(0,0,479,479,ClipOn);
    if clr then
    begin
      SetFillStyle(SolidFill,Black);
      Bar(0,0,479,479);
      {ClearViewPort;}
      DSdrawn:=No;
      DWdrawn:=No;
      SRdrawn:=No;
    end
    else begin
      if DSdrawn then DrawPath;
      if SRdrawn then DrawShipRange;
      if DWdrawn then DrawWarpCircles;
      {DrawPlanetYnfos;}
      if distlock<>0 then DrawDistLock;
      if dline then begin dline:=No; DrawDistLine end;
      MouseOff;         { DrawDistLock and DrawDistLine turn mouse on! }
    end;

    if MapWrap and ShowMapBorder then
    begin
      SetColor(DarkGray);
      SetLineStyle(DashedLn,0,NormWidth);
      Abs2Scr(MapX0,MapY0,xx,yy);
      Line(xx,0,xx,479);
      Line(0,yy,479,yy);
    end;

    ExtFeatDrawMapBeginHook;
    SetLineStyle(SolidLn,0,NormWidth);

    with TTurn^.data^ do
    begin
      if showG and (ratioN>=GWRatio) then
      begin
        WellHypDrawn:=WellHypShip;                                     {4.1.60}
        for i:=1 to NUM_PLANETS do
          if (xyplan[i,1]<>-1) and (not NuPlanetoid(i)) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then {4.1.4}
            DrawGravityWellEnv(xx,yy);
        for i:=1 to NUM_PLANETS do
          if (xyplan[i,1]<>-1) and (not NuPlanetoid(i)) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then
            DrawGravityWell(xx,yy);          
      end;

      if showT or not clr then
      begin
        DSwm:=NormalPut;
        sh0:=showT; showT:=No;
        l0:=lock;
        ltype:=LockS;
        for i:=1 to NUM_SHIPS do
          if ship[i]<>nil then
          with ship[i]^ do
            if when=turn then
            begin
              lock:=i or LockS;
              DScolorR:=IIF(sh0 and (((showS) and (owner=player)) or ((showE) and (owner<>player))),cmRoute,Black);
              DSColorO:=IIF(DSColorR=Black,Black,cmRoute);
              DSColorT:=IIF(DSColorR=Black,Black,cmTrace);
              DrawPath;
            end;
        ltype:=LockI;
        for i:=1 to 50 do
          if ion[i]<>nil then
          with ion[i]^ do
          begin
            lock:=i or LockI;
            DScolorR:=IIF(sh0 and showI,cmRoute,Black);
            DSColorO:=IIF(DSColorR=Black,Black,cmTow);
            DSColorT:=IIF(DSColorR=Black,Black,cmTrace);
            DrawPath;
          end;
        ltype:=LockU;
        for i:=1 to 100 do
          if ufo[i]<>nil then
          with ufo[i]^ do
          begin
            lock:=i or LockU;
            DScolorR:=IIF(sh0 and showU,cmRoute,Black);
            DSColorO:=IIF(DSColorR=Black,Black,cmTow);
            DSColorT:=IIF(DSColorR=Black,Black,cmTrace);
            DrawPath;
          end;
        lock:=l0; ltype:=lock and LockHi;
        showT:=sh0;
      end;
      DSwm:=XORPut; DScolorR:=cmRoute; DScolorT:=cmTrace; DScolorO:=cmTow; DSdrawn:=No;

      if showI or not clr then
      for i:=1 to 50 do
        if ion[i]<>nil then
        with ion[i]^ do
        begin
          Abs2Scr(x,y,xx,yy);
          SetColor(IIF(showI,IIF(voltage<50,cmIWeak,IIF(voltage<150,cmIMod,cmIDang)),Black));
          DrawWCircle(xx,yy,long(radius)*ratio2 div ratio1);
        end;

      if (showI or not clr) and (TTurn^.turn=today) then      {4.1.27: the storms next turn, the drag of own ships}
      begin
        for i:=1 to 50 do
          if ion[i]<>nil then
          with ion[i]^ do
            if not Addon.NU then                 {4.1.71: THost/PHost speed rules}
            begin
              IonNextPos(ion[i],1,x2,y2);
              Abs2Scr(x2,y2,xx,yy);
              SetColor(IIF(showI,IIF(voltage<50,LightGreen,IIF(voltage<150,White,LightRed)),Black));
              DashDotWCircle(xx,yy,long(radius)*ratio2 div ratio1);
            end
            else if warp>0 then
            begin
              Abs2Scr(x+Round(Sin(heading*Pi/180.0)*long(warp)*warp),
                      y+Round(Cos(heading*Pi/180.0)*long(warp)*warp),xx,yy);
              SetColor(IIF(showI,IIF(voltage<50,LightGreen,IIF(voltage<150,White,LightRed)),Black));
              DashDotWCircle(xx,yy,long(radius)*ratio2 div ratio1);
            end;
        SetLineStyle(SolidLn,0,NormWidth);
        for i:=1 to NUM_SHIPS do
          if (ship[i]<>nil) and (ship[i]^.owner=player) and (ship[i]^.when=TTurn^.turn) then
            if IonDragAt(ship[i]^.x,ship[i]^.y,1,idr) then
            begin
              Abs2Scr(ship[i]^.x,ship[i]^.y,xx,yy);
              Abs2Scr(ship[i]^.x+idr.dx,ship[i]^.y+idr.dy,x2,y2);
              if IonFixed(i,oxx,oyy) then c:=Yellow else c:=LightRed;
              SetColor(IIF(showI,c,Black));
              Line(xx,yy,x2,y2);
              Circle(x2,y2,2);
            end;
      end;

      if ADDON.NU and (showS or showE or not clr) then   {4.1.29: interdiction fields}
        for i:=1 to NUM_SHIPS do
          if InterdictField(i,ifr,ifs,ifsure) then
          begin
            Abs2Scr(ship[i]^.x,ship[i]^.y,xx,yy);
            if ship[i]^.owner=player then SetColor(IIF(showS,LightMagenta,Black))
                                     else SetColor(IIF(showE,Magenta,Black));
            if ifsure then DrawWCircle(xx,yy,ifr*ratio2 div ratio1)
                      else DashDotWCircle(xx,yy,ifr*ratio2 div ratio1);
            if (ship[i]^.owner=player) and ifsure and showS then        {4.1.62: the foreign ships it holds}
              for l0:=1 to NUM_SHIPS do
                if (ship[l0]<>nil) and (ship[l0]^.owner<>player) and (ship[l0]^.owner>0) and (ship[l0]^.when=turn) and
                   (ship[l0]^.hull>=1) and (ship[l0]^.hull<=NUM_HULLS) then
                  if (Distance(ship[l0]^.x,ship[l0]^.y,ship[i]^.x,ship[i]^.y)<=ifr) and (Hulls[ship[l0]^.hull].mass<ifs) then
                  begin
                    Abs2Scr(ship[l0]^.x,ship[l0]^.y,xx,yy);
                    SetColor(LightRed);
                    Circle(xx,yy,5);
                  end;
          end;

      if IsMines and (showM or not clr) then
      for i:=1 to 500 do
        if mines[i]<>nil then
        with mines[i]^ do
        begin
          Abs2Scr(x,y,xx,yy);
          {4.0.28: planets.nu, foreign web seen this turn, map enlarged enough}
          if ADDON.NU and (web and 1=1) and (when=turn) and (owner<>player) and (ratio2>=2*ratio1) and not NuWebImmune(owner)
             and not WebChoosing and False then                         {4.1.57; 4.1.65: only in the Alt-E chooser}
            DrawWebSweetSpots(x,y,units,IIF(showM,LightGreen,Black));
          SetColor(IIF(showM,RaceColor[owner,_M_],Black));
          if when<turn then begin       {4.0a19: not seen this turn - aged size, dash-dot outline}
            if AgedMineUnits(units,web,when)>0 then
            begin
              if ADDON.NU then r := Round(MineRadius(AgedMineUnits(units,web,when))*long(ratio2)/ratio1)
                          else r := Round(Sqrt(AgedMineUnits(units,web,when))*ratio2/ratio1);
              DashDotWCircle(xx,yy,r);
              if (web and 1=1) then HatchWCircle(xx, yy, r, round(r/5));
            end;
          end else
          if (web and 4=4) then begin
            if ADDON.NU then r := Round(MineRadius(DecayMineUnits(units,(web and 1=1)))*long(ratio2)/ratio1) {4.0a19}
            else
            r := Round(Sqrt(MaxL(DecayMineUnits(units,(web and 1=1)),0))*ratio2/ratio1);
            DrawWCircle(xx,yy,r);
            HatchWCircle(xx, yy, r, round(r/5)); 
          end else begin
            if ADDON.NU then r := Round(MineRadius(units)*long(ratio2)/ratio1) {4.0a19}
            else
            r := Round(Sqrt(MaxL(units,0))*ratio2/ratio1);
            DrawWCircle(xx,yy,r);
            if (web and 1=1) then HatchWCircle(xx, yy, r, round(r/5));
          end;
        end;

      if ((showP) or (showN))  and (ratioN>=PNRatio) then
      begin
        if UseSmallFont then SetTextStyle(SmallFont,HorizDir,4);
        SetTextJustify(CenterText,BottomText);
        SetColor(LightGray);
        if showP then NamesStart(ShowN);          {4.1.81}
        for i:=1 to NUM_PLANETS do if (planet[i]<>NIL) then 
          if (xyplan[i,1]<>-1) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then
          begin
            if showP then begin
              c:=eplan[i].owner;
              if c=255 then c:=0;
              SetColor(RaceColor[c,_P_]);
              if ShowN and (planet[i]^.natives>0) then OutTextXY(xx,yy-13,PlName(i,No))
              else NamePut(i,xx,yy,PlName(i,No));
            end;
            if ShowN then with planet[i]^ do if natives>0 then begin
              if (100-climate)>84 then SetColor(lightred) 
              else if (100-climate)<15 then SetColor(lightblue)
              else SetColor(green);
              s:=Nstr0(natives div 1000)+#39+' '+copy(NatRace[NRace],1,5);
              if (Ngovt<>-1) then s:=s+' ('+NatGRate[Ngovt]+')';
              OutTextXY(xx,yy-5,s);
            end;
          end;
        if showU or not clr then
        for i:=1 to 100 do
          if ufo[i]<>nil then
          with ufo[i]^ do
          if (color<>0) and Abs2Scr(x,y,xx,yy) then
          begin
            SetColor(IIF(showU,color,Black));
            s:=name; Trim(s);
            OutTextXY(xx,yy-4,s);
          end;
        if UseSmallFont then SetTextStyle(DefaultFont,HorizDir,1);
        SetTextJustify(LeftText,TopText);
      end;

      if showA then
      begin
        mc := '*';
        if UseSmallFont then SetTextStyle(SmallFont,HorizDir,4);
        for i:=1 to nmark do
          with mark^[i] do
          if (mtype<>mrkNone) and (Abs2Scr(x,y,xx,yy) or
                                   (mtype in [mrkRCircle..mrkDLine])) then begin
            mc[1] := MarkGroup[mtype][color];
          if (LastMarkMask < 1) or (MarkMask[CurMarkMask]='*') or
                 (PosInStr(mc,MarkMask[CurMarkMask]) <> 0) then
            { Abs2Scr MUST be executed, therefore, it is first in OR }
            begin
              if mtype=mrkRCircle then
              begin
                SetColor(color);
                DrawWCircle(xx,yy,long(radius)*ratio2 div ratio1);
              end else
              if mtype in [mrkLine,mrkDLine] then
              begin
                SetLineStyle(IIF(mtype=mrkDLine,DashedLn,SolidLn),0,NormWidth);
                x2:=xx; y2:=yy;
                inc(x2,long(dx)*ratio2 div ratio1);
                dec(y2,long(dy)*ratio2 div ratio1);
                SetColor(color);
                DrawWLine(xx,yy,x2,y2,No);
              end
              else begin
                DrawMark(xx,yy,color,mtype);
                s:=GetMarkText(i);
                if (ls>0) and (s[1]<>'`') then
                begin
                  SetTextJustify(xalg,yalg);
                  OutTextXY(xx+(1-xalg)*3+1,yy+(yalg-1)*3-1,s);
                end;
              end;
            end;
          end;
        if UseSmallFont then SetTextStyle(DefaultFont,HorizDir,1);
        SetTextJustify(LeftText,TopText);
      end;

      if showU or not clr then
      begin
        for i:=0 to 199 do
          if worm[i]<>nil then
          with worm[i]^ do
          begin
            Abs2Scr(x,y,xx,yy);
            SetColor(IIF(showU,cmWorm,Black));
            if Addon.NU then DrawWCircle(xx,yy,Max(3,long(4)*ratio2 div ratio1))   {4.1.14}
            else DrawWCircle(xx,yy,Round(( Exp(Ln(mass)*WormPower/100)/2 )*ratio2/ratio1));
            if (not Addon.NU) and (i and 1=1) and (worm[i-1]<>nil) then
            begin
              MoveTo(xx,yy);
              oxx:=xx;
              oyy:=yy;
              with worm[i-1]^ do Abs2Scr(x,y,xx,yy);
              if showU and (cmWorm and 8=8) then SetColor(cmWorm xor 8);
              SetLineStyle(DashedLn,0,NormWidth);
              if (AltWormholes) then
                 DrawWLine(oxx,oyy,xx,yy,Yes)
              else {not AltWormhole}
              begin
                MoveTo(oxx,oyy);
                LineTo(xx,yy);
              end;
            end;
          end;
                if Addon.NU and NuHasWorm then                {4.1.14: track between the two ends}
        begin
          SetLineStyle(DashedLn,0,NormWidth);
          for i:=1 to NuWormN do
            if (NuWorm[i].tx<>0) or (NuWorm[i].ty<>0) then
            begin
              SetColor(IIF(showU,cmWorm xor 8,Black));
              Abs2Scr(NuWorm[i].x,NuWorm[i].y,xx,yy);
              Abs2Scr(NuWorm[i].tx,NuWorm[i].ty,oxx,oyy);
              MoveTo(xx,yy); LineTo(oxx,oyy);
            end;
          SetLineStyle(SolidLn,0,NormWidth);
        end;
        for i:=1 to 100 do
          if ufo[i]<>nil then
          with ufo[i]^ do
          begin
            Abs2Scr(x,y,xx,yy);
            SetColor(IIF(showU,color,Black));
            DrawWCircle(xx,yy,long(radius)*ratio2 div ratio1);
          end;
        if turn=today then                    {4.1.73: A3 - Ufos 101+ (SKORE, UTIL.DAT 33), today only}
          for i:=XUfoFirst to XUfoLast do
            if XUfo[i]<>nil then
            with XUfo[i]^ do
              if Abs2Scr(x,y,xx,yy) then
              begin
                SetColor(IIF(showU,color,Black));
                DrawWCircle(xx,yy,Max(2,long(radius)*ratio2 div ratio1));
                s:=name; Trim(s);
                if UseSmallFont then SetTextStyle(SmallFont,HorizDir,4);
                SetTextJustify(CenterText,BottomText);
                OutTextXY(xx,yy-4,s);
                SetTextJustify(LeftText,TopText);
                if UseSmallFont then SetTextStyle(DefaultFont,HorizDir,1);
              end;
      end;
      if Addon.NU and NuShowK then DrawStellar(No); {4.1.1}
      if Addon.NU and NuShowB then DrawSectors(No); {4.1.40}

      if showX and (turn=today) then begin
         mexptr:=MineExplosions;
         while (mexptr^.next<>NIL) do begin
            SetLineStyle(SolidLn,0,NormWidth);
            SetColor(7);
            Abs2Scr(mexptr^.x1,mexptr^.y1,xx,yy);
            Abs2Scr(mexptr^.x2,mexptr^.y2,x2,y2);
            if ((ratioN>1) and (abs(y2-yy)<480) and (abs(x2-xx)<480)) or
               ((ratioN=1) and (abs(y2-yy)<240) and (abs(x2-xx)<240)) then
               DrawWLine(xx,yy,x2,y2,No);
            mexptr:=mexptr^.next;
         end;
         for i:=1 to NumBang do                 {4.1.73: A3 - PHost explosions from UTIL.DAT}
           with Bang[i] do
             if Abs2Scr(x,y,xx,yy) then
               case kind of
                 bkMineHit   : DrawMark(xx,yy,Yellow,mrkFlag);
                 bkMineField : DrawMark(xx,yy,LightGray,mrkRhombe);
                 else          DrawMark(xx,yy,LightRed,mrkCross);
               end;
      end;
      
      if showR3 then MgrDrawLayer;                 {4.1.82}
      if showV and Addon.Teleport then begin         {View Teleport}
        if UseSmallFont then SetTextStyle(SmallFont,HorizDir,4);
        for i := 1 to NUM_PLANETS do begin
          l0 := GetTeleportDataTX(i,c,l1);
          if (l0=0) then begin                            {No TX, check RX}
            l0 := GetTeleportDataRX(i,c,l1);
            if (l0<>0) and (ratioN>=PNRatio) then begin     {RX and View}
              if (l0>0) then s:=Nstr0(l0)+'^: '+Nstr0(l1)+TPFCode[c]  {RX Resolved}
                        else s:=' '+TPFCode[c];             {RX but no TX}
              Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy);
              SetTextJustify(Righttext,CenterText);
              SetColor(c);
              DrawMark(xx-8,yy,c,mrkArrow3);
              OutTextXY(xx-12,yy-1,s);
            end;
          end else begin                                 {TX}
            Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy);
            SetColor(c);
            if (l0>0) then begin                          {TX Resolved}
              Abs2Scr(xyplan[l0,1],xyplan[l0,2],x2,y2); 
              SetLineStyle(UserBitLn,$8888,NormWidth);
              DrawWLine(xx,yy,x2,y2,No);
              s:=Nstr0(l1)+TPFCode[c];
              SetTextJustify(Centertext,CenterText);
              OutTextXY(min(xx,x2)+((max(xx,x2)-min(xx,x2)) div 2),min(yy,y2)+((max(yy,y2)-min(yy,y2)) div 2),
                '#'+Nstr(i)+' -> #'+Nstr(l0)+': '+s);
            end else s:=' '+TPFCode[c];                  {TX But no RX}
            if (ratioN>=PNRatio) then begin
              SetTextJustify(Lefttext,CenterText);
              DrawMark(xx+9,yy,c,mrkArrow3);
              OutTextXY(xx+12,yy-1,s);
            end;
          end;          
        end;
        SetTextJustify(Lefttext,TopText);
        if UseSmallFont then SetTextStyle(DefaultFont,HorizDir,1);      
      end;
            
      for i:=1 to NUM_SHIPS do
        if (ship[i]<>nil) and (splan[i]<>0) then
        with ship[i]^ do
          if when=turn then
          if Abs2Scr(x,y,xx,yy) then
          begin
            c:=RaceColor[owner,_S_];
            c:=IIF(((owner=player) and showS) or ((owner<>player) and showE),c,Black);
            SetColor(c); Circle(xx,yy,IIF(owner=player,3,2));
          end;

      for i:=1 to NUM_PLANETS do
      if (xyplan[i,1]<>-1) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then
      begin
        c:=eplan[i].owner;
        if c=255 then c:=0;
        c:=IIF(eplan[i].activity and EP_Base=0,RaceColor[c,_P_],RaceColor[c,_B_]);
        PutPixel(xx,yy,c);
        if (LargePlanets and (ratioN>1)) or (eplan[i].activity and EP_Base<>0) then
        begin
          PutPixel(xx-1,yy,c);
          PutPixel(xx+1,yy,c);
          PutPixel(xx,yy-1,c);
          PutPixel(xx,yy+1,c);
        end;
      end;

      for i:=1 to NUM_SHIPS do
        if (ship[i]<>nil) and (splan[i]=0) then
        with ship[i]^ do
          if (when=turn) and (owner<>player) then
          if Abs2Scr(x,y,xx,yy) then
            PutPixel(xx,yy,IIF(showE,RaceColor[owner,_S_],Black));

      for i:=1 to NUM_SHIPS do
        if (ship[i]<>nil) and (splan[i]=0) then
        with ship[i]^ do
          if (when=turn) and (owner=player) then
          if Abs2Scr(x,y,xx,yy) then
          begin
            c:=RaceColor[owner,_S_];
            if showS or (GetPixel(xx,yy)=c) then PutPixel(xx,yy,IIF(showS,c,Black));
          end;
    end;
    ExtFeatDrawMapEndHook;
    if distlock<>0 then DrawDistLock;
    if dline then begin dline:=No; DrawDistLine end;
    {if not showT then} DrawPath;
    DrawShipRange;
    DrawWarpCircles;
    DrawPlanetYnfos;
    if showC then ShowClock;
    {if showF and (turn=today) and (clr) then ShowForecast; }
    SetViewPort(0,0,639,479,ClipOn);
    MouseDisabled:=No;
    MouseOn;
  end;

procedure LockDistTarget (xx,yy:int);
  var   i,n,mm  : int;
{       ef,r    : long;
        i2      : int;}
        {nd,}dd : single;
        mx,my   : int;
        s,s1,s2 : string[6];
{       h1      : sptr;}
{       kf      : single;}
{       clFB    : int;}
        dlsh1   : SRec;
        lsxy0   : array [1..2,1..2] of int;
  begin
    if dline then DrawDistLine;
    Abs2Scr(xx,yy,mx,my);
    Move(lsxy,lsxy0,SizeOf(lsxy));
    Abs2Scr(dlx,dly,lsxy[1,1],lsxy[1,2]);
    lsxy[2,1]:=mx; lsxy[2,2]:=my;
    DrawDistLine;
    if forceDL then forceDL:=No
    else if not Diff(lsxy,lsxy0,SizeOf(lsxy)) then Exit;
    if MapWrap then
    begin
      if Sign(dlx-xx)<>Sign(lsxy[1,1]-lsxy[2,1]) then inc(xx,MapSize*Sign(lsxy[2,1]-lsxy[1,1]));
      if Sign(yy-dly)<>Sign(lsxy[1,2]-lsxy[2,2]) then inc(yy,MapSize*Sign(lsxy[1,2]-lsxy[2,2]));
    end;
    dd:=round((Sqrt(Distance2(dlx,dly,xx,yy))*10-0.1))/10;
    (*dd:=Trunc(Sqrt(Distance2(dlx,dly,xx,yy))*10)/10;*)
    Str(dd:3+DistanceDigits:DistanceDigits,s);
    SetColor(LightGray);
    Clear(MX0,dll+2,639,479);
    if dll>400 then OutTextXY(MX0,472,'Distance = '+s)
    else begin
      OutTextXY(MX0,370,'Distance = '+s);
      OutTextXY(MX0,380,'Warp  Time  Fuel');
      SetLineStyle(SolidLn,0,NormWidth);
      Line(MX0,388,623,388);
      if ADDON.NU and (turn=today) and RWMode and (distlock>0) and (distlock and LockHi=LockS) and not WebChoosing then
        if TTurn^.data^.ship[distlock and LockLo]<>nil then
          if TTurn^.data^.ship[distlock and LockLo]^.owner=player then
          begin                                                     {4.1.58: the sweep hint}
            i:=FieldAt(xx,yy,Yes); if i=0 then i:=FieldAt(xx,yy,No);
            if i>0 then begin SetColor(Yellow); OutTextXY(MX0,362,'Alt-E: sweep '+FieldName(i)); SetColor(LightGray) end;
          end;
      with dlship do
      begin
        if (mass=-1) or (hull=-1) or (El=-1) or (fuel=-1) then Exit;
        wx:=xx-dlx;
        wy:=yy-dly;
        dlship.mission:=IIF(dlc=1,10,IIF(dlship.mission=7,7,0));
        if dd=0 then
        begin
          if dlc=1 then
          begin
            dlsh1:=dlship;
            CalcMove(dlsh1,StdTowPtr(dlsh1),No);
            n:=dlship.fuel-dlsh1.fuel;
            SetColor(IIF(dlship.fuel>n,LightGray,Brown));
            OutTextXY(MX0,392,'Cloaking : '+NStr0(n)+' kt');
          end;
          if (dlc=1) and (turn=today) and (dlship.owner=player) then  {4.1.76: was dlc<>2 - a lone "C" without "Cloaking"}
          begin
            SetColor(White);
            OutTextXY(MX0,392,'C');
          end;
          Exit;
        end;
        for i:=1 to 9 do
        begin
          dlsh1:=dlship;
          dlsh1.warp:=i;
          CalcMovement(@dlsh1,StdTowPtr(dlsh1),mm,n);
          SetColor(IIF(mm>fuel,IIF(i=dlship.warp,Brown,DarkGray),
                               IIF(i=dlship.warp,Yellow,LightGray)));
          if distlock<0 then inc(n,dlt);
          if distlock<0 then inc(mm,dlf);
          Str(i:2,s);
          if n>=20000 then
          begin
            s1:=' too';
            s2:='long';
          end
          else begin
            Str(n:4,s1);
            s2:=NStrMax(mm,4,'+');
            for n:=1 to 3 do
              if s2[n]='-' then s2[n]:='+';
          end;
          OutTextXY(MX0+8,380+i*10,s+'   '+s1+'  '+s2);
          Line(MX0,388+i*10,623,388+i*10);
          if (i<>dlship.warp) and (turn=today) {and (dlship.owner=player)} then
          begin
            SetColor(White);
            OutTextXY(MX0+8,380+i*10,s);
          end;
          if dlc=1 then
          begin
            SetColor(LightGray);
            OutTextXY(640-8,380+i*10,Copy('Cloaked',i,1));
          end;
        end;
        if (dlc=1) and (turn=today) {and (dlship.owner=player)} then  {4.1.76: was dlc<>2 - the "C" stayed without "Cloaked"}
        begin
          SetColor(White);
          OutTextXY(640-8,380+1*10,'C');
        end;
      end;
    end;
  end;

(*procedure LockDistTarget (lx,ly:int);
  var   i,n,mm  : int;
        ef,r    : long;
        i2      : int;
        nd,dd   : single;
        mx,my   : int;
        s,s1,s2 : string[6];
        h,h1    : sptr;
        kf      : single;
        clFB    : int;
        n1      : int;
  begin
    if dline then DrawDistLine;
    Abs2Scr(lx,ly,mx,my);
    Abs2Scr(dlx,dly,lsxy[1,1],lsxy[1,2]);
    lsxy[2,1]:=mx; lsxy[2,2]:=my;
    DrawDistLine;
    if MapWrap then
    begin
      if Sign(dlx-lx)<>Sign(lsxy[1,1]-lsxy[2,1]) then inc(lx,MapSize*Sign(lsxy[2,1]-lsxy[1,1]));
      if Sign(ly-dly)<>Sign(lsxy[1,2]-lsxy[2,2]) then inc(ly,MapSize*Sign(lsxy[1,2]-lsxy[2,2]));
    end;
    dd:=Sqrt(Distance2(dlx,dly,lx,ly));
    Str(dd:4:1,s);
    SetColor(LightGray);
    Clear(MX0,dll+2,639,479);
    if dll>400 then OutTextXY(MX0,472,'Distance = '+s)
    else begin
      OutTextXY(MX0,370,'Distance = '+s);
      OutTextXY(MX0,380,'Warp  Time  Fuel');
      SetLineStyle(SolidLn,0,NormWidth);
      Line(MX0,388,623,388);
      h:=TTurn^.data^.ship[Abs(distlock) and LockLo];
      if (h=nil) or (h^.mass=-1) or (h^.hull=-1) or (h^.El=-1) or (h^.fuel=-1) then Exit;
      with h^ do
      begin
        mm:=mass;
        n1:=IIF(mission=7,tow_ship,0);
        if n1>0 then               { tow }
        begin
          h1:=TTurn^.data^.ship[n1];
          if (h1<>nil) then if (h1^.mass<>-1) then inc(mm,h1^.mass);
          if TSh=n1 then inc(mm,TN+TT+TD+TM+TC+TS);
        end;
      end;
      if dlc=1 then
      begin
        i:=h^.mission;
        h^.mission:=10;
        clFB:=CloakFuel(h);
        h^.mission:=i;
      end
      else clFB:=0;
      if distlock<0 then dec(mm,MinL(h^.fuel,dlf));
      if dd=0 then
      begin
        if dlc=1 then
        begin
          SetColor(IIF(h^.fuel>clFB,LightGray,Brown));
          OutTextXY(MX0,392,'Cloaking : '+NStr0(clFB)+' kt');
        end;
        if (dlc<>2) and (turn=today) and (h^.owner=player) then
        begin
          SetColor(White);
          OutTextXY(MX0,392,'C');
        end;
        Exit;
      end;
      for i:=1 to 9 do
      begin
        i2:=i*i;                        { XREF to CalcFuel }
        if IsShipFunc(h^,hfGravitonic) then i2:=i2*2;
        ef:=Engines[h^.El].burn[i];
        kf:=ef/100000;
        SetColor(IIF(i=dlw{h^.warp},Yellow,LightGray));
        Str(i:2,s);
        if dd<i2+1 then n:=1 else n:=Ceil(dd/i2); { XREF to ETA }
        if distlock<0 then inc(n,dlt);
        Str(n:4,s1);
        dec(n);
        if n>0 then r:=Trunc(long(mm)*(1.0-Exp(Ln(1-kf)*n)))
               else r:=0;
        nd:=dd-long(i2)*n;
        inc( r , long(clFB)*(n+1)+Trunc(nd*((long(mm)-MinL(r,h^.fuel)) div 10)*(ef/i2)/10000) ); {local XREF}
        if distlock<0 then inc(r,dlf);
        if i=dlw{h^.warp} then
        begin
          if dd>i2 then nd:=i2 else nd:=dd;
          dlf0:=Trunc(nd*(mm div 10)*(ef/i2)/10000)+clFB;       { local XREF }
        end;
        if r>h^.fuel then SetColor(IIF(i=dlw{h^.warp},Brown,DarkGray));
        s2:=NStrMax(r,4,'+');
        OutTextXY(MX0+8,380+i*10,s+'   '+s1+'  '+s2);
        Line(MX0,388+i*10,623,388+i*10);
        if (i<>dlw) and (turn=today) and (h^.owner=player) then
        begin
          SetColor(White);
          OutTextXY(MX0+8,380+i*10,s);
        end;
        if dlc=1 then
        begin
          SetColor(LightGray);
          OutTextXY(640-8,380+i*10,Copy('Cloaked',i,1));
        end;
      end;
      if (dlc<>2) and (turn=today) and (h^.owner=player) then
      begin
        SetColor(White);
        OutTextXY(640-8,380+1*10,'C');
      end;
    end;
  end;*)

procedure CenterMap (x,y:int; forced:boolean);
  var   sx,sy   : int;
  begin
    Abs2Scr(x,y,sx,sy);
    if forced or (sx<0) or (sy<0) or (sx>479) or (sy>479) then
    begin
      inc(x0,sx-240); inc(y0,sy-240);
      MoveMouseTo(240,240);
      DrawMap(Yes);
      if distlock<>0 then LockDistTarget(mmx,mmy);
    end;
  end;

{ 4.1.55: + on the real turn without a running simulation (4.1.74: every time) }
procedure SimHint;              {4.1.61: a question; 4.1.62: only Y starts the simulation}
  var k : word;
      mx0,my0 : int;
  begin
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,468,479,479);
    SetColor(Yellow);
    OutTextXY(0,468,'Simulate the next turn(s)? Y = yes (then + - =)');
    mx0:=MouseX; my0:=MouseY; k:=0;
    repeat
      if KeyPressed then begin k:=ReadKey; Break end;
      if (Abs(MouseX-mx0)>2) or (Abs(MouseY-my0)>2) or (MouseButtons<>0) then Break;   { the mouse: no }
    until False;
    Clear(0,468,479,479);
    if (k=ord('y')) or (k=ord('Y')) then SimKey(1)
    else if (k<>0) and (k<>ord('+')) then ForceKey:=k;    { any other key does its own job }
  end;

procedure Zoom (k:byte); {0 - ZoomOut, 1 or 255 - enlarge/sqeeze }
  var   mx,my   : int;
        w0      : boolean;
  begin
    Scr2Abs(MouseX,MouseY,mx,my);
    if k=0 then ratioN:=1
    else begin
      inc(ratioN,k);
      if ratioN=0 then ratioN:=NRatios;
      if ratioN>NRatios then ratioN:=1;
    end;
    InitRatios;
    x0:=0; y0:=0;
    w0:=MapWrap; MapWrap:=No;
    if ratioN=1 then
    begin
      Abs2Scr(mx,my,MouseX,MouseY);
      MouseX:=Min(Max(MouseX,0),479);
      MouseY:=Min(Max(MouseY,0),479);
    end
    else begin
      Abs2Scr(mx,my,x0,y0);
      dec(x0,239); dec(y0,239);
      MouseX:=240; MouseY:=240;
    end;
    MapWrap:=w0;
    MoveMouseTo(MouseX,MouseY);
    DrawMap(Yes);
    if lock<>0 then begin force:=lock; ForceKey:=13 end
               else MouseMove;
  end;

procedure SetScreenPos (n:byte);
  begin
    if KbdFlags and KbdShft<>0 then             { store screen pos }
    begin
      Move(ratioN,ScreenPos[n],SizeOf(VPAScr)-2);
      ScreenPos[n].force:=lock;
       write(y0,':',ScreenPos[n].y0,'   ');
    end
    else if ScreenPos[n].ratioN<>0 then
    begin                                       { retrieve screen pos }
      MouseMove;
(*      Move(ScreenPos[n],ratioN,SizeOf(VPAScr)-2-NShowmax); { without showflags } *)
      ratioN:=ScreenPos[n].ration;
      x0:=ScreenPos[n].x0;
      y0:=ScreenPos[n].y0;
      InitRatios;
      force:=ScreenPos[n].force;
      DrawMap(Yes);
      if force<>0 then ForceKey:=13;
    end;
  end;

procedure InitObjList;
  var   i,j     : int;
        h       : sptr;
        p       : pptr;
        fa, fc  : int;
        swap    : ShipSortRecord;
        towed   : int;

  begin
    ObjL0:=0;
    ObjN:=0;
    ShipSortTableIndex :=0;

    for i:=1 to NUM_SHIPS do
      if ShipIsHere(i,lx,ly) then
      begin
        if lock=i or LockS then ObjL0:=ObjN div 10;     { before increment! }
        inc(ShipSortTableIndex);
        ShipSortTablePtr^[ShipSortTableIndex].id   := i;
        ShipSortTablePtr^[ShipSortTableIndex].key  := 0;
        ShipSortTablePtr^[ShipSortTableIndex].key2 := 0;
        ShipSortTablePtr^[ShipSortTableIndex].icon := NO_ICON;
        ShipSortTablePtr^[ShipSortTableIndex].color:= NO_COLOR;
        inc(ObjN);
      end;

    { Sort by battle order }
    if (ShipSortTableType > 0) then
    begin
    {Prepare key for battle order}
    if (ShipSortTableType = 1) and not Addon.NU then   {4.1.73: battle order of PHost / THost}
    for i := 1 to ShipSortTableIndex do
      BattleOrderSortKey(TTurn^.data^.ship[ShipSortTablePtr^[i].id],ShipSortTablePtr^[i],PlanetBattleOrderAt(lx,ly))
    else
    if (ShipSortTableType = 1) then
    for i := 1 to ShipSortTableIndex do
     with TTurn^.data^.ship[ShipSortTablePtr^[i].id]^ do
       if (fuel <>-1) and (mission <> -1) and (enemy <> -1) and (fcode <>#$FF#$FF#$FF) then
       begin
       if (fuel > 0) then
        if (weapons>1) or (bays>0) or (launchers>0) then
         if  ((mission = 4) or (enemy <> 0)) then    {KILL mission }
          begin
            Val(fcode,fc,fa);
            if (fa=0) and (fc >= -99) and (fc <= 999) then
             begin
                ShipSortTablePtr^[i].key  := fc + 1000;        { agressive ships }
                if (fc<0) then
                 begin
                   ShipSortTablePtr^[i].icon  := ICON_SHIP_BEFORE_PLANET;
                   ShipSortTablePtr^[i].color := COLOR_SHIP_BEFORE_PLANET;
                 end
                else
                 begin
                   ShipSortTablePtr^[i].icon  := ICON_SHIP_AFTER_PLANET;
                   ShipSortTablePtr^[i].color := COLOR_SHIP_AFTER_PLANET;
                 end;
             end
            else  (* (fa=0) and (fc >= -99) and (fc <= 999) *)
              begin
                ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].Id + 2000; { agressive but FC not set }
                ShipSortTablePtr^[i].icon  := ICON_SHIP_NO_FC;
                ShipSortTablePtr^[i].color := COLOR_SHIP_NO_FC;
              end;
          end
         else (* (mission = 4) or (enemy <> 0) *)
           begin
            ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].id + 3000; { can fight but not willing  }
            ShipSortTablePtr^[i].icon  := ICON_SHIP_NO_FIGHT;
            ShipSortTablePtr^[i].color := COLOR_SHIP_NO_FIGHT;
           end
        else (* (weapons>1) or (bays>0) or (launchers>0) *)
          begin
            ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].id + 4000; { cannot fight  }
            ShipSortTablePtr^[i].icon  := ICON_SHIP_PASSIVE;
            ShipSortTablePtr^[i].color := COLOR_SHIP_PASSIVE;
          end
       else (*(fuel > 0) *)
        begin
         ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].id + 5000; { ships without fuel }
         ShipSortTablePtr^[i].icon  := ICON_SHIP_NO_FUEL;
         ShipSortTablePtr^[i].color := COLOR_SHIP_NO_FUEL;
        end
       end
       else (* (fuel <>-1) and (mission <> -1) and (enemy <> -1) and (fcode <>#$FF#$FF#$FF) *)
         ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].id + 6000; { enemy ships }

    { Prepare key for hull id}
    if (ShipSortTableType = 2) then
    for i := 1 to ShipSortTableIndex do
     with TTurn^.data^.ship[ShipSortTablePtr^[i].id]^ do
     if (hull <> -1)and(owner <> -1) then
     begin
       ShipSortTablePtr^[i].key  := hull;
       ShipSortTablePtr^[i].key2 := ShipSortTablePtr^[i].id;

       if (OwnShipDesign(player,hull)) then
       begin
         ShipSortTablePtr^[i].icon  := ICON_SHIP_OWN_DESIGN;
         ShipSortTablePtr^[i].color := COLOR_SHIP_OWN_DESIGN;
       end;
     end
     else
     {unknown hull}
     begin
       ShipSortTablePtr^[i].key  := 200;
       ShipSortTablePtr^[i].key2 := ShipSortTablePtr^[i].id;
     end;

    { Prepare key for tow }
    if (ShipSortTableType = 3) then
    for i := 1 to ShipSortTableIndex do
     with TTurn^.data^.ship[ShipSortTablePtr^[i].id]^ do
     if (mission <> -1)and(tow_ship <> -1) then
     begin
       if (ShipSortTablePtr^[i].key = 0) then
          ShipSortTablePtr^[i].key   := ShipSortTablePtr^[i].id  + 2000; {default key}

       if (mission = 7)and (tow_ship > 0) then { mission tow }
       begin
         ShipSortTablePtr^[i].key   := ShipSortTablePtr^[i].id * 2;

         ShipSortTablePtr^[i].icon  := ICON_SHIP_TOWING;
         ShipSortTablePtr^[i].color := COLOR_SHIP_TOWING;

         towed := 0;
         for j:=1 to ShipSortTableIndex do
          if (ShipSortTablePtr^[j].id = tow_ship) then towed := j;

         if (towed > 0) then
         begin
          if (ShipSortTablePtr^[towed].key > 2000)or(ShipSortTablePtr^[towed].key = 0) then
              ShipSortTablePtr^[towed].key := ShipSortTablePtr^[i].id * 2 + 1;

         if (ShipSortTablePtr^[towed].icon = NO_ICON) then
              ShipSortTablePtr^[towed].color := COLOR_SHIP_TOWED
         else
              ShipSortTablePtr^[towed].color := COLOR_SHIP_TOWED_BY_TWO_SHIPS;

         if (TTurn^.data^.ship[ShipSortTablePtr^[towed].id]^.warp > 0) and
            (ShipSortTablePtr^[towed].color = COLOR_SHIP_TOWED) then
              ShipSortTablePtr^[towed].color := COLOR_SHIP_TOWED_HAS_WARP;

         if (ShipSortTablePtr^[towed].icon = NO_ICON) then
              ShipSortTablePtr^[towed].icon  := ICON_SHIP_TOWED;

         end;
       end;
    end
     else
     begin
       if ( UnderTow(ShipSortTablePtr^[i].id) > 0) then
         ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].id + 5000;
     end;

    {Sort}
    if ShipSortTableIndex > 1 then
      for i := 1 to ShipSortTableIndex-1 do
        for j := i+1 to ShipSortTableIndex do
         if ShipSortTablePtr^[j].key < ShipSortTablePtr^[i].key then
          begin
            swap := ShipSortTablePtr^[j];
            ShipSortTablePtr^[j] := ShipSortTablePtr^[i];
            ShipSortTablePtr^[i] := swap;
          end
          else
           if (ShipSortTablePtr^[j].key = ShipSortTablePtr^[i].key) then
           if ShipSortTablePtr^[j].key2 < ShipSortTablePtr^[i].key2 then
          begin
            swap := ShipSortTablePtr^[j];
            ShipSortTablePtr^[j] := ShipSortTablePtr^[i];
            ShipSortTablePtr^[i] := swap;
          end
    end;

    if SimActive then                                   {4.1.48: lost in a simulated fight}
      for i := 1 to ShipSortTableIndex do
        if SimRiskOf(ShipSortTablePtr^[i].id)>0 then
        begin
          ShipSortTablePtr^[i].icon:=mrkSkull;
          ShipSortTablePtr^[i].color:=LightRed;
        end;

    {Find ObjL0}
    for i := 1 to ShipSortTableIndex do
      if lock=ShipSortTablePtr^[i].id or LockS then ObjL0:=(i-1) div 10;

    ShipN:=ObjN;
    with TTurn^.data^ do
    begin
      if showM then
        for i:=1 to 500 do
          if (mines[i]<>nil) then if (mines[i]^.x=lx) and (mines[i]^.y=ly) then
          begin
            if lock=i or LockM then ObjL0:=ObjN div 10;
            inc(ObjN);
          end;
      MineN:=ObjN;
      if showI then
        for i:=1 to 50 do
          if (ion[i]<>nil) then if (ion[i]^.x=lx) and (ion[i]^.y=ly) then
          begin
            if lock=i or LockI then ObjL0:=ObjN div 10;
            inc(ObjN);
          end;
      IonN:=ObjN;
      if showU then
        for i:=0 to 199 do
          if (worm[i]<>nil) then if (worm[i]^.x=lx) and (worm[i]^.y=ly) then
          begin
            if lock=i or LockW then ObjL0:=ObjN div 10;
            inc(ObjN);
          end;
      WormN:=ObjN;
      if showU then
        for i:=1 to 100 do
          if (ufo[i]<>nil) then if (ufo[i]^.x=lx) and (ufo[i]^.y=ly) then
          begin
            if lock=i or LockU then ObjL0:=ObjN div 10;
            inc(ObjN);
          end;
      UfoN:=ObjN;
      if showA then
        for i:=1 to nmark do
          with mark^[i] do
          if ((mtype<>mrkNone) and (x=lx) and (y=ly)) or
             ((mtype in [mrkLine,mrkDLine]) and (x+dx=lx) and (y+dy=ly)) then
          begin
            if lock=i or LockA then ObjL0:=ObjN div 10;
            inc(ObjN);
          end;
      MarkN:=ObjN;
    end;
    if lock=0 then PlanN:=0
              else PlanN:=PSearchXY(lx,ly);
  end;

function GoToShipXY (var h:sptr; x,y,k:int) : int;
  { find k-th ship at (x,y) }
  var   i       : int;
  begin
    for i:=1 to NUM_SHIPS do
      if ShipIsHere(i,x,y) then
      begin
        h:=TTurn^.data^.ship[i];
        dec(k);
        if k<=0 then begin GoToShipXY:=i or LockS; Exit end;
      end;
    h:=nil;
    GoToShipXY:=0;
  end;

function GoToShipXYSorted (var h:sptr; x,y,k:int) : int;
  var   i       : int;
  begin
    if (k>0) and (ShipSortTableIndex > 0) and (k<=ShipSortTableIndex ) then
    begin
      h:=TTurn^.data^.ship[ShipSortTablePtr^[k].id];
      GoToShipXYSorted:=ShipSortTablePtr^[k].id or LockS;
      Exit;
    end;
    h:=nil;
    GoToShipXYSorted:=0;
  end;

function ShipNumXY (h:sptr; x,y:int) : word;
  var   i,k     : int;
  begin
    k:=0;
    for i:=1 to NUM_SHIPS do
      if ShipIsHere(i,x,y) then begin
        inc(k);
        if (h<>nil) then if (TTurn^.data^.ship[i]=h) then Break;
      end;
    ShipNumXY:=k;
  end;

{ Who controls this ship next turn - not in vpadata to avoid cross-link to vpacc }
(* function NewShipControler(sid:int):int;
var s:sptr;
begin
  {$IFDEF VPACC}
  NewShipControler:=GetNewRCOwner(sid);
  {$ELSE}
  s:=TTurn^.data^.ship[sid];
  if (s=NIL) then NewShipControler:=0 else NewShipControler:=s^.owner;
  {$ENDIF}
end; *)

function GoToMinesXY (var m:mptr; x,y,k:int) : int;
  var   i       : int;
  begin
    with TTurn^.data^ do
    for i:=1 to 500 do
      if (mines[i]<>nil) then if (mines[i]^.x=x) and (mines[i]^.y=y) then
      begin
        m:=mines[i];
        dec(k);
        if k<=0 then begin GoToMinesXY:=i or LockM; Exit end;
      end;
    m:=nil;
    GoToMinesXY:=0;
  end;

function GoToIonXY (var ii:iptr; x,y,k:int) : int;
  var   i       : int;
  begin
    with TTurn^.data^ do
    for i:=1 to 50 do
      if (ion[i]<>nil) then if (ion[i]^.x=x) and (ion[i]^.y=y) then
      begin
        ii:=ion[i];
        dec(k);
        if k<=0 then begin GoToIonXY:=i or LockI; Exit end;
      end;
    ii:=nil;
    GoToIonXY:=0;
  end;

function GoToWormXY (var w:wptr; x,y,k:int) : int;
  var   i       : int;
  begin
    with TTurn^.data^ do
    for i:=0 to 199 do
      if (worm[i]<>nil) then if (worm[i]^.x=x) and (worm[i]^.y=y) then
      begin
        w:=worm[i];
        dec(k);
        if k<=0 then begin GoToWormXY:=i or LockW; Exit end;
      end;
    w:=nil;
    GoToWormXY:=0;
  end;

function GoToUfoXY (var u:uptr; x,y,k:int) : int;
  var   i       : int;
  begin
    with TTurn^.data^ do
    for i:=1 to 100 do
      if (ufo[i]<>nil) then if (ufo[i]^.x=x) and (ufo[i]^.y=y) then
      begin
        u:=ufo[i];
        dec(k);
        if k<=0 then begin GoToUfoXY:=i or LockU; Exit end;
      end;
    u:=nil;
    GoToUfoXY:=0;
  end;

function GoToMarkXY (var a:MapMark; x,y,k:int) : int;
  var   i       : int;
  begin
    with TTurn^.data^ do
    for i:=1 to nmark do
      with mark^[i] do
      if ((mtype<>mrkNone) and (x=lx) and (y=ly)) or
         ((mtype in [mrkLine,mrkDLine]) and (x+dx=lx) and (y+dy=ly)) then
      begin
        a:=mark^[i];
        dec(k);
        if k<=0 then begin GoToMarkXY:=i or LockA; Exit end;
      end;
    GoToMarkXY:=0;
  end;

procedure ObjList;
  var   h       : sptr;
        m       : mptr;
        ii      : iptr;
        w       : wptr;
        u       : uptr;
        a       : MapMark;
        k       : byte;
        l       : int;
        s       : string[8];
        n       : int;
        ms      : str20;
        mls     : byte absolute s;
        s_      : char;
      {$IFDEF VPACC}
        phc     : PPHostCommand;
      {$ENDIF}
  procedure Highlight;
    begin
      SetFillStyle(SolidFill,8);
      Bar(MX0,l,639,l+7);
      Obj0:=k;
    end;
  begin
    if (distlock<>0) and (dll<400) then Exit;
    if distlock<>0 then Clear(MX0-8,ListY-3,639,dll-2)
    else begin
      Clear(MX0-8,ListY-3,639,479);
      DrawHelpPrompt;
    end;
    with TTurn^.data^ do
    begin
    {$IFDEF VPACC}
    { this re-uses the place where VPA usually says '<Planet>'. When
      we are at a planet, there's no point in going to one :-) }
    if (planet[PlanN]<>nil) then if (PlanN<>0) and (ltype=LockP) and (turn=today) and PHOST and EnableGive
        and (planet[PlanN]^.owner=player) then
    begin
      phc := GetPHostCmd(phc_GivePlanet, PlanN);
      if phc<>nil then begin
        SetColor(Green);
        OutTextXY(MX0,ListY,'Giv:' + phc^.arg);
      end else begin
        SetColor(cPInfo);
        OutTextXY(MX0,ListY,'Give');
      end;
      if RWMode then begin
        SetColor(White);
        OutTextXY(MX0+2*8,ListY,'v');
      end;
    end;
   {$ENDIF}
   end;
    if lock=0 then Exit;
    Obj0:=0;
    k:=ObjL0*10+1; l:=378;
    while (k<=ObjN) and (k<=ObjL0*10+10) do
    begin
      if k<=ShipN then
      begin
        n:=GoToShipXYSorted(h,lx,ly,k);
        if h<>nil then
        begin
          if n=lock then Highlight;
          SetColor(RaceColor[h^.owner,_S_]);
          with h^ do
          begin
          if hull<>-1 then
            if owner=player then OutTextXY(MX0+24,l,name)
                            else OutTextXY(MX0+24,l,Hulls[hull].name)
          else begin
            if mass=-1 then s:='' else s:=' ('+NStr0(mass)+'kt)';
            OutTextXY(MX0+24,l,'Ship '+NStr0(n and LockLo)+s);
          end;
            if (ShipSortTablePtr^[k].icon <> NO_ICON) then
            begin
              SetColor(ShipSortTablePtr^[k].color);
              DrawMark (MX0+0-5,l+4+MarkOffsetY(ShipSortTablePtr^[k].Icon),
                       ShipSortTablePtr^[k].color,
                       ShipSortTablePtr^[k].Icon);
            end;
          end;
          {Display status of object on the act-list.}
          if ((actlist[n and LockLo] and LockS) = LockS) and ShowCheckMark then
            DrawCheckMark( MX0+16+1, l+1, CheckMarkColor);
        end;
      end else
      if k<=MineN then
      begin
        n:=GoToMinesXY(m,lx,ly,k-ShipN);
        if n=lock then Highlight;
        SetColor(RaceColor[m^.owner,_M_]);
        if m^.web and 1=0 then s:='field' else s:='WEB';
        OutTextXY(MX0+24,l,'Mine '+s+' '+NStr(n and LockLo));
      end else
      if k<=IonN then
      begin
        n:=GoToIonXY(ii,lx,ly,k-MineN);
        if n=lock then Highlight;
        SetColor(cIInfo);
        OutTextXY(MX0+24,l,'Ion storm '+NStr(n and LockLo));
      end else
      if k<=WormN then
      begin
        n:=GoToWormXY(w,lx,ly,k-IonN);
        if n=lock then Highlight;
        SetColor(cWInfo);
        OutTextXY(MX0+24,l,'Wormhole '+NStr0(n and LockLo));
      end else
      if k<=UfoN then
      begin
        n:=GoToUfoXY(u,lx,ly,k-WormN);
        if n=lock then Highlight;
        SetColor(u^.color);
        OutTextXY(MX0+24,l,u^.name);
      end
      else
      if k<=MarkN then
      begin
        n:=GoToMarkXY(a,lx,ly,k-UfoN);
        if n=lock then Highlight;
        SetColor(LightGray);
        OutTextXY(MX0+24+16,l,'marker');
        DrawMark(MX0+24+4,l+4+MarkOffsetY(a.mtype),a.color,a.mtype);
      end;
      Str(k:2,s);
      SetColor(cSInfo);
      OutTextXY(MX0,l,s);
      SetColor(White);
      OutTextXY(MX0+8,l,s[2]);
      inc(l,8);
      inc(k);
    end;
    SetColor(White);
    case ShipSortTableType of
      0 : s_:=' ';
      1 : s_:='B';
      2 : s_:='H';
      3 : s_:='T';
    end;
    OutTextXY(MX0-8,ListY+12*8,s_);
    if ObjL0>0 then OutTextXY(MX0+24,ListY+12*8,'PgUp');
    if (ObjN>0) and (ObjL0<(ObjN-1) div 10) then OutTextXY(640-4*8,ListY+12*8,'PgDn');
    if PlanN<>0 then
    begin
      if (lbase<>nil) or (ltype<>LockP) then
      begin
        SetColor(cPInfo);
        OutTextXY(640-8*8,ListY,'<Planet>');
        SetColor(White);
        OutTextXY(640-7*8,ListY,'P');
      end;
      with TTurn^.data^ do
      if (planet[PlanN]<>nil) then if (lbase=nil) and (eplan[PlanN].activity and EP_Base<>0) and
         (planet[PlanN]^.build<>1) then
      begin
        k:=IIF(ltype=LockP,6,18);
        SetColor(IIF((base[PlanN]<>nil) or (newplan[PlanN] and NP_Base<>0),cPInfo,cOPInfo));
        OutTextXY(640-k*8,ListY,'<Base>');
        if base[PlanN]<>nil then
        begin
          SetColor(White);
          OutTextXY(640-(k-1)*8,ListY,'B');
        end;
      end;
    end;
  end;

function CheckClone (baseId:int) : int;
  { -1 - impossible, 0 - possible but not active, 1..999 - id being cloned }
  var   i,x,y,k : int;
        h       : sptr;
  begin
    CheckClone:=-1;
    if (not Cloning) or (CloneCost[player]=32767) then Exit;
    with TTurn^.data^ do
    begin
      x:=xyplan[baseId,1];
      y:=xyplan[baseId,2];
    end;
    for i:=1 to ShipNumXY(NIL,x,y) do
    begin
      k:=GoToShipXY(h,x,y,i);
      if (h<>nil) then if (h^.when=turn) and (h^.owner=player) and not OwnShipDesign(player,h^.hull) then
        if h^.fcode<>'cln' then CheckClone:=0
                           else begin CheckClone:=k and LockLo; Exit end;
    end;
  end;

procedure HullTypes;
  const HY0     = 176;
        HY1     = 344;
  var   i,j,l   : word;
        myrace  : int;
  procedure ScanAllHulls;
    var i,k,j0  : int;
    begin
      k:=1; j0:=j;
      for i:=1 to NUM_HULLS do
      begin
        if HullFit(i,lship^.mass1,lship^.mass2) then
        begin
          if j=HY1 then
            if k<ScanH then begin j:=j0; inc(k) end
                       else begin hOver:=Yes; Break end;
          if j<HY1 then
          begin
            if k=ScanH then OutTextXY(MX0,j,Hulls[i].name);
            inc(j,8);
          end;
        end;
      end;
      SetColor(White);
      if ScanH>1 then OutTextXY(MX0,j,'Home');
      if hOver   then OutTextXY(640-3*8,j,'End');
    end;
  begin
    Clear(MX0,HY0+16,639,344+7);
    eAllH:=No; hOver:=No;
    with lship^ do
    begin
      SetColor(cSInfo);
      j:=HY0+16;
      if AllH then ScanAllHulls
      else begin
        if TrueHullByRace then myrace:=Race[owner]
                          else myrace:=owner;
        for i:=1 to MAX_RH do            {4.1.74: was 20}
        begin
          l:=RaceHull[myrace,i];
          if j>=HY1 then Break;          {4.1.75: the list ends at the bottom of the panel}
          if HullFit(l,mass1,mass2) then
          begin
            OutTextXY(MX0,j,Hulls[l].name);
            inc(j,8);
          end;
        end;
      end;
      if j>=HY0+24 then
      begin
        SetColor(White);
        OutTextXY(MX0+14*8,HY0,'A');
        SetColor(IIF(AllH,cSInfo+8,DarkGray));
        OutTextXY(MX0+13*8,HY0,'( ll)');
        SetColor(cSInfo);
        eAllH:=Yes;
      end;
      if j>HY0+24 then OutTextXY(MX0,HY0,'It might be:')
      else if j=HY0+24 then
        begin
          if (not AllH) or (ScanH=1) then
            OutTextXY(MX0,HY0+8,'I think it is a')
        end
      else begin
        SetColor(Red);
        OutTextXY(MX0,HY0,'This ship COUDN''T');
        OutTextXY(MX0,HY0+8,'be constructed');
        OutTextXY(MX0,HY0+16,'by '+RaceName[owner]);
        SetColor(cSInfo);
        j:=HY0+48;
        ScanAllHulls;
        if j>HY0+56 then OutTextXY(MX0,HY0+32,'It might be:')
        else if j=HY0+56 then OutTextXY(MX0,HY0+40,'It is SURELY a');
      end;
    end;
  end;

{ 4.1.82: one line of the right column in the small font, at most 144 pixels wide }
procedure SmallLine (y:int; s:string);
  begin
    if UseSmallFont then SetTextStyle(SmallFont,HorizDir,4);
    while (s<>'') and (TextWidth(s)>640-MX0) do Dec(s[0]);
    OutTextXY(MX0,y-IIF(UseSmallFont,2,0),s);
    if UseSmallFont then SetTextStyle(DefaultFont,HorizDir,1);
  end;

procedure SayMoving;            { currently called for lship only }
  var   e,f     : int;
        towed   : int;
        w0,w1   : int;          {4.1.80: warp of the record, warp shown}
        s       : string[2];
  begin
    Clear(MX0,128,639,136+7);
    with lship^ do
    begin
      towed:=UnderTow(lock and LockLo);
      if towed<>0 then
      begin
        SetColor(Yellow);
        if TowAssumed(TTurn^.data^.ship[towed],lship) then      {4.1.82: foreign ship, data not known}
          SmallLine(128,'assumed to be towed by '+NStr0(towed))
        else
        OutTextXY(MX0,128,'Being towed by '+NStr0(towed));
      end;
      SetColor(cSInfo);
          {Quapla: warp<>0 and warp=0 makes no sense}
      if ((warp<>-1) and (warp=0)) or (wx or wy=0) or (mission=ExtMissionsStartAt+18) then {No Move while Training}
        begin if towed=0 then OutTextXY(MX0,128,'Not moving') end
      else begin
        if mission=-1 then
        begin
          if (towed=0) and (enemy<>-1) then OutTextXY(MX0,128,'Heading: '+NStr0(enemy));
        end
        else if warp<>-1 then
        begin
          if towed=0 then OutTextXY(MX0,128,'Dest: '+Location(x+wx,y+wy));
          CalcMovement(lship,StdTowPtr(lship^),f,e);
          if e>0 then OutTextXY(640-7*8,136,'ETA:'+NStrMax(e,3,'+'));
        end;
      end;
      if warp<>-1 then
      begin
        w1:=warp;               {4.1.80}
        OutTextXY(MX0,136,'Warp:');
        if towed<>0 then
          begin if warp>0 then SetColor(Yellow) end
        else if (damage>19) and (warp>IIF(race[owner]=2,15,10)-Trunc((damage-Sup div 5)/10)) then
          SetColor(LightRed)
        else if (El<>-1) and (warp<>GetSafeWarp(El)) then SetColor(IIF(warp>GetSafeWarp(El),LightRed,Yellow));
        if (ADDON.NUUF) and (warp>El) then begin 
          SetColor(LightMagenta);
          if (damage>0) then begin
            w1 := El;           {4.1.80: only shown - the order in the record must not change}
            w0 := warp; warp := El;
            CalcMovement(lship,StdTowPtr(lship^),f,e); 
            warp := w0;
            {! NU: possible overdrive with "UnlimitedFuel"-option marked (Bug or Feature?)          }
          end;
          if e>0 then begin 
            Clear(640-7*8,136,639,136+7);
            OutTextXY(640-7*8,136,'ETA:'+NStrMax(e,3,'+'));
          end;
        end;
        OutTextXY(MX0+6*8,136,NStr0(w1));
        if RWMode and (turn=today) and (distlock=0) and (owner=player) then
        begin
          SetColor(White);
          OutTextXY(MX0,136,'W');
        end;
        SetColor(cSInfo);
      end;
    end;
  end;

procedure SayMission (h:sptr; number:int);
  var   s       : str20;
        mp      : MITptr;
        xx      : int;
        NU      : boolean;
  begin
    SetColor(cSInfo);
    with h^ do begin
      if mission>=0 then begin
        if (mission>=900) and (owner = player) then begin
          NU := true;
          mission := mission-900;
        end else NU := false;
        if mission<=15 then begin
          if mission<>9 then s:=Missions[mission]
                        else begin
                          s:=SpecMisn[Race[RealShipOwner(number)]];
                          if (Race[RealShipOwner(number)]=3) and (upcase(fcode[1])<>'X') then
                            s:=s+' D.'
                          else SetColor(Yellow);
                        end;
        end else begin
          mp:=MIT;
          while (mp<>nil) and (mp^.mission<>mission) do mp:=mp^.next; {4.0a8: was stopped by 'and (mission = 899)'}
          if mp<>nil then s:=mp^.name
                     else s:='Mission '+NStr0(mission);
          xx:=MX0+6*8;
          if (mp=nil) or (mp^.param and MIT_I<>0) then begin
            OutTextXY(xx,200,'I='+NStr0(intr_ship));
            inc(xx,6*8);
          end;
          if (mp=nil) or (mp^.param and MIT_T<>0) then
            OutTextXY(xx,200,'T='+NStr0(tow_ship));
        end;
        if mission in [7,8] then
        begin
          s:=s+' '+NStr0(IIF(mission=7,tow_ship,intr_ship));
          SetColor(Yellow);
          if (mission=7) and (not OneEngineTow) and (hull<>-1) and   {4.1.80}
             (Hulls[hull].engines<2) then SetColor(LightRed);
        end else
        { FIXME: handle Super Spy here? }
        if (mission in [10,ExtMissionsStartAt+10]) and (damage>=CloakPreventDamage) and
           (Sup<(damage-CloakPreventDamage+1)*5) then SetColor(LightRed);
        OutTextXY(MX0+6*8,192,s);
        SetColor(cSInfo);
        if (NU) then s:='Misn+' else s:='Misn:'; 
        OutTextXY(MX0,192,s);
      end;
      if (NU) and (owner=player) then mission := mission + 900;
    end;
  end;

{ 4.0.28: planets.nu.  Ship 'number' has the mission Mine Sweep and stands in a
  foreign web mine field.  Host order: sweep, decay, web drain - all before
  the ship moves.  The line says how many units all own sweepers in that web
  remove, the radius after sweep and decay, and whether the ship is still in
  the web then (web drain). }
procedure WebSweepLine (number:word; y0:int);
  var   i,j,rt,mis : int;
        d          : real;
        sw,u       : long;
        drain      : boolean;
        sh         : sptr;
  function RealMission (m:int) : int;
    begin
      if m>=900 then RealMission:=m-900 else RealMission:=m;
    end;
  function InWeb (s:sptr; m:mptr) : boolean;
    begin
      InWeb:=Sqrt(1.0*Sqr(1.0*s^.x-m^.x)+Sqr(1.0*s^.y-m^.y))-Trunc(Sqrt(m^.units))<1;
    end;
  begin
    sh:=TTurn^.data^.ship[number];
    if (sh=nil) or (sh^.owner<>player) or (sh^.when<>turn) then Exit;
    if (RealMission(sh^.mission)<>2) or (sh^.fuel<=0) or (sh^.weapons<=0) or (sh^.Wl<=0) then Exit;
    with TTurn^.data^ do
    for i:=1 to NUM_MINES do
      if mines[i]<>nil then
      if (mines[i]^.web and 1=1) and (mines[i]^.when=turn) and (mines[i]^.owner<>player) and (mines[i]^.units>0) then
      if InWeb(sh,mines[i]) then
      begin
        sw:=0;
        for j:=1 to NUM_SHIPS do
          if ship[j]<>nil then
          if (ship[j]^.owner=player) and (ship[j]^.when=turn) and (RealMission(ship[j]^.mission)=2) and
             (ship[j]^.fuel>0) and (ship[j]^.weapons>0) and (ship[j]^.Wl>0) then
            if InWeb(ship[j],mines[i]) then
              sw:=sw+long(ship[j]^.weapons)*ship[j]^.Wl*ship[j]^.Wl*WebSweepRate;
        u:=MaxL(mines[i]^.units-sw,0);
        if u>0 then u:=MaxL(DecayMineUnits(u,Yes),0);
        rt:=Trunc(Sqrt(u));
        d:=Sqrt(1.0*Sqr(1.0*sh^.x-mines[i]^.x)+Sqr(1.0*sh^.y-mines[i]^.y));
        drain:=(u>0) and (d-rt<1);
        Clear(MX0,y0,639,y0+7);
        if NuNoDrain(sh,mines[i]^.owner) then            {4.0.29; 4.1.78: diplomacy, Sapphire}
        begin
          SetColor(LightGreen);
          OutTextXY(MX0,y0,'W'+NStr0(i)+' -'+NStr0(sw)+' R'+NStr0(rt)+' immune');
          Exit;
        end;
        SetColor(IIF(drain,LightRed,LightGreen));
        if drain then OutTextXY(MX0,y0,'W'+NStr0(i)+' -'+NStr0(sw)+' R'+NStr0(rt)+' DRAIN')
                 else OutTextXY(MX0,y0,'W'+NStr0(i)+' -'+NStr0(sw)+' R'+NStr0(rt)+' ok');
        Exit;
      end;
  end;

{ 4.1.84: c or n on a foreign ship with unknown cargo: fuel and cargo in kt, for the mass in a tow and in
  the simulation.  Empty = as seen.  In the real turn the seen mass stays in the database. }
function ForeignLoad : boolean;
  var s   : string[6];
      v,c,n : int;
  begin
    ForeignLoad:=No;
    if not RWMode or (turn<>today) or (ltype<>LockS) or (distlock<>0) or (lship=nil) then Exit;
    if (lship^.owner=player) or (lship^.fuel<>-1) or (lship^.M<>-1) or (lship^.hull<1) then Exit;
    ForeignLoad:=Yes;
    n:=lock and LockLo;
    MouseDisabled:=True;
    Clear(MX0,152,639,159);
    SetColor(Yellow);
    OutTextXY(MX0,152,'Ne+Crgo:');
    s:=GetStr(MX0+8*8,152,5);
    if GetStrKey=13 then
    begin
      Val(s,v,c);
      if s='' then
      begin
        if (MassWas[n]<>0) and not SimActive then begin lship^.mass:=MassWas[n]-2; MassWas[n]:=0 end;
      end
      else if (c=0) and (v>=0) and (v<=20000) then
      begin
        if (MassWas[n]=0) and not SimActive then MassWas[n]:=lship^.mass+2;
        lship^.mass:=Hulls[lship^.hull].mass+v;
      end;
    end;
    ShipInfo;
  end;

procedure ShipInfo;
  var   stw     : string[24]; {4.1.1}
        stf     : boolean;
        idr     : TIonDrag;   {4.1.27}
        itx     : string;     {4.1.29}
        itc     : int;
        twc     : byte;       {4.1.82}
        s       : string[18];
        s1      : string[4];
        s2      : string[79];
        h       : sptr;
        eh      : srec;
        i,j,l,k : int;
        number  : word;
        b       : bptr;
        p       : pptr;
{$IFDEF TASKS}
        tsk     : taskptr;
{$ENDIF}
        hf      : int;
        equip_known  : boolean;
        new_function : boolean;
       {$IFDEF vpacc}
        phc     : PPHostCommand;
        pha     : PHullFunctionArray;
        nhf     : int;
        thf     : THullFunction;
       {$ENDIF}

  begin
    if ltype<>LockS then Exit;
    number:=lock and LockLo;
    if (number=0) or (number>NUM_SHIPS) then Exit;
    Clear(MX0,72,639,359);
    h:=TTurn^.data^.ship[number];
    if (h=nil) or (h^.when<>turn) then Exit;
    if PlanN<>0 then b:=TTurn^.data^.base[PlanN] else b:=nil;
    lship:=h;
    with lship^ do
    begin
      if ((actlist[number] and LockS)<>LockS) or (turn<>today)  then SetColor(cActive)
      else SetColor(cNonActive);
      i := ShipExpLevelX(number);    {4.1.73: A3 - also from the experience points}
      if i >= 0 then begin
        j := EPShipAging;     {15 EXP each turn}
        eh := lship^;
        CalcMove(eh,StdTowPtr(eh),yes);
        
        {Experience added by Mission+18}
        if (mission=ExtMissionsStartAt+18) then begin
          l := 0;
          if PlanN<>0 then
          begin
            p:=TTurn^.data^.planet[PlanN];
            if (p<>nil) then if (p^.when=turn) and (p^.owner=player) then
              l := min(intr_ship,p^.supplies);
          end;
          j:=j+GetExpShip(lship, l);
          {Still to do: Check friendly Planets, 10.12.17}
        end
        else begin 
          {Expierence added by movement}
          if (UnderTow(number) = 0) and (warp>0) and (wx or wy <> 0) then begin
            hf:=trunc((Sqrt(Distance2(x,y,eh.x,eh.y))*10-0.1)/10);  {Distance}
            if (IsShipFunc(lship^,hfGravitonic)) then hf:=trunc(hf/2);     {Gravitonic half Distance}
            if (hf>82) then 
              if (fcode='HYP') then j:=j+EPShipHyperjump
                               else j:=j+EPShipChunnel
              else j:=j+trunc(EPShipMovement100LY*hf/100);    {HYP/Chunnel +30}
          end; 
        end; 
        
        {Experience by Alchemy and mkt/lfm/missions}
        if (IsShipFunc(lship^,hfAlchemy)) and (fcode<>'NAL') then
          if Addon.NU then                      {4.1.81: planets.nu client: 1 point for each 100 supplies used}
          begin
            if UpCase(fcode)<>'NAL' then
              if NuExtraAlchemy(fcode) then j:=j+(Sup div 6)*6 div 100
                                       else j:=j+(Sup div 9)*9 div 100;
          end
          else
              j:=j+trunc((Sup div 3)*EPShipAlchemy100KT / 100);
        if (bays>0) then j:=j+trunc(CalcMassMove(h)*EPShipBuild10Fighters / 10);
        if (launchers>0) then j:=j+trunc(CalcMassMove(h)*Tl*Tl*EPShipBuild1000TorpUnits / 1000);

        s := ' (L' + NStr0(i) + '  +'+NStr(j)+')'; {Quapla EXP}
        SetTextStyle(SmallFont,HorizDir,4);
        OutTextXY(MX0+8*8,72-2,s); 
        if NumExperienceLevels>0 then           {4.1.73: A3 - level name, points, next level}
        begin
          ShipExpGrowthId:=number; ShipExpGrowth:=j;
          OutTextXY(MX0,103,ExpInfoLine(i,ShipExpPoints(number),j));
        end;
        SetTextStyle(DefaultFont,HorizDir,1);
      end;
      OutTextXY(MX0,72,'Ship '+NStr(number));
      OutTextXY(MX0,80,'Race: '+RaceName[owner]);
      if hull<>-1 then OutTextXY(MX0,88,Hulls[hull].name);
      SetColor(cSInfo);
      OutTextXY(MX0,112,'at '+Location(x,y));
      if name[1]<>#$FF then
      begin
        SetColor(LightGray);
        OutTextXY(MX0,96,name);
      end;
      if mass<>-1 then begin
        if hull<>-1 then
        begin
          if (owner<>player) and (not IsData[owner]) and (turn=today) then 
            OutTextXY(632,72,'F');
        end
        else begin
          if turn=today then SetColor(white);
          OutTextXY(MX0+9*8,88,'H');
          SetColor(cSInfo);
          OutTextXY(MX0,88,'(unknown  ull)');
          AllH:=No; ScanH:=1; HullTypes;
        end;
      end {mass known};
      SayFuel;
      SayMoving;
      if mass<>-1 then
      begin
        s:=NStr0(mass); l:=Length(s); s2:='';
        if ShowMassDiff and (owner<>player) and (TTurn^.prev<>nil) then begin
          if (TTurn^.prev^.data=nil) then LoadTurnData(TTurn^.prev);
          if (TTurn^.prev^.data<>nil) and (TTurn^.prev^.data^.ship[number]<>nil)
              and (TTurn^.prev^.data^.ship[number]^.hull=hull) and (TTurn^.prev^.data^.ship[number]^.mass<>-1) then begin
            s2:=' ('+NSStr(mass-TTurn^.prev^.data^.ship[number]^.mass)+')';
            inc(l,Length(s2));
          end;
        end;
        if l<=9 then s:=s+' kt';
        if l<=12 then s:=s+s2;
        OutTextXY(MX0,160,'Mass: '+s);
      end;
      equip_known := (hull<>-1) and (El and Wl and Tl<>-1);
      if (mass<>-1) and (hull<>-1) and (fcode = #$FF#$FF#$FF) and not equip_known then
      begin
        { more information on enemy ships }
        SetColor(cSInfo);
        OutTextXY(MX0,216,'Hull mass: '+NStr0(Hulls[hull].mass)+' kt');
        OutTextXY(MX0,224,'Engines  : '+NStr0(Hulls[hull].engines) );
        if (Hulls[hull].weapons > 0) then begin
         OutTextXY(MX0,232,'Max beams: '+NStr0(Hulls[hull].weapons) );
        end;
        if (Hulls[hull].bays > 0) then
         OutTextXY(MX0,240,'Max bays : '+NStr0(Hulls[hull].bays) );
        if (Hulls[hull].launchers > 0) then
         OutTextXY(MX0,240,'Max lunch: '+NStr0(Hulls[hull].launchers) );

        OutTextXY(MX0,176,'Max crew : '+NStr0(Hulls[hull].crew) );
        OutTextXY(MX0,260,'Max cargo: '+NStr0(Hulls[hull].cargo)+' kt' );
        OutTextXY(MX0,268,'Max fuel : '+NStr0(Hulls[hull].fuel)+' kt' );

        OutTextXY(MX0,192,'Mine hit : '+NStr0(Min(100,Trunc( 100.0 * MineHitDamageFor100KT / Hulls[hull].mass )))+' %' );
        OutTextXY(MX0,200,'Web hit  : '+NStr0(Min(100,Trunc( 100.0 * WebHitDamageFor100KT / Hulls[hull].mass )))+' %' );

        {special hull functions }
        j:=0;
        new_function := true;
        {$IFDEF VPACC}
        nhf := EnumHullfuncsForShip(number, NIL, 0, hf_NoRacialAbilities);
        if nhf<>0 then begin
          pha := Malloc(nhf * Sizeof(THullFunction));
          if pha<>nil then begin
            EnumHullfuncsForShip(number, pha, 0, hf_NoRacialAbilities);
            for i:=1 to nhf do begin
              thf := pha^[i];
              if ((thf.BasicFunction) in [SPC_Alchemy,SPC_Refinery]) and not Alchemy then Continue;
              if ((thf.BasicFunction) in [SPC_HeatsTo50..SPC_HeatsTo50]) and not Terraformers then Continue;
              if ((thf.BasicFunction)=SPC_HyperDrive) and not HyperDrive then Continue;
              if ((thf.BasicFunction) in [SPC_Chunneling,SPC_ChunnelSelf,SPC_ChunnelOthers,SPC_ChunnelTarget])
               and not Chunnel then Continue;
              if ((thf.BasicFunction) in [SPC_GloryDeviceLow,SPC_GloryDeviceHigh]) and not GloryDevice then Continue;
              if ((thf.BasicFunction)=SPC_AntiCloak) and not AntiCloak then Continue;
              if ((thf.BasicFunction)=SPC_ImperialAssault) and not ImperialAssault then Continue;
              if ((thf.BasicFunction)=SPC_AdvancedRefinery) and not AdvancedRefinery then Continue;
              if ((thf.BasicFunction) in [SPC_Bioscan,SPC_FullBioscan]) and not BioScanners then Continue;
              if ((thf.BasicFunction)=SPC_ScansAllWormholes) and not Wormholes then Continue;
              if ((thf.BasicFunction)=SPC_Gambling) and not Gambling then Continue;
              if ((thf.BasicFunction)=SPC_RamScoop) and (RamScoop=0) then Continue;

              if new_function then
              begin
                new_function := false;
                inc(j);
              end;
              OutTextXY(MX0,284+j*8,GetBasicFunctionName(thf.BasicFunction));
              inc(j);
            end;
            FreeMem(pha, nhf * Sizeof(THullFunction));
          end;
        end;
        {$ELSE}
        for i:=1 to HullFN do
        begin
          hf:=HullFunc^[i];
          if Lo(hf)=hull then
          begin
            if (HullFuncs(Hi(hf)) in [hfAlchemy,hfRefinery]) and not Alchemy then Continue;
            if (HullFuncs(Hi(hf)) in [hfHeat50..hfHeat100]) and not Terraformers then Continue;
            if (HullFuncs(Hi(hf))=hfHyperDrive) and not HyperDrive then Continue;
            if (HullFuncs(Hi(hf))=hfChunneling) and not Chunnel then Continue;
            if (HullFuncs(Hi(hf)) in [hfGloryDeviceL,hfGloryDeviceH]) and not GloryDevice then Continue;
            if (HullFuncs(Hi(hf))=hfAntiCloak) and not AntiCloak then Continue;
            if (HullFuncs(Hi(hf))=hfImperialAssault) and not ImperialAssault then Continue;
            if (HullFuncs(Hi(hf))=hfAdvRefinery) and not AdvancedRefinery then Continue;
            if (HullFuncs(Hi(hf)) in [hfBioscan,hfFullBioscan]) and not BioScanners then Continue;
            if (HullFuncs(Hi(hf))=hfAllWormScan) and not Wormholes then Continue;
            if (HullFuncs(Hi(hf))=hfGambling) and not Gambling then Continue;
            if (HullFuncs(Hi(hf))=hfRamScoop) and (RamScoop=0) then Continue;

            if new_function then
            begin
              new_function := false;
              inc(j);
            end;

            ItemStr(HullFuncName,Hi(hf),s2);
            OutTextXY(MX0,284+j*8,s2);
            inc(j);
          end;
        end {for each hull function};
        {$ENDIF}
        if (j>2) then OutTextXY(MX0,284,'Hull functions:' )
        else if (j>1) then OutTextXY(MX0,284,'Hull function:' );
      end {mass and hull known [target]};
      if fcode<>#$FF#$FF#$FF then
      begin
        OutTextXY(MX0,168,'FCode:');
        WriteFCode(MX0+7*8,168,cSInfo,fcode);
      end;
      if (crew<>-1) and (hull<>-1) then
      begin
        OutTextXY(MX0,176,'Crew :');
        SetColor(IIF(crew<>Hulls[hull].crew,Yellow,cSInfo));
        OutTextXY(MX0+7*8,176,NStr0(crew));
        if (b<>nil) then if (b^.fOp=1) and (b^.fShip=number) and (crew<>Hulls[hull].crew) then
        begin
          SetColor(LightGreen);
          OutTextXY(640-7*8,176,'(fixed)');
        end;
        SetColor(cSInfo);
      end {crew known};
      if (damage<>-1) and (hull<>-1) then
      begin
        OutTextXY(MX0,184,'Damage:');
        if damage>0 then
        begin
          i:=damage;
          SetColor(LightRed);
          OutTextXY(MX0+8*8,184,NStr(i)+'%');
          if (b<>nil) and (b^.fOp=1) and (b^.fShip=number) then i:=0
          else i:=Max(i-Sup div 5-IIF((Race[owner]=6) and (mission=9) and (fuel>0),10,0),0); {fixed quapla}
          if i<damage then begin
            if i<=0 then
            begin
              if (damage>0) then begin
                SetColor(LightGreen);
                OutTextXY(640-7*8,184,'(fixed)');
              end;
            end else begin
              SetColor(Yellow);
              OutTextXY(640-6*8,184,'('+NStr(i)+'%)');
            end;
          end;
          SetColor(cSInfo);
        end;
      end {damage known};
      SayMission(h,number);
      s2:=SimTowNote(number,twc);              {4.1.82: simulation: the tow of this ship failed}
      if s2<>'' then
      begin
        SetColor(twc);
        SmallLine(IIF(mission>15,120,208),s2);     { below Enemy:; with a third mission line above Dest: }
        SetColor(cSInfo);
      end;
      if (mission<>-1) and (enemy<>-1) then
        OutTextXY(MX0,200+IIF(mission>15,8,0),'Enemy: '+RaceName[enemy]);
      if equip_known then
      begin
        OutTextXY(MX0,215,'Equipment:');
        if El<>-1 then
        begin
          s:='';
          {Show always number of engines
          if (not OneEngineTow) and (Hulls[hull].engines=1) then s:='1 ';
          if (Phost) then begin  }
            str(Hulls[hull].engines,s);
            s:=s+' ';
          {end;}
          OutTextXY(MX0,224,' '+s+Proper(Hulls[hull].engines,Engines[El].name));
        end;
        if (Wl<>-1) and (weapons<>-1) then
        begin
          if weapons=0 then OutTextXY(MX0,232,' No main weapons')
          else OutTextXY(MX0,232,' '+NStr(weapons)+' '+Proper(weapons,Beams[Wl].name));
        end;
        if bays or launchers=0 then OutTextXY(MX0,240,' No bays/launchers')
        else begin
          if bays>0 then OutTextXY(MX0,240,' '+NStr(bays)+Proper(bays,' Fighter bay')) else
          if launchers>0 then OutTextXY(MX0,240,' '+NStr(launchers)+Proper(launchers,' '+Torps[Tl].name+' tube'));
        end;
      end {equipment known};
      if (equip_known or (Wl=-1)) and (IIF(Addon.NU,owner,Race[owner])<>player) and (hull<>-1) and (Hulls[hull].weapons > 0) then begin   {4.1.80: hull not known = crash}
        SetColor(WHITE);
        OutTextXY(MX0+4*8,CY0-8,'S');
        SetColor(cSInfo);
        OutTextXY(MX0,CY0-8,'Try  weep: ');
        if (intr_ship=-1) then OutTextXY(MX0+11*8,CY0-8,'No')
        else if (intr_ship=0) then OutTextXY(MX0+11*8,CY0-8,'Yes')
        else OutTextXY(MX0+11*8,CY0-8,Proper(iif(weapons>0,weapons,Hulls[hull].weapons),
          Beams[abs(intr_ship+1)].name));
      end;
      if (hull<>-1) and (colonists<>-1) and (Sup<>-1) and (credits<>-1) and
         (fuel<>-1) and (T<>-1) and (D<>-1) and (M<>-1) and (TFnum<>-1) and
         (CN<>-1) and (CT<>-1) and (CD<>-1) and (CM<>-1) and (CC<>-1) and (CS<>-1) and (CPl<>-1) and
         (TN<>-1) and (TT<>-1) and (TD<>-1) and (TM<>-1) and (TC<>-1) and (TS<>-1) and (TSh<>-1) then
      begin
        OutTextXY(MX0,CY0,'Cargo: '+NStr0(colonists+Sup+T+D+M+TFnum)+'/'+NStr0(Hulls[hull].cargo)+' kt');
        if (ADDON.NUUF) then OutTextXY(MX0,CY0+8,'Ne: '+NStr(fuel)+' (max)')
		else                 OutTextXY(MX0,CY0+8,'Ne: '+NStr(fuel));
        OutTextXY(MX0,CY0+16,'Tr: '+NStr(T));
        OutTextXY(MX0,CY0+24,'Du: '+NStr(D));
        OutTextXY(MX0,CY0+32,'Mo: '+NStr(M));
        if not ADDON.NUNS then OutTextXY(MX0,CY0+40,'Sp: '+NStr(Sup));
        OutTextXY(MX0,CY0+48,'Cl: '+NStr(colonists));
        OutTextXY(MX0,CY0+56,'$$: '+NStr(credits));
        if bays or launchers<>0 then
        begin
          if bays=0 then s:='Tp: ' else s:='Fg: ';
          if ADDON.NUUA then OutTextXY(MX0,CY0+64,s+'(max)') else OutTextXY(MX0,CY0+64,s+NStr(TFnum));
        end;
        if (CN or CT or CD or CM or CC or CS <>0) or ((mission>=900) and (tow_ship<>0)) then
        begin
          SetColor(cPInfo);
          OutTextXY(MX0+9*8,CY0+8,NStr(CN));
          OutTextXY(MX0+9*8,CY0+16,NStr(CT));
          OutTextXY(MX0+9*8,CY0+24,NStr(CD));
          OutTextXY(MX0+9*8,CY0+32,NStr(CM));
          if (ADDON.NUDTMC) then	OutTextXY(MX0+9*8,CY0+56,NStr(tow_ship));
          OutTextXY(MX0+9*8,CY0+40,NStr(CS));
          OutTextXY(MX0+9*8,CY0+48,NStr(CC));
          if CPl=0 then OutTextXY(MX0,CY0+88,'Jettison cargo!')
                   else OutTextXY(MX0,CY0+88,'Unload to '+NStr0(CPl));
        end;
        if TN or TT or TD or TM or TC or TS<>0 then           {add <field for cash>}
        begin
          SetColor(LightBlue);
          OutTextXY(MX0+14*8,CY0+8,NStr(TN));
          OutTextXY(MX0+14*8,CY0+16,NStr(TT));
          OutTextXY(MX0+14*8,CY0+24,NStr(TD));
          OutTextXY(MX0+14*8,CY0+32,NStr(TM));
          {if (ADDON.NUDTMC) then OutTextXY(MX0+14*8,CY0+56,NStr(<field for cash>));}
          {print transfered $$ not yet implemented Quapla!}
          OutTextXY(MX0+14*8,CY0+40,NStr(TS));       
          OutTextXY(MX0+14*8,CY0+48,NStr(TC));
          OutTextXY(MX0,CY0+80,'Transfer to '+NStr0(TSh));
          SetColor(red);
          if fuel=0 then OuttextXY(MX0,CY0+72,'no Fuel, no Transf.') 
          else if (TT+TD+TM+TS+TC+T+D+M+Sup+colonists+TFNum>Hulls[hull].cargo) then {Overload}
            if VPAExtra then OuttextXY(MX0,CY0+72,'Transfer trimmed')
            else OuttextXY(MX0,CY0+72,'Transfer spoiled')
          else if (TSh>=1) and (TSh<=NUM_SHIPS) then             {4.1.84: a ship without data - was an access to nil}
            if TTurn^.data^.ship[TSh]<>nil then
              if ShipIsCloaking(TTurn^.data^.ship[TSh]^.owner,TTurn^.data^.ship[TSh]^.mission) then {Destination Cloaked}
                if VPAExtra then OuttextXY(MX0,CY0+72,'Transfer to cloaked')
                else OuttextXY(MX0,CY0+72,'No Transfer to cloaked') ;
        end;
      end{cargo known};
      {Display status of object on the act-list.}
      if ((actlist[number] and LockS) = LockS) and ShowCheckMark then begin
        DrawCheckMark( 623, 72, CheckMarkColor);
        {SetColor(CheckMarkColor); OutTextXY(623,72,CheckMarkChar);}
      end;
      stw:=''; stf:=No;      {4.1.27}
      if ADDON.NU and (turn=today) then WebSweepLine(number,CY0+96); {4.0.28}
      if ADDON.NU and (turn=today) and (owner=player) then      {4.1.1}
      begin
        stw:=StellarWarning(TTurn^.data^.ship[number],stf);
        if stw<>'' then
        begin
          Clear(MX0,CY0+96,639,CY0+103);        { same line as the web sweep forecast: the hazard wins }
          SetColor(IIF(stf,LightRed,Yellow));
          OutTextXY(MX0,CY0+96,stw);
        end;
      end;
      if (turn=today) and (owner=player) and not ((stw<>'') and stf) then   {4.1.27: ion storm drag}
      begin
        if SimRiskOf(number)>0 then                     {4.1.48: a fight in the simulated turn}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(LightRed);
          OutTextXY(MX0,CY0+96,'FIGHT: dead '+NStr0(SimRiskOf(number))+'%');
        end
        else if IonDragAt(x,y,1,idr) then
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          if IonFixed(number,i,j) then
          begin
            SetColor(Yellow);
            OutTextXY(MX0,CY0+96,'Ion aimed '+NStr0(idr.dist)+'ly '+NStr0(idr.prob)+'%');
          end
          else begin
            SetColor(LightRed);
            if idr.volt>=400 then OutTextXY(MX0,CY0+96,'ION VORTEX '+NStr0(idr.volt))
            else OutTextXY(MX0,CY0+96,'ION DRAG '+NStr0(idr.dist)+'ly '+NStr0(idr.prob)+'%');
          end;
        end
        else if (warp>0) and ((wx<>0) or (wy<>0)) and (Abs(wx)<5000) and (Abs(wy)<5000) and
                IonDragAt(x+wx,y+wy,2,idr) then
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(LightRed);
          OutTextXY(MX0,CY0+96,'INTO ION STORM');
        end
        else if InterdictInfo(number,itx,itc) then     {4.1.29: planets.nu interdiction}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(itc);
          OutTextXY(MX0,CY0+96,itx);
        end
        else if NuHypWellMiss(number)>0 then            {4.1.46: HYP not pulled to the planet}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(LightRed);
          OutTextXY(MX0,CY0+96,'HYP: 3ly off #'+NStr0(NuHypWellMiss(number)));
        end
        else if EnemyHere(number)>0 then                {4.1.29: escape point, Alt-E}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          if IonFixed(number+10000,i,j) then
          begin
            SetColor(LightGreen);
            OutTextXY(MX0,CY0+96,'Escape point set');
          end
          else begin
            SetColor(Yellow);
            OutTextXY(MX0,CY0+96,'Enemy here: Alt-E');
          end;
        end;
      end;
   {$IFDEF VPACC}
      if (turn=today) and PHOST and EnableRemote then begin
        SetColor(cSInfo);
        case GetNewRCFlag(number) of
          rc_Forbidden: SetColor(Red);
          rc_RemoteControlled, rc_Applying, rc_OurRemoteControlled: SetColor(Green);
          rc_Dropping: SetColor(Yellow);
        end;
        OutTextXY(MX0,CY0+96,'RCtl');
        i:=RealShipOwner(number);
        if i<>owner then begin
          OutTextXY(MX0+5*8,CY0+96,'('+nstr(i)+')');
        end else case GetNewRCFlag(number) of
          rc_Forbidden:        OutTextXY(MX0+5*8,CY0+96,'no');
          rc_Normal:           OutTextXY(MX0+5*8,CY0+96,'allow');
          rc_Applying:         OutTextXY(MX0+5*8,CY0+96,'req''d');
          rc_Dropping:         OutTextXY(MX0+5*8,CY0+96,'drop');
          rc_OurRemoteControlled: OutTextXY(MX0+5*8,CY0+96,'ours');
        end;
        if RWMode then begin
          SetColor(White);
          OutTextXY(MX0+8,CY0+96,'C');
        end;
      end;
      if (turn=today) and PHOST and EnableGive and (owner=player) then begin
        phc := GetPHostCmd(phc_GiveShip, number);
        if phc<>nil then begin
          SetColor(Green);
          OutTextXY(MX0+12*8,CY0+96,'Giv:' + phc^.arg);
        end else begin
          SetColor(cSInfo);
          OutTextXY(MX0+12*8,CY0+96,'Give');
        end;
        if RWMode then begin
          SetColor(White);
          OutTextXY(MX0+14*8,CY0+96,'v');
        end;
      end;
   {$ENDIF}
      if RWMode and (turn=today) and (distlock=0) and (owner=player) then
      begin
        SetColor(White);
        OutTextXY(632,72,'N');
        OutTextXY(MX0,136,'W');
        OutTextXY(MX0,168,'F');
        OutTextXY(MX0,192,'M');
        OutTextXY(MX0,200+IIF(mission>15,8,0),'E');
        OutTextXY(MX0,CY0,'C');
        if ShipN>1 then
        begin
          if TSh=0 then
          begin
            SetColor(cSInfo);
            OutTextXY(MX0+8,CY0+80,'ransfer');
          end;
          SetColor(White);
          OutTextXY(MX0,CY0+80,'T');
        end;
        if PlanN<>0 then
        begin
          p:=TTurn^.data^.planet[PlanN];
          if (p<>nil) and (p^.when=turn) and (p^.owner=player) then
          begin
            if T+D+M+Sup+IIF(Gambling and (IsShipFunc(h^,hfGambling)),0,colonists)+credits>0 then
            begin
              SetColor(cSInfo);
              OutTextXY(MX0,CY0+88,'Unload');
              SetColor(White);
              OutTextXY(MX0,CY0+88,'U');
            end;
            if bays or launchers<>0 then
            begin
              if (b<>nil) and (b^.owner=player) and (not ADDON.NUUA) then begin
                if ((bays>0) and PlanetCanBuildFighter(p)) 
                 or ((launchers>0) and (p^.T>0) and (p^.D>0) and (p^.M>0) and (p^.supplies+p^.funds>=Torps[Tl].cost))
                then begin
                  SetColor(cSInfo);
                  OutTextXY(MX0+9*8,CY0+64,'Buy more');
                  SetColor(White);
                  OutTextXY(MX0+11*8,CY0+64,'y');
                end;
              end;
              i:=Hulls[hull].cargo-T-D-M-Sup-colonists-TFnum;
              if ( (not ADDON.NUUA) and  (launchers>0) and (i>=3) and (p^.T>0) and (p^.D>0) and (p^.M>0) and
                  (MinL(p^.funds+p^.supplies,10000-credits)>=Torps[Tl].cost)) or
                 ((Race[RealShipOwner(number)] in [9..11]) and (bays>0) and
                  (i>=10) and (p^.T>=3) and (p^.M>=2)) then
			  if ( ((ADDON.NUNS) and (p^.funds>=5)) or ((not ADDON.NUNS) and (p^.supplies>=5)) ) then
              begin
                SetColor(cSInfo);
                OutTextXY(640-10*8,CY0+88,'Load&Build');
                SetColor(White);
                OutTextXY(640-10*8,CY0+88,'L');
              end;
            end;
          end;
          if (b<>nil) and (b^.owner=player) then
          begin
            if (b^.fOp=2) and (b^.fShip=number) then
            begin
              SetColor(Yellow);
              OutTextXY(MX0,351,'BEING RECYCLED');
            end;
            if (damage>0) or ((hull<>-1) and (crew<>Hulls[hull].crew)) then   {4.1.80}
            begin
              SetColor(White);
              OutTextXY(MX0+1*8,CY0+72,'i');
              SetColor(Yellow);
              OutTextXY(MX0,CY0+72,'F x');
              if (b^.fOp=1) and (b^.fShip=number) then OutTextXY(MX0+3*8,CY0+72,'ing ship');
            end;
          end;
        end{orbiting a planet};
{$IFDEF TASKS}
        tsk:=FindTask(lock);
        if tsk<>nil then
        begin
          SetColor(LightGray);
          OutTextXY(640-6*8,72,'<  >');
          if tsk^.flag and tfDeac=0 then SetColor(White);
          OutTextXY(640-5*8,72,'F8');
        end;
{$ENDIF}
      end{today, our ship};
      if (owner<>player) and (not IsData[owner]) and
         (mass<>-1) and (mass<>0) and ((mass<MinSM) or (mass>MaxSM) or
           ((hull<>-1) and (not HullFit(hull,mass,mass)))) then
      begin
        Clear(MX0,215,639,344+7);
        SetColor(LightRed);
        OutTextXY(MX0,216,'!!! ATTENTION !!!');
        if (hull<>-1) and (owner<>player) then
        begin
          OutTextXY(MX0,224,' WRONG HULL TYPE');
          OutTextXY(MX0,232,'   ASSUMPTION!');
          if turn=today then
          begin
            OutTextXY(MX0,272,'Press F to cancel');
            OutTextXY(MX0,280,' this assumption');
            SetColor(White);
            OutTextXY(MX0+6*8,272,'F');
          end;
        end
        else begin
          OutTextXY(MX0,224,'    DATA ERROR');
          OutTextXY(MX0,232,'   OR CHEATING!');
        end;
        if (mass<MinSM) or (mass>MaxSM) then OutTextXY(MX0,248,'NEITHER ship can')
                                        else OutTextXY(MX0,248,'This ship CAN NOT');
        OutTextXY(MX0,256,'have such mass');
      end;
    end;
    if not DSdrawn then DrawPath;
    if not SRdrawn then DrawShipRange;
    if not DWdrawn then DrawWarpCircles;
    DrawPlanetYnfos;
    ObjList;
    ExtFeatInfoDisplayHook;
  end;

procedure MineInfo;
  var   s       : string[12];
        s1      : string[12];
        m       : mptr;
        i,k,Y0  : int;
        number  : word;
        nd,dd   : long;
        c       : byte;
        p       : double;
        safe1   : double;
        safe2   : double;
        r       : long;
        decunits: word;           {need unsigned max. 65535}
        sweptunits: word;           {need unsigned max. 65535}
 {      robot   : boolean;}
  begin
    if ltype<>LockM then Exit;
    number:=lock and LockLo;
    if (number=0) or (number>500) then Exit;
    m:=TTurn^.data^.mines[number];
    if m<>nil then
    with m^ do
    begin
      {Make sure our units already contain this turn's mine decay.}
      if when<turn then
        decunits:=AgedMineUnits( units, web, when )     {4.0a19: aged to today}
      else
      if (web and 4=4) then
        decunits:=DecayMineUnits( units, (web and 1=1) )
      else
        decunits:=units;

      ClearInfo;
      SetColor(White);
      if (web and 2=2) and (owner=12) then s:='Someone''s'
                                      else s:=RaceName[owner];
      OutTextXY(MX0,72,s);
      if web and 1=0 then s:='field ' else s:='WEB ';
      OutTextXY(MX0,80,'mine '+s+NStr(number));
      SetColor(LightGray);
      if when=turn then OutTextXY(MX0,88,'(now)')
                   else begin
                     OutTextXY(MX0,88,'('+NStr(turn-when)+Proper(turn-when,' turn')+' ago)');
                     OutTextXY(MX0,96,'aged, estimate');        {4.0a19}
                   end;
      c:=RaceColor[owner,_M_];
      SetColor(c);
      OutTextXY(MX0,104,'Center:('+NStr0(x)+','+NStr0(y)+')');
      OutTextXY(MX0,112,'Radius: '+NStr0(MineRadius(decunits)));
      s:=NStr00(decunits,'SWEPT OUT');
      if (web and 2=2) and (decunits>0) then s:='÷'+s;
      OutTextXY(MX0,120,'Units : '+s);
      OutTextXY(MX0,128,MineQuotaText(owner));   {4.1.73: A3 - UTIL.DAT 43}
      {Highlight 'R' in Radius + 'U' in Units}
      SetColor(White);
      OutTextXY(MX0,112,'R');
{      OutTextXY(MX0,120,'U');   Still to do.... Quapla}
      SetColor(c);
      with TTurn^.data^ do
      begin
        k:=0; nd:=1000000000;
        for i:=1 to NUM_PLANETS do
        begin
          if ( ((owner=player) or IsData[owner]) and ((planet[i]=nil) or (planet[i]^.when<>turn)) ) or
             ((eplan[i].when=turn) and (eplan[i].owner<>owner)) or
             ((planet[i]<>nil) and (planet[i]^.when=turn) and (planet[i]^.owner<>owner))
            then Continue;
          dd:=Distance2(x,y,xyplan[i,1],xyplan[i,2]);
          if dd<nd then begin nd:=dd; k:=i end;
        end;
        if k<>0 then
        begin
          {New Layout - I need the Space.... Quapla}
          if (owner=player) then OutTextXY(MX0,136,' FC-P:'+NStr(k))
                            else OutTextXY(MX0,136,'Nxt-P:'+NStr(k));
          with planet[k]^ do
          if (planet[k]<>nil) and (when=turn) and (fcode<>#$FF#$FF#$FF) and not NuWebNoFC(number) then   {4.1.78}
          begin
            OutTextXY(MX0+10*8,136,' FC:');
            WriteFCode(MX0+14*8,136,c,fcode);
          end;
        end;
        k:=0;
        for i:=1 to NUM_PLANETS do
          if (eplan[i].owner=owner) and (planet[i]<>nil) and (planet[i]^.when=turn) and
             (Copy(planet[i]^.fcode,1,2)='mf') then k:=i;
        if (k<>0) and not NuWebNoFC(number) then   {4.1.78}
        begin
          OutTextXY(MX0,144,'Uni-P:'+NStr(k));
          OutTextXY(MX0+10*8,144,'UFC:');
          WriteFCode(MX0+14*8,144,c,planet[k]^.fcode);
        end;
      end;
      if decunits>0 then
      begin
 {       robot:=(Race[owner]=9);}
        if (web and 4=4) then begin
          s:=NStr0(units);
          if (web and 2=2) and (units>0) then s:='÷'+s;
          OutTextXY(MX0,160,'Pre-decay: '+s);
        end;
{        OutTextXY(MX0,160,'This is equal to:');}
{        if robot then OutTextXY(MX0,186,'(using 4X bonus)');}
        OutTextXY(MX0,168,'equal to: ('+NStr(UnitsPerTorpRate[owner])+'%)');
        for i:=1 to IIF(ADDON.NU,11,10) do {4.0.29}
        begin
          Str(units/(i*i*(UnitsPerTorpRate[owner]/100)):9:2,s);
          OutTextXY(MX0,168+i*8,s+' '+Torps[i].name);
        end;
       { More info }
        Y0 := 256+IIF(ADDON.NU,8,0); {4.0.29: one torpedo line more}

       { Sweep with beam number 10 (best ones) }
        OutTextXY(MX0,Y0 ,'To sweep use:');
        SetColor(White);
        OutTextXY(MX0,Y0, 'T');
        SetColor(c);
        if (web and 1=1) then p := decunits/( Sqr(iBeam)*WebSweepRate)
                         else p := decunits/( Sqr(iBeam)*SweepRate);

        if ( p <> Trunc(p) ) then p := Trunc(p)+1.0
                             else p := Trunc(p);
        Str(p:2:0,s);
        OutTextXY(MX0,Y0 +8*1,s+' x '+Beams[iBeam].name);

        {Sweep with own Beams Quapla}
        OutTextXY(MX0,Y0 +8*2,'Add/Sub Beams');
        SetColor(White);
        OutTextXY(MX0+0*8,Y0+8*2, 'A');
        OutTextXY(MX0+4*8,Y0+8*2, 'S');
        OutTextXY(MX0+9*8,Y0+8*2, 'e');
        SetColor(c);
        Str(jAmmo:2,s);
        OutTextXY(MX0,Y0 +8*3,s+' x '+Beams[jBeam].name);
        
       {Safe travel with warp =9 to center probability}
        r := MineRadius(decunits);
        OutTextXY(MX0,Y0 +8*6,NStr(r)+' LY travel prob');

        if (web and 1=1) then p := (100.0 - WebMineHitOdds)/100.0
                         else p := (100.0 - MineHitOdds)/100.0;
        safe1 := Exp(r * Ln(p));
        if (web and 1=1) then p := (100.0 - WebMineHitOdds)/100.0
                         else p := (100.0 - MineHitOddsWhenCloakedX10/10.0)/100.0;
        safe2 := Exp(r * Ln(p));
        Str(safe1*100.0:5:2,s);
        Str(safe2*100.0:5:2,s1);
        OutTextXY(MX0,Y0 +8*7,s+'% ('+s1+'%)');
        
        {Next turn decay - only when mines from current turn }
        if when=turn then
        begin
          if (jAmmo>0) then begin               {Sweep-Simulation Quapla}
            if (web and 1=1) then number := ( jBeam*jBeam*WebSweepRate*jAmmo)
                             else number := ( jBeam*jBeam*SweepRate*jAmmo);
            if (decunits<number)   then sweptunits:= 0
                            else sweptunits:=decunits-number;                {Swept out?}
            setcolor(Red);
            p:=DecayMineUnits(sweptunits, (web and 1=1))			{One more Decay}
          end
          else p:=DecayMineUnits(decunits, (web and 1=1));			{One more Decay}

          OutTextXY(MX0     ,Y0 +8*9,'Next turn     diff');

          OutTextXY(MX0     ,Y0 +8*10,'Radius: '+NStr0(MineRadius(Trunc(p))));
          Str(Round(r)-MineRadius(Trunc(p)):2,s);
          OutTextXY(MX0+8*16,Y0 +8*10,s);

          OutTextXY(MX0     ,Y0 +8*11,'Units : '+NStr0(Trunc(p)));
          Str(decunits-Trunc(p):4,s);
          OutTextXY(MX0+8*14,Y0 +8*11,s);
        end;
      end;
    end;
    ObjList;
  end;

procedure IonInfo;
  var   ii      : iptr;
        number  : word;
        i,j,k   : int;
          
  begin
    ClearInfo;
    if ltype<>LockI then Exit;
    number:=lock and LockLo;
    if (number=0) or (number>50) then Exit;
    ii:=TTurn^.data^.ion[number];
    if ii<>nil then
    with ii^ do
    begin
      SetColor(White);
      OutTextXY(MX0,72,'Ion storm '+NStr(number));
      OutTextXY(MX0,80,StormName^[number]);
      SetColor(cIInfo);
      OutTextXY(MX0,104,'Center:('+NStr0(x)+','+NStr0(y)+')');
      OutTextXY(MX0,112,'Radius: '+NStr0(radius));
      OutTextXY(MX0,128,'Heading: '+NStr0(heading));
      OutTextXY(MX0,136,'Warp   : '+NStr0(warp));
      OutTextXY(MX0,152,'Voltage: '+NStr0(voltage)+' meV');
      OutTextXY(MX0+3*8,168,'and '+IonGrow[grow]);
      SetColor(IIF(voltage<50,cmIWeak,IIF(voltage<150,cmIMod,cmIDang)));
      OutTextXY(MX0+3*8,160,IonLevel[Min(voltage div 50+1,5)]);
    end;
    if not DSdrawn then begin 
      DrawPath;
{      if (ADDON.NUION) then  SetIonStormColors; }
    end;
    ObjList;
  end;

{ 4.1.14 }
procedure NuWormInfo (number:int; w:wptr);
  var k,y0,d : long;
      exit_  : boolean;
  procedure L (c:byte; const t:string);
    begin
      SetColor(c); OutTextXY(MX0,y0,t); Inc(y0,8);
    end;
  begin
    k:=number div 2+1;
    exit_:=Odd(number);
    if (k<1) or (k>NuWormN) then Exit;
    y0:=72;
    L(White,'Wormhole '+NuWorm[k].name);
    if w^.when>=turn then L(LightGray,'(scanned now)')
                     else L(LightGray,'('+NStr(turn-w^.when)+Proper(turn-w^.when,' turn')+' ago)');
    Inc(y0,8);
    if exit_ then L(Yellow,'Exit only')
    else if NuWormTwoWay(k) then L(cWInfo,'Entry (two-way)')
    else if (NuWorm[k].tx=0) and (NuWorm[k].ty=0) then L(cWInfo,'Entry')
    else L(cWInfo,'Entry (one-way)');
    if exit_ then L(cWInfo,'From: ('+NStr0(NuWorm[k].x)+','+NStr0(NuWorm[k].y)+')')
    else if (NuWorm[k].tx=0) and (NuWorm[k].ty=0) then L(cWInfo,'To: not known')
    else L(cWInfo,'To: ('+NStr0(NuWorm[k].tx)+','+NStr0(NuWorm[k].ty)+')');
    if (NuWorm[k].tx<>0) or (NuWorm[k].ty<>0) then
    begin
      d:=Round(Sqrt(Sqr(1.0*NuWorm[k].tx-NuWorm[k].x)+Sqr(1.0*NuWorm[k].ty-NuWorm[k].y)));
      L(cWInfo,'Length: '+NStr0(d)+' LY');
    end;
    Inc(y0,8);
    L(cWInfo,'Stability: '+NStr0(NuWorm[k].stab));
    if NuWorm[k].stab>=96 then L(LightGray,'Highly stable')
    else if NuWorm[k].stab>=46 then L(LightGray,'Moderately stable')
    else L(LightRed,'Unstable');
    if NuWorm[k].stab<100 then L(IIF(NuWorm[k].stab<=45,LightRed,LightGray),'Damage risk: '+NStr0(100-NuWorm[k].stab)+'%');
    if not exit_ then
    begin
      Inc(y0,8);
      L(LightGray,'Mission 24 at the');
      L(LightGray,'entry; shields are');
      L(LightGray,'down afterwards');
    end;
  end;

procedure WormInfo;
  var   w,ww    : wptr;
        number  : word;
        wlength : long;
        x_,y_   : int;
        dx_,dy_ : long;
  begin
    ClearInfo;
    if ltype<>LockW then Exit;
    number:=lock and LockLo;
    if (number<0) or (number>199) then Exit;
    w:=TTurn^.data^.worm[number];
    if Addon.NU and NuHasWorm and (w<>nil) then      {4.1.14}
    begin
      NuWormInfo(number,w);
      ObjList;
      Exit;
    end;
    if w<>nil then
    with w^ do
    begin
      SetColor(White);
      OutTextXY(MX0,72,'Wormhole '+NStr0(number));
      SetColor(LightGray);
      if when=turn then OutTextXY(MX0,80,'(now)')
                   else OutTextXY(MX0,80,'('+NStr(turn-when)+Proper(turn-when,' turn')+' ago)');
      SetColor(cWInfo);
      OutTextXY(MX0,96, 'Center:('+NStr0(x)+','+NStr0(y)+')');
      OutTextXY(MX0,104,'Mass  : '+NStr0(mass));
      OutTextXY(MX0,112,'Radius: '+NStr0(Round( Exp(Ln(mass)*WormPower/100)/2 )));
      if (when=today) and (turn=today) and (WormBidir[number]>=0) then        {4.1.73: A3 - UTIL.DAT 14}
        OutTextXY(MX0,120,StrIf(WormBidir[number]=1,'Bidirectional','One-way'));
      if PHOST then
      begin
        SetColor(DarkGray);
        OutTextXY(MX0,214,'Ctrl-F1: details');
        SetColor(cWInfo);
      end;
      OutTextXY(640-byte(Stability[stable,0])*8,128,Stability[stable]);
      if AltWormholes then
      begin
        OutTextXY(640-byte(Stability2[stable,0])*8,136,Stability2[stable]);
        OutTextXY(MX0,152,'Detect rad.: '+NStr0(Round(Exp(Ln(mass)/3)*10)) );
        ww := nil;
        if (number mod 2=1) and (TTurn^.data^.worm[number-1] <>nil )
            then ww:=TTurn^.data^.worm[number-1];
        if (number mod 2=0) and (TTurn^.data^.worm[number+1] <>nil )
            then ww:=TTurn^.data^.worm[number+1];
        if (ww<>nil) then
        begin
          x_:=ww^.x;
          y_:=ww^.y;
          dx_ := Abs(x-x_);
          dy_ := Abs(y-y_);
          if (dx_>MapSize div 2) then dec(dx_,MapSize);
          if (dy_>MapSize div 2) then dec(dy_,MapSize);
          wlength := Round(Sqrt( dx_*dx_+dy_*dy_ ));
          OutTextXY(MX0,168,'Length: '+NStr0(wlength) );
          if Phost then
          begin
            OutTextXY(MX0,176,'Equivalent of');
            OutTextXY(MX0,184,NStr0(Round(wlength/WrmTravelDistDivisor))+
                              ' LY with warp '+NStr0(WrmTravelWarpSpeed));
          end;
        end;
        if Phost then
          if (WrmTravelCloaked) then OutTextXY(MX0,198,'Ship will cloak')
                                else OutTextXY(MX0,198,'Ship will decloak')
      end; {AltWormholes}
    end;
    ObjList;
  end;

{ 4.1.1: info panel of a stellar object }
procedure StellarInfo;
  var   n,y0,k,v,xx,yy : int;
  procedure L (c:byte; const t:string);
    begin
      SetColor(c);
      OutTextXY(MX0,y0,t);
      Inc(y0,8);
    end;
  begin
    ClearInfo;
    if ltype<>LockX then Exit;
    n:=lock and LockLo;
    if (n<1) or (n>NuStN) then Exit;
    y0:=72;
    with NuSt[n] do
    begin
      L(White,name);
      case kind of
        stStar :
          begin
            if NuNeutronStar(n) then L(LightGray,'Neutron star cluster') else L(LightGray,'Star cluster');
            Inc(y0,8);
            L(cUInfo,'Center:('+NStr0(x)+','+NStr0(y)+')');
            L(cUInfo,'Core   : '+NStr0(r1)+' LY');
            L(cUInfo,'Halo   : '+NStr0(r2)+' LY');
            L(cUInfo,'Temp   : '+NStr0(b));
            L(cUInfo,'Mass   : '+NStr0(a));
            Inc(y0,8);
            if not NuNeutronStar(n) then
            begin
              if a>0 then k:=Trunc(b/100*(1-r1/Sqrt(a)))+1 else k:=0;
              L(Yellow,'Radiation at core:');
              L(Yellow,' up to '+NStr0(k));
              L(LightGray,'kills crew+clans');
              L(LightGray,'(cloaked: half)');
              Inc(y0,8);
            end;
            L(LightRed,'Core: ship is lost');
            L(LightGray,'No mines <10 LY');
          end;
        stNebula :
          begin
            L(LightGray,'Nebula');
            Inc(y0,8);
            L(cUInfo,'Center:('+NStr0(x)+','+NStr0(y)+')');
            L(cUInfo,'Radius   : '+NStr0(r1)+' LY');
            L(cUInfo,'Intensity: '+NStr0(a));
            L(cUInfo,'Gas      : '+NStr0(b));
            Inc(y0,8);
            k:=NuNebulaIntensity(x,y);
            v:=NuNebulaVisibility(k);
            L(Yellow,'In the centre:');
            L(Yellow,' density '+NStr0(k));
            L(Yellow,' seen within '+NStr0(v)+' LY');
            Inc(y0,8);
            L(LightGray,'Cloak fails');
            L(LightGray,' (not adv. cloak)');
            L(LightGray,'Mines decay 3x');
            L(LightGray,'No ramscoop');
          end;
        stBlackHole :
          begin
            L(LightGray,'Black hole');
            Inc(y0,8);
            L(cUInfo,'Center:('+NStr0(x)+','+NStr0(y)+')');
            L(cUInfo,'Core   : '+NStr0(r1)+' LY');
            L(cUInfo,'9 bands: '+NStr0(a)+' LY each');
            L(cUInfo,'Outer  : '+NStr0(r2)+' LY');
            Inc(y0,8);
            L(LightRed,'Core: ship is lost');
            L(Yellow,'Max warp at turn');
            L(Yellow,'end (LY to centre)');
            Inc(y0,8);
            for k:=1 to 9 do            {4.1.10}
              L(LightGray,'Warp '+NStr0(k)+' to '+NStr0(r1+k*a)+' LY');
            L(LightGray,'faster = lost');
          end;
        stDebris :                      {4.1.10}
          begin
            L(cUInfo,'Radius: '+NStr0(r1)+' LY');      {4.1.13: short form}
            if (a>=1) and (a<=NUM_PLANETS) then L(cUInfo,'around planet '+NStr0(a));
            Inc(y0,8);
            L(LightRed,'Hulls >=200 kt and');
            L(LightRed,'big freighters die');
            L(LightGray,'No mine fields');
            L(LightGray,'No warp wells');
            L(LightGray,'No growth');
          end;
      end;
      { 4.1.6: the extent of a clicked nebula circle is part of the map layer
        (DrawStellar); MouseLtPress redraws the map when it changes }
    end;
  end;

procedure UFOInfo;
  var   u       : uptr;
        number  : word;
  begin
    ClearInfo;
    if ltype<>LockU then Exit;
    number:=lock and LockLo;
    if (number<1) or (number>100) then Exit;
    u:=TTurn^.data^.ufo[number];
    if u<>nil then
    with u^ do
    begin
      SetColor(White);
      OutTextXY(MX0,72,u^.name);
      SetColor(LightGray);
      if when=turn then OutTextXY(MX0,80,'(now)')
                   else OutTextXY(MX0,80,'('+NStr(turn-when)+Proper(turn-when,' turn')+' ago)');
      SetColor(cUInfo);
      OutTextXY(MX0,96, 'Center:('+NStr0(x)+','+NStr0(y)+')');
      OutTextXY(MX0,104,'Radius: '+NStr0(radius));
      OutTextXY(MX0,112,'Visible for:');
      OutTextXY(MX0,120,'ships at '+NStr0(rangeS)+' LY');
      OutTextXY(MX0,128,'planets at '+NStr0(rangeP)+' LY');
      if warp=0 then OutTextXY(MX0,144,'Not moving')
      else begin
        OutTextXY(MX0,144,'Heading: '+NStr0(heading));
        OutTextXY(MX0,152,'Warp   : '+NStr(warp));
      end;
      if RLen(info[1])+RLen(info[2])>0 then
      begin
        OutTextXY(MX0,168,'Information:');
        SetLineStyle(SolidLn,0,NormWidth);
        Line(MX0,168+8+1,MX0+12*8-3,168+8+1);
        OutTextXY(MX0,180,info[1]);
        OutTextXY(MX0,188,info[2]);
      end;
    end;
    ObjList;
  end;

procedure MarkInfo;
  var   number  : word;
        a       : MapMark;
  begin
    ClearInfo;
    if ltype<>LockA then Exit;
    number:=lock and LockLo;
    if number=0 then Exit;
    a:=TTurn^.data^.mark^[number];
    DrawMark(MX0+4,80+4+MarkOffsetY(a.mtype),a.color,a.mtype);
    SetColor(White);
    OutTextXY(MX0+18,80,'marker');
    if a.bind>0 then
    begin
      OutTextXY(640-3*8,80,'F3');
      SetColor(LightGray);
      OutTextXY(640-4*8,80,'<  >');
    end;
    SetColor(LightGray);
    if a.mtype=mrkRCircle then OutTextXY(MX0,104,'Radius: '+NStr0(a.radius)) else
    if a.mtype in [mrkLine,mrkDLine] then begin end
    else begin
      OutTextXY(MX0,104,'Text:');
      SetColor(a.color);
      OutTextXY(MX0,116,GetMarkText(number));
      SetColor(LightGray);
      if a.text<>0 then
      begin
        OutTextXY(MX0,136,'Alignment:');
        DrawMark(MX0+5*8-1,156+4+MarkOffsetY(a.mtype),a.color,a.mtype);
        SetColor(a.color);
        SetTextJustify(a.xalg,a.yalg);
        OutTextXY(MX0+5*8-1+(1-a.xalg)*4,156+4+(a.yalg-1)*4,'text');
        SetTextJustify(LeftText,TopText);
        SetColor(LightGray);
      end;
    end;
    if a.bind<0 then OutTextXY(MX0,184,'Bound to ship '+NStr(-a.bind));
    if RWMode and (turn=today) and (distlock=0) then
    begin
      SetColor(White);
      if a.mtype=mrkRCircle then OutTextXY(MX0,104,'R') else
      if a.mtype in [mrkLine,mrkDLine] then begin end
      else begin
        OutTextXY(MX0,104,'T');
        if a.text<>0 then OutTextXY(MX0,136,'A');
      end;
    end;
    ObjList;
  end;

procedure ObjInfo (k:int);
  var   h       : sptr;
        m       : mptr;
        ii      : iptr;
        w       : wptr;
        u       : uptr;
        a       : MapMark;
  begin
    if DSdrawn then DrawPath;
    if SRdrawn then DrawShipRange;
    if DWdrawn then DrawWarpCircles;
    lship:=nil;
    lbase:=nil;
    if k<=0 then k:=ObjN
    else if k>ObjN then k:=1;
    ObjL0:=(k-1) div 10;
    if k<=ShipN then
    begin
      lock:=GoToShipXYSorted(h,lx,ly,k) or LockS;
      ltype:=LockS;
      ShipInfo;
    end else
    if k<=MineN then
    begin
      lock:=GoToMinesXY(m,lx,ly,k-ShipN) or LockM;
      ltype:=LockM;
      MineInfo;
    end else
    if k<=IonN then
    begin
      lock:=GoToIonXY(ii,lx,ly,k-MineN) or LockI;
      ltype:=LockI;
      IonInfo;
    end else
    if k<=WormN then
    begin
      lock:=GoToWormXY(w,lx,ly,k-IonN) or LockW;
      ltype:=LockW;
      WormInfo;
    end else
    if k<=UfoN then
    begin
      lock:=GoToUfoXY(u,lx,ly,k-WormN) or LockW;
      ltype:=LockU;
      UFOInfo;
    end
    else
    if k<=MarkN then
    begin
      lock:=GoToMarkXY(a,lx,ly,k-UfoN) or LockA;
      ltype:=LockA;
      MarkInfo;
    end;
  end;

procedure MouseMove;
  var   sx,sy   : int;
  begin
    if lock<>0 then
    begin
      Abs2Scr(lx,ly,sx,sy);
      if (mEv0=EvMouseMove) and StickyMouse and (Abs(MouseX-sx)<=StickyMouseRange) and (Abs(MouseY-sy)<=StickyMouseRange) then   {4.1.71}
        begin MoveMouseTo(sx,sy); Exit end;
      if DSdrawn then DrawPath;
      if SRdrawn then DrawShipRange;
      if DWdrawn then DrawWarpCircles;
            DrawPlanetYnfos;
      ClearInfo;
      lock:=0;
      ltype:=0;
      lship:=nil;
      lplan:=nil;
      lbase:=nil;
      ObjN:=0; ShipN:=0; ObjL0:=0;
      MineN:=0;IonN:=0;WormN:=0;UfoN:=0;MarkN:=0;
    end;
    glx:=0; gly:=0;
    WriteCoord;
    SecHover;                           {4.1.66: layer B - the slice in the panel}
    if dline then DrawDistLine;
    if distlock<>0 then LockDistTarget(mmx,mmy);
  end;

procedure GetObjectCoord (obj:int; var lx,ly:int);
  var   nn,otype        : int;
        h               : sptr;
  begin
    otype:=obj and LockHi;
    nn:=obj and LockLo;
    if obj<0 then begin lx:=dlx; ly:=dly end else
    with TTurn^.data^ do
    if (otype=LockA) and (nn>0) and (nn<=nmark) and (mark^[nn].mtype<>mrkNone) then
    with mark^[nn] do
    begin
      lx:=x; ly:=y;
    end else
    if (otype=LockM) and (mines[nn]<>nil) then
    with mines[nn]^ do
    begin
      lx:=x; ly:=y;
    end else
    if (otype=LockI) and (ion[nn]<>nil) then
    with ion[nn]^ do
    begin
      lx:=x; ly:=y;
    end else
    if (otype=LockW) and (worm[nn]<>nil) then
    with worm[nn]^ do
    begin
      lx:=x; ly:=y;
    end else
    if (otype=LockU) and (ufo[nn]<>nil) then
    with ufo[nn]^ do
    begin
      lx:=x; ly:=y;
    end else
    if (otype=LockX) and (nn>=1) and (nn<=NuStN) then   {4.1.1}
    begin
      lx:=NuSt[nn].x; ly:=NuSt[nn].y;
    end else
       { additional check for invalid planet-numbers has fixed two broken vpa.db }
    if (otype=LockP) and (nn<=NUM_PLANETS) then
    begin
      lx:=xyplan[nn,1];
      ly:=xyplan[nn,2];
    end else
    if (otype=LockS) and (ship[nn]<>nil) then
    begin
      h:=ship[nn];
      if h<>nil then begin lx:=h^.x; ly:=h^.y end;    end
    else lx:=-1;
  end;

procedure MouseLtPress;
  var   mx,my   : int;
  begin
    if DSdrawn then DrawPath;
    if SRdrawn then DrawShipRange;
    if DWdrawn then DrawWarpCircles;
    DrawPlanetYnfos;
    Scr2Abs(MouseX,MouseY,lx,ly);
    if force=0 then lock:=NearestObject(lx,ly)
    else begin
      lock:=force;
      force:=0;
      GetObjectCoord(lock,mx,my);
      if mx=-1 then lock:=0
               else begin lx:=mx; ly:=my end;
    end;
    ltype:=lock and LockHi;
    if lock>0 then
    begin
      ShipSortTableLock := true;
      InitObjList;
      case ltype of
        LockA   :       MarkInfo;
        LockM   :       MineInfo;
        LockI   :       IonInfo;
        LockW   :       WormInfo;
        LockU   :       UFOInfo;
        LockX   :       StellarInfo; {4.1.1}
        LockP   :       if lbase<>nil then BaseInfo else PlanetInfo;
        LockS   :       ShipInfo;
        else    begin lock:=0; ltype:=0 end;
      end;
    ShipSortTableLock := false;
    end;
    if ltype<>LockS then lship:=nil;
    if ltype<>LockP then lplan:=nil;
    if Addon.NU and NuShowK then        {4.1.6}
    begin
      mx:=0;
      if (ltype=LockX) and (lock and LockLo>=1) and (lock and LockLo<=NuStN) then
        if NuSt[lock and LockLo].kind=stNebula then mx:=lock and LockLo;
      if mx<>NuNebOn then DrawMap(Yes);
    end;
    CenterMap(lx,ly,No);
    if dline then DrawDistLine;
    if distlock<>0 then LockDistTarget(lx,ly);
    if not DWdrawn then DrawWarpCircles;
          DrawPlanetYnfos;
    Abs2Scr(lx,ly,mx,my);
    MoveMouseTo(mx,my); WriteCoord;
    if mEvent<>EvLtPress then mEvent:=0;
    if showF and (turn=today) then ShowForecast; 
  end;

const ScrollStep   : int  = 20;         {4.0a14: step of the automatic scrolling}
      LastScrollMs : long = 0;
      scrDt        : long = 0;

procedure MouseRtPress;
{  var  h       : sptr;}
  var   shift   : boolean;
        sx1,sy1,sx2,sy2,sr,ss   : int;
        x00,y00 : int;
        enterDM : boolean;
  begin
    shift:=(KbdFlags and KbdShft)<>0;
    if ((lock or distlock=0) and (not shift)) or (mEvent<>0) then
    begin
      if (MouseX>119) and (MouseX<360) and
         (MouseY>119) and (MouseY<360) then Exit;
      if not MapWrap then
      begin
        Scr2Abs(0,0,sx1,sy2);
        Scr2Abs(479,479,sx2,sy1);
        sr:=(sx2-sx1) div 2;
      end;
      ss:=IIF(mEvent<>0,ScrollStep,50); {4.0a14: was 20}
      x00:=x0; y00:=y0;
      if (MouseX<120) and (MapWrap or (sx1>MapX0-sr)) then dec(x0,ss);
      if (MouseX>359) and (MapWrap or (sx2<MapY0+sr)) then inc(x0,ss);
      if (MouseY<120) and (MapWrap or (sy2<MapY0+sr)) then dec(y0,ss);
      if (MouseY>359) and (MapWrap or (sy1>MapX0-sr)) then inc(y0,ss);
      if MapWrap then
      begin
        if x0>MapSSize then dec(x0,MapSSize);
        if x0<-MapSSize then inc(x0,MapSSize*2);
        if y0>MapSSize then dec(y0,MapSSize);
        if y0<-MapSSize then inc(y0,MapSSize*2);
      end;
      if (x0=x00) and (y0=y00) then mEvent:=0
      else begin
        MouseX:=Min(Max(MouseX,1),478);
        MouseY:=Min(Max(MouseY,1),478);
        DrawMap(Yes);
        MouseMove;
      end;
    end
    else begin
      enterDM:=No;
      if shift then
      begin
        if dline then DrawDistLine;
        if distlock<>0 then DrawDistLock;
        distlock:=-1;
        Scr2Abs(MouseX,MouseY,dlx,dly);
      end
      else begin
        if dline then DrawDistLine;
        if (lock=0) or (distlock=lock) then
        begin
          DrawDistLock;
          force:=distlock;
          ForceKey:=13;
          distlock:=0;
        end
        else begin
          if distlock<>0 then DrawDistLock;
          distlock:=lock;
          dlx:=lx; dly:=ly;
          DrawDistLock;
          enterDM:=Yes;
        end;
      end;
      if distlock=0 then Clear(483,dll-1,639,479)
      else begin
        SetLineStyle(SolidLn,0,ThickWidth);
        SetColor(DarkGray);
        dll:=468;
        if (distlock>0) and (distlock and LockHi=LockS) then
        begin
          dlship:=TTurn^.data^.ship[distlock and LockLo]^;
          if (CloakFuelBurn=0) or (dlship.mission in [7,8]) or
             ((not IsShipFunc(dlship,hfCloak)) and
              (not IsShipFunc(dlship,hfAdvCloak))) then dlc:=2
          else if ShipIsCloaking(dlship.owner, dlship.mission) then dlc:=1
          else dlc:=0;
          dlf:=0;
          dlt:=0;
          with dlship do
          begin
            if hull=-1 then hull:=17;   {assume LSDF}
{            if (El=-1) and (warp>0) then El:=warp;}
            if (El=-1) then begin if (warp>0) then El:=warp else El:=9; end;
            { autoadjust speed if OptimizeFuel option is set }
            if ((warp=0) or (OptimizeFuel)) then warp:=GetOptimalWarp(addr(dlship));
            if (fuel=-1) and (hull<>-1) and (mass<>-1) then fuel:=mass-Hulls[hull].mass;
            if (mission=-1) and (warp>0) and (enemy>=0) then
            begin
              ss:=warp*warp;
              if (hull<>-1) and (IsShipFunc(dlship,hfGravitonic)) then ss:=ss*2;
              wx:=Round(Sin(enemy*Pi/180.0)*ss);
              wy:=Round(Cos(enemy*Pi/180.0)*ss);
              mission:=0;
            end;
            if (mass<>-1) and (hull<>-1) and (El<>-1) and (fuel<>-1) then dll:=360;
          end;
          {if dlship.owner=player then dll:=360;}
{         h:=TTurn^.data^.ship[distlock and LockLo];
          dlw:=h^.warp;
          if (CloakFuelBurn=0) or (h^.mission in [7,8]) or
             ((not IsShipFunc(h^,hfCloak)) and
              (not IsShipFunc(h^,hfAdvCloak))) then dlc:=2
          else if ((h^.mission in [10,ExtMissionsStartAt+10]) or
                   ((Race[h^.owner]=3) and (h^.mission in [9,ExtMissionsStartAt+9]))) then dlc:=1
          else dlc:=0;
          if h^.owner=player then dll:=360;}
        end;
        Clear(483,350,639,479);
        Line(482,dll,639,dll);
      end;
      if enterDM and (ltype=LockS) then
        {with TTurn^.data^.ship[lock and LockLo]^ do}
        with dlship do
        if mission<>-1 then
        begin
          sx2:=x+wx; sy2:=y+wy;
          MouseMove;    {changes dlship.wx and wy, sets glx=gly=0}
          glx:=sx2; gly:=sy2;
          if MapWrap then WrapXY(glx,gly);
          CenterMap(glx,gly,No);
          Abs2Scr(glx,gly,sx1,sy1);
          MoveMouseTo(sx1,sy1);
          WriteCoord;
          forceDL:=Yes; LockDistTarget(glx,gly);
        end;
    end;
  end;

const   mtype0  : MarkType = mrkFlag;
        mcolor0 : byte = LightRed;

procedure SetMark;
  var   t       : MarkType;
        c       : byte;
        dx,dy   : int;
        ch      : word;
        a       : MapMark;
        s       : string[4];
        bind    : word;
  const MDX     = (640-MX0) div 15;
  procedure DrawS (c:byte);
    var x,y     : int;
    begin
      x:=MX0+MDX*(mcolor0-Blue);
      y:=88-12+ord(mtype0)*12;
      SetColor(c);
      SetLineStyle(SolidLn,0,NormWidth);
      Rectangle(x,y,x+MDX-1,y+11);
    end;
  begin
    if turn<>today then Exit;
    {MouseOff;} {suspendmouse;}
    MouseDisabled:=True;
    bind:=IIF(ltype=LockS,lock and LockLo,0);
    if DSdrawn then DrawPath;
    if SRdrawn then DrawShipRange;
    if DSdrawn then DrawWarpCircles;
          DrawPlanetYnfos;
    lock:=0;
    ltype:=0;
    lship:=nil;
    lplan:=nil;
    lbase:=nil;
{    ClearInfo;}
    Clear(MX0-13,72,639,479);
    SetColor(White);
    OutTextXY(MX0,72,'Choose marker type:');
    if bind<>0 then
    begin
      OutTextXY(MX0,120+ord(LastMark)*12+32,'The marker will be');
      OutTextXY(MX0,120+ord(LastMark)*12+32+8,'bound to ship '+NStr(bind));
    end;
    for t:=MarkType(ord(mrkNone)+1) to LastMark do
    begin
      dx:=MarkOffsetX(t);
      dy:=MarkOffsetY(t);
      {if t=mrkFlag) then begin dx:=-1; dy:=3 end
                   else begin dx:=0; dy:=0 end;}
      for c:=Blue to White do
        DrawMark(MX0+MDX div 2+MDX*(c-Blue)+dx,88-12+6+ord(t)*12+dy,c,t);
    end;
    repeat
      DrawS(White);
      ch:=ReadKey;
      DrawS(Black);
      case ch of
        $4B00   : begin dec(mcolor0); if mcolor0<Blue then mcolor0:=White end;
        $4D00   : begin inc(mcolor0); if mcolor0>White then mcolor0:=Blue end;
        $4800   : begin dec(mtype0); if mtype0=mrkNone then mtype0:=LastMark end;
        $5000   : begin inc(mtype0); if mtype0>LastMark then mtype0:=MarkType(ord(mrkNone)+1) end;
      end;
    until (ch=13) or (ch=27);
    {resumemouse;} {MouseOff;}
    if ch=13 then
    begin
      if MapWrap then WrapXY(mmx,mmy);
      a.x:=mmx;
      a.y:=mmy;
      a.mtype:=mtype0;
      a.color:=mcolor0;
      a.bind:=-bind;
      a.text:=0;
      if mtype0=mrkRCircle then
      begin
        SetColor(White);
        OutTextXY(MX0,88+ord(LastMark)*12+16,'Radius (LY):');
        SetColor(LightGray);
        OutTextXY(MX0+13*8,88+ord(LastMark)*12+16,NStr0(radius0));
        s:=GetStr(MX0+13*8,88+ord(LastMark)*12+16,4);
        if GetStrKey<>13 then a.mtype:=mrkNone
        else begin
          a.radius:=Value(s);
          if (a.radius<0) and (radius0=0) then a.mtype:=mrkNone else
          if a.radius=0 then a.radius:=radius0 else radius0:=a.radius;
        end;
      end else
      if mtype0 in [mrkLine,mrkDLine] then
      begin
        SetColor(White);
        OutTextXY(MX0,88+ord(LastMark)*12+16,'Move cursor to the');
        OutTextXY(MX0,88+ord(LastMark)*12+24,'end point and use');
        OutTextXY(MX0,88+ord(LastMark)*12+32,'Ctrl-click or');
        OutTextXY(MX0,88+ord(LastMark)*12+40,'Ctrl-Enter');
        if not MouseGetTarget(mcolor0,IIF(mtype0=mrkLine,SolidLn,DashedLn),Yes) then a.mtype:=mrkNone
        else begin
          dx:=mmx; dy:=mmy;
          if MapWrap then WrapWayPoint(a.x,a.y,dx,dy);
          a.dx:=dx-a.x;
          a.dy:=dy-a.y;
        end;
      end;
      if a.mtype<>mrkNone then
      begin
        lock:=CreateMark(a) or LockA;
        ltype:=LockA;
        if lock and LockLo=0 then
        begin
          ClearInfo;
          SetColor(LightRed);
          OutTextXY(MX0,72,'No more markers');
          OutTextXY(MX0,80,'  available!');
        end
        else begin
          DataChg:=Yes;
          DrawMap(No);
        end;
      end;
    end;
    Clear(MX0-13,72,639,479);
    if lock and LockLo=0 then begin lock:=0; ltype:=0 end;
{    if lock=0 then begin ClearInfo; ObjList end }
    if lock=0 then begin ObjList end
    else begin
      lx:=mmx; ly:=mmy;
      InitObjList;
      MarkInfo;
    end;
    if distlock<>0 then
    begin
      SetColor(DarkGray);
      SetLineStyle(SolidLn,0,ThickWidth);
      Line(482,dll,639,dll);
      ForceDL:=Yes;
      LockDistTarget(mmx,mmy)
    end;
    MouseDisabled:=False;
    {MouseOn;}
  end;

procedure ClearMark;
  var   i,xx,yy : int;
        s       : string[1];
  begin
    if (turn<>today) or (ltype<>LockA) then Exit;
    i:=lock and LockLo;
    with TTurn^.data^.mark^[i] do
    begin
      if bind>0 then Exit;
      {MouseOff;}
      EraseMark(i);
      DataChg:=Yes;
      MouseMove;
    end;
    DrawMap(Yes);
    InitObjList; ObjList;
    {MouseOn;}
  end;

procedure AssignMarkText;
  var   s0      : string;
        s       : str20;
        number  : word;
  begin
    if (turn<>today) or (ltype<>LockA) then Exit;
    number:=lock and LockLo;
    with TTurn^.data^ do
    begin
      if mark^[number].mtype in [mrkRCircle..mrkDLine] then Exit;
      {MouseOff;}
      MouseDisabled:=True;
      s0:=GetMarkText(number);
      {Clear(MX0,116,639,116+7);}
      s:=GetStr(MX0,116,20);
      {MouseOff;}
      if (GetStrKey<>27) and (s<>s0) then
      begin
        if mark^[number].text=0 then
        begin
          mark^[number].xalg:=MarkXAlg;
          mark^[number].yalg:=MarkYAlg;
        end;
        SetMarkText(number,s);
        DrawMap(Yes);
        MarkInfo;
        DataChg:=Yes;
      end
      else begin
        Clear(MX0,116,639,116+7);
        SetColor(mark^[number].color);
        OutTextXY(MX0,116,s0);
      end;
      MouseDisabled:=False;
      {MouseOn;}
    end;
  end;

procedure MarkAlignment;
  var   number  : word;
        a       : MapMark;
        xa,ya   : byte;
        ch      : word;
  procedure DrawA (c:byte);
    begin
      SetColor(c);
      SetTextJustify(xa,ya);
      OutTextXY(MX0+5*8-1+(1-xa)*4,156+4+(ya-1)*4,'text');
      SetTextJustify(LeftText,TopText);
    end;
  begin
    if (turn<>today) or (ltype<>LockA) then Exit;
    number:=lock and LockLo;
    a:=TTurn^.data^.mark^[number];
    if a.mtype in [mrkRCircle..mrkDLine] then Exit;
    if a.text=0 then Exit;
    {MouseOff;}
    MouseDisabled:=True;
    SetColor(Yellow);
    OutTextXY(640-2*8,156-8,#24);
    OutTextXY(640-3*8,156,#27' '#26);
    OutTextXY(640-2*8,156+8,#25);
    xa:=a.xalg; ya:=a.yalg;
    repeat
      DrawA(a.color);
      ch:=ReadKey;
      DrawA(Black);
      case ch of
        $4B00   : begin inc(xa); if (xa=1) and (ya=1) then inc(xa); if xa>2 then xa:=0 end;
        $4D00   : begin dec(xa); if (xa=1) and (ya=1) then dec(xa); if xa>2 then xa:=2 end;
        $4800   : begin dec(ya); if (xa=1) and (ya=1) then dec(ya); if ya>2 then ya:=2 end;
        $5000   : begin inc(ya); if (xa=1) and (ya=1) then inc(ya); if ya>2 then ya:=0 end;
      end;
    until (ch=13) or (ch=27);
    {MouseOff;}
    if ch=27 then begin xa:=a.xalg; ya:=a.yalg end;
    Clear(640-3*8,156-8,639,156+8+7);
    DrawA(a.color);
    if (xa<>a.xalg) or (ya<>a.yalg) then
    with TTurn^.data^.mark^[number] do
    begin
      xalg:=xa;
      yalg:=ya;
      MarkXAlg:=xalg;
      MarkYAlg:=yalg;
      DataChg:=Yes;
      DrawMap(Yes);
    end;
    MouseDisabled:=False;
    {MouseOn;}
  end;

{ 4.1.16/4.1.18: K at an own planet - the Randmax line.  Enter keeps what is
  typed, an empty line gives the planet back to Randgen64. }
procedure RmxEdit;
  var pid : int;
      o,s : string;
      f   : boolean;
  begin
    if (ltype<>LockP) or (lplan=nil) then Exit;
    if lplan^.owner<>player then Exit;
    pid:=lock and LockLo;
    if not RmxGet(pid,o,f) then
    begin
      o:=''; f:=No;
      if not RmxGet(0,s,f) then ;      { is there a randmax.ini at all? }
    end;
    MouseDisabled:=True;
    Clear(0,452,479,479);
    SetColor(LightGray);
    OutTextXY(0,456,'Enter = keep   empty + Enter = automatic   Esc = cancel');
    SetColor(Yellow);
    OutTextXY(0,468,'Randmax '+NStr0(pid)+':');
    s:=GetStrMore(13*8,468,40,Copy(o,1,40));
    if GetStrKey=13 then
    begin
      while (Length(s)>0) and (s[1]=' ') do Delete(s,1,1);
      if s='' then RmxPut(pid,o,No) else RmxPut(pid,s,Yes);
    end;
    MouseDisabled:=False;
    DrawMap(Yes);
    PlanetInfo;
    ObjList;
  end;

procedure SetMarkRadius;
  var   number  : word;
        a       : MapMark;
        s       : string[4];
  begin
    if (turn<>today) or (ltype<>LockA) then Exit;
    number:=lock and LockLo;
    a:=TTurn^.data^.mark^[number];
    if a.mtype<>mrkRCircle then Exit;
    {MouseOff;}
    MouseDisabled:=True;
    {Clear(MX0+8*8,104,639,104+7);}
    s:=GetStr(MX0+8*8,104,4);
    {MouseOff;}
    if GetStrKey=13 then
    begin
      a.radius:=Value(s);
      if (a.radius>0) or (radius0>0) then
      begin
        if a.radius>0 then radius0:=a.radius else a.radius:=radius0;
        TTurn^.data^.mark^[number].radius:=a.radius;
        DataChg:=Yes;
        DrawMap(Yes);
      end;
    end;
    MarkInfo;
    MouseDisabled:=False;
    {MouseOn;}
  end;

{procedure NextPoint;
  var   h       : sptr;
        d,dd    : int;
        mx,my   : int;
  begin
    if ((dlx=mmx) and (dly=mmy)) or (dlw=0) then Exit;
    mx:=mmx; my:=mmy;
    if MapWrap then WrapWayPoint(dlx,dly,mx,my);
    if (dlx=mx) and (dly=my) then Exit;
    h:=TTurn^.data^.ship[Abs(distlock) and LockLo];
    if (h=nil) or (h^.warp=-1) then Exit;
    dd:=Trunc(Sqrt(Distance2(dlx,dly,mx,my)));
    d:=dlw*dlw;
    if IsShipFunc(h^,hfGravitonic) then d:=d*2;
    DrawDistLine;
    DrawDistLock;
    if dd<=d then
      begin dlx:=mx; dly:=my end
    else begin
      dlx:=dlx+Round((mx-dlx)/dd*d);
      dly:=dly+Round((my-dly)/dd*d);
    end;
    if MapWrap then WrapXY(dlx,dly);
    if distlock>0 then begin dlf:=0; dlt:=0 end;
    inc(dlf,dlf0); inc(dlt);
    distlock:=-Abs(distlock);
    if Gravity and (dlw>1) then
    begin
      Location(dlx,dly);
      if LocationPlanet<>0 then
        begin
          dlx:=LocationX;
          dly:=LocationY;
          force:=LocationPlanet or LockP;
          ForceKey:=13;
          Exit;
        end;
    end;
    LockDistTarget(mmx,mmy);
  end;}

procedure NextPoint;
  var   mx,my   : int;
        f0      : int;
  begin
    if ((dlx=mmx) and (dly=mmy)) or (dlship.warp<1) then Exit;
    mx:=mmx; my:=mmy;
    if MapWrap then WrapWayPoint(dlx,dly,mx,my);
    if (dlx=mx) and (dly=my) then Exit;
    DrawDistLine;
    DrawDistLock;
    dlship.wx:=mx-dlx;
    dlship.wy:=my-dly;
    f0:=dlship.fuel;
    CalcMove(dlship,StdTowPtr(dlship),Yes);
    if MapWrap then WrapXY(dlship.x,dlship.y);
    dlx:=dlship.x;
    dly:=dlship.y;
    inc(dlf,f0-dlship.fuel);
    inc(dlt);
    distlock:=-Abs(distlock);
    LocationPlanet:=PSearchXY(dlx,dly);
    if LocationPlanet<>0 then   { CalcMove calls Location() }
    begin
      force:=LocationPlanet or LockP;
      ForceKey:=13;
      Exit;
    end;
    LockDistTarget(mmx,mmy);
  end;

procedure AlignWayPoint;
  var   h       : sptr;
        number  : word;
        px,py   : int;
        dx,dy   : int;
        dl      : long;
        nomore  : boolean;
  function Check : boolean;
    var x,y     : int;
        d       : long;
    begin
      Check:=No;
      x:=glx+dx;
      y:=gly+dy;
      d:=Distance2(dlx,dly,x,y);
      if d>=dl then Exit;
      if RoundWells and (Distance2(px,py,x,y)<=GravityRange*GravityRange) or
         (not RoundWells) and (Abs(px-x)<=GravityRange) and (Abs(py-y)<=GravityRange) then
      begin
        Check:=Yes;
        inc(glx,dx);
        inc(gly,dy);
      end;
    end;
  begin
    if (turn<>today) or (distlock=0) or (not Gravity) or (ltype<>LockP) then Exit;
    if NuPlanetoid(lock and LockLo) then Exit; {4.1.4}
    with TTurn^.data^ do
    begin
      px:=xyplan[lock and LockLo,1];
      py:=xyplan[lock and LockLo,2];
    end;
    MouseMove;
    glx:=lx; gly:=ly;
    if MapWrap then
    begin
      WrapWayPoint(dlx,dly,px,py);
      WrapWayPoint(dlx,dly,glx,gly);
    end;
    repeat
      nomore:=Yes;
      dl:=Distance2(dlx,dly,glx,gly);
      for dx:=-2 to 2 do
      begin
        for dy:=-2 to 2 do
          if Check then begin nomore:=No; Break end;
        if not nomore then Break;
      end;
    until nomore;
    if MapWrap then WrapXY(glx,gly);
    Abs2Scr(glx,gly,px,py);
    MoveMouseTo(px,py);
    WriteCoord;
    LockDistTarget(glx,gly);
  end;

procedure SetWayPoint;
  var   h       : sptr;
        dl      : single;
        mx,my   : int;
        l       : long;
        number  : word;
        cloaked : boolean;
  begin
    if (turn<>today) or (distlock<0) or (distlock and LockHi<>LockS) then Exit;
    number:=distlock and LockLo;
    h:=TTurn^.data^.ship[number];
    if (h=nil) or (h^.owner<>player) or (h^.when<>turn) then Exit;
    if Gravity and AutoUseGravity and (h^.warp<>1) and
      ((not HyperDrive) or (not IsShipFunc(h^,hfHyperDrive)) or (h^.fcode<>'HYP')
                                                             or ((h^.fcode<>'AHP') and Addon.Unity)) then
    begin
      Location(h^.x,h^.y);
      if LocationPlanet<>lock and LockLo then AlignWayPoint;
    end;
    if lock or glx or gly=0 then begin MouseMove; mx:=mmx; my:=mmy end
    else if lock<>0 then begin mx:=lx; my:=ly; MouseMove end
    else begin mx:=glx; my:=gly; MouseMove end;
    with h^ do
    begin
      if MapWrap then WrapWayPoint(x,y,mx,my);
      dl:=Sqrt(Distance2(x,y,mx,my));
      if dl>3000 then
      begin
        l:=mx-x; mx:=x+Trunc(l*3000/dl);
        l:=my-y; my:=y+Trunc(l*3000/dl);
      end;
      cloaked:=ShipIsCloaking(player, mission);
      if (x+wx<>mx) or (y+wy<>my) or (warp<>dlship.warp) or ( (dlc=1) xor cloaked ) then
      begin
        wx:=mx-x;
        wy:=my-y;
        warp:=dlship.warp;
        { autoadjust speed if OptimizeFuel option is set }
        if ((warp=0) or (OptimizeFuel)) then warp:=GetOptimalWarp(addr(dlship));
        if (dlc=1) and (not cloaked) then mission:=IIF(NuR(player)=3,9,10) else
        if (dlc=0) and cloaked then mission:=5;
        ChangeData(Sh,number);
      end;
      MouseRtPress;
      if showT then DrawMap(Yes);
      force:=number or LockS;
      ForceKey:=13;
    end;
  end;

{procedure FindFirst;
  var   i,k,sx,sy       : int;
        p               : pptr;
        l               : long;
  begin
    k:=0; l:=0;
    for i:=1 to 500 do
    begin
      p:=TTurn^.data^.planet[i];
      if (p<>nil) and (p^.when=turn) and
         (p^.owner=player) and (p^.colonists>l) then
        begin k:=i; l:=p^.colonists end;
    end;
    l:=0;
    for i:=1 to 500 do
    begin
      p:=TTurn^.data^.planet[i];
      if (p<>nil) and (p^.when=turn) and (p^.owner=player) and
         (TTurn^.data^.eplan[i].activity and EP_Base<>0) and (p^.colonists>l) then
        begin k:=i; l:=p^.colonists end;
    end;
    if k=0 then Exit;
    Abs2Scr(Planets[k].x,Planets[k].y,sx,sy);
    MoveMouseTo(sx,sy);
  end;}

{$IFDEF DEBUG}
procedure TurnsInMemory;
  var   y,i     : int;
        t       : tptr;
        m       : long;
  begin
    MouseMove;
    WriteFreeMem;
    ClearInfo;
    SetColor(White);
    OutTextXY(MX0,72,'Turns in memory:');
    y:=88;
    t:=TRoot;
    while t<>nil do
    begin
      if t^.data<>nil then
      begin
        m:=SizeOf(TurnData);
        with t^.data^ do
        begin
          for i:=1 to NUM_SHIPS do
          begin
            if (i<=NUM_PLANETS) and (planet[i]<>nil) then inc(m,SizeOf(PRec));
            if (i<=NUM_PLANETS) and (base[i]<>nil) then inc(m,SizeOf(BRec));
            if ship[i]<>nil then inc(m,SizeOf(SRec));
            if (i<=500) and (mines[i]<>nil) then inc(m,SizeOf(MRec));
            if (i<=50) and (ion[i]<>nil) then inc(m,SizeOf(IRec));
          end;
          inc(m,nmark*SizeOf(MapMark));
          inc(m,mtsize);
        end;
        OutTextXY(MX0,y,'turn '+NStr(t^.turn)+' = '+NStr(m));
        inc(y,8);
      end;
      t:=t^.next;
    end;
    OutTextXY(MX0,y+8,'MaxAvail = '+NStr0(MaxAvail));
  end;
{$ENDIF}

procedure ChangeMineBeams;
begin
  iBeam:=iBeam+1;
  if iBeam > 10 then iBeam:=1;
  MineInfo;
end;

procedure ChangeSweepBeams;
begin
  if (ltype=LockM) then begin
    jBeam:=jBeam+1;
    if jBeam > 10 then jBeam:=1;
    MineInfo;
  end else if (ltype=LockS) and (TTurn^.data^.ship[lock and LockLo]^.owner<>player) then begin
    if (TTurn^.data^.ship[lock and LockLo]^.Wl<0) then 
      if (TTurn^.data^.ship[lock and LockLo]^.intr_ship=-11) then
        TTurn^.data^.ship[lock and LockLo]^.intr_ship:=-1 
        else dec(TTurn^.data^.ship[lock and LockLo]^.intr_ship)
      else
      if (TTurn^.data^.ship[lock and LockLo]^.intr_ship=-1) then
        TTurn^.data^.ship[lock and LockLo]^.intr_ship:=0 
        else dec(TTurn^.data^.ship[lock and LockLo]^.intr_ship);
      ShipInfo;
  end;
end;

procedure ChangeAmmoBeams(diff:int);
begin
  jAmmo:=jAmmo+diff;
  if jAmmo > 99 then jAmmo:=0
  else if jAmmo<0 then jAmmo:=99;
  MineInfo;
end;



procedure ResetMouseAndVideo;
  begin
    MouseMove;
    if not useSVGA then
        begin end; {PORT: BIOS video mode reset removed}
    ResetMouse;
    DrawRightScreen;
    DrawMap(Yes);
  end;

procedure DisplayShipFunctions(s:sptr);
{$IFDEF VPACC}
  var qr : THullFuncQueryResult;
  begin
    EnumExistingShipFunctions(qr, s, true);
    if qr.count<>0 then begin
      MouseOff;
      DisplayHullfuncs(qr,false,RealShipOwner(s^.ship_id),ShipExperience(s^.ship_id));
      FreeShipFuncQueryResult(qr);
      MouseOn;
      DrawRightScreen;
      ShipInfo;
      DrawMap(Yes);
    end;
  end;
{$ELSE}
  begin end;
{$ENDIF}

procedure Main;
begin
  mt0:=Timer;
  LastActivityTime:=mt0;
  LastClockTime:=mt0;
  if ShipSortTablePtr=nil then begin
    New(ShipSortTablePtr);
    FillChar(ShipSortTablePtr^, Sizeof(ShipSortTablePtr^), 0);
  end;
  repeat
    if showG and (ratioN>=GWRatio) and (ForceKey=0) and (TTurn<>nil) then           {4.1.60: HYP wells}
      if WellHypShip<>WellHypDrawn then DrawMap(Yes);
    WheelZoom:=Yes;                     {4.1.54: the wheel may zoom while the map waits}
    if (ForceKey<>0) or KeyPressed then
    begin
      if ForceKey<>0 then begin ch:=ForceKey; ForceKey:=0 end
                     else ch:=ReadKey;
      WheelZoom:=No;
      if MousePresent and (lock<>0) and (distlock=0) then
        case ch of
          $4800 : ch:=$8D00;    { Up -> ^Up }
          $5000 : ch:=$9100;    { Dn -> ^Dn }
          $4B00 : ch:=$7300;    { Lt -> ^Lt }
          $4D00 : ch:=$7400;    { Rt -> ^Rt }
        end;
        
      case ch of
{esc}   27      : MouseMove;
{left}  $4B00   : if MouseX>0   then begin MoveMouseTo(MouseX-Max(1,ratio2 div ratio1),MouseY); MouseMove end;
{right} $4D00   : if MouseX<479 then begin MoveMouseTo(MouseX+Max(1,ratio2 div ratio1),MouseY); MouseMove end;
{up}    $4800   : if MouseY>0   then begin MoveMouseTo(MouseX,MouseY-Max(1,ratio2 div ratio1)); MouseMove end;
{down}  $5000   : if MouseY<479 then begin MoveMouseTo(MouseX,MouseY+Max(1,ratio2 div ratio1)); MouseMove end;
{~lt}   $9B00   : if MouseX>9   then begin MoveMouseTo(MouseX-10,MouseY); MouseMove end;
{~rt}   $9D00   : if MouseX<470 then begin MoveMouseTo(MouseX+10,MouseY); MouseMove end;
{~up}   $9800   : if MouseY>9   then begin MoveMouseTo(MouseX,MouseY-10); MouseMove end;
{~dn}   $A000   : if MouseY<470 then begin MoveMouseTo(MouseX,MouseY+10); MouseMove end;
{^up}   $8D00   : if ObjN>0 then ObjInfo(Obj0-1);
{^dn}   $9100   : if ObjN>0 then ObjInfo(Obj0+1);
{^lt}   $7300   : if (ltype=LockS) and showS then NextShip(-1)
                  else if ltype=LockP then
                    if lbase=nil then NextPlanet(-1) else NextBase(-1)
                  else if (ltype=LockM) and showM then NextMines(-1)
                  else if (ltype=LockI) and showI then NextIon(-1)
                  else if (ltype=LockW) and showU then NextWorm(-1)
                  else if (ltype=LockU) and showU then NextUFO(-1);
{q}     ord('q'): DrawRange;            {4.1.82: was Shift-R (Shift-Q = functions of the ship)}
{_r}    ord('R'): begin showR3:=not showR3; WriteShows; MouseMove; DrawMap(Yes) end;   {4.1.82: layer of the planet manager}
{^rt}   $7400   : if (ltype=LockS) and showS then NextShip(1)
                  else if ltype=LockP then
                    if lbase=nil then NextPlanet(1) else NextBase(1)
                  else if (ltype=LockM) and showM then NextMines(1)
                  else if (ltype=LockI) and showI then NextIon(1)
                  else if (ltype=LockW) and showU then NextWorm(1)
                  else if (ltype=LockU) and showU then NextUFO(1);
{<}     60      : ;
{,}     44      : if (turn=today) then
                    begin
                      if (ltype=LockS) and showS and (lship^.owner=player) then NextActiveShip(-1)
                      else if (ltype=LockP)  then
                        if (lbase=nil) then NextActivePlanet(-1)
                                       else NextActiveBase(-1);
                    end;
{>}     62      : ;
{.}     46      : if (turn=today) then
                    begin
                      if (ltype=LockS) and showS and (lship^.owner=player) then NextActiveShip(1)
                      else if (ltype=LockP)  then
                        if (lbase=nil) then NextActivePlanet(1)
                                       else NextActiveBase(1);
                    end;
{?}     63      : ;
{/}     47      : if (turn=today) then
                    begin
                      if (ltype=LockS) and showS and (lship^.owner=player) then SwitchActive(LockS)
                      else if (lplan<>nil) then
                        if (ltype=LockP) and (lplan^.owner=player) and (lplan^.when=turn) then
                          if (lbase=nil) then SwitchActive(LockP)
                                         else SwitchActive(LockB);
                    end;
{enter} 13      : MouseLtPress;
{^ent}  10      : if Addon.NU and NuShowB and SecCtrlJ then begin SecChooseHW; MouseMove; ch:=0 end   {4.1.73: A6 - Ctrl-J (also 10): the slice homeworld, was Ctrl-L}
                  else if RWMode then SetWayPoint;
{auml}    132   : if RWMode then SetWayPoint;
{space} ord(' '),
{ouml}    148   : MouseRtPress;
{tab}   9       : Zoom(1);
{wheel} $FB00   : if ratioN<NRatios then Zoom(1);     {4.1.54: wheel forward = closer, stops at the closest}
        $FC00   : if ratioN>1 then Zoom(255);         {4.1.54: wheel back = farther, stops at the whole map}
{_tab}  $0F00   : Zoom(255);
{^tab}  $9400   : Zoom(0);
{~1..0} $7800,$7900,$7A00,$7B00,$7C00,$7D00,$7E00,$7F00,$8000,$8100     :
                  SetScreenPos(Hi(ch)-$77);
{-}     ord('-'): if SimActive then SimKey(-1) else TimeShift(-1);        {4.1.48: the simulation}
{+}     ord('+'): if SimActive then SimKey(1)   {4.1.61: else asks first; 4.1.74: always asks, also after an earlier simulation}
                  else if (turn=today) and (TTurn^.next=nil) then SimHint
                  else TimeShift(1);
{=}     ord('='): if SimActive then SimKey(0)
                  else if turn<>today then begin SetTurn(today); TimeShift(0) end;
{^-}    $8E00   : begin
                    if SimActive then SimKey(0);
                    if turn<>TRoot^.turn then begin SetTurn(TRoot^.turn); TimeShift(0) end;
                  end;
{^+}    $9000   : if SimActive then SimKey(0)
                  else if turn<>today then begin SetTurn(today); TimeShift(0) end;
{~s}    $1F00   : Exit;                                                       {4.1.61: the compare page again}

{0..9}  ord('0')..ord('9'):
                  if (turn=today) and (Abs(distlock) and LockHi=LockS) then
                    begin {dlw}dlship.warp:=ch-ord('0'); forceDL:=Yes; LockDistTarget(mmx,mmy) end
                  else ObjInfo(ObjL0*10+IIF(ch=ord('0'),ord('9')+1,ch)-ord('0'));
{pgup}  $4900   : if ObjL0>0 then
                  begin
                    dec(ObjL0);
                    ObjInfo(Max(Obj0-10,1));
                  end;
{pgdn}  $5100   : if (ObjN>0) and (ObjL0<(ObjN-1) div 10) then
                  begin
                    inc(ObjL0);
                    ObjInfo(Min(Obj0+10,ObjN));
                  end;
{ins}   $5200   : if showA then SetMark;
{del}   $5300   : if ltype=LockA then ClearMark;
{home}  $4700   : if (lbase<>nil) and (BL0>BL1) then begin dec(BL0,BL2-BL1+8); BaseStorage end
                  else
                  if (ltype=LockS) and (lship^.hull=-1) and
                     eAllH and AllH and (ScanH>1) then
                    begin dec(ScanH); HullTypes end;
{end}   $4F00   : if (lbase<>nil) and bOver then begin inc(BL0,BL2-BL1+8); BaseStorage end
                  else
                  if (ltype=LockS) and (lship^.hull=-1) and
                     eAllH and AllH and hOver then
                    begin inc(ScanH); HullTypes end;
{_a}    ord('A'): begin showA:=not showA; WriteShows; MouseMove; DrawMap(not showA) end;
{~b}    $3000   : begin PretendBuild; DrawMap(Yes); end;     {4.1.33: Alt-B, Shift toggles the layers}
{~a}    $1E00   : if showA then begin
                    CurMarkMask := (CurMarkMask+1) mod (LastMarkMask+1);
                    DrawMap(Yes);
                  end;
{_e}    ord('E'): begin showE:=not showE; WriteShows; MouseMove; DrawMap(No) end;
{_i}    ord('I'): begin showI:=not showI; WriteShows; MouseMove; DrawMap(No) end;
{_k}    ord('K'): if Addon.NU then     {4.1.1; 4.1.2: erase the layer itself, drop a stellar lock}
                  begin
                    NuShowK:=not NuShowK;
                    if not NuShowK then
                    begin
                      SetViewPort(0,0,479,479,ClipOn);     {4.1.5: only inside the map}
                      DrawStellar(Yes);
                      SetViewPort(0,0,639,479,ClipOn);
                      if ltype=LockX then begin lock:=0; ltype:=0; ClearInfo end;
                    end;
                    WriteShows; MouseMove; DrawMap(Yes);
                  end;
{_b}    ord('B'): if Addon.NU then     {4.1.40: homeworld sectors}
                  begin
                    NuShowB:=not NuShowB;
                    if not NuShowB then begin DrawSectors(Yes); Clear(0,0,479,479) end;   {4.1.41: all of it}
                    WriteShows; MouseMove; DrawMap(Yes);
                  end;
{_m}    ord('M'): begin showM:=not showM; WriteShows; MouseMove; DrawMap(No) end;
{_p}    ord('P'): begin showP:=not showP; WriteShows; MouseMove;
                        if ratioN>=PNRatio then DrawMap(not showP) end;
{_n}    ord('N'): begin showN:=not showN; WriteShows; DrawMap(yes); MouseMove; end;
{_s}    ord('S'): begin showS:=not showS; WriteShows; MouseMove; DrawMap(No) end;
{_t}    ord('T'): begin showT:=not showT; WriteShows; MouseMove; DrawMap(No) end;
{_u}    ord('U'): begin showU:=not showU; WriteShows; MouseMove; DrawMap(No) end;
{_v}    ord('V'): if Addon.Teleport then begin showV:=not showV; WriteShows; MouseMove; DrawMap(Yes) end;
{_g}    ord('G'): begin showG:=not showG; WriteShows; MouseMove;
                        if ratioN>=GWRatio then  DrawMap(not showG) end;
{_w}    ord('W'): begin
                     if DWdrawn then DrawWarpCircles;
                     DrawWarpCirclesSelect;
                     WriteShows; DrawWarpCircles;
                  end;
{_y}    ord('Y'): begin PlanetYnfoSelect; WriteShows; DrawMap(Yes);  end;
{_h}    ord('H'): begin ShowFinalHappy:= not ShowFinalHappy;
                        if (ltype=LockP) and (lplan<>nil) then PlanetInfo;
                  end;
{_z}    ord('Z'): begin
                    inc(ShipSortTableType);
                    if (ShipSortTableType > ShipSortTableMaxType) then ShipSortTableType:=0;

                    if (ltype=LockP) or (ltype=LockS) then
                    begin
                       InitObjList;
                       ObjList;
                    end;
                  end;
{a}     ord('a'): if RWMode and (ltype=LockP) and (lplan<>nil) and (lbase=nil) then BuildStructures(_Factory)
                  else if (ltype=LockS) and (lship^.hull=-1) and
                          (lship^.mass<>-1) and eAllH then
                         begin AllH:=not AllH; HullTypes end
                  else if (ltype=LockM) then ChangeAmmoBeams(1)
                  else if (ltype=LockA) and RWMode and (turn=today) and
                          (distlock=0) then MarkAlignment;
{b}     ord('b'): if (ltype=LockS) and (splan[lock and LockLo]<>0) then
                  begin
                    force:=splan[lock and LockLo];
                    lbase:=TTurn^.data^.base[force];
                    force:=force or LockP;
                    MouseLtPress;
                  end
                  else if ltype=LockP then begin
                    if RWMode and (TTurn^.data^.eplan[lock and LockLo].activity and EP_Base=0) then BuildBase
                    else if RWMode and (lplan<>nil) and (lplan^.build=1) then CancelBase   {4.1.80: nil = no data}
                    else if lbase=nil then BaseInfo else Exit; end
                  else if ((PlanN>0) and (lock<>0)) then begin
                    ltype:=LockP;
                    lock:=PlanN or LockP;
                    BaseInfo;
                  end;
{c}     ord('c'): if ForeignLoad then else begin             {4.1.84}
                    if RWMode and (turn=today) then begin
                      if (ltype=LockS) and (distlock=0) then
                      begin
                         TransferCargo(Pl);
                         InitObjList;
                         ObjList;
                      end
                      else if (Abs(distlock) and LockHi=LockS) and (dlc<>2) then
                        begin dlc:=dlc xor 1; forceDL:=Yes; LockDistTarget(mmx,mmy) end
                      else if (ltype=LockP) and (lbase<>nil) and
                              (CheckClone(lock and LockLo)>=0) and BuildClone then Exit;
                    end;
                    if RWMode and (ltype=LockP) and (lplan<>nil) and (lplan^.owner<>0) then  {4.1.76: lplan nil (no data) crashed}
                        if (lplan^.owner=player) then SimOwnGroundAttack
                                                 else SimGroundAttack(1); 
                  end;

{$IFDEF vpacc}
{_c}    ord('C'): if RWMode and PHOST and EnableRemote and (ltype=LockS) and (turn=today) then begin
                    NRemoteControl(0, lock and LockLo);
                    ChangeData(Sh, lock and LockLo);
                    MouseDisabled := true;
                    ShipInfo;
                    MouseDisabled := false;
                  end else begin
                    showC:=not showC; WriteShows; MouseMove; DrawMap(Yes);
                  end;
{_f}    ord('F'): if RWMode and PHOST and EnableRemote and (ltype=LockS) and (turn=today) then begin
                    NRemoteControl(0, lock and LockLo);
                    ChangeData(Sh, lock and LockLo);
                    MouseDisabled := true;
                    ShipInfo;
                    MouseDisabled := false;
                  end else begin
                    showF:=not showF; WriteShows; MouseMove; DrawMap(Yes);
                  end;                  
{v}     ord('v'): if RWMode and PHOST and EnableGive and (turn=today) then begin
                    if (ltype=LockS) and (lship<>nil) and (lship^.owner=player) and (lship^.when=today)
                     then begin
                       NGive(0, lock and LockLo, phc_GiveShip, RealShipOwner(lock and LockLo));
                       ChangeData(Sh, lock and LockLo);
                       MouseDisabled := true;
                       ShipInfo;
                       MouseDisabled := false;
                     end
                    else if (ltype=LockP) and (lplan<>nil) and (lplan^.owner=player) and (lplan^.when=today)
                     then begin
                       NGive(0, lock and LockLo, phc_GivePlanet, lplan^.owner);
                       ChangeData(Pl, lock and LockLo);
                       MouseDisabled := true;
                       PlanetInfo;
                       MouseDisabled := false;
                     end;
                  end;
{$ENDIF}
{d}     ord('d'): if RWMode and (ltype=LockP) and (lplan<>nil) then begin
                    if lbase=nil then BuildStructures(_Defense) else IncreaseBaseDefense;
                    if (lplan^.owner<>player) and (lplan^.owner<>0) then
                      SimGroundAttack(2);
                    end;
                  
{_d}    ord('D'): if (ltype=LockP) and (lplan<>nil) and (lbase=nil) then
                    begin ShowCombatStrength:=not ShowCombatStrength; force:=lock; ForceKey:=13 end;
{e}     ord('e'): if RWMode and (distlock=0) and (ltype=LockS) then
                  begin
                     SetEnemy;
                     InitObjList;
                     ObjList;
                  end
                  else if (ltype=LockM) then ChangeSweepBeams;
{f}     ord('f'): if RWMode and (ltype=LockP) and (lplan<>nil) then
                    if lbase=nil then SetFCode(Pl,No) else FixOrRecycle(1)
                  else if (ltype=LockS) then
                    if (lship^.hull<>-1) and (lship^.owner<>player) and
                       (not IsData[lship^.owner]) then ForgetShip
                    else if RWMode and (distlock=0) and
                            (lship^.owner=player) then
                         begin
                           SetFCode(Sh,No);
                           InitObjList;
                           ObjList;
                           ChangeData(Sh,lock and LockLo);
                         end;
{^f}    6       : if RWMode and ((ltype=LockP) or (ltype=LockS)) then
                    if (ltype=LockP) and (lplan<>nil) and (lbase=nil) then SetFCode(Pl,No)
                    else if (distlock=0) and (lship<>nil) and (lship^.owner=player) then SetFCode(Sh,No);
{g}     ord('g'): {if RWMode and (ltype=LockP) and (lplan^.owner<>player) and (lplan^.owner<>0)
                       and (lplan^.colonists>0) and (distlock=0) then SimGA
                  else no use anymore...}
                  AlignWayPoint;
{h}     ord('h'): if (ltype=LockS) and (lship^.hull=-1) and (lship^.mass<>-1) then InputHull;
{^h}    8       : if Addon.NU and NuShowB and SecCtrlH and (SecUnderPtr(No)>=0) then begin SecCircle; MouseMove; ch:=0 end   {4.1.73: A6 - layer B: the slice circle}
                  else if KbdFlags and KbdCtrl<>0 then DrawHYPCircles;
{i}     ord('i'): if RWMode and (turn=today) and (distlock=0) and (ltype=LockS) and (PlanN<>0) and
                     (lship<>nil) and
                     ((lship^.damage>0) or ((lship^.hull<>-1) and (lship^.crew<>Hulls[lship^.hull].crew))) then   {4.1.80: hull not known}
                        FixOrRecycleShip(PlanN,1,lock and LockLo)
{$IFNDEF VPAMM}       {No Orbiter Addon for VPAMM}
                        else if (Addon.Orbiter) then Orbiter {Add-On: Shows movement of Planets, Quapla}
{$ENDIF}
                        ;   {remaining semicolon from above}
{l}     ord('l'): if RWMode and (distlock=0) and (ltype=LockS) then LoadForBuild;
{m}     ord('m'): if RWMode and (ltype=LockP) and (lplan<>nil) and (lbase=nil) then BuildStructures(_Mine)
                  else if RWMode and (distlock=0) and (ltype=LockS) then
                  begin
                    SetMission;
                    InitObjList;
                    ObjList;
                  end;
{n}     ord('n'): if ForeignLoad then else                    {4.1.84}
                  if Abs(distlock) and LockHi=LockS then NextPoint
                  else if RWMode and (distlock=0) and (ltype=LockS) then SetName
                  else if RWMode and (ltype=LockP) and (lplan<>nil) and (lplan^.build=1) then      PretendBase;   {4.1.80: nil}                   
{o}     ord('o'): if RWMode and (ltype=LockP) and (lbase<>nil) then SetBaseOrder
                  else if RWMode and ((ltype=LockS) or (ltype=LockP)) then OKShip(1);
{O}     ord('O'),
{uuml}  129     : if RWMode and ((ltype=LockS) or (ltype=LockP)) then OKShip(2);
{^o,^u: 4.1.30 - VPA64.INI and VPA64ADDON.INI are edited from the VPA64 Suite}
{^v}    22       : ShowTeleport; 
{^k}    11      : if Addon.NU and NuShowB then begin SecLabel; MouseMove; DrawMap(Yes) end;   {4.1.42}
{^l: 4.1.73: A6 - planet connections (extfeat) also on layer B; the slice homeworld is Ctrl-J}
{^w: 4.1.30 - the Common Mistakes INI is edited from the VPA64 Suite}

{p}     ord('p'): if (lock>0) and (PlanN<>0) then
                  if (ltype<>LockP) or (lbase<>NIL) then begin
                    lbase:=nil; force:=PlanN or LockP; MouseLtPress
                  end else if Addon.Teleport and (turn=today) and 
                  (lock and LockLo>0) and (lock and LockLo<=NUM_PLANETS) and (TTurn^.data^.planet[PlanN]<>nil) {4.1.80: was <500; nil} { and 
                  (TTurn^.data^.base[lock and LockLo]<>NIL)} then 
                  if (TTurn^.data^.base[PlanN]<>NIL) or
                     ((TTurn^.data^.planet[PlanN]^.build=1) and (TTurn^.data^.base[PlanN]=NIL)) then begin
                  GetTeleport(PlanN); DrawMap(yes); end;
{~p}    $1900   : if RWMode then ChangePassword;
{~c}    $2E00   : MyCalc;         {Quapla Rechner}
{^p}    16      : PBPInfo;
{_q}    Ord('Q'): if (ltype=LockS) and (lship<>nil) then DisplayShipFunctions(lship);
{r}     ord('r'): if RWMode and (ltype=LockP) and (lplan<>nil) then
                    if lbase=nil then SetFCode(Pl,Yes) else FixOrRecycle(2)
                  else if RWMode and (ltype=LockS) and
                          (lship<>nil) and (distlock=0) then begin SetFCode(Sh,Yes); InitObjList; ObjList; end
                  else if (ltype=LockA) and RWMode and (turn=today) and
                          (distlock=0) then SetMarkRadius
                  else if (ltype=LockM) then AdjustMinefieldRadius;
{^q}    17      : if RWMode and ((ltype=LockP) or (ltype<=LockS)) then
                    if (ltype=LockP) and (lplan<>nil) and (lbase=nil) then SetFCode(Pl,Yes)
                    else if (distlock=0) and (lship<>nil) and (lship^.owner=player) then
                       begin SetFCode(Sh,Yes); InitObjList; ObjList; end;
{~q}    $1000   : if RWMode and (ltype=LockP) and (lplan<>nil) and (lbase=nil) then RandAllPCodes;   {4.1.82: was Alt-R}
{~r}    $1300   : Exit;                 {4.1.82: planet manager}
{s}     ord('s'): if RWMode and (ltype=LockP) and (lplan<>nil) and (lbase=nil) then SellSupp
                  else if (ltype=LockM) then ChangeAmmoBeams(-1)
                  else if RWMode and (ltype=LockS) then ChangeSweepBeams;
{^s}    19      : ResetMouseAndVideo;
{t}     ord('t'): if (ltype=LockP) and (lplan<>nil) then
                  begin
                    if lbase<>nil then begin if RWMode then UpgradeBaseTech end
                    else
                      if RWMode and (turn=today) and (lplan^.owner=player)
                        then SetTaxes(Yes,lplan^.Ntax)
                        else CalcTaxes;
                  end
                  else if (ltype=LockA) and RWMode and (turn=today) and
                          (distlock=0) then AssignMarkText
                  else if RWMode and (turn=today) and (distlock=0) and
                          (ltype=LockS) and
                          (ShipN>1) then TransferCargo(Sh)
                  else if (ltype=LockM) then ChangeMineBeams;
{^t}    20      : if (ltype=LockP) and (lplan<>nil) and (lbase=nil) then CalcTaxes;
{$IFDEF DEBUG}
{~t}    $1400   : TurnsInMemory;
{$ENDIF}
{u}     ord('u'): if RWMode and (distlock=0) and (ltype=LockS) then UnloadShip(lock and LockLo)
				  else if (ltype=LockM) then AdjustMinefieldUnits;
{k}     ord('k'): if RWMode and (ltype=LockP) and (lplan<>nil) and (lbase=nil) then
                    if not MgrOn then RmxEdit             {4.1.82: K = by hand, when the planet manager is in use}
                    else if (lplan^.owner=player) and (turn=today) then begin MgrToggleKeep(lock and LockLo); PlanetInfo; if showR3 then DrawMap(Yes) end;   {4.1.18, was Alt+F in 4.1.16}
{~u}    $1600   : if RWMode and (ltype=LockP) and (lplan<>nil) and (lbase=nil) then UnloadAllShips;
{w}     ord('w'): if RWMode and (distlock=0) and (ltype=LockS) then
                  begin
                    SetWarp;
                    InitObjList;
                    ObjList;
                  end;
{x}     ord('x'): if (ltype=LockP) and (lplan<>nil) and (lbase=nil) then
                    if RWMode and (turn=today) and (lplan^.owner=player)
                      then SetTaxes(No,lplan^.Ctax);
{_x}    ord('X'): begin showX:=not showX; WriteShows; MouseMove; DrawMap(Yes) end;
{~x}    $2D00   : Exit;
{y}     ord('y'): if RWMode then
                    if (distlock=0) and (ltype=LockS) then BuyShipTF
                    else if (ltype=LockP) and (lbase<>nil) then BuyBaseTF;
  {z}     ord('z'): CenterMap(mmx,mmy,Yes);
{^z}    26      : ResetShipsInWarp;
{f1}    $3B00   : Exit;
{_f1}   $5400   : ShowPlanetNextTurn;
{^f1}   $5E00   : Exit;         {4.1.73: A3 - details of a wormhole / ship experience (vpa.pas)}
{~f1}   $6800   : ShowRules;
{_f2}   $5500   : ShowShipsNextTurn;
{f2}    $3C00   : Exit;
{f3}    $3D00   : Exit;
{_f3}   $5600   : if RWMode and (lock<>0) then Exit;
{f4}    $3E00   : Exit;
{~f4}   $6B00   : Exit;
{f5}    $3F00   : Exit;
{f6 is reserved for planet sim}
{f6}    $4000   : begin PlanSimDo; DrawMap(Yes); end;
{f7}    $4100   : FindPlanet;
{_f7}   $5A00   : FindShip;
{$IFDEF TASKS}
{f8}    $4200   : if (ltype=LockP) or (ltype=LockS) then exit; {Tasks}
{$ELSE}
{f8}    $4200   : FindShip; {Since nobody finishes Task, i will reput it after 10 Years ;)}
{$ENDIF}
{f9}    $4300   : DrawUserCircle;
{_f9}   $5C00   : DrawMineCircle;
{~f9}   $7000   : DrawMineCircleRadius;
{f10}   $4400   : Exit;
{~d}    $2000   : Exit;                    {4.1.21: diplomacy; 4.1.73: PHost / THost too}
{_f10}  $5D00   : ShowMineSim(0);
{       $8500 F11 is the window switch (unit Keyboard) 4.1.75: go to turn = Alt-F2 only }
{~f2}   $6900   : GoTurn;                    {4.1.72: F11 can be the window switch}
{_f11}  $8700   : MyMax;

      end;
      {Write(ord(ch),' ',ch,' ',hi(ch),' ',lo(ch),' / ');         { for adding new functions - print keycode of unknown key }
      ExtFeatKeyHook(ch);
      LastActivityTime:=Timer;
    end;
    while mEvent<>0 do
    begin
      ch:=0;
      mEv0:=mEvent; mEvent:=0;
      if AutoScroll and (not MouseProgPos) and {4.0a8}
        ((MouseX<8) or ((MouseX>471) and (MouseRawX<=541)) or (MouseY<14) or (MouseY>465)) and (MouseRawX<=541) then {4.0a7: top/bottom were 8 and 2 pixels; 4.1.5: not over the info panel}
        begin
                mEv0:=EvRtPress;
                mEvent:=EvRtPress
        end;
      if (mEv0<>EvMouseMove) and (mEvent=0) then MouseOff;
      case mEv0 of
        EvMouseMove     : if (Timer<mt0) or (Timer>=mt0+5) then MouseMove;
        EvLtPress       : begin
                            if RWMode and
                               ( (KbdFlags and KbdCtrl<>0) or
                                 ((Timer>=mt1) and (Timer<=mt1+5)) )
                            then begin SetWayPoint; mEvent:=0 end
                            else MouseLtPress;
                            mt0:=Timer;
                            mt1:=mt0;
                          end;
        EvRtPress       : if mEvent<>0 then
                          begin         {4.0a14: automatic scrolling in small steps}
                            scrDt:=MsTimer-LastScrollMs;
                            if (scrDt>=20) or (scrDt<0) then
                            begin
                              if (scrDt>110) or (scrDt<0) then scrDt:=110;
                              ScrollStep:=Max(1,(20*scrDt+55) div 110);
                              MouseRtPress;
                              LastScrollMs:=MsTimer;
                              mt0:=Timer;
                            end
                            else PreciseDelay(1);
                          end
                          else if (Timer<mt0) or (Timer>=mt0+2) then
                            begin MouseRtPress; mt0:=Timer end;
        EvCtPress       : begin
                            if KbdFlags and KbdShft<>0 then Zoom(255) else
                            if KbdFlags and KbdCtrl<>0 then Zoom(0) else Zoom(1);
                            mt0:=Timer
                          end;
      end;
      if (mEv0<>EvMouseMove) and (mEvent=0) then MouseOn;
      mEv0:=0;
      LastActivityTime:=Timer;
    end;
    if (ScreenSaverTime>0) and (Timer>LastActivityTime+ScreenSaverTime) then
      begin ch:=13; Exit end;
    if showC and (Timer>LastClockTime+30*25) then begin
      ShowClock;
      LastClockTime:=Timer;
    end;
  until False;
end;

End.
