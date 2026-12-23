{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{
*******************************************************************
* SCREEN.PAS - Main Part - Screen Output
*
* $Id: screen.pas,v 1.69 2014/01/11 11:40:04 sfplanets Exp $
*
*
*******************************************************************
}

{$I switches.inc}
Unit    Screen;
{$C MOVEABLE PRELOAD PERMANENT}
{$A-}

Interface

uses TPCompat, ptcgraph,AuxF,StrF,Mouse,VPAData,Ini,VPA2;

const
        cPInfo  : byte  = LightGreen;   { the order is used in CONFIG }
        cOPInfo : byte  = Green;
        cBInfo  : byte  = LightBlue;
        cSInfo  : byte  = Cyan;
        cIInfo  : byte  = Green;
        cWInfo  : byte  = Magenta;
        cUInfo  : byte  = Magenta;
        cmPNeut : byte  = White;
        cmIWeak : byte  = Green;
        cmIMod  : byte  = Yellow;
        cmIDang : byte  = Red;
        cmWorm  : byte  = LightRed;
        cmRoute : byte  = Magenta;
        cmTow   : byte  = Yellow;
        cmTrace : byte  = Magenta;
        cmDist  : byte  = Brown;
        cMsg    : byte  = Cyan;
        cMsgHL1 : byte  = Yellow;
        cMsgHL2 : byte  = White;
        cMsgHL3 : byte  = LightMagenta;
        cMsgKilled : byte = DarkGray;
        cActive : byte  = White;
        cNonActive : byte = DarkGray;
var
        cColors : array [0..1] of byte absolute cPInfo; { starting from kcPInfo }

type
        ColorType       = (_P_,_B_,_S_,_M_);
        ColorProf       = array [ColorType] of byte;
var
        RaceColor       : array [0..RACE_UNKNOWN] of ColorProf;

const
        AutoScroll      : boolean = On;
        StickyMouse     : boolean = On;
        StickyMouseRange : int = 1;   {4.1.71 (VPA-Linux f25c5ad): pixels the pointer may move and stay on the object (classic 1)}
        LargePlanets    : boolean = On;
        PlanetNames     : boolean = On;
        UseSmallFont    : boolean = On;
        ScreenSaverTime : longint = 5*60*18;
        BadVideoOrMouse : boolean = No;
        AutoUseGravity  : boolean = No;
        DullMissions    : boolean = No;
        ShowFinalHappy  : boolean = No;
        AltWormholes    : boolean = No;
        ShowMaxPop      : boolean = No;
        ShowCombatStrength : boolean = No;
        ShowMineTrack   : boolean = No; { for Future use: Show previous size of minefield }
        CrossPointer    : PointerShape =
                        ( ($FEFF,$FEFF,$FEFF,$FEFF,$FEFF,$FEFF,$FFFF,$0381,
                           $FFFF,$FEFF,$FEFF,$FEFF,$FEFF,$FEFF,$FEFF,$FFFF),
                          ($100,$100,$100,$100,$100,$100,0,$FC7E,
                           0,$100,$100,$100,$100,$100,$100,0) );
        GrMode  : boolean = No;
        GrMode0 : byte = 3;
        TextAttr: word = White;         { word, not byte! hi byte = 0 }
        MX0     = 496;
        MapX0   : int = 1000;           { UL corner of the map }
        MapY0   : int = 3000;
        MapSize : int = 2000;
        MapSSize: int = 479;            { full map size in screen pixels }
        MapWrap : boolean = No;
        ExplMap : boolean = No;
        NRatios = 6;
        PNRatio = 3;            { first ratio when planet names are shown }
        GWRatio = 4;            { first ratio when Gravity Wells are shown }
        Ratios  : array [1..NRatios,1..2] of int =
                ( (2000,479),(2,1),(1,1),(1,2),(1,4),(1,16));
(* The following variables have to be in the same order as in VPAScr! *)
(* I think I should rewrite this with a record - bbu *)
        ratioN  : byte = 1;
        x0      : int = 0;
        y0      : int = 0;
        showS   : boolean = Yes;
        showE   : boolean = Yes;
        showM   : boolean = Yes;
        showI   : boolean = Yes;
        showU   : boolean = Yes;
        showA   : boolean = Yes;
        showT   : boolean = No;
        showP   : boolean = Yes;
        showG   : boolean = No;
        showL   : boolean = No;         {ExtFeat: connections between planets}
        showX   : boolean = No;         {Show Minefield-Explosions}
        showC   : boolean = No;         {Show clock}
        showF   : boolean = No;         {Show Forecasts}
        showY   : byte = 0;             {Show Planet Ynfos}
        showW   : byte = 0;             {Show Warp-circles}
        showN   : boolean = No;
        showV   : boolean = No;         {Show View Teleport}
        showR3  : boolean = No;
        showR4  : boolean = No;
        showR5  : boolean = No;
(* till here *)
        NShows  = 16;                   { number of show flags on screen }
        NShowmax= 20;                   { number of show flags in VPAScr }
type
        VPAScr  = record
                        ratioN  : byte;
                        x0,y0   : int;
                        showS ,showE ,showM ,showI,
                        showU ,showA ,showT ,showP,
                        showG ,showL ,showX ,showC,  {ExtFeat: added showL}
                        showF, showY, showW ,showN,
                        showV                       : byte;
                        res3,res4,res5              : boolean; 
                        
                        { res*: reserved values, remove one for every 
                           new show* to keep size of VPAScr constant }
                        force   : int;
        end;
const
        VPASCR_Size     = SizeOf(VPAScr)*11;
        GetStrPwdChar   : char = #0;
        GetStr1stKey    : byte = 0;
        DefaultHilite   = 8;
        MenuHiliteColor : byte = DefaultHilite;
        mEvent          : word = 0;
        mdraw           : boolean = No;
        ch              : word = 0;
        ForceKey        : word = 0;
        helpscr         : int = 0;
        HelpName        : string[79] = 'VPA64.HLP'; {4.0a5}
        ResName         : string[79] = 'RESOURCE.PLN';
        FontName        : string[79] = '';
        glx             : int = 0;
        gly             : int = 0;
        VPASCR_INI      : string[24] = ''; {4.0a5: was 12}

const
        gmVesa640x480x256 = 3;

type
        menutext        = string[50];

var
        MenuValue       : int;
        MenuString      : menutext;
        MenuKey         : word;
        MenuData        : long;
        MenuData2       : int;
        BrownC          : pointer;
        Cross0          : pointer;
        ratio1,ratio2   : int;
        cx0,cy0         : int;
        mmx,mmy         : int;
        lx,ly           : int;
        GetStrKey       : byte;
        helpfile        : file;
        ScreenPos       : array [1..10] of VPAScr;
        LastActivityTime: longint;
        LastClockTime   : longint;
        OldX,OldY       : integer;

procedure EGAVGADriverProc;
procedure SmallFontProc;
procedure CloseGraphics;
procedure PortSetGraphMode (mode:int);   {PORT: replaces SetGraphMode}
procedure PortRestoreCrtMode;            {PORT: replaces PortRestoreCrtMode}
procedure PortPutPic (x,y:int; var bitmap; mode:word); {PORT: ship pictures}
procedure PortSavePalette;
procedure PortRestorePalette;
procedure WaitRetrace;
procedure WriteXY (x,y:byte; s:string);
procedure WriteXYAttr (x,y:byte; var s:string);
procedure MakeNumDots(x,y,c:int;num:long);
procedure MouseMotionHandler;
procedure MouseHandler;
procedure MouseOff;
procedure MouseOn;
procedure ResetMouse;
procedure MoveMouseTo (x,y:int);
procedure Clear (x1,y1,x2,y2:int);
function  GetStr (x,y:int; l:byte) : str40;
function  GetStrMore (x,y:int; l:byte; ss:str40) : str40;
procedure NewMenu;
procedure SaveMenu (var m:pointer);
procedure RestoreMenu (m:pointer);
function  MenuSize (x,y,x2:word; h:byte; SaveScr:boolean) : long;
procedure AddMenuItem (t:menutext; color:byte; sort:boolean);
procedure ChooseMenu (x,y,x1,x2:word; h,c,c1,v0:byte; AskVal,SaveScr:boolean; hlp:int);
type  TMenuQProc = procedure;
var   MenuQHook : TMenuQProc;          {4.1.50: "?" in a menu, drawn over the map}
procedure ArrowBlink (x,y:int);
procedure WriteTurn (turn:word);
procedure WriteShows;
procedure WriteFreeMem;
procedure InitRatios;
procedure WrapXY (var x,y:int);
procedure WrapWayPoint (x,y:int; var mx,my:int);
procedure Scr2Abs (sx,sy:int; var ax,ay:int);
function  Abs2Scr (ax,ay:int; var sx,sy:int) : boolean;
function  EnterHull (x,y,ha0:int; restore: boolean) : int;
function  EnterHullSim (x,y,cur:int; restore: boolean) : int;   {4.1.78}
function  EnterEngine (x,y,ha0:int; restore: boolean) : int;
function  EnterBeam (x,y,ha0:int; restore: boolean) : int;
function  EnterTorp (x,y,ha0:int; restore: boolean) : int;
procedure DrawHelpPrompt;
procedure DrawRightScreen;
procedure ClearInfo;
procedure PressAnyKey;
function  YesNo : boolean;
procedure Help;
var       ScrBuf : VPAScr;                {4.1.63}
procedure ScrToBuf;
procedure ScrFromBuf;
procedure WriteFCode (x,y:int; c:byte; fc:fcstr);
procedure WriteCoord;
procedure WriteHChange (nat:boolean);
procedure WriteMaxPop(cpos:integer;cdiff,sdiff,fdiff:longint);   {4.1.81: sdiff, fdiff = supplies, MC being beamed}
procedure WriteBaseNeed (y:int; dT,dD,dM,dF:longint);          {4.1.81}
procedure WriteDiskFood (y:int; cdiff,sdiff,fdiff:longint);    {4.1.81}
procedure WritePlanCombatStrength(n:integer);
procedure SayFuel;
procedure DrawGravityWell(x,y:int);
procedure DrawGravityWellEnv(x,y:int);
function  WellHypShip : boolean;        {4.1.60: an own hyperjump ship chosen or measured from}
var       WellHypDrawn : boolean;       {4.1.60: the wells were drawn for one}
procedure LoadAlternateFont;
function  CyrillicFont : boolean;   {4.1.82}
procedure ShowClock;
{$IFDEF VPACC}
procedure DisplayHullfuncs(const qr:THullFuncQueryResult; build:boolean; highpl,highlvl:int);
{$ENDIF}

Implementation

uses    PortWin, NuGame, {4.1.1}
        Keyboard,VHLP,SVGA,dos
{$IFDEF VPACC},
        Hullfunc
{$ENDIF};

Type
        Font16 = Array [char,0..15] of byte;

        iptr    = ^item;
        item    = record
                        next    : iptr;
                        n               : int;
                        c               : byte;
                        text    : menutext;
                  end;

const
        Menu    : iptr = nil;
        baColor = Yellow;
        baDelay = 7;
        tic     : byte = 1;
        bac     : byte = baColor;
        VGABuf  : pointer = nil;

var
        ti0     : long;

procedure EGAVGADriverProc; begin end; {PORT: BGI driver not linked}


{.Procedure rusfont; External;}
{.$L rusfont}

{$I rusfont.inc}

const
        ourFont : ^Font16 = @StandardFont;

procedure SmallFontProc; begin end; {4.1.82: the font is in little_vpa.inc}


{PORT: the DOS version switched the video mode to get a clean screen with
 default settings. In the window the same is done without a mode switch.}
procedure PortSetGraphMode (mode:int);
  begin
    if not GrMode then Exit;
    GraphDefaults;
    PortRestorePalette;
    ClearDevice;
  end;

procedure PortRestoreCrtMode;
  begin
  end;

{PORT: draws a picture that is stored in the Turbo Pascal 16 colour bitmap
 layout (ship pictures built by LoadPic, the small figures of the combat
 screen): word width-1, word height-1, then per line 4 bit planes, plane 3
 first.  It is converted to the layout of Free Pascal's PutImage.}
procedure PortPutPic (x,y:int; var bitmap; mode:word);
  var src     : PByte;
      w,h,bpl : longint;
      xx,yy,pl: longint;
      o       : longint;
      c       : word;
      p       : pointer;
      pw      : PWord;
      size    : longint;
  begin
    if not GrMode then Exit;
    src:=PByte(@bitmap);
    w:=PWord(src)^+1;
    h:=PWord(src+2)^+1;
    if (w<1) or (h<1) or (w>640) or (h>480) then Exit;
    bpl:=(w+7) div 8;
    size:=3*SizeOf(longint)+w*h*SizeOf(word);
    GetMem(p,size);
    PLongint(p)^:=w;                     { Free Pascal stores width and height, not width-1 }
    PLongint(p+SizeOf(longint))^:=h;
    PLongint(p+2*SizeOf(longint))^:=0;
    pw:=PWord(p+3*SizeOf(longint));
    o:=4;
    for yy:=0 to h-1 do
    begin
      for xx:=0 to w-1 do
      begin
        c:=0;
        for pl:=0 to 3 do
          if src[o+pl*bpl+(xx shr 3)] and ($80 shr (xx and 7))<>0 then c:=c or (8 shr pl);
        pw^:=c; Inc(pw);
      end;
      Inc(o,4*bpl);
    end;
    PutImage(x,y,p^,mode);
    FreeMem(p,size);
  end;

{PORT: colours of the window as they were when it was opened; the DOS version
 got them back by switching the video mode.}
var   PortPal0     : array [0..15,1..3] of smallint;
const PortPal0Set  : boolean = False;

procedure PortSavePalette;
  var i : integer;
  begin
    for i:=0 to 15 do GetRGBPalette(i,PortPal0[i,1],PortPal0[i,2],PortPal0[i,3]);
    PortPal0Set:=True;
  end;

procedure PortRestorePalette;
  var i : integer;
  begin
    if not PortPal0Set then Exit;
    for i:=0 to 15 do SetRGBPalette(i,PortPal0[i,1],PortPal0[i,2],PortPal0[i,3]);
  end;

procedure CloseGraphics;
  begin
    DisableMouse;
{$IFDEF DPMI}
    DeAllocateStatusBuffer;
{$ENDIF}
    if GrMode then
    begin
          PortBeforeCloseGraph;        {4.1.62: the refresh thread stops first}
          CloseGraph;
      {PORT: restoring the BIOS text mode is not needed}
      GrMode:=No;
    end;
  end;

procedure WaitRetrace;
  begin
  end;

{PORT: the DOS version let the BIOS draw text into the graphics screen
 (80x30 cells of 8x16 pixels). Here the same cells are drawn with VPA's
 own 8x16 font, which the DOS version already used for its SVGA mode.}
procedure WriteChar (x,y:byte; attr:integer; c:char);
var
        vp      : ViewPortType;
        fs      : FillSettingsType;
        sx,sy   : int;
        r,b     : int;
        row     : byte;
begin
  if not GrMode then Exit;
  GetViewSettings(vp);
  GetFillSettings(fs);
  SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
  sx:=x*8; sy:=y*16;
  SetFillStyle(SolidFill,Black);
  Bar(sx,sy,sx+7,sy+15);
  if c>' ' then
    for r:=0 to 15 do
    begin
      row:=ourFont^[c][r];
      if row<>0 then
        for b:=0 to 7 do
          if row and ($80 shr b)<>0 then PutPixel(sx+b,sy+r,attr and 15);
    end;
  SetFillStyle(fs.Pattern,fs.Color);
  SetViewPort(vp.x1,vp.y1,vp.x2,vp.y2,vp.Clip);
end;

procedure WriteXY (x,y:byte; s:string);
var
        curchar : byte;
begin
  for curchar:=1 to Length(s) do begin
    WriteChar(x,y,TextAttr,s[curchar]);
    Inc(x);
  end;
end;

procedure WriteXYAttr (x,y:byte; var s:string);
          { s: char,attr,char,attr,... }
var
        curchar : int;
begin
  curchar:=1;
  while curchar<Length(s) do begin
    WriteChar(x,y,ord(s[curchar+1]),s[curchar]);
    Inc(x);
    Inc(curchar,2);
  end;
end;

procedure MakeNumDots(x,y,c:int;num:long);
  var s:string; l:byte absolute s;
  begin  Str(num,s);
    if l>3 then PutPixel(x+(l-3)*8-1,y+7,c);
    if l>6 then PutPixel(x+(l-6)*8-1,y+7,c);
  end;

procedure MouseHandler;
  begin
    mEvent:=MouseEvent;
  end;

procedure MouseMotionHandler;
begin
        mEvent := MouseEvent;
        if mdraw then
        begin
          if MouseX<7 then MouseX:=7;
          if MouseX>472 then MouseX:=472;
          if MouseY<7 then MouseY:=7;
          cx0:=MouseX-7;
          cy0:=MouseY-7;
          PutImage(oldX-7,oldY-7,Cross0^,NormalPut);
          GetImage(cx0,cy0,cx0+14,cy0+14,Cross0^);
          SetColor(White);
          SetLineStyle(SolidLn,0,NormWidth);
          Line(cx0,MouseY,MouseX-2,MouseY);
          Line(MouseX+2,MouseY,MouseX+7,MouseY);
          Line(MouseX,cy0,MouseX,MouseY-2);
          Line(MouseX,MouseY+2,MouseX,MouseY+7);
          oldX := MouseX; oldY := MouseY;
        end;
end;

procedure MouseOff;
begin
        if not mdraw then Exit;
        if MousePresent then
                if useSVGA then
                        PutImage(oldX-7,oldY-7,Cross0^,NormalPut)
                else
                        HideMouse
        else
                PutImage(cx0,cy0,Cross0^,NormalPut);
        mdraw:=No;
end;

procedure MouseOn;
begin
        if mdraw then Exit;
        if MousePresent AND not useSVGA then
                ShowMouse
        else
        begin
        cx0:=Max(0,MouseX-7);
        cy0:=Max(0,MouseY-7);
        OldX := MouseX;
        OldY := MouseY;
        GetImage(cx0,cy0,cx0+14,cy0+14,Cross0^);
        SetColor(White);
        SetLineStyle(SolidLn,0,NormWidth);
        Line(MouseX-7,MouseY,MouseX-2,MouseY);
        Line(MouseX+2,MouseY,MouseX+7,MouseY);
        Line(MouseX,MouseY-7,MouseX,MouseY-2);
        Line(MouseX,MouseY+2,MouseX,MouseY+7);
        end;
        mdraw:=Yes;
end;

procedure ResetMouse;
  begin
    if MousePresent then
    begin
      RestoreMouseStatus;
          if useSVGA then
        HideMouse
      else
        SetPointerShape(CrossPointer,7,7);
      MoveMouse(MouseX,MouseY);
    end;
  end;

procedure MoveMouseTo (x,y:int);
  begin
        MouseOff;
        MoveMouse(x,y); 
        MouseOn;
  end;

procedure NewMenu;
  var   i       : iptr;
  begin
    while Menu<>nil do
      begin i:=Menu; Menu:=Menu^.next; Dispose(i) end;
  end;

procedure SaveMenu (var m:pointer);
  begin
    m:=Menu;
    Menu:=nil;
  end;

procedure RestoreMenu (m:pointer);
  begin
    Menu:=m;
  end;

function MenuSize (x,y,x2:word; h:byte; SaveScr:boolean) : long;
                { x,y,x2,h are the same as in ChooseMenu }
  var   ms      : long;
  begin
    ms:=h*SizeOf(item);
    if SaveScr then inc(ms,ImageSize(x-8,y-8,x2+7,y+h*8+7));
    MenuSize:=ms;
  end;

procedure AddMenuItem (t:menutext; color:byte; sort:boolean);
  var   i,i1    : iptr;
        lt      : byte absolute t;
  begin
    if MaxAvail<SizeOf(item) then Exit;
    New(i);
    if (lt>1) and (Copy(t,lt-1,2)=' 0') then dec(lt);
    i^.c:=color;
    i^.text:=t;
    i1:=Menu;
    if sort then
      while (i1<>nil) and (i^.text<i1^.text) do i1:=i1^.next;
    i^.next:=i1;
    if i1=nil then i^.n:=1 else i^.n:=i1^.n+1;
    if sort then
    begin
      i1:=Menu;
      while (i1<>nil) and (i1^.n>=i^.n) do
      begin
        inc(i1^.n);
        if i1^.n=i^.n+1 then begin i1^.next:=i; Break end;
        i1:=i1^.next;
      end;
    end;
    if i^.next=Menu then Menu:=i;
  end;

function FindItem (n:byte) : iptr;
  var   i       : iptr;
  begin
    i:=Menu;
    while (i<>nil) and (i^.n<>n) do i:=i^.next;
    FindItem:=i;
  end;

Procedure CenterPlanetID(var n:int);
  var   xx2,yy2,pla2 : int;
        i        : iptr;
  begin
    i:=FindItem(n);
    if i=nil then Exit;
    pla2:=0;
    val(copy(i^.text,2,3),pla2,xx2);
    if (xx2=0) and (pla2>0) and (pla2<NUM_PLANETS+1) then begin
      GetObjectCoord(pla2 or LockP,xx2,yy2);      
      CenterMap(xx2,yy2,yes);
    end;
  end;
    
procedure ChooseMenu (x,y,x1,x2:word; h,c,c1,v0:byte; AskVal,SaveScr:boolean; hlp:int);
  {     (x,y)   - coordinates of the menu bar UL corner
        (x2,y)  - coordinates of the menu bar UR corner (rightmost pixel)
                  image is saved 8 pixels around the menu bar
                  rectangle is drawn 3 pixels around the menu bar
        x1      - x coordinate where items are displayed
        h       - number of items in the menu bar
        c       - rectangle color
        c1      - highlighted text color
        hlp     - call help page number on F1
  }
  var   is      : long;
        p       : pointer;
        top     : byte;
        hei     : byte;
        ilen    : byte;
        s       : string[5];
        ls      : byte absolute s;
        xx,yy   : integer;
        ch_     : integer;
        pla     : integer;
        i,i0    : iptr;
        lm      : byte absolute MenuString;
        inp     : menutext;
  procedure ReDraw;
    var k       : byte;
        i       : iptr;
    begin
      Clear(x1-2,y,x2+2,y+h*8-1);
      i:=FindItem(top+hei-1);
      for k:=Min(h,Menu^.n) downto 1 do
      begin
        SetColor(i^.c);
        OutTextXY(x1,y+(i^.n-top)*8,Copy(i^.text,1,ilen));
        i:=i^.next;
      end;
    end;
  procedure Draw (hilite:boolean);
    var i       : iptr;
        yy      : int;
    begin
      i:=FindItem(MenuValue);
      if i=nil then Exit;
      MenuString:=i^.text;
      yy:=y+(i^.n-top)*8;
      SetFillStyle(SolidFill,IIF(hilite,MenuHiliteColor,0));
      Bar(x1-2,yy,x2+2,yy+7);
      SetColor(IIF(hilite,c1,i^.c));
      OutTextXY(x1,yy,Copy(i^.text,1,ilen));
    end;
  function InputVal (x:int; s1:char) : long;
    var iv      : long;
    begin
      yy:=y+(MenuValue-top)*8;
      {Clear(x,yy,x+4*8-1,yy+7);}
      SetColor(c);
      OutTextXY(x,yy,s1);
      s:=GetStr(x+8,yy,5);
      if ls=0 then MenuKey:=27
              else begin Val(s,iv,x); if x<>0 then MenuKey:=27 end;
      if MenuKey=27 then iv:=-1;
      InputVal:=iv;
    end;
  begin
    if Menu=nil then Exit;
    if FindItem(v0)=nil then v0:=1;
    if SaveScr then
    begin
      is:=ImageSize(x-8,y-8,x2+7,y+h*8+7);
      if MaxAvail<is then SaveScr:=No
      else begin
        GetMem(p,is);
        GetImage(x-8,y-8,x2+7,y+h*8+7,p^);
      end;
    end;
    MenuValue:=v0; MenuData:=0;
    top:=Max(v0-h+1,1);
    hei:=Min(h,Menu^.n);
    ilen:=(x2-x1+1) div 8; inp:='';
   repeat
    Clear(x-8,y-8,x2+7,y-1);
    Clear(x1,y,x2+7,y+7);
    Clear(x-8,y+8,x2+7,y+h*8+7);
    SetColor(c); SetLineStyle(SolidLn,0,NormWidth);
    Rectangle(x-3,y-3,x2+3,y+h*8+2);
    ReDraw;
    repeat
      Draw(Yes);
      MenuKey:=ReadKey;
      Draw(No);
      case MenuKey of
{up}    $4800   : if MenuValue>1 then
                  begin
                    dec(MenuValue);
                    if MenuValue<top then
                      begin dec(top); ReDraw end;
                  end;
{down}  $5000   : if MenuValue<Menu^.n then
                  begin
                    inc(MenuValue);
                    if MenuValue>=top+hei then
                      begin inc(top); ReDraw end;
                  end;
{pgup}  $4900   : if (MenuValue=top) then begin
                    MenuValue:=Max(1,MenuValue-hei+1);
                    if MenuValue<top then
                      begin top:=MenuValue; ReDraw end;
                  end else MenuValue:=top;
{pgdn}  $5100   : if (MenuValue=top+hei-1) then begin
                    MenuValue:=Min(Menu^.n,MenuValue+hei-1);
                    if MenuValue>=top+hei then
                      begin top:=MenuValue-hei+1; ReDraw end;
                  end else MenuValue:=top+hei-1;
{home}  $4700   : begin MenuValue:=1; if MenuValue<top then 
                    begin top:=1; ReDraw end;
                  end;
{end}   $4F00   : begin MenuValue:=Menu^.n; if MenuValue>=top+hei then 
                    begin top:=Menu^.n-hei+1; ReDraw end;
                  end;
{tab}   9       : if (hlp=-2) then Zoom(1);
{_tab}  $0F00   : if (hlp=-2) then Zoom(255);
{^tab}  $9400   : if (hlp=-2) then Zoom(0); 
{space} ord(' '): if (hlp=-2) then CenterPlanetID(MenuValue);               
{?}     ord('?'): if Assigned(MenuQHook) then          {4.1.50}
                  begin
                    ch_:=ch;
                    MenuQHook;
                    ch:=ch_;
                    drawmap(yes);
                  end;
{f1}    $3B00   : begin   
                    if (hlp>=0) then begin
                      helpscr:=hlp; {MyMax - Most common mistakes}
                      ch_ := ch;
                      Help;
                      ch := ch_;
                      helpscr:=0;
                      drawmap(yes);
                    end;
                  end;
      end;      
      if (Length(inp)=0) and (MenuKey IN [ord('a')..ord('z')]) then begin
        i0:=FindItem(MenuValue);
        if i0=nil then i0:=Menu;
        i:=i0^.next;
        if i=nil then i:=Menu;
        if i<>nil then
        while ((byte(i^.text[0])=0) or (UChr[byte(i^.text[1])]<>UChr[MenuKey])) do
        begin
          i:=i^.next;
          if i=nil then i:=Menu;
          if i=i0 then Break;
        end;
        if i<>i0 then
        begin
          MenuValue:=i^.n;
          top:=Max(MenuValue-h+1,1);
          ReDraw;
        end;
      end else if (Length(inp)=0) and (MenuKey in [ord('0')..ord('9')]) then begin
        if (MenuKey=ord('0')) then MenuValue:=Min(Menu^.n,top+9)   {4.1.80: 0 = the tenth line, was the eleventh}
        else MenuValue:=Min(Menu^.n,top+(MenuKey-Ord('1')));
        if (MenuValue>=top+hei) then begin top:=MenuValue-hei+1; ReDraw end;
      end else if (MenuKey IN [ord('a')..ord('z'), ord('A')..ord('Z'), 
                   ord('0')..ord('9'),ord(' '), ord('-'), ord('.')]) then begin
        if Menu<>nil then begin
          inp:=inp+Chr(MenuKey);
          i:=Menu;
          while (i<>nil) and not StrCmp(i^.text,inp,length(inp)) do i:=i^.next;
          if (i<>nil) then while (i^.next<>nil) and StrCmp(i^.next^.text,inp,length(inp))
            do i:=i^.next;
          if (i<>nil) then begin
            MenuValue:=i^.n;
            if (MenuValue<top) or (MenuValue>=top+hei) then
              begin  top:=Min(MenuValue,Menu^.n-hei+1); ReDraw;  end;
          end;
        end;
      end else inp:='';
      i:=FindItem(MenuValue);
      while (i<>nil) and (ITrim(i^.text)='') and (MenuValue>1) and (MenuValue<Menu^.n) do begin
        if (MenuKey=$4800) or (MenuKey=$4900) then dec(MenuValue)
        else inc(MenuValue);
        i:=FindItem(MenuValue);
      end;
    until (MenuKey=27) or (MenuKey=13) or (MenuKey=$3B00);
   until (MenuKey<>$3B00);
    if lm=0 then MenuKey:=27;
    if (MenuKey=13) then 
      if AskVal then begin
        while (lm>0) and (MenuString[lm] in ['0'..'9']) do dec(lm);
        if MenuString[lm]=' ' then MenuData:=InputVal(x1+lm*8-8,' ');
{       case MenuString[lm] of
          ' '     : MenuData:=InputVal(x1+lm*8-8,' ');
          '*'     : MenuData:=InputVal(x,'I');
          '#'     : MenuData2:=InputVal(x,'T');
          '/'     : begin MenuData:=InputVal(x,'I');
                          Clear(x,yy,x+4*8-1,yy+7);
                          if MenuKey<>27 then MenuData2:=InputVal(x,'T')  end;
        end;}
      end else MenuString:=FindItem(MenuValue)^.text;
    if SaveScr then
    begin
      PutImage(x-8,y-8,p^,NormalPut);
      FreeMem(p,is);
    end;
  end;

procedure Clear (x1,y1,x2,y2:int);
  begin
    SetFillStyle(SolidFill,Black);
    Bar(x1,y1,x2,y2);
  end;

function GetStr (x,y:int; l:byte) : str40;
  var   s       : str40;
        ls      : byte absolute s;
        ch      : byte;
        cur     : boolean;
        t0      : long;
        first   : boolean;
  procedure DrawCursor;
    begin
      SetWriteMode(XORPut);
      SetColor(White);
      Line(x+ls*8,y+8,x+ls*8+7,y+8);
      SetWriteMode(NormalPut);
      cur:=not cur;
    end;
  begin
    SetLineStyle(SolidLn,0,NormWidth);
    ls:=0; ch:=0; first:=Yes;
    repeat
      if GetStr1stKey=0 then
      begin
        cur:=Off; t0:=Timer;
        while not KeyPressed do
          if Timer>t0+1 then begin DrawCursor; t0:=Timer end;
        if cur then DrawCursor;
        ch:=ReadKey;
      end
      else begin ch:=GetStr1stKey; GetStr1stKey:=0 end;
      if ch in [8,32..175,224..239] then
      begin
        if first then begin Clear(x,y,x+l*8-1,y+7); first:=No end;
        if (ch=8) or (ch=127) then
        begin
          if ls>0 then
          begin
            SetColor(Black);
            OutTextXY(x+ls*8-8,y,'Û');
            dec(ls);
          end
        end
        else if ls<l then
        begin
          SetColor(White);
          OutTextXY(x+ls*8,y,char(IIF(GetStrPwdChar=#0,ch,byte(GetStrPwdChar))));
          s:=s+char(ch);
        end;
      end;
    until (ch=13) or (ch=27) or ((l=1) and (ls=1));
    if ch=27 then begin Clear(x,y,x+l*8-1,y+7); ls:=0 end;
    GetStr:=s;
    GetStrKey:=ch;
  end;

function GetStrMore (x,y:int; l:byte; ss:str40) : str40;
  var   s       : str40;
        ls      : byte absolute s;
        ch      : byte;
        cur     : boolean;
        t0      : long;
        first   : boolean;
        i       : byte;
  procedure DrawCursor; 
    begin
      SetWriteMode(XORPut);
      SetColor(White);
      Line(x+ls*8,y+8,x+ls*8+7,y+8);
      SetWriteMode(NormalPut);
      cur:=not cur;
    end;
  begin
    SetLineStyle(SolidLn,0,NormWidth);
    ls:=0; ch:=0; first:=Yes;
    
    if (length(ss)>0) then
    begin
      first := No;
    {  s    := ss;}
      i :=1;
      while (i <=  length(ss)) do begin
       s := s + ss[i];
       SetColor(White);
       OutTextXY(x+(ls-1)*8,y,char(IIF(GetStrPwdChar=#0,byte(ss[ls]),byte(GetStrPwdChar))));
       inc(i);
      end;
    end;
    
    repeat
      if GetStr1stKey=0 then
      begin
        cur:=Off; t0:=Timer;
        while not KeyPressed do
          if Timer>t0+1 then begin DrawCursor; t0:=Timer end;
        if cur then DrawCursor;
        ch:=ReadKey;
      end
      else begin ch:=GetStr1stKey; GetStr1stKey:=0 end;
      if ch in [8,32..175,224..239] then
      begin
        if first then begin Clear(x,y,x+l*8-1,y+7); first:=No end;
        if (ch=8) or (ch=127) then
        begin
          if ls>0 then
          begin
            SetColor(Black);
            OutTextXY(x+ls*8-8,y,'Û');
            dec(ls);
          end
        end
        else if ls<l then
        begin
          SetColor(White);
          OutTextXY(x+ls*8,y,char(IIF(GetStrPwdChar=#0,ch,byte(GetStrPwdChar))));
          s:=s+char(ch);
        end;


      end;
    until (ch=13) or (ch=27) or ((l=1) and (ls=1));
    if ch=27 then begin Clear(x,y,x+l*8-1,y+7); ls:=0 end;
    GetStrMore:=s;
    GetStrKey:=ch;
  end;

procedure ArrowBlink (x,y:int);
  begin
    if Timer<>ti0 then
    begin
      dec(tic);
      if tic=0 then
      begin
        tic:=baDelay;
        SetColor(bac);
        OutTextXY(x,y,#27);
        bac:=bac xor baColor;
        SetColor(bac);
        OutTextXY(x+8,y,#26);
      end;
      ti0:=Timer;
    end;
  end;
  
procedure WriteTurn (turn:word);
  var   s       : string[3];
  begin
    Clear(MX0+40,40,MX0+63,47);
    SetColor(LightGray);
    Str(turn,s);
    OutTextXY(MX0,40,'turn '+s);
    Clear(MX0,50,639,57);               {4.1.48}
    if SimActive then
    begin
      SetColor(LightRed);
      OutTextXY(MX0,50,'SIMULATION T+'+NStr0(SimK));
    end;
  end;

procedure WriteShows;
  begin
    SetTextJustify(LeftText,TopText);       {4.1.42: else B and K leave pieces}
    Clear(568,0,639,15);
    if Addon.NU then Clear(566,9,567,13);     {4.1.42: the line ends before the B}
    SetColor(IIF(showE,White,DarkGray));
    OutTextXY(568,0,'E');
    SetColor(IIF(showS,White,DarkGray));
    OutTextXY(576,0,'S');
    SetColor(IIF(showT,White,DarkGray));
    OutTextXY(584,0,'T');
    SetColor(IIF(showM,White,DarkGray));
    OutTextXY(592,0,'M');
    SetColor(IIF(showI,White,DarkGray));
    OutTextXY(600,0,'I');
    SetColor(IIF(showU,White,DarkGray));
    OutTextXY(608,0,'U');
    SetColor(IIF(showA,White,DarkGray));
    OutTextXY(616,0,'A');
    SetColor(IIF(showP,White,DarkGray));
    OutTextXY(624,0,'P');
    SetColor(IIF(showG,White,DarkGray));
    OutTextXY(632,0,'G');
    Clear(632,16,639,23);
    SetColor(IIF(showR3,White,DarkGray));      {4.1.82: planet manager}
    OutTextXY(632,16,'R');
    {ExtFeat: added showL}
    SetColor(IIF(showL,White,DarkGray));
    OutTextXY(632,8,'L');
    SetColor(IIF(showX,White,DarkGray));
    OutTextXY(624,8,'X');
    SetColor(IIF(showC,White,DarkGray));
    OutTextXY(616,8,'C');
    SetColor(IIF(showW>0,White,DarkGray));
    OutTextXY(608,8,'W');
    SetColor(IIF(showF,White,DarkGray));
    OutTextXY(600,8,'F');
    SetColor(IIF(showY>0,White,DarkGray));
    OutTextXY(592,8,'Y');
    SetColor(IIF(showN,White,DarkGray));
    OutTextXY(584,8,'N');
    if Addon.NU then begin              {4.1.1: stellar cartography}
      SetColor(IIF(NuShowK,White,DarkGray));
      OutTextXY(576,8,'K');
      SetColor(IIF(NuShowB,White,DarkGray));      {4.1.40}
      OutTextXY(568,8,'B');
    end;
    if Addon.teleport then begin 
      SetColor(IIF(showV,White,DarkGray));
      OutTextXY(640-((NShows-8)*8),8,'V');
    end;
 end;

procedure WriteFreeMem;
  begin
    Clear(MX0-13,0,MX0-13+10*8-1,7);
    SetColor(LightGray);
    if (MemAvail div (1024*1024)> 9) then
      OutTextXY(MX0-13,0,NStr0(MemAvail div (1024*1024))+'M free')
    else
      OutTextXY(MX0-13,0,NStr0(MemAvail div 1024)+'K free');
  end;

procedure InitRatios;
  begin
    ratio1:=Ratios[ratioN,1];
    ratio2:=Ratios[ratioN,2];
    MapSSize:=long(MapSize)*ratio2 div ratio1;
  end;

procedure WrapXY (var x,y:int);
  begin
    if (Phost)and( (PHOSTver[1]=char(51))and(PHOSTver[3]=char(51))and(PHOSTver[4]>=char(99)) 
    or (PHOSTver[1]>char(51)) or ((PHOSTver[1]=char(51))and(PHOSTver[3]>char(51)))
    ) then begin
     if x<MapX0 then inc(x,MapSize);
     if x>=MapX0+MapSize then dec(x,MapSize);
     if y>=MapY0 then dec(y,MapSize);
     if y<MapY0-MapSize then inc(y,MapSize);
    end
    else
    begin
     if x<MapX0 then inc(x,MapSize);
     if x>MapX0+MapSize then dec(x,MapSize);
     if y>MapY0 then dec(y,MapSize);
     if y<MapY0-MapSize then inc(y,MapSize);
    end

  end;
procedure WrapWayPoint (x,y:int; var mx,my:int);
  var   x1,y1,x2,y2     : int;
  begin
    Abs2Scr(x,y,x1,y1);
    Abs2Scr(mx,my,x2,y2);
    if Sign(x-mx)<>Sign(x1-x2) then inc(mx,MapSize*Sign(x2-x1));
    if Sign(y-my)<>Sign(y2-y1) then inc(my,MapSize*Sign(y1-y2));
  end;

procedure Scr2Abs (sx,sy:int; var ax,ay:int);
  var   x,y     : long;
  begin
    x:=sx; y:=sy;
    ax:=(x+x0)*ratio1 div ratio2+MapX0;
    ay:=MapY0-(y+y0)*ratio1 div ratio2;
    if MapWrap then WrapXY(ax,ay);
  end;

function Abs2Scr (ax,ay:int; var sx,sy:int) : boolean;  { on the screen? Y/N }
  var   x,y     : long;
        t       : int;
  begin
    x:=ax; y:=ay;
    sx:=(x-MapX0)*ratio2 div ratio1-x0;
    sy:=(MapY0-y)*ratio2 div ratio1-y0;
    if MapWrap then
    begin
      if (sx<0) or (sx>479) then
      begin
        t:=sx-MapSSize*Sign(sx);
        if Abs(t-240)<Abs(sx-240) then sx:=t;
      end;
      if (sy<0) or (sy>479) then
      begin
        t:=sy-MapSSize*Sign(sy);
        if Abs(t-240)<Abs(sy-240) then sy:=t;
      end;
    end;
    Abs2Scr:=(sx>=0) and (sx<=479) and (sy>=0) and (sy<=479);
  end;

{ 4.1.78: the hulls by name; the choice goes by the number of the hull, no longer
  by its name (two hulls can have the same first 18 characters).  build: only the
  hulls that a race of this planets.nu game can build ([RACEHULLS], c2nu 0.4.42) }
function HullChoice (x,y,cur:int; restore,build:boolean) : int;
  var   i,k,n,r,p : int;
        ok      : boolean;
        lst     : array [1..NUM_HULLS] of byte;
        can     : array [1..NUM_HULLS] of boolean;
  begin
    HullChoice:=cur;
    FillChar(can,SizeOf(can),0); n:=0;
    if build and Addon.NU then
      for p:=1 to NUM_RACES do
      begin
        r:=Race[p];
        if (r>=1) and (r<=12) and ((r<12) or (NuPlName[12]<>'')) then      { Horwasp only when they play }
          for i:=1 to NuRaceHullN[r] do
          begin
            k:=NuRaceHull[r,i];
            if (k>=1) and (k<=NUM_HULLS) and not can[k] then begin can[k]:=Yes; inc(n) end;
          end;
      end;
    ok:=(n=0);                            { no list: all hulls }
    n:=0;
    for i:=1 to NUM_HULLS do
      if (ok or can[i]) and (ITrim(Hulls[i].name)<>'') then
      begin
        k:=n;
        while (k>=1) and (Hulls[lst[k]].name>Hulls[i].name) do begin lst[k+1]:=lst[k]; dec(k) end;
        lst[k+1]:=i; inc(n);
      end;
    if n=0 then begin MenuKey:=27; Exit end;
    p:=1;
    NewMenu;
    if restore then UnLockReservedMemory(MenuSize(x,y,x+18*8,10,Yes));
    for i:=1 to n do
    begin
      AddMenuItem(Hulls[lst[i]].name,White,No);
      if lst[i]=cur then p:=i;
    end;
    ChooseMenu(x,y,x,x+18*8,10,White,Yellow,p,No,restore,-1);
    if (MenuKey=13) and (MenuValue>=1) and (MenuValue<=n) then HullChoice:=lst[MenuValue];
    NewMenu;
    if restore then LockReservedMemory;
  end;

function EnterHull (x,y,ha0:int; restore: boolean) : int;
  begin
    EnterHull:=HullChoice(x,y,ha0,restore,No);
  end;

function EnterHullSim (x,y,cur:int; restore: boolean) : int;
  begin
    EnterHullSim:=HullChoice(x,y,cur,restore,Yes);
  end;

function EnterEngine (x,y,ha0:int; restore: boolean) : int;
  const xsize=18; lines=9; cI=White; cH=Yellow; cB=White;
  var   i : int;  isres:boolean;
  begin
    NewMenu;  isres:=(ResMem<>nil);
    if restore and isres then UnLockReservedMemory(MenuSize(x,y,x+xsize*8,lines,Yes));
    for i:=1 to 9 do AddMenuItem(Engines[i].name,cI,No);
    ChooseMenu(x,y,x,x+xsize*8,lines,cB,cH,ha0,No,restore,-1);
    if (MenuKey=13) and (MenuValue>0) and (MenuValue<=9) then begin
      for i:=1 to 9 do if Engines[i].name=MenuString then 
        begin  EnterEngine:=i; Break;  end;
    end else EnterEngine:=ha0;
    NewMenu;
    if restore and isres then LockReservedMemory;
  end;

function EnterBeam (x,y,ha0:int; restore: boolean) : int;
  const xsize=15; lines=10; cI=White; cH=Yellow; cB=White;
  var   i : int;  isres:boolean;
  begin
    NewMenu;  isres:=(ResMem<>nil);
    if restore and isres then UnLockReservedMemory(MenuSize(x,y,x+xsize*8,lines,Yes));
    for i:=1 to 10 do AddMenuItem(Beams[i].name,cI,No);
    ChooseMenu(x,y,x,x+xsize*8,lines,cB,cH,ha0,No,restore,-1);
    if (MenuKey=13) and (MenuValue>0) and (MenuValue<=10) then begin
      for i:=1 to 10 do if Beams[i].name=MenuString then 
        begin  EnterBeam:=i; Break;  end;
    end else EnterBeam:=ha0;
    NewMenu;
    if restore and isres then LockReservedMemory;
  end;

function EnterTorp (x,y,ha0:int; restore: boolean) : int;
  const xsize=10; cI=White; cH=Yellow; cB=White;
  var   i,lines : int;  isres:boolean;
  begin
    lines:=IIF(ADDON.NU,11,10);             {4.0.29: planets.nu has 11 torpedo types}
    NewMenu;  isres:=(ResMem<>nil);
    if restore and isres then UnLockReservedMemory(MenuSize(x,y,x+xsize*8,lines,Yes));
    for i:=1 to lines do AddMenuItem(Torps[i].name,cI,No);
    ChooseMenu(x,y,x,x+xsize*8,lines,cB,cH,ha0,No,restore,-1);
    if (MenuKey=13) and (MenuValue>0) and (MenuValue<=lines) then begin
      for i:=1 to lines do if Torps[i].name=MenuString then 
        begin  EnterTorp:=i; Break;  end;
    end else EnterTorp:=ha0;
    NewMenu;
    if restore and isres then LockReservedMemory;
  end;


procedure DrawHelpPrompt;
  begin
    SetColor(LightGray);
    OutTextXY(MX0,472,'Press F1 for help');
  end;

procedure DrawRightScreen;
  begin
    Clear(480,0,639,479);
    SetLineStyle(SolidLn,0,ThickWidth);
    SetColor(DarkGray);
    Line(481,0,481,479);
    if Addon.teleport then Line(482,11,638-(NShows-8)*8,11)
    else Line(482,11,638-(NShows-9)*8,11);
    Line(482,59,639,59);
    Line(MX0-13+10*8+1,0,MX0-13+10*8+1,10);
    if Addon.NU then Clear(566,9,567,13);     {4.1.42: the line ends before the B}
    SetTextStyle(DefaultFont,HorizDir,1);
    SetTextJustify(LeftText,TopText);
    SetColor(Yellow);
    OutTextXY(MX0,24,pname);
    Line(MX0,33,MX0+RLen(pname)*8-2,33);
    DrawHelpPrompt;
    WriteTurn(turn);
    WriteShows;
  end;

procedure ClearInfo;
  begin
    if distlock<>0 then Clear(MX0-8,72,639,dll-2)
    else begin
      Clear(MX0-8,72,639,479);
      DrawHelpPrompt;
    end;
  end;

procedure PressAnyKey;
  begin
    while KeyPressed do ReadKey;
    Write(#13#10'Press any key to continue...');
    ReadKey;
    Writeln;
  end;

function YesNo : boolean;
  var   ch      : word;
  begin
    repeat ch:=ReadKey until (ch=ord('y')) or (ch=ord('n')) or (ch=ord('Y')) or (ch=ord('N'));
    YesNo:=( (ch=ord('y')) or (ch=ord('Y')) );
  end;

procedure ScrToBuf;               {4.1.63}
  begin
    FillChar(ScrBuf,SizeOf(ScrBuf),0);
    ScrBuf.ratioN:=ratioN; ScrBuf.x0:=x0; ScrBuf.y0:=y0;
    ScrBuf.showS:=ord(showS); ScrBuf.showE:=ord(showE); ScrBuf.showM:=ord(showM); ScrBuf.showI:=ord(showI);
    ScrBuf.showU:=ord(showU); ScrBuf.showA:=ord(showA); ScrBuf.showT:=ord(showT); ScrBuf.showP:=ord(showP);
    ScrBuf.showG:=ord(showG); ScrBuf.showL:=ord(showL); ScrBuf.showX:=ord(showX); ScrBuf.showC:=ord(showC);
    ScrBuf.showF:=ord(showF); ScrBuf.showY:=showY; ScrBuf.showW:=showW; ScrBuf.showN:=ord(showN);
    ScrBuf.showV:=ord(showV); ScrBuf.res3:=showR3; ScrBuf.res4:=showR4; ScrBuf.res5:=showR5;
  end;

procedure ScrFromBuf;             {4.1.63}
  begin
    ratioN:=ScrBuf.ratioN; x0:=ScrBuf.x0; y0:=ScrBuf.y0;
    showS:=ScrBuf.showS<>0; showE:=ScrBuf.showE<>0; showM:=ScrBuf.showM<>0; showI:=ScrBuf.showI<>0;
    showU:=ScrBuf.showU<>0; showA:=ScrBuf.showA<>0; showT:=ScrBuf.showT<>0; showP:=ScrBuf.showP<>0;
    showG:=ScrBuf.showG<>0; showL:=ScrBuf.showL<>0; showX:=ScrBuf.showX<>0; showC:=ScrBuf.showC<>0;
    showF:=ScrBuf.showF<>0; showY:=ScrBuf.showY; showW:=ScrBuf.showW; showN:=ScrBuf.showN<>0;
    showV:=ScrBuf.showV<>0; showR3:=ScrBuf.res3; showR4:=ScrBuf.res4; showR5:=ScrBuf.res5;
  end;

procedure Help;
  var   mx,my   : int;
        hs      : int;
        md0     : boolean;
  begin
    md0:=MouseDisabled;
    if not md0 then
    begin
      MouseOff;
      MouseDisabled:=True;
      mx:=MouseX; my:=MouseY;
    end;
    hs:=helpscr;
    if hs=0 then hs:=ltype;
    if (hs=LockP) and (lbase<>nil) then inc(hs);
    if (hs=LockM) or (hs=LockI) then hs:=0;
    ShowHelp(helpfile,hs);
    ch:=2;
    if not md0 then
    begin
      MoveMouseTo(mx,my);
      MouseDisabled:=False;
      MouseOn;
    end;
  end;

procedure WriteFCode (x,y:int; c:byte; fc:fcstr);
  var   i       : byte;
  begin
    SetColor(c);
    OutTextXY(x,y,fc);
    for i:=1 to 3 do
      if fc[i]='0' then PutPixel(x+i*8-5,y+3,c);
  end;

const NuHoverLast : string[20] = '';

{ 4.1.8 }
function NuHoverText (x,y:int) : string;
  var   i,k,rad,vis : long;
        t           : string[20];
  begin
    NuHoverText:='';
    for i:=1 to NuStN do
      if NuSt[i].kind=stStar then
        if Sqrt(Sqr(1.0*x-NuSt[i].x)+Sqr(1.0*y-NuSt[i].y))<=NuSt[i].r1 then
          begin NuHoverText:='Star core'; Exit end;
    k:=NuBlackHoleBand(x,y);
    if k=0 then begin NuHoverText:='Black hole core'; Exit end;
    if k>0 then begin NuHoverText:='BH band '+NStr0(k)+' warp<='+NStr0(k); Exit end;
    t:='';
    rad:=NuRadiationAt(x,y);
    if rad>0 then t:='Rad '+NStr0(rad);
    if NuDebrisN>0 then
      with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (i<=NuMaxPlan) and (NuDebris[i]>1) then
          if Sqrt(Sqr(1.0*x-xyplan[i,1])+Sqr(1.0*y-xyplan[i,2]))<=NuDebris[i] then
          begin
            Break;                      {4.1.13: no hover text for the debris disk, the circle shows it}
          end;
    k:=NuNebulaIntensity(x,y);
    if k>0 then
    begin
      vis:=NuNebulaVisibility(k);
      if t='' then t:='Nebula vis '+NStr0(vis)+' LY'
      else if Length(t)<=9 then t:=t+' Neb '+NStr0(vis)+'LY';
    end;
    NuHoverText:=t;
  end;

procedure WriteCoord;
  var   sx,sy   : string[4];
        hx,hy   : int;
        ht      : string[20];
  begin
    if Addon.NU and (TTurn<>nil) then    {4.1.8}
    begin
      ht:='';
      if NuShowK and ((NuStN>0) or (NuDebrisN>0)) and (MouseX>=0) and (MouseX<=479) then
      begin
        Scr2Abs(MouseX,MouseY,hx,hy);
        ht:=NuHoverText(hx,hy);
      end;
      if ht<>NuHoverLast then
      begin
        Clear(MX0,49,639,57); {4.1.13: clear of the separator line below}
        SetColor(Yellow);
        OutTextXY(MX0,50,ht);
        NuHoverLast:=ht;
      end;
    end;
    if lock or glx or gly=0 then Scr2Abs(MouseX,MouseY,mmx,mmy)
    else if lock<>0 then begin mmx:=lx; mmy:=ly end
    else begin mmx:=glx; mmy:=gly end;
    Str(mmx:4,sx); Str(mmy:4,sy);
    SetColor(LightGray);
    Clear(MX0-13,0,MX0-13+10*8-1,7);
    OutTextXY(MX0-8,0,sx+','+sy);
  end;

procedure WriteHChange (nat:boolean);
  var   hc,hs,y : int;
        s       : string[7];
        ls      : byte absolute s;
  begin  
    y:=IIF(nat,IIF(ShowMaxPop,168,176),208);
    Str(IIF(nat,lplan^.Nstat,lplan^.Cstat),s);
    Clear(MX0+(ls+9)*8,y,639,y+7);
    if nat then hc:=NHappyChange(lock and LockLo,TRUE)
           else hc:=CHappyChange(lock and LockLo,TRUE);
    hs:=IIF(nat,lplan^.Nstat,lplan^.Cstat);
    if not ShowFinalHappy then begin                  {old way}
      SetColor(IIF(hc<0,Red,IIF((lplan^.when=turn) and (lplan^.when=lplan^.when0),LightGreen,Green)));
      hc:=Max(Min(hs+hc,100),-300)-hs;
      if (hc<>0) or ( (lplan^.owner=0) and nat) then
      begin
        Str(hc,s);
        if (hc>=0) then s:='+'+s;
        if (lplan^.owner=0) then s:='('+s+')' else s:='['+s+']';
        OutTextXY(640-ls*8,y,s);
      end;
    end else begin                         {ShowFinalHappy = On}
      hc:=Max(Min(hs+hc,100),-300);
      if (lplan^.when=turn) and (lplan^.when=lplan^.when0) then
            SetColor(IIF(hc>=70,LightGreen,IIF(hc<40,LightRed,Yellow)))
      else  SetColor(IIF(hc>=70,Green,IIF(hc<40,Red,Yellow)));
      if (nat and (lplan^.natives>0)
              and (lplan^.Ntax <>-1)
              and (lplan^.Ngovt <>-1))
         or
         ((not nat) and (lplan^.Ctax <>-1)
                    and (lplan^.mines<>-1)
                    and (lplan^.factories<>-1)
                    and (lplan^.owner<>0)) then
      begin
        Str(hc,s);
        if (lplan^.owner=0) then s:='('+s+')' else s:='{'+s+'}';
        OutTextXY(640-ls*8,y,s);
      end;
    end;
  end;

{ 4.1.81: small font, what a starbase (mining station) here costs: green = lies on the planet,
  yellow = with the cargo of the own ships in orbit, red = missing.  d.. = being beamed down;
  supplies count as megacredits }
procedure WriteBaseNeed (y:int; dT,dD,dM,dF:longint);
  var c,c0 : TFullPrice;
      j,id : int;
      sT,sD,sM,sF : longint;
      x    : int;
      may  : boolean;
      h    : sptr;
  function Col (need,have,ships:longint) : byte;
    begin
      if have>=need then Col:=LightGreen
      else if have+ships>=need then Col:=Yellow
      else Col:=LightRed;
    end;
  procedure Put (cl:byte; const t:string);
    begin
      SetColor(cl);
      OutTextXY(x,y,t);
      x:=x+TextWidth(t)+4;
    end;
  begin
    if lplan=nil then Exit;
    if (lplan^.owner<>0) and (lplan^.owner<>player) then Exit;
    id:=PlanetIdOf(lplan);
    if (id=0) or (TTurn^.data^.base[id]<>nil) or (lplan^.build=1) then Exit;
    GetBaseCost(player,c);
    c0:=c;
    PlanetoidBaseCost(lplan,c);
    if (c.Tri=c0.Tri) and (c.Dur=c0.Dur) and (c.Mol=c0.Mol) and (c.MC=c0.MC) and (c.Supplies=c0.Supplies) then Exit;   {4.1.84: only special costs}
    sT:=0; sD:=0; sM:=0; sF:=0;
    for j:=1 to NUM_SHIPS do
    begin
      h:=TTurn^.data^.ship[j];
      if h<>nil then
        if (h^.owner=player) and (h^.when=turn) and
           (h^.x=TTurn^.data^.xyplan[id,1]) and (h^.y=TTurn^.data^.xyplan[id,2]) then
        begin
          inc(sT,MaxL(h^.T,0)); inc(sD,MaxL(h^.D,0)); inc(sM,MaxL(h^.M,0));
          inc(sF,MaxL(h^.credits,0)+MaxL(h^.sup,0));
        end;
    end;
    sT:=MaxL(sT-dT,0); sD:=MaxL(sD-dD,0); sM:=MaxL(sM-dM,0); sF:=MaxL(sF-dF,0);
    with lplan^ do
    begin
      dT:=dT+MaxL(T,0); dD:=dD+MaxL(D,0); dM:=dM+MaxL(M,0);
      dF:=dF+MaxL(funds,0)+MaxL(supplies,0);
    end;
    may:=(dT+sT>=c.Tri) and (dD+sD>=c.Dur) and (dM+sM>=c.Mol) and (dF+sF>=c.MC+c.Supplies);
    SetTextStyle(SmallFont,HorizDir,4);
    x:=MX0;
    if may then Put(cPInfo,'May build:') else Put(cPInfo,'Base:');
    Put(Col(c.Tri,dT,sT),'T'+NStr0(c.Tri));
    Put(Col(c.Dur,dD,sD),'D'+NStr0(c.Dur));
    Put(Col(c.Mol,dM,sM),'M'+NStr0(c.Mol));
    Put(Col(longint(c.MC)+c.Supplies,dF,sF),NStr0(longint(c.MC)+c.Supplies)+'$');
    SetTextStyle(DefaultFont,HorizDir,1);
  end;

{ 4.1.81: planetoid in a debris disk with more clans than the limit: the supplies eaten in the
  next turn and how many clans stay for good, with the best number of factories that the
  megacredits and supplies pay for (3 MC and 1 supply each).  A colony that lands in this turn
  can build them one turn later }
procedure WriteDiskFood (y:int; cdiff,sdiff,fdiff:longint);
  var id,k,bk : int;
      lim,cl,su,mc,fa,best,r,die,eat : longint;
      landed : boolean;
      t : string;
  function Stay (k:int) : longint;
    var c,s,f,d,e : longint;
        n : int;
    begin
      c:=cl; s:=su; f:=fa;
      for n:=1 to 150 do
      begin
        if c<=lim then Break;
        if n=IIF(landed,1,2) then
        begin
          if (k>s) or (f+k>c) then begin Stay:=-1; Exit end;
          dec(s,k); inc(f,k);
        end;
        if f>c then f:=c;                          { not more factories than clans }
        s:=s+f;
        NuOverpop(c,lim,s,d,e);
        dec(s,e); dec(c,d);
      end;
      Stay:=c;
    end;
  begin
    if (lplan=nil) or not ADDON.NU then Exit;
    if (lplan^.owner<>0) and (lplan^.owner<>player) then Exit;
    id:=PlanetIdOf(lplan);
    if not NuPlanetoid(id) then Exit;
    landed:=(lplan^.owner=player);
    lim:=NuPlanetoidMaxFor(id,Race[player]);
    cl:=MaxL(lplan^.colonists,0)+cdiff;
    su:=MaxL(lplan^.supplies,0)+sdiff;
    mc:=MaxL(lplan^.funds,0)+fdiff;
    fa:=MaxL(lplan^.factories,0);
    if (cl<=lim) or (cl<=0) then Exit;
    best:=-1; bk:=0;
    for k:=0 to MinL(100,MinL(mc div 3,su)) do
    begin
      r:=Stay(k);
      if r>best then begin best:=r; bk:=k end;
    end;
    NuOverpop(cl,lim,su+MinL(fa,cl),die,eat);
    SetTextStyle(SmallFont,HorizDir,4);
    t:='eats '+NStr0(eat)+' sup, ';
    if best<=0 then begin SetColor(LightRed); t:=t+'dies out' end
    else begin
      SetColor(Green);
      t:=t+NStr0(best)+' cl. stay';
      if fa+bk>0 then t:=t+' ('+NStr0(fa+bk)+' fact.)';
    end;
    OutTextXY(MX0,y,t);
    SetTextStyle(DefaultFont,HorizDir,1);
  end;

procedure WriteMaxPop(cpos:integer;cdiff,sdiff,fdiff:longint);
  { TODO: Move Calculation completely to CalcMaxPop }
  const nline=(17+5)*8; 
        defcline=(23+4)*8;
  var colo,ming,maxcol,maxnat,growcol,grownat,GAmin,GAmax,GA,GARem,GAOwn:long;
      dp,r,cline:integer;
      sup0:longint;   {4.1.81}
      enemy:boolean;
      s:string;
  begin
    if not ShowMaxPop then Exit;
    if (lplan=NIL) then Exit;
    if (lplan^.climate<0) then Exit;    
    if (cpos>0) then cline:=cpos else cline:=defcline;
    if (lplan^.owner=0) or (lplan^.owner=player) then enemy:=false else enemy:=true;

    sup0:=lplan^.supplies;
    if not enemy and (sdiff<>0) then lplan^.supplies:=MaxL(sup0,0)+sdiff;    {4.1.81}
    if not enemy then lplan^.colonists:=lplan^.colonists+cdiff;
    CalcMaxPop(lplan,colo,ming,maxcol,growcol,maxnat,grownat,GAmin,GAmax,GA,GARem);
    if not enemy then lplan^.colonists:=lplan^.colonists-cdiff;
    lplan^.supplies:=sup0;
{    with lplan^ do begin}
      if (colo=0) or (lplan^.owner<1) or (lplan^.owner>NUM_RACES) then r:=race[player] else r:=race[lplan^.owner];   {4.1.71: VPA-Linux ec0461f}

      Clear(MX0+8,cline,639,cline+7);
 
      SetColor(Green);
      if enemy then begin
       if (lplan^.colonists>0) then begin
        {Enemy planet, show only Ground Attack Amin and Amax}
        if (lplan^.colonists>50) then dp:=50+trunc(sqrt(lplan^.colonists-50))
        else if (lplan^.colonists>0) then dp:=lplan^.colonists
        else dp:=0;
        if (cdiff<=GAMin) then SetColor(lightred)
        else if (cdiff<=GAMax) then SetColor(yellow);
        if GAmin>=10000 then s:='>9999'                 {4.1.81: shorter, was cut off at the right edge}
        else begin
          s:=''; if (GAmax>GAmin) then s:=NStr0(GAmin)+'-';
          if (GAmax<10000) then s:=s+NStr0(GAmax) else s:=s+'>9999';
        end;
        OutTextXY(MX0+8,cline,'GC:'+s);
        if (lplan^.defense>=0) and (GAmax>GAmin) then   { with the defense posts there are now }
        begin
          SetTextStyle(SmallFont,HorizDir,4);
          OutTextXY(MX0+10+(3+Length(s))*8,cline-1,'='+NStr0(long(Ceil(colo*long(GroundDefenseFactor[lplan^.owner])*
                    ((1+lplan^.defense/20.0)/long(GroundKillFactor[player]))))));
          SetTextStyle(DefaultFont,HorizDir,1);
        end;
                               
        if (cpos<72) {and (ShowF)} then begin 
          SetColor(lightgreen);
          Str(iDefense:3,s);
          OutTextXY(MX0,cline+4*8,'Sim-Def. : '+s+'/'+Nstr0(dp));
          OutTextXY(MX0+14*8,cline-4*8,'Sim-');
          OutTextXY(MX0+14*8,cline-3*8,'Col.');
          OutTextXY(MX0+14*8,cline-2*8,Nstr0(iColo));

          if (GARem<0) then begin
            SetColor(lightred);
            OutTextXY(MX0+8,cline+17*8,copy(RaceName[lplan^.owner],1,3)+': '+Nstr0(minL(GARem*(-1),lplan^.colonists)));
            SetColor(green);
          end else if (GARem>0) then OutTextXY(MX0+8,cline+17*8,copy(RaceName[player],1,3)+': '+Nstr0(GARem))
          else begin
            SetColor(Yellow);
            OutTextXY(MX0+8,cline+17*8,'unowned');
            SetColor(Green);
          end;  
          OutTextXY(MX0+8+10*8,cline+17*8,'/ '+Nstr0(GA+1));
          SetColor(White);
          OutTextXY(MX0+14*8,cline-3*8,'C');
          OutTextXY(MX0+4*8,cline+4*8,'D');
        end;
       end;
      end else 
			begin
			if cpos<=0 then begin   {4.1.28: only on the planet screen - there C chooses the race for the Ground Attack estimate; 4.1.46: the growth below on every screen again}
				if iRace=0 then begin
					SetColor(DarkGray);
					OutTextXY(MX0+14*8,cline-4*8,'GA-');
				end;
				SetColor(White);
				OutTextXY(MX0+17*8,cline-4*8,'C');
				if (iRace>0) then begin				{=0 shows nothing but Key}
					SetColor(lightred);
					OutTextXY(MX0+14*8,cline-4*8,'GA-');
					OutTextXY(MX0+14*8,cline-3*8,copy(RaceName[iRace],1,3)+':');
					Clear(MX0+14*8,cline-2*8,MX0+18*8,cline-8);
					if GAMin<10000 then OutTextXY(MX0+14*8,cline-2*8,Nstr0(GAMin))
												else OutTextXY(MX0+14*8,cline-2*8,'>10');
				end;
			end;
				SetColor(Lightgreen);
				if (colo=-3) {and (lplan^.owner=6)} then begin              {All Borgs are Disassembled Quapla}
					SetColor(Lightred); colo:=0;
					OutTextXY(MX0+16,cline,'No colos left!');
				end else if (colo<ming) and (ming<>-1) then begin
					{no or too few colonist to growcol, show min and maxcol - but not all disassembled}
					OutTextXY(MX0+16,cline,'>='+NStr(ming));
					OutTextXY(MX0+16+64,cline,'<='+NStr0(maxcol));
					MakeNumDots(MX0+16+64+16,cline,Green,maxcol*100);
				end else if (colo<maxcol) then begin
					{colonist can grow, show growth and maximum in correct color}
					OutTextXY(MX0+16+64,cline,'<='+NStr0(maxcol));
					MakeNumDots(MX0+16+64+16,cline,Green,maxcol*100);
					if (growcol=0) then { OutTextXY(MX0+16,cline,'no grow')}
					begin 
					end
					else begin
						if growcol<0 then SetColor(Red);
						if (colo>0) then OutTextXY(MX0+16,cline,NSStr(growcol))
						else OutTextXY(MX0+16,cline,'('+NSStr(growcol)+')');
					end;
				end else if (colo=maxcol) and (growcol=0) then begin
					{show only "=max"}
					OutTextXY(MX0+8+56,cline,'=max');
				end else {colo>maxcol} begin
					{population exceeds maxcol, overpop die or amorphous, show death and maxcol}
					SetColor(Red);
					OutTextXY(MX0+16+64,cline,'<='+NStr0(maxcol));
					MakeNumDots(MX0+16+64+16,cline,Green,maxcol*100);
					if growcol>0 then SetColor(Green);
					OutTextXY(MX0+16,cline,NSStr(growcol))
				end;
			end;

      if (cpos>0) then begin
		if (lplan^.Nrace>0) and (lplan^.natives>0) and ADDON.NU then begin   {4.1.28: cleared, was written over the line of the cargo screen}
			Clear(MX0,cline+16,639,cline+23);     {4.1.46: where "Unload to" was}
			SetColor(Green);
			OutTextXY(MX0,cline+16,'has '+NStr(lplan^.natives div 1000)+'K of '+NatRace[lplan^.Nrace]);
		end;
      { Show only Colonist-Info for unloading ships only for NU / az PHOST there is GIVE }
        Exit;
      end;

      {max and growth for natives}
      Clear(MX0,nline,639,nline+7);
      if not enemy and (maxnat<=0) then WriteDiskFood(nline-1,0,0,0);    {4.1.81}
      if (maxnat>0) then begin
        SetColor(Green);
        OutTextXY(MX0+16+64,nline,'<='+NStr0(maxnat));
        MakeNumDots(MX0+16+64+16,nline,Green,maxnat*100);
        if (grownat=0) then OutTextXY(MX0+16,nline,'no grow')
        else begin
          if grownat<0 then SetColor(Red);
          if (colo>0) then OutTextXY(MX0+16,nline,NSStr(grownat))
          else OutTextXY(MX0+16,nline,'('+NSStr(grownat)+')');
        end;
      end;
{    end;}
  end;

procedure WritePlanCombatStrength(n:integer);
  const line=248;
  var p:pptr; b:bptr;
      dp:integer;
      i:integer;
  begin
    if not ShowCombatStrength then Exit;
    Clear(MX0+8,line,639,line+7);
    SetColor(Green);
    with TTurn^.data^ do
    begin
      p:=planet[n];
      b:=base[n];
    end;
    if p=nil then Exit;
    with p^ do begin
      dp:=Max(defense,0); if (b<>nil) and (b^.defense>0) then Inc(dp,b^.defense);
      if (dp>0) then begin
        i:=100+Trunc(dp);                {Battlemass:Trc(100+DP+BDP *PH)}
        OutTextXY(MX0+1*8,line,NStr(i)+'kt');
        i:=round(SQRT(dp/3));            {BeamCount:Rnd(Sqrt([DP+BDP]/3 *PH))}
        if PHost and AllowAlternativeCombat then i:=min(i,20)
        else i:=min(i,10);
        OutTextXY(MX0+IIF(i>9,7,8)*8,line,NStr(i));
        i:=1;                            {Beamtype:Rnd(Sqrt(DP/2 *PH))|BTech}
        if (b<>nil) and (b^.Wl>0) then i:=b^.Wl;
        i:=Max(i,Min(10,round(SQRT(Max(defense,0)/2))));
        OutTextXY(MX0+9*8,line,'x'+NStr(i));
      end;
      if defense>0 then begin
        i:=round(SQRT(defense));     {FghtCount: Rnd(Sqrt((DP-?0.75)*ph))}
        if (b<>nil) and (b^.fighters>0) then i:=i+b^.fighters;
        OutTextXY(MX0+IIF(i>9,13,14)*8,line,NStr(i));
        i:=defense;                      {FghtBays: Rnd/Trc(Sqrt(DP))+?5}
        if PHost then i:=round(SQRT(i)) else i:=Trunc(SQRT(i));
        if (b<>nil) then i:=i+5;
        OutTextXY(MX0+15*8,line,':'+NStr(i));
      end;
{!    PHost: Base torps??? (found in doc, but dont know... can bases fire torp?}
    end;
  end;

procedure SayFuel;
  var   i,e     : int;
        s       : string[4];
        s1      : string[12];   {4.1.75: was 4; "45+24"}
  begin
    SetColor(cSInfo);
    with lship^ do
    if hull<>-1 then
    begin
      if fuel<>-1 then
      begin
        Clear(MX0,144,639,152+7);
        Str(fuel,s);
        Clear(MX0,144,639,144+7);
        OutTextXY(MX0,144,'Fuel: '+s+'/'+NStr0(Hulls[hull].fuel)+' kt');
        if (warp<>-1) and (mission<>-1) then
        begin
          CalcMovement(lship,StdTowPtr(lship^),i,e);
          s1:=NStrMax(i,4,'+'); Trim(s1);
          if (i>0) and (CloakBurnSum>0) and (CloakBurnSum<=i) then   {4.1.75: the cloak fuel separately}
            s1:=NStr0(i-CloakBurnSum)+'+'+NStr0(CloakBurnSum)+'='+NStr0(i);   {4.1.77: with the sum}
          if (i>0) and (Pos('=',s1)>0) then OutTextXY(MX0,152,'Burn: '+s1+'kt') else   {4.1.77: 45+24=69kt}
          if i>0 then OutTextXY(MX0,152,'Burn: '+s1+' kt') else
          if i<0 then
          begin
            s1[1]:='+';
            OutTextXY(MX0,152,'Make: '+s1+' kt');
          end;
          if fuel<=i+IIF((warp>0) and (wx or wy<>0),1,0) then
          begin
            SetColor(IIF(fuel>=i,Yellow,LightRed));
            OutTextXY(MX0+6*8,144,s);
            if i>0 then OutTextXY(MX0+6*8,152,s1);
          end;
        end;
      end;
      if (M=-1) and (mass<>-1) then
      begin
        if (MassWas[lock and LockLo]<>0) and not SimActive then      {4.1.84: set by the player}
        begin
          SetColor(Yellow);
          OutTextXY(MX0,152,'Ne+Crgo:'+NStr0(mass-Hulls[hull].mass)+' kt');
        end
        else OutTextXY(MX0,152,'Ne+Crgo:'+FuelCargoMass(lship)+' kt');
        if RWMode and (turn=today) and (owner<>player) then
        begin SetColor(White); OutTextXY(MX0+3*8,152,'C') end;
      end;
      {if SRdrawn then DrawShipRange;
      DrawShipRange;}
    end;
  end;

procedure DrawGravityWellEnv (x,y:int);
  var   i,j,gr1 : int;
        gr2     : long;
  begin
    gr1 := GravityRange+1;
    gr2 := GravityRange*GravityRange;
    for i := -gr1 to gr1 do
     for j := -gr1 to gr1 do
       if not ( (RoundWells and (Distance2(x,y,x+i,y+j)<=gr2))  or
          ((not RoundWells) and (Abs(i)<gr1) and (Abs(j)<gr1))) then
        putpixel(x+i*ratio2,y+j*ratio2,DarkGray);
  end;

function WellHypShip : boolean;
  var sh : sptr;
      n  : int;
  begin
    WellHypShip:=No;
    if not (ADDON.NU and HyperDrive) or (TTurn=nil) then Exit;
    if ltype=LockS then n:=lock and LockLo
    else if (distlock>0) and (distlock and LockHi=LockS) then n:=distlock and LockLo
    else Exit;
    if (n<1) or (n>NUM_SHIPS) then Exit;
    sh:=TTurn^.data^.ship[n];
    WellHypShip:=(sh<>nil) and (sh^.owner=player) and IsShipFunc(sh^,hfHyperDrive);
  end;

procedure DrawGravityWell (x,y:int);
  var   i,j,gr1 : int;
        gr2     : long;
        hyp     : boolean;
  begin
    gr1 := GravityRange+1;
    gr2 := GravityRange*GravityRange;
    { 4.1.47: planets.nu - with an own hyperjump ship chosen, the points that pull
      a jumping ship to the planet light blue (all but those 3 ly away in line);
      4.1.60: also for the ship of the distance line }
    hyp:=WellHypShip;
    for i := -gr1 to gr1 do
     for j := -gr1 to gr1 do
       if (RoundWells and (Distance2(x,y,x+i,y+j)<=gr2)) or
          ((not RoundWells) and (Abs(i)<gr1) and (Abs(j)<gr1)) then
         if hyp and (Abs(i)<>3) and (Abs(j)<>3) then putpixel(x+i*ratio2,y+j*ratio2,LightBlue)
         else putpixel(x+i*ratio2,y+j*ratio2,Blue)
  end;

{ VPA64 4.1.47: West-European letters of code page 437 for the message font,
  made from its own letters plus accents (font/mkglyphs.py) }
const Cp437N = 32;
      Cp437Code : array [1..Cp437N] of byte = ($80,$81,$82,$83,$84,$85,$86,$87,$88,$89,$8A,$8B,$8C,$8D,$8E,$8F,$90,$93,$94,$95,$96,$97,$98,$99,$9A,$A0,$A1,$A2,$A3,$A4,$A5,$E1);
      Cp437Glyph : array [1..Cp437N, 0..15] of byte = (
        ($00,$00,$7C,$C6,$C6,$C6,$C0,$C0,$C0,$C6,$C6,$C6,$7C,$18,$30,$00),
        ($00,$00,$6C,$6C,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($00,$00,$0C,$18,$00,$7C,$C6,$C6,$C6,$FE,$C0,$C0,$7C,$00,$00,$00),
        ($00,$00,$18,$66,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),
        ($00,$00,$6C,$6C,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),
        ($00,$00,$30,$18,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),
        ($00,$38,$28,$38,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),
        ($00,$00,$00,$00,$00,$7C,$C6,$C6,$C0,$C0,$C6,$C6,$7C,$18,$30,$00),
        ($00,$00,$18,$66,$00,$7C,$C6,$C6,$C6,$FE,$C0,$C0,$7C,$00,$00,$00),
        ($00,$00,$6C,$6C,$00,$7C,$C6,$C6,$C6,$FE,$C0,$C0,$7C,$00,$00,$00),
        ($00,$00,$30,$18,$00,$7C,$C6,$C6,$C6,$FE,$C0,$C0,$7C,$00,$00,$00),
        ($00,$00,$6C,$6C,$00,$38,$18,$18,$18,$18,$18,$18,$3C,$00,$00,$00),
        ($00,$00,$18,$66,$00,$38,$18,$18,$18,$18,$18,$18,$3C,$00,$00,$00),
        ($00,$00,$30,$18,$00,$38,$18,$18,$18,$18,$18,$18,$3C,$00,$00,$00),
        ($6C,$00,$3E,$66,$C6,$C6,$C6,$C6,$C6,$C6,$FE,$C6,$C6,$00,$00,$00),
        ($38,$28,$3E,$66,$C6,$C6,$C6,$C6,$C6,$C6,$FE,$C6,$C6,$00,$00,$00),
        ($0C,$18,$FE,$C0,$C0,$C0,$F8,$C0,$C0,$C0,$C0,$C0,$FE,$00,$00,$00),
        ($00,$00,$18,$66,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($00,$00,$6C,$6C,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($00,$00,$30,$18,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($00,$00,$18,$66,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($00,$00,$30,$18,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($00,$00,$6C,$6C,$00,$C6,$C6,$C6,$C6,$C6,$C6,$7E,$06,$06,$7C,$00),
        ($6C,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($6C,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($00,$00,$0C,$18,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),
        ($00,$00,$0C,$18,$00,$38,$18,$18,$18,$18,$18,$18,$3C,$00,$00,$00),
        ($00,$00,$0C,$18,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($00,$00,$0C,$18,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),
        ($00,$00,$76,$DC,$00,$FC,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$00,$00,$00),
        ($76,$DC,$C6,$C6,$E6,$E6,$F6,$D6,$DE,$CE,$CE,$C6,$C6,$00,$00,$00),
        ($00,$00,$3C,$66,$66,$6C,$78,$6C,$66,$66,$66,$6C,$60,$60,$00,$00)
      );

{4.1.82: is the font loaded with "Font = ..." a Cyrillic one (code page 866)?  There the Russian
  letters at 130 and 142 look like the Latin B and O; VPA64RUS.FNT yes, sanserif.fnt no.  Without
  such a font VPA64 writes code page 437 }
function CyrillicFont : boolean;
  function Same (a,b:int) : boolean;
    var i : int;
    begin
      Same:=No;
      for i:=0 to 15 do
        if StandardFont[a*16+i]<>StandardFont[b*16+i] then Exit;
      Same:=Yes;
    end;
  begin
    CyrillicFont:=(FontName<>'') and Same(130,Ord('B')) and Same(142,Ord('O'));
  end;

procedure LoadAlternateFont;
  var f:file;
      r:word;
      i:int;
  begin
    for i:=1 to Cp437N do Move(Cp437Glyph[i],StandardFont[Cp437Code[i]*16],16);   {4.1.47}
    if FontName='' then Exit;
    OpenFile(f,FontName,0,Yes);
    BlockRead(f, StandardFont, Sizeof(StandardFont), R);
    CloseData(f);
    if R<>Sizeof(StandardFont) then begin
      Writeln('Font file ', FontName, ' is too short.');
      Halt;
    end;
  end;

procedure ShowClock;
var h,m,s,c : word;
   s3     : string[3];
   s10      : string[10];
begin     
   GetTime(h,m,s,c);
   SetColor(LightGray);
   Str(h,s10);
   str(m,s3);
   if (m<10) then
      s10:=s10+':0'+s3
   else
      s10:=s10+':'+s3;
   Clear(640-5*8,40,640,48);
   OutTextXY(640-5*8,40,s10);
end;

{$IFDEF VPACC}
procedure DisplayHullfuncs(const qr:THullFuncQueryResult; build:boolean; highpl,highlvl:int);
const
  x0    = 20;
  y0    = 20;
  ybody = y0 + 15;
var 
  i, j                     : int;
  phf                      : PHullFunction;
  y                        : int;
  xname,wname,wplayer,wexp : int;
  xr                       : int;
  ybot                     : int;
  as                       : string[3];
const elf                  : array[0..12] of char = '0123456789ABC';
begin 
  if qr.count=0 then Exit;

  xname := x0+3+3*8+4;
  wname := 40*8;
  if PHOST then wplayer:=12*8 else wplayer:=0;
  if NumExperienceLevels>0 then wexp:=NumExperienceLevels*8+16 else wexp:=0;

  ybot := ybody + qr.count*10;
  if ybot < ybody+10*10 then ybot:=ybody+10*10;

  xr := xname + wname + wplayer + wexp;
  SetFillStyle(SolidFill,Black);
  Bar(x0,y0,xr,ybot);
  SetColor(White);
  Rectangle(x0,y0,xr,ybot);
  SetTextJustify(LeftText,TopText);
  OutTextXY(xname,y0+3,'Ship functions:');
  if wplayer<>0 then OutTextXY(xname+wname,y0+3,'Players');
  if wexp<>0 then OutTextXY(xname+wname+wplayer,y0+3,'Level');

  for i:=1 to qr.count do begin
    phf := @PHullFunctionArray(qr.data)^[i];
    y := ybody + 10*Pred(i);
    if phf^.AssignedTo = asRace then begin
      if phf^.RaceMask = ALL_PLAYERS then as := '[U]' else as := '[R]'
    end else begin
      if phf^.AssignedTo = asHull then as := '[C]' else as := '[S]';
    end;
    SetColor(DarkGray);
    OutTextXY(x0+3,y,as);
    SetColor(LightGray);
    OutTextXY(xname,y,Copy(GetBasicFunctionTitle(phf^.BasicFunction), 1, 39));
    if wplayer<>0 then begin
      for j:=1 to 11 do
        if phf^.RaceMask and (1 shl j)<>0 then begin
          if j=highpl then SetColor(IIF(build,9,LightBlue)) else SetColor(LightGray);
          OutTextXY(xname+wname+8*Pred(j), y, Elf[j]);
        end;
    end;
    SetColor(LightGray);
    if wexp<>0 then begin
      for j:=0 to NumExperienceLevels do
        if phf^.LevelMask and (1 shl j)<>0 then begin
          if j=highlvl then SetColor(IIF(build,9,LightBlue)) else SetColor(LightGray);
          OutTextXY(xname+wname+wplayer+8*j, y, Elf[j]);
        end;
    end;
  end;
  Readkey;
end;
{$ENDIF}

End.
