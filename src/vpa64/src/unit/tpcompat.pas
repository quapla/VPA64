{ VPA64 - 64-bit rewrite 2026: (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}{$H-}
unit TPCompat;
{ Windows port support unit.
  - leftovers of the Turbo Pascal 7 runtime that Free Pascal does not have
  - small Pascal replacements for inline assembler helpers
  - DOS file handle calls (int 21h) used by the PCC-derived code }

interface

function MaxAvail : longint;
function MemAvail : longint;

{ True if any of the first count bytes of buf is not zero }
function AnyNonZero (var buf; count:longint) : boolean;
{ 16-bit "rotate left, then add byte" checksum over count bytes }
function RolSum16 (var buf; count:longint) : word;

{ BIOS timer ticks since midnight (18.2 per second) }
function BiosTicks : longint;
{ 4.1.80: the same unit, but running on over midnight (starts with the value of BiosTicks) }
function RunTicks : longint;
procedure SleepMs (ms:longint);
{ 4.0a13: waits ms milliseconds, fractions allowed, exact to well below 1 ms
  (Sleep alone waits in steps of about 15 ms under Windows) }
procedure PreciseDelay (ms:double);
function  MsTimer : longint;      { milliseconds, for measuring short times }

{ 4.1.73: VPA64START.LOG from the first unit initialisation on.  Times are seconds since
  Windows created the process (StartLogT0 = that moment in SysUtils.Now*86400). }
const StartLogT0 : double = 0;
procedure EarlyLog (const what:string);

{ DOS style file handle calls. Handles are small numbers, -1 = failure. }
function  DosOpen (const fn:string; mode:word; var err:smallint) : smallint;
procedure DosClose (h:smallint);
function  DosRead (h:smallint; var buf; size:word; var err:smallint) : word;
function  DosWrite (h:smallint; var buf; size:word; var err:smallint) : word;
function  DosSeek (h:smallint; pos:longint; whence:smallint) : longint;
function  DosGetAttr (const fn:string; var err:word) : word;
function  DosErase (const fn:string) : word;
function  DosRename (const old,new:string) : word;

{ 4.0a5: file names of VPA64. Every file of the program is called VPA64...
  instead of VPA... so that VPA64 and the old DOS VPA never touch each
  other's files.  V64 turns an old or new name (without directory) into the
  new name.  If the new file does not exist in dir yet but the old one does,
  the old file is copied once (the old file is left untouched).
  V64Newer does the same, but copies again whenever the old file is newer
  (for files that another program, e.g. an older c2nu, still writes under
  the old name).  Names with a path and the VPADXC exchange files stay. }
function V64 (const dir, name:string) : string;
function V64Newer (const dir, name:string) : string;
function FileExistsDos (const fn:string) : boolean;
{ 4.0a16: common files (PLANET.NM, RESOURCE.PLN, VPA64.HLP ...) that are
  neither in the game directory nor in the current directory are also looked
  for next to VPA64.EXE and one directory above it.  Returns the name with
  the directory where the file was found, or the name unchanged. }
function FindShared (const name:string) : string;
{ 4.1.25: writes the places FindShared looks in, for an error message }
procedure WriteSharedPlaces;

implementation

uses Windows, SysUtils;

const MaxHandles = 32;
var   Handles : array [1..MaxHandles] of THandle;
      Used    : array [1..MaxHandles] of boolean;

function V64Names (const name:string; var oldn,newn:string) : boolean;
  var u,rest : string;
      i : integer;
      dig : boolean;
  begin
    V64Names:=False; oldn:=name; newn:=name;
    u:=UpperCase(name);
    if Copy(u,1,3)<>'VPA' then Exit;
    if (Pos('\',name)>0) or (Pos('/',name)>0) or (Pos(':',name)>0) then Exit;
    if Copy(u,1,6)='VPADXC' then Exit;
    if Copy(u,1,5)='VPA64' then
    begin
      rest:=Copy(name,6,255);
      if (Length(rest)>1) and (rest[1]='_') and (rest[2] in ['0'..'9']) then
        oldn:='VPA'+Copy(rest,2,255)            { VPA64_1.DB <- VPA1.DB }
      else oldn:='VPA'+rest;
      newn:=name;
    end else
    begin
      rest:=Copy(name,4,255);
      i:=1; dig:=False;
      while (i<=Length(rest)) and (rest[i] in ['0'..'9']) do begin dig:=True; Inc(i) end;
      if dig and (UpperCase(Copy(rest,i,255))='.DB') then newn:='VPA64_'+rest
      else newn:='VPA64'+rest;
      oldn:=name;
    end;
    V64Names:=True;
  end;

function V64CopyFile (const src,dst:string) : boolean;
  var fi,fo : file;
      buf : array [0..16383] of byte;
      n,w : longint;
      ok : boolean;
      fm : byte;
  begin
    V64CopyFile:=False;
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=$40;
    Assign(fi,src); {$I-} Reset(fi,1); {$I+}
    FileMode:=fm;
    if IOResult<>0 then Exit;
    Assign(fo,dst); {$I-} Rewrite(fo,1); {$I+}
    if IOResult<>0 then begin Close(fi); if IOResult<>0 then ; Exit end;
    ok:=True;
    repeat
      {$I-} BlockRead(fi,buf,SizeOf(buf),n); {$I+}
      if IOResult<>0 then ok:=False;
      if ok and (n>0) then
      begin
        {$I-} BlockWrite(fo,buf,n,w); {$I+}
        if (IOResult<>0) or (w<>n) then ok:=False;
      end;
    until (not ok) or (n=0);
    {$I-} Close(fi); Close(fo); {$I+}
    if IOResult<>0 then ;
    if not ok then begin {$I-} Erase(fo); {$I+} if IOResult<>0 then ; end;
    V64CopyFile:=ok;
  end;

function V64Do (const dir, name:string; newer:boolean) : string;
  var oldn,newn : string;
      ao,an : longint;
  begin
    if not V64Names(name,oldn,newn) then begin V64Do:=name; Exit end;
    V64Do:=newn;
    if not FileExists(dir+oldn) then Exit;
    if not FileExists(dir+newn) then
    begin
      if V64CopyFile(dir+oldn,dir+newn) then
        Writeln('  (taking over ',dir,oldn,' as ',newn,')');
    end
    else if newer then
    begin
      ao:=FileAge(dir+oldn); an:=FileAge(dir+newn);
      if (ao<>-1) and (an<>-1) and (FileDateToDateTime(ao)>FileDateToDateTime(an)) then
        if V64CopyFile(dir+oldn,dir+newn) then
          Writeln('  (',dir,oldn,' is newer, taken over as ',newn,')');
    end;
  end;

function FileExistsDos (const fn:string) : boolean;
  begin FileExistsDos:=FileExists(fn); end;

function V64 (const dir, name:string) : string;
  begin V64:=V64Do(dir,name,False); end;

function V64Newer (const dir, name:string) : string;
  begin V64Newer:=V64Do(dir,name,True); end;

function MaxAvail : longint; begin MaxAvail:=64*1024*1024; end;
function MemAvail : longint; begin MemAvail:=64*1024*1024; end;

function AnyNonZero (var buf; count:longint) : boolean;
  var i : longint;
  begin
    AnyNonZero:=False;
    for i:=0 to count-1 do
      if PByte(@buf)[i]<>0 then begin AnyNonZero:=True; Exit end;
  end;

function RolSum16 (var buf; count:longint) : word;
  var i : longint;
      w : word;
  begin
    w:=0;
    for i:=0 to count-1 do
      w:=word(word((w shl 1) or (w shr 15))+PByte(@buf)[i]);
    RolSum16:=w;
  end;

function BiosTicks : longint;
  begin
    BiosTicks:=Trunc(Frac(Now)*86400.0*1193182.0/65536.0);
  end;

var   RunT0   : QWord = 0;       {4.1.80: C9}
      RunBase : longint = 0;

function RunTicks : longint;
  var t : QWord;
  begin
    t:=GetTickCount64;
    if RunT0=0 then begin RunT0:=t; RunBase:=BiosTicks end;
    RunTicks:=RunBase+Trunc((t-RunT0)*1193182.0/65536000.0);
  end;

procedure SleepMs (ms:longint);
  begin
    if ms>0 then Sleep(ms);
  end;

var   QPFreq : int64 = 0;

procedure PreciseDelay (ms:double);
  var t0,t1,target : int64;
      left         : double;
  begin
    if ms<=0 then Exit;
    if QPFreq=0 then
      if not QueryPerformanceFrequency(@QPFreq) then QPFreq:=-1;
    if QPFreq<=0 then begin Sleep(Round(ms)); Exit end;
    QueryPerformanceCounter(@t0);
    target:=t0+Round(ms*QPFreq/1000.0);
    repeat
      QueryPerformanceCounter(@t1);
      left:=(target-t1)*1000.0/QPFreq;
      if left>20 then Sleep(Trunc(left)-17)     { long waits: let the system have the time }
      else if left>0 then Sleep(0);             { short waits: give up the time slice only }
    until t1>=target;
  end;

function MsTimer : longint;
  begin
    MsTimer:=longint(GetTickCount64 and $7FFFFFFF);
  end;

function DosOpen (const fn:string; mode:word; var err:smallint) : smallint;
  var i  : integer;
      h  : THandle;
      fm : longint;
  begin
    DosOpen:=-1;
    err:=4;                             { too many open files }
    i:=1;
    while (i<=MaxHandles) and Used[i] do Inc(i);
    if i>MaxHandles then Exit;
    if Hi(mode)=$3C then h:=FileCreate(fn)
    else begin
      case Lo(mode) and 3 of
        0 : fm:=fmOpenRead;
        1 : fm:=fmOpenWrite;
        else fm:=fmOpenReadWrite;
      end;
      h:=FileOpen(fn,fm or fmShareDenyNone);
    end;
    if h=THandle(-1) then begin err:=2; Exit end;   { file not found }
    Handles[i]:=h;
    Used[i]:=True;
    err:=0;
    DosOpen:=i;
  end;

function Valid (h:smallint) : boolean;
  begin
    Valid:=(h>=1) and (h<=MaxHandles) and Used[h];
  end;

procedure DosClose (h:smallint);
  begin
    if not Valid(h) then Exit;
    FileClose(Handles[h]);
    Used[h]:=False;
  end;

function DosRead (h:smallint; var buf; size:word; var err:smallint) : word;
  var n : longint;
  begin
    DosRead:=0;
    err:=6;                             { invalid handle }
    if not Valid(h) then Exit;
    n:=FileRead(Handles[h],buf,size);
    if n<0 then begin err:=5; Exit end;
    err:=0;
    DosRead:=n;
  end;

function DosWrite (h:smallint; var buf; size:word; var err:smallint) : word;
  var n : longint;
  begin
    DosWrite:=0;
    err:=6;
    if not Valid(h) then Exit;
    n:=FileWrite(Handles[h],buf,size);
    if n<0 then begin err:=5; Exit end;
    err:=0;
    DosWrite:=n;
  end;

function DosSeek (h:smallint; pos:longint; whence:smallint) : longint;
  var r : int64;
  begin
    DosSeek:=0;
    if not Valid(h) then Exit;
    r:=FileSeek(Handles[h],int64(pos),whence);
    if r<0 then r:=0;
    DosSeek:=r;
  end;

function DosGetAttr (const fn:string; var err:word) : word;
  var a : longint;
  begin
    a:=FileGetAttr(fn);
    if a=-1 then begin err:=2; DosGetAttr:=0 end
            else begin err:=0; DosGetAttr:=a and $FFFF end;
  end;

function DosErase (const fn:string) : word;
  begin
    if DeleteFile(fn) then DosErase:=0 else DosErase:=2;
  end;

function DosRename (const old,new:string) : word;
  begin
    if RenameFile(old,new) then DosRename:=0 else DosRename:=5;
  end;

function FindShared (const name:string) : string;
  var d,r : string;
      i   : integer;
  begin
    FindShared:=name;
    if name='' then Exit;
    for i:=1 to Length(name) do if name[i] in [':','\','/'] then Exit;
    if FileExistsDos(name) then Exit;
    d:=ExtractFilePath(ParamStr(0));
    if d='' then Exit;
    { 4.1.25: no limit of 79 characters any more - a suite installed in a
      deep folder (Documents, OneDrive) did not find RESOURCE.PLN although
      the suite's own check did; the name goes straight to Assign }
    r:=d+name;
    if (Length(r)<=255) and FileExistsDos(r) then begin FindShared:=r; Exit end;
    r:=ExtractFilePath(ExcludeTrailingPathDelimiter(d));
    if r='' then Exit;
    r:=r+name;
    if (Length(r)<=255) and FileExistsDos(r) then FindShared:=r;
  end;

procedure WriteSharedPlaces;
  var d : AnsiString;
  begin
    d:=ExtractFilePath(ParamStr(0));
    Writeln('Looked in:');
    Writeln('  ',IncludeTrailingPathDelimiter(GetCurrentDir));
    Writeln('  ',d);
    Writeln('  ',ExtractFilePath(ExcludeTrailingPathDelimiter(d)));
  end;

{ 4.1.73: start log and the GDI-only display mode list (see EarlyLog in the interface) }
var   PtcSavedDir : AnsiString = '';

procedure PtcRestoreDir;
  begin
    if PtcSavedDir='' then Exit;
    SetCurrentDir(PtcSavedDir);
    PtcSavedDir:='';
  end;

function FileTime64 (const ft:TFileTime) : int64;
  begin
    FileTime64:=(int64(ft.dwHighDateTime) shl 32) or int64(ft.dwLowDateTime);
  end;

function SecondsSinceProcessStart : double;
  var ct,et,kt,ut,nw : TFileTime;
      r              : double;
  begin
    SecondsSinceProcessStart:=0;
    if not GetProcessTimes(GetCurrentProcess,ct,et,kt,ut) then Exit;
    GetSystemTimeAsFileTime(nw);
    r:=(FileTime64(nw)-FileTime64(ct))/1.0e7;
    if (r>0) and (r<3600) then SecondsSinceProcessStart:=r;
  end;

procedure EarlyLog (const what:string);
  var f : text;
      t : double;
      s : string[12];
  begin
    PtcRestoreDir;
    t:=Now*86400.0;
    Assign(f,'VPA64START.LOG');
    {$I-}
    if StartLogT0=0 then
    begin
      StartLogT0:=t-SecondsSinceProcessStart;
      Rewrite(f);
    end
    else begin Append(f); if IOResult<>0 then Rewrite(f) end;
    if IOResult<>0 then Exit;
    Str(t-StartLogT0:7:2,s);
    Writeln(f,s,' s  ',what);
    Close(f);
    {$I+}
    if IOResult<>0 then;
  end;

procedure PtcUseGdi;
  var d : AnsiString;
      t : text;
  begin
    if GetEnvironmentVariable('VPA64_PTCDIRECTX')<>'' then Exit;
    d:=GetTempDir(False);
    if d='' then Exit;
    d:=IncludeTrailingPathDelimiter(d)+'VPA64PTC';
    if not DirectoryExists(d) then
      if not CreateDir(d) then Exit;
    d:=IncludeTrailingPathDelimiter(d);
    Assign(t,d+'ptcpas.cfg');
    {$I-}
    Rewrite(t);
    if IOResult<>0 then Exit;
    Writeln(t,'GDI');
    Close(t);
    {$I+}
    if IOResult<>0 then Exit;
    PtcSavedDir:=GetCurrentDir;
    if PtcSavedDir='' then Exit;
    if not SetCurrentDir(d) then PtcSavedDir:='';
  end;

{ 4.0a21: VPA64 reads single keys from the console while it starts.  The
  console is put back into the state it had before, so that the program that
  started VPA64 (the suite, a batch file) reads whole lines again; keys still
  waiting are thrown away. }
var   ConInMode0 : DWORD;
      ConInKnown : boolean;
      OldExit    : pointer;

procedure RestoreConsoleMode; far;
  begin
    ExitProc:=OldExit;
    if ConInKnown then
    begin
      SetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),ConInMode0 or $0080);   {4.1.73: ENABLE_EXTENDED_FLAGS: QuickEdit as before}
      FlushConsoleInputBuffer(GetStdHandle(STD_INPUT_HANDLE));
    end;
  end;

begin
  FillChar(Used,SizeOf(Used),0);
  FileMode:=$42;        { read/write, shared - DOS allowed opening a file twice }
  EarlyLog('first unit initialisation (TPCompat)');                 {4.1.73}
  ConInKnown:=GetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),ConInMode0);
  { 4.1.73: QuickEdit off ($0040) with ENABLE_EXTENDED_FLAGS ($0080): a click into the console
    window must not start a selection - a selection stops all output of VPA64 }
  if ConInKnown then
    SetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),(ConInMode0 or $0080) and not DWORD($0040));
  OldExit:=ExitProc;
  ExitProc:=@RestoreConsoleMode;
  PtcUseGdi;                                                         {4.1.73}
end.
