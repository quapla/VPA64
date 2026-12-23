{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}
Unit Keyboard;   (* Keyboard functions - Windows port *)
{ Replaces the BIOS int 16h code of the DOS version.
  Key codes stay the same as the DOS unit delivered them:
    plain key    -> ASCII code            (high byte 0)
    extended key -> BIOS scan code shl 8  (low byte 0)
  The translation from window key events to BIOS codes is done by
  Free Pascal's ptccrt unit in "enhanced keyboard" mode. }

Interface

const   KbdShft = 3;
        KbdCtrl = 4;
        KbdAlt  = 8;

function FastKeyPressed : boolean;
function KeyPressed : boolean;
function ReadKey : word;
function PreviewKey : word;     { use only if KeyPressed }
function KbdFlags : byte;
procedure StuffKey (k:word);    { put a key into the buffer (BIOS int 16h/05h) }

Implementation

uses TPCompat, ptccrt, Mouse, PortWin, SysUtils {$IFDEF WINDOWS}, Windows{$ENDIF};   {4.1.73: TPCompat for EarlyLog}

const BufSize = 64;
var   LastRefresh : QWord = 0;
      Buf        : array [0..BufSize-1] of word;
      Head, Tail : longint;

procedure StuffKey (k:word);
  var n : longint;
  begin
    n:=(Tail+1) mod BufSize;
    if n=Head then Exit;        { buffer full: drop, like the BIOS does }
    Buf[Tail]:=k;
    Tail:=n;
  end;

procedure Pump;
  var c : char;
  begin
    while ptccrt.KeyPressed do
    begin
      c:=ptccrt.ReadKey;
      if c=#0 then
      begin
        c:=ptccrt.ReadKey;
        if (c=#28) or (c=#133) then           {4.1.75: F11 (#0#133) as well; Shift/Ctrl/Alt-F11 stay keys}
        begin                                  { 4.0a15: Alt+Enter = window / full screen }
          PortToggleFullScreen;
          Sleep(200);                          { the window reports the pointer at a new place: }
          MoveMouse(MouseX,MouseY);            { put it back where VPA has it }
          LockScreen; UnlockScreen;            { show the picture in the new size }
        end
                 else StuffKey(word(ord(c)) shl 8);
      end
      else StuffKey(ord(c));
    end;
    PollMouse;
    { 4.0a15: refresh the window four times a second even if nothing is drawn,
      so that it is repainted after resizing, uncovering or Alt+Enter }
    if GetTickCount64-LastRefresh>=250 then
    begin
      LastRefresh:=GetTickCount64;
      LockScreen; UnlockScreen;
    end;
  end;

function FastKeyPressed : boolean;
  begin
    Pump;
    FastKeyPressed:=Head<>Tail;
  end;

function KeyPressed : boolean;
  begin
    Pump;
    KeyPressed:=Head<>Tail;
    if Head=Tail then Sleep(1);   { the DOS version called the idle interrupt here }
  end;

function ReadKey : word;
  var n : longint;
  begin
    Pump;
    n:=0;
    if Head=Tail then n:=SuspendScreenLock;   { 4.0a14: waiting for a key needs the window thread }
    while Head=Tail do
    begin
      Sleep(2);
      Pump;
    end;
    ResumeScreenLock(n);
    ReadKey:=Buf[Head];
    Head:=(Head+1) mod BufSize;
  end;

function PreviewKey : word;
  begin
    Pump;
    if Head<>Tail then PreviewKey:=Buf[Head] else PreviewKey:=0;
  end;

function KbdFlags : byte;
  var f : byte;
  begin
    Pump;
    f:=0;
{$IFDEF WINDOWS}
    { 4.1.5: the keys as they are held right now.  GetKeyState follows the
      messages this thread has read; a key-up that arrived while the map was
      being drawn could be missed, and Shift then stayed "pressed": a click
      found no planet or ship any more. }
    if (GetAsyncKeyState(VK_RSHIFT) and $8000)<>0  then f:=f or 1;
    if (GetAsyncKeyState(VK_LSHIFT) and $8000)<>0  then f:=f or 2;
    if (GetAsyncKeyState(VK_CONTROL) and $8000)<>0 then f:=f or 4;
    if (GetAsyncKeyState(VK_MENU) and $8000)<>0    then f:=f or 8;
{$ENDIF}
    KbdFlags:=f;
  end;

Begin
  EarlyLog('Keyboard');                  {4.1.73}
  Head:=0; Tail:=0;
  ptccrt.KeyMode:=kmGO32;
End.
