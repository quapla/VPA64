{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{
*******************************************************************
* VPA4.PAS - Main Part - Misc
*
* $Id: vpa4.pas,v 1.27 2016/06/25 05:20:07 sfplanets Exp $
*
*
*******************************************************************
}

{$I switches.inc}
unit VPA4;

interface

uses TPCompat, ptcgraph, VPAData, AuxF, Building;

procedure SetTaxes (nat:boolean; var tax:int);                  { M.O.T. }
procedure WriteMiningRate;
procedure WriteMineral (M,y:int; N,Nc:long; Nm:int);
procedure WriteActivity (var ep:epln);
procedure WriteTaxes (tax,y:int);
procedure WriteIncome(id:int);
function MouseGetTarget (lcolor,lstyle:byte; ctrl:boolean) : boolean;   { sets mmx,mmy }
function NearestObject (var mx,my:int) : word;  { sets new mx,my }
procedure Ini_Init_CMistakes;
procedure MyMax;              { Handles Common Mistakes SHFT-F11 }
procedure Ini_Init_Addon;     { Handles Addons Quapla}
procedure Ini_Init_Help;
procedure PlanetInfo;
procedure BaseInfo;
procedure LastBuilt(var id:word);
procedure BaseStorage;
procedure MyCalc;
{procedure SimGA;}
procedure SimGroundAttack(Input:byte);
procedure SimOwnGroundAttack;
function DoChooseNumber(x,y,len,arrow: long; yes_no : Boolean; min_,max_,initnumber : long):long;
procedure GetTeleport(PlanN:int);
function GetTeleportDataTX(pl:int; var mineral:byte; var data:int) : int; {returns corresponding RX-Data}
function GetTeleportDataRX(pl:int; var mineral:byte; var data:int) : int; {returns corresponding TX-Data}
procedure ShowTeleport;
procedure ShowRules;
{$IFNDEF VPAMM}     {No Orbiter Addon for VPAMM}
procedure Orbiter;
{$ENDIF}

implementation

uses UtilExt, {4.1.73: A3}
     Manager, {4.1.82}
     NuGame, {4.1.1}
     Screen, Mouse, StrF, Keyboard, VPA2, INI,dos
{$IFDEF TASKS}
     ,Tasks 
{$ENDIF}
     ,Extfeat, UtilFmt
{$IFDEF VPACC}
     ,PHostM,VPACC,Hullfunc
{$ENDIF};


procedure WriteMiningRate;
  var   s               : string[3];
        c               : byte;
        b               : boolean;
  begin
    if lplan=nil then Exit;
    c := IIF((lplan^.when=turn) and (lplan^.when=lplan^.when0),cPInfo,cOPInfo);
    with lplan^ do
    begin
      if (Nc<>-1) and (Nm<>-1) and (Nc<>0) then
      begin
        Clear(MX0+12*8+1,308,MX0+15*8-1,315);
        Str(MiningRate(lplan,Nc,Nm,@b):3,s);
        SetColor(IIF(b, Yellow, c));
        OutTextXY(MX0+12*8,308,s);
      end;
      if (Tc<>-1) and (Tm<>-1) and (Tc<>0) then
      begin
        Clear(MX0+12*8+1,318,MX0+15*8-1,325);
        Str(MiningRate(lplan,Tc,Tm,@b):3,s);
        SetColor(IIF(b, Yellow, c));
        OutTextXY(MX0+12*8,318,s);
      end;
      if (Dc<>-1) and (Dm<>-1) and (Dc<>0) then
      begin
        Clear(MX0+12*8+1,328,MX0+15*8-1,335);
        Str(MiningRate(lplan,Dc,Dm,@b):3,s);
        SetColor(IIF(b, Yellow, c));
        OutTextXY(MX0+12*8,328,s);
      end;
      if (Mc<>-1) and (Mm<>-1) and (Mc<>0) then
      begin
        Clear(MX0+12*8+1,338,MX0+15*8-1,345);
        Str(MiningRate(lplan,Mc,Mm,@b):3,s);
        SetColor(IIF(b, Yellow, c));
        OutTextXY(MX0+12*8,338,s);
      end;
    end;
    SetColor(c);
  end;

procedure WriteMineral (M,y:int; N,Nc:long; Nm:int);
  var   s,s1,s2,s3      : string[6];
        sm              : array [1..2] of char absolute M;
        b               : boolean;
        oc              : byte;
  begin
    s:=''; s1:='     '; s2:='';
    oc := GetColor;
    if N>-1 then Str(N:5,s);
    if (Nc<>-1) and (Nc<>-2) then Str(Nc:5,s1);
    OutTextXY(MX0,y,sm+s+s1);
    if (Nm<>-1) {and (Nc<>0)} then
    begin
      Str(MiningRate(lplan,Nc,Nm,@b):3,s3);
      if b then SetColor(yellow);
      if (value(s3)<1) then s3:='   ';
      s2:=s3+'/'+NStrMax(Nm,2,'+');
    end;
    OutTextXY(MX0+8*12,y,s2);
    SetColor(oc);
  end;

procedure WriteActivity (var ep:epln);
  var   k       : byte;
  begin
    k:=ep.activity and 7;
    if k=0 then Exit;
    if k>5 then k:=0;
    SetColor(IIF(ep.when=turn,cPInfo,cOPInfo));
    OutTextXY(MX0,224,Industry[k]);
    OutTextXY(MX0,232,'    industrial');
    OutTextXY(MX0,240,'          activity');
  end;

procedure WriteIncome(id:int);
  var   l       : long;
  begin
    Clear(MX0+10*8,272,638,279);
    l:=PlanetIncome(lplan,id,TRUE);
    if l>0 then
    begin
      SetColor(IIF((lplan^.when=turn) and (lplan^.when=lplan^.when0),cPInfo,cOPInfo));
      if l-IIF(ADDON.NUNS,lplan^.factories,0)>=MaxIncome then SetColor(Yellow);   {4.1.30}
      OutTextXY(MX0,272,'Income  : '+NStr0(l));
    end;
  end;

procedure WriteTaxes (tax,y:int);
  var   s       : string[7];
  begin
    if tax=0 then s:='No' else s:=NStr(tax)+'%';
    OutTextXY(MX0,y,' Taxes: '+s);
  end;

procedure SetTaxes (nat:boolean; var tax:int);                  { M.O.T. }
  var   x,y,tax0  : int;
        number  : int;
        ch      : word;
        l       : int;
        s       : string[3];
  begin
    if (lplan=nil) or (lplan^.when<>today) or (nat and (lplan^.Nrace=0)) then Exit;
    {MouseOff;}
    MouseDisabled:=True;
    l:=0; if nat and not ShowMaxPop then l:=8;
    SetLineStyle(SolidLn,0,NormWidth);
    x:=MX0+8*8;
    y:=IIF(nat,160,200);
    Clear(MX0+11*8,y+l,639,y+7+l);
    tax0:=tax;
    number:=lock and LockLo;
    repeat
      WriteHChange(nat);
      WriteMaxPop(-1,0,0,0);
      Clear(MX0+8*8,y+l,MX0+12*8-1,y+7+l);
      WriteTaxes(tax,y+l);
      repeat ArrowBlink(592,y+l) until KeyPressed;
      ch:=ReadKey;
      case ch of
        $4B00   : if tax>0 then
                  begin
                    if KbdFlags and KbdShft=0 then dec(tax) else tax:=0;
                    WriteIncome(number);
                  end;
        $4D00   : if tax<100 then
                  begin
                    if KbdFlags and KbdShft=0 then inc(tax) else tax:=100;
                    WriteIncome(number);
                  end;
        $7300   : if tax>=10 then
                  begin
                    dec(tax,10);
                    WriteIncome(number);
                  end;
        $7400   : if tax<=90 then
                  begin
                    inc(tax,10);
                    WriteIncome(number);
                  end;
        ord('0')..ord('9') :
                  begin
                    GetStr1stKey:=ch;
                    s:=GetStr(x,y+l,3);
                    if GetStrKey=13 then
                    begin
                      tax := Value(s);
                      if tax<0 then tax:=0;
                      if tax>100 then tax:=100;
                      WriteIncome(number);
                    end;
                  end;
        $3B00   : begin
                    helpscr:=5;
                    Help;
                    helpscr:=0;
                    DrawMap(Yes);
                  end;
      end;
    until (ch=13) or (ch=27);
    {if ch=27 then tax:=tax0;}
    if tax<>tax0 then ChangeData(Pl,lock and LockLo);
    Clear(MX0+8*8,y+l,639,y+7+l);
    WriteHChange(nat);
    WriteTaxes(tax,y+l);
    SetColor(White);
    if nat then OutTextXY(MX0+8,160+l,'T')
           else OutTextXY(MX0+24,200+l,'x');
    WriteIncome(number);
    MouseDisabled:=False;
    {MouseOn;}
  end;

function MouseGetTarget (lcolor,lstyle:byte; ctrl:boolean) : boolean;   { sets mmx,mmy }
  var   ch,mEv0 : word;
        mdis0   : boolean;
        lock0,glx0,gly0,lx0,ly0 : int;
        x0,y0,x1,y1             : int;
        ack     : word;
  procedure DrawLine;
    begin
      if lcolor=0 then Exit;
      MouseOff;
      SetWriteMode(XORPut);
      SetColor(lcolor);
      Line(x0,y0,x1,y1);
      SetWriteMode(NormalPut);
      MouseOn;
    end;
  procedure NewPoint;
    begin
      DrawLine;
      WriteCoord;
      x1:=MouseX; y1:=MouseY;
      DrawLine;
    end;
  procedure LockObj;
    var mx,my   : int;
    begin
      lx:=mmx; ly:=mmy;
      lock:=NearestObject(lx,ly);
      Abs2Scr(lx,ly,mx,my);
      MoveMouseTo(mx,my);
    end;
  begin
    ack:=IIF(ctrl,10,13);
    lock0:=lock; lock:=0;
    lx0:=lx; lx:=0;
    ly0:=ly; ly:=0;
    glx0:=glx; glx:=0;
    gly0:=gly; gly:=0;
    mdis0:=MouseDisabled;
    MouseDisabled:=No;
    Abs2Scr(mmx,mmy,x0,y0);
    SetLineStyle(lstyle,0,NormWidth);
    x1:=x0; y1:=y0;
    ch:=0;
    DrawLine;
    repeat
      if KeyPressed then
      begin
        ch:=ReadKey;
        case ch of
{left}    $4B00 : if MouseX>0   then MoveMouseTo(MouseX-Max(1,ratio2 div ratio1),MouseY);
{right}   $4D00 : if MouseX<479 then MoveMouseTo(MouseX+Max(1,ratio2 div ratio1),MouseY);
{up}      $4800 : if MouseY>0   then MoveMouseTo(MouseX,MouseY-Max(1,ratio2 div ratio1));
{down}    $5000 : if MouseY<479 then MoveMouseTo(MouseX,MouseY+Max(1,ratio2 div ratio1));
{~lt}     $9B00 : if MouseX>9   then MoveMouseTo(MouseX-10,MouseY);
{~rt}     $9D00 : if MouseX<470 then MoveMouseTo(MouseX+10,MouseY);
{~up}     $9800 : if MouseY>9   then MoveMouseTo(MouseX,MouseY-10);
{~dn}     $A000 : if MouseY<470 then MoveMouseTo(MouseX,MouseY+10);
          13    : begin LockObj; if ctrl then NewPoint end;
        end;
        NewPoint;
        if (ch<>13) and (ch<>ack) then lock:=0;
      end;
      if mEvent<>0 then
      begin
        mEv0:=mEvent; mEvent:=0;
        if mEv0=EvMouseMove then begin NewPoint; lock:=0 end;
        if mEv0=EvLtPress then
          if (not ctrl) or (KbdFlags and KbdCtrl<>0) then ch:=ack
          else begin LockObj; NewPoint end;
        if mEv0=EvRtPress then ch:=27;
        mEv0:=0;
      end;
    until (ch=ack) or (ch=27);
    DrawLine;
    MouseDisabled:=mdis0;
    lock:=lock0;
    lx:=lx0; ly:=ly0;
    glx:=glx0; gly:=gly0;
    MouseGetTarget:=(ch=ack);
  end;

function NearestObject (var mx,my:int) : word;  { sets new mx,my }
  var   shift   : boolean;
        i,n     : int;
        nd,dd   : long;
        nx,ny   : int;
        lck     : int;
  procedure Check (x,y:int);
    begin
      if x=-1 then Exit;
      dd:=Distance2(mx,my,x,y);
      if dd<nd then
      begin
        nd:=dd;
        nx:=x; ny:=y;
        n:=i or lck;
      end;
    end;
  begin
    shift:=(showM or showI or showU or showA) and ((KbdFlags and KbdShft)<>0);
    n:=0;
    nd:=1000000000;
    with TTurn^.data^ do
    begin
      if not shift then
      begin
        lck:=LockX;                     {4.1.1: first, so that a star wins over the planet in its core}
        if Addon.NU and NuShowK then
          for i:=1 to NuStN do
            if NuSt[i].kind<>stDebris then  {4.1.10: debris disks further down, with Shift}
              Check(NuSt[i].x,NuSt[i].y)
            else begin                      {4.1.11: a click on the rim of a debris disk picks the disk, like a circle marker}
              dd:=Round(Abs(Sqrt(1.0*Distance2(mx,my,NuSt[i].x,NuSt[i].y))-NuSt[i].r1));
              dd:=dd*dd;
              if dd<nd then begin nd:=dd; nx:=NuSt[i].x; ny:=NuSt[i].y; n:=i or LockX end;
            end;
        lck:=LockP;
        for i:=1 to NUM_PLANETS do Check(xyplan[i,1],xyplan[i,2]);
        lck:=LockS;
        if showS or showE then
          for i:=1 to NUM_SHIPS do
            with ship[i]^ do
            if (ship[i]<>nil) and (when=turn) and (splan[i]=0) and
               ((showS and (owner=player)) or (showE and (owner<>player))) then
              Check(x,y);
        if distlock<0 then
        begin
          lck:=0; i:=distlock;
          Check(dlx,dly);
        end;
      end;
      lck:=LockM;
      if showM then
        for i:=1 to 500 do
          with mines[i]^ do
          if mines[i]<>nil then Check(x,y);
      lck:=LockI;
      if showI then
        for i:=1 to 50 do
          with ion[i]^ do
          if ion[i]<>nil then Check(x,y);
      lck:=LockW;
      if showU then
        for i:=0 to 199 do
          with worm[i]^ do
          if worm[i]<>nil then Check(x,y);
      lck:=LockU;
      if showU then
        for i:=1 to 100 do
          with ufo[i]^ do
          if ufo[i]<>nil then Check(x,y);
      if Addon.NU and NuShowK and ((KbdFlags and KbdShft)<>0) then   {4.1.10}
        for i:=1 to NuStN do
          if NuSt[i].kind=stDebris then
          begin
            dd:=Distance2(mx,my,NuSt[i].x,NuSt[i].y);
            if dd<=nd then begin nd:=dd; nx:=NuSt[i].x; ny:=NuSt[i].y; n:=i or LockX end;
          end;
      lck:=LockA;
      if showA then
        for i:=1 to nmark do
          with mark^[i] do
          if (mtype<>mrkNone) and ((not shift) or (mtype=mrkRCircle)) then
          begin
            Check(x,y);
            if (mtype in [mrkLine,mrkDLine]) then Check(x+dx,y+dy);
          end;
    end;
    NearestObject:=n;
    if n<>0 then begin mx:=nx; my:=ny end;
  end;

var CMistakes : record
   bovis,detect,unhappy70,lowntax,nontax         : boolean;
   btm0mc,towwarn,inwarp,tooslow,hypwarn,lowfuel : boolean;
   chkchun,ahpwarn,da_max,rmt_tmx                : boolean;  
   chkmines,clone,base,pop,trg,build,teleport    : boolean; 
	 oneclan,accurate,ion : boolean;
   stellar,planetoid : boolean; {4.1.2}
   radiation,wormhole : boolean; {4.1.14}
   seen,psweep,hypwell,interd : boolean; {4.1.67}
end;                                        { true = disable component }

var VPAHELP : record
   List,Help1,Help2,Help3,Help4							         : boolean;
	 Help5,Help6,Help7,Help8,Help9										 : boolean;
end;  																	   { true = enable component }
 
procedure Ini_Init_CMistakes;
begin
   ini_add(ini_file_cmistakes,'Planets','P-Bovis','',ini_size_boolinv,@CMistakes.bovis);
   ini_add(ini_file_cmistakes,'Planets','P-Detect','',ini_size_boolinv,@CMistakes.detect);
   ini_add(ini_file_cmistakes,'Planets','P-Unhappy70','',ini_size_boolinv,@CMistakes.unhappy70);
   ini_add(ini_file_cmistakes,'Planets','P-LowNTax','',ini_size_boolinv,@CMistakes.lowntax);
   ini_add(ini_file_cmistakes,'Planets','P-NoNTax','',ini_size_boolinv,@CMistakes.nontax);
   ini_add(ini_file_cmistakes,'Planets','P-DA_Max','',ini_size_boolinv,@CMistakes.da_max);
   ini_add(ini_file_cmistakes,'Planets','P-BldBase','',ini_size_boolinv,@CMistakes.base);   
	 ini_add(ini_file_cmistakes,'Planets','P-OneClan','',ini_size_boolinv,@CMistakes.oneclan);   
   ini_add(ini_file_cmistakes,'Planets','P-Planetoid','',ini_size_boolinv,@CMistakes.planetoid); {4.1.2}
   ini_add(ini_file_cmistakes,'Planets','P-Sweep','',ini_size_boolinv,@CMistakes.psweep);  {4.1.67}
   ini_add(ini_file_cmistakes,'Base','B-RMT_TMx','',ini_size_boolinv,@CMistakes.rmt_tmx);
   ini_add(ini_file_cmistakes,'Base','B-No_Bld','',ini_size_boolinv,@CMistakes.build);
   ini_add(ini_file_cmistakes,'Base','B-Teleport','',ini_size_boolinv,@CMistakes.teleport);
   ini_add(ini_file_cmistakes,'Ships','S-btm0mc','',ini_size_boolinv,@CMistakes.btm0mc);
   ini_add(ini_file_cmistakes,'Ships','S-Stellar','',ini_size_boolinv,@CMistakes.stellar); {4.1.2}
   ini_add(ini_file_cmistakes,'Ships','S-Radiation','',ini_size_boolinv,@CMistakes.radiation); {4.1.14}
   ini_add(ini_file_cmistakes,'Ships','S-Wormhole','',ini_size_boolinv,@CMistakes.wormhole); {4.1.14}
   ini_add(ini_file_cmistakes,'Ships','S-TowWarn','',ini_size_boolinv,@CMistakes.towwarn);
   ini_add(ini_file_cmistakes,'Ships','S-InWarp','',ini_size_boolinv,@CMistakes.inwarp);
   ini_add(ini_file_cmistakes,'Ships','S-TooSlow','',ini_size_boolinv,@CMistakes.tooslow);
   ini_add(ini_file_cmistakes,'Ships','S-HypWarn','',ini_size_boolinv,@CMistakes.hypwarn);
   ini_add(ini_file_cmistakes,'Ships','S-AHPWarn','',ini_size_boolinv,@CMistakes.ahpwarn);
   ini_add(ini_file_cmistakes,'Ships','S-LowFuel','',ini_size_boolinv,@CMistakes.lowfuel);
   ini_add(ini_file_cmistakes,'Ships','S-ChkChun','',ini_size_boolinv,@CMistakes.chkchun);
   ini_add(ini_file_cmistakes,'Ships','S-ChkMines','',ini_size_boolinv,@CMistakes.chkmines);
   ini_add(ini_file_cmistakes,'Ships','S-Clone','',ini_size_boolinv,@CMistakes.clone);   
   ini_add(ini_file_cmistakes,'Ships','S-Glorypop','',ini_size_boolinv,@CMistakes.pop);   
   ini_add(ini_file_cmistakes,'Ships','S-Glorytrg','',ini_size_boolinv,@CMistakes.trg);   
   ini_add(ini_file_cmistakes,'Ships','S-IonStorm','',ini_size_boolinv,@CMistakes.ion);   {4.1.67: was Setup and never asked}
   ini_add(ini_file_cmistakes,'Ships','S-Seen','',ini_size_boolinv,@CMistakes.seen);      {4.1.67}
   ini_add(ini_file_cmistakes,'Ships','S-HypWell','',ini_size_boolinv,@CMistakes.hypwell); {4.1.67}
   ini_add(ini_file_cmistakes,'Ships','S-Interd','',ini_size_boolinv,@CMistakes.interd);   {4.1.67}
   ini_add(ini_file_cmistakes,'Setup','Accurate Pill/RGA','',ini_size_bool,@CMistakes.accurate);   
end; { Ini_Init_CMistakes }
 
procedure Ini_Init_Addon;
begin
   ini_add(ini_file_addon,'Addon','Unity','',ini_size_bool,@Addon.Unity);
   ini_add(ini_file_addon,'Addon','Starbase+','',ini_size_bool,@Addon.SB_Plus);
   ini_add(ini_file_addon,'Starbase+','MaxMoney','',ini_size_int,@Addon.SB_PlusMM); 
   ini_add(ini_file_addon,'Addon','Teleport','',ini_size_bool,@Addon.Teleport); 
{$IFNDEF VPAMM}         {No Orbiter Addon for VPAMM}
   ini_add(ini_file_addon,'Addon','Orbiter','',ini_size_bool,@Addon.Orbiter); 
{$ENDIF}
   ini_add(ini_file_addon,'Host','NU','',ini_size_bool,@Addon.NU);  {VPA reacts to special NU-Options of vgaplanets.nu - host}
   ini_add(ini_file_addon,'Host','NU-UnlimitedFuel','',ini_size_bool,@Addon.NUUF);
   {VPA reacts to NU-Option unlimited fuel -> Fuel is max.}
   ini_add(ini_file_addon,'Host','NU-UnlimitedAmmo','',ini_size_bool,@Addon.NUUA);
   {VPA reacts to NU-Option unlimited Ammo -> Amo is max.}
   ini_add(ini_file_addon,'Host','NU-NoSupplies','',ini_size_bool,@Addon.NUNS);
   {VPA reacts to special NU-Option no supplies -> buy with Ca$h}
   ini_add(ini_file_addon,'Host','NU-DirectTransferAmmo','',ini_size_bool,@Addon.NUDTA);
   ini_add(ini_file_addon,'Host','NU-DirectTransferMC','',ini_size_bool,@Addon.NUDTMC);
   {VPA reacts to special NU-Option direct transfer http://planets.nu/post/important-rule-change-for-standard-1}
   ini_add(ini_file_addon,'Host','NU-NuIonStorms','',ini_size_bool,@Addon.NUION);
   {VPA reacts to special Cloud Ions https://help.planets.nu/ion-storms}
end; { Ini_Init_Addon }


procedure MyMax;
{ BBU: MyMax gives hints to common player-mistakes like too low speed,
 ships flying in the warpwell with too high speed ...
 to be improved... }
const maxline=20;
      maxids=200;
var i,j,l,lo,los,lop,dplan,pn,nh,mline,tow,grav,
    use,eta,xx,yy,nx,ny,fc,fa, 
    Rt, Rd, Rm, Rcash, cln:integer;
    wk : int; {4.1.14}
    nufof : string; {4.1.20}
    gr2,lWayX, lWayY,tm,rmt: long;
    p,p2:pptr;
    b:bptr;
    s,tows,chs:sptr;
    income:longint;
    dist, dist2:real;
    idr : TIonDrag;   {4.1.27}
    itx : string;     {4.1.29}
    itc : int;
    ids:array[1..maxids+2] of integer;
    clnerror: char;
    str : str20;
    c : byte;
begin
   NewMenu;
   UnLockReservedMemory(MenuSize(10,10,120,maxline,Yes));
   mline:=1;
	 gr2:=GravityRange*GravityRange;
   SetColor(White);
   if lship<>NIL then begin { show ships first }
      los:=1;
      lop:=2;
   end else begin { show planets first }
      lop:=1;
      los:=2;
   end;
   Addmenuitem('used Addons:', Green, No);
   ids[mline]:=-1; inc(mline);
   if (Addon.Unity) then AddMenuItem('Unity',Green,No) else AddMenuItem('No Unity',Red,No) ;
   ids[mline]:=-2; inc(mline);
   if (Addon.SB_Plus) then AddMenuItem('Starbase+',Green,No) else AddMenuItem('No Starbase+',Red,No) ;
   ids[mline]:=-2; inc(mline);
   if (Addon.Teleport) then AddMenuItem('Teleport',Green,No) else AddMenuItem('No Teleport',Red,No) ;
   ids[mline]:=-2; inc(mline);
   if (Addon.Orbiter) then AddMenuItem('Orbiter',Green,No) else AddMenuItem('No Orbiter',Red,No) ;
   ids[mline]:=-2; inc(mline);

   if Addon.NU and NuInfo then                 {4.1.20: Fight or Fail}
   begin
     i:=NuFofInfo(TTurn^.turn,TTurn^.score[player,1],nufof);
     if i>=2 then
     begin
       AddMenuItem(Copy(nufof,1,Pos(':',nufof)-1),IIF(i=3,Red,Yellow),No);
       ids[mline]:=-2; inc(mline);
       if i=3 then AddMenuItem('you '+NStr(TTurn^.score[player,1])+': FAIL',Red,No)
              else AddMenuItem('you '+NStr(TTurn^.score[player,1])+': limit',Yellow,No);
       ids[mline]:=-2; inc(mline);
     end;
   end;
   AddMenuItem('--------------',Green,No);
   ids[mline]:=-1; inc(mline);
   for lo:=1 to 2 do begin
      if (lo=lop) then begin
         rmt:=0;
         for l:=PlanetID(lplan)+1 to PlanetID(lplan)+NUM_PLANETS do begin
            if (l>NUM_PLANETS) then i:=l-NUM_PLANETS else i:=l;
            if (mline>=maxids) then break;
            p:=TTurn^.Data^.planet[i];
            if ((p<>NIL) and (p^.owner=player) and (p^.when=today)) then begin
               with p^ do begin
                  if ((not CMistakes.RMT_TMx) and (Addon.SB_Plus)) then begin
                      if (fcode='RMT') then begin
                                    {Starbase+ moneytransfer by Quapla
                                    Parameters: RMT Receive all money Lowest ID
                                    TM[1-5] Sendmoney *1000 (lower than setting)
                                    Base must have 20+ Techlevels}
                      b:=TTurn^.data^.base[i];
                      if (b=NIL) then begin
                        AddMenuItem('RMT-NoBase'+Nstr(i),Red,No);
                        ids[mline]:=i;
                        inc(mline);
                      end else if (b^.El+b^.Hl+b^.Wl+b^.Tl < 20) then begin 
                        AddMenuItem('RMT-LowTec'+Nstr(i),Red,No);
                        ids[mline]:=i;
                        inc(mline);
                      end else if (rmt>0) then begin
                        AddMenuItem('RMT-Skipd '+Nstr(i),Red,No);
                        ids[mline]:=i;
                        inc(mline);
                      end else begin                                        {Correct RMT Parameters}
                        AddMenuItem('RMT-GET$  '+Nstr(i),Green,No);
                        ids[mline]:=i;
                        inc(mline);
                        for j:=1 to NUM_Planets do begin
                          b:=TTurn^.data^.base[j];
                          if ((b<>NIL) and (b^.owner=player) and (b^.El+b^.Hl+b^.Wl+b^.Tl >= 20)) then begin
                            p2:=TTurn^.Data^.planet[j];
                            if (p2^.fcode='TM1') or (p2^.fcode='TM2') or (p2^.fcode='TM3') or
                               (p2^.fcode='TM4') or (p2^.fcode='TM5') then begin 
                              use:=minL(((ord(p2^.fcode[3])-ord('0'))*1000),p2^.funds);     {x*1000 or funds on planet}
                              if (use>addon.sb_plusmm) then use:= 0;                        {more than allowed -> 0 }
                              rmt:=rmt+use;                            
                            end;
                          end;
                        end;
                        if (rmt=0) then begin
                          AddMenuItem('->NoTransfer',Red,No);
                          ids[mline]:=i;
                          inc(mline);
                        end else begin
                          AddMenuItem('->Got '+Nstr(rmt)+'$',Green,No);
                          ids[mline]:=i;
                          inc(mline);
                        end;
                      end; 
                    end;

                    if (fcode='TM1') or (fcode='TM2') or (fcode='TM3') or
                       (fcode='TM4') or (fcode='TM5') then begin 
                      b:=TTurn^.data^.base[i];
                      if (b=NIL) then begin
                        AddMenuItem('TM-NoBase: '+Nstr(i),Red,No);
                        ids[mline]:=i;
                        inc(mline);
                      end else if (b^.El+b^.Hl+b^.Wl+b^.Tl < 20) then begin 
                        AddMenuItem('TM-LowTec: '+Nstr(i),Red,No);
                        ids[mline]:=i;
                        inc(mline);
                      end else begin                                        {Correct RMT Parameters}
                        use:=0;
                        for j:=1 to NUM_Planets do begin
                          b:=TTurn^.data^.base[j];
                          if ((b<>NIL) and (b^.owner=player) and (b^.El+b^.Hl+b^.Wl+b^.Tl >= 20) and
                             (TTurn^.Data^.planet[j]^.fcode='RMT') ) then begin
                            use:=minL(((ord(fcode[3])-ord('0'))*1000),funds);   {x*1000 or funds on planet}
                            if (use>addon.sb_plusmm) then use:= -1;             {more than allowed}
                            break;
                          end;
                        end;
                        if (use>0) then
                          AddMenuItem('TM- '+NStr(use)+'$:'+Nstr(i),Green,No)
                        else if (use=-1) then
                          AddMenuItem('TM- Max MM:'+Nstr(i),Red,No)
                        else
                          AddMenuItem('TM- No_RMT:'+Nstr(i),Red,No);
                        ids[mline]:=i;
                        inc(mline);                       
                      end;
                    end;                                                    { Ende Starbase+ RMT/TM checks }
                  end;
                  if ((not CMistakes.da_max) and (owner=6) and (Addon.Unity) and (fcode[1]='D') AND (fcode[2]='A') AND
                                                 (fcode[3] in ['1','2','3','4','5','6','7','8','9' ])) then begin
                      {Add-On Unity -> Planet-Code DA? -> 100*? Borg Clans will be disassempled into 50% Supplys Quapla}
                    if ((ord(fcode[3])-ord('0'))*100)>colonists then begin {all Clans disassembled}
                      AddMenuItem('P-DA_MAX:  '+Nstr(i),LightRed,No);
                      ids[mline]:=i;
                      inc(mline);
                    end;
                  end;
                  if ((not CMistakes.teleport) and (Addon.Teleport)) then begin
                    str:='';
                    j:=GetTeleportDataTX(i,c,use);
                    if j<0 then str:='B-No RX'
                    else begin
                      j:=GetTeleportDataRX(i,c,use);
                      if j<0 then str:='B-No TX';
                    end;
                    if str<>'' then begin                  
                      c:=Red;
                      AddMenuItem(str+fcode[3]+' :'+Nstr(i),c,No);
                      ids[mline]:=i;
                      inc(mline);
                    end;
                  end;
                  if ((not CMistakes.bovis) and (Nrace=2) and
                      (colonists<natives div 100)) then begin
                     AddMenuItem('P-Bovis:  '+Nstr(i),Green,No);
                     ids[mline]:=i;
                     inc(mline);
                  end;
                  if ADDON.NU and (not CMistakes.psweep) and (defense<16) and (colonists>0) and       {4.1.42: sensor sweep of a near enemy ship}
                     ((factories>15) or (mines>20)) and                       {   - only with industry: NU rule}
                     (NuNebulaIntensity(TTurn^.data^.xyplan[i,1],TTurn^.data^.xyplan[i,2])=0) and  {4.1.43: no sweep in a nebula}
                     (EnemySees(TTurn^.data^.xyplan[i,1],TTurn^.data^.xyplan[i,2],200)>0) then begin
                         AddMenuItem('P-Sweep:  '+Nstr(i),Red,No);
                         ids[mline]:=i;
                         inc(mline);
                      end
                  else
                  if ((not CMistakes.detect) and (defense<15) and (colonists>=15) and
                      ((mines>=20) or (factories>=15))) then begin
                         AddMenuItem('P-Detect: '+Nstr(i),Yellow,No);
                         ids[mline]:=i;
                         inc(mline);
                      end;
                  nh:=Nstat+NHappyChange(i,CMistakes.accurate);		{Quapla Speed break!}
                  if ((not CMistakes.unhappy70) and (nh<70) and (NTax>0)) then begin
                     AddMenuItem('P-Unhappy:'+Nstr(i),Yellow,No);
                     ids[mline]:=i;
                     inc(mline);
                  end; 
                  income:=PlanetIncome(p,i,CMistakes.accurate); 	{Quapla Speed break!}
                  if (not CMistakes.oneclan) or (colonists>1) then {TRUE calculation only done for more than one clan}
                  if ((owner=player) and (when=turn) and (Nrace<>5) and (income<colonists) and
                     (income<MaxIncome) and(natives>0) ) then begin
                     if (nh>=100-HissHChange(i)) then begin
                               if (not CMistakes.nontax) then begin
                                  AddMenuItem('P-NoNTax :'+Nstr(i),Red,No);
                                  ids[mline]:=i;
                                  inc(mline);
                               end;
                      end else begin					
                               if (not CMistakes.lowntax) then begin 
                                AddMenuItem('P-LowNTax:'+Nstr(i),Yellow,No);
                                ids[mline]:=i;
                                inc(mline);
                               end;
                      end;                       
                  end;  
                  if NuPlanetoid(i) and (not CMistakes.planetoid) and (owner=player) and (when=turn) then   {4.1.1: more clans than a planetoid supports}
                    if colonists>NuPlanetoidMaxClans(i) then begin
                      AddMenuItem('P-Planetoid:'+Nstr(i),IIF(supplies>0,Yellow,Red),No);
                      ids[mline]:=i;
                      inc(mline);
                    end;
                  if ((not CMistakes.base) and (TTurn^.data^.base[i]=NIL)) and (build=0) then begin
                    if PlanetCanBuildBase(TTurn^.data^.planet[i]) then begin
                      AddMenuItem('P-BldBase:'+Nstr(i),Green,No);
                      ids[mline]:=i;
                      inc(mline);
                    end else 
                    if PlanetMayBuildBase(i) then begin
                        AddMenuItem('P-BldBase:'+Nstr(i),Yellow,No);
                        ids[mline]:=i;
                        inc(mline);
                    end;                  
                  end;
                  
                  if (Addon.NU) then begin
                    j:=PDSearch(i);         {get P}
                    if (j<>0) then          {has data} {has more structures and can unbuild structures }
                    if ((p^.mines>MaxPlanetStruct(p,200)) and (p^.mines>Pdis^[j].mines)) or 
                       ((p^.factories>MaxPlanetStruct(p,100)) and (p^.factories>Pdis^[j].factories)) or
                       ((p^.defense>MaxPlanetStruct(p,50)) and (p^.defense>Pdis^[j].defense)) then begin
                       {Quapla automatic change here}
                      AddMenuItem('NU-Struct:'+Nstr(i),red,No);
                      ids[mline]:=i+2000;
                      inc(mline);
                    end;
                  end;
                  
                  if ((not CMistakes.build) and (TTurn^.data^.base[i]<>NIL)) then begin
                    with TTurn^.data^.base[i]^ do begin
                      if (cHl=0) and (cEl=0) and (cWl=0) and (cWn=0) and (cTl=0) and (cTn=0) and (cBn=0) then begin
                        AddMenuItem('B-No_Bld: '+Nstr(i),red,No);
                        ids[mline]:=i+2000;
                        inc(mline);
                      end;
                    end;
                  end;
               end; 
            end; 
         end;
      end; 
      
      if (lo=los) then begin
        cln := 0; {No Clone yet}
        for l:=ShipID(lship)+1 to ShipID(lship)+NUM_SHIPS do begin
          if (l>NUM_SHIPS) then i:=l-NUM_SHIPS else i:=l;
          if (mline>100) then break;
          s:=TTurn^.data^.ship[i];
          if ((s<>NIL)) then begin
            with s^ do begin 

              {Check Ship in IonStorm  - (not CMistakes.ion)}
              if (owner=player) then begin

              {  AddMenuItem(Nstr(i),White,No);
                ids[mline]:=1000+i;
                inc(mline);}

                { 4.1.27: ion storm drag next turn - red: not aimed against it (Alt-I),
                  yellow: aimed; red also for ships that fly into a storm }
                if CMistakes.ion then idr.volt:=0 else                 {4.1.67: switch S-IonStorm}
                if IonDragAt(x,y,1,idr) then begin
                  if IonFixed(i,xx,yy) and (idr.volt<400) then begin
                    AddMenuItem('S-DragFix:'+Nstr(i),Yellow,No);
                    ids[mline]:=1000+i; inc(mline);
                    AddMenuItem('  aimed '+Nstr(idr.prob)+'%',Yellow,No);
                  end else begin
                    if idr.volt>=400 then AddMenuItem('S-DANGER :'+Nstr(i),Red,No)
                                     else AddMenuItem('S-Drag   :'+Nstr(i),Red,No);
                    ids[mline]:=1000+i; inc(mline);
                    AddMenuItem('  x:'+Nstr(idr.dx)+'  y:'+Nstr(idr.dy),Red,No);
                  end;
                  ids[mline]:=1000+i; inc(mline);
                  AddMenuItem('  Voltage:'+Nstr(idr.volt),IIF(idr.volt>=200,Red,Yellow),No);
                  ids[mline]:=1000+i; inc(mline);
                end
                else if idr.volt>0 then begin
                  AddMenuItem('S-Ionstrm:'+Nstr(i),Green,No);
                  ids[mline]:=1000+i; inc(mline);
                  AddMenuItem('  Voltage:'+Nstr(idr.volt),Green,No);
                  ids[mline]:=1000+i; inc(mline);
                end
                else if (not CMistakes.ion) and (warp>0) and ((wx<>0) or (wy<>0)) and (Abs(wx)<5000) and (Abs(wy)<5000) and
                        IonDragAt(x+wx,y+wy,2,idr) then begin
                  AddMenuItem('S-IonIn  :'+Nstr(i),Red,No);
                  ids[mline]:=1000+i; inc(mline);
                end;
                if (not CMistakes.hypwell) and (NuHypWellMiss(i)>0) then                         {4.1.46: HYP 3 ly beside a planet}
                begin
                  AddMenuItem('S-HypWell:'+Nstr(i),Red,No);
                  ids[mline]:=1000+i; inc(mline);
                end;
                if ADDON.NU and (not CMistakes.seen) and (EnemySeesShip(i)<>0) then        {4.1.42: the enemy sees it; 4.1.43 cloak, nebula}
                begin
                  AddMenuItem('S-Seen   :'+Nstr(i),Yellow,No);
                  ids[mline]:=1000+i; inc(mline);
                end;
                if (not CMistakes.interd) and InterdictInfo(i,itx,itc) and (itc<>LightGreen) then   {4.1.29}
                begin
                  if Copy(itx,1,3)='TOW' then AddMenuItem('S-TowBlk :'+Nstr(i),IIF(itc=Yellow,Yellow,Red),No)
                  else AddMenuItem('S-Interd :'+Nstr(i),IIF(itc=Yellow,Yellow,Red),No);
                  ids[mline]:=1000+i; inc(mline);
                end;
                end;

            
            
              { Check Chunneling 24.2.2011 by Quapla 
              1. Checks if own ships can chunnel
              2. If yes, do they have a numeric FC? -> Write "Try Chunnel"
              3. "Chunnel from" Conditions not true -> Write "No Chunnel From"
              4. "Chunnel to" conditions not true   -> Write "No Chunnel to" }
              if ((not CMistakes.chkchun) and (owner=player) and (IsShipFunc3(s^,SPC_Chunneling,-1,-1)) )
              then begin
                Val(fcode,fc,fa);
                if (fa=0) and (fc>0) and (fc<=999) then begin
                  AddMenuItem('S-Chunnel:'+NStr(i),Green,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                  if not ((warp=0) and (fuel>=ChunnelMinFuel) and (damage<DamageLevelForChunnelFail) {4.1.73}
                     and (UnderTow(i)=0)) then begin
                    AddMenuItem('->NoStart:'+NStr(i),Red,No);
                    ids[mline]:=1000+i;
                    inc(mline);
                  end;
                  chs:=TTurn^.data^.ship[fc];
                  if not ( (chs<>nil) and (chs^.warp=0) and (chs^.fuel>0) 
                     and ChunnelOwnerOK(owner,chs^.owner)                                {4.1.73}
                     and (((not Addon.NU) and (chs^.damage<DamageLevelForChunnelFail))   {4.1.73: damage of the mate}
                          or (Addon.NU and (damage<DamageLevelForChunnelFail)))
                     and (IsShipFunc3(chs^,SPC_Chunneling,-1,-1))
                     and (UnderTow(fc)=0) ) then begin
                    AddMenuItem('->No End: '+NStr(fc),Red,No);
                    ids[mline]:=1000+fc;
                    inc(mline);
                  end else if not ChunnelDistOK(Distance2(s^.x,s^.y,chs^.x,chs^.y))   {4.1.73}
                  then begin
                    AddMenuItem('->LowDist:'+NStr(i),Red,No);
                    ids[mline]:=1000+i;
                    inc(mline);              
                  end;
                end;
              end;
              { End check chunneluing }
           
              if ((not CMistakes.btm0mc) and (owner=player) and
                 (fcode='btm') and (credits=0)) then begin
                AddMenuItem('S-btm0MC: '+NStr(i),Yellow,No);
                ids[mline]:=1000+i;
                inc(mline);
               end;
           
              tow:=UnderTow(i);
              if (tow>0) then tows:=TTurn^.data^.ship[tow] else tows:=NIL;
              if ((not CMistakes.towwarn) and (s^.owner=player) and
                  (tow>0) and (warp>0)) then begin
                 AddMenuItem('S-TowWarn:'+Nstr(i),Yellow,No);
                 ids[mline]:=1000+i;
                 inc(mline);
              end;
              { Do not know for what this is/was good....
              p:=NIL;
              if (tows=NIL) then tows:=s;
              nx:=tows^.x+tows^.wx;
              ny:=tows^.y+tows^.wy;
              for j:=NUM_PLANETS downto 1 do begin
                 xx:=TTurn^.data^.xyplan[j,1];
                 yy:=TTurn^.data^.xyplan[j,2];
                 gr2:=GravityRange*GravityRange;
                 if (RoundWells and (Distance2(nx,nx,xx,yy)<=gr2)) or
                    ((not RoundWells) and (Abs(nx-xx)<=GravityRange) and
                    (Abs(ny-yy)<=GravityRange)) then begin
                       p:=TTurn^.data^.planet[j];
                       break;
                 end;
              end;
              }
           
              pn:=PSearchXY(x,y);
              lWayX := abs(wx);
              lWayY := abs(wy);
              if ((not CMistakes.inwarp) and (s^.owner=player) and
                  (pn<>0) and (not NuPlanetoid(pn)) and (warp>1) and ((wx<>0) or (wy<>0)) and (tow=0)) then begin
                if ((RoundWells and (Sqr(lWayX)+ Sqr(lWayY)<= gr2))
                    or ((not RoundWells) and (lWayX <= GravityRange) and (lWayY <= GravityRange)))
                then begin
                  AddMenuItem('S-InWarp :'+Nstr(i),Yellow,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              end;
             
              dist:=Distance(0,0,wx,wy);
              if (IsShipFunc(s^,hfGravitonic)) then grav:=2 else grav:=1;
              if ((not CMistakes.tooslow) and (s^.owner=player) and
                  (warp>0) and (dist<81*grav+1) and
                  (dist>warp*warp*grav) and (tow=0)) then begin
                AddMenuItem('S-TooSlow:'+Nstr(i),Yellow,No);
                ids[mline]:=1000+i;
                inc(mline);
                     {       OutTextXY(300,line*8,NStr(wx*wx+wy*wy)); }
              end;
               
              if ((not CMistakes.hypwarn) and (IsShipFunc(s^,hfHyperDrive))) then begin
                if (dist>=340) and (dist<=360) and ((fuel<50) or (fcode<>'HYP')) then begin
                  AddMenuItem('S-HYPFuel:'+Nstr(i),Yellow,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end else if ((dist<340) or (dist>360)) and (fuel>50) and (fcode='HYP') then begin
                  AddMenuItem('S-HYPDist:'+Nstr(i),Yellow,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              end;
                      
              if ((not CMistakes.ahpwarn) and (IsShipFunc(s^,hfHyperDrive)) and Addon.Unity) then begin
                if (dist>=690) and (dist<=710) and ((fuel<60) or (fcode<>'AHP')) then begin
                 AddMenuItem('S-AHPFuel:'+Nstr(i),Yellow,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end else if ((dist<690) or (dist>710)) and (fuel>60) and (fcode='AHP') then begin
                  AddMenuItem('S-AHPDist:'+Nstr(i),Yellow,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              end;

              if Addon.NU and (not CMistakes.stellar) and (owner=player) then        {4.1.1: course ends in a star, black hole or debris disk}
                if StellarFatal(s) then begin
                  AddMenuItem('S-Stellar:'+Nstr(i),Red,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end
                else if StellarNoMines(s) then begin     {4.1.14: mines laid where none can lie}
                  AddMenuItem('S-NoMines:'+Nstr(i),Yellow,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              if Addon.NU and (not CMistakes.radiation) and (owner=player) then      {4.1.14: red = the whole crew dies (ghost ship)}
                if (not StellarFatal(s)) and (StellarRadiation(s)>0) then begin
                  AddMenuItem('S-Rad:'+Nstr(i),IIF((crew>0) and (StellarRadiation(s)>=crew),Red,Yellow),No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              if Addon.NU and (not CMistakes.wormhole) and (owner=player) then       {4.1.14: Enter Wormhole without an entry, or an unstable one}
                if WormCheck(s,wk)>=2 then begin
                  AddMenuItem('S-Worm:'+Nstr(i),IIF(WormCheck(s,wk)=2,Red,Yellow),No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              if ((not CMistakes.lowfuel) and (owner=player) and (warp>0)) then begin
                 CalcMovement(s,StdTowPtr(s^),use,eta);
                 if (use>fuel) then begin
                    AddMenuItem('S-LowFuel:'+Nstr(i),Yellow,No);
                    ids[mline]:=1000+i;
                    inc(mline);
                 end;
              end;
              
              if ((not CMistakes.chkmines) and (owner=player) and (fcode='msc')) then begin
                if ((mission <> 2) or (fuel=0)) then begin
                    AddMenuItem('S-NoSweep:'+Nstr(i),Red,No);
                    ids[mline]:=1000+i;
                    inc(mline);
                end;
              end; 

              if ((not CMistakes.chkmines) and (owner=player) and ( (fcode[1]='m') and (fcode[2]='d') and 
                       (fcode[3] in ['0', '1','2','3','4','5','6','7','8','9','h','q']) or 
                       ( (fcode[1]='m') and (fcode[2]='i') and 
                       (fcode[3] in ['1','2','3','4','5','6','7','8','9','a','b']))) ) then begin
                if ( (Race[realshipowner(i)]<>7) and (mission<>3) 
                       or ((Race[realshipowner(i)]=7) and (not (mission in [3,9,ExtMissionsStartAt+11])) )
                       or (fuel=0) ) then begin
                   AddMenuItem('S-NoLayM.:'+Nstr(i),Red,No);
                   ids[mline]:=1000+i;
                   inc(mline);
                end;
              end; 

              { Check Clone }
              if ((not CMistakes.clone) and (owner=player) and (fcode='cln')) then begin
                pn:=PSearchXY(x,y);
                clnerror := ' ';
                if (pn<>0) then begin
                  p:=TTurn^.Data^.planet[pn];
                  b:=TTurn^.Data^.base[pn]; 
                  if ((b<>NIL) and (p<>NIL)) then {Planet und Base da?}
                  if (b^.owner=player) and (not OwnShipDesign(p^.owner,hull)) then begin
                    {check if cloning is possible} 
                    Rt:=0;
                    Rd:=0;
                    Rm:=0;
                    Rcash:=0; 
                    if (weapons>0) then begin
                      inc(Rt,weapons*Beams[Wl].T);
                      inc(Rd,weapons*Beams[Wl].D);
                      inc(Rm,weapons*Beams[Wl].M);
                      inc(Rcash,weapons*Beams[Wl].cost);
                    end;
                    if (launchers>0) then begin
                      inc(Rt,launchers*Torps[Tl].T);
                      inc(Rd,launchers*Torps[Tl].D);
                      inc(Rm,launchers*Torps[Tl].M);
                      inc(Rcash,launchers*Torps[Tl].cost);
                    end; 
                    {engines minerals}
                    inc(Rt,Hulls[hull].engines*Engines[El].T);
                    inc(Rd,Hulls[hull].engines*Engines[El].D);
                    inc(Rm,Hulls[hull].engines*Engines[El].M);
                    inc(Rcash,Hulls[hull].engines*Engines[El].cost);
                    {hull minerals} 
                    inc(Rt,Hulls[hull].T);
                    inc(Rd,Hulls[hull].D);
                    inc(Rm,Hulls[hull].M);
                    inc(Rcash,Hulls[hull].cost);
                    Rcash := round((CloneCost[b^.owner]/100.0)*Rcash);
                    {check tech levels} 
                    if (Hulls[hull].tech<=b^.Hl) and (Engines[El].tech<=b^.El) and
                       ((Torps[Tl].tech<=b^.Tl) or (launchers=0)) and
                       ((Beams[Wl].tech<=b^.Wl)or (weapons=0)) then begin
                      if (p^.T<Rt) or (p^.D<Rd) or (p^.M<Rm) then clnerror:='M' {No Clone: Not enough Minerals}
                      else if (p^.funds<Rcash) then clnerror:='$' {No Clone: Not enough Cash}
                      else if (warp > 0) then clnerror:='W' {No Clone: Not Warp 0}
                      else if (b^.cHl+b^.cEl+b^.cWl+b^.cWn+b^.cTl+b^.cTn)>0 then clnerror:='S' {No Clone: Building Ship}
                      else if (cln > 0) then begin {already clone}
                        inc(cln);
                        clnerror:='-'; {No Clone: Not first Ship to clone}
                      end else clnerror:='!'; {Clone done}
                    end else clnerror:='L'; {No Clone: Low Tec-Level}
                  end else clnerror:='B'; {No Clone: No/Wrong Base}
                end else clnerror:='P'; {No Clone: Not over Planet}
                if (clnerror <> ' ') then begin
                  if (clnerror = '!') then begin
                    AddMenuItem('S-CloneOK:'+Nstr(i),Green,No);
                    ids[mline]:=1000+i;
                    inc(mline);
                  end else begin
                    AddMenuItem('S-NoCln_'+clnerror+':'+Nstr(i),Red,No);
                    ids[mline]:=1000+i;
                    inc(mline); 
                  end; 
                end;
              end; 
                
              if (IsShipFunc(s^,hfGloryDeviceH) or IsShipFunc(s^,hfGloryDeviceL)
              and not GloryDevice) then begin
               if (not CMistakes.pop) and (fcode='pop') then begin
                 AddMenuItem('S-GlryPOP:'+Nstr(i),yellow,No);
                 ids[mline]:=1000+i;
                 inc(mline);
               end;

              if (not CMistakes.trg) and (fcode='trg') then begin
                if ((enemy<>player) and (enemy<>0)) 
                or ((mission=4) and (ADDON.NU)) 
                or ((mission=4) and (fuel>0)) then begin
                  AddMenuItem('S-GlryTRG:'+Nstr(i),Green,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end else begin
                  AddMenuItem('S-GlryTRG:'+Nstr(i),red,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              end;
                      
           end;
           { The following needs GetRCOwner and is only usefull in team-games: 
           if ((p<>NIL) and (p^.CTax>=0) and (s^.T>=0)) then begin
            if ((s^.owner=player) and (realshipowner(i)=p^.owner) and
            (newshipcontroler(i)<>p^.owner)) then begin
              AddMenuItem('S-ReDrop :'+Nstr(i),Yellow,No);
              ids[mline]:=1000+i;
            inc(mline);
            end;
            if ((p^.owner=player) and (realshipowner(i)<>player) and
            (newshipcontroler(i)<>player)) then begin
              AddMenuItem('S-ReContr:'+Nstr(i),Yellow,No);
              ids[mline]:=1000+i;
              inc(mline);
              end;
            end;
            }
            
          end; 
        end; 
      end; 
    end;
  end;
  
{Check Ion-Storms}
  if lo = 2 then begin
    AddMenuItem('--------------',Green,No);
    ids[mline]:=0;
    inc(mline);
    with TTurn^.data^ do begin
      for i:=1 to 50 do begin
        if (ion[i]<>nil) then begin        
          if (ion[i]^.voltage>=150) then begin
            if (ion[i]^.voltage>=200) then c := Red else c := Yellow;
            if (ion[i]^.voltage>=400) then AddMenuItem('I-DANGER!:'+Nstr(i),c,No) else
                                                        AddMenuItem('I-Drag:   '+Nstr(i),c,No);
            ids[mline]:=3000+i;
            inc(mline);
          end;
          if (ADDON.NUION) then begin
            use := 0;
            for j := 1 to 50 do begin
              if ion[j]<>nil then           {4.1.26: was read when nil; y of storm i}
              if (Distance2(ion[j]^.x, ion[j]^.y, ion[i]^.x, ion[i]^.y) <= (ion[j]^.radius*ion[j]^.radius)) then
                 use := use + ion[j]^.voltage;
            end;
            if (use>=150) then begin
              if (use>=200) then c := Red else c := Yellow;
              if (use>=400) then AddMenuItem('I-Cloud!: '+Nstr(i),c,No) else
                                 AddMenuItem('I-Cloud:  '+Nstr(i),c,No);
              ids[mline]:=3000+i;
              inc(mline);
            end;
          end;  
        end;
      end;
    end;
  end;

   AddMenuItem('--------------',Green,No);
   AddMenuItem('Configure',Green,No);
   ids[mline]:=0;
   ids[mline+1]:=0;
   ChooseMenu(10,10,10,120,maxline,White,Yellow,1,No,Yes,14);
   NewMenu;
   LockReservedMemory;
   If (MenuKey<>27) then begin
      i:=ids[MenuValue];
      if (i=0) then ini_showmenu(ini_file_cmistakes,true);
      if (i=-2) then ini_showmenu(ini_file_addon,true);
      if ((i>0) and (i<1000)) then begin
         force:=i or LockP;
         ForceKey:=13;
         lbase:=NIL;
      end;
      if ((i>1000) and (i<=1000+NUM_SHIPS)) then begin
         force:=(i-1000) or LockS;
         ForceKey:=13;
         lbase:=NIL;
      end;
      if ((i>2000) and (i<3000)) then begin
         force:=(i-2000) or LockP;
         ForceKey:=13;
         lbase:=TTurn^.data^.base[i-2000];
      end;
      if ((i>3000) and (i<4000)) then begin
         force:=(i-3000) or LockI;
         ForceKey:=13;
         lbase:=NIL;
      end;
      
   end;
end;

procedure PlanetInfo;
  var   s       : string[18];
        rmo     : string;       {4.1.16}
        rmf     : boolean;
        s1      : string[8];
        p       : pptr;
        ep      : EPln;
        l       : long;
        i,t0,t1 : int;
        number  : word;
        c       : byte;
        newpln  : byte;
{$IFDEF TASKS}
        tsk     : taskptr;
{$ENDIF}
{$IFDEF VPACC}
        phc     : PPhostCommand;
{$ENDIF}
  begin
    if ltype<>LockP then Exit;
    number:=lock and LockLo;
    if (number=0) or (number>NUM_PLANETS) then Exit;
    with TTurn^.data^ do
    begin
      p:=planet[number];
      ep:=eplan[number];
      newpln:=newplan[number];
    end;
    Clear(MX0,72,639,358);
    if ((actlist[number] and LockP)<>LockP) or (turn<>today)  then SetColor(cActive)
                                                              else SetColor(cNonActive);
    i := PlanetExpLevelX(number);      {4.1.73: A3 - also from the experience points}
    if i >= 0 then s := ' (L' + NStr0(i) + ')' else s := '';
    OutTextXY(MX0,72,'Planet '+NStr(number) + s);
    if (i >= 0) and (NumExperienceLevels > 0) then     {4.1.73: A3 - level name, points, next level}
    begin
      SetTextStyle(SmallFont,HorizDir,4);
      OutTextXY(MX0,95,ExpInfoLine(i,PlanetExpPoints(number),PlanetExpGrowth(TTurn^.data^.planet[number])));
      SetTextStyle(DefaultFont,HorizDir,1);
    end;
    OutTextXY(MX0,80,PlanName^[number]);
    SetColor(LightGray);
    if (p=nil) and (ep.activity=0) then OutTextXY(MX0,104,'(No data)') else
    if p=nil then
    begin
      if ep.when=turn then s:='now'
                      else s:=NStr(turn-ep.when)+Proper(turn-ep.when,' turn')+' ago';
      OutTextXY(MX0,88,'('+s+')');
      SetColor(IIF(ep.when=turn,cPInfo,cOPInfo));
      if ep.owner<>0 then OutTextXY(MX0,104,'Race: '+RaceName[ep.owner]);
      WriteActivity(ep);
    end
    else with p^ do
    begin
      lplan:=p;
      i:=Max(when,ep.when);
      t0:=when0;
      if (ep.when<>0) and (ep.when<when0) then t0:=ep.when;
      if i=turn then s:='now' else s:=NStr(turn-i);
      s:='('+s;
      if t0<>i then s:=s+' - '+NStr(turn-t0)+' trn ago'
      else if t0<>turn then s:=s+Proper(turn-t0,' turn')+' ago';
      s:=s+')';
      OutTextXY(MX0,88,s);
      LastBuilt(number);
      if (when=turn) and (when=when0) then
      begin
        c:=cPInfo;
        newpln:=newpln or ($FF-NP_Base);
      end
      else c:=cOPInfo;
      if owner<>-1 then
      begin
        SetColor(IIF(newpln and NP_Owner=0,cOPInfo,cPInfo));
        OutTextXY(MX0,104,'Race: '+RaceName[IIF(ep.owner<>0,ep.owner,owner)]);
      end;
      if fcode<>#$FF#$FF#$FF then
      begin
        i:=IIF(newpln and NP_MFD_FCode=0,cOPInfo,cPInfo);
        SetColor(i);
        OutTextXY(MX0,112,'FCode:');
        WriteFCode(MX0+7*8,112,i,fcode);
      end;
      if climate<>-1 then
      begin
        SetColor(IIF(newpln and NP_Climate=0,cOPInfo,cPInfo));
        OutTextXY(MX0,128,'Climate: '+ClimStr[ClimateType(climate)]+' '+NStrMax(100-climate,2,'+'));
      end;
      if Nrace<>-1 then
      begin
        SetColor(IIF(newpln and NP_NRace_NPop=0,cOPInfo,cPInfo));
        if Nrace<>0 then
        begin
          OutTextXY(MX0,136,'Natives:');
          OutTextXY(MX0,144,' '+NatRace[Nrace]);
          l:=8; if ShowMaxPop then l:=0;
          if natives<>-1 then begin
            OutTextXY(MX0+8,152+l,'Pop. : '+NStr(natives)+'00');
            MakeNumDots(MX0+8*8,152+l,Green,natives*100);
          end;
          SetColor(c);
          if Ngovt<>-1 then begin
            if ShowMaxPop then OutTextXY(MX0+12*8,144,'G:'+NatGRate[Ngovt])
            else OutTextXY(MX0,152,' '+NatGovt[Ngovt])
          end;
          WriteHChange(Yes);
          if Ntax<>-1 then WriteTaxes(Ntax,160+l);
          if (Nstat<>-1) or (Ntax<>-1) then
          begin
            SetColor(IIF(Nstat>=70,c,IIF(Nstat<30,LightRed,Yellow)));
            OutTextXY(MX0,168+l,' Happy: '+NStr0(Nstat)+'%');
          end;
        end
        else OutTextXY(MX0,144,'(no native life)');
      end;
      if (ep.owner<>0) and (ep.owner<>owner) and (ep.when>=when) then WriteActivity(ep)
      else begin
        if colonists<>-1 then
        begin
          SetColor(IIF(newpln and NP_CPop=0,cOPInfo,cPInfo));
          if owner<>0 then begin
            OutTextXY(MX0,184,'Colonists:');
            if colonists<>-1 then begin
              s:=NStr(colonists);
              OutTextXY(MX0+8,192,'Pop. : '+s);
              SetColor(Green);
              OutTextXY(MX0+(8+length(s))*8,192,'00');
              MakeNumDots(MX0+8*8,192,Green,colonists*100);
            end;
            SetColor(c);
            WriteHChange(No);
            if Ctax<>-1 then WriteTaxes(Ctax,200);
          end
          else OutTextXY(MX0,200,'Colonists: None');
        end;
        { BBU: TODO improve formulas }
        if ShowMaxPop then WriteMaxPop(-1,0,0,0);
        if Cstat<>-1 then
        begin
          SetColor(IIF(Cstat>=70,c,IIF(Cstat<30,LightRed,Yellow)));
          s:='Happy: '+NStr0(Cstat)+'%'; if owner=0 then s:='('+s+')';
          OutTextXY(MX0+8,208,s);
        end;
        if (colonists<>-1) and (mines and factories and defense<>-1) then
        begin
          i:=IIF(newpln and NP_MFD_FCode=0,cOPInfo,cPInfo);
          SetColor(i);
          if mines<>-1 then
          begin
            l:=MaxPlanetStruct(p,200);
            Str(mines:3,s); Str(l,s1);
            OutTextXY(MX0,224,'Mines    :    /'+s1);
            if mines>l then SetColor(Red);
            OutTextXY(MX0+11*8,224,s);
            SetColor(i);
          end;
          if factories<>-1 then
          begin
            l:=MaxPlanetStruct(p,100);
            Str(factories:3,s); Str(l,s1);
            OutTextXY(MX0,232,'Factories:    /'+s1);
            if factories>l then SetColor(Red);
            OutTextXY(MX0+11*8,232,s);
            SetColor(i);
          end;
          if defense<>-1 then
          begin
            l:=MaxPlanetStruct(p,50);
            Str(defense:3,s); Str(l,s1);
            OutTextXY(MX0,240,'Defense  :    /'+s1);
            if defense>l then SetColor(Red);
            OutTextXY(MX0+11*8,240,s);
            SetColor(i);
          end;
        end
        else WriteActivity(ep);
        WritePlanCombatStrength(number);
        SetColor(i);
        if supplies<>-1 then
        begin
          SetColor(IIF(newpln and NP_Supplies=0,cOPInfo,cPInfo));
          {SetColor(c);}
          if (not ADDON.NUNS) then OutTextXY(MX0,256,'Supplies: '+NStr0(supplies));
        end;
        if funds<>-1 then
        begin
          SetColor(IIF(newpln and NP_NTDM_Funds=0,cOPInfo,cPInfo));
                    OutTextXY(MX0,264,'Funds   : '+NStr0(funds));
        end;
        WriteIncome(number);
        if (owner=player) and (not ADDON.TELEPORT) and MgrOn then       {4.1.82: planet manager}
        begin
          if MgrWord(number)='automatic' then SetColor(White)       {4.1.84: only the K, below the C of GA-C}
          else if MgrWord(number)='manual' then SetColor(Yellow) else SetColor(DarkGray);
          OutTextXY(MX0+17*8,280,'K');
        end
        else if (owner=player) and (not ADDON.TELEPORT) and RmxGet(number,rmo,rmf) then       {4.1.16: Randmax line, yellow = fixed}
        begin
          if rmf then begin SetColor(Yellow); OutTextXY(MX0,280,Copy('R  keep '+rmo,1,18)) end
                 else begin SetColor(DarkGray); OutTextXY(MX0,280,Copy('R  auto '+rmo,1,18)) end;
          SetColor(White); OutTextXY(MX0+8,280,'K');     {4.1.18: "RK", the white K is the key}
        end;
      end;
      if addon.teleport then begin
        SetColor(LightMagenta);
        t0 := number;
        i := GetTeleportDataTX(t0,c,t1);
        if i>0 then begin 
          OutTextXY(MX0,280,'TP: '+Nstr0(t1)+TPFcode[c]+' -> #'+Nstr(i));
          SetColor(white); OutTextXY(MX0+8,280,'P');
        end else begin
          i := GetTeleportDataRX(t0,c,t1);
          if i>0 then begin 
            OutTextXY(MX0,280,'TP: '+Nstr0(t1)+TPFcode[c]+' <- '+Nstr(i)+'^');
            SetColor(white); OutTextXY(MX0+8,280,'P');
          end else 
          if(TTurn^.data^.base[number]<>NIL) or (TTurn^.data^.planet[number]^.build=1) then begin
            OutTextXY(MX0,280,'No TX/RX Teleport');         
            SetColor(white); OutTextXY(MX0+13*8,280,'p');
          end;
        end;
      end;
      
      if N and T and D and M<>-1 then
      begin
        SetColor(IIF(newpln and NP_NTDM_Funds=0,cOPInfo,cPInfo));
        OutTextXY(MX0,288,'Minerals: ');
        SetLineStyle(SolidLn,0,NormWidth);
        i:=IIF(Nm and Tm and Dm and Mm<>-1,639,MX0+12*8);
        Line(MX0+2*8,306,i,306);
        Line(MX0+2*8,316,i,316);
        Line(MX0+2*8,326,i,326);
        Line(MX0+2*8,336,i,336);
        Line(MX0+2*8,346,i,346);
        Line(MX0+2*8,307,MX0+2*8,345);
        Line(MX0+12*8,307,MX0+12*8,345);
        if (Nc and Tc and Dc and Mc<>-1) then
        begin
          Line(MX0+7*8,307,MX0+7*8,345);
          OutTextXY(MX0,298,'   Surf Core  Extr');
        end
        else begin
          if i=639 then s:='  Ext' else s:='';
          OutTextXY(MX0,298,'   Surf+Core'+s);
        end;
        if not ADDON.NUUF then WriteMineral($654E,308,N,Nc,Nm);
        WriteMineral($7254,318,T,Tc,Tm);
        WriteMineral($7544,328,D,Dc,Dm);
        WriteMineral($6F4D,338,M,Mc,Mm);
      end;
      if build=1 then
      begin
        SetColor(Yellow);
        OutTextXY(MX0,351,'BUILDING S-BASE');
      end;
      SetColor(White);
      if (Nrace>0) and (Ngovt<>-1) and (natives<>-1) and (climate<>-1) then
        OutTextXY(MX0+8,160+IIF(ShowMaxPop,0,8),'T');
      if RWMode and (turn=today) and (when=today) and (distlock=0) and (owner=player) then
      begin
        OutTextXY(MX0,112,'F');
        OutTextXY(MX0+24,200,'x');
        OutTextXY(MX0,224,'M');
        OutTextXY(MX0+8,232,'a');
        OutTextXY(MX0,240,'D');
        if (NOT ADDON.NUNS) then OutTextXY(MX0,256,'S');
        if build=1 then begin 
          OutTextXY(MX0,351,'B'); 
          OutTextXY(MX0+17*8,351,'N');
        end;
        if (ep.activity and EP_Base=0) and (build=0) then
        if PlanetCanBuildBase(p) then begin
          OutTextXY(MX0,351,'B');
          SetColor(cPInfo);
          OutTextXY(MX0+8,351,'uild Starbase');
        end else WriteBaseNeed(350,0,0,0,0);          {4.1.81: what it costs; "May build:" with the cargo of the ships}
{$IFDEF TASKS}        
        tsk:=FindTask(lock);
        if tsk<>nil then
        begin
          SetColor(LightGray);
          OutTextXY(640-4*8,72,'<  >');
          if tsk^.flag and tfDeac=0 then SetColor(White);
          OutTextXY(640-3*8,72,'F8');
        end;
{$ENDIF}
      end;
      {Display status of object on the act-list.}
      if ((actlist[number] and LockP) = LockP) and ShowCheckMark then begin
        DrawCheckMark( 623, 72, CheckMarkColor);
        {SetColor(CheckMarkColor); OutTextXY(623,72,CheckMarkChar);}
      end
    end;
    lbase:=nil;
    ObjList;
    if (ep.owner<>0) and (ep.owner<>player) and (not IsData[ep.owner]) and
       (ep.activity and EP_NoBase<>0) then
    begin
      SetColor(IIF(newpln and NP_Base=0,cOPInfo,cPInfo));
      OutTextXY(640-9*8,ListY,'<No Base>');
    end;
    {$IFDEF VPACC}
    { this re-uses the place where VPA usually says '<Planet>'. When
      we are at a planet, there's no point in going to one :-) }
    if (turn=today) and PHOST and EnableGive and (p<>nil) and (p^.owner=player) then
    begin
      phc := GetPHostCmd(phc_GivePlanet, number);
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
    ExtFeatInfoDisplayHook;
  end;

procedure BaseStorage;
  type  str18   = string[18];
  var   s       : string[7];
        l,l0    : word;
        i,j     : byte;
        sl0     : int;
        myrace  : int;
  procedure Say (s:str18);
    begin
      if (l>=BL0) and (l<=BL0+BL2-BL1) then
      begin
        OutTextXY(MX0,BL1+l-BL0,s);
        sl0:=0;
      end
      else if l>BL0+BL2-BL1 then bOver:=Yes;
      inc(l,8);
    end;
  procedure SLine;
    begin
      if (l<>l0) and (l>=BL0+8) and (l<=BL0-BL1+BL2+8) then
      begin
        sl0:=BL1+l-BL0+3;
        Line(MX0,sl0,639,sl0);
      end;
      inc(l,8); l0:=l;
    end;
  begin
    Clear(MX0,BL1,639,BL2+15);
    bOver:=No;
    sl0:=0;
    with lbase^ do
    begin
      if TrueHullByRace then myrace:=Race[owner]
                        else myrace:=owner;
      l:=BL1; l0:=BL1;
      s:='';
      for i:=1 to MAX_RH do              {4.1.74: was 20}
        for j:=1 to HH[i] do
        begin
          if (cHl=i) and (s='') then
            begin SetColor(Yellow); s:='1' end
          else SetColor(cBInfo);
          Say(Hulls[RaceHull[myrace,i]].name);
        end;
      SetColor(cBInfo);
      SLine;
      for i:=1 to 9 do
        if EE[i]<>0 then
        begin
          SetColor(IIF(cEl=i,Yellow,cBInfo));
          Say(NStr(EE[i])+' '+Proper(EE[i],Engines[i].name));
        end;
      SetColor(cBInfo);
      SLine;
      for i:=1 to 10 do
        if WW[i]<>0 then
        begin
          SetColor(IIF(cWl=i,Yellow,cBInfo));
          Say(NStr(WW[i])+' '+Proper(WW[i],Beams[i].name));
        end;
      SetColor(cBInfo);
      SLine;
      for i:=1 to 11 do {4.1.0}
        if LL[i]<>0 then
        begin
          SetColor(IIF(cTl=i,Yellow,cBInfo));
          Say(NStr(LL[i])+' '+Proper(LL[i],Torps[i].name+' launcher'));
        end;
      SetColor(cBInfo);
      SLine;
      for i:=1 to 11 do
        if TT[i]<>0 then Say(NStr(TT[i])+' '+Proper(LL[i],Torps[i].name+' torpedo'));
      SLine;
    end;
    if sl0<>0 then
    begin
      SetColor(Black);
      Line(MX0,sl0,639,sl0);
    end;
    SetColor(cBInfo);
    l:=BL0-BL1+BL2+8; l0:=0; SLine;
    SetColor(White);
    if BL0>BL1 then OutTextXY(MX0,BL2+8,'Home');
    if bOver   then OutTextXY(640-3*8,BL2+8,'End');
  end;

procedure LastBuilt(var id:word);
var i, lap : int;
    built : string[2];
begin
      i:=BuildQ(0);
      if (i<1) or (i>NUM_PLANETS) then i:=0; {PORT: stored value can be no planet id; DOS then scanned unrelated memory}
      if (i<>0) then begin               {Data found...}
        if (i=id) then begin
          SetColor(Green); built[2]:='L'; 
         end else built[2]:=' ';
        if (BuildQ(id)>0) then built[1]:='B'
        else built[1]:=' ';
        lap := 1;
        repeat
          inc(i);
          if i>NUM_PLANETS then begin i:=1; inc(lap); end;
          if (lap=3) then i:=0;        { No base at all }
        until (TTurn^.data^.base[i]<>NIL) or (i=0);
        if (i=id) then begin SetColor(LightRed); built[2]:='N'; end;      
        OutTextXY(MX0+16*8,88,built); {Quapla Last Base built}
      end;
end;
procedure BaseInfo;
  var   l       : int;
        number  : word;
        hull_nr : int;
        myrace  : int;
        ue      : PUtil39QueueEntry;
        no_c    : boolean;
        nbq,ibq : longint;   {4.1.71}
  begin
    if ltype<>LockP then Exit;
    number:=lock and LockLo;
    if (number=0) or (number>NUM_PLANETS) then Exit;
    lplan:=TTurn^.data^.planet[number];
    lbase:=TTurn^.data^.base[number];
    if lbase=nil then Exit;
    Clear(MX0,72,639,358);
    if ((actlist[number] and LockB)<>LockB) or (turn<>today)  then SetColor(cActive)
                                                              else SetColor(cNonActive);
    OutTextXY(MX0,72,'Starbase '+NStr(number));
    OutTextXY(MX0,80,PlanName^[number]);
    BL0:=BL1;
    with lbase^ do
    begin
      SetColor(cBInfo);
      OutTextXY(MX0,96,'Defense:  '+NStr0(defense));
      OutTextXY(MX0,104,'Damage:');
      if damage>0 then
      begin
        SetColor(LightRed);
        OutTextXY(MX0+10*8,104,NStr(damage)+'%');
        SetColor(cBInfo);
      end;
      OutTextXY(MX0,112,'Fighters: '+NStr(fighters));
      OutTextXY(MX0,120,'Primary order:');
      OutTextXY(MX0,128,' '+BaseOrdName(order)); {4.0a8}
      OutTextXY(MX0,144,'Tech. levels:');
      OutTextXY(MX0,152,' Engines     '+NStr(El));
      OutTextXY(MX0,160,' Hulls       '+NStr(Hl));
      OutTextXY(MX0,168,' Weapons     '+NStr(Wl));
      OutTextXY(MX0,176,' Torpedoes   '+NStr(Tl));
      OutTextXY(MX0,192,'Base storage:');
      SetLineStyle(SolidLn,0,NormWidth);
      Line(MX0,203,639,203);
      BaseStorage;
      LastBuilt(number);
      l:=CheckClone(number);
      SetColor(Yellow);
      if cHl<>0 then OutTextXY(MX0,BL2+16,'BUILDING SHIP')
      else if l>0 then OutTextXY(MX0+6*8,BL2+16,'CLONING');
      if fOp<>0 then
      begin
        if fOp=1 then OutTextXY(MX0,BL2+32,'FIXING Ship '+NStr0(fShip));
        if fOp=2 then OutTextXY(MX0,BL2+32,'RECYCLING '+NStr0(fShip));
      end;
      no_c := false;
{$IFDEF VPACC}
      if (turn=today) and (distlock=0) then begin
        if TrueHullByRace then myrace:=Race[owner] else myrace:=owner;
        if l>0    then hull_nr := TTurn^.data^.ship[l]^.hull else
        if cHl<>0 then hull_nr := RaceHull[myrace, cHl] else
         hull_nr := 0;
        ue := GetQueueEntry(number);
        if (ue<>nil) and (hull_nr<>0) then begin
          if hull_nr<>ue^.hull then SetColor(LightGray)          {4.1.71: the position no longer applies}
          else begin                                         {4.1.71 (VPA-Linux b346f94): share of all bases}
            nbq:=0;
            for ibq:=1 to 11 do inc(nbq,TTurn^.score[ibq][4]);
            if nbq<=0 then SetColor(White)
            else if ue^.qpos*100>nbq*50 then SetColor(LightRed)
            else if ue^.qpos*100>nbq*25 then SetColor(Yellow)
            else if ue^.qpos*100>nbq*10 then SetColor(LightGreen)
            else SetColor(White);
          end;
          SetTextJustify(RightText, TopText);
          OutTextXY(MX0 + 144, BL2 + 16, '@' + NStr(ue^.qpos));
          SetTextJustify(LeftText, TopText);
          no_c := true;
        end;
      end;
{$ENDIF}
      if RWMode and (turn=today) and (distlock=0) then
      begin
        SetColor(White);
        OutTextXY(MX0,96,'D');
        OutTextXY(MX0+8*8,120,'o');
        OutTextXY(MX0,144,'T');
        OutTextXY(MX0,BL2+16,'B');
        if (cHl=0) and (l<=0) then
        begin
          SetColor(cBInfo);
          OutTextXY(MX0+8,BL2+16,'uild ship');
        end;
        if l>=0 then
          if cHl<>0 then
          begin
            SetColor(White);
            if not no_c then OutTextXY(632,BL2+16,'C');
          end else
          if l=0 then
          begin
            SetColor(cBInfo);
            OutTextXY(MX0+13*8,BL2+16,'Clone');
            SetColor(White);
            OutTextXY(MX0+13*8,BL2+16,'C');
          end
          else begin
            SetColor(White);
            OutTextXY(MX0+6*8,BL2+16,'C');
          end;
        SetColor(cBInfo);
        OutTextXY(MX0,BL2+24,'Buy torps/fighters');
        SetColor(White);
        OutTextXY(MX0+2*8,BL2+24,'y');
        if fOp=0 then
        begin
          SetColor(cBInfo);
          OutTextXY(MX0,BL2+32,'Fix ship   Recycle');
          SetColor(White);
          OutTextXY(MX0,BL2+32,'F          R');
        end
        else if fOp<>2 then OutTextXY(MX0,BL2+32,'F                R')
                       else OutTextXY(MX0,BL2+32,'R                F');
        {Display status of object on the act-list.}
        if ((actlist[number] and LockB) = LockB) and ShowCheckMark then begin
          DrawCheckMark( 623, 72, CheckMarkColor);
          {SetColor(CheckMarkColor); OutTextXY(623,72,CheckMarkChar);}
        end;
      end;
    end;
    ObjList;
    ExtFeatInfoDisplayHook;
  end;

function DoChooseNumber(x,y,len,arrow: long; yes_no : Boolean; min_,max_,initnumber : long):long;
{
   line - number of digits to underline
}
var
        c       : byte;
        what,k  : long;
        s       : string[16];
procedure PutNum;
var
        s       : string[16];
begin
        Clear(x,y,x+len*8-1,y+7);
        SetColor(c);
        Str(what,s);
        OutTextXY(x,y,s);
end;

procedure BuildStruct(i: long);
begin
        inc(what,i);
        what:=maxL(minL(what,max_),min_);
end;

begin
        c       := LightGreen;
        what    := initnumber;

        repeat
                PutNum;
                SetColor(Yellow);
                Line(x,y+7,x+len*8-1,y+7);
                if (yes_no) then Clear(x+arrow*8,y,x+arrow*8+16-1,y+8);
                repeat ArrowBlink(x+arrow*8,y) until KeyPressed;
                SetColor(Black);
                Line(x,y+7,x+len*8-1,y+7);
                ch:=ReadKey;
                case ch of
                $4B00   : BuildStruct(-1);
                $4D00   : BuildStruct(1);
                $7300   : BuildStruct(-10);
                $7400   : BuildStruct(10);
                $9B00   : BuildStruct(-100);
                $9D00   : BuildStruct(100);
                ord('0')..ord('9')      : begin
                        GetStr1stKey:=ch;
                        s:=GetStr(x,y,len);
                        if GetStrKey=13 then
                          begin
                                k:=Value(s);
                                BuildStruct(k-what);
                          end;
                        end;
                $3B00   : begin
                          what := -999; {Exit Identifier for Help in Function}
                        end; 
(*                $4800   : begin
                          what := -991; {Exit Identifier for UP in Function}
                        end; 
                $5000   : begin
                          what := -992; {Exit Identifier for DOWN in Function}
                        end; Undone yet... *)
                        
                end;
        until (ch=13) or (ch=27) or (what=-999);
        DoChooseNumber := what;
  end;
  
  
  
Procedure MyCalc;
var i,ls  :int;
    s,s2  :str40;
    cur   :boolean;
    t0    :long;

procedure DrawCursor(x,y:int);
    begin
      SetWriteMode(XORPut);
      SetColor(White);
      Line(x,y+8,x+7,y+8);
      SetWriteMode(NormalPut);
      cur:=not cur;
    end;
  
  
{4.1.80: rewritten - 64 bit numbers with sign (was 16 bit: 300*300=24464), a division by zero is
 a message (was a run-time error), only Del clears (was every extended key), backspace on the empty
 field does nothing.  The number typed is always read from the text on the screen. }
function MyGetNum(xa,ya:int):string;
 const MaxLen    = 17;                   { characters that fit in the panel }
       MaxNum    = 999999999999.0;       { 12 digits }
 var mych        : str40;
     num1,num2,r : int64;
     op          : char;                 { #0 none yet }
     opp         : int;                  { place of op in mych }
     dy,dx       : integer;
     err         : string[16];
     sq          : boolean;

 function N2S (n:int64) : str40;
  var t : str40;
  begin
    System.Str(n,t); N2S:=t;
  end;

 procedure GetNums;                      { mych -> num1, num2; empty or '-' = 0 }
  var c : integer;
  begin
    num1:=0; num2:=0;
    if op=#0 then
    begin
      System.Val(mych,num2,c); if c<>0 then num2:=0;
    end
    else begin
      System.Val(Copy(mych,1,opp-1),num1,c); if c<>0 then num1:=0;
      System.Val(Copy(mych,opp+1,40),num2,c); if c<>0 then num2:=0;
    end;
  end;

 procedure ShowLine;
  begin
    bar(xa,ya,xa+dx,ya+dy);
    outtextxy(xa,ya,mych);
    ls:=Length(mych);
  end;

 procedure ClearAll;
  begin
    mych:=''; op:=#0; opp:=0;
  end;

 BEGIN
 dy:=40;
 dx:=639-xa;
 ls:=0;
 ClearAll;
 repeat
  cur:=Off; t0:=Timer;
  while not KeyPressed do
   if Timer>t0+1 then begin DrawCursor(xa+ls*8,ya); t0:=Timer end;
   if cur then DrawCursor(xa+ls*8,ya);

    ch:=readkey;
    case ch of
        ord('0')..ord('9')      :
                    if Length(mych)<MaxLen then
                    begin
                      mych:=mych+chr(ch);
                      ShowLine;
                    end;
{backspace} 8       :if mych<>'' then
                    begin
                      if (op<>#0) and (opp=Length(mych)) then begin op:=#0; opp:=0 end;
                      Delete(mych,Length(mych),1);
                      ShowLine;
                    end;
        ord('+'),ord('-'),ord('*'),ord('/')     :
                    if Length(mych)<MaxLen then
                    if (op=#0) and (mych<>'-') then
                    begin
                      if (mych='') and (ch<>ord('-')) then mych:='0';
                      if mych<>'' then begin op:=chr(ch); opp:=Length(mych)+1 end;     { else the sign of the first number }
                      mych:=mych+chr(ch);
                      ShowLine;
                    end
                    else if (ch=ord('-')) and (opp=Length(mych)) and (op<>#0) then     { sign of the second number }
                    begin
                      mych:=mych+'-';
                      ShowLine;
                    end;
        13,ord('='),ord('s')    :
                    begin
                      sq:=(ch=ord('s'));
                      if sq or (op<>#0) then
                      begin
                        GetNums;
                        err:=''; r:=0;
                        if sq then
                          if num2<0 then err:='no square root' else r:=round(sqrt(num2))
                        else
                        case op of
                          '+' : r:=num1+num2;
                          '-' : r:=num1-num2;
                          '*' : if Abs(1.0*num1*num2)>MaxNum then err:='too large' else r:=num1*num2;
                          '/' : if num2=0 then err:='division by 0' else r:=num1 div num2;
                        end;
                        if Abs(1.0*r)>MaxNum then err:='too large';
                        ShowLine;
                        if err<>'' then OutTextXY(xa,ya+16,err)     { the line stays, to be corrected }
                        else begin
                          if sq then OutTextXY(xa,ya+16,'sqrt '+N2S(num2))
                          else begin
                            OutTextXY(xa+16,ya+16,N2S(num1));
                            OutTextXY(xa,ya+24,op+' '+N2S(num2));
                          end;
                          OutTextXY(xa,ya+32,'= '+N2S(r));
                          ClearAll;
                          mych:=N2S(r);
                          bar(xa,ya,xa+dx,ya+8);
                          outtextxy(xa,ya,mych);
                          ls:=Length(mych);
                        end;
                      end;
                    end;
{DEL}  $5300 :      begin
                      ClearAll;
                      ShowLine;
                    end;
    end;

 until ch=27;  {enter}

 MyGetNum:=mych;
end;

begin
  WriteFreeMem;
  MouseOff;
  MouseDisabled:=True;
  Clear(MX0,72,639,479);
  OutTextXY(MX0,72,'My Calculator');
  OutTextXY(MX0,72+1*8,'=============');
  OutTextXY(MX0,72+2*8,'ESC = to end');
  OutTextXY(MX0,72+4*8,'Operators:');
  OutTextXY(MX0,72+5*8,'-----------');
  OutTextXY(MX0,72+6*8,'+ - * /');
  OutTextXY(MX0,72+7*8,'s - Square Root');
  OutTextXY(MX0,72+8*8,'Del - Clear');      {4.1.80}
  OutTextXY(MX0,72+9*8,'Multiply lay with');
  OutTextXY(MX0,72+21*8,'Multiply sweep w.');
  for i := 1 to 10 do begin
    Str((i*i*(UnitsPerTorpRate[player]/100)):4:0,s);
    OutTextXY(MX0,72+9*8+i*8,s+' ^ '+Torps[i].name);
    Str((i*i*SweepRate*1.0):4:0,s);
    Str((i*i*WebSweepRate*1.0):4:0,s2);
    OutTextXY(MX0,72+21*8+i*8,s+'/'+s2+' ^ '+Beams[i].name);
  end;
   
  MyGetNum(MX0,72+33*8);
    
  NewMenu;
  MouseDisabled:=False;
  MouseOn;
  ch:=1;		{ don't redraw map }
  
end;

(* No use anymore.... 
procedure SimGA;
type  NArray = array[0..3,0..9] of int;

var dp, i : int;
    num, df, af, GAMin, GAmax, ar, dr, GARem, GA, calc : long;
    a : NArray;

{
   procedure AdvChooseNumber(var a :long);
   a - Array [Counter,Data]
   [0,0]  : Length of array [1..x]
   [0,1]  : Index
   [x,1]  : Data of variable x
   [x,2]  : Min
   [x,3]  : Max
   [x,4]  : Init Number
   [x,5]  : X-Pos on Screen
   [x,6]  : Y-Pos on Screen
   [x,7]  : length
   [x,8]  : arrow
   [x,9]  : yes=1, no=0
   
   x=1: Colonists
   x=2: Defense
   x=3: New Colonists}
         
procedure AdvChooseNumber(var a : NArray);

{
   a - Array [Counter,Data]
   [0,0]  : Length of array [1..x]
   [0,1]  : Index
   [x,1]  : Data of variable x
   [x,2]  : Min
   [x,3]  : Max
   [x,4]  : Init Number
   [x,5]  : X-Pos on Screen
   [x,6]  : Y-Pos on Screen
   [x,7]  : length
   [x,8]  : arrow
   [x,9]  : yes=1, no=0
   
   Old Data
   x,y,len,arrow: long; yes_no : Boolean; min_,max_,initnumber : long):long;
   line - number of digits to underline
}
var
        x,y,len,arrow,yes_no,min_,max_,what : long;
        k       : long;
        s       : string[16];
procedure PutNum;
var
        s       : string[16];
begin
        Clear(x,y,x+len*8-1,y+7);
        SetColor(LightGreen);
        Str(what,s);
        OutTextXY(x,y,s);
end;

procedure BuildStruct(i: int);
begin
        inc(what,i);
        a[a[0,1],1]:=max(min(what,max_),min_);
end;

begin
        if a[0,1] > a[0,0] then exit; {Out of limits}
        Min_ := a[a[0,1],2];
        Max_ := a[a[0,1],3];
        what := a[a[0,1],1];
        x := a[a[0,1],5];
        y := a[a[0,1],6];
        len := a[a[0,1],7];
        arrow := a[a[0,1],8];
        yes_no := a[a[0,1],9];
        
                PutNum;
                SetColor(Yellow);
                Line(x,y+7,x+len*8-1,y+7);
                if (yes_no>0) then Clear(x+arrow*8,y,x+arrow*8+16-1,y+8);
                repeat ArrowBlink(x+arrow*8,y) until KeyPressed;
                SetColor(Black);
                Line(x,y+7,x+len*8-1,y+7);
                ch:=ReadKey;
                a[a[0,1],4] := ch;
                case ch of
                $4B00   : BuildStruct(-1);
                $4D00   : BuildStruct(1);
                $7300   : BuildStruct(-10);
                $7400   : BuildStruct(10);
                $9B00   : BuildStruct(-100);
                $9D00   : BuildStruct(100);
                ord('0')..ord('9')      : begin
                        GetStr1stKey:=ch;
                        s:=GetStr(x,y,len);
                        if GetStrKey=13 then
                          begin
                                k:=Value(s);
                                BuildStruct(k-what);
                          end;
                        end;
                end;
  end;

procedure CalcResult;         
begin
    with lplan^ do begin
      if (colonists>50) then dp:=50+trunc(sqrt(colonists-50))
      else if (colonists>0) then dp:=colonists
      else dp:=0;
      
      df:=long(GroundDefenseFactor[owner]);
      af:=long(GroundKillFactor[player]);
      
      GAmin:=long(Ceil(colonists*(df/af)));
      GAmax:=long(Ceil(colonists*df*((1+dp/20.0)/af)));     {Quapla Formula changed}
      
      ar := long(a[1,1]*af); {??}
      dr := long(trunc (colonists * df*((1+a[2,1]/20.0))));
      
      if (ar>dr) then GARem := long(TRound((ar-dr)/af))
                 else GARem := long(TRound((ar-dr)/df));
                 
      GA := long(Ceil(colonists*df*((1+a[2,1]/20.0)/af)));
      
      calc := GARem; {Only this calculated yet}
    end;
end;

procedure ShowResults;
begin
    Clear(MX0,184+8*8,639,358);
    setcolor(green);
    if a[1,1] >= 0 then OutTextXY(MX0,184+8*8,'Colonists : '+Nstr0(a[1,1]));
    if a[2,1] >= 0 then begin
      OutTextXY(MX0,184+9*8,'Defense P : ');
      if (a[2,1]>dp) then setcolor(red);
      OutTextXY(MX0+8*12,184+9*8,Nstr0(a[2,1]));
      if (a[2,1]>dp) then setcolor(green);
    end;
    if a[3,1] >= 0 then OutTextXY(MX0,184+10*8,'New Clans : '+Nstr0(a[3,1]));

    OutTextXY(MX0,184+12*8,'A-Clans   : '+Nstr0(ar));
    OutTextXY(MX0,184+13*8,'D-Clans   : '+Nstr0(dr));
    OutTextXY(MX0,184+14*8,'Cal-AForce: '+Nstr0(GA));
   
    OutTextXY(MX0,184+16*8,'Attack-DP-Remain');
    OutTextXY(MX0,184+18*8,'show new owner:');
    { Calclulate Attack Force }
    if (calc<0) then begin
      SetColor(lightred);
      OutTextXY(MX0,184+19*8,copy(RaceName[lplan^.owner],1,10)+': '+Nstr0(minL(calc*(-1),lplan^.colonists)));
    end else if (GARem>0) then OutTextXY(MX0,184+19*8,copy(RaceName[player],1,10)+': '+Nstr0(calc))
    else begin
      SetColor(Yellow);
      OutTextXY(MX0,184+19*8,'unowned Planet');
    end;  
    
    setcolor(white);
    OutTextXY(MX0,184+16*8,'A');
    OutTextXY(MX0+8*8,184+16*8,'P');
    OutTextXY(MX0+8*10,184+16*8,'R');    
end;

begin
  MouseOff;
  Calc := 0;
  for i := 1 to 3 do begin   {Initialize Data}
    a[i,1] := 0;
    a[i,2] := 0;
    a[i,3] := 9999;
    a[i,4] := 0;
    a[i,5] := MX0+8*12;
    a[i,6] := 184+8*8+(i-1)*8;
    a[i,7] := 4;
    a[i,8] := -2;
    a[i,9] := 1;
  end;
  a[0,0] := 3; a[0,1] := 1; a[3,1] := -1; a[2,3] := 999;
 
  Clear(MX0,184,639,358);
  CalcResult;
  ShowResults;    
  setcolor(green);
  OutTextXY(MX0,184,'Ground Attack Sim');
  OutTextXY(MX0,184+1*8,'===============ESC');

  OutTextXY(MX0,184+3*8,'Colonists : '+Nstr0(lplan^.colonists));
  OutTextXY(MX0,184+4*8,'Max. Def. : '+Nstr0(dp));
  OutTextXY(MX0,184+5*8,'Min-AForce: '+Nstr0(GAmin));
  OutTextXY(MX0,184+6*8,'Max-AForce: '+Nstr0(GAmax));
          
  repeat
    AdvChooseNumber(a);
    Case a[a[0,1],4] of
        $3B00   : begin
                    helpscr:=5;
                    Help;
                    DrawMap(yes);
                    helpscr:=0;
                   {Exit Identifier for Help in Function}
                  end; 
        $4800   : begin
                    repeat
                      dec(a[0,1],1);
                      if a[0,1]<1 then a[0,1] := a[0,0]; {Identifier for UP in Function}
                    until (a[a[0,1],1]>=0);
                  end; 
        $5000   : begin
                    repeat
                      inc(a[0,1],1);
                      if a[0,1]>a[0,0] then a[0,1] := 1; {Identifier for UP in Function}                          
                    until (a[a[0,1],1]>=0);
                  end;
        ord ('a') : begin
                    if a[1,1] <= 0 then a[1,1] := 0;
                    if a[2,1] <= 0 then a[2,1] := 0;
                    a[3,1] := -1;
                    a[0,1] := 1;
                  end;
        ord ('p') : begin
                    a[1,1] := -1;
                    if a[2,1] <= 0 then a[2,1] := 0;
                    if a[3,1] <= 0 then a[3,1] := 0;
                    a[0,1] := 2;
                  end;
        ord ('r') : begin
                    if a[1,1] <= 0 then a[1,1] := 0;
                    a[2,1] := -1;
                    if a[3,1] <= 0 then a[3,1] := 0;
                    a[0,1] := 3;
                  end;
                  
       end;
       
    CalcResult;
    ShowResults;
  until (a[a[0,1],4] in [27]);
  {force:=number or LockS;}
  ForceKey:=13;
  MouseOn;
end;
*)
procedure SimOwnGroundAttack;
begin
	repeat 
		inc(iRace);
		if (iRace>11) then iRace:=0;
	until not (iRace=player);
	PlanetInfo;
end;

procedure SimGroundAttack(Input:byte);
{Input: 1: Conlonist
        2: Defense}
type  NArray = array[0..2,0..9] of int;

var dp, i : int;
    num, df, af, GAMin, GAmax, ar, dr, GARem, GA, calc : long;
    a : NArray;

{
   a - Array [Counter,Data]
   [0,0]  : Length of array [1..x]
   [0,1]  : Index
   [x,1]  : Data of variable x
   [x,2]  : Min
   [x,3]  : Max
   [x,4]  : Init Number
   [x,5]  : X-Pos on Screen
   [x,6]  : Y-Pos on Screen
   [x,7]  : length
   [x,8]  : arrow
   [x,9]  : yes=1, no=0
   
   x=1: Colonists
   x=2: Defense
   x=3: New Colonists}
         
procedure AdvChooseNumber(var a : NArray);
  var
          x,y,len,arrow,yes_no,min_,max_,what : int;
          k       : long;
          s       : string[16];
  procedure PutNum;
  var
          s       : string[16];
  begin
          Clear(x,y,x+len*8-1,y+7);
          SetColor(LightGreen);
          Str(what,s);
          OutTextXY(x,y,s);
  end;

  procedure BuildStruct(i: int);
  begin
          inc(what,i);
          a[a[0,1],1]:=max(min(what,max_),min_);
  end;

  begin
          if a[0,1] > a[0,0] then exit; {Out of limits}
          Min_ := a[a[0,1],2];
          Max_ := a[a[0,1],3];
          what := a[a[0,1],1];
          x := a[a[0,1],5];
          y := a[a[0,1],6];
          len := a[a[0,1],7];
          arrow := a[a[0,1],8];
          yes_no := a[a[0,1],9];
          
                  PutNum;
                  SetColor(Yellow);
                  Line(x,y+7,x+len*8-1,y+7);
                  if (yes_no>0) then Clear(x+arrow*8,y,x+arrow*8+16-1,y+8);
                  repeat ArrowBlink(x+arrow*8,y) until KeyPressed;
                  SetColor(Black);
                  Line(x,y+7,x+len*8-1,y+7);
                  ch:=ReadKey;
                  a[a[0,1],4] := ch;
                  case ch of
                  $4B00   : BuildStruct(-1);
                  $4D00   : BuildStruct(1);
                  $7300   : BuildStruct(-10);
                  $7400   : BuildStruct(10);
                  $9B00   : BuildStruct(-100);
                  $9D00   : BuildStruct(100);
                  ord('0')..ord('9')      : begin
                          GetStr1stKey:=ch;
                          s:=GetStr(x,y,len);
                          if GetStrKey=13 then
                            begin
                                  k:=Value(s);
                                  BuildStruct(k-what);
                            end;
                          end;
                  end;
    end;

begin
  Calc := 0;
  for i := 1 to 2 do begin   {Initialize Data}
    a[i,2] := 0;
    a[i,4] := 0;
    a[i,8] := -2;
    a[i,9] := 1;
  end;
  a[0,0] := 2; 
  a[0,1] := Input;
  a[1,1] := iColo; a[2,1] := iDefense;
  a[1,3] := 9999; a[2,3] := 999;
  a[1,5] := MX0+8*14; a[2,5] := MX0+8*11;
  a[1,6] := 200; a[2,6] := 248;
  a[1,7] := 4; a[2,7] := 3;
  repeat
    AdvChooseNumber(a);
    Case a[a[0,1],4] of
        $3B00   : begin
                    helpscr:=5;
                    Help;
                    DrawMap(yes);
                    helpscr:=0;
                   {Exit Identifier for Help in Function}
                  end; 
        $4800   : begin
                      dec(a[0,1],1);
                      if a[0,1]<1 then a[0,1] := a[0,0]; {Identifier for UP in Function}
                  end; 
        $5000   : begin
                      inc(a[0,1],1);
                      if a[0,1]>a[0,0] then a[0,1] := 1; {Identifier for UP in Function}                          
                  end;                  
       end;
    iColo := a[1,1]; iDefense := a[2,1];
    PlanetInfo;
  until (a[a[0,1],4] in [27,13]);
end;

function GetTeleportDataTX(pl:int; var mineral:byte; var data:int) : int;
{pl:         Planet to look at
 mineral:    Char of Minerals 'CNTDMS$'
 data:       Ammount of mineral
 RET:        correspondig Planet for TX, 0 if none, -1 if no corresponding RX}
var i,p_:int;
    j:byte;
begin
  GetTeleportDataTX:=0;
  with TTurn^.data^ do begin
    if (planet[pl]=NIL) or (planet[pl]^.when<>turn) then exit;                         {No Planet/This turn}
	if (base[pl]=NIL) and (planet[pl]^.build=0) then exit; 							   {No base built}
    p_:=player; if p_>20 then dec(p_,20); {while Buildbase player+=20}
    if (planet[pl]^.owner=p_) and {only player and base}       
       (planet[pl]^.fcode[1]='T') and (planet[pl]^.fcode[2]='X') then begin
      for j := 1 to 7 do if (planet[pl]^.fcode[3]=TPFCode[j]) then begin
        GetTeleportDataTX:=-1;
        mineral:=j;
        for i:=1 to NUM_PLANETS do begin
          if (planet[i]<>NIL) and (planet[i]^.owner=p_) and (planet[i]^.when=turn) and (planet[i]^.fcode[1]='R') and 
             (planet[i]^.fcode[2]='X') and (planet[i]^.fcode[3]=planet[pl]^.fcode[3]) then begin
            if (base[i]=NIL) then if (planet[i]^.build=0) then continue; {next one...}
            case mineral of
              1:  data:=planet[pl]^.colonists div 5;
              2:  data:=planet[pl]^.N div 5;
              3:  Data:=planet[pl]^.T div 5;
              4:  Data:=planet[pl]^.D div 5;
              5:  Data:=planet[pl]^.M div 5;
              6:  Data:=planet[pl]^.supplies div 5;
              7:  Data:=planet[pl]^.funds div 5;
            end;
            GetTeleportDataTX:=i;
            exit; {here go, thats our RX-Base}
          end;
        end;
      end;
    end;
  end;
end;

function GetTeleportDataRX(pl:int; var mineral:byte; var data:int) : int;
{pl:         Planet to look at
 mineral:    Char of Minerals 'CNTDMS$'
 data:       Ammount of minerals, total
 RET:        correspondig nr. planets for RX, 0 if none, -1 if no corresponding TX}
var i,p_,count:int;
    j:byte;
begin
  GetTeleportDataRX:=0;
  count:=0;
  with TTurn^.data^ do begin
    if (planet[pl]=NIL) or (planet[pl]^.when<>turn) then exit;
    if (base[pl]=NIL) then if (planet[pl]^.build=0) then exit; {No base built}
    p_:=player; if p_>20 then dec(p_,20); {while Buildbase player+=20}
    if (planet[pl]^.owner=p_) and {only player and base}       
       (planet[pl]^.fcode[1]='R') and (planet[pl]^.fcode[2]='X') then begin 
      for j:=1 to 7 do if (planet[pl]^.fcode[3]=TPFCode[j]) then begin
        mineral:=j; data:=0;
        for i:=1 to (pl-1) do 
          if ((planet[i]<>NIL) and (planet[i]^.owner=p_) and (planet[pl]^.fcode=planet[i]^.fcode)) 
			 and (planet[i]^.when=turn) and ((base[i]<>NIL) or ((planet[i]^.build=1) and (base[i]=NIL))) then
          begin count:=-2; GetTeleportDataRX:=count; 
          exit; end;             {RX with lower ID}
        if count=-2 then exit;
        count:=0;
        for i:=1 to NUM_PLANETS do begin
          if (planet[i]<>NIL) and (planet[i]^.owner=p_) and (planet[i]^.when=turn) and (planet[i]^.fcode[1]='T') and 
             (planet[i]^.fcode[2]='X') and (planet[i]^.fcode[3]=planet[pl]^.fcode[3]) and 
             ((base[i]<>NIL) or ((planet[i]^.build=1) and (base[i]=NIL))) then begin  {this one...}
            case mineral of
              1:  inc(data,planet[i]^.colonists div 5);
              2:  inc(data,planet[i]^.N div 5);
              3:  inc(data,planet[i]^.T div 5);
              4:  inc(Data,planet[i]^.D div 5);
              5:  inc(Data,planet[i]^.M div 5);
              6:  inc(Data,planet[i]^.supplies div 5);
              7:  inc(Data,planet[i]^.funds div 5);
            end;
            inc(count,1); {here go, thats one of our TX-Base}
          end;
        end;
        if count=0 then count:=-1;                    {No TX Found}
      end;
    end;
  end;
  GetTeleportDataRX:=count;
end;

procedure GetTeleport(PlanN:int);
var i,ii,col,pla,amo       :int;
    j                   : long;
    c                   : byte;
    fc,fcsave           :fcstr;
    s,ss                :string;
begin
  if (TTurn^.data^.planet[PlanN]=NIL) or (TTurn^.data^.planet[PlanN]^.when<>turn) or
     ((TTurn^.data^.planet[PlanN]^.build=0) and (TTurn^.data^.base[PlanN]=NIL)) then exit;
  Mouseoff;
  NewMenu;
  UnLockReservedMemory(MenuSize(MX0-112,354,631,15,Yes));
  with TTurn^.data^.planet[PlanN]^ do begin
    fcsave:=fcode;
    {TX-Codes}
    fc[1]:='T';
    fc[2]:='X';
    for i:=1 to 7 do begin
      fc[3]:=TPFcode[i];
      s:=fc+': ';
      fcode := fc;
      pla := GetTeleportDataTX(PlanN, c, amo);
      if pla>0 then begin
        s:=s+'Send '+copy('   '+Nstr0(amo),length(Nstr0(amo)),4)+TPFCode[c];
        s:=s+' -> #'+copy('  '+Nstr(pla),length(Nstr(pla)),3)+' : ';
        j:=amo;
        GetTeleportDataRX(pla, c, amo);
        s:=s+copy('   '+Nstr0(amo),length(Nstr0(amo)),4)+TPFCode[c];
        col:=white;
      end else if pla<0 then begin
        s:=s+'     no RX'+fc[3];
        j:=0; col:=lightgray;
      end;
      if fc=fcsave then col:=green;
      AddMenuItem(s,col,No);
    end;
    {RX-Rodes}    
    fc[1]:='R';
    for i:=1 to 7 do begin
      fc[3]:=TPFcode[i];
      s:=fc+': ';
      fcode := fc;
      pla := GetTeleportDataRX(PlanN, c, amo);
      if pla>0 then begin
        col:=white;
        s:=s+'Get  '+copy('   '+nstr0(amo),length(nstr0(amo)),4)+fc[3]+' <- '+copy('  '+Nstr(pla),length(Nstr(pla)),3)+'^ ';
        case i of
              1:  j:=colonists+amo;
              2:  j:=N+amo;
              3:  j:=T+amo;
              4:  j:=D+amo;
              5:  j:=M+amo;
              6:  j:=supplies+amo;
              7:  j:=funds+amo;
        end;
        ss:=': '+copy('   '+Nstr0(j),length(Nstr0(j)),4)+TPFCode[i];
        for ii := PlanN+1 to NUM_PLANETS do begin
          pla := GetTeleportDataRX(ii, c, amo);
          if (pla=-2) and (c=i) then begin
            ss:='-> #'+copy('  '+Nstr(ii),length(Nstr(ii)),3);
            col:=lightred;
            break;
          end;
        end;
        s:=s+ss;
      end else if pla=0 then begin
        s:=s+'     no valid RX'+fc[3];
        col:=lightgray;
      end else if pla=-1 then begin
        s:=s+'     no TX'+fc[3];
        col:=lightgray;      
      end else begin
        s:=s+'     ID is too high';
        col:=lightgray;
      end;
      if fc=fcsave then col:=green;
      AddMenuItem(s,col,No);
    end;
    AddMenuItem('Reset FCode <-> ESC to exit',yellow,No);
    fcode := fcsave;
  end;
  ChooseMenu(MX0-112,354,MX0-112,631,15,White,Yellow,1,No,Yes,-1);
  if (MenuKey<>27) then begin
    if Menuvalue=15 then fc:='QPL' else begin
      if Menuvalue<8 then fc[1]:='T'
      else begin dec(MenuValue,7); fc[1]:='R'; end;
      fc[2]:='X';
      fc[3]:=TPFCode[MenuValue];
    end;
    TTurn^.data^.planet[PlanN]^.fcode:=fc; 
    ChangeData(Pl,PlanN);    
    PlanetInfo; 
{    DrawMap(yes); Done in Main-Routine, shutdown why?}
  end; 
  NewMenu;
  LockReservedMemory;
  Mouseon;
end;

procedure ShowTeleport;
var pla,amo,count,line  :int;
    c,c2                : byte;
    
begin
  Mouseoff;
  NewMenu;
  UnLockReservedMemory(MenuSize(MX0,100,mx0+17*8,30,Yes));
  line:=1;
  AddMenuItem('Teleport-Info',white,No);
	AddMenuItem('TAB   to zoom',white,No);
  AddMenuItem('SPACE to center',white,No);
	for c2 := 1 to 7 do begin
    AddMenuItem('- - - - - - -',white,No);
    AddMenuItem('TX'+TPFcode[c2]+' / RX'+TPFcode[c2],yellow,No);
    for count :=1 to NUM_PLANETS do begin
      pla := GetTeleportDataTX(count, c, amo);
      if (c=c2) then 
      if (pla>0) then begin
        AddMenuItem('#'+copy('  '+Nstr(count),length(Nstr(count)),3)+
          '  -> '+copy('    '+Nstr0(amo),length(Nstr0(amo)),5)+TPFCode[c],magenta,No);
      end else if (pla=-1) then begin
        AddMenuItem('#'+copy('  '+Nstr(count),length(Nstr(count)),3)+' -- No RX'+TPFcode[c2],magenta,No);
      end;
    end;
    for count :=1 to NUM_PLANETS do begin
      pla := GetTeleportDataRX(count, c, amo);
      if (c=c2) then
      if (pla>0) then begin
        AddMenuItem('#'+copy('  '+Nstr(count),length(Nstr(count)),3)+
          '  <- '+copy('    '+Nstr0(amo),length(Nstr0(amo)),5)+TPFCode[c],lightmagenta,No);
      end else if (pla=-2) then begin 
        AddMenuItem('#'+copy('  '+Nstr(count),length(Nstr(count)),3)+' -- ID too High',lightmagenta,No);
      end else if (pla=-1) then begin
        AddMenuItem('#'+copy('  '+Nstr(count),length(Nstr(count)),3)+' -- No TX'+TPFcode[c2],lightmagenta,No);
      end;
    end;
  end;
  AddMenuItem('- - - - - - - -',white,No);
  AddMenuItem('No TX / RX',yellow,No);
  for count :=1 to NUM_PLANETS do begin
    if (TTurn^.data^.planet[count]=NIL) or 
       ((TTurn^.data^.planet[count]^.build=0) and (TTurn^.data^.base[count]=NIL)) or 
       (TTurn^.data^.planet[count]^.owner<>player) then continue;
    pla := GetTeleportDataTX(count, c, amo);
    if (pla=0) then pla := GetTeleportDataRX(count, c, amo);
    if (pla<>0) then continue;
    AddMenuItem('#'+copy('  '+Nstr(count),length(Nstr(count)),3)+' -- '+TTurn^.data^.planet[count]^.fcode,lightgray,No);
  end;
  ChooseMenu(MX0,100,MX0,mx0+17*8,30,White,lightgreen,1,No,Yes,-2);
  if (MenuKey<>27) then begin
    val(copy(MENUstring,2,3),pla,amo);
    if (amo=0) and (pla>0) and (pla<NUM_PLANETS+1) then begin
      force:=pla or LockP; forcekey:=13; end;
  end;
  NewMenu;
  LockReservedMemory;
  Mouseon; 
end;

procedure Ini_Init_Help;
const hlp = 'Help';
			empty = 'Empty';
		 
begin
	ini_add(ini_file_vpahelp,'List-Program','vh.exe','',ini_size_bool,@VPAHelp.List);
  ini_add(ini_file_vpahelp,hlp+'1',hlp+'\'+hlp+'\index.htm','',ini_size_bool,@VPAHelp.help1);
  ini_add(ini_file_vpahelp,hlp+'2',hlp+'\Teleport.txt','',ini_size_bool,@VPAHelp.help2);
	ini_add(ini_file_vpahelp,hlp+'3',hlp+'\Starbase.txt','',ini_size_bool,@VPAHelp.help3);
	ini_add(ini_file_vpahelp,hlp+'4',hlp+'\Unity.txt','',ini_size_bool,@VPAHelp.help4);
	ini_add(ini_file_vpahelp,hlp+'5',hlp+'\hostor~1.txt','',ini_size_bool,@VPAHelp.help5);
	ini_add(ini_file_vpahelp,hlp+'6',empty,'',ini_size_bool,@VPAHelp.help6);
	ini_add(ini_file_vpahelp,hlp+'7',empty,'',ini_size_bool,@VPAHelp.help7);
	ini_add(ini_file_vpahelp,hlp+'8',empty,'',ini_size_bool,@VPAHelp.help8);
	ini_add(ini_file_vpahelp,hlp+'9',empty,'',ini_size_bool,@VPAHelp.help9);
end; { Ini_Init_Addon }

procedure ShowRules;
const 
      lexist : boolean = FALSE;
var sr	: SearchRec;
    a,b : int;		
begin                                     {4.1.72: the help files live in the VPA64 Suite now}
  Clear(0,454,479,479);
  SetColor(Yellow);
  OutTextXY(4,458,'Help files: in the VPA64 Suite - button');
  OutTextXY(4,468,'"Help files" (VPA64SUITE.INI [Helps])');
end;

{$IFNDEF VPAMM}         {No Orbiter Addon for VPAMM}
procedure Orbiter;
type
  PExtPoint = ^TextPoint;
  TExtPoint = record
      X: Extended;
      Y: Extended;
  end;

var	number : word;
		i,j : int;
		x1,x2,y1,y2 : int;
		fx1, fx2, fy1, fy2 : int;
var prev, now, next, view1, view2, Center1, Center2: TExtPoint;
var R, Rs : PExtPoint;

var Dist, Move, Radius1, Radius2 : extended;
var m: Extended; { Steigung der Schnittpunktgeraden }
    n: Extended; { Y-Achsen-Abschnitt der Schnittpunktgeraden}
    p: Extended;
    q: Extended;


begin
		if ltype=LockP then number:=lock and LockLo
		else number:=PSearchXY(mmx,mmy);			
    if (number<1) or (number>NUM_PLANETS) or (not Addon.Orbiter) then Exit;
		SetLineStyle(UserBitLn,$5B5B,NormWidth);
		SetColor(yellow);
		now.x:=TTurn^.data^.xyplan[number,1];
    now.y:=TTurn^.data^.xyplan[number,2];
		Dist:=Distance(2000,2000,round(now.x),round(now.y));
{		OutTextXY(100,110,' 0: x: '+NStr0(x[1])+' y: '+NStr0(y[1])+' R: '+NStr0(round(dist[1])));
}		{Abs2Scr(2000,2000,x1,y1);
		DrawWCircle (x1,y1,round(dist)); }
	  if (TTurn^.prev^.data=nil) then LoadTurnData(TTurn^.prev);
		if (TTurn^.prev^.data <> NIL) then begin
			prev.x:=TTurn^.prev^.data^.xyplan[number,1];
			prev.y:=TTurn^.prev^.data^.xyplan[number,2];
		end else exit; {no last Turn}
		Move:=(Distance(round(now.x),round(now.y),round(prev.x),round(prev.y)));
{		OutTextXY(100,100+i*10,'-'+Nstr0(i-1)+': x: '+NStr0(x[i])+' y: '+NStr0(y[i])+' R: '+
		NStr0(round(dist[i]))+' DX: '+Nstr0(x1)+' DY: '+Nstr0(y1)+' D: '+Nstr0(move[i]));
}		{Abs2Scr(round(now.x),round(now.y),x1,y1);}
		Abs2Scr(round(prev.x),round(prev.y),x2,y2);
		{DrawWLine(x1,y1,x2,y2,Yes);}
		DrawMark (x2,y2, yellow, mrkCross);
		OutTextXY(x2-82,y2-3,nstr0(round(prev.x))+'/'+nstr0(round(prev.y)));
{		OutTextXY(100,170,'x1: '+nstr0(x[1])+' y1: '+nstr0(y[1])+' R1:'+nstr0(move[2])+
						 ' 2000 2000 R2:'+nstr0(dist[1]));}
		Center2.x := 2000; Center2.Y := 2000;
		Center1 := now;
		Radius1 := move; Radius2 := Dist+1;
  { m senkrecht auf dY / dX => m = -1 / (dY / dX) = - dX / dY}
	 m := (Center1.X - Center2.X) / (Center2.Y - Center1.Y);
   {// (X - Xm)² + (Y - Ym)² - r² = 0
   // n = Y, wenn X = 0 =>
   // (1) Xm1² + n² - 2 * n * Ym1 + Ym1² - r1² = 0
   // (2) Xm2² + n² - 2 * n * Ym2 + Ym2² - r2² = 0
   // (1) - (2) Xm1² - Xm2² + Ym1² - Ym2² - r1² + r2² + 2 * n * (Ym2 - Ym1) = 0
   // => n = (Xm1² + Ym1² - r1² - Xm2² - Ym2² + r2²) / 2 / (Ym1 - Ym2) }
   n := (Sqr(Center1.X) + Sqr(Center1.Y) - Sqr(Radius1) - Sqr(Center2.X) -
      Sqr(Center2.Y) + Sqr(Radius2)) / 2 / (Center1.Y - Center2.Y);
	 {// Y = m * X + n einsetzen in 0 = (X - Xm)² + (Y - Ym)² - r²:
   // 0 = (X - Xm)² + (m * X + n - Ym)² - r²
   // 0 = (m²+1) * X² + 2*(m*n-Xm-Ym*m) * X + Xm²+Ym²-r²+n²-2*Ym*n
   // 0 = X² + 2*(m*n-Xm-Ym*m)/(m²-1) * X + (Xm²+Ym²-r²+n²-2*Ym*n)/(m²-1)
   // p = (m*n-Xm-Ym*m)/(m²-1) }
   p := (m * n - Center1.X - Center1.Y * m) / (Sqr(m) + 1);

   {// 0 = X² + 2 * p * X + (Xm²+Ym²-r²+n²-2*Ym*n)/(m²-1)
   // 0 = (X + p)² - p² + (Xm²+Ym²-r²+n²-2*Ym*n)/(m²-1)
   // q = p² - (Xm²+Ym²-r²+n²-2*Ym*n)/(m²-1)}
   q := Sqr(p) - ((Sqr(Center1.X) + Sqr(Center1.Y) - Sqr(Radius1) + Sqr(n) -
      2 * Center1.Y * n) / (Sqr(m) + 1));

   {// 0 = (X + p)² - q => X = - p + Sqrt(q)
   // oder - p - Sqrt(q)}
   View1.X := - p - Sqrt(q);
   View2.X := - p + Sqrt(q);
   {// Y = m * X + n}
   View1.Y := m * View1.X + n;
	 View2.Y := m * View2.X + n;

		fx1 := round(View1.x); fy1 := round(View1.y);
		fx2 := round(View2.x); fy2 := round(View2.y);		
		Abs2Scr(fx1,fy1,x1,y1);
		DrawMark (x1,y1, red, mrkSquare);
		Abs2Scr(fx2,fy2,x2,y2);
		DrawMark (x2,y2, red, mrkSquare);
		OutTextXY(x1+5,y1-3,NStr0(fx1)+'/'+NStr0(fy1));
		OutTextXY(x2+5,y2-3,NStr0(fx2)+'/'+NStr0(fy2));
end;
{$ENDIF}    
end.

