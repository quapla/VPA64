{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}
Unit Mouse;      (* Mouse functions - Windows port *)
{ Replaces the int 33h mouse driver code of the DOS version.
  The DOS driver called the hooked handlers from an interrupt. Here the
  window's mouse events are collected by PollMouse, which the Keyboard unit
  calls every time the program asks for a key. The handlers are then called
  with the same variables set (MouseEvent, MouseX, MouseY, MouseButtons). }

Interface

const   EvMouseMove     = 1;
        EvLtPress       = 2;
        EvLtRelease     = 4;
        EvRtPress       = 8;
        EvRtRelease     = $10;
        EvCtPress       = $20;
        EvCtRelease     = $40;
        AllEvents       = $7F;
        DisableHandler  = 0;
        LeftButton      = 1;
        RightButton     = 2;
        CenterButton    = 4;

type    PointerShape    = array [1..2,1..16] of word;

const   MousePresent            : boolean = True;
        MouseHandlerInstalled   : boolean = False;
        MouseDisabled           : boolean = True;

var     MouseX,MouseY           : smallint;
        MouseButtons            : word;
        MouseEvent              : word;
        StatusBufferSize        : word;

const   StatusBuffer            : pointer = nil;
        { 4.0a8: True while the pointer still stands where the program put it
          (MoveMouse), i.e. the user has not moved the mouse since. }
        MouseProgPos            : boolean = False;
        { 4.1.54: the mouse wheel zooms the map.  The map sets WheelZoom while
          it waits for a key; only then does a turn of the wheel become a key
          ($FB00 = closer, $FC00 = farther), at most one every WheelPause ms -
          further turns in that time are dropped, so the map never races. }
        WheelZoom               : boolean = False;
        WheelPause              : longint = 350;
        { 4.1.63: while set, a left click becomes the key $FD00 (the pointer
          moves there first) instead of a mouse event - for choosers that
          wait in ReadKey }
        ClickKeys               : boolean = False;
        MouseRawX               : longint = 0;      { 4.1.5: pointer position before it is limited to the mouse range }
        MouseRawY               : longint = 0;

procedure EnableMouse;
procedure DisableMouse;
procedure ShowMouse;
procedure HideMouse;
procedure SuspendMouse;
procedure ResumeMouse;
procedure HookMouseEvent (event:byte; handler:pointer);
procedure UnHookMouseEvent (event:byte);
procedure SetPointerShape (var shape:PointerShape; hx,hy:word);
procedure SetMouseSensitivity (mx,my,mt:byte);
procedure SetMouseRange (x1,y1,x2,y2:word);
procedure MoveMouse (x,y:word);
procedure AllocateStatusBuffer;
procedure SaveMouseStatus;
procedure RestoreMouseStatus;
procedure PollMouse;            { new: fetch pending window mouse events }
{ 4.0a14: while the screen is locked the window is not refreshed, so a picture
  that is drawn in many steps appears at once.  Calls can be nested. }
procedure LockScreen;
procedure UnlockScreen;
function  SuspendScreenLock : longint;   { release all locks, returns how many }
procedure ResumeScreenLock (n:longint);

Implementation

uses TPCompat, SysUtils, ptcgraph, ptc, ptcwrapper, Keyboard;   {4.1.73: TPCompat for EarlyLog}

type  TProc = procedure;

var   HandlerTable : array [0..6] of pointer;
      HandlerBusy  : boolean;
      RX1,RY1,RX2,RY2 : longint;        { allowed range, as set by SetMouseRange }
      LastButtons  : word;
      ProgX,ProgY  : longint;           { last position set by MoveMouse }
      { 4.0a15: the positions the program itself set recently.  Windows reports
        such a move like one of the user; the DOS mouse driver did not. }
      ProgHist     : array [0..15] of record x,y : longint; t : QWord end;
      ProgNext     : longint;
      WheelLast    : QWord = 0;        { 4.1.54 }

function InGraphMode : boolean;
  begin
    InGraphMode:=(PTCWrapperObject<>nil) and PTCWrapperObject.IsOpen;
  end;

procedure Dispatch (ev:word; x,y:longint; buttons:word);
  var i : integer;
  begin
    if (Abs(x-ProgX)>2) or (Abs(y-ProgY)>2) then MouseProgPos:=False;
    if MouseDisabled then
    begin
      { DOS version: a left click acts as Enter while the mouse is disabled }
      if ev=EvLtPress then StuffKey(13);
      Exit;
    end;
    if not MouseHandlerInstalled or HandlerBusy then Exit;
    HandlerBusy:=True;
    MouseRawX:=x; MouseRawY:=y;         { 4.1.5: where the pointer really is }
    if x<RX1 then x:=RX1;
    if x>RX2 then x:=RX2;
    if y<RY1 then y:=RY1;
    if y>RY2 then y:=RY2;
    MouseEvent:=ev;
    MouseX:=x;
    MouseY:=y;
    MouseButtons:=buttons;
    i:=0;
    while (i<6) and (ev and (1 shl i)=0) do Inc(i);
    if HandlerTable[i]<>nil then TProc(HandlerTable[i])();
    HandlerBusy:=False;
  end;

{ 4.0a15: is this "movement" only the echo of a position the program set
  itself during the last half second? }
function IsProgMove (x,y:longint) : boolean;
  var i   : longint;
      now : QWord;
  begin
    IsProgMove:=False;
    now:=GetTickCount64;
    for i:=0 to 15 do
      if (ProgHist[i].t<>0) and (now-ProgHist[i].t<500) and
         (Abs(x-ProgHist[i].x)<=2) and (Abs(y-ProgHist[i].y)<=2) then
      begin IsProgMove:=True; Exit end;
  end;

procedure PollMouse;
  var ev      : IPTCEvent;
      MouseEv : IPTCMouseEvent;
      bev     : IPTCMouseButtonEvent;    { 4.1.54 }
      b,chg   : word;
      x,y     : longint;
  begin
    if not InGraphMode then Exit;
    repeat
      PTCWrapperObject.NextEvent(ev,False,[PTCMouseEvent]);
      if ev<>nil then
      begin
        MouseEv:=ev as IPTCMouseEvent;
        x:=MouseEv.X;
        y:=MouseEv.Y;
        b:=0;
        if PTCMouseButton1 in MouseEv.ButtonState then b:=b or LeftButton;
        if PTCMouseButton2 in MouseEv.ButtonState then b:=b or RightButton;
        if PTCMouseButton3 in MouseEv.ButtonState then b:=b or CenterButton;
        { 4.1.54: wheel turned (PTC reports it as buttons 4 and 5) }
        if Supports(ev,IPTCMouseButtonEvent,bev) then
          if bev.Press then
            if (PTCMouseButton4 in MouseEv.ButtonState) or (PTCMouseButton5 in MouseEv.ButtonState) then
            begin
              if WheelZoom and (GetTickCount64-WheelLast>=QWord(WheelPause)) then
              begin
                WheelLast:=GetTickCount64;
                if PTCMouseButton4 in MouseEv.ButtonState then StuffKey($FB00) else StuffKey($FC00);
              end;
              Continue;
            end;
        chg:=b xor LastButtons;
        LastButtons:=b;
        if ClickKeys and (chg and LeftButton<>0) and (b and LeftButton<>0) then   { 4.1.63 }
        begin
          MouseRawX:=x; MouseRawY:=y;
          if x<RX1 then x:=RX1;
          if x>RX2 then x:=RX2;
          if y<RY1 then y:=RY1;
          if y>RY2 then y:=RY2;
          MouseX:=x; MouseY:=y;
          StuffKey($FD00);
          Continue;
        end;
        if chg=0 then
        begin
          if not IsProgMove(x,y) then Dispatch(EvMouseMove,x,y,b);   { 4.0a15 }
        end
        else begin
          if chg and LeftButton<>0 then
            if b and LeftButton<>0 then Dispatch(EvLtPress,x,y,b)
                                   else Dispatch(EvLtRelease,x,y,b);
          if chg and RightButton<>0 then
            if b and RightButton<>0 then Dispatch(EvRtPress,x,y,b)
                                    else Dispatch(EvRtRelease,x,y,b);
          if chg and CenterButton<>0 then
            if b and CenterButton<>0 then Dispatch(EvCtPress,x,y,b)
                                     else Dispatch(EvCtRelease,x,y,b);
        end;
      end;
    until ev=nil;
  end;

var   ScrLockDepth : longint = 0;

procedure LockScreen;
  begin
    if not InGraphMode then Exit;
    PTCWrapperObject.Lock(0);
    Inc(ScrLockDepth);
  end;

procedure UnlockScreen;
  begin
    if ScrLockDepth<=0 then Exit;
    Dec(ScrLockDepth);
    PTCWrapperObject.Unlock;
  end;

function SuspendScreenLock : longint;
  begin
    SuspendScreenLock:=ScrLockDepth;
    while ScrLockDepth>0 do UnlockScreen;
  end;

procedure ResumeScreenLock (n:longint);
  begin
    while n>0 do begin LockScreen; Dec(n) end;
  end;

{ 4.0a10: throw away the mouse events that are still waiting (only the button
  state is kept up to date) }
procedure FlushMouse;
  var ev      : IPTCEvent;
      MouseEv : IPTCMouseEvent;
      b       : word;
  begin
    if not InGraphMode then Exit;
    repeat
      PTCWrapperObject.NextEvent(ev,False,[PTCMouseEvent]);
      if ev<>nil then
      begin
        MouseEv:=ev as IPTCMouseEvent;
        b:=0;
        if PTCMouseButton1 in MouseEv.ButtonState then b:=b or LeftButton;
        if PTCMouseButton2 in MouseEv.ButtonState then b:=b or RightButton;
        if PTCMouseButton3 in MouseEv.ButtonState then b:=b or CenterButton;
        LastButtons:=b;
      end;
    until ev=nil;
  end;

procedure EnableMouse;
  begin
    if not MousePresent or MouseHandlerInstalled then Exit;
    MouseHandlerInstalled:=True;
    MouseDisabled:=False;
    MouseX:=160;
    MouseY:=100;
    MouseButtons:=0;
  end;

procedure DisableMouse;
  begin
    MouseHandlerInstalled:=False;
  end;

{ The window uses the normal Windows pointer, which is always visible. }
procedure ShowMouse;    begin end;
procedure HideMouse;    begin end;
procedure SuspendMouse; begin end;
procedure ResumeMouse;  begin end;

procedure HookMouseEvent (event:byte; handler:pointer);
  var i : integer;
  begin
    if event=0 then Exit;
    i:=0;
    while (i<6) and (event and (1 shl i)=0) do Inc(i);
    HandlerTable[i]:=handler;
  end;

procedure UnHookMouseEvent (event:byte);
  begin
    HookMouseEvent(event,nil);
  end;

procedure SetPointerShape (var shape:PointerShape; hx,hy:word);
  begin
  end;

procedure SetMouseSensitivity (mx,my,mt:byte);
  begin
  end;

procedure SetMouseRange (x1,y1,x2,y2:word);
  begin
    RX1:=x1; RY1:=y1; RX2:=x2; RY2:=y2;
  end;

procedure MoveMouse (x,y:word);
  var n : longint;
  begin
    MouseX:=x;
    MouseY:=y;
    ProgHist[ProgNext].x:=x; ProgHist[ProgNext].y:=y; ProgHist[ProgNext].t:=GetTickCount64;
    ProgNext:=(ProgNext+1) and 15;
    n:=SuspendScreenLock;               { 4.0a14: the window thread must be free to move the pointer }
    FlushMouse;                         { 4.0a10: older movements must not count as the user's }
    ProgX:=x; ProgY:=y; MouseProgPos:=True;
    MouseRawX:=x; MouseRawY:=y;
    if InGraphMode then PTCWrapperObject.MoveMouseTo(x,y);
    ResumeScreenLock(n);
  end;

procedure AllocateStatusBuffer; begin StatusBufferSize:=0; end;
procedure SaveMouseStatus;      begin end;
procedure RestoreMouseStatus;   begin end;

Begin
  EarlyLog('Mouse');                     {4.1.73}
  FillChar(HandlerTable,SizeOf(HandlerTable),0);
  HandlerBusy:=False;
  LastButtons:=0;
  RX1:=0; RY1:=0; RX2:=639; RY2:=479;
  ProgX:=-100; ProgY:=-100;
  FillChar(ProgHist,SizeOf(ProgHist),0); ProgNext:=0;
  MouseX:=0; MouseY:=0; MouseButtons:=0; MouseEvent:=0; StatusBufferSize:=0;
End.
