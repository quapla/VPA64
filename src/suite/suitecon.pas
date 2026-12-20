{ VPA64 Suite (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}{$H+}
unit SuiteCon;
{ 0.31: a full screen of its own for the suite's viewer and settings editor.

  ConOpen switches the console to a second screen buffer of the size of the
  window (like the "alternate screen" of other terminals); ConClose brings
  the old screen back exactly as it was, with the menu and all output.
  Drawing goes into an array of cells and ConFlush writes it in one go
  (WriteConsoleOutputW), so nothing flickers and every Unicode character
  shows, whatever code page the console uses.  Keys are read one by one
  with ReadConsoleInputW.

  Outside a console (output redirected, or not Windows) ConOpen returns
  False and the callers fall back to plain text. }

interface

const
  { colours: foreground + 16 * background }
  cBlack=0; cBlue=1; cGreen=2; cCyan=3; cRed=4; cMagenta=5; cBrown=6; cLightGray=7;
  cDarkGray=8; cLightBlue=9; cLightGreen=10; cLightCyan=11; cLightRed=12;
  cLightMagenta=13; cYellow=14; cWhite=15;

  { virtual key codes used by the viewer and the editor }
  vkBack=8; vkTab=9; vkEnter=13; vkEsc=27; vkSpace=32; vkPgUp=33; vkPgDn=34;
  vkEnd=35; vkHome=36; vkLeft=37; vkUp=38; vkRight=39; vkDown=40; vkIns=45;
  vkDel=46; vkF1=112; vkF2=113; vkF3=114; vkF10=121;

type
  TKey = record
    vk     : word;           { virtual key code, 0 = only a character }
    ch     : WideChar;       { the character typed, #0 if none }
    shift, ctrl, alt : boolean;
    resized : boolean;       { the window changed its size: draw again }
    wheel  : integer;        { mouse wheel: -1 up, +1 down, 0 none }
  end;

var
  ScrW : integer = 80;
  ScrH : integer = 25;
  { 0.32: height of the font in the full screen views, 0 = as the console
    has it.  +/- in the viewer and the editor change it; the suite keeps it
    in VPA64SUITE.INI ([Global] FontSize). }
  ConFontH : integer = 0;

function  ConOpen : boolean;
procedure ConClose;
procedure ConClear (at:word);
procedure ConPut (x, y:integer; const s:UnicodeString; at:word);
procedure ConPutA (x, y:integer; const s:UnicodeString; const a:array of word);
procedure ConFill (x, y, w:integer; ch:WideChar; at:word);
procedure ConAttr (x, y, w:integer; at:word);
procedure ConFlush;
procedure ConCursor (x, y:integer; show:boolean);
function  ConKey : TKey;
function  ConCheckSize : boolean;
function  ConZoom (d:integer) : boolean;     { 0.32: bigger (+1) or smaller (-1) text }
function  ConIsWT : boolean;                 { 0.34: running in Windows Terminal }
procedure ConNormalWindow;                   { 0.32: the suite starts in a normal window }

{ text helpers }
function  U (const s:RawByteString) : UnicodeString;       { file text -> Unicode }
function  IsUtf8 (const s:RawByteString) : boolean;
function  UpperW (const s:UnicodeString) : UnicodeString;
function  PadW (const s:UnicodeString; w:integer) : UnicodeString;
function  CutW (const s:UnicodeString; w:integer) : UnicodeString;
function  RepW (ch:WideChar; n:integer) : UnicodeString;

implementation

uses {$ifdef windows}Windows,{$endif} SysUtils;

var
  Cells : array of record ch:WideChar; at:word end;
{$ifdef windows}
  hOld, hNew, hIn : THandle;
  OldInMode : DWORD;
  IsOpen : boolean = False;
{$endif}

function IsUtf8 (const s:RawByteString) : boolean;
  var i, n, k : integer;
      c : byte;
  begin
    IsUtf8:=False;
    i:=1; n:=Length(s);
    while i<=n do
    begin
      c:=Ord(s[i]);
      if c<$80 then k:=0
      else if (c and $E0)=$C0 then k:=1
      else if (c and $F0)=$E0 then k:=2
      else if (c and $F8)=$F0 then k:=3
      else Exit;
      if i+k>n then Exit;
      while k>0 do
      begin
        inc(i);
        if (Ord(s[i]) and $C0)<>$80 then Exit;
        dec(k);
      end;
      inc(i);
    end;
    IsUtf8:=True;
  end;

{ text of a file: UTF-8 if it is valid UTF-8, otherwise Windows-1252
  (the old files of the suite and of VPA are written that way) }
function U (const s:RawByteString) : UnicodeString;
  const cp1252 : array [$80..$9F] of word = (
    $20AC,$81,$201A,$192,$201E,$2026,$2020,$2021,$2C6,$2030,$160,$2039,$152,$8D,$17D,$8F,
    $90,$2018,$2019,$201C,$201D,$2022,$2013,$2014,$2DC,$2122,$161,$203A,$153,$9D,$17E,$178);
  var i : integer;
      r : UnicodeString;
      c : byte;
  begin
    if IsUtf8(s) then begin U:=UTF8Decode(s); Exit end;
    SetLength(r,Length(s));
    for i:=1 to Length(s) do
    begin
      c:=Ord(s[i]);
      if (c>=$80) and (c<=$9F) then r[i]:=WideChar(cp1252[c]) else r[i]:=WideChar(c);
    end;
    U:=r;
  end;

function UpperW (const s:UnicodeString) : UnicodeString;
  begin
    UpperW:=WideUpperCase(s);
  end;

function PadW (const s:UnicodeString; w:integer) : UnicodeString;
  begin
    if Length(s)>=w then PadW:=Copy(s,1,w)
    else PadW:=s+StringOfChar(WideChar(' '),w-Length(s));
  end;

function RepW (ch:WideChar; n:integer) : UnicodeString;
  var i : integer;
  begin
    SetLength(Result,0);
    if n<=0 then Exit;
    SetLength(Result,n);
    for i:=1 to n do Result[i]:=ch;
  end;

{ cut to w characters, with "…" at the end when something was cut }
function CutW (const s:UnicodeString; w:integer) : UnicodeString;
  begin
    if w<=0 then CutW:=''
    else if Length(s)<=w then CutW:=s
    else CutW:=Copy(s,1,w-1)+WideChar($2026);
  end;

procedure Alloc;
  var i : integer;
  begin
    SetLength(Cells,ScrW*ScrH);
    for i:=0 to High(Cells) do begin Cells[i].ch:=' '; Cells[i].at:=cLightGray end;
  end;

procedure ConClear (at:word);
  var i : integer;
  begin
    for i:=0 to High(Cells) do begin Cells[i].ch:=' '; Cells[i].at:=at end;
  end;

procedure ConPut (x, y:integer; const s:UnicodeString; at:word);
  var i : integer;
  begin
    if (y<0) or (y>=ScrH) then Exit;
    for i:=1 to Length(s) do
      if (x+i-1>=0) and (x+i-1<ScrW) then
      begin
        Cells[y*ScrW+x+i-1].ch:=s[i];
        Cells[y*ScrW+x+i-1].at:=at;
      end;
  end;

procedure ConPutA (x, y:integer; const s:UnicodeString; const a:array of word);
  var i : integer;
  begin
    if (y<0) or (y>=ScrH) then Exit;
    for i:=1 to Length(s) do
      if (x+i-1>=0) and (x+i-1<ScrW) then
      begin
        Cells[y*ScrW+x+i-1].ch:=s[i];
        if i-1<=High(a) then Cells[y*ScrW+x+i-1].at:=a[i-1];
      end;
  end;

procedure ConFill (x, y, w:integer; ch:WideChar; at:word);
  var i : integer;
  begin
    if (y<0) or (y>=ScrH) then Exit;
    for i:=x to x+w-1 do
      if (i>=0) and (i<ScrW) then begin Cells[y*ScrW+i].ch:=ch; Cells[y*ScrW+i].at:=at end;
  end;

procedure ConAttr (x, y, w:integer; at:word);
  var i : integer;
  begin
    if (y<0) or (y>=ScrH) then Exit;
    for i:=x to x+w-1 do
      if (i>=0) and (i<ScrW) then Cells[y*ScrW+i].at:=at;
  end;

{$ifdef windows}

function CreateConsoleScreenBuffer2 (acc, share:DWORD; sa:pointer; flags:DWORD; data:pointer) : THandle;
  stdcall; external 'kernel32.dll' name 'CreateConsoleScreenBuffer';

type
  TFontEx = record
    cbSize : ULONG;
    nFont : DWORD;
    dwFontSize : TCoord;
    FontFamily : UINT;
    FontWeight : UINT;
    FaceName : array [0..31] of WideChar;
  end;

function GetCurrentConsoleFontEx (h:THandle; maxWin:BOOL; var f:TFontEx) : BOOL;
  stdcall; external 'kernel32.dll' name 'GetCurrentConsoleFontEx';
function SetCurrentConsoleFontEx (h:THandle; maxWin:BOOL; var f:TFontEx) : BOOL;
  stdcall; external 'kernel32.dll' name 'SetCurrentConsoleFontEx';
function GetConsoleWindow2 : HWND; stdcall; external 'kernel32.dll' name 'GetConsoleWindow';

var
  OrigFont : TFontEx;
  HaveFont, FontChanged, WasZoomed : boolean;
  InWT : boolean;

{ 0.33: is this Windows Terminal?  It sets WT_SESSION for every program it runs }
function IsWT : boolean;
  var w : HWND;
      cls : array [0..63] of char;
  begin
    { 0.35: started from a shortcut, Windows 11 hands the program to Windows
      Terminal without setting WT_SESSION.  The console window is then only a
      hidden stand-in ("PseudoConsoleWindow").  Only the classic console's own
      window ("ConsoleWindowClass") can be maximized and asked for its largest
      size; everything else is treated like a terminal. }
    IsWT:=True;
    if GetEnvironmentVariable('WT_SESSION')<>'' then Exit;
    w:=GetConsoleWindow2;
    if w=0 then Exit;
    FillChar(cls,SizeOf(cls),0);
    GetClassNameA(w,@cls[0],SizeOf(cls)-1);
    IsWT:=not SameText(StrPas(@cls[0]),'ConsoleWindowClass');
  end;

function ConIsWT : boolean;
  begin
    ConIsWT:=IsWT;
  end;

{ the size of the window from the buffer that is shown now }
procedure SizeFrom (h:THandle);
  var info : TConsoleScreenBufferInfo;
      c : TCoord;
      r : TSmallRect;
  begin
    if GetConsoleScreenBufferInfo(h,info) then
    begin
      ScrW:=info.srWindow.Right-info.srWindow.Left+1;
      ScrH:=info.srWindow.Bottom-info.srWindow.Top+1;
    end;
    if ScrW<40 then ScrW:=40;
    if ScrH<12 then ScrH:=12;
    c.X:=ScrW; c.Y:=ScrH;
    SetConsoleScreenBufferSize(hNew,c);
    r.Left:=0; r.Top:=0; r.Right:=ScrW-1; r.Bottom:=ScrH-1;
    SetConsoleWindowInfo(hNew,True,r);
    Alloc;
  end;

{ 0.32: the suite's menus run in a normal window; only the full screen
  views (guide, editor) make it as large as the screen }
procedure ConNormalWindow;
  var w : HWND;
  begin
    if IsWT then Exit;               { 0.33: the terminal keeps its own window }
    w:=GetConsoleWindow2;
    if (w<>0) and IsZoomed(w) then ShowWindow(w,SW_RESTORE);
  end;

procedure ApplyFont;
  var f : TFontEx;
  begin
    if not HaveFont or (ConFontH<=0) then Exit;
    f:=OrigFont;
    f.cbSize:=SizeOf(f);
    f.nFont:=0;
    f.dwFontSize.X:=0;
    f.dwFontSize.Y:=ConFontH;
    { a raster font has only a few sizes: take Consolas, which every
      Windows 10/11 has }
    if (OrigFont.FontFamily and TMPF_TRUETYPE)=0 then
    begin
      FillChar(f.FaceName,SizeOf(f.FaceName),0);
      Move(PWideChar(UnicodeString('Consolas'))^,f.FaceName,8*2);
      f.FontFamily:=FF_DONTCARE or TMPF_TRUETYPE;
      f.FontWeight:=400;
    end;
    if SetCurrentConsoleFontEx(hNew,False,f) then FontChanged:=True;
  end;

procedure SetSize (largest:boolean = False);
  var info : TConsoleScreenBufferInfo;
      c : TCoord;
      r : TSmallRect;
      w : HWND;
  begin
    if GetConsoleScreenBufferInfo(hOld,info) then
    begin
      ScrW:=info.srWindow.Right-info.srWindow.Left+1;
      ScrH:=info.srWindow.Bottom-info.srWindow.Top+1;
    end;
    { 0.32: a maximized window: as many characters as the screen holds with
      this font }
    w:=GetConsoleWindow2;
    if largest and (w<>0) and IsZoomed(w) then
    begin
      c:=GetLargestConsoleWindowSize(hNew);
      if (c.X>=40) and (c.Y>=12) then begin ScrW:=c.X; ScrH:=c.Y end;
    end;
    if ScrW<40 then ScrW:=40;
    if ScrH<12 then ScrH:=12;
    { the new buffer is exactly as large as the window: no scroll bars }
    r.Left:=0; r.Top:=0; r.Right:=1; r.Bottom:=1;
    SetConsoleWindowInfo(hNew,True,r);
    c.X:=ScrW; c.Y:=ScrH;
    SetConsoleScreenBufferSize(hNew,c);
    r.Left:=0; r.Top:=0; r.Right:=ScrW-1; r.Bottom:=ScrH-1;
    SetConsoleWindowInfo(hNew,True,r);
    Alloc;
  end;

function ConOpen : boolean;
  var mode : DWORD;
  begin
    ConOpen:=False;
    if IsOpen then begin ConOpen:=True; Exit end;
    hOld:=GetStdHandle(STD_OUTPUT_HANDLE);
    hIn:=GetStdHandle(STD_INPUT_HANDLE);
    if not GetConsoleMode(hOld,mode) then Exit;          { not a console }
    if not GetConsoleMode(hIn,OldInMode) then Exit;
    hNew:=CreateConsoleScreenBuffer2(GENERIC_READ or GENERIC_WRITE,FILE_SHARE_READ or FILE_SHARE_WRITE,
                                    nil,CONSOLE_TEXTMODE_BUFFER,nil);
    if hNew=INVALID_HANDLE_VALUE then Exit;
    InWT:=IsWT;
    if InWT then
    begin
      { 0.34: Windows Terminal - the window stays as the user has it; the
        bottom line tells that F11 makes it full screen and Ctrl+Plus/Minus
        changes the text size.  (0.33 pressed these keys itself; the terminal
        did not take them, and the view came up shifted.) }
      if not SetConsoleActiveScreenBuffer(hNew) then begin CloseHandle(hNew); Exit end;
      SetConsoleMode(hIn,ENABLE_WINDOW_INPUT or ENABLE_MOUSE_INPUT or $0080);
      FlushConsoleInputBuffer(hIn);
      IsOpen:=True;
      SizeFrom(hOld);            { the new buffer still has a size of its own: take the window's }
      ConCursor(0,0,False);
      ConOpen:=True;
      Exit;
    end;
    { 0.32: the views use the whole screen; the font as the user chose it }
    FillChar(OrigFont,SizeOf(OrigFont),0);
    OrigFont.cbSize:=SizeOf(OrigFont);
    HaveFont:=GetCurrentConsoleFontEx(hOld,False,OrigFont);
    FontChanged:=False;
    WasZoomed:=(GetConsoleWindow2<>0) and IsZoomed(GetConsoleWindow2);
    if (GetConsoleWindow2<>0) and not WasZoomed then
    begin
      ShowWindow(GetConsoleWindow2,SW_MAXIMIZE);
      Sleep(200);               { the console fits its buffer to the new window }
    end;
    if not SetConsoleActiveScreenBuffer(hNew) then begin CloseHandle(hNew); Exit end;
    ApplyFont;
    Sleep(100);
    { keys one by one, window size changes, the mouse wheel; no quick edit
      (it would catch the mouse) - ENABLE_EXTENDED_FLAGS without
      ENABLE_QUICK_EDIT_MODE switches it off while the screen is open }
    SetConsoleMode(hIn,ENABLE_WINDOW_INPUT or ENABLE_MOUSE_INPUT or $0080);
    FlushConsoleInputBuffer(hIn);
    IsOpen:=True;
    SetSize;
    ConCursor(0,0,False);
    ConOpen:=True;
  end;

procedure ConClose;
  begin
    if not IsOpen then Exit;
    if InWT then
    begin
      SetConsoleActiveScreenBuffer(hOld);
      CloseHandle(hNew);
      FlushConsoleInputBuffer(hIn);
      SetConsoleMode(hIn,OldInMode);
      IsOpen:=False;
      Exit;
    end;
    if FontChanged then SetCurrentConsoleFontEx(hOld,False,OrigFont);
    SetConsoleActiveScreenBuffer(hOld);
    if (GetConsoleWindow2<>0) and not WasZoomed then ShowWindow(GetConsoleWindow2,SW_RESTORE);
    CloseHandle(hNew);
    FlushConsoleInputBuffer(hIn);
    SetConsoleMode(hIn,OldInMode);
    IsOpen:=False;
  end;

function ConCheckSize : boolean;
  var info : TConsoleScreenBufferInfo;
      w, h : integer;
  begin
    ConCheckSize:=False;
    if not IsOpen then Exit;
    { the user changes the size of the window: the old buffer gets the new
      window size, the new one has to follow }
    if not GetConsoleScreenBufferInfo(hNew,info) then Exit;
    w:=info.srWindow.Right-info.srWindow.Left+1;
    h:=info.srWindow.Bottom-info.srWindow.Top+1;
    if (w<>ScrW) or (h<>ScrH) or (info.dwSize.X<>ScrW) or (info.dwSize.Y<>ScrH) then
    begin
      if InWT then begin SizeFrom(hNew); ConCheckSize:=True; Exit end;     { 0.33 }
      ScrW:=w; ScrH:=h;
      if ScrW<40 then ScrW:=40;
      if ScrH<12 then ScrH:=12;
      hOld:=hNew;           { SetSize reads the window of this buffer }
      SetSize;
      hOld:=GetStdHandle(STD_OUTPUT_HANDLE);
      ConCheckSize:=True;
    end;
  end;

function ConZoom (d:integer) : boolean;
  var h : integer;
  begin
    ConZoom:=False;
    if not IsOpen then Exit;
    if InWT then
    begin
      { 0.34: the terminal changes the text size itself (Ctrl+Plus/Minus) }
      Exit;
    end;
    if not HaveFont then Exit;
    h:=ConFontH;
    if h<=0 then h:=OrigFont.dwFontSize.Y;
    if h<=0 then h:=16;
    if d>0 then h:=h+2+h div 8 else h:=h-2-h div 10;
    if h<10 then h:=10;
    if h>72 then h:=72;
    if h=ConFontH then Exit;
    ConFontH:=h;
    ApplyFont;
    Sleep(80);
    hOld:=hNew;           { SetSize reads the window of this buffer }
    SetSize(True);
    hOld:=GetStdHandle(STD_OUTPUT_HANDLE);
    ConZoom:=True;
  end;

procedure ConFlush;
  var buf : array of TCharInfo;
      i : integer;
      sz, c0 : TCoord;
      r : TSmallRect;
  begin
    if not IsOpen then Exit;
    SetLength(buf,ScrW*ScrH);
    for i:=0 to High(buf) do
    begin
      buf[i].UnicodeChar:=Cells[i].ch;
      buf[i].Attributes:=Cells[i].at;
    end;
    sz.X:=ScrW; sz.Y:=ScrH; c0.X:=0; c0.Y:=0;
    r.Left:=0; r.Top:=0; r.Right:=ScrW-1; r.Bottom:=ScrH-1;
    WriteConsoleOutputW(hNew,@buf[0],sz,c0,r);
  end;

procedure ConCursor (x, y:integer; show:boolean);
  var ci : TConsoleCursorInfo;
      c : TCoord;
  begin
    if not IsOpen then Exit;
    ci.dwSize:=25; ci.bVisible:=show;
    SetConsoleCursorInfo(hNew,ci);
    if show then begin c.X:=x; c.Y:=y; SetConsoleCursorPosition(hNew,c) end;
  end;

function ConKey : TKey;
  var rec : TInputRecord;
      n : DWORD;
      k : TKey;
      st : DWORD;
  begin
    FillChar(k,SizeOf(k),0);
    repeat
      if not ReadConsoleInputW(hIn,rec,1,n) then begin k.vk:=vkEsc; ConKey:=k; Exit end;
      if n=0 then Continue;
      if rec.EventType=WINDOW_BUFFER_SIZE_EVENT then
      begin
        if ConCheckSize then begin k.resized:=True; ConKey:=k; Exit end;
      end
      else if rec.EventType=2 then      { MOUSE_EVENT }
      begin
        if (rec.Event.MouseEvent.dwEventFlags and MOUSE_WHEELED)<>0 then
        begin
          if smallint(HiWord(rec.Event.MouseEvent.dwButtonState))>0 then k.wheel:=-1 else k.wheel:=1;
          ConKey:=k; Exit;
        end;
      end
      else if (rec.EventType=KEY_EVENT) and rec.Event.KeyEvent.bKeyDown then
      begin
        k.vk:=rec.Event.KeyEvent.wVirtualKeyCode;
        k.ch:=rec.Event.KeyEvent.UnicodeChar;
        st:=rec.Event.KeyEvent.dwControlKeyState;
        k.shift:=(st and SHIFT_PRESSED)<>0;
        k.ctrl:=(st and (LEFT_CTRL_PRESSED or RIGHT_CTRL_PRESSED))<>0;
        k.alt:=(st and (LEFT_ALT_PRESSED or RIGHT_ALT_PRESSED))<>0;
        { a lone Shift, Ctrl, Alt, Caps Lock does nothing }
        if k.vk in [16,17,18,20,91,92,93,144,145] then Continue;
        { AltGr gives Ctrl+Alt with a character: that is just the character }
        if k.ctrl and k.alt and (k.ch>=' ') then begin k.ctrl:=False; k.alt:=False end;
        ConKey:=k; Exit;
      end;
    until False;
  end;

{$else}

function ConOpen : boolean;
  begin
    ConOpen:=False;
  end;

function ConZoom (d:integer) : boolean; begin ConZoom:=False end;
function ConIsWT : boolean; begin ConIsWT:=False end;
procedure ConNormalWindow; begin end;

procedure ConClose; begin end;
function ConCheckSize : boolean; begin ConCheckSize:=False end;
procedure ConFlush; begin end;
procedure ConCursor (x, y:integer; show:boolean); begin end;
function ConKey : TKey;
  var k : TKey;
  begin
    FillChar(k,SizeOf(k),0); k.vk:=vkEsc; ConKey:=k;
  end;

{$endif}

end.
