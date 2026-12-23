{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
Unit    AuxF;           (* Auxiliary Functions And Definitions - Windows port *)
{ All routines were 16-bit assembler in the DOS version. The results are the
  same; Delay, Sound and Timer now use the operating system instead of the
  BIOS and the PC speaker ports. }

Interface

type    int     = integer;
        long    = longint;
        CharArr = array [1..MaxInt] of char;
        ByteArr = array [1..MaxInt] of byte;
        IntArr  = array [1..MaxInt] of int;
        LongArr = array [1..MaxInt div 2] of long;

const   Yes     = True;
        No      = False;
        On      = True;
        Off     = False;

function  IIF (b:boolean; a1,a2:int) : int;
function  IIFL(b:boolean; a1,a2:long) : long;
function  Within (a,a1,a2:int) : boolean;
function  Sign (a:int) : int;
function  Min (a,b:int) : int;
function  Max (a,b:int) : int;
function  MinL (a,b:long) : long;
function  MaxL (a,b:long) : long;
function  Diff (var arg1,arg2; count:word) : boolean;
procedure Delay (ms:word);
procedure Sound (hz:word);
procedure NoSound;
function  Timer : long;

Implementation

uses TPCompat, PcSpk;

function IIF (b:boolean; a1,a2:int) : int;
  begin
    if b then IIF:=a1 else IIF:=a2;
  end;

function IIFL(b:boolean; a1,a2:long) : long;
  begin
    if b then IIFL:=a1 else IIFL:=a2;
  end;

function Within (a,a1,a2:int) : boolean;
  begin
    { exactly what the DOS assembler did (jl / je): false if a<a1 or a=a2 }
    Within:=not ((a<a1) or (a=a2));
  end;

function Sign (a:int) : int;
  begin
    if a>0 then Sign:=1 else
    if a<0 then Sign:=-1 else Sign:=0;
  end;

function Min (a,b:int) : int;
  begin
    if a<=b then Min:=a else Min:=b;
  end;

function Max (a,b:int) : int;
  begin
    if a>=b then Max:=a else Max:=b;
  end;

function MinL (a,b:long) : long;
  begin
    if a<b then MinL:=a else MinL:=b;
  end;

function MaxL (a,b:long) : long;
  begin
    if a>b then MaxL:=a else MaxL:=b;
  end;

function Diff (var arg1,arg2; count:word) : boolean;
  begin
    Diff:=(count<>0) and (CompareByte(arg1,arg2,count)<>0);
  end;

procedure Delay (ms:word);
  begin
    SleepMs(ms);
  end;

procedure Sound (hz:word);
  begin
    SpkSound(hz);      { 4.0a13: tone through the sound card, see unit PcSpk }
  end;

procedure NoSound;
  begin
    SpkNoSound;
  end;

function Timer : long;
  begin
    Timer:=RunTicks;    {4.1.80: was BiosTicks - jumped back at midnight, cursor and screen saver stood still}
  end;

End.
