{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{
*******************************************************************
* Building.PAS - Main Part Base Building
*
* $Id: building.pas,v 1.50 2016/07/16 07:55:40 sfplanets Exp $
*
*******************************************************************
}

{$I switches.inc}
Unit    Building;

Interface

uses TPCompat,    AuxF, VPAData;

type
  stptr = ^shipTable;
  shipTable= array [1..NUM_SHIPS] of sptr;
  
  GoodShipsPtr = ^GoodShipsTable;
  GoodShipsTable = array [1..NUM_SHIPS] of Boolean; {Ship that will be processed}
   
  TowedByPtr = ^TowedByTable;
  TowedByTable = array [1..NUM_SHIPS] of int;
  
  mine2ptr  = ^MineTable;
  MineTable = array [1..NUM_MINES] of mptr;
  
const MyMineSim       : array [1..2] of int = (-2,0);   {pre initialize with nonsense}
  
procedure BaseBuild;
procedure PretendBuild;
procedure PretendHost;
procedure PretendBase;
procedure PretendHostAnywhere(showF_ :boolean; ShpNum:int);
PROCEDURE ShowShips(turn__ :int; ly_ :int; showF_ : boolean; TempShipsPtr: stptr);
PROCEDURE ShowForecast;
PROCEDURE ShowPlanetNextTurn;
procedure ShowShipsNextTurn;
PROCEDURE GetPillage(ShipNum : int);
function MineSim (ship:int; TempShipsPtr: stptr) : int;
function ShowMinesim (ship:int) : int;
procedure RunHost(number :word; TempShipsPtr: stptr);   {4.1.48: for the simulation}
function  ShipDataKnown (h:sptr) : boolean;            {4.1.82: all data of the ship known}
function  TowAssumed (h,e:sptr) : boolean;             {4.1.82: ship h tows e: e might resist, but its data are not known}
var   SimInt : array [1..NUM_SHIPS] of int;       {4.1.79: simulation: target of an own interceptor, 0 = none}
      SimAim : array [1..NUM_SHIPS] of boolean;   {        it flies to the place of its (own) target}
      SimRun : boolean;          {4.1.50: RunHost works for the simulation (Simul.HostStep)}
{ 4.1.81: how the tow orders went in the last RunHost }
const trNone=0; trHold=1; trAssume=2; trFree=3;       { holds; holds, data unknown; held until the tower had no fuel }
      trWarp=4; trStrong=5; trEngine=6; trFuel=7; trLost=8; trSelf=9; trHere=10; trHull=11; trHyp=12;
      trCloak=13; trLoop=14;
var   TowRes  : array [1..NUM_SHIPS] of byte;         { of the tower: tr... }
      TowTgt  : array [1..NUM_SHIPS] of int;          { of the tower: the ship it was to tow }
      TowStop : array [1..NUM_SHIPS] of byte;         { of the tower: 1 stopped by a debris disk, 2 by a star cluster }
      SimWx,SimWy : array [1..NUM_SHIPS] of int;      { simulation: the waypoint ordered for an interceptor (SimInt>0) }

Implementation

uses    NuGame, {4.0.29}
        ptcgraph,Screen,StrF,TCombat,Keyboard,Mouse,ExtFeat,vpa4,vpa2,HullHelp
{$IFDEF VPACC},
        Hullfunc
{$ENDIF};

type    bldType = (bldH,bldE,bldW,bldT);
        
const   bldN    : array [bldType] of byte = (1,9,1,1);
        ShowAviableRes : Boolean   = Yes;
        ShowUpgradeCosts : Boolean = Yes;

var     ForceRace : byte;     {4.1.30: Alt-B - this race, not the one of lbase^.owner}
        ViewOff   : int;      {4.1.33: the hull list shows the hulls ViewOff+1..ViewOff+20}
        RHSave    : array [1..NUM_RACES,1..MAX_RH] of word;   {4.1.74: was 1..20}
        AltBView  : boolean;  {4.1.74: BaseBuild shows the Alt-B view of a race (was player>20, which "n" sets too)}
        RHSaved   : boolean;
        BBDepth   : int;      {4.1.33: Alt-B from the build screen - BaseBuild in BaseBuild}
        ud0       : long;
        udt,udc   : byte;

{4.1.33: planets.nu - all hulls a race may build (c2nu 0.4.30), shown 20 at a
 time in the rows of RaceHull while Alt-B shows them}
function ViewFull (r:int) : boolean;
  begin
    ViewFull:=ADDON.NU and (r>=1) and (r<=12) and (NuRaceHullN[r]>0);
  end;

procedure ViewSort (r:int);     { by hull tech, as the build screen of planets.nu }
  var i,k : int;
      h   : word;
  begin
    if not ViewFull(r) then Exit;
    for i:=2 to NuRaceHullN[r] do
    begin
      h:=NuRaceHull[r,i]; k:=i-1;
      while (k>=1) and (Hulls[NuRaceHull[r,k]].tech>Hulls[h].tech) do
      begin
        NuRaceHull[r,k+1]:=NuRaceHull[r,k]; dec(k);
      end;
      NuRaceHull[r,k+1]:=h;
    end;
  end;

procedure ViewLoad (r,off:int);
  var i,k : int;
  begin
    if not ViewFull(r) then Exit;
    ViewSort(r);
    if not RHSaved then begin Move(RaceHull,RHSave,SizeOf(RHSave)); RHSaved:=True end;
    for i:=1 to MAX_RH do               {4.1.74: the view has 20 places, the rest stays empty}
    begin
      k:=off+i;
      if (i<=20) and (k<=NuRaceHullN[r]) then RaceHull[r,i]:=NuRaceHull[r,k] else RaceHull[r,i]:=0;
    end;
  end;

procedure ViewRestore;
  begin
    if RHSaved then begin Move(RHSave,RaceHull,SizeOf(RHSave)); RHSaved:=False end;
  end;

{place of a hull in the list of a race (1..), 0 = not there}
function ViewFind (r,h:int) : int;
  var i : int;
  begin
    ViewFind:=0;
    if (r<1) or (r>12) or (h<=0) then Exit;
    if ViewFull(r) then
    begin
      ViewSort(r);
      for i:=1 to NuRaceHullN[r] do
        if NuRaceHull[r,i]=h then begin ViewFind:=i; Exit end;
    end
    else
      for i:=1 to 20 do
        if RaceHull[r,i]=h then begin ViewFind:=i; Exit end;
  end;

{blinking arrows up and down, as ArrowBlink does left and right}
procedure UpDownBlink (x,y:int);
  begin
    if Timer<>ud0 then
    begin
      if udt>0 then dec(udt);
      if udt=0 then
      begin
        udt:=7;
        if udc=0 then udc:=Yellow else udc:=0;
        SetColor(udc);
        OutTextXY(x,y,#24);
        OutTextXY(x+8,y,#25);
      end;
      ud0:=Timer;
    end;
  end;

function RaceShortById (r:int) : string;   {4.1.30: the race, not the player slot}
  const n : array [1..12] of string[10] = ('Feds','Lizards','Bird Men','Fascists','Privateers',
              'Cyborg','Crystals','Empire','Robots','Rebels','Colonies','Horwasp');
  begin
    if (r>=1) and (r<=12) then RaceShortById:=n[r] else RaceShortById:='Race '+NStr0(r);
    if ADDON.NU and (r=4) then RaceShortById:='Fury';      {4.1.31}
  end;

PROCEDURE BaseBuild;

const   RX      = 57;
        RY      = 0;
        LX      = 43;
        LY      = 0;
        PY      = 7;
        HX      = 0;
        EX      = 24;
        WX      = 47;
        TX      = 69;
        SX      = 0;
        SY      = 0;
        ShX     = 14*8;
        ShY     = 0;
        CostX   = 24;
        CostY   = 20;
        StX     = 54;
        StY     = 29;
        CX      = 24*8;
        CY      = 22*16;
        BX      = 25;
        BY      = 22;
        IX1     = 0;
        IX2     = LX*8-9;
        IY1     = 0;
        IY2     = 100;

var     ttt,ddd,mmm,ccc : long;
        maxH,mx,my      : int;
        ii,jj,kk        : int;
        ha              : array [1..MAX_RH] of boolean;   {4.1.74: was 1..20}
        HOff            : int;       {4.1.74: the hull list shows the places HOff+1..HOff+20 (planets.nu: up to MAX_RH)}
        nn              : int;       {4.1.75: up/down in the lists}
        ea              : array [1..9] of boolean;
        wa              : array [1..10] of boolean;
		ta              : array [1..11] of boolean;             {4.1.0}
        chh             : word;
        j               : bldType;
        blW,blT         : byte;
        bldA            : array [bldType] of boolean;
        can,build,RWM   : boolean;
        baseid          : int;
        clone           : boolean;
        clship          : sptr;
        myrace          : byte;
        ownrace,ownH    : byte;      {4.1.30: r/R - hulls of other races}
        RWM0,hsel       : boolean;   {4.1.33: hsel - Alt-B, the race at the top is selected}
        needcash        : long;
        currhull,last   : int;
        b0              : BRec;
        keyOK           : boolean;
        mylock          : int;


function UpgradeCost (l1,l2:byte) : long;
  var   c       : long;
  begin
    c:=0;
    while l1<l2 do
      begin inc(c,l1*100); inc(l1) end;
    UpgradeCost:=c;
  end;

procedure WriteTechs;
  begin
    TextAttr:=White;
    with lbase^ do
    begin
      WriteXY(LX,LY,'Tech levels:');
      WriteXY(LX,LY+2,'Engine:  '+NStr(El));
      WriteXY(LX,LY+3,'Hull:    '+NStr(Hl));
      WriteXY(LX,LY+4,'Beam:    '+NStr(Wl));
      WriteXY(LX,LY+5,'Torpedo: '+NStr(Tl));
    end;
  end;

procedure WriteResources;
  begin
    with lplan^ do
    begin
      ttt:=T;
      ddd:=D;
      mmm:=M;
      ccc:=funds+supplies;
    end;
    Clear(RX*8,RY*16,639,(RY+5)*16+15);
    if (ShowAviableRes) then
    begin
      TextAttr:=White;
      if (turn=today+1) then
        WriteXY(RX,RY,'NEXT TURN RESOURCES:')
      else
        WriteXY(RX,RY,'AVAILABLE RESOURCES:');
      WriteXY(RX,RY+2,'Tritanium:      '+NStr(ttt));
      WriteXY(RX,RY+3,'Duranium:       '+NStr(ddd));
      WriteXY(RX,RY+4,'Molybdenum:     '+NStr(mmm));
      WriteXY(RX,RY+5,'Cash+supplies:  '+NStr(ccc));
    end;
  end;

{ 4.1.52: the abilities of the hull in the blue line - each gets one green
  letter (the first free one: the build screen's keys and the letters of the
  abilities before it are taken); the letter opens a short help }
const FnMax  = 16;
var   FnN    : int;
      FnName : array [1..FnMax] of string[60];
      FnKey  : array [1..FnMax] of char;
      FnHull : int;

procedure FnMarks (x,y:int; const s:string; hull:int);
  var st,p,k,q : int;
      part     : string;
      taken    : set of char;
      c        : char;
      x0       : int;
  begin
    FnN:=0; FnHull:=hull;
    taken:=['b','t','n','s','u','q','f'];     { keys of the build screen }
    st:=1;
    while st<=Length(s) do
    begin
      p:=st;
      while (p<=Length(s)) and (s[p]<>',') do inc(p);
      part:=Copy(s,st,p-st);
      k:=1;
      while (k<=Length(part)) and (part[k]=' ') do inc(k);
      if (k<=Length(part)) and (FnN<FnMax) then
      begin
        inc(FnN);
        FnName[FnN]:=Copy(part,k,60);
        FnKey[FnN]:=#0;
        for q:=k to Length(part) do
        begin
          c:=part[q];
          if c in ['A'..'Z'] then c:=chr(ord(c)+32);
          if (c in ['a'..'z']) and not (c in taken) then
          begin
            FnKey[FnN]:=c;
            taken:=taken+[c];
            x0:=x+TextWidth(Copy(s,1,st+q-2));
            SetColor(LightGreen);           {4.1.53: like the other keys of the build screen}
            OutTextXY(x0,y,part[q]);
            Break;
          end;
        end;
      end;
      st:=p+1;
    end;
  end;

{ a key of the build screen: the help of one ability; Yes if shown }
function FnHelpKey (k:word) : boolean;
  var i,y,p : int;
      s     : string;
      c     : char;
  procedure Wrapped (col:byte; t:string);
    begin
      SetColor(col);
      while t<>'' do
      begin
        p:=Length(t);
        if p>76 then
        begin
          p:=76;
          while (p>1) and (t[p+1]<>' ') do dec(p);
        end;
        OutTextXY(12,y,Copy(t,1,p));
        Delete(t,1,p);
        while (t<>'') and (t[1]=' ') do Delete(t,1,1);
        inc(y,10);
      end;
    end;
  begin
    FnHelpKey:=No;
    if (k>255) then Exit;
    c:=chr(k);
    if c in ['A'..'Z'] then c:=chr(ord(c)+32);
    for i:=1 to FnN do
      if FnKey[i]=c then
      begin
        FnHelpKey:=Yes;
        SetTextStyle(DefaultFont,HorizDir,1);
        SetViewPort(0,0,639,479,ClipOn);
        SetFillStyle(SolidFill,Black);
        Bar(0,330,639,479);
        SetColor(LightBlue);
        SetLineStyle(SolidLn,0,NormWidth);
        Rectangle(2,332,637,477);
        SetColor(Yellow);
        OutTextXY(12,340,FnName[i]);
        y:=356;
        s:=HullFnText(FnName[i]);
        if s='' then s:='No description known here.';
        Wrapped(LightGray,s);
        if ADDON.NU and (NuHullText(FnHull)<>'') then
        begin
          inc(y,4);
          SetColor(DarkGray);
          OutTextXY(12,y,'planets.nu about this hull:');
          inc(y,10);
          Wrapped(LightCyan,NuHullText(FnHull));
        end;
        SetColor(DarkGray);
        OutTextXY(12,466,'Any key ...');
        ReadKey;
        Exit;
      end;
  end;

procedure DrawShip;
  var   s,s1    : string[115];
        ls      : byte absolute s;
        ls1     : byte absolute s1;
        i       : int;
        j       : byte;
        hf      : int;
      {$IFDEF VPACC}
        qr      : THullFuncQueryResult;
        phf     : PHullFunction;
      {$ENDIF}
  begin
        Clear(IX1,IY1,IX2,IY2+2);
        if useSVGA then
        begin
          convertImage(img[Left]^,img256);
          PortPutPic(SX+(104-img[Left]^[1]) div 2,SY+(93-img[Left]^[2]) div 2,img256,NormalPut);
        end
        else
          PortPutPic(SX+(104-img[Left]^[1]) div 2,SY+(93-img[Left]^[2]) div 2,img[Left]^,NormalPut);
    SetColor(Yellow);
    with Hulls[currhull] do
    begin
      s1:=HullName30[currhull];               {4.1.75: full name (was name, 18 characters)}
      if ls1=0 then s1:=name;
      if TextWidth(s1)<=IX2-ShX+1 then OutTextXY(ShX,ShY,s1)
      else begin                              {4.1.75: up to the "Tech levels" line in the small font}
        SetTextStyle(SmallFont,HorizDir,4);
        OutTextXY(ShX,ShY-2,s1);
        SetTextStyle(DefaultFont,HorizDir,1);
      end;
      SetColor(White);
      OutTextXY(ShX,ShY+1*10,'Tech level:    '+NStr(tech));
      OutTextXY(ShX,ShY+2*10,'Engines:       '+NStr(engines));
      if blW>0 then OutTextXY(ShX,ShY+3*10,'Beam weapons:  '+NStr(blW));
      if bays>0 then OutTextXY(ShX,ShY+4*10,'Fighter bays:  '+NStr(bays));
      if blT>0 then OutTextXY(ShX,ShY+4*10,'Torpedo tubes: '+NStr(blT));
      OutTextXY(ShX,ShY+5*10,'Hull mass:     '+NStr0(mass)+' kt');
      OutTextXY(ShX,ShY+6*10,'Crew:          '+NStr0(crew));
      OutTextXY(ShX,ShY+7*10,'Fuel tank:     '+NStr0(fuel)+' kt');
      OutTextXY(ShX,ShY+8*10,'Cargo space:   '+NStr0(cargo)+' kt');
      if not clone then
      begin
        SetColor(LightGreen);
        if weapons>0 then OutTextXY(ShX,ShY+3*10,'B');
        if launchers>0 then OutTextXY(ShX,ShY+4*10,'T');
      end;
    end;
    ls:=0;
    {$IFDEF VPACC}
    EnumNewShipFunctions(qr, currhull);
    for i:=1 to qr.count do begin
      phf := @PHullFunctionArray(qr.data)^[i];
      if (phf^.BasicFunction in [SPC_Alchemy,SPC_Refinery]) and not Alchemy then Continue;
      if (phf^.BasicFunction in [SPC_HeatsTo50..SPC_HeatsTo100]) and not Terraformers then Continue;
      if (phf^.BasicFunction=SPC_Hyperdrive) and not HyperDrive then Continue;
      if (phf^.BasicFunction in [SPC_Chunneling,SPC_ChunnelSelf,SPC_ChunnelTarget,SPC_ChunnelOthers])
       and not Chunnel then Continue;
      if (phf^.BasicFunction in [SPC_GloryDeviceLow,SPC_GloryDeviceHigh]) and not GloryDevice then Continue;
      if (phf^.BasicFunction=SPC_AntiCloak) and not AntiCloak then Continue;
      if (phf^.BasicFunction=SPC_ImperialAssault) and not ImperialAssault then Continue;
      if (phf^.BasicFunction=SPC_AdvancedRefinery) and not AdvancedRefinery then Continue;
      if (phf^.BasicFunction in [SPC_Bioscan,SPC_FullBioscan]) and not BioScanners then Continue;
      if (phf^.BasicFunction=SPC_ScansAllWormholes) and not Wormholes then Continue;
      if (phf^.BasicFunction=SPC_Gambling) and not Gambling then Continue;
      if (phf^.BasicFunction=SPC_Ramscoop) and (RamScoop=0) then Continue;
      s1 := GetBasicFunctionTitle(phf^.BasicFunction);
      if ls>0 then s:=s+', ';
      if pos('Chunneling:',s1)>0 then delete(s1,1,12);
      s:=s+s1;
      for j:=0 to NumExperienceLevels do
        if (phf^.LevelMask and (1 shl j))>0 then begin
          if j>0 then s:=s+' (L'+NStr(j)+')';
          break;
          end;
    end;
    FreeShipFuncQueryResult(qr);
    {$ELSE}
    for i:=1 to HullFN do
    begin
      hf:=HullFunc^[i];
      if Lo(hf)=currhull then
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
        if Hi(hf)>byte(HullFunc2) then s1:='Function '+NStr0(Hi(hf))
        else begin
          ItemStr(HullFuncName,Hi(hf),s1);
          j:=2;
          while j<=ls1 do
          begin
            if s1[j] in ['A'..'Z','1','5'] then begin Insert(' ',s1,j); inc(j) end;
            inc(j);
          end;
        end;
        if ls>0 then s:=s+', ';
        s:=s+s1;
      end;
    end;
    {$ENDIF}
    if ADDON.NU and (NuHullSpecial(currhull)<>'') then s:=NuHullSpecial(currhull);   {4.1.30}
    Clear(ShX+28*8,ShY+9*10+4,ShX+65*8,ShY+10*10+2);
    SetLineStyle(SolidLn,0,NormWidth);          {4.1.32: the lines always}
    SetColor(LightGray);
    Line(RX*8-9,PY*16-19,RX*8-9,PY*16-8);
    Line(LX*8-8,PY*16-19,LX*8-8,PY*16-8);      { -8! for DrawTorps }
    if ls>27 then SetTextStyle(SmallFont,HorizDir,4);
    SetColor(LightBlue);
    OutTextXY(ShX,ShY+9*10+2,s);
    FnMarks(ShX,ShY+9*10+2,s,currhull);     {4.1.52}
    SetTextStyle(DefaultFont,HorizDir,1);
  end;

procedure Draw1Eng (i:byte);
  var   s       : string[37];
        s1      : string[4];
        j,b     : byte;
  begin
    with Engines[i] do
    begin
      s:=' '+chr(i+ord('0'))+' ';
      Str(tech:3,s1); s:=s+s1;
      Str(T:3,s1); s:=s+s1;
      Str(D:3,s1); s:=s+s1;
      Str(M:3,s1); s:=s+s1;
      Str(cost:4,s1); s:=s+s1;
      for j:=1 to 9 do
      begin
        b:=Round(burn[j]/(j*j*100));
        Str(b:2,s1);
        s:=s+s1;
      end;
    end;
    OutTextXY(0,20+(i-1)*8,s);
  end;

procedure DrawClear;
  begin
    if ADDON.NU then Clear(IX1,IY1,IX2,IY2+2+8) else Clear(IX1,IY1,IX2,IY2+2);
    Clear(ShX+28*8,ShY+9*10+4,ShX+65*8,ShY+10*10+2);
    SetLineStyle(SolidLn,0,NormWidth);
    SetColor(LightGray);
    Line(RX*8-9,PY*16-19,RX*8-9,PY*16-8);
    Line(LX*8-8,PY*16-19,LX*8-8,PY*16-8);      { -8! for DrawTorps }
    SetColor(White);
  end;
  
procedure DrawEng;
  var   i       : byte;
  begin
    DrawClear;
    OutTextXY(0,0,'           Cost     Fuel burn by warp');
    OutTextXY(0,8,'Eng Lv Tr Du Mo  mc 1 2 3 4 5 6 7 8 9');
    Line(0,17,37*8-2,17);
    Line(3*8+3,0,3*8+3,20+9*8-1);
    Line(6*8+4,0,6*8+4,20+9*8-1);
    Line(19*8+4,0,19*8+4,20+9*8-1);
    for i:=1 to 9 do Draw1Eng(i);
  end;

procedure Draw1Beam (i:byte);
  var   s       : string[59];
        s1      : string[6];
  begin
    with Beams[i] do
    begin
      Str(i:2,s);
      Str(tech:4,s1); s:=s+s1;
      Str(T:3,s1); s:=s+s1;
      Str(D:3,s1); s:=s+s1;
      Str(M:3,s1); s:=s+s1;
      Str(cost:3,s1); s:=s+s1;
      Str(mass:4,s1); s:=s+s1;
      Str(kill:5,s1); s:=s+s1;
      Str(expl:4,s1); s:=s+s1;
      Str(SweepRate*i*i:6,s1); s:=s+s1;
      Str(WebSweepRate*i*i:4,s1); s:=s+s1;
    end;
    OutTextXY(0,20+(i-1)*8,s);
  end;

procedure DrawBeams;
  var   i       : byte;
  begin
    DrawClear;
    OutTextXY(0,0,'           Cost                    Sweep');
    OutTextXY(0,8,'No. Lv Tr Du Mo mc Mass Kill Exp Mine Web');
    Line(0,17,41*8-2,17);
    Line(3*8+3,0,3*8+3,20+10*8-1);
    Line(6*8+3,0,6*8+3,20+10*8-1);
    Line(18*8+3,0,18*8+3,20+10*8-1);
    Line(23*8+3,0,23*8+3,20+10*8-1);
    Line(32*8+3,0,32*8+3,20+10*8-1);
    for i:=1 to 10 do Draw1Beam(i);
  end;

procedure Draw1Torp (i:byte);
  var   s       : string[59];
        s1      : string[6];
  begin
    with Torps[i] do
    begin
      Str(i:2,s);
      Str(tech:4,s1); s:=s+s1;
      Str(T:3,s1); s:=s+s1;
      Str(D:3,s1); s:=s+s1;
      Str(M:3,s1); s:=s+s1;
      Str(tcost:4,s1); s:=s+s1;
      Str(mass:3,s1); s:=s+s1;
      Str(cost:4,s1); s:=s+s1;
      Str(kill:4,s1); s:=s+s1;
      Str(expl:5,s1); s:=s+s1;
      Str(IIF(myrace=9,4,1)*i*i:6,s1); s:=s+s1;
    end;
    OutTextXY(0,20+(i-1)*8,s);
  end;

procedure DrawTorps;
  var   i       : byte;
  begin
    DrawClear;
    OutTextXY(0,0,'            Tube             Torpedo');
    OutTextXY(0,8,'No. Lv Tr Du Mo  mc kt  mc Kill Expl Mines');
    Line(0,17,42*8-2,17);
    Line(3*8+3,0,3*8+3,20+10*8-1);
    Line(6*8+4,0,6*8+4,20+10*8-1);
    Line(22*8+4,0,22*8+4,20+10*8-1);
    for i:=1 to 11 do begin
		if (i=11) and (not NuQuantumShown(lbase)) then break; {4.1.11}
		Draw1Torp(i);		
	end;
  end;

procedure WriteHull (n:int; highlight:boolean; hlc:byte; draw:boolean);
  var   s       : string[4];
        ls      : byte absolute s;
        k       : int;
  begin
    if (n<=HOff) or (n>HOff+20) then Exit;     {4.1.74: not in the visible part of the list}
    k:=lbase^.HH[n];
    if k<>0 then s:='('+NStrMax(lbase^.HH[n],1,'+')+')'
            else s:='   ';
    TextAttr:=IIF(highlight,hlc,IIF(ha[n],White,__Gray));
    WriteXY(HX,PY+1+n-HOff,Hulls[RaceHull[myrace,n]].name+' '+s);
    if draw then DrawShip;
  end;

procedure WriteEng (n:int; highlight:boolean; hlc:byte; draw:boolean);
  var   s       : string[4];
        ls      : byte absolute s;
        k       : int;
  begin
    k:=lbase^.EE[n];
    if k<>0 then s:='('+NStrMax(lbase^.EE[n],1,'+')+')'
            else s:='   ';
    TextAttr:=IIF(highlight,hlc,IIF(ea[n],White,__Gray));
    WriteXY(EX,PY+1+n,Copy(Engines[n].name,1,17)+' '+s);
    if draw and (n=bldN[bldE]) then
    begin
      SetColor(IIF(highlight,Yellow,White));
      Draw1Eng(n);
    end;
  end;

procedure WriteBeam (n:int; highlight:boolean; hlc:byte; draw:boolean);
  var   s       : string[4];
        ls      : byte absolute s;
        k       : int;
  begin
    k:=lbase^.WW[n];
    if k<>0 then s:='('+NStrMax(lbase^.WW[n],2,'+')+')'
            else s:='    ';
    TextAttr:=IIF(highlight,hlc,IIF(wa[n],White,__Gray));
    WriteXY(WX,PY+1+n,Copy(Beams[n].name,1,15)+' '+s);
    if draw and (n=bldN[bldW]) then
    begin
      SetColor(IIF(highlight,Yellow,White));
      Draw1Beam(n);
    end;
  end;

procedure WriteTorp (n:int; highlight:boolean; hlc:byte; draw:boolean);
  var   s       : string[4];
        ls      : byte absolute s;
        k       : int;
  begin
    k:=lbase^.LL[n];
    if k<>0 then s:='('+NStrMax(lbase^.LL[n],2,'+')+')'
            else s:='    ';
    TextAttr:=IIF(highlight,hlc,IIF(ta[n],White,__Gray));
    WriteXY(TX,PY+1+n,Torps[n].name+' '+s);
    if draw and (n=bldN[bldT]) then
    begin
      SetColor(IIF(highlight,Yellow,White));
      Draw1Torp(n);
    end;
  end;

procedure WriteCur (j:bldType; highlight:boolean; hlc:byte; draw:boolean);
  begin
    case j of
      bldH      : WriteHull(bldN[bldH],highlight,hlc,draw);
      bldE      : WriteEng(bldN[bldE],highlight,hlc,draw);
      bldW      : if bldA[bldW] then WriteBeam(bldN[bldW],highlight,hlc,draw);
      bldT      : if bldA[bldT] then WriteTorp(bldN[bldT],highlight,hlc,draw);
    end;
  end;

procedure WriteAll;
  var   i,n     : int;
        j       : bldType;
  begin
    WriteResources;
    for i:=1 to maxH do
    begin
      n:=1-lbase^.HH[i];
      with Hulls[RaceHull[myrace,i]] do
        ha[i]:=(n<=0) or ((ttt>=T*n) and (ddd>=D*n) and (mmm>=M*n) and (lbase^.Hl>=tech));
      WriteHull(i,No,0,No);
    end;
    for i:=1 to 9 do
    begin
      n:=lbase^.EE[i];
      with Engines[i] do
        ea[i]:=(n>0) or ((ttt>=T*n) and (ddd>=D*n) and (mmm>=M*n) and (lbase^.El>=tech));
      WriteEng(i,No,0,No);
    end;
    for i:=1 to 10 do
    begin
      n:=lbase^.WW[i];
      with Beams[i] do
        wa[i]:=(n>0) or ((ttt>=T*n) and (ddd>=D*n) and (mmm>=M*n) and (lbase^.Wl>=tech));
      if bldA[bldW] then WriteBeam(i,No,0,No);
    end;
    for i:=1 to 11 do
    begin
	  if (i=11) and (not NuQuantumShown(lbase)) then break; {4.1.11}
      n:=lbase^.LL[i];
      with Torps[i] do
        ta[i]:=(n>0) or ((ttt>=T*n) and (ddd>=D*n) and (mmm>=M*n) and (lbase^.Tl>=tech));
      if bldA[bldT] then WriteTorp(i,No,0,No);
    end;
    for j:=bldH to bldT do WriteCur(j,Yes,Yellow,No);
  end;

procedure WriteClone;
  var   n       : int;
  begin
    TextAttr:=Yellow;
    WriteXY(HX,PY+2,Hulls[clship^.hull].name);
    n:=clship^.El;
    WriteXY(EX,PY+1+n,Copy(Engines[n].name,1,17));
    n:=clship^.Wl;
    if n<>0 then WriteXY(WX,PY+1+n,Copy(Beams[n].name,1,15));
    n:=clship^.Tl;
    if n<>0 then WriteXY(TX,PY+1+n,Torps[n].name);
  end;

procedure WriteCost;
  var   s               : string[56];
        s1              : string[4];
        tt,dd,mm,cc     : int;
  begin
    case j of
      bldH      : with Hulls[RaceHull[myrace,bldN[bldH]]] do
                    begin s:=name; tt:=T; dd:=D; mm:=M; cc:=cost end;
      bldE      : with Engines[bldN[bldE]] do
                    begin s:=name; tt:=T; dd:=D; mm:=M; cc:=cost end;
      bldW      : with Beams[bldN[bldW]] do
                    begin s:=name; tt:=T; dd:=D; mm:=M; cc:=cost end;
      bldT      : with Torps[bldN[bldT]] do
                    begin s:=name+' tube'; tt:=T; dd:=D; mm:=M; cc:=tcost end;
    end;
    Clear(CostX*8,CostY*16,639,CostY*16+15);
    TextAttr:=Yellow;
    WriteXY(CostX,CostY,'1 '+s+' =');
    if tt>0 then begin Str(tt:4,s1); WriteXY(CostX+22,CostY,s1+' Tr +') end;
    if dd>0 then begin Str(dd:4,s1); WriteXY(CostX+31,CostY,s1+' Du +') end;
    if mm>0 then begin Str(mm:4,s1); WriteXY(CostX+40,CostY,s1+' Mo +') end;
    Str(cc:4,s1); WriteXY(CostX+49,CostY,s1+' mc');
  end;

procedure ClearBeams;
  begin
    Clear(WX*8,(PY+2)*16,(WX+20)*8-1,(PY+12)*16-1);
  end;

procedure ClearTorps;
  begin
    if NuQuantumShown(lbase) then Clear(TX*8,(PY+2)*16,(TX+11)*8-1,(PY+13)*16-1) else Clear(TX*8,(PY+2)*16,(TX+11)*8-1,(PY+12)*16-1);
  end;

procedure GetShip;
  var   h,n     : int;
  begin
    if clone then h:=clship^.hull
    else begin
      if FastKeyPressed then
      begin
        n:=PreviewKey;
        if (n=$4800) or (n=$5000) then Exit;
      end;
      h:=RaceHull[myrace,bldN[bldH]];
    end;
    currhull:=h;
    with Hulls[h] do
    begin
      {Clear(SX,ShY,ShX+22*8-1,ShY+9*10+7);}
      LoadPic(Left,pic,No,No,No,No);
      SetPal;
      if clone then blW:=clship^.weapons
               else blW:=weapons;
      if blW>0 then
      begin
        if not clone then for n:=1 to 10 do WriteBeam(n,n=bldN[bldW],Yellow,No);
      end
      else ClearBeams;
      if clone then blT:=clship^.launchers
               else blT:=launchers;
      if blT>0 then
      begin
        if not clone then for n:=1 to 11 do begin
			if (n=11) and (not NuQuantumShown(lbase)) then break; {4.1.11}
			WriteTorp(n,n=bldN[bldT],Yellow,No);
		end;
      end
      else ClearTorps;
      bldA[bldH]:=Yes;
      bldA[bldE]:=Yes;
      bldA[bldW]:=blW>0;
      bldA[bldT]:=blT>0;
    end;
{    DrawShip;}
  end;

function GetBldVal (v0,v2:byte; x,y:int) : byte;
  var   ch      : word;
        v       : byte;
        s       : string[2];
  begin
    v:=v0;
    repeat
      Clear(x,y,x+2*8-1,y+7);
      SetColor(White);
      Str(v,s);
      OutTextXY(x,y,s);
      repeat ArrowBlink(x+3*8,y) until KeyPressed;
      ch:=ReadKey;
      case ch of
        $4B00   : if v>0 then dec(v);
        $4D00   : if v<v2 then inc(v);
      end;
    until (ch=13) or (ch=27);
    Clear(x+3*8,y,x+5*8-1,y+7);
    {if ch=27 then v:=v0;}
    GetBldVal:=v;
  end;

{ 4.1.64: planets.nu with a ship limit per player (shiplimittype<>0):
  limit = max(plsminships, own planets*plsshipsperplanet + plsextraships);
  the host builds nothing while the own ships reach it }
procedure PlsLimitNote;
  var i,ns,np,lim : longint;
  begin
    if NuSetInt('shiplimittype')=0 then Exit;
    ns:=0; np:=0;
    with TTurn^.data^ do
    begin
      for i:=1 to NUM_SHIPS do
        if (ship[i]<>nil) and (ship[i]^.owner=player) and (ship[i]^.when=turn) then inc(ns);
      for i:=1 to NUM_PLANETS do
        if (planet[i]<>nil) and (planet[i]^.owner=player) and (planet[i]^.when=turn) then inc(np);
    end;
    lim:=np*NuSetInt('plsshipsperplanet')+NuSetInt('plsextraships');
    if lim<NuSetInt('plsminships') then lim:=NuSetInt('plsminships');
    if ns<lim then Exit;
    TextAttr:=LightRed;
    WriteXY(24,StY,'Ships '+NStr0(ns)+', limit '+NStr0(lim)+': no build');
  end;

procedure WriteCalculation(var last :int);
  const limit           = 471;
    step            = 9;
  var   l,n,e           : int;
        ts,ds,ms,cs,cs1,cs2 : long;
        Hn,En,Wn,Tn     : byte;
        navail          : boolean;
        s                       : string[5];
  type  str26   = string[26];
        str7    = string[7];
  function NumStr (a:long) : str7;
    var s       : str7;
    begin
      if a=0 then s:='       '
             else Str(a:7,s);
      NumStr:=s;
    end;
  procedure WriteCalcStr (nm:str26; t,d,m,c:long; add:boolean);
    begin
      if add then
        begin inc(ts,t); inc(ds,d); inc(ms,m); inc(cs,c) end;
      if (l=limit-step) then Clear(CX,l,639,479);
      RPad(nm,26);
      OutTextXY(CX,l,'  '+nm+NumStr(t)+NumStr(d)+NumStr(m)+NumStr(c));
      inc(l,step);
    end;
  begin
    if clone then
    begin
      Hn:=clship^.hull;
      En:=clship^.El;
      Wn:=clship^.Wl;
      Tn:=clship^.Tl;
    end
    else begin
      Hn:=RaceHull[myrace,bldN[bldH]];
      En:=bldN[bldE];
      Wn:=bldN[bldW];
      Tn:=bldN[bldT];
    end;
    navail:=No;
    ts:=0; ds:=0; ms:=0; cs:=0;
    cs1:=0;                             { tech upgrade expenses }
    Clear(CX,CY,639,IIF(build,StY*16-1,479));
    SetColor(Yellow);
    if clone then s:='clone' else s:='build';
    OutTextXY(CX,CY,'Resources to '+s+' this ship:    Tr     Du     Mo     mc');
    l:=CY+15;
    SetColor(White);
    Line(CX+32*8,l-4,639,l-4);
    with Hulls[Hn] do
    begin
      n:=1-IIF(clone,0,lbase^.HH[bldN[bldH]]-IIF(lbase^.cHl=bldN[bldH],1,0));
      if n>0 then
      begin
        if SWPlan and (tech>6) and (tech>lbase^.Hl) and (lplan^.Nrace<>1) then
          begin navail:=Yes; SetColor(LightRed) end;
        if ShowUpgradeCosts then
        begin
        if tech-lbase^.Hl>0 then WriteCalcStr('Upgrade to hull tech '+NStr(tech),0,0,0,UpgradeCost(lbase^.Hl,tech),Yes);
        inc(cs1,UpgradeCost(lbase^.Hl,tech));
        end;
        WriteCalcStr(NStr(n)+' '+Proper(n,name),n*T,n*D,n*M,n*cost,Yes);
      end;
      e:=engines;
    end;
    with Engines[En] do
    begin
      SetColor(White);
      n:=e-IIF(clone,0,lbase^.EE[bldN[bldE]]-IIF(lbase^.cEl=bldN[bldE],Hulls[RaceHull[myrace,lbase^.cHl]].engines,0));
      if n>0 then
      begin
        if SWPlan and (tech>6) and (tech>lbase^.El) and (lplan^.Nrace<>8) then
          begin navail:=Yes; SetColor(LightRed) end;
        if ShowUpgradeCosts then
        begin
        if tech-lbase^.El>0 then WriteCalcStr('Upgrade to engine tech '+NStr(tech),0,0,0,UpgradeCost(lbase^.El,tech),Yes);
        inc(cs1,UpgradeCost(lbase^.El,tech));
        end;
        WriteCalcStr(NStr(n)+' '+Proper(n,name),n*T,n*D,n*M,n*cost,Yes);
      end;
    end;
    if bldA[bldW] and (blW>0) then
    with Beams[Wn] do
    begin
      SetColor(White);
      n:=blW-IIF(clone,0,lbase^.WW[bldN[bldW]]-IIF(lbase^.cWl=bldN[bldW],lbase^.cWn,0));
      if n>0 then
      begin
        if SWPlan and (tech>6) and (tech>lbase^.Wl) and (lplan^.Nrace<>7) then
          begin navail:=Yes; SetColor(LightRed) end;
        if ShowUpgradeCosts then
        begin
        if tech-lbase^.Wl>0 then WriteCalcStr('Upgrade to beam tech '+NStr(tech),0,0,0,UpgradeCost(lbase^.Wl,tech),Yes);
        inc(cs1,UpgradeCost(lbase^.Wl,tech));
        end;
        WriteCalcStr(NStr(n)+' '+Proper(n,name),n*T,n*D,n*M,n*cost,Yes);
      end;
    end;
    if bldA[bldT] and (blT>0) then
    with Torps[Tn] do
    begin
      SetColor(White);
      n:=blT-IIF(clone,0,lbase^.LL[bldN[bldT]]-IIF(lbase^.cTl=bldN[bldT],lbase^.cTn,0));
      if n>0 then
      begin
        if SWPlan and (tech>6) and (tech>lbase^.Tl) and (lplan^.Nrace<>9) then
          begin navail:=Yes; SetColor(LightRed) end;
        if ShowUpgradeCosts then
        begin
        if tech-lbase^.Tl>0 then WriteCalcStr('Upgrade to torpedo tech '+NStr(tech),0,0,0,UpgradeCost(lbase^.Tl,tech),Yes);
        inc(cs1,UpgradeCost(lbase^.Tl,tech));
        end;
        WriteCalcStr(NStr(n)+' '+Proper(n,name+' tube'),n*T,n*D,n*M,n*tcost,Yes);
      end;
    end;
    if clone then WriteCalcStr('Cloning expenses',0,0,0,(cs-cs1)*(CloneCost[player]-100) div 100,Yes);
    if navail then
    begin
      SetColor(LightRed);
      OutTextXY(CX,l,'  REGISTER YOUR COPY OF PLANETS TO BUILD HIGH TECH PARTS');
      can:=No;
      Exit;
    end;
    needcash:=cs;
    if ts+ds+ms+cs=0 then
    begin
      Clear(CX,CY,639,CY+15);
      SetColor(Yellow);
      OutTextXY(CX,CY,'This ship can be built for FREE!');
      can:=Yes;
    end
    else begin
      Line(CX+32*8,l,639,l);
      inc(l,5);
      SetColor(Yellow);
      WriteCalcStr('Total',ts,ds,ms,cs,No);
      can:=(ttt>=ts) and (ddd>=ds) and (mmm>=ms) and (ccc>=cs);
      SetColor(White);
      if l<=480-8-IIF(can,17,0) then
        if (ShowAviableRes) then WriteCalcStr('Available resources',ttt,ddd,mmm,ccc,No);
      if (l<=480-8-IIF(can,17,0)) and (not ShowUpgradeCosts) then
        begin
        cs2 :=      UpgradeCost(lbase^.Tl,Torps[Tn].tech);
        cs2 := cs2+ UpgradeCost(lbase^.Wl,Beams[Wn].tech);
        cs2 := cs2+ UpgradeCost(lbase^.El,Engines[En].tech);
        cs2 := cs2+ UpgradeCost(lbase^.Hl,Hulls[Hn].tech);
        if (cs2>0) then WriteCalcStr('Total upgrade costs',0,0,0,cs2,Yes);
        can:=(ttt>=ts) and (ddd>=ds) and (mmm>=ms) and (ccc>=cs+cs2);
        end;
      if can then
      begin
        if (l<=480-8-IIF(can,17,0)) and RWMode then
          if (ShowAviableRes) then
            WriteCalcStr('Remaining resources',ttt-ts,ddd-ds,mmm-ms,ccc-cs,No);
      end
      else begin
        SetColor(LightRed);
        if (l<=480-8-IIF(can,17,0)) then
        if (ShowAviableRes) then
          WriteCalcStr('MORE RESOURCES NEEDED',MaxL(ts-ttt,0),MaxL(ds-ddd,0),MaxL(ms-mmm,0),MaxL(cs-ccc,0),No);
      end;
    end;
    if (l<limit)and(last>=limit) then 
    begin
      Clear(CX,l,639,479);
      if RWM and build then
      begin
          TextAttr:=White;
          WriteXY(StX+1,StY,'STOP CONSTRUCTION');
          TextAttr:=LightGreen;
          WriteXY(StX+1,StY,'S');
      end;
    end;
    last:=l;
    if Addon.NU then PlsLimitNote;        {4.1.64}

    ExtFeatBuildingWriteCalcHook(Hn,En,blW,Wn,blT,Tn);

    if build then Exit;
    {begin
      TextAttr:=Yellow;
      WriteXY(BX,StY,'Building:');
      TextAttr:=White;
      WriteXY(BX+10,StY,Hulls[RaceHull[myrace,lbase^.cHl]].name);
    end
    else}
    if RWM and can and ShowUpgradeCosts then
    begin
      TextAttr:=White;
      if clone then WriteXY(StX+5,StY,'START CLONING')
               else WriteXY(StX,StY,'START CONSTRUCTION');
      TextAttr:=LightGreen;
      WriteXY(StX+IIF(clone,5,0),StY,'S');
    end;
  end;

procedure WriteBuild;
  var   e       : byte;
  begin
    Clear(CX,CY,639,479);
    with lbase^ do
    begin
      build:=(cHl<>0);
      if not build then Exit;
      TextAttr:=Yellow;
      WriteXY(BX,BY,'Currently building:');
      TextAttr:=White;
      with Hulls[RaceHull[myrace,cHl]] do
      begin
        WriteXY(BX+2,BY+2,name);
        e:=engines;
      end;
      WriteXY(BX+2,BY+3,NStr(e)+' '+Proper(e,Engines[cEl].name));
      if cWn>0 then WriteXY(BX+2,BY+4,NStr(cWn)+' '+Proper(cWn,Beams[cWl].name));
      if cTn>0 then WriteXY(BX+2,BY+5,NStr(cTn)+' '+Torps[cTl].name+' '+Proper(cTn,'tube'));
    end;
    if RWM then
    begin
      WriteXY(StX+1,StY,'STOP CONSTRUCTION');
      TextAttr:=LightGreen;
      WriteXY(StX+1,StY,'S');
    end;
  end;

function SpendResources (tr,du,mo,cash:long) : boolean;
  var   c       : long;
  begin
    if (ttt>=tr) and (ddd>=du) and (mmm>=mo) and (ccc>=cash) then
    begin
      with lplan^ do
      begin
        dec(T,tr);
        dec(D,du);
        dec(M,mo);
        c:=MinL(cash,funds);
        dec(funds,c);
        dec(supplies,cash-c);
      end;
      ChangeData(Pl,baseid);
      dec(ttt,tr); dec(ddd,du); dec(mmm,mo); dec(ccc,cash);
      dec(needcash,cash);
      SpendResources:=Yes;
    end
    else SpendResources:=No;
  end;

function BuildPart (n:int) : boolean;
  var   k       : byte;
        need    : int;          {4.1.65: parts the build order of the base needs}
  begin
    BuildPart:=No;
    k:=bldN[j];
    need:=0;
    with lbase^ do
      if (cHl>=1) and (cHl<=MAX_RH) and (RaceHull[myrace,cHl]>=1) then   {4.1.74: was 20}
        case j of
          bldH : if k=cHl then need:=1;
          bldE : if k=cEl then need:=Hulls[RaceHull[myrace,cHl]].engines;
          bldW : if k=cWl then need:=cWn;
          bldT : if k=cTl then need:=cTn;
        end;
    with lbase^ do
    case j of
      bldH      : begin
                    n:=Max(n,b0.HH[k]-HH[k]);
                    if n<0 then n:=Min(0,Max(n,need-HH[k]));
                    if n=0 then Exit;
                    with Hulls[RaceHull[myrace,k]] do
                      if (tech>Hl) or (not SpendResources(n*T,n*D,n*M,n*cost)) then Exit
                      else inc(HH[k],n);
                  end;
      bldE      : begin
                    n:=Max(n,b0.EE[k]-EE[k]);
                    if n<0 then n:=Min(0,Max(n,need-EE[k]));
                    if n=0 then Exit;
                    with Engines[k] do
                      if (tech>El) or (not SpendResources(n*T,n*D,n*M,n*cost)) then Exit
                      else inc(EE[k],n);
                  end;
      bldW      : begin
                    n:=Max(n,b0.WW[k]-WW[k]);
                    if n<0 then n:=Min(0,Max(n,need-WW[k]));
                    if n=0 then Exit;
                    with Beams[k] do
                      if (tech>Wl) or (not SpendResources(n*T,n*D,n*M,n*cost)) then Exit
                      else inc(WW[k],n);
                  end;
      bldT      : begin
                    n:=Max(n,b0.LL[k]-LL[k]);
                    if n<0 then n:=Min(0,Max(n,need-LL[k]));
                    if n=0 then Exit;
                    with Torps[k] do
                      if (tech>Tl) or (not SpendResources(n*T,n*D,n*M,n*tcost)) then Exit
                      else inc(LL[k],n);
                  end;
    end;
    ChangeData(Ba,baseid);
    BuildPart:=Yes;
  end;

function ConfirmBuild : boolean;
  var   ch              : word;
  begin
    TextAttr:=White;
    WriteXY(StX+18,StY,'? (Y/N)');
    TextAttr:=LightGreen;
    WriteXY(StX+21,StY,'Y');
    WriteXY(StX+23,StY,'N');
    ch:=ReadKey;
    ConfirmBuild:=(ch in [ord('y'),ord('Y')]);
    Clear((StX+18)*8,StY*16,639,479);
  end;

function BuildShip : boolean;
  var   j0              : bldType;
        ht,et,wt,lt     : byte; { techs needed }
        nh,ne,nw,nt     : int;  { parts needed, int! }
        k,x,y           : int;
        h               : sptr;
  begin
    BuildShip:=No;
    if not clone then WriteCur(j,Yes,Yellow,No);
    if not ConfirmBuild then Exit;
    if clone then
    begin
      ht:=Hulls[clship^.hull].tech;
      et:=Engines[clship^.El].tech;
      wt:=IIF(blW>0,Beams[clship^.Wl].tech,1);
      lt:=IIF(blT>0,Torps[clship^.Tl].tech,1);
    end
    else begin
      nh:=1-lbase^.HH[bldN[bldH]];
      ne:=Hulls[RaceHull[myrace,bldN[bldH]]].engines-lbase^.EE[bldN[bldE]];
      nw:=blW-lbase^.WW[bldN[bldW]];
      nt:=blT-lbase^.LL[bldN[bldT]];
      ht:=IIF(nh>0,Hulls[RaceHull[myrace,bldN[bldH]]].tech,1);
      et:=IIF(ne>0,Engines[bldN[bldE]].tech,1);
      wt:=IIF(bldA[bldW] and (nw>0),Beams[bldN[bldW]].tech,1);
      lt:=IIF(bldA[bldT] and (nt>0),Torps[bldN[bldT]].tech,1);
    end;
    with lbase^ do
    begin
      if (Hl<ht) and SpendResources(0,0,0,UpgradeCost(Hl,ht)) then Hl:=ht;
      if (El<et) and SpendResources(0,0,0,UpgradeCost(El,et)) then El:=et;
      if (Wl<wt) and SpendResources(0,0,0,UpgradeCost(Wl,wt)) then Wl:=wt;
      if (Tl<lt) and SpendResources(0,0,0,UpgradeCost(Tl,lt)) then Tl:=lt;
    end;
    ChangeData(Ba,baseid);
    if clone then
    begin
      dec(needcash,lplan^.funds);
      if needcash>0 then
      begin
        inc(lplan^.funds,needcash);
        dec(lplan^.supplies,needcash);
        ChangeData(Pl,baseid);
      end;
      with TTurn^.data^ do
      begin
        x:=xyplan[baseid,1];
        y:=xyplan[baseid,2];
      end;
      for k:=1 to NUM_SHIPS do begin
        if ShipIsHere(k,x,y) then
        begin
          h:=TTurn^.data^.ship[k];
          if (h^.owner=player) and ((k=cloneID) or (h^.fcode='cln')) then
          begin
            if k=cloneID then h^.fcode:='cln' else RandomFCode(h^.fcode);
            ChangeData(Sh,k);
          end;
        end;
	  end;
      {lock:=cloneID or LockS;}
      chh:=27;
      Exit;
    end;
    WriteTechs;
    j0:=j;
    if nh>0 then begin j:=bldH; BuildPart(nh) end;
    if ne>0 then begin j:=bldE; BuildPart(ne) end;
    if bldA[bldW] and (nw>0) then begin j:=bldW; BuildPart(nw) end;
    if bldA[bldT] and (nt>0) then begin j:=bldT; BuildPart(nt) end;
    j:=j0;
    with lbase^ do
    begin
      cHl:=bldN[bldH];
      cEl:=bldN[bldE];
      cWl:=IIF(bldA[bldW],bldN[bldW],0);
      cWn:=blW;
      cTl:=IIF(bldA[bldT],bldN[bldT],0);
      cTn:=blT;
    end;
    ChangeData(Ba,baseid);
    WriteBuild;
    BuildShip:=Yes;
  end;

procedure CancelBuild;
  var   bldN0   : array [bldType] of byte;
        j0      : bldType;
        oH,oE,oW,oWn,oT,oTn : byte;     {4.1.79: the order that is stopped}
  begin
    if ConfirmBuild and build then
    begin
      Move(bldN,bldN0,SizeOf(bldN));
      j0:=j;
      with lbase^ do
      begin                             {4.1.79: first the order, then its parts (BuildPart keeps the parts of an order)}
        oH:=cHl; oE:=cEl; oW:=cWl; oWn:=cWn; oT:=cTl; oTn:=cTn;
        cHl:=0; cEl:=0;
        cWl:=0; cWn:=0;
        cTl:=0; cTn:=0;
      end;
      bldN[bldH]:=oH;
      j:=bldH;
      BuildPart(-1);
      if oE<>0 then
      begin
        bldN[bldE]:=oE;
        j:=bldE;
        BuildPart(-Hulls[RaceHull[myrace,oH]].engines);
      end;
      if oW<>0 then
      begin
        bldN[bldW]:=oW;
        j:=bldW;
        BuildPart(-oWn);
      end;
      if oT<>0 then
      begin
        bldN[bldT]:=oT;
        j:=bldT;
        BuildPart(-oTn);
      end;
      ChangeData(Ba,baseid);
      Move(bldN0,bldN,SizeOf(bldN));
      j:=j0;
      build:=No;
      WriteAll;
    end;
    WriteCalculation(last);
  end;

procedure DrawHdr;                       {4.1.33}
  begin
    if not AltBView then                 {4.1.74: was player<=20 - "n" (read only) sets player>20 too}
    begin
      Clear(HX*8,PY*16,EX*8-10,PY*16+15);
      TextAttr:=White; WriteXY(HX,PY,'Hulls:');
      if maxH>20 then                    {4.1.74: planets.nu, more than 20 hulls}
      begin
        TextAttr:=Yellow;
        WriteXY(HX+7,PY,NStr0(HOff+1)+'-'+NStr0(Min(HOff+20,maxH))+' of '+NStr0(maxH));
        if (NuHullsCut>0) and (maxH>=MAX_RH) then     { planets.nu lists more: cut off (see the start) }
        begin
          TextAttr:=LightRed;
          WriteXY(HX+7+Length(NStr0(HOff+1)+'-'+NStr0(Min(HOff+20,maxH))+' of '+NStr0(maxH))+1,PY,'+'+NStr0(NuHullsCut));
        end;
        TextAttr:=White;
      end;
      Exit;
    end;
    TextAttr:=IIF(hsel,LightGreen,Yellow);
    WriteXY(HX,PY,Copy(RaceShortById(myrace)+'                    ',1,20));
    TextAttr:=White;
    udt:=1; udc:=Yellow;
  end;

procedure DrawFirst;
  begin
    ClearDevice;
    SetPal;
    WriteTechs;
    SetLineStyle(SolidLn,0,NormWidth);
    SetColor(LightGray);
    Line(0,PY*16-8,639,PY*16-8);
    if NuQuantumShown(lbase) then Line(EX*8-9,(PY+12)*16+7,TX*8-9,(PY+12)*16+7) else Line(EX*8-9,(PY+12)*16+7,639,(PY+12)*16+7);
    Line(EX*8-9,PY*16-8,EX*8-9,479);
    Line(WX*8-9,PY*16-8,WX*8-9,(PY+12)*16+7);
    Line(TX*8-9,PY*16-8,TX*8-9,(PY+12)*16+7);
    Line(RX*8-9,0,RX*8-9,PY*16-8);
    Line(LX*8-8,0,LX*8-8,PY*16-8);      { -8! for DrawTorps }
    Line(EX*8-9,CostY*16+16+7,639,CostY*16+16+7);
    DrawHdr;                         {4.1.33}
    if AltBView then                 {4.1.74: was player>20}
    begin
      TextAttr:=Yellow;
      WriteXY(StX,StY,'View only');
      TextAttr:=White;
    end
    else if player>20 then           {4.1.74: "n" - the next turn, read only}
    begin
      TextAttr:=Yellow;
      WriteXY(StX,StY,'Next turn: view only');
      TextAttr:=White;
    end;

    WriteXY(EX,PY,'Engines:');
    WriteXY(WX,PY,'Beams:');
    WriteXY(TX,PY,'Tubes:');
    GetShip;
    if clone then
    begin
      WriteResources;
      WriteClone;
      DrawShip;
      build:=No;
      WriteCalculation(last);
    end
    else begin
      WriteAll;
      build:=(lbase^.cHl<>0) and (myrace=ownrace);
      if build then WriteBuild else WriteCalculation(last);
    end;
    case j of
      bldH      : DrawShip;
      bldE      : DrawEng;
      bldW      : DrawBeams;
      bldT      : DrawTorps;
    end;
  end;

{4.1.74: the hull list scrolls when the race has more than 20 hulls (planets.nu)}
procedure HSee;
  var o : int;
  begin
    if AltBView then Exit;
    o:=HOff;
    if bldN[bldH]<=o then o:=bldN[bldH]-1;
    if bldN[bldH]>o+20 then o:=bldN[bldH]-20;
    if o>maxH-20 then o:=maxH-20;
    if o<0 then o:=0;
    if o=HOff then Exit;
    HOff:=o;
    Clear(HX*8,(PY+2)*16,EX*8-10,(PY+22)*16-1);
    DrawHdr;
    WriteAll;
  end;

procedure ShowAllHullfuncs(hull:int);
{$IFDEF VPACC}
  var qr : THullFuncQueryResult;
  begin
    EnumNewShipFunctions(qr, hull);
    if qr.count<>0 then begin
      DisplayHullfuncs(qr,true,lbase^.owner,-1);
      FreeShipFuncQueryResult(qr);
      DrawFirst;
    end;
  end;
{$ELSE}
  begin end;
{$ENDIF}

{4.1.33: Alt-B - one step through the hulls, stops at the ends}
procedure ViewMove (d:int);
  var n,p,o : int;
  begin
    if ViewFull(myrace) then n:=NuRaceHullN[myrace] else n:=maxH;
    p:=ViewOff+bldN[bldH]+d;
    if p>n then p:=n;
    if p<1 then p:=1;
    o:=ViewOff;
    if p<=o then o:=p-1;
    if p>o+20 then o:=p-20;
    if o<>ViewOff then
    begin
      ViewOff:=o; ViewLoad(myrace,o);
      bldN[bldH]:=p-o; GetShip; WriteAll;
    end
    else begin bldN[bldH]:=p-o; GetShip end;
  end;

{4.1.33: keys of Alt-B (race at the top, scrolling) and Alt-B itself}
function HdrKey (k:word) : boolean;
  var ii : int;
  begin
    HdrKey:=False;
    if (k=$3000) and (player<=20) and (not AltBView) and not clone then     { Alt-B in the build screen }
    begin
      HdrKey:=True;
      PretendBuild;
      DrawFirst;
      keyOK:=No;                 { DrawFirst shows the construction or the calculation }
      Exit;
    end;
    if (not AltBView) or (j<>bldH) then Exit;    {4.1.74: was player<=20}
    if hsel then
    begin
      HdrKey:=True;
      case k of
        $4B00,$4D00 :
          begin
            ii:=0;
            repeat
              if k=$4D00 then begin if myrace>=12 then myrace:=1 else inc(myrace) end
                         else begin if myrace<=1 then myrace:=12 else dec(myrace) end;
              inc(ii);
            until (RaceHull[myrace,1]<>0) or ViewFull(myrace) or (ii>12);
            ViewOff:=0;
            ViewLoad(myrace,0);
            maxH:=0;
            while (maxH<20) and (RaceHull[myrace,maxH+1]<>0) do inc(maxH);
            bldN[bldH]:=1;
            DrawFirst;
          end;
        $5000,13 : begin hsel:=No; DrawHdr end;
        $4800    : ;
        else HdrKey:=False;
      end;
      Exit;
    end;
    case k of
      $4800 : begin
                HdrKey:=True;
                if ViewOff+bldN[bldH]<=1 then begin hsel:=Yes; DrawHdr end
                else ViewMove(-1);
              end;
      $5000 : begin HdrKey:=True; ViewMove(1) end;
      $4900 : begin HdrKey:=True; ViewMove(-5) end;
      $5100 : begin HdrKey:=True; ViewMove(5) end;
    end;
  end;

BEGIN
  if (turn<today) or (ltype<>LockP) or (lplan=nil) {or (lbase=nil)} then Exit;
  if NuPlanetoid(lock and LockLo) then Exit; {4.1.1: a mining station has no dock and no tech levels}

  if (lbase=nil) then begin {N pressed -> New Base Simulation }
    mylock := lock and LockLo;
    b0.owner:=player;
    b0.El:=1;b0.Hl:=1;b0.Wl:=1;b0.Tl:=1;b0.fighters:=0;b0.defense:=0;b0.damage:=0;
    b0.fShip:=0;b0.fOp:=0;b0.order:=0;b0.cHl:=0;b0.cEl:=0;b0.cWl:=0;b0.cWn:=0;b0.cTl:=0;b0.cTn:=0;b0.cBn:=0;
    case lplan^.nrace of
      1:  b0.hl:=10;
      7:  b0.wl:=10;
      8:  b0.el:=10;
      9:  b0.Tl:=10;
    end;
    for ii := 1 to 9 do b0.EE[ii]:=0; 
    for ii := 1 to MAX_RH do b0.HH[ii]:=0;     {4.1.74: was 20}
    for ii := 1 to 10 do begin b0.WW[ii]:=0; b0.LL[ii]:=0; b0.TT[ii]:=0; end;
    b0.LL[11]:=0; b0.TT[11]:=0; {4.1.0}
    TTurn^.data^.base[mylock]:=@b0;
    lbase:=TTurn^.data^.base[mylock];
  end
    else mylock := 0;
  
    
  if TrueHullByRace then myrace:=Race[lbase^.owner]
                    else myrace:=lbase^.owner;
  if ForceRace in [1..12] then myrace:=ForceRace;     {4.1.30}
  hsel:=AltBView;                                     {4.1.33: Alt-B starts at the race; 4.1.74: was player>20}
  if AltBView then ViewLoad(myrace,ViewOff) else ViewOff:=0;
  RWM:=RWMode and (lbase^.owner=player);
  RWM0:=RWM; ownrace:=myrace; ownH:=1;
  baseid:=lock and LockLo;
  if (mylock=0) then if RWM then LoadBDis(baseid,b0);
  clone:=(ch=ord('c')) and (cloneID<>0);
  if clone then clship:=TTurn^.data^.ship[cloneID];
  bldA[bldW]:=Yes;
  bldA[bldT]:=Yes;
  maxH:=0;
  while (maxH<IIF(AltBView,20,MAX_RH)) and (RaceHull[myrace,maxH+1]<>0) do inc(maxH);   {4.1.74: up to MAX_RH}
  if bldN[bldH]>maxH then bldN[bldH]:=1;
  HOff:=0;                                            {4.1.74}
  if (not AltBView) and (bldN[bldH]>20) then HOff:=bldN[bldH]-20;
  inc(BBDepth);                                       {4.1.33}
  if (turn<=today) and (BBDepth=1) then
  begin
    UnlockReservedMemory(ReservedMemory);
    TCombatInit(No);
    MouseOff;
  end;
  MouseDisabled:=True;
  mx:=MouseX; my:=MouseY;
  helpscr:=3;
  j:=bldH;
  
  if (mylock>0) then begin {Pretend Base}
    PretendHost;
    TTurn^.data^.base[mylock]:=nil;
    lbase:=nil;
    force:=mylock or LockP; ForceKey:=13; lock:=0;   {4.1.80: was 'and' - the planet was lost}
  end else begin {Build Base}
    DrawFirst;
    repeat
      if not clone then
      begin
        WriteCur(j,Yes,IIF(hsel and (j=bldH),White,LightGreen),Yes);   {4.1.33}
        WriteCost;
      end;
      if AltBView then               {4.1.33: Alt-B - blinking arrows at the top; 4.1.74: was player>20}
        repeat
          if hsel then ArrowBlink(HX*8+(Length(RaceShortById(myrace))+1)*8,PY*16+4)
                  else UpDownBlink(HX*8+17*8,PY*16+4);
        until KeyPressed;
      chh:=ReadKey;
      if not clone then
      begin
        WriteCur(j,No,0,j<>bldH);
        keyOK:=Yes;
        if HdrKey(chh) then           {4.1.33}
        else
        case chh of
{up,dn} $4800,$5000,$4900,$5100 :
{pgup,pgdn}       begin
                    if ADDON.NU then ii:=IIF(j=bldH,maxH,IIF(j=bldE,9,IIF(j=bldT,IIF(NuQuantumShown(lbase),11,10),10))) {4.1.0: Quantum launchers; 4.1.11}
					else ii:=IIF(j=bldH,maxH,IIF(j=bldE,9,10));
                    kk:=IIF(chh<$5000,-1,1);
                    jj:=IIF(Hi(chh) and 1=0,1,5)*kk;
                    nn:=bldN[j]+jj;               {4.1.75: in int, bldN is a byte (up to 255 hulls)}
                    if (nn<=0) or (nn>ii) then dec(nn,ii*kk);
                    if (nn<1) or (nn>ii) then nn:=IIF(kk<0,ii,1);
                    bldN[j]:=nn;
                    if j=bldH then begin HSee; GetShip end;   {4.1.74: HSee}
                  end;
{lt,rt} $4B00,$4D00     :
                  begin
                    WriteCur(j,Yes,Yellow,No);
                    repeat
                      if chh=$4B00 then j:=bldType(IIF(j=bldH,byte(bldT),byte(pred(j))))
                                   else j:=bldType(IIF(j=bldT,byte(bldH),byte(succ(j))));
                    until bldA[j];
                    case j of
                      bldH      : DrawShip;
                      bldE      : DrawEng;
                      bldW      : DrawBeams;
                      bldT      : DrawTorps;
                    end;
                  end;
        ord('b'): if (j=bldH) and (bldA[bldW]) then
                    blW:=GetBldVal(blW,Hulls[RaceHull[myrace,bldN[bldH]]].weapons,ShX+15*8,ShY+3*10);
        ord('t'): if (j=bldH) and (bldA[bldT]) then
                    blT:=GetBldVal(blT,Hulls[RaceHull[myrace,bldN[bldH]]].launchers,ShX+15*8,ShY+4*10);
        ord('+'): if RWM and BuildPart(1) then WriteAll;
        ord('-'): if RWM and BuildPart(-1) then WriteAll;
{F1}    $3B00   : begin
                    if BadVideoOrMouse then PortRestoreCrtMode;
                    if customBGI then PortSetGraphMode(bgiMode)
                    else PortSetGraphMode(VGAHi);
                    Help;
                    DrawFirst;
                  end;
{_u}    ord('U'): begin ShowUpgradeCosts:=not ShowUpgradeCosts; WriteAll; end;
{n}     ord('n'): if (turn=today) and (not AltBView) then   {4.1.74: not in the Alt-B view}
          begin
            PretendHost;
            DrawFirst;
          end;
{_q}    ord('Q'),
{_f}    ord('F'): ShowAllHullfuncs(RaceHull[myrace,bldN[bldH]]);
        else
          begin
            keyOK:=No;
            if FnHelpKey(chh) then DrawFirst;      {4.1.52: help of an ability}
          end;
      end;
      if keyOK then WriteCalculation(last);
    end;
    if RWM and (chh=ord('s')) and ShowUpgradeCosts then
      if build then CancelBuild
               else if can and BuildShip then WriteAll;
    until chh=27;
    end;
  
  ViewRestore;                               {4.1.31}
  dec(BBDepth);                              {4.1.33}
  {valid for Build and Pretend Build}
  if (turn<=today) and (BBDepth=0) then
  begin
    TCombatFinish;
    LockReservedMemory;
    if BadVideoOrMouse then PortRestoreCrtMode;
    if not useSVGA then
      if customBGI then PortSetGraphMode(bgiMode)
      else PortSetGraphMode(VGAHi);
    DrawRightScreen;
    helpscr:=0;
    MoveMouseTo(mx,my);
    MouseDisabled:=False;
    MouseOn;
    ResetMouse;
    if (lock<>0) and (mylock=0) then begin force:=lock; ForceKey:=13 end;
    if (mylock=0) then ch:=2
                  else ch:=3;                { redraw map }
  end;
END;

procedure PretendBase;
begin
  BaseBuild;
end;

Procedure PretendBuild;
var
   TempPlanet: PRec;
   TempBase  : BRec;
   templplan : pptr;
   templbase : bptr;

   templtype : int;
   tempturn  : int;
   tempCloneID :int;
   tempplayer  :int;
   tempbldN  : array [bldType] of byte;
   tempShowUpgradeCosts : boolean;
   tempSWPlan: Boolean;

   maxH : int;
   HullFound: Boolean;
   HullRace : int;
   i,jj : int;
   tempplayer0 : int;
   tempAltB : boolean;   {4.1.74}

function RaceLine (r:int) : string;    {4.1.30: "Lizards  - player 3, 7"}
  var p : int;
      t : string;
  begin
    t:='';
    for p:=1 to 11 do
      if Race[p]=r then begin if t<>'' then t:=t+', '; t:=t+NStr0(p) end;
    t:=RaceShortById(r)+'            ';
    t:=Copy(t,1,12);
    for p:=1 to 11 do
      if Race[p]=r then
      begin
        if Pos('pl.',t)=0 then t:=t+'- pl. ' else t:=t+', ';
        t:=t+NStr0(p);
      end;
    RaceLine:=Copy(t+'                              ',1,30);
  end;

function ChooseOneRace : int;
const
        MsgX    = 1;
        MsgY    = 6;
        KeyY    = (MsgY+20)*16+10;

 var    i,i0,im : byte;
        ch      : word;

  begin
    Clear(0,0,479,479);

{    Clear(MsgX*8,MsgY*16,(MsgX+40)*8-1,(MsgY+20)*16-1);
    Clear(MsgX*8,KeyY,(MsgX+40)*8-1,KeyY+8+7);}

    TextAttr:=cMsg;
    WriteXY(MsgX+4,MsgY,'Select race to show ships:');
    WriteXY(MsgX+4,MsgY+17,'    Enter to finish selection');
    WriteXY(MsgX+4,MsgY+18,'    Esc to cancel');
    TextAttr:=White;
    WriteXY(MsgX+8,MsgY+17,'Enter');
    WriteXY(MsgX+8,MsgY+18,'Esc');

    im:=11;
    if RaceHull[12,1]<>0 then im:=12;          {4.1.30: races, not player slots}
    for i:=1 to im do
    begin
      TextAttr:=IIF(No,Yellow,DarkGray);
      WriteXY(MsgX+6,MsgY+1+i,RaceLine(i));
    end;
    i:=1;
    ChooseOneRace:=i;
    repeat
      TextAttr:=IIF(Yes,Yellow,DarkGray);
      WriteXY(MsgX+6,MsgY+1+i,RaceLine(i));
      ch:=ReadKey;
      TextAttr:=IIF(No,Yellow,DarkGray);
      WriteXY(MsgX+6,MsgY+1+i,RaceLine(i));

      case ch of
        $4800   : i:=IIF(i=1,im,i-1);
        $5000   : i:=IIF(i=im,1,i+1);
        13      : ChooseOneRace := i;
        27      : ChooseOneRace := 0;
      end;
    until ch in [13,27];
  end;


begin

   tempbldN[bldH] := bldN[bldH];
   tempbldN[bldE] := bldN[bldE];
   tempbldN[bldW] := bldN[bldW];
   tempbldN[bldT] := bldN[bldT];

   tempplayer0 := IIF(player>20,player-20,player);    {4.1.33}
   {find owner}
   HullFound := False;
   if (ltype=LockS) then
          begin
            if (lship^.hull<>-1) then
             begin
              {find if this hull belongs to player}
              maxH :=0;
              HullFound := False;
              jj:=IIF(TrueHullByRace and (lship^.owner in [1..11]),Race[lship^.owner],lship^.owner);   {4.1.30}
              i:=ViewFind(jj,lship^.hull);                      {4.1.33: all hulls of the race}
              if i>0 then
                 begin
                   ViewOff:=0;
                   if ViewFull(jj) and (i>20) then ViewOff:=i-20;
                   i:=i-ViewOff;
                   HullFound := True;
                   HullRace  := jj;
                   bldN[bldH]:= i;
                   if (lship^.El>=1)and(lship^.El<=9)  then bldN[bldE]:=lship^.El
                                                       else bldN[bldE]:=1;
                   if (lship^.Wl>=1)and(lship^.Wl<=10) then bldN[bldW]:=lship^.Wl
                                                       else bldN[bldW]:=1;
                   if (lship^.Tl>=1)and(lship^.Tl<=IIF(ADDON.NU,11,10)) then bldN[bldT]:=lship^.Tl
                                                       else bldN[bldT]:=1;
                 end;
             end;

            if (HullFound = False) then
            begin
              for jj:= 1 to 12 do
              if not HullFound then
              begin
                i:=ViewFind(jj,lship^.hull);                    {4.1.33}
                if i>0 then
                    begin
                      ViewOff:=0;
                      if ViewFull(jj) and (i>20) then ViewOff:=i-20;
                      i:=i-ViewOff;
                      HullFound := True;
                      HullRace  := jj;
                      bldN[bldH]:= i;
                      if (lship^.El>=1)and(lship^.El<=9)  then bldN[bldE]:=lship^.El
                                                          else bldN[bldE]:=1;
                      if (lship^.Wl>=1)and(lship^.Wl<=10) then bldN[bldW]:=lship^.Wl
                                                          else bldN[bldW]:=1;
                      if (lship^.Tl>=1)and(lship^.Tl<=IIF(ADDON.NU,11,10)) then bldN[bldT]:=lship^.Tl
                                                          else bldN[bldT]:=1;
                    end;
              end;
            end;
          end;
   {choose race}

   if not HullFound then              {4.1.33: no race list - the own race, changed at the top}
   begin
     HullRace := IIF(TrueHullByRace and (tempplayer0 in [1..11]),Race[tempplayer0],tempplayer0);
     ViewOff := 0;
     HullFound := True;
     bldN[bldH]:=1;
     bldN[bldE]:=9;
     bldN[bldW]:=1;
     bldN[bldT]:=1;
   end;

   {store values}
   templtype := ltype;
   tempturn  := turn;
   tempplayer := player;
   tempCloneID := CloneID;
   templplan := lplan;
   templbase := lbase;
   tempShowUpgradeCosts := ShowUpgradeCosts;
   tempSWPlan := SWPlan;

   {make proxy planet}
   ShowUpgradeCosts := No;
   ltype     := LockP;
   turn      := today;
   CloneID   := 0;           {no cloning}
   player    := player+20; {make read only mode, Changed by Quapla: was := 20}
   lplan     := @TempPlanet;
   lbase     := @TempBase;
   lbase^.owner := HullRace;
   lbase^.El    := 1;
   lbase^.Hl    := 1;
   lbase^.Wl    := 1;
   lbase^.Tl    := 1;
   for i:=1 to 9 do lbase^.EE[i]:=0;
   for i:=1 to MAX_RH do lbase^.HH[i]:=0;   {4.1.74: was 20}
   for i:=1 to 10 do lbase^.WW[i]:=0;
   for i:=1 to 11 do lbase^.LL[i]:=0; {4.1.0}
   for i:=1 to 11 do lbase^.TT[i]:=0;
   lbase^.cHl := 0;
   lbase^.cEl := 0;
   lbase^.cWl := 0;
   lbase^.cWn := 0;
   lbase^.cTl := 0;
   lbase^.cTn := 0;
   lbase^.cBn := 0;

   lplan^.T     := 100000;
   lplan^.D     := 100000;
   lplan^.M     := 100000;
   lplan^.funds := 1000000;
   lplan^.supplies := 0;

   {proxy build}
   SWPlan := No;
   ShowAviableRes := No;
   ForceRace:=HullRace;              {4.1.30: HullRace is a race now}
   tempAltB:=AltBView; AltBView:=Yes;   {4.1.74}
   if (HullFound) then  BaseBuild;
   AltBView:=tempAltB;
   ForceRace:=0;
   ch:=0;                            {4.1.31: BaseBuild leaves 2 (redraw) - that is Ctrl-B, the Borgculator}
   ShowAviableRes := Yes;
   SWPlan := tempSWPlan;

   {restore old values}
   ltype := templtype;
   turn  := tempturn;
   player := tempplayer;
   CloneID := tempCloneID;
   lplan := templplan;
   lbase := templbase;
   ShowUpgradeCosts := tempShowUpgradeCosts;

   bldN[bldH] := tempbldN[bldH];
   bldN[bldE] := tempbldN[bldE];
   bldN[bldW] := tempbldN[bldW];
   bldN[bldT] := tempbldN[bldT];

end;

{ 4.1.82: was inside of TowPhase }
  function CanTow (h:sptr) : boolean;                     { also: can resist }
    begin
      CanTow:=No;
      if (h^.hull<1) or (h^.hull>NUM_HULLS) then Exit;
      if Hulls[h^.hull].engines>1 then CanTow:=Yes
      else if not Addon.NU then
        CanTow:=OneEngineTow or (PHOST and IsShipFunc3(h^,SPC_Tow,-1,-1));
    end;

  function AllyShips (o,t:int) : boolean;                 { PHost: o offers t the ship level }
    begin
      AllyShips:=No;
      if (o<1) or (o>NUM_RACES) or (t<1) or (t>NUM_RACES) then Exit;
      AllyShips:=(o=t) or (alliance[0,o,t]>=2) or ((alliance[0,o,t]=1) and (alliance[0,t,o]>0));
    end;

  { PHost: the ship e does not resist the tower h, whatever its data are }
  function Cooperates (h,e:sptr) : boolean;
    var n : int;
    begin
      Cooperates:=No;
      if not PHOST or Addon.NU then Exit;
      n:=TowedShipsCooperate;
      if n=255 then if (PHOSTver='') or (PHOSTver>='4.0e') then n:=1 else n:=0;
      Cooperates:=((n>=1) and (h^.owner=e^.owner)) or ((n=2) and AllyShips(e^.owner,h^.owner));
    end;

function ShipDataKnown (h:sptr) : boolean;             { as RunHost asks for its GoodShips }
  begin
    with h^ do
      ShipDataKnown:=(hull<>-1) and (mission<>-1) and (fuel<>-1) and (mass<>-1) and (warp<>-1) and
                     (El<>-1) and (Wl<>-1) and (Tl<>-1) and (T<>-1) and (D<>-1) and (M<>-1);
  end;

function TowAssumed (h,e:sptr) : boolean;              { used by RunHost and by the ship screen }
  begin
    TowAssumed:=No;
    if (h=nil) or (e=nil) then Exit;
    if ShipDataKnown(e) or Cooperates(h,e) then Exit;
    TowAssumed:=Yes;
    if PHOST and not Addon.NU and AllowAlternativeTowing then Exit;
    if (e^.hull>=1) and (e^.hull<=NUM_HULLS) then TowAssumed:=CanTow(e);
  end;

{  Below procedure is for forecasting next turn     minerals on given base/planet.
  A lot of host actions have to be done.}
  
procedure RunHost(number :word; TempShipsPtr: stptr);
var
   TempShips: shipTable;
   GoodShips: GoodShipsPtr; {Ship that will be processed}
   TowedBy  : TowedByPtr;
   c        : byte;
   maxH : int;
   HullFound_: Boolean;
   HullRace : int;
   k,i,jj,mkt : int;
   Rt,Rd,Rm,Rcash,RSup: long;
   targetfighters,x,y,hn : word;
   CloneCost_ : double;

   supprod,HissHChange,alch,alch_rest: long;
   rE,rW,rL     : int;      {4.1.56: parts the new ship takes before the super refit}
   h            : sptr;

   xx,yy,fc,fa  : int;
   fh1          : sptr;
   cost         : TFullPrice;

{
     DONE as listed by Donovan: (THOST)
      0. -> DONE Auxhost1 - Addon Teleport
      1. -> DONE Lady Royale generates MCs
          - Rob (only for ships)
      1b -> DONE -Hiss
      3. -> DONE -Build fighters (incl. 'lfm')
      2. -> DONE -Repair Self (Borg)
      4. -> DONE Cargo drop (ship - planet)
      4a. -> DONE Transfers (ship to foreign ship) (only for ships)
      4b. to be DONE Beam transfer fcodes (by ID) (only for ships)
          - including give ships (gsX) (only for ships)
      Planets beam up money ("bum") (need to do)
      4d. Gather missions 
      5. -> DONE Alchemy
      6. -> DONE Lay mines
         -> DONE Lay web mines
      Mine sweep/scoop (only for ships, scoop to be done)
          - Web drain (only for ships)
      6a. -> DONE Starbases fix or recycle ships
      7. -> Clone ships
          - Super refit (only for ships)
          - Force a surrender at starbase (only for ships)
      7aa -> DONE Mass check, repair & mkt
      7a. -> DONE Towing ships move
      Cobol Ramscoop makes fuel(only for ships, maybe to be done for towing/moving)
      7a. -> DONE Most ships move (Incl. HYP)
      Cobol Ramscoop makes fuel (only for ships see above)
      DONE? Intercepting ships move
      Cobol Ramscoop makes fuel (only for ships see above)
      7.  -> DONE later Glory device ships detonate
      7a -> DONE Firecloud chunnel
      8. --> Done Starbase Primary Orders
      8a. -> Done Starbases build 'free' fighters
      9. -> DONE Starbases dump parts (dmp)
      11. -> DONE Mass check, repair & mkt
          - New natives appear (cant simulate that *g)
      12. -> DONE Colonise ships
      12a. -> DONE Glory device ships detonate
      12  -> DONE before Mass check, repair & mkt
          - Ship vs. ship combat (only for ships)
          - Borg gather debris (only for ships)
      12b -> DONE Terraforming  (all formulas only valid for THost not for PHost)
      13. -> DONE Structure decay
      13a. ->DONE Fascists Pillage planets
      13a. ->DONE Rebel Ground Attack
      14. -> DONE Happiness change computed
          -> Unity-Addon: DA? can add Supps  (Quapla)
      15. -> Done Supplies produced (inc Bovinoids)
      16. -> Done Taxes produce MCs (if HP > 30)
      17. -> DONE Borg assimilate natives
      17. -> DONE Population growth (if HP > 69)
      17. -> DONE Overpopulation dies/eats supplies
      17. -> DONE Amorphous worms eat clans
      17. -> DONE Riots
      17. -> DONE Civil wars
      18. -> DONE Mines produce minerals
      Trans-uranium mutation (need to do?)
      (extract from Donovan's VGA Planets Helppages)

     INFO:
           fighters and torpedos are not converted into
           materials when colonize or recycle.
            
     NOT DONE :
            Give ship (Need to be done?)
            Fed Super Refit (What does this change?)
            mine scoop 
            PHost formulas
            Implement universal usage
   }
   
   {
   Here are all the stages of phase 2, in order of execution, with links to their descriptions:
    (PHOST)
     1    TransferOwner
     2    LargeMeteors
     3    MeteorShowers
     4    AntiCloak_1
     5    DeluxeSuperSpy
     6    NewNativesAppear
     7    RobMission
     8    GamblingShips
     9    CargoDump
    10    CargoTransfer
    11    TrimShipCargo
    12    CrewExchange
    13    Training
    14    BeamTransfers
    15    GatherMission
    16    BeamUpCredits
    17    MinefieldDecay
    18    MineLaying
    19    MinesDestroyMines
    20    MineSweeping
    21    MinefieldScan
    22    Old position of WormholeScan (until v4.0d)
    23    WebDraining
    24    MoveIonStorms
    25    IonStormEffects
    26    NewIonStorms
    27    IonStormReports
    28    SpecialMissions_1 (Super Refit, Hiss, Self Repair)
    29    BuildFighters
    30    BuildTorpedoes
    31    Alchemy
    32    ShipBuildOrders
    33    ShipBuilding_1
    34    DumpOldBaseParts
    35    BaseMissions_1 (Fix/Recycle, Maximize Defense, Load Torps, Force Surrender)
    36    SupplyRepair_1
    37    BoardingParties
    38    FreeFighters
    39    TowResolution
    40    Movement
    41    GloryDevices
    42    Chunneling
    43    AntiCloak_2
    44    ColonizeMission
    45    SupplyRepair_2
    46    BaseMissions_2 (Refuel, Repair base, Unload)
    47    Combat
    48    SupplyRepair_3
    49    Terraforming
    50    WormholeScan
    51    SensorSweep
    52    SpecialMissions_2 (Pillage, RGA, Dark Sense)
    53    PlanetaryProduction
    54    PlanetaryHappiness
    55    PlanetaryTaxation
    56    PlanetaryGrowth
    57    PlanetaryLosses (Overpopulation dies, riots, structure decay)
    58    ShipBuilding_2
    59    Assimilation
    60    SuperSpyMission
    61    ShipExploration
    62    Experience
}

{taken from vpa2.pas}
function _UnderTow (id:int) : int;       { tower's id or 0 }
  var   i       : int;
        h1      : sptr;
  begin
    _UnderTow:=0;
    for i:=1 to NUM_SHIPS do
    begin
      h1:=TempShips[i];
      if (h1<>nil) and (h1^.when=turn) and
         (h1^.mission=7) and (h1^.tow_ship=id) then
        begin _UnderTow:=i; Exit end;
    end;
  end;



{4.1.79: the intercept phase: after all other ships, each to the place where its target is now.
  PHost and planets.nu with chainedintercept: the target moves first; planets.nu without it: by
  ship number.  A ring of interceptors keeps the waypoints it has.
  The chain order is derived from PCC2ng game/map/movementpredictor.cpp
  (C) Stefan Reuther & contributors, PCC II License Terms (LICENSE-PCC2.txt) }
procedure SimIntercept;
var
        i,j,q   : int;
        chain   : boolean;
        wait    : array [1..NUM_SHIPS] of boolean;
begin
    if Addon.NU then chain:=NuSetOn('chainedintercept') else chain:=PHOST;
    for i:=1 to NUM_SHIPS do
      wait[i]:=(SimInt[i]>0) and GoodShips^[i] and (TowedBy^[i]=0);
    repeat
      q:=0;
      for i:=1 to NUM_SHIPS do
        if wait[i] then
        begin
          j:=SimInt[i];
          if SimAim[i] or (TowedBy^[j]<>0) then           {4.1.81: a towed target, foreign too, is at the tower's place}
          begin
            if chain and wait[j] then Continue;
            TempShips[i]^.wx:=TempShips[j]^.x-TempShips[i]^.x;
            TempShips[i]^.wy:=TempShips[j]^.y-TempShips[i]^.y;
          end;
          CalcMove(TempShips[i]^,nil,Yes);
          wait[i]:=No;
          inc(q);
        end;
    until q=0;
    for i:=1 to NUM_SHIPS do
      if wait[i] then CalcMove(TempShips[i]^,nil,Yes);
end;

{4.1.81: the tow phase.  Before: every tow of a ship with all data known held, the foreign ones never.
  planets.nu and THost: the towers one after the other by ship number.  PHost: conflicts first (broken
  tows, several towers, chains and rings), then the moves.  A tower that fails moves on alone, without
  the foreign mass.  The place of the ship to tow is enough; what is not known of it: the tow holds.}
procedure TowPhase;
var
        i,j,k,c   : int;
        nufree    : boolean;                              { planets.nu game without fuel }
        act,done  : array [1..NUM_SHIPS] of boolean;
        str_      : array [1..NUM_SHIPS] of double;       { PHost: strength of the tower }
        found     : boolean;
        fm        : SRec;

  function Grav (h:sptr) : int;
    begin
      if IsShipFunc(h^,hfGravitonic) then Grav:=2 else Grav:=1;
    end;

  function Way (dx,dy:int) : double;
    begin
      Way:=Sqrt(Sqr(1.0*dx)+Sqr(1.0*dy));
    end;

  { the ship to tow for the mass: of a partly known one only what is seen, no alchemy and the like }
  function Load (j:int) : sptr;
    begin
      Load:=TempShips[j];
      if GoodShips^[j] then Exit;
      fm:=TempShips[j]^;
      fm.fcode:='NAL'; fm.mission:=0; fm.T:=0; fm.D:=0; fm.M:=0; fm.Sup:=0; fm.damage:=0; fm.launchers:=0; fm.bays:=0;
      Load:=@fm;
    end;

  { PHost: strength of tower h with the mass of the towed ship e, or (e=nil) resistance of h }
  function Strength (h,e:sptr) : double;
    var c : SRec;
        d : double;
        n,o : int;
    begin
      Strength:=0;
      if (h^.fuel<=0) or (h^.El<1) or (h^.El>9) or (h^.hull<1) or (h^.hull>NUM_HULLS) then Exit;
      c:=h^;
      if e=nil then begin if c.mission=7 then c.tow_ship:=0 end;
      CalcMove(c,e,Yes);                                  { waypoint, warp and fuel limit the way }
      if (h^.fcode='HYP') and (c.fcode='hyp') then d:=350
      else d:=Way(h^.wx-c.wx,h^.wy-c.wy);
      n:=Hulls[h^.hull].engines*Grav(h);
      if IsShipFunc3(h^,SPC_Level2Tow,-1,-1) then inc(n,2);
      o:=Min(Max(h^.owner,1),11);
      Strength:=Sqr(1.0*Engines[h^.El].tech)*n*h^.warp*TowStrengthEngineScale[o]+d*TowStrengthDistanceScale[o];
    end;

  { does the ship e resist the tower h: trHold, trAssume, trWarp, trStrong }
  function Resist (id,ie:int; both:boolean) : int;
    var h,e : sptr;
        w   : int;
        r,d : double;
    begin
      Resist:=trHold;
      h:=TempShips[id]; e:=TempShips[ie];
      if Cooperates(h,e) then Exit;                       {4.1.82}
      if not GoodShips^[ie] then
      begin
        if TowAssumed(h,e) then Resist:=trAssume;
        Exit;
      end;
      if PHOST and not Addon.NU then
      begin
        if AllowAlternativeTowing then
        begin
          r:=Strength(e,nil);
          if r<str_[id]-0.001 then Exit;
          if r<=str_[id]+0.001 then                       { equal: experience, since 4.0j }
            if ((PHOSTver<>'') and (PHOSTver<'4.0j')) or (ShipExperience(id)>ShipExperience(ie)) then Exit;
          Resist:=trStrong;
          Exit;
        end;
      end;
      if (e^.hull>=1) and (e^.hull<=NUM_HULLS) then if not CanTow(e) then Exit;
      w:=h^.warp;
      if not (both and (id>ie)) then w:=w*Grav(h);        { PHost: both tow each other: only the lower number }
      d:=Way(e^.wx,e^.wy);
      if SimRun and (SimInt[ie]>0) then d:=Way(SimWx[ie],SimWy[ie]);
      if (e^.warp>=w) and (d>long(e^.warp)*e^.warp) and ((e^.fuel>=25) or nufree) then Resist:=trWarp;
    end;

  { can the tower i try at all: trHold or why not }
  function Try_ (i,j:int) : int;
    var h,e : sptr;
        n   : int;
    begin
      h:=TempShips[i]; e:=TempShips[j];
      Try_:=trHold;
      if (h^.fuel<=0) and not nufree then Try_:=trFuel
      else if not CanTow(h) then Try_:=trEngine
      else if TowedBy^[i]<>0 then Try_:=trSelf
      else if (e^.when<>turn) or (e^.x<>h^.x) or (e^.y<>h^.y) then Try_:=IIF(TowedBy^[j]<>0,trLost,trHere)
      else if Addon.NU then
      begin
        n:=NuHullOf(Max(e^.hull,0));
        if (n=108) or (n=205) or ((n=115) and (e^.mass>=5000)) then Try_:=trHull;
      end
      else begin
        if HyperDrive and (h^.fcode='HYP') and (h^.fuel>=50) and (h^.warp>0) and (Way(h^.wx,h^.wy)>0) and
           IsShipFunc(h^,hfHyperDrive) then Try_:=trHyp;
        if PHOST and not AllowTowCloakedShips and GoodShips^[j] and not AllyShips(e^.owner,h^.owner) then
          if ShipIsCloaking(e^.owner,e^.mission) and IsShipFunc3(e^,SPC_Cloak,SPC_HardenedCloak,-1) then Try_:=trCloak;
      end;
    end;

  { planets.nu: a tow stops one step before a debris disk or a star cluster (client MoveShip) }
  procedure NuStop (id,x0,y0,wx0,wy0:int);
    var h : sptr;
        dx,dy,ma,mi,n,m,k,p,q,px,py,lx,ly,wh : int;
        xmaj : boolean;
    begin
      h:=TempShips[id];
      dx:=wx0-h^.wx; dy:=wy0-h^.wy;                       { the move without the gravity well }
      if (dx=0) and (dy=0) then Exit;
      xmaj:=Abs(dx)>Abs(dy);
      ma:=Max(Abs(dx),Abs(dy)); mi:=Min(Abs(dx),Abs(dy));
      lx:=0; ly:=0;
      for n:=1 to ma do
      begin
        m:=Trunc(n*(mi/ma)+0.5);
        if xmaj then begin p:=n; q:=m end else begin p:=m; q:=n end;
        if dx<0 then p:=-p;
        if dy<0 then q:=-q;
        px:=x0+p; py:=y0+q;
        wh:=0;
        for k:=1 to Min(NUM_PLANETS,NuMaxPlan) do
          if NuDebris[k]>1 then
            if (TTurn^.data^.xyplan[k,1]>0) and
               (Way(px-TTurn^.data^.xyplan[k,1],py-TTurn^.data^.xyplan[k,2])<=NuDebris[k]) then begin wh:=1; Break end;
        if wh=0 then
          for k:=1 to NuStN do
            if NuSt[k].kind=stStar then
              if Way(px-NuSt[k].x,py-NuSt[k].y)<=NuSt[k].r1 then begin wh:=2; Break end;
        if wh<>0 then
        begin
          TowStop[id]:=wh;
          h^.x:=x0+lx; h^.y:=y0+ly;
          h^.wx:=wx0-lx; h^.wy:=wy0-ly;
          if (h^.warp>1) and ((lx<>0) or (ly<>0)) then
          begin
            Location(h^.x,h^.y);
            h^.x:=LocationX; h^.y:=LocationY;
          end;
          Exit;
        end;
        lx:=p; ly:=q;
      end;
    end;

  { the tower i moves with j }
  procedure TowThem (i,j:int; c:int);
    var h,e : sptr;
        x0,y0,wx0,wy0,ex,ey,n : int;
        fc  : fcstr;
        d,m : double;
    begin
      h:=TempShips[i]; e:=TempShips[j];
      x0:=h^.x; y0:=h^.y; wx0:=h^.wx; wy0:=h^.wy;
      fc:=h^.fcode;
      if Addon.NU then
      begin
        if h^.fcode='HYP' then h^.fcode:='hyp';           { the client tows, it does not jump }
        n:=NuHullOf(Max(e^.hull,0));
        if (n>=171) and (n<=173) and (h^.warp>3) then h^.warp:=3;      { trade station }
      end;
      CalcMove(h^,Load(j),Yes);
      h^.fcode:=fc;
      if Addon.NU then NuStop(i,x0,y0,wx0,wy0);
      TowedBy^[j]:=i;
      TowRes[i]:=c;
      ex:=e^.x+e^.wx; ey:=e^.y+e^.wy;
      e^.x:=h^.x; e^.y:=h^.y;
      if e^.mission=7 then e^.tow_ship:=0;
      if PHOST and not Addon.NU and TowedShipsBreakFree and GoodShips^[j] and (h^.fuel<=0) and
         ((h^.wx<>0) or (h^.wy<>0)) and (e^.warp>0) and ((e^.wx<>0) or (e^.wy<>0)) then
      begin       { PHost: the tower has no fuel left: the other one flies the rest of the turn }
        m:=Min(long(h^.warp)*h^.warp*Grav(h),Trunc(Way(wx0,wy0)));
        d:=Way(wx0-h^.wx,wy0-h^.wy);
        if m>=1 then d:=1.0-d/m else d:=0;                { the part left }
        e^.wx:=ex-e^.x; e^.wy:=ey-e^.y;
        m:=Way(e^.wx,e^.wy);
        d:=d*Min(long(e^.warp)*e^.warp*Grav(e),Trunc(m));
        if d>=1 then
        begin
          TowRes[i]:=trFree;
          e^.wx:=Round(e^.wx*d/m); e^.wy:=Round(e^.wy*d/m);
          CalcMove(e^,nil,Yes);
          e^.wx:=ex-e^.x; e^.wy:=ey-e^.y;
          Exit;
        end;
      end;
      e^.warp:=0;                                         { all hosts: speed 0, waypoint = place }
      if (e^.mission<>-1) or GoodShips^[j] then begin e^.wx:=0; e^.wy:=0 end;
      if Addon.NU and GoodShips^[j] and ((e^.mission=8) or (e^.mission=21)) then e^.intr_ship:=0;
    end;

  function Better (a,b:int) : boolean;                    { PHost: tower a before tower b }
    var la,lb : boolean;
    begin
      if AllowAlternativeTowing then
      begin
        if Abs(str_[a]-str_[b])>0.001 then begin Better:=str_[a]>str_[b]; Exit end;
      end
      else begin
        la:=IsShipFunc3(TempShips[a]^,SPC_Level2Tow,-1,-1);
        lb:=IsShipFunc3(TempShips[b]^,SPC_Level2Tow,-1,-1);
        if la<>lb then begin Better:=la; Exit end;
      end;
      Better:=a<b;
    end;

begin
    nufree:=Addon.NU and NuSetOn('unlimitedfuel');
    for i:=1 to NUM_SHIPS do
    begin
      TowedBy^[i]:=0; TowRes[i]:=trNone; TowTgt[i]:=0; TowStop[i]:=0; act[i]:=No; done[i]:=No; str_[i]:=0;
      if GoodShips^[i] then
        with TempShips[i]^ do
          if mission=7 then
          begin
            if (tow_ship<1) or (tow_ship>NUM_SHIPS) or (tow_ship=i) then tow_ship:=0
            else if TempShips[tow_ship]=nil then begin TowTgt[i]:=tow_ship; TowRes[i]:=trHere; tow_ship:=0 end
            else TowTgt[i]:=tow_ship;
          end;
    end;
    if not PHOST or Addon.NU then
    begin
      for i:=1 to NUM_SHIPS do
        if (TowTgt[i]<>0) and (TowRes[i]=trNone) then
        begin
          j:=TowTgt[i];
          c:=Try_(i,j);
          if c=trHold then c:=Resist(i,j,No);
          if c<=trAssume then TowThem(i,j,c)
          else begin TowRes[i]:=c; TempShips[i]^.tow_ship:=0 end;
        end;
      Exit;
    end;
    { PHost }
    for i:=1 to NUM_SHIPS do
      if (TowTgt[i]<>0) and (TowRes[i]=trNone) then
      begin
        j:=TowTgt[i];
        TowRes[i]:=Try_(i,j);
        act[i]:=TowRes[i]=trHold;
        if act[i] and AllowAlternativeTowing then str_[i]:=Strength(TempShips[i],Load(j));
      end;
    for i:=1 to NUM_SHIPS do                              { broken tows }
      if act[i] then done[i]:=(TowTgt[TowTgt[i]]=i) and act[TowTgt[i]];
    for i:=1 to NUM_SHIPS do
      if act[i] then
      begin
        TowRes[i]:=Resist(i,TowTgt[i],done[i]);
        act[i]:=TowRes[i]<=trAssume;
        done[i]:=No;
      end;
    for i:=1 to NUM_SHIPS do                              { several towers; TowedBy = the best one }
      if act[i] then
      begin
        j:=TowTgt[i]; k:=TowedBy^[j];
        if k=0 then TowedBy^[j]:=i
        else if Better(i,k) then begin act[k]:=No; TowRes[k]:=trLost; TowedBy^[j]:=i end
        else begin act[i]:=No; TowRes[i]:=trLost end;
      end;
    repeat                                                { chains from their first ship on, then rings }
      found:=No; k:=0;
      for i:=1 to NUM_SHIPS do
        if act[i] and not done[i] then
          if TowedBy^[i]=0 then
          begin
            done[i]:=Yes; found:=Yes;
            j:=TowTgt[i];
            if act[j] then begin act[j]:=No; TowRes[j]:=trSelf; TowedBy^[TowTgt[j]]:=0 end;
          end
          else if k=0 then k:=i
          else if Better(i,k) then k:=i;
      if not found and (k<>0) then
      begin
        found:=Yes;
        j:=TowedBy^[k];                                   { its own tower fails }
        act[j]:=No; TowRes[j]:=trLoop; TowedBy^[k]:=0;
      end;
    until not found;
    for i:=1 to NUM_SHIPS do TowedBy^[i]:=0;
    for i:=1 to NUM_SHIPS do
      if (TowTgt[i]<>0) and not act[i] then TempShips[i]^.tow_ship:=0;
    for i:=1 to NUM_SHIPS do
      if act[i] then TowThem(i,TowTgt[i],TowRes[i]);
end;


begin
  CheckMem(sizeof(GoodShips^)); GetMem(GoodShips, sizeof(GoodShips^));
  CheckMem(sizeof(TowedBy^)); GetMem(TowedBy, sizeof(TowedBy^));
  
  TempShips:=TempShipsPtr^;
   {Find all ships with full information }
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
           if (hull<>-1) and (mission<>-1) and (fuel<>-1) and
              (mass<>-1) and (warp<>-1)    and (El<>-1)   and (Wl<>-1) and
              (Tl<>-1)   and (T<>-1)       and (D<>-1)    and (M<>-1) and
              (when = today+1)
              then
             GoodShips^[i]:=True
           else
             GoodShips^[i]:=False;
       end
       else
         GoodShips^[i]:=False;

   { Pretend some host actions }

   {0. AuxHost1 Addons, like Teleport}
  if Addon.Teleport and (lplan<>NIL) then begin
    k:=number;
    mkt:=0;
    Rt:=0;
    jj := GetTeleportDataTX(k,c,mkt);
    if jj>0 then Rt:=-mkt                {TX-Code, Give minerals}
    else if jj=0 then begin
      jj := GetTeleportDataRX(k,c,mkt);
      if jj>0 then Rt:=mkt;              {RX-Code, Get minerals}
    end;
    if Rt<>0 then begin
      case c of
        1:  Inc(lplan^.colonists,Rt);
        2:  Inc(lplan^.N,Rt);
        3:  Inc(lplan^.T,Rt);
        4:  Inc(lplan^.D,Rt);
        5:  Inc(lplan^.M,Rt); 
        6:  Inc(lplan^.supplies,Rt);
        7:  Inc(lplan^.funds,Rt); 
      end;
    end;
  end;
  
   {1. Gambling ships}
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
         begin
            if GoodShips^[i] then
           begin
             if (IsShipFunc(TempShips[i]^,hfGambling)) then
             begin
               inc(credits,colonists); {only colonists in cargo}
             end;
           end;
         end; {with TempShips[i]^ do}
       end;

   {1b. change happy due to hisss }
  if (lplan <> nil) then begin
    HissHChange:=0;
    if HissEffect<>0 then
    begin
      hn:=0;
      with TTurn^.data^ do
      begin
        x:=xyplan[number,1];
        y:=xyplan[number,2];
        for k:=1 to NUM_SHIPS do
        begin
          h:=TempShips[k];
          if (h<>nil) and (GoodShips^[k]) and (Race[h^.owner]=2) and (h^.when=turn) and
           (h^.x=x) and (h^.y=y) and (h^.mission in [9,ExtMissionsStartAt+11]) and
           (h^.weapons>0) and (h^.fuel>0) and
           ((not ADDON.NU) or (Race[player]<>2) or (not NuSetOn('racehullsonlyhiss')) or
            NuIsRaceHull(NuHullOf(h^.hull))) then inc(hn); {4.0.29}
        end;
      end;
      HissHChange:=Min(hn,MaxShipsHissing)*HissEffect;
    end;
  end;     
       
   {2. Try Borg selfrepair mission }
   for i:=1 to NUM_SHIPS do
    if (TempShips[i]<>nil) and (GoodShips^[i]) then
      with TempShips[i]^ do
       if (Race[owner]=6)and( mission in [9,ExtMissionsStartAt+11])AND(fuel>0) then
       begin
         damage:=  damage - Min(damage,10);
         {no move is allowed}
         warp  :=0;
         wx    :=0;
         wy    :=0;
       end;

    {3. Building fighters by ships
    NO 'lfm' actions and mission 32 actions}
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
         with TempShips[i]^ do 
            if (GoodShips^[i]) then begin
             {Robot/Colo need Mission or lfm}
						 if (Addon.Unity) and (Race[owner] = 4) and (bays>0) and (fuel>0) and (Hull=30) then {30=Vaillant}
							HullFound_ := true else HullFound_ := false;
             if ((Race[owner] in [9..11]) and (bays>0) and (fuel>0)) or HullFound_ then begin
								GetShipFighterCost(owner,cost);
								if (fcode = 'lfm') and (lplan <> nil) and 
								(x = TTurn^.data^.xyplan[number,1]) and (y = TTurn^.data^.xyplan[number,2]) then begin
									mkt := 0;
									if (cost.tri<>0) and (cost.Mol<>0) then mkt := Min(lplan^.T div cost.Tri,lplan^.M div cost.Mol);
									if (cost.Supplies<>0) then mkt := Min(mkt,lplan^.supplies div cost.Supplies);
									mkt := Min(mkt, (Hulls[hull].cargo-(TT+TD+TM+TS+TC+T+D+M+Sup+colonists+TFNum)) div (cost.Tri+cost.Mol+cost.Supplies));
									if (mkt>0) then	begin
										dec(lplan^.T  ,mkt*cost.Tri);
										dec(lplan^.M  ,mkt*cost.Mol);
										dec(lplan^.supplies,mkt*cost.Supplies);
										inc(T  ,mkt*cost.Tri);
										inc(M  ,mkt*cost.Mol);
										inc(Sup,mkt*cost.Supplies);
									end;  
								{FIXME lfm actions try to get 325-Minerals from planet}
								end;
							 mkt:=0;
							 if ((mission=9) and (Race[owner] in [9,11])) or (fcode = 'lfm') or HullFound_ then begin
								 {handle ShipFighterCost, uses Standard 3-2-5}
									if (cost.tri<>0) and (cost.Mol<>0) then mkt := Min(T div cost.Tri,M div cost.Mol);
									if (cost.Supplies<>0) then mkt := Min(mkt,Sup div cost.Supplies);
									if (mkt>0) then
									begin
										dec(T  ,mkt*cost.Tri);
										dec(M  ,mkt*cost.Mol);
										dec(Sup,mkt*cost.Supplies);
										inc(TFnum,mkt);
									end;  
								end;
							end;
          end;

       {4. cargo dump and bdm or mission=25}
 if (lplan <> nil) then begin
   for i:=1 to NUM_SHIPS do
   if (TempShips[i]<>nil) and (GoodShips^[i]) then begin
        with TempShips[i]^ do begin
           {Cargo dump}
           if (x = TTurn^.data^.xyplan[number,1]) and
           (y = TTurn^.data^.xyplan[number,2]) then begin
              if ((CN>0) or (CT>0) or (CD>0) or (CM>0) or (CS>0)) then
              if (CPl = number) then begin
                 inc(lplan^.N,CN);
                 inc(lplan^.T,CT);
                 inc(lplan^.D,CD);
                 inc(lplan^.M,CM);
                 inc(lplan^.supplies,CS);
                 CN:=0; {dump cargo}
                 CT:=0;
                 CD:=0;
                 CM:=0;
                 CS:=0;
              end;
              
              if (CC>0) and (CPl = number) then begin
                 if (lplan^.owner=0) or (lplan^.owner=owner) then begin     {4.1.50: own planet - no ground combat}
                    lplan^.owner := owner; 
                    inc(lplan^.colonists,CC);
                 end else begin
                    Rt := trunc((CC*GroundKillFactor[owner]-lplan^.colonists*GroundDefenseFactor[lplan^.owner])
                    /GroundKillFactor[owner]);
                    if (Rt>0) then begin
                      lplan^.colonists:=Rt;
                      lplan^.owner := owner;
                    end else if (Rt=0) then begin
                      lplan^.colonists:=0;
                      lplan^.owner := 0;
                    end else inc(lplan^.colonists,CC); {Since Rt<0 subtract}
                 end;
              CC:=0;
              end;
              {bdm code and mission 25}
							Rt := 0;
              if (fcode = 'bdm') or (mission = ExtMissionsStartAt+5)  then Rt := credits;
              if (mission = ExtMissionsStartAt+5) and (intr_ship>0) then Rt := MinL(credits,intr_ship);
							if (addon.unity) and (fcode='bdh') then Rt := credits div 2;
							if (addon.unity) and (fcode[1]='b') AND (fcode[2]='d') AND
								 (fcode[3] in ['1','2','3','4','5','6','7','8','9' ]) then 
									Rt := min( (ord(fcode[3])-ord('0'))*100, credits); 
              if Addon.NU and (UpCase(Copy(fcode,1,2))='BD') and (fcode[3] in ['0'..'9','h','H','q','Q']) and
                 NuSetOn('fcodesbdx') then          {4.1.78: planets.nu client bdxAmount}
                case fcode[3] of
                  'h','H' : Rt:=credits div 2;
                  'q','Q' : Rt:=credits div 4;
                  '0'     : Rt:=MinL(100,credits);
                  else      Rt:=MinL((ord(fcode[3])-ord('0'))*10,credits);
                end;
              inc(lplan^.funds,Rt);
              dec(credits,Rt);              
           end; {over Planet}
         end;
     end;
  end;

  { 4a. Tranfer Cargo }
  {  k := 0; No Output anymore... }
  Hullfound_ := false; {no Transfer}
  for i:=1 to NUM_SHIPS do begin
    if (TempShips[i]<>nil) then begin
      with TempShips[i]^ do begin
        if GoodShips^[i] and (Tsh>=1) and (Tsh<=NUM_SHIPS) and (TempShips[Tsh]<>nil) {and GoodShips^[Tsh]} then 
        if (TN>0) or (TT>0) or (TD>0) or (TM>0) or (TS>0) or (TC>0) then
        if (x=TempShips[TSh]^.x) and (y=TempShips[TSh]^.y)  then begin 
{        inc(k,1);
          OutTextXY(170,24+k*8,'TN: '+NStr0(TN)+' TT: '+NStr0(TT)+' TD: '+NStr0(TD)+
          ' TM: '+NStr0(TM)+' TS: '+NStr0(TS)+' TC: '+NStr0(TC)); }
          if (fuel=0) then begin
{            OutTextXY(5,24+k*8,'No Fuel, transit fails'); }
            TN:=0;TT:=0;TD:=0;TM:=0;TS:=0;TC:=0;
          end else if ShipIsCloaking(TempShips[TSh]^.owner,TempShips[TSh]^.mission) then begin
            if not VPAExtra then begin {VPAExtra off -> no transfer to cloaked}
{              OutTextXY(5,24+k*8,'No Transfer Dest Cloaked'); }
              inc(fuel,TN); inc(T,TT); inc(D,TD); inc(M,TM); inc(sup,TS); inc(colonists,TC); 
              {Ship Cloaked, transit back to cargo}
            end else HullFound_ := true; {make transfer}
          end else if (TT+TD+TM+TS+TC+T+D+M+Sup+colonists+TFNum>Hulls[hull].cargo) then begin
            if not VPAExtra then begin {VPA Extra off -> with overload will be returned}
{              inc(k,1);
              OutTextXY(5,24+k*8,'Check VPA Feature, transit dropped'); }
              TN:=0;TT:=0;TD:=0;TM:=0;TS:=0;TC:=0;
            end else HullFound_ := true;
          end else HullFound_ := true; {Transfer}
          if HullFound_ and (TempShips[Tsh]^.hull<1) then       {4.1.80: hull not known - no limits, no cargo to add to}
          begin
            TN:=0;TT:=0;TD:=0;TM:=0;TS:=0;TC:=0;
            HullFound_:=false;
          end;
          if HullFound_ then begin
{            inc(k,1);
            OutTextXY(5,24+k*8,'Transfer '+NStr(i)+' to '+NStr(Tsh));
            OutTextXY(170,24+k*8,'TN:     TT:     TD:     TM:     TS:     TC:    '); }
            Rt:=min(TN,Hulls[TempShips[Tsh]^.hull].fuel-TempShips[Tsh]^.fuel);
            inc(TempShips[Tsh]^.fuel,Rt);dec(TN,Rt);inc(fuel,TN);TN:=0;
{            OutTextXY(170+4*8,24+k*8,NStr0(Rt));}
            Rt:=min(TT,Hulls[TempShips[Tsh]^.hull].cargo-TempShips[Tsh]^.t-TempShips[Tsh]^.d-TempShips[Tsh]^.m-
            TempShips[Tsh]^.sup-TempShips[Tsh]^.colonists-TempShips[Tsh]^.TFNum);
            inc(TempShips[Tsh]^.t,Rt);dec(TT,Rt);inc(t,TT);TT:=0;
{            OutTextXY(170+12*8,24+k*8,NStr0(Rt)); }
            Rt:=min(TD,Hulls[TempShips[Tsh]^.hull].cargo-TempShips[Tsh]^.t-TempShips[Tsh]^.d-TempShips[Tsh]^.m-
            TempShips[Tsh]^.sup-TempShips[Tsh]^.colonists-TempShips[Tsh]^.TFNum);
            inc(TempShips[Tsh]^.d,Rt);dec(TD,Rt);inc(d,TD);TD:=0;
{            OutTextXY(170+20*8,24+k*8,NStr0(Rt)); }
            Rt:=min(TM,Hulls[TempShips[Tsh]^.hull].cargo-TempShips[Tsh]^.t-TempShips[Tsh]^.d-TempShips[Tsh]^.m-
            TempShips[Tsh]^.sup-TempShips[Tsh]^.colonists-TempShips[Tsh]^.TFNum);
            inc(TempShips[Tsh]^.m,Rt);dec(TM,Rt);inc(m,TM);TM:=0;
{            OutTextXY(170+28*8,24+k*8,NStr0(Rt)); }
            Rt:=min(TS,Hulls[TempShips[Tsh]^.hull].cargo-TempShips[Tsh]^.t-TempShips[Tsh]^.d-TempShips[Tsh]^.m-
            TempShips[Tsh]^.sup-TempShips[Tsh]^.colonists-TempShips[Tsh]^.TFNum);
            inc(TempShips[Tsh]^.sup,Rt);dec(TS,Rt);inc(sup,TS);TS:=0;
{            OutTextXY(170+36*8,24+k*8,NStr0(Rt)); }
            Rt:=min(TC,Hulls[TempShips[Tsh]^.hull].cargo-TempShips[Tsh]^.t-TempShips[Tsh]^.d-TempShips[Tsh]^.m-
            TempShips[Tsh]^.sup-TempShips[Tsh]^.colonists-TempShips[Tsh]^.TFNum);
            inc(TempShips[Tsh]^.colonists,Rt);dec(TC,Rt);inc(colonists,TC);TC:=0;
{            OutTextXY(170+44*8,24+k*8,NStr0(Rt)); }
            
          end;
        end;
      end;  
    end;
  end;

  {4b. Transfercodes + Give Ship + 'bum'}
  
  {4c. PHOST - Training}
  if (PHOST) and (lplan <> nil) then begin
    for i:=1 to NUM_SHIPS do
    if (TempShips[i]<>nil) then 
    if GoodShips^[i] then 
    with TempShips[i]^ do begin
      if (x = TTurn^.data^.xyplan[number,1]) and    
         (y = TTurn^.data^.xyplan[number,2]) then begin {on that Planet}
        if (mission=ExtMissionsStartAt+18) and (fuel>0) and (owner=lplan^.owner) then begin
          Rd := min(intr_ship,lplan^.Supplies); { Use Supps for Training}
          dec(lplan^.Supplies,Rd); {Still to do: Check friendly Planets, 10.12.17}
          warp := 0;
        end;
      end;
    end;
  end;
 
  { 4d. Gather Mission }
  if (lplan <> nil) then begin
    for i:=1 to NUM_SHIPS do
    if (TempShips[i]<>nil) then begin
      if GoodShips^[i] then begin
        with TempShips[i]^ do begin
           if (x = TTurn^.data^.xyplan[number,1]) and    
              (y = TTurn^.data^.xyplan[number,2]) then begin {on that Planet}
             if (owner=lplan^.owner) or (fcode=lplan^.fcode) or (lplan^.owner=0) then begin
                  case mission of 
  {fuel}          11: begin
                        Rd := min(Hulls[hull].fuel-fuel,lplan^.N); { fill cargo with}
                        inc(fuel, Rd); {up to max}
                        dec(lplan^.N,Rd);
                      end; 
  {dura}          12: begin
                        Rd := min(Hulls[hull].cargo-T-D-M-Sup-colonists-TFnum,lplan^.D); { fill cargo with}
                        inc(D,Rd); {up to max}
                        dec(lplan^.D,Rd);
                      end; 
  {trit}          13: begin
                        Rd := min(Hulls[hull].cargo-T-D-M-Sup-colonists-TFnum,lplan^.T); { fill cargo with}
                        inc(T,Rd); {up to max}
                        dec(lplan^.T,Rd);
                      end; 
  {moly}          14: begin
                        Rd := min(Hulls[hull].cargo-T-D-M-Sup-colonists-TFnum,lplan^.M); { fill cargo with}
                        inc(M, Rd); {up to max}
                        dec(lplan^.M,Rd);
                      end;
  {Sups}          15: begin
                        Rd := min(Hulls[hull].cargo-T-D-M-Sup-colonists-TFnum,lplan^.Supplies); { fill cargo with}
                        inc(Sup, Rd); {up to max}
                        dec(lplan^.Supplies,Rd);
                      end; 
                end; {Case}  
             end; 
           end; {if on planet}
        end;
     end;{with TempShips[i]^ do}
    end;
  end;      

   {5. Alchemy & Rafinery}
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
         begin
            if GoodShips^[i] then begin
               {Alchemy}
              if NuExtraAlchemy(fcode) and IsShipFunc(TempShips[i]^,hfAlchemy) then
              begin                                  {4.1.78: planets.nu, 6 supplies -> 1 of each of the other two}
                alch:=Sup div 6;
                dec(Sup,alch*6);
                if UpCase(fcode[3])<>'T' then T:=T+alch;
                if UpCase(fcode[3])<>'D' then D:=D+alch;
                if UpCase(fcode[3])<>'M' then M:=M+alch;
              end
              else
              if Addon.NU and IsShipFunc(TempShips[i]^,hfAlchemy) then
              begin                                  {4.1.79: planets.nu client Alchemy: 9 supplies -> 3 minerals}
                if UpCase(fcode)<>'NAL' then
                begin
                  alch:=Sup div 9;
                  dec(Sup,alch*9);
                  if      UpCase(fcode)='ALT' then T:=T+3*alch
                  else if UpCase(fcode)='ALD' then D:=D+3*alch
                  else if UpCase(fcode)='ALM' then M:=M+3*alch
                  else begin T:=T+alch; D:=D+alch; M:=M+alch end;
                end;
              end
              else
              if (IsShipFunc(TempShips[i]^,hfAlchemy)) and (fcode<>'NAL') then
              begin
                alch      := Sup div 3;
                alch_rest := Sup mod 3;
                Sup       := alch_rest;
                if      fcode='alt' then T:=T+alch
                else if fcode='ald' then D:=D+alch
                else if fcode='alm' then M:=M+alch
                {Advanced Alchemy for Unity Addon Quapla}
                else if fcode='ABT' then begin
                  if (Addon.Unity) then begin D:=D+alch div 2 + alch mod 2;M:=M+alch div 2; end end
                else if fcode='ABD' then begin
                  if (Addon.Unity) then begin T:=T+alch div 2 + alch mod 2;M:=M+alch div 2; end end
                else if fcode='ABM' then begin
                  if (Addon.Unity) then begin T:=T+alch div 2 + alch mod 2;D:=D+alch div 2; end end
                {PHOST Alchemy}
                else if (fcode='nat') and not Addon.NU then begin   {4.1.78: planets.nu: setting off = normal alchemy}
                  if (PHOST) then begin D:=D+alch div 2 + alch mod 2;M:=M+alch div 2; end end
                else if (fcode='nad') and not Addon.NU then begin   {4.1.78: planets.nu: setting off = normal alchemy}
                  if (PHOST) then begin T:=T+alch div 2 + alch mod 2;M:=M+alch div 2; end end
                else if (fcode='nam') and not Addon.NU then begin   {4.1.78: planets.nu: setting off = normal alchemy}
                  if (PHOST) then begin T:=T+alch div 2 + alch mod 2;D:=D+alch div 2; end end
                else begin
                  T:=T + alch div 3 + IIF((alch mod 3 > 0),1,0);
                  D:=D + alch div 3 + IIF((alch mod 3 > 1),1,0);
                  M:=M + alch div 3;
                end; {end if}
              end; {Alchemy}
             {Rafinery}
             if (IsShipFunc(TempShips[i]^,hfRefinery)) and (fcode<>'NAL') and
                not (Addon.NU and (UpCase(fcode)='NAL')) then   {4.1.79}
             begin
               alch := Min(Sup,Min(M+D+T,Hulls[hull].fuel-fuel));
               Sup       := Sup  - alch;
               fuel      := fuel + alch;
               if Addon.NU then                      {4.1.79: planets.nu takes Dur, Mol, then Tri}
               begin
                 k:=MinL(alch,D); dec(D,k); dec(alch,k);
                 k:=MinL(alch,M); dec(M,k); dec(alch,k);
               end;
               if (alch>T) then begin dec(alch,T);  T:=0; end
                           else begin T:=T-alch; alch:=0; end;
               if (alch>D) then begin dec(alch,D);  D:=0; end
                           else begin D:=D-alch; alch:=0; end;
               if (alch>M) then begin dec(alch,M);  M:=0; end
                           else begin M:=M-alch; alch:=0; end;
             end; {Rafinery}
             {AdvancedRafinery - THost Phost diff accorging to Donovan's info}
             if (IsShipFunc(TempShips[i]^,hfAdvRefinery)) and ((fcode<>'NAL')or (not Phost)) and
                not (Addon.NU and (UpCase(fcode)='NAL')) then   {4.1.79: NAL stops the Aries too}
             begin
               alch := Min(M+D+T,Hulls[hull].fuel-fuel);
               fuel := fuel + alch;
               if Addon.NU then                      {4.1.79: planets.nu takes Dur, Mol, then Tri}
               begin
                 k:=MinL(alch,D); dec(D,k); dec(alch,k);
                 k:=MinL(alch,M); dec(M,k); dec(alch,k);
               end;
               if (alch>T) then begin dec(alch,T);  T:=0; end
                           else begin T:=T-alch; alch:=0; end;
               if (alch>D) then begin dec(alch,D);  D:=0; end
                           else begin D:=D-alch; alch:=0; end;
               if (alch>M) then begin dec(alch,M);  M:=0; end
                           else begin M:=M-alch; alch:=0; end;
             end; {AdvancedRafinery}
           end;
         end; {with TempShips[i]^ do}
       end;

       {TODO: PHOST Decay - or use Minesim?}
    if not SimRun then Minesim(-1,@TempShipsPtr^);         {-1 -> alle schiffe; 4.1.50 the simulation lays its own}
(*   
   {6. minefield laying}
   for i:=1 to NUM_SHIPS do
    if GoodShips^[i] then
      with TempShips[i]^ do
        if ((mission in [3,ExtMissionsStartAt+1,ExtMissionsStartAt+16])OR
           ((Race[owner]=7)and(mission in [9,ExtMissionsStartAt+2,ExtMissionsStartAt+11,ExtMissionsStartAt+17])))AND
           (launchers>0)and(fuel>0)and(TFnum>0) then
        begin
          k :=0;
          if (mission in [3,9,ExtMissionsStartAt+11]) then
          begin
            k :=TFnum;
            if (fcode='mdq') then k := TFnum div 4;
            if (fcode='mdh') then k := TFnum div 2;
            if (fcode[1]='m')AND(fcode[2]='d')AND
               (fcode[3] in ['1','2','3','4','5','6','7','8','9' ]) then
               k:=min( (ord(fcode[3])-ord('0'))*10, TFnum);
            if (fcode='md0') then k := min(100,TFnum);   
          end;
          if (mission in [ExtMissionsStartAt+1,ExtMissionsStartAt+2,ExtMissionsStartAt+16,ExtMissionsStartAt+17]) then
          begin
            if (intr_ship=0) then k := TFnum
            else                  k := min(intr_ship,TFnum);
          end;
          dec(TFnum,k);
        end;   
*)
  {7a. base fix or recycle}
   if (lplan <> nil)and(lbase <> nil) then begin
    if (lbase^.fOp<>0) then {base is fixing or recycling}
    begin
      if (TempShips[lbase^.fShip]<>nil)and(GoodShips^[lbase^.fShip]) then
      if (TempShips[lbase^.fShip]^.x =TTurn^.data^.xyplan[number,1]) and
         (TempShips[lbase^.fShip]^.y =TTurn^.data^.xyplan[number,2]) then
      {ship exist and is orbiting planet}
      begin
        if (lbase^.fOp=1) then TempShips[lbase^.fShip]^.damage:=0; {fix}
        if (lbase^.fOp=2) then {recycle}
          begin
            {dump cargo }
            inc(lplan^.T, TempShips[lbase^.fShip]^.T);
            inc(lplan^.D, TempShips[lbase^.fShip]^.D);
            inc(lplan^.M, TempShips[lbase^.fShip]^.M);
            inc(lplan^.supplies ,TempShips[lbase^.fShip]^.Sup);
            inc(lplan^.funds    ,TempShips[lbase^.fShip]^.credits);
            inc(lplan^.colonists,TempShips[lbase^.fShip]^.colonists);
            {move equipment}
            if (TempShips[lbase^.fShip]^.weapons>0) then
               inc(lbase^.WW[TempShips[lbase^.fShip]^.Wl],TempShips[lbase^.fShip]^.weapons);
            if (TempShips[lbase^.fShip]^.launchers>0) then
               inc(lbase^.LL[TempShips[lbase^.fShip]^.Tl],TempShips[lbase^.fShip]^.launchers);
            inc(lbase^.EE[TempShips[lbase^.fShip]^.El],Hulls[TempShips[lbase^.fShip]^.hull].engines);
            {recycle hull minerals}
            inc(lplan^.T, (long(Hulls[TempShips[lbase^.fShip]^.hull].T)*RecycleRate)div 100);
            inc(lplan^.D, (long(Hulls[TempShips[lbase^.fShip]^.hull].D)*RecycleRate)div 100);
            inc(lplan^.M, (long(Hulls[TempShips[lbase^.fShip]^.hull].M)*RecycleRate)div 100);

            {delete ship}
            GoodShips^[lbase^.fShip]:= False;
            {if (TempShips[lbase^.fShip]<>nil) then Dispose(TempShips[lbase^.fShip]);}
          end;
      end;
    end;
end;
        

   {7. ship cloning}
   if (lplan <> nil)and(lbase <> nil) and not SimRun then begin     {4.1.50: no clone in the simulation}
    for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
           if GoodShips^[i] then
             if (x = TTurn^.data^.xyplan[number,1])  and
                (y = TTurn^.data^.xyplan[number,2])  and
                not OwnShipDesign(lplan^.owner,hull) and
                (fcode='cln')
                then
           begin
             {check if cloning is possible}
             Rt:=0;
             Rd:=0;
             Rm:=0;
             Rcash:=0;
            if (TempShips[i]^.weapons>0) then
            begin
               inc(Rt,TempShips[i]^.weapons*Beams[TempShips[i]^.Wl].T);
               inc(Rd,TempShips[i]^.weapons*Beams[TempShips[i]^.Wl].D);
               inc(Rm,TempShips[i]^.weapons*Beams[TempShips[i]^.Wl].M);
               inc(Rcash,TempShips[i]^.weapons*Beams[TempShips[i]^.Wl].cost);
            end;
            if (TempShips[i]^.launchers>0) then
            begin
               inc(Rt,TempShips[i]^.launchers*Torps[TempShips[i]^.Tl].T);
               inc(Rd,TempShips[i]^.launchers*Torps[TempShips[i]^.Tl].D);
               inc(Rm,TempShips[i]^.launchers*Torps[TempShips[i]^.Tl].M);
               inc(Rcash,TempShips[i]^.launchers*Torps[TempShips[i]^.Tl].cost);
            end;
            {engines minerals}
            inc(Rt,Hulls[TempShips[i]^.hull].engines*Engines[TempShips[i]^.El].T);
            inc(Rd,Hulls[TempShips[i]^.hull].engines*Engines[TempShips[i]^.El].D);
            inc(Rm,Hulls[TempShips[i]^.hull].engines*Engines[TempShips[i]^.El].M);
            inc(Rcash,Hulls[TempShips[i]^.hull].engines*Engines[TempShips[i]^.El].cost);
            {hull minerals}
            inc(Rt,Hulls[TempShips[i]^.hull].T);
            inc(Rd,Hulls[TempShips[i]^.hull].D);
            inc(Rm,Hulls[TempShips[i]^.hull].M);
      inc(Rcash,Hulls[TempShips[i]^.hull].cost);
      CloneCost_ := CloneCost[lplan^.owner]/100.0;
      
            Rcash := round(CloneCost_*Rcash);
           {check tech levels}
           if (Hulls[TempShips[i]^.hull].tech<=lbase^.Hl)and
              (Engines[TempShips[i]^.El].tech<=lbase^.El) then
            if   (Torps[TempShips[i]^.Tl].tech<=lbase^.Tl)or
                 (TempShips[i]^.launchers=0) then
            if   (Beams[TempShips[i]^.Wl].tech<=lbase^.Wl)or
                 (TempShips[i]^.weapons=0) then begin
           with lplan^ do begin  
             if (T>=Rt)and(D>=Rd)and(M>=Rm)and(funds>=Rcash) then begin 
               {cloning}  
               dec(T       ,Rt);
               dec(D       ,Rd);
               dec(M       ,Rm);
               dec(funds   ,Rcash);
               {only 1 ship can clone, the lowest id wins}
               break;
              end; {if minerals}
           end; {lplan^}
           end; {if tech}
          end; {'cln'}
       end;
  end;

  {7aaa. Super Refit}
   if (lplan <> nil)and(lbase <> nil) then begin
      { 4.1.56: a ship built at the same base takes its engines, beams and
        tubes from the storage first; the super refit gets only the rest.
        Given back after the refit, so that the building of the ship (and
        the simulation's) still finds them. }
      rE:=0; rW:=0; rL:=0;
      with lbase^ do
        if (cHl>=1) and (cHl<=MAX_RH) and (RaceHull[owner,cHl]>0) then   {4.1.74: was 20}
        begin
          if (cEl>=1) and (cEl<=9) then begin rE:=Min(EE[cEl],Hulls[RaceHull[owner,cHl]].engines); dec(EE[cEl],rE) end;
          if (cWl>=1) and (cWl<=10) and (cWn>0) then begin rW:=Min(WW[cWl],cWn); dec(WW[cWl],rW) end;
          if (cTl>=1) and (cTl<=11) and (cTn>0) then begin rL:=Min(LL[cTl],cTn); dec(LL[cTl],rL) end;
        end;
      for i:=1 to NUM_SHIPS do
      if (TempShips[i]<>nil) then begin
         with TempShips[i]^ do
         if GoodShips^[i] then
         if (x = TTurn^.data^.xyplan[number,1])  and
            (y = TTurn^.data^.xyplan[number,2])  and
            (Race[RealShipOwner(i)]=1) and (fuel>0) and
            (mission=9) then begin {Refit Conditions true}
              if (weapons>0) then begin
                 inc(lbase^.WW[Wl],weapons);
                 weapons:=0; end;
              if (launchers>0) then begin
                 inc(lbase^.LL[Tl],launchers);   
                 launchers:=0; end;
              inc(lbase^.EE[El],Hulls[Hull].engines);
              for k:=9 downto 1 do 
              if (lbase^.EE[k] >= Hulls[Hull].engines) then begin
                  dec(lbase^.EE[k],Hulls[Hull].engines);
                  if El<>k then begin el:=k; if not SimRun then name[20]:='!'; end;
                  break;
              end;
              for k:=10 downto 1 do 
              if (lbase^.WW[k] >= Hulls[Hull].weapons) then begin
                 dec(lbase^.WW[k],Hulls[Hull].weapons);
                 if (Wl<>k) then begin Wl:=k; if not SimRun then name[20]:='!'; end;
                 if (weapons<>Hulls[Hull].weapons) then begin weapons:=Hulls[Hull].weapons; if not SimRun then name[20]:='!'; end;
                 break;
              end;
              for k:=11 downto 1 do              {4.1.68: 11 = Quantum (planets.nu)}
              if (lbase^.LL[k] >= Hulls[Hull].launchers) then begin
                 dec(lbase^.LL[k],Hulls[Hull].launchers);
                 if (Tl<>k) then begin Tl:=k; if not SimRun then name[20]:='!'; end;
                 if (launchers<>Hulls[Hull].launchers) then begin launchers:=Hulls[Hull].launchers; if not SimRun then name[20]:='!'; end;
                 Rt:=min(lbase^.TT[k],(Hulls[Hull].cargo-T-D-M-Sup-TFnum-colonists));   {4.1.50: taken from the base}
                 if Rt>0 then begin inc(TFnum,Rt); dec(lbase^.TT[k],Rt) end;
                 break;
              end;
         end; {Conditions}
      end;
      with lbase^ do                       {4.1.56: the new ship's parts back}
      begin
        if rE>0 then inc(EE[cEl],rE);
        if rW>0 then inc(WW[cWl],rW);
        if rL>0 then inc(LL[cTl],rL);
      end;
   end;
   
 {7aa. recalculate mass}
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
            if GoodShips^[i] then  SetShipMass(TempShips[i]^);
       end;
 
   {7aa. repair using supp}
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
            if (GoodShips^[i])and(damage<>0) then
            begin
              targetfighters := damage;
              targetfighters := Min(targetfighters,Sup div 5);
              damage := damage - targetfighters;
              Sup := Sup - targetfighters *5;
            end;
       end;
(*
  { 7aa. torpedo building using 'mkt' code + Ext. Mis. =20
  NO mission 24 actions  }
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
         begin
            if GoodShips^[i] then
           begin
             if ((fcode='mkt')or(mission=ExtMissionsStartAt) )and(launchers>0)AND(fuel>0) then
             begin
                mkt := Min(T,D);
                mkt := Min(mkt,M);
                mkt := Min(mkt,credits div Torps[Tl].cost);
                if (mkt>0) then
                begin
                  dec(T,mkt);
                  dec(D,mkt);
                  dec(M,mkt);
                  dec(credits, mkt * Torps[Tl].cost);
                  inc(TFnum,mkt);
                end;
             end;
           end;
         end; {with TempShips[i]^ do}
       end;
*)
 
    {7a. ship movement}
   TowPhase;                                         {4.1.81: was: every known tow holds, lowest Id}

   {7a. normal, HYP}
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
            if GoodShips^[i] and not (SimRun and (SimInt[i]>0) and (TowedBy^[i]=0)) then   {4.1.79}
              if not (TowRes[i] in [trHold..trFree]) and       {4.1.81: moved in the tow phase}
                 ((TowedBy^[i]=0) or (warp=0)) then
                if Addon.NU and (TowRes[i]=trFuel) then
                begin                                       { client: the mass of the other ship still counts }
                  tow_ship:=TowTgt[i];
                  CalcMove(TempShips[i]^,TempShips[TowTgt[i]],Yes);
                  tow_ship:=0;
                end
                else CalcMove(TempShips[i]^,nil,Yes);
       end;

   if SimRun then SimIntercept;                      {4.1.79}

   {7a. Chunnel}
   if Chunnel and chuns then
   begin
     for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
            if (GoodShips^[i]) then
             if (IsShipFunc3(TempShips[i]^,SPC_Chunneling,SPC_ChunnelOthers,IIF(i=TempShips[i]^.ship_id,SPC_ChunnelSelf,-1)))
                 and (mission<>ExtMissionsStartAt+18) then begin  {ship can do chunnel}
               if (warp=0) and (fuel>=ChunnelMinFuel) and (damage<DamageLevelForChunnelFail) and {4.1.73}
                (_UnderTow(i)=0) then
                {ship can chunnel}
               begin
                 xx:=x;
                 yy:=y;
                 Val(fcode,fc,fa);
                 if (fa=0) and (fc>0) and (fc<=NUM_SHIPS) then
                 {we search for ship with this FC}
                 begin
                   fh1:=TempShips[fc];
                   if (GoodShips^[fc]) then
                   with fh1^ do
                   if (fh1<>nil) and (when=turn) and (warp=0) and
                      ChunnelOwnerOK(TempShips[i]^.owner,owner) and ((fuel>0) or Addon.NU) and {4.1.73: mate needs fuel}
                      (damage<DamageLevelForChunnelFail) and
                      (IsShipFunc3(fh1^,SPC_Chunneling,SPC_ChunnelTarget,-1)) and (_UnderTow(fc)=0) and
                      ChunnelDistOK(Distance2Wrap(xx,yy,x,y))
                      then
                     begin {Ship 'i' will be moved here x,y }
                       {move chunnel ship}
                       TempShips[i]^.x := x;
                       TempShips[i]^.y := y;
                       {Try all ships at position xx,yy }
                       for k:=1 to NUM_SHIPS do
                       if (TempShips[k]<>nil) then
                         begin
                           with TempShips[k]^ do
                             if (GoodShips^[k]) and (IsShipFunc3(TempShips[i]^,SPC_Chunneling,SPC_ChunnelOthers,-1)) then begin
                               HullFound_ := (warp=0) or  {additional Chunnel conditions}
                                             ShipIsCloaking(owner, Mission) or
                                             (fuel=0) or
                                             ((Phost)and(AllowAlliedChunneling));  
                               if (x=xx) and (y=yy) and (warp=0) and (when=turn) and
                                  ((owner=TempShips[i]^.owner) or (fcode=TempShips[i]^.fcode) or HullFound_)  then   {4.1.50: with the chunneling ship}
                               {move this ship too}
                               begin
                                 TempShips[k]^.x := TempShips[i]^.x;
                                 TempShips[k]^.y := TempShips[i]^.y;
                               end;
                             end;
                         end;
                     end;
                 end;
               end; {can chunnel}
             end;
       end;
   end;

   {8. base Max Defence mission}
  if (lplan <> nil)and(lbase <> nil) then begin
    if (lbase^.order=2) then {base got Max Defence mission}
    with lplan^ do
    begin
      mkt := Min(D,funds div 10);
      mkt := Min(NuMaxBaseDef(PlanetIdOf(lplan),lbase^.owner)-lbase^.defense,mkt);
      if (mkt>0) then
      begin
        dec(D,mkt);
        dec(funds, mkt *10);
        inc(lbase^.defense,mkt);          {4.1.50}
      end;
    end;
  end;

   {8. ship unload}
   if (lplan <> nil) then begin
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
           if GoodShips^[i] then
             if (TempShips[i]^.x = TTurn^.data^.xyplan[number,1]) and
                (TempShips[i]^.y = TTurn^.data^.xyplan[number,2]) and
               ( (lplan^.owner = TempShips[i]^.owner) or
                 ((lbase<>nil)and (lbase^.order = 4)) ) {Unload freighters}
               and ((not SimRun) or               {4.1.50: the simulation - only base order 4, own unarmed ships}
                    ((lbase<>nil) and (lbase^.order=4) and (lplan^.owner=TempShips[i]^.owner) and
                     (TempShips[i]^.weapons+TempShips[i]^.launchers+TempShips[i]^.bays=0)))
                then
           begin
             with lplan^ do
             begin
             {unload ships ?? }
             if not SimRun then inc(N       ,TempShips[i]^.fuel);
             inc(T       ,TempShips[i]^.T);
             inc(D       ,TempShips[i]^.D);
             inc(M       ,TempShips[i]^.M);
             inc(funds   ,TempShips[i]^.credits);
             inc(supplies,TempShips[i]^.Sup);
             end;
             if SimRun then with TempShips[i]^ do      {4.1.50: unloaded}
             begin T:=0; D:=0; M:=0; credits:=0; Sup:=0 end;
           end;
       end;
    end;
 
  
   {8a. Free Fighters for starbases - MSGREAD Fixed Quapla}
   if (lplan <> nil)and(lbase <> nil) then begin
   with lplan^ do
   begin
   if (FreeFighters[owner]<>0) then
   begin
     if (lbase^.fighters < NuMaxBaseFig(PlanetIdOf(lplan),owner)) then
     begin
       GetFreeFighterCost(owner,cost);
       targetfighters := Min(NuMaxBaseFig(PlanetIdOf(lplan),owner) - lbase^.fighters,FreeFighters[owner]);
       if cost.Tri>0 then targetfighters := Min(targetfighters, T div cost.Tri);
       if cost.Dur>0 then targetfighters := Min(targetfighters, D div cost.Dur);
       if cost.Mol>0 then targetfighters := Min(targetfighters, M div cost.Mol);
       if cost.Supplies>0 then targetfighters := Min(targetfighters, supplies div cost.Supplies);
       if cost.MC>0  then targetfighters := Min(targetfighters, (supplies+funds) div (cost.MC+cost.Supplies));
       inc(lbase^.fighters, targetfighters);
       dec(T, cost.Tri*targetfighters);
       dec(D, cost.Dur*targetfighters);
       dec(M, cost.Mol*targetfighters);
       dec(supplies, cost.Supplies*targetfighters);
       dec(funds, cost.MC*targetfighters);
       if funds<0 then begin Inc(supplies, funds); funds:=0 end;    {4.1.50}
     end
   end;
   end;
end;
  
   {9. base 'dmp' FC}
   if (lplan <> nil)and(lbase <> nil) then begin
   if (lplan^.fcode = 'dmp') then
   begin
     Rt:=0;
     Rd:=0;
     Rm:=0;
     {recycle hulls}
     with lbase^ do
     begin
       for i:=1 to MAX_RH do                 {4.1.74: was 20}
       begin
         if (HH[i]-IIF(cHl=i,1,0)>0) then
         begin
           fc := HH[i]-IIF(cHl=i,1,0);
           inc(Rt,fc * Hulls[RaceHull[owner,i]].T);
           inc(Rd,fc * Hulls[RaceHull[owner,i]].D);
           inc(Rm,fc * Hulls[RaceHull[owner,i]].M);
           dec(HH[i],fc);
         end;
       end; {recycle hulls}
       {recycle engines}
       for i:=1 to 9 do
       begin
         fc := EE[i];
         if (cEl=i) then dec(fc,Hulls[RaceHull[owner,cHl]].engines);
         inc(Rt,fc * Engines[i].T);
         inc(Rd,fc * Engines[i].D);
         inc(Rm,fc * Engines[i].M);
         dec(EE[i],fc);
       end; {recycle engines}
       {recycle beams}
       for i:=1 to 10 do
       begin
         fc := WW[i];
         if (cWl=i) then dec(fc,cWn);
         inc(Rt,fc * Beams[i].T);
         inc(Rd,fc * Beams[i].D);
         inc(Rm,fc * Beams[i].M);
         dec(WW[i],fc);
       end; {recycle engines}
       {recycle lunchers}
       for i:=1 to 11 do {4.1.0}
       begin
         fc := LL[i];
         if (cTl=i) then dec(fc,cTn);
         inc(Rt,fc * Torps[i].T);
         inc(Rd,fc * Torps[i].D);
         inc(Rm,fc * Torps[i].M);
         dec(LL[i],fc);
       end; {recycle lunchers}
     end; { with ^lbase do }
     inc(lplan^.T, (Rt*RecycleRate)div 100);
     inc(lplan^.D, (Rd*RecycleRate)div 100);
     inc(lplan^.M, (Rm*RecycleRate)div 100);
   end;
end;
         
  {11. recalculate mass}
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
            if GoodShips^[i] then  SetShipMass(TempShips[i]^);
       end;
 
       {11. repair using supp}
   {FIXME: Trim Masses}
   for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
            if (GoodShips^[i])and(damage<>0) then
            begin
              targetfighters := damage;
              targetfighters := Min(targetfighters,Sup div 5);
              damage := damage - targetfighters;
              Sup := Sup - targetfighters *5;
            end;
       end;

  { 11. torpedo building using 'mkt' code + Ext. Mis. =20
  NO mission 24 actions  }
  for i:=1 to NUM_SHIPS do
     if (TempShips[i]<>nil) then
       begin
         with TempShips[i]^ do
         begin
            if GoodShips^[i] then
           begin
             if ((fcode='mkt')or(mission=ExtMissionsStartAt) )and(launchers>0)AND(fuel>0) then
             begin
                mkt := Min(T,D);
                mkt := Min(mkt,M);
                mkt := Min(mkt,credits div Torps[Tl].cost);
                if (mkt>0) then
                begin
                  dec(T,mkt);
                  dec(D,mkt);
                  dec(M,mkt);
                  dec(credits, mkt * Torps[Tl].cost);
                  inc(TFnum,mkt);
                end;
             end;
           end;
         end; {with TempShips[i]^ do}
       end;

   {12. colonize mission+Terraforming}
  if (lplan <> nil) then begin
    for i:=1 to NUM_SHIPS do
      if (TempShips[i]<>nil)and(GoodShips^[i]) then
      if (TempShips[i]^.x =TTurn^.data^.xyplan[number,1]) and 
        (TempShips[i]^.y =TTurn^.data^.xyplan[number,2]) then begin {Ship Over Panet}
        if (TempShips[i]^.mission=6) and
           not (SimRun and (lplan^.owner<>0) and (lplan^.owner<>TempShips[i]^.owner)) then {colonize mission ship will colonize on planet}
        begin
             with lplan^ do
             begin
            if SimRun and (owner=0) and (TempShips[i]^.colonists>0) then owner:=TempShips[i]^.owner;   {4.1.50}
            {dump cargo ? }
            inc(lplan^.T, TempShips[i]^.T);
            inc(lplan^.D, TempShips[i]^.D);
            inc(lplan^.M, TempShips[i]^.M);
            inc(lplan^.supplies ,TempShips[i]^.Sup);
            inc(lplan^.funds, TempShips[i]^.credits);
            inc(lplan^.colonists,TempShips[i]^.colonists);
            {recycle ship}
             Rt:=0;
             Rd:=0;
             Rm:=0;
            if (TempShips[i]^.weapons>0) then
            begin
               inc(Rt,TempShips[i]^.weapons*Beams[TempShips[i]^.Wl].T);
               inc(Rd,TempShips[i]^.weapons*Beams[TempShips[i]^.Wl].D);
               inc(Rm,TempShips[i]^.weapons*Beams[TempShips[i]^.Wl].M);
            end;
            if (TempShips[i]^.launchers>0) then
            begin
               inc(Rt,TempShips[i]^.launchers*Torps[TempShips[i]^.Tl].T);
               inc(Rd,TempShips[i]^.launchers*Torps[TempShips[i]^.Tl].D);
               inc(Rm,TempShips[i]^.launchers*Torps[TempShips[i]^.Tl].M);
            end;
            {recycle engines minerals}
            inc(Rt,Hulls[TempShips[i]^.hull].engines*Engines[TempShips[i]^.El].T);
            inc(Rd,Hulls[TempShips[i]^.hull].engines*Engines[TempShips[i]^.El].D);
            inc(Rm,Hulls[TempShips[i]^.hull].engines*Engines[TempShips[i]^.El].M);
            {recycle hull minerals}
            inc(Rt,Hulls[TempShips[i]^.hull].T);
            inc(Rd,Hulls[TempShips[i]^.hull].D);
            inc(Rm,Hulls[TempShips[i]^.hull].M);

            inc(lplan^.T, (Rt*RecycleRate)div 100);
            inc(lplan^.D, (Rd*RecycleRate)div 100);
            inc(lplan^.M, (Rm*RecycleRate)div 100);
            end;
        if (IsShipFunc(TempShips[i]^,hfGloryDeviceH) or IsShipFunc(TempShips[i]^,hfGloryDeviceL)
        and (TempShips[i]^.fcode='pop')) and not GloryDevice then begin
          {Glory Device}
          with lplan^ do begin
            if not (owner=TempShips[i]^.owner) then begin {Glory Device over foreign Planet -> Damage}
              mines := TRound(Mines*0.75);
              factories := TRound(Factories*0.75);
              if not ((NuR(owner) = 2) or (NuR(owner) = 7)) then colonists := TRound(colonists*0.6);
              { Not for LIZ and CRYS}
              if not ((Nrace = 2) or (NRace = 3) or (NRace = 9)) then natives := TRound(Natives*0.6);
              { Not Sili, Reptile, Bovis}
            end;
            if NRace = 5 then begin
              supplies := supplies + natives;
              natives := 0;
              NRace := 0;
            end;
          end;
        end;  
            
          
        {12a. Teraforming}  
        if (TempShips[i]^.fuel > 0) then begin 
          if IsShipFunc(TempShips[i]^,hfHeat100) then 
          if lplan^.climate < 99 then inc(lplan^.climate,1);
          if IsShipFunc(TempShips[i]^,hfHeat50) then
          if lplan^.climate < 49 then inc(lplan^.climate,1);
          if IsShipFunc(TempShips[i]^,hfCool50) then
          if lplan^.climate > 51 then dec(lplan^.climate,1);
        end;
      end;
   end;
  end;
   
  { planetary production}   
  {13. structure decay} 
  if (lplan <> nil) then ReCalcDecay (lplan, lplan);
  with lplan^ do begin 
      
    {13a. Pillage}
    if (lplan <> nil) and not SimRun then begin      {4.1.50: not in the simulation}
      k:=0;     {No Pillage}
      for i:=1 to NUM_SHIPS do
      if (TempShips[i]<>nil) and (GoodShips^[i]) then
      if (TempShips[i]^.x =TTurn^.data^.xyplan[number,1]) and 
      (TempShips[i]^.y =TTurn^.data^.xyplan[number,2]) then       { Over Planet?}
      if (TempShips[i]^.mission in [9, ExtMissionsStartAt+11]) and (TempShips[i]^.weapons>0) 
      and (TempShips[i]^.fuel>0) then begin
        if (Race[RealShipOwner(i)]=4) and (colonists>0) then begin {Klingon Pillage Ship Over populated planet}
          {before('after ID: ',i,'$: ',funds,'S: ',supplies);}
          funds := funds+trunc ((natives+colonists)/100);             {Inc Planet funds+sup}
          supplies := supplies+trunc ((natives+colonists)/100);
          {writeln('after ID: ',i,'$: ',funds,'S: ',supplies);}

          { Done later in Population Growth }
          natives := natives - trunc ((natives*0.2)+121);
          colonists := colonists - trunc ((colonists*0.2)+20);

          if natives < 0 then begin
            natives := 0;
            NRace := 0;
          end;
          if colonists < 0 then colonists := 0;

          Cstat := cstat-10;
          Nstat := Nstat-10;
          k:=1;                 {Pillage done}
          break;                {only first ship pillages}
        end;
      end;
      if (k=1) then begin
        {Lowest ID Klingon-Ship gets first}
        for i:=1 to NUM_SHIPS do
        if (TempShips[i]<>nil) and (GoodShips^[i]) then
        if (TempShips[i]^.x =TTurn^.data^.xyplan[number,1]) and 
        (TempShips[i]^.y =TTurn^.data^.xyplan[number,2])  {over Planet?}
        and (Race[RealShipOwner(i)]=4) then begin
           if supplies>0 then begin 
            with TempShips[i]^ do 
              RSup := min( Hulls[hull].cargo-T-D-M-Sup-colonists-TFnum,supplies); { can fill cargo with Sups}
            TempShips[i]^.sup := TempShips[i]^.sup + RSup; {move supps up to max}
            funds := funds + supplies - Rsup; {make $$ out of supplies - minus moved sups to ship}
            supplies := 0; {no more sups on planet}
           end;
           if funds>0 then begin
            RCash := min(10000-TempShips[i]^.credits,funds); { can fill cargo with $}
            TempShips[i]^.credits := TempShips[i]^.credits + RCash; 
            funds := funds-RCash;
            {writeln('P-ID: ',i,' $: ',TempShips[i]^.credits,' S: ',TempShips[i]^.sup);}
           end;
        end; 
      end;
      {13b.  RGA only Happy Change }
      for i:=1 to NUM_SHIPS do
      if (TempShips[i]<>nil) and (GoodShips^[i]) then
      if (TempShips[i]^.x =TTurn^.data^.xyplan[number,1]) and 
      (TempShips[i]^.y =TTurn^.data^.xyplan[number,2]) then       { Over Planet?}
      if (TempShips[i]^.mission in [9, ExtMissionsStartAt+11]) and (TempShips[i]^.weapons>0) 
      and (TempShips[i]^.fuel>0) then 
      if (Race[RealShipOwner(i)]=10) then begin {Rebel RGA Ship Over Planet}
        funds := trunc (0.7 * funds);
        supplies := trunc (0.6 * supplies);
        { colonists := trunc (0.8 * colonists); Done later in Population Growth }
        mines := trunc (0.4 * mines);
        factories := trunc (0.7 * factories);
        defense := trunc (0.8 * defense);
        Cstat := Cstat - 60;
        Nstat := MIN (Nstat+30 ,100);
        break;
      end;
    end;
  
{14. happiness} {15. produce supplies} {16. produce taxes} 
{17. population growth+Overpop+Amorph+Riots+Civil war}
    if (lplan <> nil) then begin CGPlanId:=number; ReCalcPlanet(lplan,lplan); CGPlanId:=0 end;   {4.1.80}
    
{18. Produce Mines}
    if (lplan <> nil) then 
    if (colonists>0) then begin
      {4.1.48: what is mined leaves the core}
      if Nc>0 then begin Rt:=MinL(Nc,MiningRate(lplan,Nc,Nm,nil)); inc(N,Rt); dec(Nc,Rt) end;
      if Tc>0 then begin Rt:=MinL(Tc,MiningRate(lplan,Tc,Tm,nil)); inc(T,Rt); dec(Tc,Rt) end;
      if Dc>0 then begin Rt:=MinL(Dc,MiningRate(lplan,Dc,Dm,nil)); inc(D,Rt); dec(Dc,Rt) end;
      if Mc>0 then begin Rt:=MinL(Mc,MiningRate(lplan,Mc,Mm,nil)); inc(M,Rt); dec(Mc,Rt) end;
    end; 
  end; 
  FreeMem(GoodShips, sizeof(GoodShips^));
  FreeMem(TowedBy, sizeof(TowedBy^));
  
end;

Procedure PretendHost;
var
(*   TempShips: shipTable; {Need this to move ships} old *)
   Ships  : ^shipTable; {Need this to move ships}
   TempPlanet: PRec;
   TempBase  : BRec;
   templplan : pptr;
   templbase : bptr;
 
   templtype,i,templock : int;
   tempturn  : int;
   tempCloneID :int;
   tempplayer  :int;
   tempbldN  : array [bldType] of byte;
   tempShowUpgradeCosts : boolean;
   tempSWPlan: Boolean;
   number      : word;
   h1           : sptr;
   tempAltB    : boolean;   {4.1.74}

begin
   if (turn<>today) or (ltype<>LockP) or (lplan=nil) or (lbase=nil) then Exit;

   number := lock and LockLo;
   if (number=0) or (number>NUM_PLANETS) then Exit;

   tempbldN[bldH] := bldN[bldH];
   tempbldN[bldE] := bldN[bldE];
   tempbldN[bldW] := bldN[bldW];
   tempbldN[bldT] := bldN[bldT];

   {store values}
   templtype   := ltype; 
   templock    := lock;
   tempturn    := turn;
   tempplayer  := player;
   tempCloneID := CloneID;
   templplan   := lplan;
   templbase   := lbase;
   tempShowUpgradeCosts := ShowUpgradeCosts;
   tempSWPlan := SWPlan;
   {make proxy planet}
   ltype     := LockP;
   turn      := today+1;
   CloneID   := 0;           {no cloning}
   player    := player+20; {make read only mode, Changed by Quapla: was := 20}

   {copy current planet}
   TempPlanet := lplan^;
   TempBase   := lbase^;
   lplan      := @TempPlanet;
   lbase      := @TempBase;

   {alocate and copy all ships}
   CheckMem(sizeof(Ships^)); GetMem(Ships, sizeof(Ships^));
   for i:=1 to NUM_SHIPS do
   begin
      h1:=TTurn^.data^.ship[i];
      if (h1<>nil) then
      begin
        New(Ships^[i]);
        Ships^[i]^:= h1^;
        if (Ships^[i]^.owner=player) and (Ships^[i]^.mission>=900) then
        begin {4.0.27: the real mission; the megacredits are off the ship already}
          Dec(Ships^[i]^.mission,900);
          Ships^[i]^.tow_ship:=0;
        end;
        if (Ships^[i]^.when = today) then
          Ships^[i]^.when := today+1;
      end
      else
        Ships^[i] := nil; {No ship data}
   end;
   RunHost(number,@Ships^);
   {proxy build}
   SWPlan := No;
   tempAltB:=AltBView; AltBView:=No;   {4.1.74: "n" shows the own hulls of the next turn, not the Alt-B view}
   (*************************)
   BaseBuild;
   (*************************)
   AltBView:=tempAltB;
   SWPlan := tempSWPlan;


   {dealocate ships}
   for i:=1 to NUM_SHIPS do
      if (Ships^[i]<>nil) then Dispose(Ships^[i]);

   FreeMem(Ships, sizeof(Ships^));
   {restore old values}
   ltype := templtype;
   lock  := templock;
   turn  := tempturn;
   player := tempplayer;
   CloneID := tempCloneID;
   lplan := templplan;
   lbase := templbase;
   ShowUpgradeCosts := tempShowUpgradeCosts;

   bldN[bldH] := tempbldN[bldH];
   bldN[bldE] := tempbldN[bldE];
   bldN[bldW] := tempbldN[bldW];
   bldN[bldT] := tempbldN[bldT];
end;

procedure showPlanetorNot(xx,yy,x,y,turn_ : int);
var
   i,p:int;
   s :str20;
begin
        SetColor(White);
  p:=PSearchXY(x,y);
  s := Location(x,y);
  OutTextXY(xx,yy+8,s);
        if (p<>0) then 
           OutTextXY(xx,yy,'Planet '+NStr0(p))
        else
    if s[1]='÷' then
           OutTextXY(xx,yy,'Gravity well')
        else
           OutTextXY(xx,yy,'Deep Space');
        
        SetColor(LightGray);
        if (turn_ = today +1)  then
       OutTextXY(xx,yy+16,'(next turn)')
    else
    if (turn_ = today) then   
       OutTextXY(xx,yy+16,'(now)')
    else
       OutTextXY(xx,yy+16,'Turn : '+NStr0(turn_));
end;

PROCEDURE ShowForecast;
begin
  PretendHostAnywhere(TRUE, 0);
end;

PROCEDURE ShowPlanetNextTurn;
begin
  PretendHostAnywhere(FALSE, 0);
end;

PROCEDURE GetPillage(ShipNum : int);
begin 
  PretendHostAnywhere(TRUE, ShipNum);
end;


{4.1.76: F'cast value; -1 = not known (foreign ships) -> '?'}
function FcastStr (v:long) : string;
  begin
    if v<0 then FcastStr:='?' else FcastStr:=NStr0(v);
  end;

procedure PretendHostAnywhere(showF_ :boolean; ShpNum:int);
  {Getpillage: TRUE,  ShipNum
   ShowPlanet: FALSE, 0
   Forecast  : TRUE, 0}
var
(*   TempShips: shipTable; {Need this to move ships}
  *) 
(*  GoodShipsPtr = ^GoodShipsTable;
  GoodShipsTable = array [1..NUM_SHIPS] of Boolean; {Ship that will be processed}
*)
   
   Ships : ^shipTable; {Need this to move ships}

   TempPlanet: PRec;
   TempBase  : BRec;
   templplan : pptr;
   templbase : bptr;
 
   templtype,i,templock : int;
   tempturn  : int;
   tempCloneID :int;
   tempplayer  :int;
   tempbldN  : array [bldType] of byte;
   tempShowUpgradeCosts : boolean;
   tempSWPlan,forceBase,forcePlanet: Boolean;
   number     : word;
   h1           : sptr;
   x_,y_ :int;
   N_,T_,D_,M_,supplies,funds,colonists_,natives: long;
   Cstat, Nstat, Nrace: int;
   tr : array [0..12] of int; {4.0.29: 1..11 torpedoes, 12 fighters}
   s:string;
begin 
   CheckMem(sizeof(Ships^)); GetMem(Ships, sizeof(Ships^));

   {store values}
   tempbldN[bldH] := bldN[bldH];
   tempbldN[bldE] := bldN[bldE];
   tempbldN[bldW] := bldN[bldW];
   tempbldN[bldT] := bldN[bldT];

   templtype   := ltype;
   tempturn    := turn;
   tempplayer  := player;
   tempCloneID := CloneID;

   templplan  := lplan;
   
   tempShowUpgradeCosts := ShowUpgradeCosts;
   tempSWPlan := SWPlan;

   { FIXME check mine laying/scooping done in RunHost } 
   if (turn<>today) then Exit;
   forceBase := false; forcePlanet:=false;
   x_:=mmx;
   y_:=mmy;
   {4.0a23: the forecast for a ship is made where the ship is}
   if (ShpNum>0) and (ShpNum<=NUM_SHIPS) then
     if TTurn^.data^.ship[ShpNum]<>nil then
     begin
       x_:=TTurn^.data^.ship[ShpNum]^.x;
       y_:=TTurn^.data^.ship[ShpNum]^.y;
     end;
   templock := lock;
   turn      := today+1;
   { CloneID   := 0;            cloning allowed}
   {player    := player+20;} {make read only mode. no need just show}

   {copy current planet}
   if (lplan <> nil) and (ltype=LockP) then begin
{    ltype      := LockP;}
    templplan  := lplan;
    TempPlanet := lplan^; 
    lplan      := @TempPlanet;
    number     := lock and LockLo;

    {if (lplan^.colonists<=0) then begin 
      lplan^.owner  :=player; 
      lplan^.colonists:=0; 
      lplan^.Ctax :=0; 
      lplan^.Cstat  :=80; 
      lplan^.supplies :=0;
      lplan^.funds  :=0;
    end;}
    
    if (lbase <> nil) then begin
      templbase  := lbase;
      TempBase   := lbase^;
      lbase      := @TempBase;
    end;
  end else begin
    {make proxy planet}
    number:=PSearchXY(x_,y_);
    if (number>0) and (number<NUM_PLANETS+1) then
     if (TTurn^.data^.planet[number] <> nil) then begin 
        if (lplan=nil) then forcePlanet := true;
        {ltype      := LockP;}
        TempPlanet := TTurn^.data^.planet[number]^; 
        lplan      := @TempPlanet;
        {lock := number;}
        
        {check for base}    
        if (lbase=nil) then 
          if (TTurn^.data^.base[number]<>nil) then 
          begin 
           TempBase   := TTurn^.data^.base[number]^;
           lbase      := @TempBase;
           forceBase  := True;
          end;
          if (lplan^.Nc = -1) or (lplan^.N = -1) or (lplan^.Nm =- 1) then 
          begin
            if ShpNum>0 then
            begin       {4.0a23: partly known planet - what is unknown counts as nothing}
              if lplan^.N<0 then lplan^.N:=0;
              if lplan^.T<0 then lplan^.T:=0;
              if lplan^.D<0 then lplan^.D:=0;
              if lplan^.M<0 then lplan^.M:=0;
              if lplan^.supplies<0 then lplan^.supplies:=0;
              if lplan^.funds<0 then lplan^.funds:=0;
            end
            else
            lplan := nil;
          end;     
     end else lplan:=nil { No Planet with number }
  else lplan:=nil; {XY not over Planet} 
  end;

   {alocate and copy all ships}
   for i:=1 to NUM_SHIPS do
   begin
      h1:=TTurn^.data^.ship[i];
      if (h1<>nil) then
      begin
        New(Ships^[i]);
        Ships^[i]^:= h1^;
        if (Ships^[i]^.owner=player) and (Ships^[i]^.mission>=900) then
        begin {4.0.27: the real mission; the megacredits are off the ship already}
          Dec(Ships^[i]^.mission,900);
          Ships^[i]^.tow_ship:=0;
        end;
        if (Ships^[i]^.when = today) then
          Ships^[i]^.when := today + 1;
      end
      else
        Ships^[i] := nil; {No ship data}
   end;
   RunHost(number,@Ships^);

   {Calculate results}
   N_:=0; T_:=0; D_:=0; M_:=0; supplies:=0; funds:=0; colonists_:=0;
   natives:=0;NStat:=0;NRace:=0;Cstat:=0;
   for i:=0 to 12 do tr[i]:=0;    {4.1.80: was 11 - 12 = fighters}
   if (lplan <> nil) then begin
    N_:=lplan^.N; T_:=lplan^.T; D_:=lplan^.D; M_:=lplan^.M;
    supplies:=lplan^.supplies; funds:=lplan^.funds; colonists_:=lplan^.colonists;
    natives:=lplan^.natives; Nstat:=lplan^.Nstat; NRace:=lplan^.NRace; Cstat:=lplan^.Cstat; 
   end else begin
    for i:=1 to NUM_SHIPS do 
     if (Ships^[i]<>nil) then 
     with Ships^[i]^ do begin
      if (hull<>-1) and (mission<>-1) and 
       (fuel<>-1) and (mass<>-1)    and 
       (warp<>-1) and (El<>-1)      and
       (Wl<>-1)   and (Tl<>-1)      and 
       (T<>-1)    and (D<>-1)       and 
       (M<>-1) and (owner=player) then 
       if (x=x_) and (y=y_) then begin 
        {writeln('Total-ID: ',i,' $: ',credits,'/',funds,' S: ',sup,'/',supplies);}
        inc(N_,fuel);
        inc(T_,T);
        inc(D_,D);
        inc(M_,M);
        inc(colonists_,colonists);
        inc(funds,credits);
        inc(supplies,Sup);
        if (launchers >0) then begin 
          inc(tr[Tl],TFnum);
          inc(tr[0],TFnum);
        end;
        if (bays>0) then inc(tr[12],TFnum); 
      end; 
     end; 
   end;

   if (lbase <> nil) then begin
      for i:=1 to 11 do begin {4.1.0}
        inc(tr[i],lbase^.TT[i]);
        inc(tr[0],lbase^.TT[i]);
      end;
      inc(tr[12],lbase^.fighters);
   end;
    
   {show results}
   if (ShpNum>0) and (ShowF_) then begin {GetPillage from ShipInfo}
      with (TTurn^.data^.ship[ShpNum]^) do begin {Original Ship Data}
        if (credits < Ships^[ShpNum]^.credits) {Sup or $ changed?}
        then begin
          Clear(640-6*8, 248+7*8, 639, 255+7*8); {4.1.28: was the line above Cargo}
          SetColor(lightgreen);
          OutTextXY(640-6*8, 248+7*8, 'Pill:');
          if (Ships^[ShpNum]^.fuel<1) then begin
              SetColor(lightred);
              OutTextXY(MX0+100, 248+2*8, 'ZERO');
          end else
            OutTextXY(MX0+100, 248+2*8, Nstr0(Ships^[ShpNum]^.fuel));
          OutTextXY(MX0+100, 248+6*8, Nstr0(Ships^[ShpNum]^.Sup));
          OutTextXY(MX0+100, 248+8*8, Nstr0(Ships^[ShpNum]^.credits));
        {writeln('ID: ',ShpNum,' $: ',credits,'/',funds,' S: ',sup,'/',supplies);}
        end else
{        if (T+D+M+Sup <> TempShips[ShpNum]^.Sup+TempShips[ShpNum]^.M+
            TempShips[ShpNum]^.D+TempShips[ShpNum]^.T)}
         if (TTurn^.data^.xyplan[number,1]=x_) and (TTurn^.data^.xyplan[number,2]=y_) then {was over planet}
         if (Ships^[ShpNum]^.mission) in [11..15] 
            then begin {Gathered?}
          Clear(640-6*8, 248+7*8, 639, 255+7*8); {4.1.28}
          SetColor(lightgreen);
          OutTextXY(640-6*8, 248+7*8, 'Beam'+#39+'d');
          if (Ships^[ShpNum]^.fuel<1) then begin
              SetColor(lightred);
              OutTextXY(MX0+100, 248+2*8, 'ZERO');
          end else
          OutTextXY(MX0+100, 248+2*8, Nstr0(Ships^[ShpNum]^.fuel));
          {4.0.27: only what the mission changes}
          if Ships^[ShpNum]^.Sup<>Sup then OutTextXY(MX0+100, 248+6*8, Nstr0(Ships^[ShpNum]^.Sup));
          if Ships^[ShpNum]^.T<>T then OutTextXY(MX0+100, 248+3*8, Nstr0(Ships^[ShpNum]^.T));
          if Ships^[ShpNum]^.D<>D then OutTextXY(MX0+100, 248+4*8, Nstr0(Ships^[ShpNum]^.D));
          if Ships^[ShpNum]^.M<>M then OutTextXY(MX0+100, 248+5*8, Nstr0(Ships^[ShpNum]^.M));
        end else 
         if (TTurn^.data^.xyplan[number,1]=x_) and (TTurn^.data^.xyplan[number,2]=y_) then {was over planet, {Refit?}
         if (mission = 9) and (Race[RealShipOwner(ShpNum)]=1) and (fuel>0) and (Ships^[ShpNum]^.name[20]='!') then begin 
          Clear(640-6*8, 248+7*8, 639, 255+7*8); {4.1.28}
          SetColor(lightgreen);
          OutTextXY(640-6*8, 248+7*8, 'Refit');
          OutTextXY(MX0+100, 248+2*8, Nstr0(Ships^[ShpNum]^.fuel));
          with (Ships^[ShpNum]^) do begin
            Clear(MX0,215,639,247);
            OutTextXY(MX0,215,'New Equipment:');
            if (El<>-1) then
            begin
              s:='';
              str(Hulls[hull].engines,s);
              s:=s+' ';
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
          end;
        end;    
      end; 
   end else if (ShpNum=0) and (showF_) then begin {_F Forecast}  
        SetColor(LightGray);
        Clear(0,0,MX0-17,21);
        s := 'N: '+NStr0(N_)+' | T: '+NStr0(T_)+' | D: '+NStr0(D_)+' | M: '+NStr0(M_)+
        ' | $: '+NStr0(funds)+' | S: '+NStr0(supplies);
        OutTextXY(5,5,copy(s, 1, min(length(s),59)));
        s := 'C: '+NStr0(colonists_)+' ('+NStr0(Cstat)+'%) | ';
        if natives >0 then s := s+'N: '+NStr0(natives)+' '+copy(NatRace[NRace],1,3)+' ('+Nstr0(Nstat)+'%) | ';
        if tr[0]>0 then s:=s+'Tp: '+NStr0(tr[0])+' | ';
        if tr[12]>0 then s:=s+'F: '+NStr0(tr[12])+' | ';
        s:=s+'$+S: '+NStr0(funds+supplies);
        OutTextXY(5,13,copy(s, 1, min(length(s),59)));
        ShowShips(today+1,108+23*8,showF_, @Ships^);  {Moved up here}
        if (templtype=LockS) then begin {Ship View next Turn}
          i := (templock and LockLO);
          if (Ships^[i] <> NIL) then begin
            Clear(MX0-8*8,248,MX0-17,248+10*8);
            SetColor(LightGray);
            OutTextXY(MX0-8*8, 248, 'F'+#39+'cast');
            {4.1.76: the cargo after the next host run; -1 (not known) as '?', was -1 and ZERO}
            if (TTurn^.data^.ship[i]<>nil) and (TTurn^.data^.ship[i]^.fuel<>-1) and (Ships^[i]^.fuel<1) then begin
              SetColor(lightred);
              OutTextXY(MX0-7*8, 248+2*8, 'ZERO');
              SetColor(LightGray);
            end else
              OutTextXY(MX0-7*8, 248+2*8, FcastStr(Ships^[i]^.fuel));
            OutTextXY(MX0-7*8, 248+3*8, FcastStr(Ships^[i]^.T));
            OutTextXY(MX0-7*8, 248+4*8, FcastStr(Ships^[i]^.D));
            OutTextXY(MX0-7*8, 248+5*8, FcastStr(Ships^[i]^.M));
            OutTextXY(MX0-7*8, 248+6*8, FcastStr(Ships^[i]^.Sup));
            OutTextXY(MX0-7*8, 248+7*8, FcastStr(Ships^[i]^.colonists));
            OutTextXY(MX0-7*8, 248+8*8, FcastStr(Ships^[i]^.credits));
            if ((Ships^[i]^.Bays) >0) or ((Ships^[i]^.Launchers) >0) then
              OutTextXY(MX0-7*8, 248+9*8, FcastStr(Ships^[i]^.TFNum)); 
          end;
        end;
   end else if (ShpNum=0) and not (showF_) then  begin {_F1} 
       Clear(MX0,72,639,358);
       showPlanetorNot(MX0,72,x_,y_,turn);
       SetColor(LightGray);
       OutTextXY(MX0,108+0*8,'Neut : '+NStr0(N_)) ;
       OutTextXY(MX0,108+1*8,'Trit : '+NStr0(T_)) ;
       OutTextXY(MX0,108+2*8,'Dura : '+NStr0(D_)) ;
       OutTextXY(MX0,108+3*8,'Moly : '+NStr0(M_)) ;
       OutTextXY(MX0,108+4*8,'Colo : '+NStr0(colonists_)+' '+Nstr0(Cstat)+'%') ;
       if natives>0 then
          OutTextXY(MX0,108+5*8,copy(NatRace[NRace],1,4)+' : '+NStr0(natives)+' '+Nstr0(Nstat)+'%') ;
       OutTextXY(MX0,108+6*8,'Fund : '+NStr0(funds));
       OutTextXY(MX0,108+7*8,'Supp : '+NStr0(supplies));
       OutTextXY(MX0,108+8*8,'Mins : '+NStr0(T_+D_+M_)) ;
       OutTextXY(MX0,108+9*8,'S.+F.: '+NStr0(funds+supplies)) ; 
      
      { Show torpedos } 
      for i:=1 to IIF(ADDON.NU,11,10) do
        OutTextXY(MX0,108+10*8+i*8,Torps[i].name+'   : '+NStr0(tr[i])) ;
      OutTextXY(MX0,108+10*8+(IIF(ADDON.NU,11,10)+1)*8,'Fighters : '+NStr0(tr[12])) ;
      { Ships Here }
      OutTextXY(MX0,108+24*8,'Ships at Position:');
      ShowShips(today+1,108+23*8,showF_, @Ships^); 
      
    end;
    
   
   {dealocate ships}
   for i:=1 to NUM_SHIPS do
      if (Ships^[i]<>nil) then Dispose(Ships^[i]);
   FreeMem(Ships, sizeof(Ships^));
   
   {restore old values}
   ltype := templtype;
   turn  := tempturn;
   player := tempplayer;
   CloneID := tempCloneID;
      
   if (lplan <> nil) then begin
      lplan := templplan;
      if (lbase <> nil) then lbase := templbase;
   end;
     
   if (forceBase) then lbase:=nil;
   if (forcePlanet) then lplan:=nil;
   ShowUpgradeCosts := tempShowUpgradeCosts;

   bldN[bldH] := tempbldN[bldH];
   bldN[bldE] := tempbldN[bldE];
   bldN[bldW] := tempbldN[bldW];
   bldN[bldT] := tempbldN[bldT];
   lock := templock;
   
end;



procedure ShowShips(turn__ :int; ly_ :int; showF_ : boolean; TempShipsPtr: stptr);
var     TempShips             : shipTable;
        ShipSortTablePtr      : ^ShipSortArray ;
        ShipSortTableIndex    : word;
        {ShipSortTableType     : word;}
        ShipSortTableLock     : boolean;
        x,y,i,j,k,l,n         : int;
        s                     : string[8];
        ss                    : string;
        h                     : sptr;
        p                     : pptr;
        fa, fc                : int;
        swap                  : ShipSortRecord;
        towed,ObjN            : int;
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
    end;
  end;
  function MarkOffsetY(t:MarkType) : int;
  begin
    MarkOffsetY:=0;
    if (t=mrkFlag) or (t=mrkGrave) or (t=mrkCactus) then
      begin
        MarkOffsetY:=3;
      end;
  end;        
  function ShipIsHere2 (i,x,y,turn_:int) : boolean;
  var   h       : sptr;
  begin
    h:=TempShips[i];
    ShipIsHere2:=(h<>nil) and (h^.when=turn_) and (h^.x=x) and (h^.y=y);
  end; 
  function UnderTow (id,turn_:int) : int;       { tower's id or 0 }
  var   i       : int;
        h1      : sptr;
  begin
    UnderTow:=0;
    for i:=1 to NUM_SHIPS do
    begin
      h1:=TempShips[i];
      if (h1<>nil) and (h1^.when=turn_) and
         (h1^.mission=7) and (h1^.tow_ship=id) then
        begin UnderTow:=i; Exit end;
    end;
  end;

  function GoToShipXYSorted (var h:sptr; x,y,k:int) : int;
  var   i       : int;
  begin   
    if (k>0) and (ShipSortTableIndex > 0) and (k<=ShipSortTableIndex ) then
    begin
      h:=TempShips[ShipSortTablePtr^[k].id];
      GoToShipXYSorted:=ShipSortTablePtr^[k].id or LockS;
      Exit;
    end; 
    h:=nil;
    GoToShipXYSorted:=0;
  end;  
  
begin
(*   Clear(MX0,72,639,358); *)
  if not showF_ then if ly_=72 then Clear(MX0,ly_,639,430) else Clear(MX0,ly_+24,639,430); {_F1 or _F2}

  TempShips:=TempShipsPtr^;
  ObjN:=0;
  ShipSortTableIndex :=0;
  k := 0;

  x:=mmx;
  y:=mmy;

  New(ShipSortTablePtr);
  FillChar(ShipSortTablePtr^, Sizeof(ShipSortTablePtr^), 0);

  for i:=1 to NUM_SHIPS do
  if ShipIsHere2(i,x,y,turn__) then begin
   inc(ShipSortTableIndex);
   ShipSortTablePtr^[ShipSortTableIndex].id   := i;
   ShipSortTablePtr^[ShipSortTableIndex].key  := 0;
   ShipSortTablePtr^[ShipSortTableIndex].key2 := 0;
   ShipSortTablePtr^[ShipSortTableIndex].icon := NO_ICON;
   ShipSortTablePtr^[ShipSortTableIndex].color:= NO_COLOR;
   inc(ObjN);
  end;

  { Sort by battle order }  
  if (ShipSortTableType > 0) then begin
    {Prepare key for battle order}
    if (ShipSortTableType = 1) and not Addon.NU then   {4.1.73: battle order of PHost / THost}
    for i := 1 to ShipSortTableIndex do
      BattleOrderSortKey(TempShips[ShipSortTablePtr^[i].id],ShipSortTablePtr^[i],PlanetBattleOrderAt(x,y))
    else
    if (ShipSortTableType = 1) then
    for i := 1 to ShipSortTableIndex do
    with TempShips[ShipSortTablePtr^[i].id]^ do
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
          if (fc<0) then begin
            ShipSortTablePtr^[i].icon  := ICON_SHIP_BEFORE_PLANET;
            ShipSortTablePtr^[i].color := COLOR_SHIP_BEFORE_PLANET;
          end else begin
            ShipSortTablePtr^[i].icon  := ICON_SHIP_AFTER_PLANET;
            ShipSortTablePtr^[i].color := COLOR_SHIP_AFTER_PLANET;
          end;  
        end else  { (fa=0) and (fc >= -99) and (fc <= 999) FALSE }
        begin  
          ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].Id + 2000; { agressive but FC not set }
          ShipSortTablePtr^[i].icon  := ICON_SHIP_NO_FC;
          ShipSortTablePtr^[i].color := COLOR_SHIP_NO_FC;
        end;  
      end else { (mission = 4) or (enemy <> 0) FALSE}
      begin
        ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].id + 3000; { can fight but not willing  }
        ShipSortTablePtr^[i].icon  := ICON_SHIP_NO_FIGHT;
        ShipSortTablePtr^[i].color := COLOR_SHIP_NO_FIGHT;
      end else { (weapons>1) or (bays>0) or (launchers>0) FALSE}
      begin
        ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].id + 4000; { cannot fight  }
        ShipSortTablePtr^[i].icon  := ICON_SHIP_PASSIVE;
        ShipSortTablePtr^[i].color := COLOR_SHIP_PASSIVE;
      end else {(fuel > 0) FALSE}
      begin
        ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].id + 5000; { ships without fuel }
        ShipSortTablePtr^[i].icon  := ICON_SHIP_NO_FUEL;
        ShipSortTablePtr^[i].color := COLOR_SHIP_NO_FUEL;
      end 
    end else { (fuel <>-1) and (mission <> -1) and (enemy <> -1) and (fcode <>#$FF#$FF#$FF) FALSE}
      ShipSortTablePtr^[i].key := ShipSortTablePtr^[i].id + 6000; { enemy ships }

    { Prepare key for hull id}
    if (ShipSortTableType = 2) then
    for i := 1 to ShipSortTableIndex do
    with TempShips[ShipSortTablePtr^[i].id]^ do
    if (hull <> -1)and(owner <> -1) then
    begin
      ShipSortTablePtr^[i].key  := hull;
      ShipSortTablePtr^[i].key2 := ShipSortTablePtr^[i].id;
      if (OwnShipDesign(player,hull)) then
      begin
        ShipSortTablePtr^[i].icon  := ICON_SHIP_OWN_DESIGN;
        ShipSortTablePtr^[i].color := COLOR_SHIP_OWN_DESIGN;
      end;
    end else      {unknown hull}
    begin
      ShipSortTablePtr^[i].key  := 200;
      ShipSortTablePtr^[i].key2 := ShipSortTablePtr^[i].id;
    end;

    { Prepare key for tow }
    if (ShipSortTableType = 3) then
    for i := 1 to ShipSortTableIndex do
    with TempShips[ShipSortTablePtr^[i].id]^ do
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
        if (towed > 0) then begin
          if (ShipSortTablePtr^[towed].key > 2000)or(ShipSortTablePtr^[towed].key = 0) then
              ShipSortTablePtr^[towed].key := ShipSortTablePtr^[i].id * 2 + 1;
          if (ShipSortTablePtr^[towed].icon = NO_ICON) then
              ShipSortTablePtr^[towed].color := COLOR_SHIP_TOWED
          else     
              ShipSortTablePtr^[towed].color := COLOR_SHIP_TOWED_BY_TWO_SHIPS;
          if (TempShips[ShipSortTablePtr^[towed].id]^.warp > 0) and
             (ShipSortTablePtr^[towed].color = COLOR_SHIP_TOWED) then
            ShipSortTablePtr^[towed].color := COLOR_SHIP_TOWED_HAS_WARP;
          if (ShipSortTablePtr^[towed].icon = NO_ICON) then
            ShipSortTablePtr^[towed].icon  := ICON_SHIP_TOWED;
        end;
      end;
    end else { (mission <> -1)and(tow_ship <> -1) FALSE }
    begin
      if ( UnderTow(ShipSortTablePtr^[i].id,turn__) > 0) then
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
    end else
    if (ShipSortTablePtr^[j].key = ShipSortTablePtr^[i].key) then
    if ShipSortTablePtr^[j].key2 < ShipSortTablePtr^[i].key2 then
    begin
      swap := ShipSortTablePtr^[j];
      ShipSortTablePtr^[j] := ShipSortTablePtr^[i];
      ShipSortTablePtr^[i] := swap;
    end;
  end; {if ShipSortTableType>1}

  {show ships}
  if not showF_ then if ly_=72 then showPlanetorNot(MX0,72,x,y,turn); (* Shift F2, Else Shift F1 *)
  l:=ly_+24;
  ss := '';
  while ((k<=ObjN) and (k<=28)) do      {why 28?}
  begin
      n:=GoToShipXYSorted(h,lx,ly,k);
      if h<>nil then
      begin
        SetColor(RaceColor[h^.owner,_S_]);
        with h^ do
        begin
          if hull<>-1 then
          if owner=player then 
            if showF_ then ss := ss+NStr(n AND LockLo)+' '+copy(name,1,8)+' | '
            else begin
              OutTextXY(MX0+8,l,NStr(n AND LockLo));
              OutTextXY(MX0+40,l,name);
          end else if showF_ then
            ss := ss+NStr(n AND LockLo)+' '+copy(Hulls[hull].name,1,8)+' | '
          else begin
            OutTextXY(MX0+8,l,NStr(n AND LockLo));
            OutTextXY(MX0+40,l,Hulls[hull].name);
          end
          else begin
            if mass=-1 then s:='' else s:=' ('+NStr0(mass)+'kt)';
            if showF_ then 
              ss := ss+'Ship '+NStr0(n and LockLo)+s+' | '
            else
              OutTextXY(MX0+8,l,'Ship '+NStr0(n and LockLo)+s);
        end;
          if (ShipSortTablePtr^[k].icon <> NO_ICON) and not showF_ then
          begin
            SetColor(ShipSortTablePtr^[k].color);
            DrawMark (MX0+0-5+8,l+4+MarkOffsetY(ShipSortTablePtr^[k].Icon),
                     ShipSortTablePtr^[k].color,
                     ShipSortTablePtr^[k].Icon);
          end;  
        end;
    end;
  inc(l,8);
  inc(k);
  end;
  
  if showF_  then begin       {Quapla small font here}
      Clear(0,459,MX0-17,480);
      if ((length(ss)-3) < 60) then 
        OutTextXY(5,468,copy(ss,1,min((length(ss)-3),59)))
      else if ((length(ss)-3) < 120) then begin
        OutTextXY(5,460,copy(ss,1,min((length(ss)-3),59)));
        OutTextXY(5,468,copy(ss,60,min((length(ss)-62),59)));
      end else begin
        SetTextStyle(SmallFont,HorizDir,4);
        OutTextXY(2,460,copy(ss,1,min((length(ss)-3),101)));
        OutTextXY(2,468,copy(ss,102,min((length(ss)-104),101)));
        SetTextStyle(DefaultFont,HorizDir,1);
      end;
  end;
  Dispose(ShipSortTablePtr);
end;


procedure ShowShipsNextTurn;
var
{   TempShips: shipTable;}
  Ships  : ^shipTable; {Need this to move ships}
      TempPlanet: PRec;
   TempBase  : BRec;
   templplan : pptr;
   templbase : bptr;
 
   templtype,i : int;
   tempturn  : int;
   tempCloneID :int;
   tempplayer  :int;
   tempbldN  : array [bldType] of byte;
   tempShowUpgradeCosts : boolean;
   tempSWPlan,forceBase: Boolean;
  number : word;
   h1           : sptr;
   x,y :int;
   N,T,D,M,supplies,funds,colonists: long;
begin
  x:=mmx;
  y:=mmy;
  if (turn<>today) then exit;
  if (lplan= nil) then begin
    number:=PSearchXY(x,y);
    if (number<>0) then
    if (TTurn^.data^.planet[number] <> nil) then begin 
      lplan:=TTurn^.data^.planet[number];
      lock := number;
    end;
  end;
  if (lplan <>nil) then begin
    if (ltype=LockP) then  number:=lock and LockLo
    else number:=PSearchXY(x,y);
    if (number=0) or (number>NUM_PLANETS) then Exit;
      {check for base}    
    if (lbase=nil) then 
    if (TTurn^.data^.base[number]<>nil) then begin 
      lbase:=TTurn^.data^.base[number];
      forceBase:=True;
    end;
  end;

   {store values}
   templtype   := ltype;
   tempturn    := turn;
   tempplayer  := player;
   tempCloneID := CloneID;
   tempShowUpgradeCosts := ShowUpgradeCosts;
   tempSWPlan := SWPlan;
   {make proxy planet}
   turn      := today+1;
   CloneID   := 0;           {no cloning}
  { player    := 20;} {make read only mode}
   
   {copy current planet}
   if (lplan <> nil) then begin
   ltype      := LockP;
   templplan  := lplan;
   TempPlanet := lplan^;
   lplan      := @TempPlanet;
   if (lplan^.colonists<=0) then begin 
    lplan^.owner  :=player; 
    lplan^.colonists:=0; 
    lplan^.Ctax :=0; 
    lplan^.Cstat  :=80;
    lplan^.supplies :=0;
    lplan^.funds  :=0;
   end;
   if (lbase <> nil) then begin
    templbase  := lbase;
    TempBase   := lbase^;
    lbase      := @TempBase;
   end;
   end;  

   
    {alocate and copy all ships}
   CheckMem(sizeof(Ships^)); GetMem(Ships, sizeof(Ships^));
   for i:=1 to NUM_SHIPS do
   begin
      h1:=TTurn^.data^.ship[i];
      if (h1<>nil) then
      begin
        New(Ships^[i]);
        Ships^[i]^:= h1^;
        if (Ships^[i]^.owner=player) and (Ships^[i]^.mission>=900) then
        begin {4.0.27: the real mission; the megacredits are off the ship already}
          Dec(Ships^[i]^.mission,900);
          Ships^[i]^.tow_ship:=0;
        end;
        if (Ships^[i]^.when = today) then
          Ships^[i]^.when := today+1;
      end
      else
        Ships^[i] := nil; {No ship data}
   end;
   RunHost(number,@Ships^);
   ShowShips(today+1,72,FALSE, @Ships^);
   {dealocate ships}
   for i:=1 to NUM_SHIPS do
      if (Ships^[i]<>nil) then Dispose(Ships^[i]);
   FreeMem(Ships, sizeof(Ships^));

   {restore old values}
   ltype := templtype;
   turn  := tempturn;
  { player := tempplayer;}
   CloneID := tempCloneID;
 
   if (lplan <> nil) then begin
      lplan := templplan;
      if (lbase <> nil) then lbase := templbase;
   end;
   
   if (forceBase) then lbase:=nil;
   ShowUpgradeCosts := tempShowUpgradeCosts;
end;

function MineSim (ship:int; TempShipsPtr: stptr) : int;
    {ship: 0: Show Mine sims
     ship: ship-id Returns ammount of swept mines -> Torpedos, ship is inside}
    {TODO: sweeprange from config -ok (really OK?)
        fighter-sweep -OK
        Robot-Bonus -OK
        Mine-FCs -OK
        no sweep in IONS -OK}
var i,j,field,free,return:integer;
    m,m1:mptr;
    s:sptr;
    mine2:^MineTable;
    scooped:array[1..NUM_SHIPS] of int;
    shipok:array[1..NUM_SHIPS] of BOOLEAN;
    xx,yy,xx1,yy1,sweep1,cfree:int;
    TargetField,trace,tweb,anz:int;
    r1,r2,d,a:real;
    UnitsPerTorp:double;


  procedure MineSimDecay;
  var i:integer;
  begin
    for i:=1 to NUM_MINES do begin           
      m:=mine2^[i];
      if (m<>NIL) then begin
        {4.0a19: was the PHost formula for every host; DecayMineUnits is the
         same for PHost and takes the THost formula for THost and planets.nu}
        m^.units:=MaxL(DecayMineUnits(m^.units,(m^.web and 1=1)),0);
      end;
    end;
  end;

begin
  if ship = MyMineSim[1] then begin
    Minesim := MyMineSim[2];
    exit;
  end else MyMineSim[1] := ship;
  
  return := 0;
  
  if (ship =0) then begin         { Nur für Minesim-Anzeige nötig}
    MouseMove;
    MouseDisabled:=True;
    MouseOff;
    SetViewPort(0,0,479,479,ClipOn);
  end;
  
  for i:=1 to NUM_SHIPS do begin
    scooped[i]:=0;
    shipok[i]:=TRUE;
    s:=TempShipsPtr^[i];
    if (s<>NIL) then begin
      if (((s^.mission=2) and (s^.fcode='msc')) or
        ((s^.mission=ExtMissionsStartAt+3))) then
        shipok[i]:=False;
    end;
  end;
  
  CheckMem(sizeof(Mine2^)); GetMem(Mine2, sizeof(Mine2^));
  for i:=1 to NUM_MINES do begin
    m:=TTurn^.data^.mines[i];
    if ((m<>NIL) and (m^.units>0)) then begin
      New(mine2^[i]);
      mine2^[i]^:=m^;
    end else
      mine2^[i]:=NIL;
  end;

   { Phase 0: Guess Mine-Alliances }
   for j:=1 to NUM_MINES do begin
      m1:=mine2^[j];
      if (m1<>NIL) then if (m1^.when=today) and (m1^.owner=player) then begin {was <>, fixed}
         r1:=sqrt(m1^.units);
         for i:=1 to NUM_MINES do begin
            m:=mine2^[i];
            if (m<>NIL) then if ((m^.owner<>player) and
                (not IsAllied(2,m1^.owner,m^.owner)) and
                (m1^.web=m^.web) and (m^.when=today)) then begin
               d:=sqrt(Distance2(m1^.x,m1^.y,m^.x,m^.y));
               r2:=sqrt(m^.units);
               if (d<r1+r2) then begin               {was (d<=r1+r2-2) why?}
                  alliance[2,m1^.owner,m^.owner]:=3;
                  alliance[2,m^.owner,m1^.owner]:=3;
               end;
            end;
         end;
      end;
   end;
   
  { Phase 1b: Decay is after Lay/Sweep, see Donovans, PHOST before }
  if (PHOST) then MineSimDecay;

  { Phase 2: lay  }
  for j:=1 to NUM_SHIPS do begin
    s:=TempShipsPtr^[j];
    if (s<>NIL) then if ((s^.when>turn-1) and (s^.launchers>0) and (s^.fuel>0)) then begin
      anz:=s^.TFnum;
      tweb:=0;
      TargetField:=-1; {No mine lay}
      trace:=realshipowner(j);
      if ((s^.mission=3) or ((Race[realshipowner(j)]=7) and (s^.mission in [9,ExtMissionsStartAt+11]))) then begin
        if (s^.mission=3) then tweb:=0 else tweb:=1;
        { FC codes }
        if (s^.fcode='mdq') then anz := s^.TFnum div 4;
        if (s^.fcode='mdh') then anz := s^.TFnum div 2;
        if (s^.fcode[1]='m')AND(s^.fcode[2]='d')AND
            (s^.fcode[3] in ['1','2','3','4','5','6','7','8','9' ]) then
            anz:=MinL( (ord(s^.fcode[3])-ord('0'))*10, s^.TFnum);
        if (s^.fcode='md0') then anz := MinL(100,s^.TFnum);
        TargetField:=0;
      end;
      if ((s^.mission-ExtMissionsStartAt) in [1,2]) then begin
        if (s^.mission=ExtMissionsStartAt+1) then tweb:=0 else tweb:=1;
        if (s^.intr_ship>0) then anz:=MinL(anz,s^.intr_ship);
        if (s^.tow_ship>0) then trace:=s^.tow_ship;
        TargetField:=0;
      end;
      if ((s^.mission-ExtMissionsStartAt) in [16,17]) then begin
        if (s^.mission=ExtMissionsStartAt+16) then tweb:=0 else tweb:=1;
        if (s^.intr_ship>0) then anz:=MinL(anz,s^.intr_ship);
        TargetField:=s^.tow_ship;
        shipok[j]:=False;
      end;
      if ((tweb>0) and (Race[Realshipowner(j)]<>7)) then begin
        shipok[j]:=False;
        continue;                               {next ship}
      end;
      if (ship=j) then begin 
        return := -anz;       {genau dieses Schiff suche ich}
        break;                {keine weiteren schiffe}
      end;
      if (TargetField<0) then continue;              {kein Minenlegen, next ship}
      field:=0;
      free:=0;
      for i:=1 to NUM_MINES do begin
        m:=mine2^[i];
        if (m<>NIL) and (m^.units>0) then begin
          r1:=distance(s^.x,s^.y,m^.x,m^.y);
{          writeln('i:',i,' m-unit:',Trunc(sqrt(m^.units)),' Distance:',distance(s^.x,s^.y,m^.x,m^.y),
          ' MX:',m^.x,' MY:',m^.y,' Ship: ',s^.ship_id,' SX:',s^.x,' SY:',s^.y,' Inside:',(sqrt(m^.units)>=r1)=TRUE); 
         if (sqrt(m^.units)>=r1) then
          writeln('in Minefied:', i,' C-F B4:',field,' Lay for:',TargetField,' TWeb: ',tweb,'=',m^.web and 1,
            ' Dist: ',int(round(r1)),' Owner: ',trace,'=',m^.owner,' Ship:',s^.ship_id); }
          if ((sqrt(m^.units)>=r1) and (tweb=(m^.web and 1)) and (trace=m^.owner) and
             ((TargetField=i) or (TargetField=0))) then begin
               if field=0 then begin field:=i; r2:=r1; end
               else if (r1<r2) then begin field:=i; r2:=r1; end;   {Field closer to ship?}
          end;
        end else if (free=0) then free:=i;
      end;
      if ((field=0) and (TargetField=0)) then begin
        field:=free;
        if (mine2^[free]=NIL) then New(mine2^[free]); 
        m:=mine2^[free];
        m^.units:=0;      {to be filled later}
        m^.x:=s^.x;
        m^.y:=s^.y;
        m^.owner:=trace;
        m^.web:=tweb;
      end;
      if ((field=TargetField) or ((field>0) and (TargetField=0))) then begin
{        writeln('Field: ',field,' TF: ',TargetField,' TWeb: ',tweb,' Dist: ',int(round(r2)),
          ' Units B4: ',Trunc(sqrt(m^.units)),' Anz: ',(anz),' Ship: ',j); }
        m:=mine2^[field];
        UnitsPerTorp := minL(UnitsPerTorpRate[realshipowner(j)],UnitsPerTorpRate[trace]) /100.0;
        m^.units:=m^.units+(anz*round(UnitsPerTorp *s^.Tl* s^.Tl ));
      end;  
      if (s^.when > TTurn^.data^.ship[j]^.when) then dec(s^.TFnum,anz); {Torpedos vermindern für Temp-Schiffe}      
      if ((field>0) and (mine2^[field]<>NIL)) then begin
        shipok[j]:=True;
        m1:=mine2^[field];
        r1:=sqrt(m1^.units);
        for i:=1 to NUM_MINES do begin
          m:=mine2^[i];
          if ((m<>NIL) and (not IsAllied(2,m1^.owner,m^.owner)) and (m1^.web=m^.web)) then begin
            d:=sqrt(Distance2(m1^.x,m1^.y,m^.x,m^.y));
            r2:=sqrt(m^.units);
            if (d<=r1+r2) then begin
              anz:=0;
              if (d<0.1) then begin
                if (r1<r2) then begin
                  anz:=m1^.units;
                end else begin
                  anz:=m^.units;
                end;
              end else begin
                a:=(r1*r1-r2*r2+d*d)/(2*d);
                if (a<0) then anz:=m1^.units
                else if (a>d) then anz:=m^.units
                else anz:=Trunc(r1*r1-a*a);
              end;
              if (anz>0) then begin
{               Writeln('EX: ',field,' ',i,' ',anz);}
                m1^.units:=m1^.units-anz;
                m^.units:=m^.units-anz;
                r1:=sqrt(m1^.units);
                Abs2Scr(m1^.x,m1^.y,xx1,yy1);
                Abs2Scr(m^.x,m^.y,xx,yy);
                if (ship=0) then begin            {nur für Minesim}
                  SetColor(DarkGray);
                  SetLineStyle(SolidLn,0,NormWidth);
                  DrawWLine(xx,yy,xx1,yy1,True);
                end;
              end;
            end;
          end;
        end;
      end;
    end;
  end;
  
  { Phase 3: sweep+scoop }
  for j:=1 to NUM_SHIPS do begin
    s:=TempShipsPtr^[j];
    if (s<>NIL) then if (s^.when>turn-1) and ((s^.fuel>0) or (s^.intr_ship<>-1)) then begin
      if s^.fuel>0 then
      if (s^.mission in [2,ExtMissionsStartAt+3]) then sweep1:=s^.weapons*s^.Wl*s^.Wl
                                                  else sweep1:=0
      else if (s^.mission<0) {and (intr_ship<>-1)} then   {enemy ship -1 -> no try sweep}
        if s^.hull<1 then sweep1:=0          {4.1.80: hull not known}
        else if (s^.Wl<0) then sweep1:=hulls[s^.hull].weapons*(s^.intr_ship+1)*(s^.intr_ship+1)
        else sweep1:=hulls[s^.hull].weapons*s^.Wl*s^.Wl; 
      if sweep1=0 then continue;    {no sweep, next ship}
{      writeln('ID:',s^.ship_id,' Sweep:',sweep1,' intr:',s^.intr_ship);}
      r2:=0; {not in ion storm}
      for i:=1 to 50 do begin
        if (TTurn^.data^.ion[i]<>NIL) then begin
          with TTurn^.data^.ion[i]^ do
          r1:=distance(s^.x,s^.y,x+Round(sin(heading*Pi/180.0)*long(warp*warp)),
                                   y+Round(cos(heading*Pi/180.0)*long(warp*warp)))-radius;
          if r1<0 then r2:=r1;
        end;
      end;
      for i:=1 to NUM_MINES do begin
        m:=mine2^[i];
        if (m<>NIL) then if (m^.units>0) then begin
          r1:=Trunc((distance(s^.x,s^.y,m^.x,m^.y))-sqrt(m^.units));
      
          { sweep }
          if (r2>=0) then begin      {sweep, not inside ionstorm}
            if ((not IsAllied(2,m^.owner,realshipowner(j))) and (sweep1>0)) then begin
              if ((m^.web and 1=0) and (r1<=PlCfg(pSweepRange,sweeprange,realshipowner(j)))) then begin   {Mines?}  {4.1.73: per player}
                m^.units:=MaxL(0,m^.units-sweep1*PlCfg(pSweepRate,SweepRate,realshipowner(j)));
                shipok[j]:=TRUE;
              end else if (r1<=PlCfg(pWebSweepRange,websweeprange,realshipowner(j))) then begin   {WEBS?}  {4.1.73: per player}
                m^.units:=MaxL(0,m^.units-long(sweep1*PlCfg(pWebSweepRate,WebSweepRate,realshipowner(j))));
                shipok[j]:=TRUE;
              end;
              if (s^.bays>0) and (FighterSweepRate[realshipowner(j)]>0) and not HardenedMines(m^.owner) then begin  {4.1.29}
                 if (m^.web and 1=0) and (r1<=FighterSweepRange[realshipowner(j)]) then begin
                      m^.units:=MaxL(0,m^.units-s^.TFnum*FighterSweepRate[realshipowner(j)]);
                      shipok[j]:=TRUE;
                 end;
                 if (AllowColoniesSweepWebs) and (m^.web and 1=1) and (r1<=FighterSweepRange[realshipowner(j)]) then begin
                      m^.units:=MaxL(0,m^.units-s^.TFnum*FighterSweepRate[realshipowner(j)]);
                      shipok[j]:=TRUE;
                 end;
              end;
            end;
          end;

          { scoop }
          anz:=0;
          if ( IsAllied(2,RealshipOwner(j),m^.owner) and (s^.launchers>0) and (r1<=0)) and (s^.weapons>0) then begin
            cfree:=Hulls[s^.hull].cargo-s^.T-s^.D-s^.M-s^.Sup-s^.colonists-s^.TFnum-scooped[j];
            if ((s^.mission=ExtMissionsStartAt+3) and ((s^.tow_ship=i) or (s^.tow_ship=0))) then begin
              if (s^.intr_ship>0) then anz:=MinL(cfree,s^.intr_ship)
              else anz:=cfree;
            end;
            if ((s^.mission=2) and (s^.fcode='msc')) then begin
              anz:=cfree;
            end;
             UnitsPerTorp := minL(UnitsPerTorpRate[realshipowner(j)],UnitsPerTorpRate[m^.owner])/100.0;
            if (anz>0) then begin
              { writeln('Scoop ',j,' ',i,' ',anz,' '); }
              if (anz*s^.Tl*s^.Tl*UnitsPerTorp)>m^.units then begin
                anz:=(m^.units DIV ( round(s^.Tl*s^.Tl*UnitsPerTorp)));
                m^.units:=0;
              end else begin
                m^.units:=m^.units-anz*round(s^.Tl*s^.Tl*UnitsPerTorp);
              end;
              if (anz>0) then begin
              {writeln('Scoop ',j,' ',i,' ',anz,' '); }
                scooped[j]:=scooped[j]+anz;
                shipok[j]:=TRUE;
                if (s^.when > TTurn^.data^.ship[j]^.when) then inc(s^.TFnum,anz); {Torpedos erhöhen für Temp-Schiffe}
                if (ship=j) then inc(return,anz);       {genau dieses Schiff suche ich}
              end;
            end;
          {if (ship=j) then writeln('Ship ',j,' Scooped: ',scooped[j],' Return: ',return,' '); }
          end;
        end;
      end; { end mines}
    end;
  end;
  
  { Phase 4: Decay is after Lay/Sweep, see Donovans, PHOST before }
  if (ship=0) then begin           {nicht mehr für Scoop-Amount nötig, nur noch MineSim Anzeige}
    if (NOT PHOST) then MineSimDecay;
    
    { Phase 5: Explosion }
    for i:=1 to NUM_MINES-1 do begin
      m:=mine2^[i];
      if (m<>NIL) then if (m^.web and 1=0) then begin
        for j:=i+1 to NUM_MINES do begin
          m1:=mine2^[j];
          if (m1<>NIL) and (m1^.web and 1=0) then begin
            if (not IsAllied(2,m^.owner,m1^.owner)) 
               and (sqrt(m^.units)+sqrt(m1^.units)>distance(m1^.x,m1^.y,m^.x,m^.y)) then begin
              while ((m<>NIL) and (m1<>NIL)) do begin
                dec(m^.units,1); dec(m1^.units,1);
                if (m^.units<=0) then m:=NIL;      {Exploded}
                if (m1^.units<=0) then m1:=NIL;
              end;
            end;
          end;
        end;
      end;
    end;
    
    for i:=1 to NUM_MINES do begin
      m:=mine2^[i];                {Simulated Data}
      m1:=TTurn^.data^.mines[i];  {Original Data}
      if (m<>NIL) then begin
        Abs2Scr(m^.x,m^.y,xx,yy);
  {      SetColor(IIF(showM,RaceColor[owner,_M_],Black));}
        SetColor(DarkGray);
        SetTextJustify(Centertext,TopText);
        if UseSmallFont then SetTextStyle(SmallFont,HorizDir,4);
        if (m^.units>0) then
          begin
          { DrawWCircle(xx,yy,trunc(Sqrt(MaxL(m^.units,0))*ratio2/ratio1)); for THOST/NU?}
          {Show Decayed Mines? Quapla - at last i think no, 24.5.13, Yes for PHost only, Quapla 17.12.17}
          if (PHOST) then 
            if (m^.web and 1=0) then m^.units:=Trunc(m^.units*(100.0-PlCfg(pMineDecayRate,MineDecayRate,m^.owner))/100.0)   {4.1.73: per player}
            else m^.units:=Trunc(m^.units*(100.0-PlCfg(pWebMineDecayRate,WebMineDecayRate,m^.owner))/100.0);
          DrawWCircle(xx,yy,Round(Sqrt(MaxL(m^.units,0))*ratio2/ratio1)); 
          if IsAllied(2,player,m^.owner) then DrawMark(xx,yy,DarkGray,mrkPoint)
                                         else DrawMark(xx,yy,DarkGray,mrkSkull);
          OutTextXY(xx,yy,'R: '+Nstr0(Round(Sqrt(MaxL(m^.units,0)))));
(*)          writeln('xx:',xx,' yy:',yy,' Minefield:',i,' r:',Round(Sqrt(MaxL(m^.units,0))),' B4:',
            Round(Sqrt(MaxL(TTurn^.data^.mines[i]^.units,0))));*)
          end
        else begin
          DrawMark(xx,yy,DarkGray,mrkCactus);
          OutTextXY(xx,yy,'Swept Out');
        end;
  {      if (i=39) or (i=105) then write(i,' ',TTurn^.data^.mines[i]^.units,' ',m^.units,' ',m^.web,
        ' ',m^.web and 1,' // '); Quapla}
        SetTextJustify(LeftText,TopText);
        if UseSmallFont then SetTextStyle(DefaultFont,HorizDir,1);
        SetColor(black);
      if (m1<>NIL) then begin             {Clear old Minefiled Data on Sceen}
          if (m^.web and 1=0) then m^.units:=Trunc(m1^.units*(100.0-PlCfg(pMineDecayRate,MineDecayRate,m^.owner))/100.0)   {4.1.73: per player}
          else m^.units:=Trunc(m1^.units*(100.0-PlCfg(pWebMineDecayRate,WebMineDecayRate,m^.owner))/100.0);
          DrawWCircle(xx,yy,Round(Sqrt(MaxL(m^.units,0))*ratio2/ratio1));
(*          writeln('Deleted Minefield:',i,' r:',Round(Sqrt(MaxL(m^.units,0))),' B4:',
            Round(Sqrt(MaxL(TTurn^.data^.mines[i]^.units,0))));*)
        end;
      end;
    end;
    for i:=1 to NUM_SHIPS do begin
      if not shipok[i] then begin
        s:=TempShipsPtr^[i];
        Abs2Scr(s^.x,s^.y,xx,yy);
        DrawMark(xx,yy,DarkGray,mrkFlag);
      end;
    end;
    SetViewPort(0,0,639,479,ClipOn);
    DrawMap(No);
    MouseDisabled:=False;
    MouseOn;
  end;                                      {End Ship=0}
  for i:=1 to NUM_MINES do
    if (mine2^[i]<>NIL) then Dispose(mine2^[i]); 
  FreeMem(Mine2, sizeof(Mine2^));
  {writeln('Ship ',j,' Scooped: ',scooped[j],' Return: ',return,' '); }
  MyMineSim[2] := return;
  Minesim := return;
end;

function ShowMineSim (ship : int) : int;
var   Ships  : ^shipTable; {Need this to move ships}
      i      : integer;
      h1     : sptr;
begin
  {alocate and copy all ships}

  CheckMem(sizeof(Ships^)); GetMem(Ships, sizeof(Ships^));
  for i:=1 to NUM_SHIPS do
  begin
    h1:=TTurn^.data^.ship[i];
    if (h1<>nil) then
    begin
      New(Ships^[i]);
      Ships^[i]^:= h1^;
        if (Ships^[i]^.owner=player) and (Ships^[i]^.mission>=900) then
        begin {4.0.27: the real mission; the megacredits are off the ship already}
          Dec(Ships^[i]^.mission,900);
          Ships^[i]^.tow_ship:=0;
        end;
      if (Ships^[i]^.when = today) then
        Ships^[i]^.when := today+1;
    end
    else
      Ships^[i] := nil; {No ship data}
  end;
  ShowMineSim:=Minesim(ship,@ships^);
  {dealocate ships}
   for i:=1 to NUM_SHIPS do
      if (Ships^[i]<>nil) then Dispose(Ships^[i]);
   FreeMem(Ships, sizeof(Ships^));
end;

end.
