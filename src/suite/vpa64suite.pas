{ VPA64 Suite (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}{$H+}
program VPA64Suite;
{ VPA64 Suite - central management of VGA Planets games around VPA64.
  First draft.  Replaces the menu of VGAPSUIT.BAT for the cases
    planets.nu        (through c2nu.pl)
    PlanetsCentral    (through c2connect.pl)
    result files      (RST from an inbox folder, TRN to an outbox folder)
  with VPA64 as the client.

  Everything is configured in VPA64SUITE.INI next to the program.
  Start with /DRY to see the commands without running them. }

{$ifdef windows}{$R vpa64suite.res}{$endif}     { the icon; made from vpa64.ico with windres }

uses {$ifdef windows}Windows, ShellApi,{$endif} SysUtils, StrUtils, Classes, IniFiles, DateUtils, zipper, Process, SuiteLang, SuiteView, SuiteEdit, SuiteCon;

const
  SuiteVersion = '0.46';            { 0.46: without Randmax64/Randgen64 - VPA64 sets the planets itself (Alt-R) }
  IniName      = 'VPA64SUITE.INI';

type
  TGame = record
    Dir, Title, Host, HostId : string;
    Player  : integer;
    HostDays, HostTime : string;
    Status  : string;
    Inbox, RstFile, Outbox : string;
    NextHostAt : string;
  end;

var
  Ini     : TIniFile;
  BaseDir : string;
  DryRun  : boolean = False;
  LastPlayOk : boolean = False;  { 0.11: VPA64 ended without an error }
  QuitAll : boolean = False;     { 0.8: [Q] in a game menu ends the program }
  { [Global] }
  Perl, C2nu, C2connect, Vpa64, Editor, GamesDir, VpaOptions : string;
  OldGamesDir : string;                 { 0.39: where [A] puts the final ZIP, '' = <GamesDir>\old games }
  BackupBeforeFetch, BackupKeyFiles : boolean;
  Count   : integer;
  { 0.15: the overview asks planets.nu from time to time whether a new turn is there }
  AutoCheckMin : integer;              { [Global] AutoCheckMinutes, 0 = never }
  LastCheck    : TDateTime = 0;
  SrvTurn      : array [1..200] of integer;    { turn the server reported, 0 = not known }
  SrvMsg       : array [1..200] of int64;      { 0.19: newest player message the server reported }
  SrvMsgNoted  : array [1..200] of int64;
  SrvNoted     : array [1..200] of integer;    { turn the user has been told about }
  SrvText      : array [1..200] of string;     { e.g. "On Ready" }
  SrvErr       : array [1..200] of string;     { 0.44: why the last question got no answer; empty = fine }

{ ------------------------------------------------------------------ helpers }

function Ask (const prompt:string) : string;
  var s : string;
  begin
    Write(prompt);
    if Eof(Input) then begin Ask:='q'; Exit end;
    ReadLn(s);
    Ask:=Trim(s);
  end;

{ 0.40: like Ask, but the typed text is not shown (password of the login) }
function AskSecret (const prompt:string) : string;
{$ifdef windows}
  var h : THandle;
      m : DWORD;
      ok : boolean;
  begin
    h:=GetStdHandle(STD_INPUT_HANDLE);
    ok:=GetConsoleMode(h,m);
    if ok then SetConsoleMode(h,m and not ENABLE_ECHO_INPUT);
    try
      AskSecret:=Ask(prompt);
    finally
      if ok then begin SetConsoleMode(h,m); WriteLn end;
    end;
  end;
{$else}
  begin
    AskSecret:=Ask(prompt);
  end;
{$endif}

{ 0.9: a program started from the suite may leave the console in another
  input mode (VPA64 reads single keys; afterwards whole lines were no longer
  read properly: typed letters arrived late or as empty input).  cmd.exe puts
  the mode back after every program of a batch file; the suite does the same
  and throws away keys that were typed in the meantime. }
{$ifdef windows}
var ConInMode, ConOutMode : DWORD;
    ConModesKnown : boolean = False;
{$endif}

{ 0.12: the console window shows the icon of the suite while it runs.  This
  works in the classic console window; Windows Terminal keeps its own icon. }
{$ifdef windows}
var ConWnd : HWND = 0;
    OldIconBig, OldIconSmall : LRESULT;
function GetConsoleWindow : HWND; stdcall; external 'kernel32.dll' name 'GetConsoleWindow';
{$endif}

procedure SetConsoleIcon (own:boolean);
{$ifdef windows}
  var ic : HICON;
  begin
    if own then
    begin
      ConWnd:=GetConsoleWindow;
      if ConWnd=0 then Exit;
      ic:=LoadIcon(HInstance,'MAINICON');
      if ic=0 then begin ConWnd:=0; Exit end;
      OldIconBig:=SendMessage(ConWnd,WM_SETICON,ICON_BIG,LPARAM(ic));
      OldIconSmall:=SendMessage(ConWnd,WM_SETICON,ICON_SMALL,LPARAM(ic));
    end
    else if ConWnd<>0 then
    begin                       { give the window its own icon back }
      SendMessage(ConWnd,WM_SETICON,ICON_BIG,OldIconBig);
      SendMessage(ConWnd,WM_SETICON,ICON_SMALL,OldIconSmall);
    end;
  end;
{$else}
  begin
  end;
{$endif}

procedure SaveConsole;
  begin
{$ifdef windows}
    ConModesKnown:=GetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),ConInMode) and
                   GetConsoleMode(GetStdHandle(STD_OUTPUT_HANDLE),ConOutMode);
    if ConModesKnown then
      ConInMode:=ConInMode or ENABLE_LINE_INPUT or ENABLE_ECHO_INPUT or ENABLE_PROCESSED_INPUT;
{$endif}
  end;

procedure RestoreConsole;
  begin
{$ifdef windows}
    if not ConModesKnown then Exit;
    SetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),ConInMode);
    SetConsoleMode(GetStdHandle(STD_OUTPUT_HANDLE),ConOutMode);
    FlushConsoleInputBuffer(GetStdHandle(STD_INPUT_HANDLE));
{$endif}
  end;

{ 0.15: like Ask, but gives up after "secs" seconds without a key (timedOut).
  Only on a real console; with redirected input it simply waits like Ask. }
{ 0.42: energy saving - the wait is measured by the wall clock and done in
  steps of at most 5 s.  A relative wait of Windows does not run on while the
  PC sleeps, so after waking up the due check would come late; now it comes
  within 5 s.  Nothing here wakes Windows up (no waitable/wake timers). }
function AskTimed (const prompt:string; secs:integer; out timedOut:boolean) : string;
{$ifdef windows}
  var h    : THandle;
      mode, n : DWORD;
      rec  : TInputRecord;
      stop : TDateTime;
      left : Int64;
  begin
    timedOut:=False;
    h:=GetStdHandle(STD_INPUT_HANDLE);
    if (secs<=0) or not GetConsoleMode(h,mode) then begin AskTimed:=Ask(prompt); Exit end;
    Write(prompt);
    stop:=IncSecond(Now,secs);
    repeat
      left:=MilliSecondsBetween(stop,Now);
      if Now>=stop then left:=0;
      if left<=0 then begin timedOut:=True; AskTimed:=''; WriteLn; Exit end;
      if left>5000 then left:=5000;
      if WaitForSingleObject(h,DWORD(left))=WAIT_OBJECT_0 then
      begin
        n:=0;
        if PeekConsoleInput(h,rec,1,n) and (n>0) then
        begin
          if (rec.EventType=KEY_EVENT) and rec.Event.KeyEvent.bKeyDown then
          begin
            AskTimed:=Ask('');
            Exit;
          end;
          ReadConsoleInput(h,rec,1,n);      { mouse, focus, window size: not for us }
        end;
      end;
    until False;
  end;
{$else}
  begin
    timedOut:=False;
    AskTimed:=Ask(prompt);
  end;
{$endif}

procedure Pause;
  begin
    Ask(T('Weiter mit Enter ...','Press Enter to continue ...'));
  end;

{ 0.8: every menu starts on a cleared screen.  Nothing happens when the
  output is not a console (redirected into a file). }
procedure ClearScreen;
{$ifdef windows}
  var h : THandle;
      info : TConsoleScreenBufferInfo;
      n : DWORD;
      home : TCoord;
  begin
    h:=GetStdHandle(STD_OUTPUT_HANDLE);
    if not GetConsoleScreenBufferInfo(h,info) then Exit;
    home.X:=0; home.Y:=0;
    FillConsoleOutputCharacter(h,' ',DWORD(info.dwSize.X)*DWORD(info.dwSize.Y),home,n);
    FillConsoleOutputAttribute(h,info.wAttributes,DWORD(info.dwSize.X)*DWORD(info.dwSize.Y),home,n);
    SetConsoleCursorPosition(h,home);
  end;
{$else}
  begin
  end;
{$endif}

function AbsPath (const p:string) : string;
  begin
    if p='' then AbsPath:=''
    else if (Length(p)>1) and ((p[2]=':') or (p[1]='\') or (p[1]='/')) then AbsPath:=p
    else AbsPath:=BaseDir+p;
  end;

{ a program: with a path as AbsPath; a bare name is looked for next to the
  suite and then on the search path (PATH) }
function ExePath (const p:string) : string;
  var f : string;
  begin
    if (Pos('\',p)>0) or (Pos('/',p)>0) or (Pos(':',p)>0) then begin ExePath:=AbsPath(p); Exit end;
    if FileExists(BaseDir+p) then begin ExePath:=BaseDir+p; Exit end;
    { a Perl that comes with the suite: perl\ holds a portable Perl }
    if (LowerCase(p)='perl.exe') or (LowerCase(p)='perl') then
    begin
      f:=BaseDir+'perl'+PathDelim+'perl'+PathDelim+'bin'+PathDelim+'perl.exe';
      if FileExists(f) then begin ExePath:=f; Exit end;
      f:=BaseDir+'perl'+PathDelim+'bin'+PathDelim+'perl.exe';
      if FileExists(f) then begin ExePath:=f; Exit end;
    end;
    f:=ExeSearch(p,GetEnvironmentVariable('PATH'));
    if f<>'' then ExePath:=f else ExePath:=p;
  end;

function GameSection (n:integer) : string;
  begin
    GameSection:='Game'+IntToStr(n);
  end;

function GamePath (const g:TGame) : string;
  begin
    if (Length(g.Dir)>1) and ((g.Dir[2]=':') or (g.Dir[1]='\')) then GamePath:=g.Dir
    else GamePath:=IncludeTrailingPathDelimiter(AbsPath(GamesDir))+g.Dir;
  end;

{ 0.5: the suite never rewrites VPA64SUITE.INI as a whole.  A changed value
  replaces just its own line; every other line - remarks, blank lines, the
  order - stays as it is.  A new key goes to the end of its section, a new
  section to the end of the file.  Nothing is written if the value is
  unchanged. }
procedure PutStr (const section, key, val:string);
  var L : TStringList;
      i, sec, last, p : integer;
      t : string;
  begin
    if Ini.ValueExists(section,key) then
    begin
      if Ini.ReadString(section,key,'')=val then Exit;
    end
    else if val='' then Exit;
    L:=TStringList.Create;
    try
      if FileExists(BaseDir+IniName) then L.LoadFromFile(BaseDir+IniName);
      sec:=-1; last:=-1;
      for i:=0 to L.Count-1 do
      begin
        t:=Trim(L[i]);
        if (t<>'') and (t[1]='[') then
        begin
          if sec>=0 then Break;
          if SameText(t,'['+section+']') then begin sec:=i; last:=i end;
        end
        else if sec>=0 then
        begin
          if (t<>'') and (t[1]<>';') and (t[1]<>'#') then
          begin
            last:=i;
            p:=Pos('=',t);
            if (p>0) and SameText(Trim(Copy(t,1,p-1)),key) then
            begin
              L[i]:=key+'='+val;
              last:=-2;
              Break;
            end;
          end;
        end;
      end;
      if last<>-2 then
      begin
        if sec<0 then
        begin
          if (L.Count>0) and (Trim(L[L.Count-1])<>'') then L.Add('');
          L.Add('['+section+']');
          L.Add(key+'='+val);
        end
        else L.Insert(last+1,key+'='+val);
      end;
      L.SaveToFile(BaseDir+IniName);
    except
      on e:Exception do WriteLn(SuiteLang.T('FEHLER: ','ERROR: '),IniName,SuiteLang.T(' kann nicht geschrieben werden: ',' cannot be written: '),e.Message);
    end;
    L.Free;
    Ini.Free;
    Ini:=TIniFile.Create(BaseDir+IniName);
    Ini.CacheUpdates:=True;      { the TIniFile object is only used for reading }
  end;

procedure PutBool (const section, key:string; v:boolean);
  begin
    if Ini.ValueExists(section,key) and (Ini.ReadBool(section,key,not v)=v) then Exit;
    if v then PutStr(section,key,'1') else PutStr(section,key,'0');
  end;

procedure PutInt (const section, key:string; v:integer);
  begin
    PutStr(section,key,IntToStr(v));
  end;

{ 0.31: yes in both languages (J/Ja, Y/Yes) }
function IsYes (const s:string) : boolean;
  var u : string;
  begin
    u:=UpperCase(Trim(s));
    IsYes:=(u='J') or (u='JA') or (u='Y') or (u='YES');
  end;

procedure LoadGlobal;
  begin
    Perl      :=Ini.ReadString('Global','Perl','perl.exe');
    C2nu      :=Ini.ReadString('Global','C2nu','c2nu\c2nu.pl');
    C2connect :=Ini.ReadString('Global','C2connect','c2nu\c2connect.pl');
    Vpa64     :=Ini.ReadString('Global','Vpa64','vpa64\vpa64.exe');
    Editor    :=Ini.ReadString('Global','Editor','notepad.exe');
    GamesDir  :=Ini.ReadString('Global','GamesDir','games');
    OldGamesDir:=Ini.ReadString('Global','OldGamesDir','');
    VpaOptions:=Ini.ReadString('Global','VpaOptions','/FI');
    BackupBeforeFetch:=Ini.ReadBool('Global','BackupBeforeFetch',True);
    BackupKeyFiles:=Ini.ReadBool('Global','BackupKeyFiles',True);
    Count     :=Ini.ReadInteger('Global','Count',0);
    AutoCheckMin:=Ini.ReadInteger('Global','AutoCheckMinutes',10);     { 0.15 }
    { 0.31: language of the suite, DE or EN }
    if UpperCase(Trim(Ini.ReadString('Global','Language','')))='EN' then Lang:='EN' else Lang:='DE';
    ConFontH:=Ini.ReadInteger('Global','FontSize',0);       { 0.32: text size of guide and editor }
    if (AutoCheckMin>0) and (AutoCheckMin<2) then AutoCheckMin:=2;
  end;

procedure SaveGlobalDefaults;
  begin
    PutStr('Global','Perl',Perl);
    PutStr('Global','C2nu',C2nu);
    PutStr('Global','C2connect',C2connect);
    PutStr('Global','Vpa64',Vpa64);
    PutStr('Global','Editor',Editor);
    PutStr('Global','GamesDir',GamesDir);
    PutStr('Global','VpaOptions',VpaOptions);
    PutBool('Global','BackupBeforeFetch',BackupBeforeFetch);
    PutBool('Global','BackupKeyFiles',BackupKeyFiles);
    PutInt('Global','Count',Count);
  end;

procedure LoadGame (n:integer; out g:TGame);
  var s : string;
  begin
    s:=GameSection(n);
    g.Dir     :=Ini.ReadString(s,'Dir','');
    g.Title   :=Ini.ReadString(s,'Title',g.Dir);
    g.Host    :=UpperCase(Ini.ReadString(s,'Host','NU'));
    g.HostId  :=Ini.ReadString(s,'HostId','');
    g.Player  :=Ini.ReadInteger(s,'Player',1);
    g.HostDays:=Ini.ReadString(s,'HostDays','');
    g.HostTime:=Ini.ReadString(s,'HostTime','');
    g.Status  :=Ini.ReadString(s,'Status','neu');
    g.Inbox   :=Ini.ReadString(s,'Inbox','');
    g.RstFile :=Ini.ReadString(s,'RstFile','');
    g.Outbox  :=Ini.ReadString(s,'Outbox','');
    g.NextHostAt:=Ini.ReadString(s,'NextHost','');
  end;

procedure SaveGame (n:integer; const g:TGame);
  var s : string;
  begin
    s:=GameSection(n);
    PutStr(s,'Dir',g.Dir);
    PutStr(s,'Title',g.Title);
    PutStr(s,'Host',g.Host);
    PutStr(s,'HostId',g.HostId);
    PutInt(s,'Player',g.Player);
    PutStr(s,'HostDays',g.HostDays);
    PutStr(s,'HostTime',g.HostTime);
    PutStr(s,'Status',g.Status);
    PutStr(s,'Inbox',g.Inbox);
    PutStr(s,'RstFile',g.RstFile);
    PutStr(s,'Outbox',g.Outbox);
  end;

procedure SetStatus (n:integer; var g:TGame; const st:string);
  begin
    if DryRun then Exit;
    g.Status:=st;
    PutStr(GameSection(n),'Status',st);
  end;

{ 0.31: the status stays German in the INI; this is only what is shown }
function StatusText (const st:string) : string;
  begin
    StatusText:=st;
    if not IsEN then Exit;
    if st='neu' then StatusText:='new'
    else if st='uebernommen' then StatusText:='imported'
    else if st='geholt' then StatusText:='fetched'
    else if st='gespielt' then StatusText:='played'
    else if st='gesendet' then StatusText:='sent'
    else if st='ueberarbeitet' then StatusText:='revised'
    else if st='hostlauf' then StatusText:='host run'
    else if st='fertig' then StatusText:='done'
    else if st='geaendert' then StatusText:='changed'
    else if st='geaendert-fertig' then StatusText:='changed, done';
  end;

{ current turn of a planets.nu game, from VPA64NU.INI written by c2nu.pl }
function GameTurn (const g:TGame) : string;
  var f : TIniFile;
      fn : string;
  begin
    GameTurn:='-';
    fn:=IncludeTrailingPathDelimiter(GamePath(g))+'VPA64NU.INI';
    if not FileExists(fn) then Exit;
    f:=TIniFile.Create(fn);
    try
      GameTurn:=f.ReadString('GAME','Turn','-');
    finally
      f.Free;
    end;
  end;

{ time until the next host run from HostDays (seven places Sunday..Saturday,
  a letter = host runs, - or _ = no run) and HostTime (hh:mm) }
function NextHost (const g:TGame) : string;
  var d,hh,mm,p : integer;
      t,cand    : TDateTime;
      mins      : int64;
      nh        : TDateTime;
      fs        : TFormatSettings;
  begin
    NextHost:='';
    { 0.6: the time the server reported at the last fetch comes first }
    if g.NextHostAt<>'' then
    begin
      fs:=DefaultFormatSettings;
      fs.DateSeparator:='-'; fs.TimeSeparator:=':'; fs.ShortDateFormat:='yyyy-mm-dd'; fs.ShortTimeFormat:='hh:nn';
      if TryStrToDateTime(g.NextHostAt,nh,fs) then
      begin
        if nh>Now then
        begin
          mins:=MinutesBetween(nh,Now);
          NextHost:=Format(SuiteLang.T('%dT %.2d:%.2d','%dd %.2d:%.2d'),[mins div 1440,(mins mod 1440) div 60,mins mod 60]);
          Exit;
        end;
        NextHost:=SuiteLang.T('Host faellig/gelaufen','host due/done');   { shown unless HostDays/HostTime give a time }
      end
      else begin NextHost:=g.NextHostAt; Exit end;   { e.g. "On Ready" }
    end;
    if (Length(g.HostDays)<>7) or (Length(g.HostTime)<4) then Exit;
    p:=Pos(':',g.HostTime);
    if p=0 then Exit;
    hh:=StrToIntDef(Copy(g.HostTime,1,p-1),-1);
    mm:=StrToIntDef(Copy(g.HostTime,p+1,2),-1);
    if (hh<0) or (hh>23) or (mm<0) or (mm>59) then Exit;
    t:=Now;
    for d:=0 to 7 do
    begin
      cand:=Trunc(t)+d+EncodeTime(hh,mm,0,0);
      if (cand>t) and (g.HostDays[DayOfWeek(cand)] in ['A'..'Z','a'..'z']) then
      begin
        mins:=MinutesBetween(cand,t);
        NextHost:=Format(SuiteLang.T('%dT %.2d:%.2d','%dd %.2d:%.2d'),[mins div 1440,(mins mod 1440) div 60,mins mod 60]);
        Exit;
      end;
    end;
  end;

{ 0.6: after a fetch from planets.nu: take the next host run from VPA64NU.INI
  (c2nu.pl 0.4.12 and later) and enter it as NextHost= in the game's section,
  in local time }
procedure NoteNextHost (n:integer; var g:TGame);
  var f  : TIniFile;
      fn, v : string;
      u  : int64;
  begin
    fn:=IncludeTrailingPathDelimiter(GamePath(g))+'VPA64NU.INI';
    if not FileExists(fn) then Exit;
    f:=TIniFile.Create(fn);
    try
      if not f.ValueExists('GAME','NextHostUnix') then Exit;
      u:=StrToInt64Def(Trim(f.ReadString('GAME','NextHostUnix','0')),0);
      if u>0 then v:=FormatDateTime('yyyy"-"mm"-"dd hh":"nn',UniversalTimeToLocal(UnixToDateTime(u)))
             else v:=Trim(f.ReadString('GAME','TimeToHostShort',''));
    finally
      f.Free;
    end;
    if v='' then Exit;
    g.NextHostAt:=v;
    PutStr(GameSection(n),'NextHost',v);
    WriteLn(T('Naechster Hostlauf laut planets.nu: ','Next host run according to planets.nu: '),v);
  end;

{ run a program and wait; workdir = directory to run in }
{ 0.32: c2nu.pl and c2connect.pl talk to the server, which can take a while.
  Their output is collected, and meanwhile a dot every half second shows
  that something is happening; then the output follows as before. }
function IsNetScript (const exe:string; const args:array of string) : boolean;
  begin
    IsNetScript:=(Length(args)>0) and SameText(ExtractFileExt(args[0]),'.pl');
  end;

function RunDots (const exe:string; const args:array of string) : integer;
  var pr  : TProcess;
      buf : array [0..4095] of char;
      n, i, dots : integer;
      text : string;
      t0  : QWord;
  begin
    text:='';
    pr:=TProcess.Create(nil);
    try
      pr.Executable:=exe;
      for i:=0 to High(args) do pr.Parameters.Add(args[i]);
      pr.Options:=[poUsePipes,poStderrToOutPut];
      pr.ShowWindow:=swoHIDE;
      pr.Execute;
      pr.CloseInput;
      Write(T('Bitte warten, der Server antwortet ','Please wait, the server is answering '));
      t0:=GetTickCount64;
      dots:=0;
      while pr.Running or (pr.Output.NumBytesAvailable>0) do
      begin
        if pr.Output.NumBytesAvailable>0 then
        begin
          n:=pr.Output.Read(buf,SizeOf(buf));
          if n>0 then text:=text+Copy(buf,1,n);
        end
        else Sleep(50);
        if GetTickCount64-t0>=QWord(500*(dots+1)) then
        begin
          inc(dots);
          Write('.');
          if dots mod 60=0 then begin WriteLn; Write('  ') end;
          Flush(Output);
        end;
      end;
      WriteLn(T(' fertig.',' done.'));
      if text<>'' then Write(text);
      if (text<>'') and (text[Length(text)]<>#10) then WriteLn;
      RunDots:=pr.ExitStatus;
    finally
      pr.Free;
    end;
  end;

function Run (const workdir, exe:string; const args:array of string) : integer;
  var old, line : string;
      i : integer;
  begin
    line:=exe;
    for i:=0 to High(args) do line:=line+' '+args[i];
    WriteLn('> [',workdir,'] ',line);
    Run:=0;
    if DryRun then Exit;
    old:=GetCurrentDir;
    try
      if (workdir<>'') and not SetCurrentDir(workdir) then
      begin
        WriteLn(T('FEHLER: Verzeichnis nicht gefunden: ','ERROR: folder not found: '),workdir);
        Run:=-1; Exit;
      end;
      try
        if IsNetScript(exe,args) then Run:=RunDots(exe,args)      { 0.32 }
        else Run:=ExecuteProcess(exe,args);
      except
        on e:Exception do
        begin
          WriteLn(T('FEHLER: ','ERROR: '),exe,T(' laesst sich nicht starten (',' cannot be started ('),e.Message,')');
          Run:=-1;
        end;
      end;
    finally
      SetCurrentDir(old);
      RestoreConsole;            { 0.9 }
    end;
  end;

{ 0.42: VPA64 is started like Run (same console, the suite waits), but the
  suite watches meanwhile how long VPA64 needs for a sign of life (start
  delay): VPA64CON.LOG is created by VPA64 at once (empty); its first line or
  VPA64START.LOG (VPA64's first start phase) counts as the first output.
  After 10 s without output a note is written into the console; the time is
  told after VPA64 ended when it was more than 5 s.  Nothing here waits for
  the program to become idle - the suite only polls two files. }
function FileSizeOf (const fn:string) : Int64;
  var sr : TSearchRec;
  begin
    FileSizeOf:=-1;
    if FindFirst(fn,faAnyFile,sr)=0 then begin FileSizeOf:=sr.Size; FindClose(sr) end;
  end;

function RunVpa (const workdir, exe:string; const args:array of string) : integer;
  var pr : TProcess;
      line, con, slog : string;
      i : integer;
      t0 : QWord;
      el, created, first : Int64;
      warned : boolean;
  begin
    line:=exe;
    for i:=0 to High(args) do line:=line+' '+args[i];
    WriteLn('> [',workdir,'] ',line);
    RunVpa:=0;
    if DryRun then Exit;
    con:=IncludeTrailingPathDelimiter(workdir)+'VPA64CON.LOG';
    slog:=IncludeTrailingPathDelimiter(workdir)+'VPA64START.LOG';
    DeleteFile(con);
    DeleteFile(slog);
    WriteLn(T('VPA64 wird gestartet ...','starting VPA64 ...'));
    created:=-1; first:=-1; warned:=False;
    pr:=TProcess.Create(nil);
    try
      try
        pr.Executable:=exe;
        for i:=0 to High(args) do pr.Parameters.Add(args[i]);
        pr.CurrentDirectory:=workdir;
        pr.Options:=[];                  { same console, no pipes: VPA64 owns the window }
        t0:=GetTickCount64;
        pr.Execute;
        while pr.Running do
        begin
          Sleep(250);
          if first>=0 then Continue;
          el:=Int64(GetTickCount64-t0) div 1000;
          if (created<0) and FileExists(con) then created:=el;
          if FileExists(slog) or (FileSizeOf(con)>0) then first:=el
          else if (el>=10) and not warned then
          begin
            warned:=True;
            WriteLn(T('Windows/Virenscanner prueft das Programm noch ... (Klick ins Fenster kann helfen)',
                      'Windows/virus scanner is still checking the program ... (clicking into the window may help)'));
          end;
        end;
        RunVpa:=pr.ExitStatus;
        if first>5 then
        begin
          Write(T('VPA64 brauchte ','VPA64 took '),first,T(' s bis zur ersten Ausgabe',' s until first output'));
          if (created>=0) and (first-created>5) then
            Write(T(' (das Programm lief schon nach ',' (the program was already running after '),created,' s)');
          WriteLn('.');
        end;
      except
        on e:Exception do
        begin
          WriteLn(T('FEHLER: ','ERROR: '),exe,T(' laesst sich nicht starten (',' cannot be started ('),e.Message,')');
          RunVpa:=-1;
        end;
      end;
    finally
      pr.Free;
      RestoreConsole;
    end;
  end;

{ ------------------------------------------------------------------ actions }

{ zip of the game directory (without ARCH) into <game>\ARCH }
procedure Backup (const g:TGame; const tag:string = '');
  var z   : TZipper;
      sr  : TSearchRec;
      dir, arch, zn : string;
      n   : integer;
  begin
    dir:=IncludeTrailingPathDelimiter(GamePath(g));
    arch:=dir+'ARCH';
    zn:=arch+PathDelim+'zug'+GameTurn(g)+'-'+FormatDateTime('yyyymmdd-hhnnss',Now)+tag+'.zip';   { 0.26: tag }
    WriteLn(T('Sicherung nach ','Backup to '),zn);
    if DryRun then Exit;
    if not DirectoryExists(dir) then begin WriteLn(T('  (Spielverzeichnis fehlt noch)','  (game folder does not exist yet)')); Exit end;
    ForceDirectories(arch);
    z:=TZipper.Create;
    n:=0;
    try
      z.FileName:=zn;
      if FindFirst(dir+'*',faAnyFile and not faDirectory,sr)=0 then
      begin
        repeat
          { BackupKeyFiles=0 keeps the files with the keys of the host account
            out of the backups (for backups that are passed on) }
          if BackupKeyFiles or
             ((LowerCase(sr.Name)<>'c2nu.ini') and (LowerCase(sr.Name)<>'c2nu.bak') and
              (LowerCase(sr.Name)<>'c2connect.ini')) then
          begin
            z.Entries.AddFileEntry(dir+sr.Name,sr.Name);
            Inc(n);
          end;
        until FindNext(sr)<>0;
        FindClose(sr);
      end;
      if n>0 then z.ZipAllFiles;
      if BackupKeyFiles then WriteLn('  ',n,T(' Dateien gesichert (vollstaendig, mit den Zugangsdateien - nicht weitergeben).',' files backed up (complete, with the login files - do not pass on).'))
                        else WriteLn('  ',n,T(' Dateien gesichert (ohne die Zugangsdateien).',' files backed up (without the login files).'));
    except
      on e:Exception do WriteLn(T('  FEHLER bei der Sicherung: ','  ERROR during backup: '),e.Message);
    end;
    z.Free;
  end;

{ 0.24: public profiles of the players (c2nu.pl 0.4.32 'players') for the
  diplomacy screen of VPA64 (Alt-D, P).  Fetched once by itself, when the
  file is missing; [I] fetches them again. }
procedure FetchPlayers (const g:TGame; force:boolean);
  var gd : string;
  begin
    if g.Host<>'NU' then begin if force then WriteLn(T('Spielerprofile gibt es nur bei planets.nu.','Player profiles exist only on planets.nu.')); Exit end;
    gd:=IncludeTrailingPathDelimiter(GamePath(g));
    if not force and FileExists(gd+'VPA64PLAYERS.INI') then Exit;
    if not FileExists(gd+'c2rst.txt') then
    begin
      if force then WriteLn(T('Noch kein Zug geholt - erst mit [H] holen.','No turn fetched yet - fetch one with [H] first.'));
      Exit;
    end;
    WriteLn(T('Hole die Spielerprofile von planets.nu ...','Fetching the player profiles from planets.nu ...'));
    if Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'players'])<>0 then
      WriteLn(T('HINWEIS: Die Spielerprofile liessen sich nicht holen - mit [I] nochmal versuchen.','NOTE: The player profiles could not be fetched - try again with [I].'));
  end;

function RunCapture (const workdir, exe:string; const args:array of string; out text:string) : boolean; forward;

{ 0.41: PlanetsCentral wants the game's path on the server (e.g. u/quapla/northstar20),
  as "c2connect.pl list" shows it.  HostId may hold the game number or the name: then
  the path is looked up once and stored as HostId.  '' = not found }
function PccPath (n:integer; var g:TGame) : string;
  var text, l, nr, p, rest, id : string;
      sl : TStringList;
      i, k : integer;
  begin
    PccPath:='';
    id:=Trim(g.HostId);
    if Pos('/',id)>0 then begin PccPath:=id; Exit end;
    WriteLn(T('Suche den Spielpfad bei PlanetsCentral ...','Looking up the game path at PlanetsCentral ...'));
    if not RunCapture(GamePath(g),ExePath(Perl),[AbsPath(C2connect),'list'],text) then text:='';
    WriteLn(text);
    sl:=TStringList.Create;
    try
      sl.Text:=text;
      for i:=0 to sl.Count-1 do
      begin
        l:=Trim(sl[i]);
        if (l='') or (Copy(l,1,5)='Game ') or (Copy(l,1,3)='---') then Continue;
        nr:=''; p:='';
        k:=Pos(' ',l);
        if (k>0) and (StrToIntDef(Copy(l,1,k-1),-1)>=0) then
        begin
          nr:=Copy(l,1,k-1); rest:=Trim(Copy(l,k+1,MaxInt));
        end
        else rest:=l;
        k:=Pos(' ',rest);
        if k>0 then begin p:=Copy(rest,1,k-1); rest:=Trim(Copy(rest,k+1,MaxInt)) end
               else begin p:=rest; rest:='' end;
        if Pos('/',p)=0 then Continue;
        if (id='') or (nr=id) or SameText(ExtractFileName(StringReplace(p,'/','\',[rfReplaceAll])),id)
           or AnsiStartsText(id,rest) then
        begin
          g.HostId:=p;
          SaveGame(n,g);
          WriteLn(T('Spielpfad bei PlanetsCentral: ','Game path at PlanetsCentral: '),p,T(' (gespeichert)',' (stored)'));
          PccPath:=p;
          Exit;
        end;
      end;
    finally
      sl.Free;
    end;
    WriteLn(T('FEHLER: Spielpfad bei PlanetsCentral nicht gefunden fuer "','ERROR: game path at PlanetsCentral not found for "'),id,
            T('". Bitte im Spielmenue [E] den Pfad aus der Liste oben als Spielnummer eintragen (z. B. u/name/spiel).',
              '". Please enter the path from the list above as game number in the game menu [E] (e.g. u/name/game).'));
  end;

function Fetch (n:integer; var g:TGame) : boolean;
  var gd, src, before, path, text, inb : string;
      rc : integer;
  begin
    Fetch:=False;
    gd:=GamePath(g);
    before:=GameTurn(g);
    if not DryRun then ForceDirectories(gd);
    if BackupBeforeFetch then Backup(g);
    if g.Host='NU' then
      rc:=Run(gd,ExePath(Perl),[AbsPath(C2nu),'--dropmines=0','unpack',g.HostId])
    else if g.Host='PCC' then
    begin
      path:=PccPath(n,g);                { 0.41: the server path, not the game's name }
      if path='' then Exit;
      rc:=1;
      if RunCapture(gd,ExePath(Perl),[AbsPath(C2connect),'rst',path,IntToStr(g.Player)],text) then rc:=0;
      WriteLn(text);
      if Pos('Result downloaded successfully',text)=0 then rc:=1;
      WriteLn(T('Die RST-Datei packt VPA64 beim Start selbst aus.','VPA64 unpacks the RST file itself when it starts.'));
    end
    else begin                          { FILE: RST from the inbox folder }
      inb:=g.Inbox; if inb='' then inb:='Up-Down';     { 0.41: like VGAPSUIT.BAT, created when missing }
      if not DryRun then ForceDirectories(AbsPath(inb));
      src:=IncludeTrailingPathDelimiter(AbsPath(inb))+g.RstFile;
      WriteLn(T('Kopiere ','Copying '),src,T(' nach ',' to '),gd);
      rc:=0;
      if not DryRun then
      begin
        if not FileExists(src) then begin WriteLn(T('FEHLER: ','ERROR: '),src,T(' nicht gefunden',' not found')); rc:=-1 end
        else if not RenameFile(src,IncludeTrailingPathDelimiter(gd)+ExtractFileName(src)) then
          begin WriteLn(T('FEHLER: Datei laesst sich nicht verschieben','ERROR: file cannot be moved')); rc:=-1 end;
      end;
      if LowerCase(ExtractFileExt(g.RstFile))<>'.rst' then
        WriteLn(T('Hinweis: gepackte Ergebnisse (ZIP) bitte vorher auspacken - noch nicht eingebaut.','Note: please unpack zipped results (ZIP) first - not built in yet.'));
    end;
    if rc<>0 then begin WriteLn(T('Holen fehlgeschlagen (Code ','Fetch failed (code '),rc,').'); Exit end;
    SetStatus(n,g,'geholt');
    if (g.Host='NU') and not DryRun then
    begin
      NoteNextHost(n,g);
      { 0.9: say clearly whether the server delivered a new turn }
      if (before<>'-') and (GameTurn(g)=before) then
        WriteLn(T('HINWEIS: Der Server hat wieder Zug ','NOTE: The server delivered turn '),before,T(' geliefert - der Host ist noch nicht gelaufen.',' again - the host has not run yet.'))
      else WriteLn(T('Zug ','Turn '),GameTurn(g),T(' geholt.',' fetched.'));
      FetchPlayers(g,False);             { 0.24: once, when VPA64PLAYERS.INI is missing }
    end;
    Fetch:=True;
  end;

{ 0.13: VPA64NU.INI of a planets.nu game is written by c2nu.pl when the turn is
  fetched.  After an update of VPA64 and c2nu.pl an older file lacks what the
  new version needs (the star map since VPA64 4.1.1).  c2nu.pl 0.4.16 can write
  the file again from the saved result without touching the orders. }
procedure RefreshNuIni (const g:TGame);
  var sl  : TStringList;
      ini : string;
      old : boolean;
  begin
    if g.Host<>'NU' then Exit;
    if not FileExists(IncludeTrailingPathDelimiter(GamePath(g))+'c2rst.txt') then Exit;
    ini:=IncludeTrailingPathDelimiter(GamePath(g))+'VPA64NU.INI';
    old:=True;
    if FileExists(ini) then
    begin
      sl:=TStringList.Create;
      try
        try
          sl.LoadFromFile(ini);
          old:=(Pos('[VCRS]',UpperCase(sl.Text))=0) or      { 0.16: written by c2nu.pl 0.4.19 and later }
               (Pos('[HULLSPECIAL]',UpperCase(sl.Text))=0) or   { 0.21: c2nu.pl 0.4.29, notes of the hull abilities }
               (Pos('[RACEHULLS]',UpperCase(sl.Text))=0) or   { 0.22: c2nu.pl 0.4.30, all hulls of every race }
               (Pos('NUINIFORMAT = 32',UpperCase(sl.Text))=0); { 0.23: c2nu.pl 0.4.31, cloaking in the notes; 0.38: 32 (game status) }
        except
          old:=True;
        end;
      finally
        sl.Free;
      end;
    end;
    if not old then Exit;
    WriteLn(T('VPA64NU.INI ist aelter als diese Version - sie wird aus dem gespeicherten Zug neu geschrieben.','VPA64NU.INI is older than this version - it is written again from the saved turn.'));
    if Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'nuini'])<>0 then
      WriteLn(T('HINWEIS: Das hat nicht geklappt. Sternkarte und Wurmloecher erscheinen erst nach dem naechsten Abholen.','NOTE: That did not work. Star map and wormholes appear after the next fetch.'));
  end;

procedure MarkSeen (n:integer; const g:TGame); forward;      { 0.19 }

{ 0.20: the turn was marked done ([T]) - also before a change in VPA64 }
function WasReady (const g:TGame) : boolean;
  begin
    WasReady:=(g.Status='fertig') or (g.Status='hostlauf') or (g.Status='geaendert-fertig');
  end;

function LocalTurn (const g:TGame) : integer; forward;

{ 0.45: "info --brief" also says which players are marked done.  When the own
  turn lies on planets.nu as done, it counts as done here too - also when it
  was marked in the browser or fetched again since.  Never the other way round.
  True = the server has the turn of this folder as done. }
function SyncReady (n:integer; var g:TGame; const info:string) : boolean;
  var L    : TStringList;
      i, turn : integer;
      line, mine : string;
      ready : boolean;
  begin
    SyncReady:=False;
    turn:=0; ready:=False;
    mine:='info.ready.'+IntToStr(g.Player)+'=';
    L:=TStringList.Create;
    try
      L.Text:=info;
      for i:=0 to L.Count-1 do
      begin
        line:=Trim(L[i]);
        if Copy(line,1,10)='info.turn=' then turn:=StrToIntDef(Copy(line,11,20),0)
        else if Copy(line,1,Length(mine))=mine then ready:=Copy(line,Length(mine)+1,5)='1';
      end;
    finally
      L.Free;
    end;
    if not ready or (turn<=0) or (turn<>LocalTurn(g)) then Exit;
    if not WasReady(g) then
      if g.Status='geaendert' then SetStatus(n,g,'geaendert-fertig') else SetStatus(n,g,'fertig');
    SyncReady:=True;
  end;

{ 0.45: before an upload: does planets.nu have this turn as done already? }
procedure AskReady (n:integer; var g:TGame);
  var txt : string;
  begin
    if g.HostId='' then Exit;
    RunCapture(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'info',g.HostId,'--brief'],txt);
    WriteLn;
    if Pos('info.turn=',txt)=0 then
      WriteLn(T('Ob der Zug schon fertig gemeldet war, liess sich nicht fragen.','Could not ask whether the turn was marked done already.'))
    else if SyncReady(n,g,txt) then
      WriteLn(T('Der Zug war auf planets.nu schon fertig gemeldet und bleibt es.','The turn was marked done on planets.nu already and stays so.'));
  end;

{ 0.20: say what is still to do after VPA64 ran on its own ([V]) }
procedure PlayHint (const g:TGame);
  begin
    if g.Status='geaendert-fertig' then
      WriteLn(T('HINWEIS: Die Aenderungen sind noch nicht auf dem Server - mit [U] hochladen.','NOTE: The changes are not on the server yet - upload them with [U].'),sLineBreak,
              T('         Der Zug war schon fertig gemeldet; nach dem Hochladen meldet die Suite ihn wieder fertig.',
                '      The turn was already marked done; after the upload the suite marks it done again.'))
    else if g.Status='geaendert' then
      WriteLn(T('HINWEIS: Die Aenderungen sind noch nicht auf dem Server - mit [U] hochladen','NOTE: The changes are not on the server yet - upload them with [U]'),
              IfThen(g.Host='NU',T(', dann mit [T] fertig melden.',', then mark the turn done with [T].'),'.'));
  end;

function Play (n:integer; var g:TGame) : boolean;
  var args : array of string;
      opt  : TStringList;
      i, rc : integer;
      vdir, gd : string;
  begin
    RefreshNuIni(g);
    MarkSeen(n,g);                         { 0.19: the messages can be read in VPA64 now }
    vdir:=ExtractFilePath(AbsPath(Vpa64));
    { VPA64 keeps the game directory in a short string: give it relative to its own folder }
    gd:=ExtractRelativePath(vdir,IncludeTrailingPathDelimiter(GamePath(g)));
    gd:=ExcludeTrailingPathDelimiter(gd);
    opt:=TStringList.Create;
    try
      opt.Delimiter:=' ';
      opt.DelimitedText:=VpaOptions;
      SetLength(args,opt.Count+2);
      args[0]:=IntToStr(g.Player);
      args[1]:=gd;
      for i:=0 to opt.Count-1 do args[i+2]:=opt[i];
      rc:=RunVpa(ExcludeTrailingPathDelimiter(vdir),AbsPath(Vpa64),args);     { 0.42 }
    finally
      opt.Free;
    end;
    Play:=rc=0;
    LastPlayOk:=rc=0;
    if rc<>0 then begin WriteLn(T('VPA64 wurde mit Code ','VPA64 ended with code '),rc,T(' beendet.','.')); Exit end;
    { 0.20: what VPA64 changed is not on the server yet.  A turn that was
      marked done stays marked after the upload ([U] does that again). }
    if WasReady(g) then SetStatus(n,g,'geaendert-fertig') else SetStatus(n,g,'geaendert');
  end;

procedure CopyFileSimple (const src,dst:string);
  var a,b : TFileStream;
  begin
    a:=TFileStream.Create(src,fmOpenRead or fmShareDenyNone);
    try
      b:=TFileStream.Create(dst,fmCreate);
      try b.CopyFrom(a,0); finally b.Free; end;
    finally a.Free; end;
  end;

{ 0.42: the turn checker of PCC2ng (c2check, PCC II licence) before a
  THost/PHost/PlanetsCentral turn goes out: tools\c2check.exe -r <player>
  <game folder> <tools\specs>.  Only when the checker is there and the game
  folder has the TRN and its RST (planets.nu turns are no TRN files).
  Returns False only when errors were found and the player says no. }
function CheckTurn (const g:TGame) : boolean;
  var exe, gd, specs, text, ans : string;
      ok : boolean;
  begin
    CheckTurn:=True;
    exe:=BaseDir+'tools'+PathDelim+'c2check.exe';
    gd:=IncludeTrailingPathDelimiter(GamePath(g));
    if DryRun or not FileExists(exe) then Exit;
    if not FileExists(gd+'PLAYER'+IntToStr(g.Player)+'.TRN') or not FileExists(gd+'player'+IntToStr(g.Player)+'.rst') then
    begin
      WriteLn(T('Zugpruefung uebersprungen (keine RST/TRN im Spielordner).','Turn check skipped (no RST/TRN in the game folder).'));
      Exit;
    end;
    specs:=BaseDir+'tools'+PathDelim+'specs';
    Write(T('Pruefe den Zug (c2check) ','Checking the turn (c2check) '));
    if DirectoryExists(specs) then ok:=RunCapture(gd,exe,['-r',IntToStr(g.Player),ExcludeTrailingPathDelimiter(gd),specs],text)
    else ok:=RunCapture(gd,exe,['-r',IntToStr(g.Player),ExcludeTrailingPathDelimiter(gd)],text);
    WriteLn;
    Write(text);
    if (text<>'') and (text[Length(text)]<>#10) then WriteLn;
    if ok then begin WriteLn(T('Zugpruefung: keine Fehler gefunden.','Turn check: no errors found.')); Exit end;
    if (Pos('Check aborted',text)>0) or (Pos('cannot handle',text)>0) then
    begin
      WriteLn(T('Zugpruefung: c2check kann dieses Spiel nicht pruefen (z. B. erweiterte Schiffsliste) - der Zug wird ungeprueft hochgeladen.',
                'Turn check: c2check cannot check this game (e.g. an extended ship list) - the turn is uploaded unchecked.'));
      Exit;
    end;
    WriteLn(T('Zugpruefung: c2check meldet Fehler - Einzelheiten oben und in ','Turn check: c2check reports errors - details above and in '),gd,'check.log');
    ans:=UpperCase(Trim(Ask(T('Trotzdem hochladen? [J/N] ','Upload anyway? [Y/N] '))));
    CheckTurn:=(ans='J') or (ans='Y');
    if not CheckTurn then WriteLn(T('Nicht hochgeladen - erst in VPA64 nachsehen.','Not uploaded - have a look in VPA64 first.'));
  end;

function Upload (n:integer; var g:TGame) : boolean;
  var gd, trn, dst : string;
      rc : integer;
  begin
    gd:=GamePath(g);
    if (g.Host<>'NU') and not CheckTurn(g) then begin Upload:=False; Exit end;     { 0.42 }
    { 0.45: was the turn marked done before (also in the browser)?  Then it stays done }
    if (g.Host='NU') and not DryRun and not WasReady(g) then AskReady(n,g);
    if g.Host='NU' then rc:=Run(gd,ExePath(Perl),[AbsPath(C2nu),'maketurn'])
    else if g.Host='PCC' then rc:=Run(gd,ExePath(Perl),[AbsPath(C2connect),'trn',IntToStr(g.Player)])
    else begin
      trn:=IncludeTrailingPathDelimiter(gd)+'PLAYER'+IntToStr(g.Player)+'.TRN';
      if g.Outbox='' then dst:=IncludeTrailingPathDelimiter(AbsPath('Up-Down'))+'player'+IntToStr(g.Player)+'.trn'   { 0.41 }
      else dst:=IncludeTrailingPathDelimiter(AbsPath(g.Outbox))+'player'+IntToStr(g.Player)+'.trn';
      WriteLn(T('Kopiere ','Copying '),trn,T(' nach ',' to '),dst);
      rc:=0;
      if not DryRun then
      begin
        if not FileExists(trn) then begin WriteLn(T('FEHLER: keine TRN-Datei - erst mit VPA64 spielen und speichern','ERROR: no TRN file - play and save with VPA64 first')); rc:=-1 end
        else begin
          ForceDirectories(ExtractFileDir(dst));   { 0.41 }
          CopyFileSimple(trn,dst);
        end;
      end;
    end;
    Upload:=rc=0;
    if rc<>0 then begin WriteLn(T('Hochladen fehlgeschlagen (Code ','Upload failed (code '),rc,').'); Exit end;
    if g.Host<>'NU' then begin SetStatus(n,g,'gesendet'); Exit end;
    { 0.20: planets.nu - a turn that was marked done is marked again }
    if WasReady(g) then
    begin
      if Run(gd,ExePath(Perl),[AbsPath(C2nu),'ready'])=0 then
      begin
        SetStatus(n,g,'fertig');
        WriteLn(T('Hochgeladen und wieder fertig gemeldet.','Uploaded and marked done again.'));
      end
      else begin
        SetStatus(n,g,'gespielt');
        WriteLn(T('Hochgeladen, aber das Fertigmelden ging nicht - mit [T] nochmal.','Uploaded, but marking it done failed - try again with [T].'));
      end;
    end
    else begin
      SetStatus(n,g,'gespielt');
      WriteLn(T('Hochgeladen. Mit [T] fertig melden.','Uploaded. Mark the turn done with [T].'));
    end;
  end;

procedure ServerList (const g:TGame);
  begin
    if g.Host='NU' then Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'list'])
    else if g.Host='PCC' then Run(GamePath(g),ExePath(Perl),[AbsPath(C2connect),'list'])
    else WriteLn(T('Dieses Spiel hat keinen Server.','This game has no server.'));
  end;

{ ------------------------------------------------------------------ menus }

{ ---------------------------------------------- 0.15: is a new turn there? }

{ run a program without showing it and return what it printed }
function RunCapture (const workdir, exe:string; const args:array of string; out text:string) : boolean;
  var pr  : TProcess;
      buf : array [0..4095] of char;
      n,i : integer;
      t0  : QWord;
      dots : integer;
  begin
    RunCapture:=False; text:='';
    dots:=0;
    pr:=TProcess.Create(nil);
    try
      try
        pr.Executable:=exe;
        for i:=0 to High(args) do pr.Parameters.Add(args[i]);
        if workdir<>'' then pr.CurrentDirectory:=workdir;
        pr.Options:=[poUsePipes,poStderrToOutPut,poNoConsole];
        pr.Execute;
        t0:=GetTickCount64;
        while pr.Running or (pr.Output.NumBytesAvailable>0) do
        begin
          if pr.Output.NumBytesAvailable>0 then
          begin
            n:=pr.Output.Read(buf,SizeOf(buf));
            if n>0 then text:=text+Copy(buf,1,n);
          end
          else begin
            Sleep(50);
            if GetTickCount64-t0>60000 then begin pr.Terminate(1); Break end;   { the server does not answer }
          end;
          { 0.32: a dot every half second while the server is asked }
          if GetTickCount64-t0>=QWord(500*(dots+1)) then begin inc(dots); Write('.'); Flush(Output) end;
        end;
        RunCapture:=(pr.ExitStatus=0);
      except
        on e:Exception do text:=e.Message;
      end;
    finally
      pr.Free;
    end;
  end;

function LocalTurn (const g:TGame) : integer;
  begin
    LocalTurn:=StrToIntDef(Trim(GameTurn(g)),0);
  end;

function NewTurnThere (n:integer; const g:TGame) : boolean;
  begin
    NewTurnThere:=(n>=1) and (n<=200) and (SrvTurn[n]>0) and (SrvTurn[n]>LocalTurn(g));
  end;

{ ask planets.nu for the turn number of one game (c2nu.pl info --brief, 0.4.18) }
{ 0.19: VPA64CHAT.SEEN in the game directory holds the number of the newest
  message the player has had the chance to read (written when VPA64 starts) }
function SeenFile (const g:TGame) : string;
  begin
    SeenFile:=IncludeTrailingPathDelimiter(GamePath(g))+'VPA64CHAT.SEEN';
  end;

function SeenMsg (const g:TGame) : int64;
  var t : text;
      s : string;
  begin
    SeenMsg:=0;
    if not FileExists(SeenFile(g)) then Exit;
    Assign(t,SeenFile(g)); {$I-} Reset(t); {$I+}
    if IOResult<>0 then Exit;
    {$I-} ReadLn(t,s); {$I+}
    if IOResult<>0 then s:='';
    Close(t);
    SeenMsg:=StrToInt64Def(Trim(s),0);
  end;

procedure MarkSeen (n:integer; const g:TGame);
  var t : text;
  begin
    if (n<1) or (n>200) or (SrvMsg[n]<=0) then Exit;
    Assign(t,SeenFile(g)); {$I-} Rewrite(t); {$I+}
    if IOResult<>0 then Exit;
    WriteLn(t,SrvMsg[n]);
    Close(t);
  end;

procedure CheckGame (n:integer; var g:TGame);
  var txt, line : string;
      L : TStringList;
      i : integer;
  begin
    if (n<1) or (n>200) or (g.Host<>'NU') or (g.HostId='') then Exit;
    if not DirectoryExists(GamePath(g)) then Exit;
    if not FileExists(IncludeTrailingPathDelimiter(GamePath(g))+'c2nu.ini') then Exit;   { never logged in here }
    RunCapture(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'info',g.HostId,'--brief'],txt);
    if Pos('info.turn=',txt)=0 then          { 0.44: say it instead of leaving silently }
    begin
      SrvErr[n]:=T('keine Antwort','no answer');
      L:=TStringList.Create;
      try
        L.Text:=txt;
        for i:=0 to L.Count-1 do if Trim(L[i])<>'' then SrvErr[n]:=Trim(L[i]);
      finally
        L.Free;
      end;
      Exit;
    end;
    SrvErr[n]:='';
    SyncReady(n,g,txt);                      { 0.45 }
    L:=TStringList.Create;
    try
      L.Text:=txt;
      for i:=0 to L.Count-1 do
      begin
        line:=Trim(L[i]);
        if Copy(line,1,10)='info.turn=' then SrvTurn[n]:=StrToIntDef(Copy(line,11,20),0)
        else if Copy(line,1,16)='info.timetohost=' then SrvText[n]:=Copy(line,17,40);
      end;
      { 0.19: messages of the players.  "activity" also refreshes VPA64CHAT.TXT,
        so VPA64 (Alt-D, Enter) shows them without fetching the turn again. }
      if RunCapture(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'activity'],txt) then
      begin
        L.Text:=txt;
        for i:=0 to L.Count-1 do
        begin
          line:=Trim(L[i]);
          if Copy(line,1,15)='activity.maxid=' then SrvMsg[n]:=StrToInt64Def(Copy(line,16,20),0);
        end;
        if (SrvMsg[n]>0) and not FileExists(SeenFile(g)) then MarkSeen(n,g);   { first look: nothing is new }
      end;
    finally
      L.Free;
    end;
  end;

function NewMsgThere (n:integer; const g:TGame) : boolean;
  begin
    NewMsgThere:=(n>=1) and (n<=200) and (SrvMsg[n]>0) and (SrvMsg[n]>SeenMsg(g));
  end;

{ 0.21: the settings of VPA64 - before in VPA64 with Ctrl-O, Ctrl-U, Ctrl-W }
{ 0.32: +/- in the guide or the editor changed the text size: keep it }
procedure KeepFontSize;
  begin
    if ConFontH<>Ini.ReadInteger('Global','FontSize',0) then PutInt('Global','FontSize',ConFontH);
  end;

{ 0.31: the settings editor of the suite with the help from help\<cat>;
  X there, or no console screen, opens the external editor as before }
procedure EditFile (const fn, cat, section:string);
  var r : integer;
  begin
    if DryRun then begin WriteLn('> ',fn); Exit end;
    r:=EditSettings(fn,BaseDir+'help'+PathDelim+cat,section,'');
    KeepFontSize;
    if r<>0 then Run('',ExePath(Editor),[fn]);
    if SameText(ExtractFileName(fn),IniName) then
    begin
      Ini.Free; Ini:=TIniFile.Create(BaseDir+IniName); Ini.CacheUpdates:=True; LoadGlobal;
    end;
  end;

{ 0.31: the guide - LIESMICH.md (German) or README.md (English) - on a
  screen of its own }
procedure ShowGuide;
  var de, en : string;
  begin
    de:=BaseDir+'LIESMICH.md';
    en:=BaseDir+'README.md';
    if IsEN then
    begin
      if not ViewMarkdown(en,de,'VPA64 Suite '+SuiteVersion+' - README') then
        WriteLn('README: ',en);
    end
    else if not ViewMarkdown(de,en,'VPA64 Suite '+SuiteVersion+' - LIESMICH') then
      WriteLn('LIESMICH: ',de);
    KeepFontSize;
  end;

procedure EditVpaIni (const g:TGame);
  var c, f, d : string;
  begin
    d:=IncludeTrailingPathDelimiter(GamePath(g));
    WriteLn(T('[1] VPA64.INI            Einstellungen von VPA64 (fuer alle Spiele)',
              '[1] VPA64.INI            settings of VPA64 (for all games)'));
    WriteLn(T('[2] VPA64ADDON.INI       Zusaetze in diesem Spiel',
              '[2] VPA64ADDON.INI       add-ons in this game'));
    WriteLn('[3] VPA64CM',g.Player,T('.INI         Liste der haeufigen Fehler (Umschalt-F11) in diesem Spiel',
                                   '.INI         list of common mistakes (Shift-F11) in this game'));
    c:=Ask(T('Welche Datei? ','Which file? '));
    if c='1' then f:=ExtractFilePath(ExePath(Vpa64))+'VPA64.INI'
    else if c='2' then f:=d+'VPA64ADDON.INI'
    else if c='3' then f:=d+'VPA64CM'+IntToStr(g.Player)+'.INI'
    else Exit;
    { 0.42: a missing file is no longer refused with "VPA64 creates it on its
      first start" (wrong: VPA64 writes VPA64CM<n>.INI and VPA64ADDON.INI only
      when they are saved in VPA64 itself, VPA64.INI never).  The editor shows
      the defaults and creates the file when it is saved. }
    if not FileExists(f) then
      WriteLn(f,T(' gibt es noch nicht - der Editor zeigt die Vorgaben, Speichern (S) legt die Datei an.',
                  ' does not exist yet - the editor shows the defaults, saving (S) creates the file.'));
    if c='1' then EditFile(f,'VPA64.INI.cat','')                       { 0.31 }
    else if c='2' then EditFile(f,'VPA64ADDON.INI.cat','')
    else EditFile(f,'VPA64CM.INI.cat','');
  end;

{ 0.20: Kecupo's Planets VCR Sim next to the Suite - offered as [K] when it is
  there.  In its repository it is called "Planets VCR Sim.exe" (it needs the
  .pck of the same name beside it); "Planets.VCR.Sim.exe" works as well. }
function VcrSim : string;
  begin
    VcrSim:=BaseDir+'Planets VCR Sim.exe';
    if not FileExists(VcrSim) then VcrSim:=BaseDir+'Planets.VCR.Sim.exe';
  end;

procedure StartVcrSim (const g:TGame);
  var pr : TProcess;
      rst : string;
  begin
    { the simulator reads the planets.nu turn ({"rst": ...}) given behind "--":
      the battles of the turn and the weapon and hull data of the game.
      c2nu.pl keeps exactly that as c2rst.txt.  Without it the simulator starts
      with its own standard data. }
    rst:=IncludeTrailingPathDelimiter(GamePath(g))+'c2rst.txt';
    if (g.Host='NU') and FileExists(rst) then
      WriteLn('> [',GamePath(g),'] ',VcrSim,' -- --turn-file=',rst)
    else begin
      rst:='';
      WriteLn('> [',GamePath(g),'] ',VcrSim);
      if g.Host='NU' then WriteLn(T('(noch kein Zug geholt - der Simulator startet ohne die Kaempfe dieses Spiels)','(no turn fetched yet - the simulator starts without the battles of this game)'))
      else WriteLn(T('(nur bei planets.nu bekommt der Simulator die Kaempfe des Zugs)','(the simulator gets the battles of the turn only for planets.nu)'));
    end;
    if DryRun then Exit;
    pr:=TProcess.Create(nil);
    try
      pr.Executable:=VcrSim;
      if rst<>'' then
      begin
        pr.Parameters.Add('--');
        pr.Parameters.Add('--turn-file='+rst);
      end;
      pr.CurrentDirectory:=GamePath(g);
      pr.Options:=[];                    { runs on its own, the Suite goes on }
      try
        pr.Execute;
        WriteLn(T('Kampfsimulator gestartet.','Combat simulator started.'));
      except
        on e:Exception do WriteLn(T('FEHLER: ','ERROR: '),VcrSim,T(' laesst sich nicht starten (',' cannot be started ('),e.Message,')');
      end;
    finally
      pr.Free;
    end;
  end;

{ 0.20: [M] shows the messages of the players from VPA64CHAT.TXT (written by
  c2nu.pl when fetching and on every look at the server), so VPA64 need not
  be started for them.  Lines: id, turn, date, direction, race, text - tab
  separated; direction I = to us, O = from us, P = to everybody; ids that
  begin with "m" are notes of the diplomatic council.  New ones (id above the
  number in VPA64CHAT.SEEN) are marked; afterwards they count as read. }
function RaceShort (const g:TGame; r:integer) : string;
  var f : file;
      buf : array [0..19] of char;
      i, got : integer;
      s : string;
  begin
    RaceShort:=T('Spieler ','Player ')+IntToStr(r);
    if (r<1) or (r>11) then begin if r=0 then RaceShort:='Host'; Exit end;
    Assign(f,IncludeTrailingPathDelimiter(GamePath(g))+'RACE.NM');
    FileMode:=0;
    {$I-} Reset(f,1); {$I+}
    if IOResult<>0 then Exit;
    {$I-} Seek(f,11*30+(r-1)*20); BlockRead(f,buf,20,got); {$I+}
    Close(f);
    if (IOResult<>0) or (got<>20) then Exit;
    s:='';
    for i:=0 to 19 do if buf[i]>=' ' then s:=s+buf[i];
    s:=Trim(s);
    if s<>'' then RaceShort:=s+' ('+IntToStr(r)+')';
  end;

procedure ShowMessages (n:integer; const g:TGame);
  var L, F : TStringList;
      i, j, k, shown, newc, r : integer;
      seen, id : int64;
      line, head, txt, part, all : string;
      isnew, onlynew : boolean;
{$ifdef windows}
      h : THandle;
      info : TConsoleScreenBufferInfo;
      con : boolean;
{$endif}
  begin
    line:=IncludeTrailingPathDelimiter(GamePath(g))+'VPA64CHAT.TXT';
    if not FileExists(line) then
    begin
      WriteLn(T('Noch keine Nachrichten gespeichert (VPA64CHAT.TXT fehlt) - erst den Zug holen.','No messages stored yet (VPA64CHAT.TXT is missing) - fetch the turn first.'));
      Exit;
    end;
    seen:=SeenMsg(g);
    L:=TStringList.Create;
    F:=TStringList.Create;
    try
      L.LoadFromFile(line);
      newc:=0;
      for i:=0 to L.Count-1 do
      begin
        F.Clear; F.Delimiter:=#9; F.StrictDelimiter:=True; F.DelimitedText:=L[i];
        if (F.Count>=6) and (F[0]<>'') and (F[0][1] in ['0'..'9']) and (StrToInt64Def(F[0],0)>seen) then inc(newc);
      end;
      all:=UpperCase(Ask(IfThen(newc>0,IntToStr(newc)+T(' neue Nachricht(en). ',' new message(s). '),'')+
                         T('[Enter] nur neue und die letzten 15, [A] alle, [D] ohne Diplomatie-Meldungen: ',
                           '[Enter] new ones and the last 15, [A] all, [D] without diplomacy notes: ')));
      onlynew:=(all='') ;
{$ifdef windows}
      h:=GetStdHandle(STD_OUTPUT_HANDLE);
      con:=GetConsoleScreenBufferInfo(h,info);
{$endif}
      WriteLn;
      shown:=0;
      for i:=0 to L.Count-1 do
      begin
        F.Clear; F.Delimiter:=#9; F.StrictDelimiter:=True; F.DelimitedText:=L[i];
        if F.Count<6 then Continue;
        txt:=F[5];
        for j:=6 to F.Count-1 do txt:=txt+' '+F[j];
        isnew:=(F[0]<>'') and (F[0][1] in ['0'..'9']) and (StrToInt64Def(F[0],0)>seen);
        if (all='D') and (Copy(F[0],1,1)='m') then Continue;
        if onlynew and not isnew and (i<L.Count-15) then Continue;
        r:=StrToIntDef(F[4],0);
        if F[3]='O' then head:=T('an ','to ')+RaceShort(g,r)
        else if F[3]='P' then head:=RaceShort(g,r)+T(' an alle',' to all')
        else head:=IfThen(Copy(F[0],1,1)='m',T('Diplomatie','Diplomacy'),RaceShort(g,r));
        head:=T('Zug ','Turn ')+F[1]+IfThen(F[2]<>'',' '+F[2],'')+'  '+head;
{$ifdef windows}
        if con then
          if isnew then SetConsoleTextAttribute(h,FOREGROUND_GREEN or FOREGROUND_RED or FOREGROUND_INTENSITY)
          else if F[3]='O' then SetConsoleTextAttribute(h,FOREGROUND_BLUE or FOREGROUND_GREEN or FOREGROUND_INTENSITY);
{$endif}
        WriteLn(IfThen(isnew,T('NEU ','NEW '),'    ')+head);
{$ifdef windows}
        if con then SetConsoleTextAttribute(h,info.wAttributes);
{$endif}
        { the text, broken at blanks into lines of at most 74 characters }
        while txt<>'' do
        begin
          if Length(txt)<=74 then begin part:=txt; txt:='' end
          else begin
            k:=74;
            while (k>30) and (txt[k]<>' ') do dec(k);
            part:=Copy(txt,1,k); Delete(txt,1,k);
          end;
          WriteLn('    ',Trim(part));
          txt:=Trim(txt);
        end;
        inc(shown);
      end;
      if shown=0 then WriteLn(T('Keine Nachrichten.','No messages.'));
      id:=0;
      for i:=0 to L.Count-1 do
      begin
        F.Clear; F.Delimiter:=#9; F.StrictDelimiter:=True; F.DelimitedText:=L[i];
        if (F.Count>=1) and (F[0]<>'') and (F[0][1] in ['0'..'9']) and (StrToInt64Def(F[0],0)>id) then id:=StrToInt64Def(F[0],0);
      end;
    finally
      F.Free;
      L.Free;
    end;
    { everything shown is read now }
    if (n>=1) and (n<=200) and (id>SrvMsg[n]) then SrvMsg[n]:=id;
    MarkSeen(n,g);
    WriteLn;
    WriteLn(T('Antworten: in VPA64 mit Alt-D, dann Enter auf dem Spieler.','To reply: in VPA64 press Alt-D, then Enter on the player.'));
  end;

{ 0.28: the new messages of a game, short, below the list of games - read
  without starting VPA64; they stay "new" until [M] or VPA64 }
procedure PrintNewMessages (n:integer; const g:TGame);
  var L, F : TStringList;
      i, j, r, cnt : integer;
      seen : int64;
      fn, head, txt : string;
  begin
    fn:=IncludeTrailingPathDelimiter(GamePath(g))+'VPA64CHAT.TXT';
    if not FileExists(fn) then Exit;
    seen:=SeenMsg(g);
    L:=TStringList.Create;
    F:=TStringList.Create;
    try
      L.LoadFromFile(fn);
      cnt:=0;
      for i:=0 to L.Count-1 do
      begin
        F.Clear; F.Delimiter:=#9; F.StrictDelimiter:=True; F.DelimitedText:=L[i];
        if (F.Count<6) or (F[0]='') or not (F[0][1] in ['0'..'9']) or (StrToInt64Def(F[0],0)<=seen) then Continue;
        if F[3]='O' then Continue;                      { one's own }
        txt:=F[5];
        for j:=6 to F.Count-1 do txt:=txt+' '+F[j];
        r:=StrToIntDef(F[4],0);
        if F[3]='P' then head:=RaceShort(g,r)+T(' an alle',' to all') else head:=RaceShort(g,r);
        if cnt=0 then begin WriteLn; WriteLn(T('Neue Nachrichten in ','New messages in '),g.Dir,' (',g.Title,'):') end;
        inc(cnt);
        WriteLn(T('  Zug ','  Turn '),F[1],IfThen(F[2]<>'',' '+F[2],''),'  ',head,':');
        { at most three lines of 74 characters, the rest with [M] }
        j:=0;
        while (txt<>'') and (j<3) do
        begin
          WriteLn('    ',Copy(txt,1,74));
          Delete(txt,1,74);
          inc(j);
        end;
        if txt<>'' then WriteLn(T('    ... (ganz: Spiel ','    ... (in full: game '),n,T(', dann [M])',', then [M])'));
      end;
    finally
      F.Free;
      L.Free;
    end;
  end;

procedure CheckAllGames (verbose:boolean);
  var i : integer;
      g : TGame;
      news : boolean;
  begin
    LastCheck:=Now;
    if DryRun then Exit;
    news:=False;
    for i:=1 to Count do
      if i<=200 then
      begin
        LoadGame(i,g);
        if g.Host<>'NU' then Continue;
        if verbose then Write(T('Frage planets.nu nach Spiel ','Asking planets.nu about game '),i,' (',g.Title,') ');
        CheckGame(i,g);
        if verbose then WriteLn;                 { 0.32: after the dots }
        if NewTurnThere(i,g) and (SrvNoted[i]<>SrvTurn[i]) then
        begin
          SrvNoted[i]:=SrvTurn[i];
          news:=True;
        end;
        if NewMsgThere(i,g) and (SrvMsgNoted[i]<>SrvMsg[i]) then        { 0.19 }
        begin
          SrvMsgNoted[i]:=SrvMsg[i];
          news:=True;
        end;
      end;
{$ifdef windows}
    if news then
    begin                        { a new turn since the last look: beep, flash the task bar }
      Windows.Beep(880,150);
      if GetConsoleWindow<>0 then FlashWindow(GetConsoleWindow,True);
    end;
{$endif}
  end;

procedure ShowGames;
  var i : integer;
      g : TGame;
      st : string;
      any : boolean;
{$ifdef windows}
      h : THandle;
      info : TConsoleScreenBufferInfo;
      con : boolean;
{$endif}
  begin
    any:=False;
{$ifdef windows}
    h:=GetStdHandle(STD_OUTPUT_HANDLE);
    con:=GetConsoleScreenBufferInfo(h,info);
{$endif}
    WriteLn(Format('%-3s %-14s %-5s %-10s %-3s %-4s %-16s %s',[T('Nr','No'),T('Verzeichnis','Folder'),'Host',T('Spiel','Game'),T('Sp','Pl'),T('Zug','Turn'),'Status',T('naechster Host in','next host in')]));
    WriteLn(StringOfChar('-',78));
    for i:=1 to Count do
    begin
      LoadGame(i,g);
      st:=StatusText(g.Status);
      if NewTurnThere(i,g) then           { 0.15 }
      begin
        st:=T('NEU: Zug ','NEW: turn ')+IntToStr(SrvTurn[i]);
        any:=True;
{$ifdef windows}
        if con then SetConsoleTextAttribute(h,FOREGROUND_GREEN or FOREGROUND_INTENSITY);
{$endif}
        if NewMsgThere(i,g) then st:=st+' +Msg';       { 0.19 }
      end
      else if NewMsgThere(i,g) then                    { 0.19: a player wrote }
      begin
        st:=T('NEUE NACHRICHT','NEW MESSAGE');
        any:=True;
{$ifdef windows}
        if con then SetConsoleTextAttribute(h,FOREGROUND_GREEN or FOREGROUND_RED or FOREGROUND_INTENSITY);
{$endif}
      end;
      WriteLn(Format('%-3d %-14s %-5s %-10s %-3d %-4s %-16s %s',
              [i,Copy(g.Dir,1,14),g.Host,Copy(g.HostId,1,10),g.Player,GameTurn(g),st,NextHost(g)]));
{$ifdef windows}
      if con then SetConsoleTextAttribute(h,info.wAttributes);
{$endif}
    end;
    if any then WriteLn(T('Neuer Zug liegt bereit: Nummer des Spiels eingeben, dann [G].','New turn ready: type the number of the game, then [G].'));
    for i:=1 to Count do                  { 0.28: new messages right here }
    begin
      LoadGame(i,g);
      if NewMsgThere(i,g) then PrintNewMessages(i,g);
    end;
    if Count=0 then WriteLn(T('(noch keine Spiele - [N] legt eines an)','(no games yet - [N] creates one)'));
  end;

{ 0.7: a new game takes its private starting files (registration keys, INI
  files ...) from startup.zip - in the game directory itself or, if there is
  none, in the games folder.  The archive is not part of the distribution.
  Files that exist already are not overwritten. }
procedure UnpackStartup (const gamedir:string);
  var u : TUnZipper;
      zn, dir, name : string;
      i, n, skipped : integer;
      want : TStringList;
  begin
    dir:=IncludeTrailingPathDelimiter(gamedir);
    zn:=dir+'startup.zip';
    if not FileExists(zn) then zn:=IncludeTrailingPathDelimiter(AbsPath(GamesDir))+'startup.zip';
    if not FileExists(zn) then Exit;
    u:=TUnZipper.Create;
    want:=TStringList.Create;
    n:=0; skipped:=0;
    try
      try
        u.FileName:=zn;
        u.OutputPath:=dir;
        u.Examine;
        for i:=0 to u.Entries.Count-1 do
        begin
          name:=u.Entries[i].ArchiveFileName;
          if (name='') or (name[Length(name)] in ['/','\']) then Continue;          { a directory }
          if (Pos('..',name)>0) or (Pos(':',name)>0) or (name[1] in ['/','\']) then
          begin
            WriteLn(T('  uebersprungen (Pfad ausserhalb des Spielordners): ','  skipped (path outside the game folder): '),name);
            Inc(skipped);
            Continue;
          end;
          if FileExists(dir+StringReplace(name,'/',PathDelim,[rfReplaceAll])) then begin Inc(skipped); Continue end;
          want.Add(name);
        end;
        if want.Count>0 then u.UnZipFiles(want);
        n:=want.Count;
        Write(T('startup.zip entpackt (','startup.zip unpacked ('),zn,'): ',n,T(' Dateien',' files'));
        if skipped>0 then Write(', ',skipped,T(' uebersprungen (schon vorhanden)',' skipped (already there)'));
        WriteLn('.');
      except
        on e:Exception do WriteLn(T('FEHLER beim Entpacken von ','ERROR unpacking '),zn,': ',e.Message);
      end;
    finally
      want.Free;
      u.Free;
    end;
  end;

{ 0.39: the access key of planets.nu belongs to the account, not the game:
  user, apikey and the cookies go from one game folder into another }
function CopyAccess (const src, dst : string) : boolean;
  var a, b : TStringList;
      i : integer;
      l : string;
  begin
    CopyAccess:=False;
    if not FileExists(IncludeTrailingPathDelimiter(src)+'c2nu.ini') then Exit;
    a:=TStringList.Create; b:=TStringList.Create;
    try
      a.LoadFromFile(IncludeTrailingPathDelimiter(src)+'c2nu.ini');
      for i:=0 to a.Count-1 do
      begin
        l:=a[i];
        if AnsiStartsText('user=',l) or AnsiStartsText('apikey=',l) or AnsiStartsText('cookie_',l) then b.Add(l);
      end;
      if b.Count=0 then Exit;
      ForceDirectories(dst);
      { 0.40: switching the account of a game: its other lines stay, only the access is replaced }
      if FileExists(IncludeTrailingPathDelimiter(dst)+'c2nu.ini') then
      begin
        a.LoadFromFile(IncludeTrailingPathDelimiter(dst)+'c2nu.ini');
        for i:=a.Count-1 downto 0 do
        begin
          l:=Trim(a[i]);
          if (l='') or AnsiStartsText('user=',l) or AnsiStartsText('apikey=',l) or AnsiStartsText('cookie_',l) then a.Delete(i);
        end;
        a.AddStrings(b);
        b.Assign(a);
      end;
      b.SaveToFile(IncludeTrailingPathDelimiter(dst)+'c2nu.ini');
      CopyAccess:=True;
    finally
      a.Free; b.Free;
    end;
  end;

{ 0.40: the access file of a server game holds an access key (apikey=...) -
  a c2connect.ini without one was left by a failed login of older versions }
function AccessFile (const g:TGame) : string;
  begin
    if g.Host='NU' then AccessFile:=IncludeTrailingPathDelimiter(GamePath(g))+'c2nu.ini'
    else AccessFile:=IncludeTrailingPathDelimiter(GamePath(g))+'c2connect.ini';
  end;

{ value of a key of the access file ('' = none); only for user= and the
  test for apikey= - the key itself is never shown }
function AccessValue (const g:TGame; const key:string) : string;
  var a : TStringList;
      i : integer;
      l : string;
  begin
    AccessValue:='';
    if (g.Host='FILE') or not FileExists(AccessFile(g)) then Exit;
    a:=TStringList.Create;
    try
      try
        a.LoadFromFile(AccessFile(g));
        for i:=0 to a.Count-1 do
        begin
          l:=Trim(a[i]);
          if AnsiStartsText(key+'=',l) then begin AccessValue:=Trim(Copy(l,Length(key)+2,MaxInt)); Exit end;
        end;
      except
      end;
    finally
      a.Free;
    end;
  end;

function HasAccess (const g:TGame) : boolean;
  begin
    HasAccess:=(g.Host='FILE') or (AccessValue(g,'apikey')<>'');
  end;

{ 0.40: planets.nu - the access key belongs to the account: take it from
  another planets.nu game (new game and [L]) }
function TakeAccess (const g:TGame) : boolean;
  var h : TGame;
      i, k : integer;
      u : string;
  begin
    TakeAccess:=False;
    if g.Host<>'NU' then Exit;
    k:=0;
    for i:=1 to Count do
    begin
      LoadGame(i,h);
      if (h.Host='NU') and not SameText(GamePath(h),GamePath(g)) and HasAccess(h) then
      begin
        if k=0 then WriteLn(T('Zugang aus einem anderen planets.nu-Spiel uebernehmen:','Take the access of another planets.nu game:'));
        u:=AccessValue(h,'user');
        WriteLn('  [',i,'] ',h.Title,IfThen(u<>'','  ('+u+')',''));
        Inc(k);
      end;
    end;
    if k=0 then Exit;
    i:=StrToIntDef(Ask(T('Nr. (Enter = mit Benutzername und Passwort anmelden): ','No. (Enter = log in with user name and password): ')),0);
    if (i<1) or (i>Count) then Exit;
    LoadGame(i,h);
    if (h.Host='NU') and not SameText(GamePath(h),GamePath(g)) and CopyAccess(GamePath(h),GamePath(g)) then
    begin
      WriteLn(T('Zugang aus "','Access of "'),h.Title,T('" uebernommen.','" taken over.'));
      TakeAccess:=True;
    end
    else WriteLn(T('Im anderen Spiel ist kein Zugang - bitte anmelden.','The other game has no access - please log in.'));
  end;

{ 0.40: [L] log in / switch account - at any time, for NU and PCC.
  As in the batch files: perl <script> login USER PASS in the game folder.
  The answer of the script counts (c2nu.pl before 0.4.43 ended with code 0 even when the
  login failed).  The password is not shown, not stored and not echoed. }
procedure Login (const g:TGame);
  var user, pw, script, cur, text : string;
      ok : boolean;
  begin
    if g.Host='FILE' then begin WriteLn(T('Dieses Spiel hat keinen Server.','This game has no server.')); Exit end;
    cur:=AccessValue(g,'user');
    if HasAccess(g) then
    begin
      if cur<>'' then WriteLn(T('Angemeldet als "','Logged in as "'),cur,'".')
                 else WriteLn(T('Ein Zugang ist eingerichtet.','An access is set up.'));
      WriteLn(T('Ein anderes Konto ersetzt den alten Zugang.','Another account replaces the old access.'));
    end
    else WriteLn(T('Noch kein Zugang in diesem Spiel.','No access in this game yet.'));
    WriteLn;
    if TakeAccess(g) then Exit;
    if g.Host='NU' then script:=AbsPath(C2nu) else script:=AbsPath(C2connect);
    WriteLn(T('Die Anmeldung laeuft ueber ','The login goes through '),ExtractFileName(script),
            T('. Das Skript speichert einen Zugangsschluessel',' The script stores an access key'));
    WriteLn(T('im Spielverzeichnis; Benutzername und Passwort speichert die Suite nicht.',
              'in the game folder; the suite does not store user name and password.'));
    if cur<>'' then user:=Ask(T('Benutzername [','User name [')+cur+']: ')
               else user:=Ask(T('Benutzername: ','User name: '));
    if user='' then user:=cur;
    if user='' then Exit;
    pw:=AskSecret(T('Passwort (wird nicht angezeigt): ','Password (not shown): '));
    if pw='' then Exit;
    WriteLn('> [',GamePath(g),'] ',ExePath(Perl),' ',script,' login ',user,' ***');
    if DryRun then Exit;
    ForceDirectories(GamePath(g));
    Write(T('Bitte warten, der Server antwortet ','Please wait, the server is answering '));
    ok:=RunCapture(GamePath(g),ExePath(Perl),[script,'login',user,pw],text);
    WriteLn;
    if text<>'' then Write(text);
    if (text<>'') and (text[Length(text)]<>#10) then WriteLn;
    RestoreConsole;
    if ok and (Pos('Login succeeded',text)>0) then WriteLn(T('Angemeldet als "','Logged in as "'),user,'".')
    else WriteLn(T('Anmeldung fehlgeschlagen - Benutzername und Passwort pruefen (der alte Zugang bleibt).',
                   'Login failed - check user name and password (the old access stays).'));
  end;

procedure NewGame;
  var g : TGame;
      s : string;
  begin
    WriteLn; WriteLn(T('Neues Spiel anlegen (leere Eingabe bricht ab)','Create a new game (empty input cancels)'));
    g.Dir:=Ask(T('Verzeichnis unter "','Folder below "')+GamesDir+'": ');
    if g.Dir='' then Exit;
    g.Title:=g.Dir;
    s:=UpperCase(Ask(T('Host: [N] planets.nu  [P] PlanetsCentral  [F] RST-Dateien: ','Host: [N] planets.nu  [P] PlanetsCentral  [F] RST files: ')));
    if s='' then Exit;
    case s[1] of
      'N' : g.Host:='NU';
      'P' : g.Host:='PCC';
      else  g.Host:='FILE';
    end;
    if g.Host='NU' then g.HostId:=Ask(T('Spielnummer bei planets.nu: ','Game number on planets.nu: '))
    else if g.Host='PCC' then g.HostId:=Ask(T('Pfad auf dem Server (u/benutzer/...): ','Path on the server (u/user/...): '))
    else g.HostId:='';
    g.Player:=StrToIntDef(Ask(T('Spielernummer (1-11): ','Player number (1-11): ')),1);
    g.NextHostAt:='';
    g.HostDays:='SMTWTFS'; g.HostTime:='00:00';
    g.Status:='neu';
    g.Inbox:=''; g.RstFile:=''; g.Outbox:='';
    if g.Host='FILE' then
    begin
      g.Inbox:=Ask(T('Ordner, in dem die RST-Datei ankommt: ','Folder where the RST file arrives: '));
      g.RstFile:=Ask(T('Name der RST-Datei (z. B. player','Name of the RST file (e.g. player')+IntToStr(g.Player)+'.rst): ');
      g.Outbox:=Ask(T('Ordner fuer die TRN-Datei: ','Folder for the TRN file: '));
    end;
    Inc(Count);
    PutInt('Global','Count',Count);
    SaveGame(Count,g);
    if not DryRun then
    begin
      ForceDirectories(GamePath(g));
      UnpackStartup(GamePath(g));
    end;
    WriteLn(T('Spiel ','Game '),Count,T(' angelegt: ',' created: '),GamePath(g));
    if (g.Host='FILE') or DryRun then Exit;
    { 0.39: the login right away - or the access of another game of the account (0.40: in Login) }
    Login(g);
    WriteLn(T('Als Naechstes [H] Zug holen.','Next: [H] fetch the turn.'));
  end;

procedure CheckSetup;
  procedure Chk (const what, p:string; needed:boolean);
    begin
      if FileExists(ExePath(p)) then WriteLn('  ok      ',what,': ',ExePath(p))
      else if needed then WriteLn(T('  FEHLT   ','  MISSING '),what,': ',ExePath(p))
      else WriteLn(T('  fehlt   ','  missing '),what,': ',ExePath(p),T('  (nur fuer manche Spiele noetig)','  (needed for some games only)'));
    end;
  begin
    WriteLn(T('Pruefung der Einstellungen in ','Checking the settings in '),IniName,':');
    Chk('VPA64',Vpa64,True);
    Chk('Perl',Perl,False);
    Chk('c2nu.pl (planets.nu)',C2nu,False);
    Chk('c2connect.pl (PlanetsCentral)',C2connect,False);
    if DirectoryExists(AbsPath(GamesDir)) then WriteLn(T('  ok      Spieleordner: ','  ok      games folder: '),AbsPath(GamesDir))
                                           else WriteLn(T('  FEHLT   Spieleordner: ','  MISSING games folder: '),AbsPath(GamesDir));
    { 0.19: RESOURCE.PLN belongs next to vpa64.exe (VPA64 also finds it one folder up) }
    if FileExists(ExtractFilePath(ExePath(Vpa64))+'RESOURCE.PLN') then
      WriteLn('  ok      RESOURCE.PLN: ',ExtractFilePath(ExePath(Vpa64)),'RESOURCE.PLN')
    else if FileExists(BaseDir+'RESOURCE.PLN') then WriteLn('  ok      RESOURCE.PLN: ',BaseDir,'RESOURCE.PLN')
    else WriteLn(T('  FEHLT   RESOURCE.PLN: ','  MISSING RESOURCE.PLN: '),ExtractFilePath(ExePath(Vpa64)),T('RESOURCE.PLN  (ohne sie startet VPA64 nicht)','RESOURCE.PLN  (VPA64 does not start without it)'));
    if not FileExists(ExePath(Perl)) then
    begin
      WriteLn(T('  Hinweis: Perl braucht man fuer planets.nu und PlanetsCentral. Ein portables Perl',
                '  Note: Perl is needed for planets.nu and PlanetsCentral. Unpack a portable Perl'));
      WriteLn(T('  nach perl\ entpacken (siehe perl\LIESMICH.txt), den Pfad bei "Perl=" eintragen',
                '  into perl\ (see perl\LIESMICH.txt), enter its path at "Perl="'));
      WriteLn(T('  oder Perl in den Suchpfad (PATH) aufnehmen.',
                '  or add Perl to the search path (PATH).'));
    end;
    WriteLn(T('  Gemeinsame Dateien (PLANET.NM, RACE.NM, *SPEC.DAT, TRUEHULL.DAT ...) sucht VPA64 im',
              '  VPA64 looks for shared files (PLANET.NM, RACE.NM, *SPEC.DAT, TRUEHULL.DAT ...) in the'));
    WriteLn(T('  Spielordner, dann in vpa64\ und dann hier in ','  game folder, then in vpa64\ and then here in '),BaseDir);
  end;

{ 0.8: [T] of VGAPSUIT.BAT - "c2nu.pl runhost" marks the turn as done and
  asks planets.nu to run the host (games that turn "when you are ready") }
procedure RunHost (n:integer; var g:TGame);
  var rc : integer;
  begin
    if g.Host<>'NU' then
    begin
      WriteLn(T('Den Host von hier aus starten geht nur bei planets.nu.','Starting the host from here works only on planets.nu.'));
      Exit;
    end;
    WriteLn(T('Der Zug wird bei planets.nu als fertig gemeldet und der Host gestartet.','The turn is marked done on planets.nu and the host is started.'));
    if (g.Status='geaendert') or (g.Status='geaendert-fertig') then
      WriteLn(T('ACHTUNG: In VPA64 wurde seit dem letzten Hochladen etwas geaendert - erst [U].','CAUTION: Something was changed in VPA64 since the last upload - [U] first.'));
    { 0.20: first only "done" - that works in every game; starting the host
      only where the server lets this player do it }
    rc:=Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'ready']);
    if rc<>0 then begin WriteLn(T('Fertigmelden fehlgeschlagen (Code ','Marking done failed (code '),rc,').'); Exit end;
    SetStatus(n,g,'fertig');
    rc:=Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'runhost']);
    if rc=0 then WriteLn(T('Fertig gemeldet, Host gestartet. Mit [H] den neuen Zug holen.','Marked done, host started. Fetch the new turn with [H].'))
    else WriteLn(T('Fertig gemeldet. Den Host hat der Server nicht gestartet (das darf meist nur der Spielleiter).','Marked done. The server did not start the host (usually only the game master may do that).'));
  end;

{ 0.25: [#] turns that were hosted but never fetched (e.g. 17 and 18 when
  VPA64 went from 16 to 19): each is fetched and given to VPA64 in batch mode
  (/B), the oldest first; VPA64 drops what it had after the turn it gets, so
  the current turn comes again at the end. }
function VpaBatch (const g:TGame) : integer;
  var args : array of string;
      opt  : TStringList;
      i    : integer;
      vdir, gd : string;
  begin
    vdir:=ExtractFilePath(AbsPath(Vpa64));
    gd:=ExcludeTrailingPathDelimiter(ExtractRelativePath(vdir,IncludeTrailingPathDelimiter(GamePath(g))));
    opt:=TStringList.Create;
    try
      opt.Delimiter:=' ';
      opt.DelimitedText:=VpaOptions;
      SetLength(args,opt.Count+3);
      args[0]:=IntToStr(g.Player);
      args[1]:=gd;
      for i:=0 to opt.Count-1 do args[i+2]:=opt[i];
      args[opt.Count+2]:='/B';
      VpaBatch:=Run(vdir,AbsPath(Vpa64),args);
    finally
      opt.Free;
    end;
  end;

procedure CatchUp (n:integer; var g:TGame);
  var a, b, t, rc, code : integer;
      s : string;
  begin
    if g.Host<>'NU' then begin WriteLn(SuiteLang.T('Fehlende Zuege nachholen geht nur bei planets.nu.','Catching up on missing turns works only on planets.nu.')); Exit end;
    WriteLn(SuiteLang.T('Fehlende Zuege nachholen: jeder Zug wird geholt und VPA64 eingelesen, der aelteste zuerst;',
              'Catch up on missing turns: each turn is fetched and read into VPA64, the oldest first;'));
    WriteLn(SuiteLang.T('zum Schluss kommt der aktuelle Zug wieder dazu.','at the end the current turn is added again.'));
    if (g.Status='geaendert') or (g.Status='geaendert-fertig') then
    begin
      WriteLn(SuiteLang.T('ACHTUNG: Was in VPA64 seit dem letzten Hochladen geaendert wurde, geht dabei verloren - erst [U].','CAUTION: What was changed in VPA64 since the last upload is lost - [U] first.'));
      if not IsYes(Ask(SuiteLang.T('Trotzdem weiter? (J/N) ','Go on anyway? (Y/N) '))) then Exit;
    end;
    Val(GameTurn(g),t,code);
    if code<>0 then t:=0;
    s:=Ask(SuiteLang.T('Erster fehlender Zug (Z = zurueck)? ','First missing turn (Z = back)? '));
    Val(s,a,code);
    if (code<>0) or (a<1) then Exit;
    s:=Ask(SuiteLang.T('Bis Zug (Enter = ','Up to turn (Enter = ')+IntToStr(t)+SuiteLang.T(', der aktuelle)? ',', the current one)? '));
    if s='' then b:=t else begin Val(s,b,code); if code<>0 then Exit end;
    if (b<a) or ((t>0) and (b>t)) then begin WriteLn(SuiteLang.T('Ungueltiger Bereich.','Invalid range.')); Exit end;
    Backup(g,'-vor-nachholen');           { 0.26: always, and after every fetch below }
    for t:=a to b do
    begin
      WriteLn; WriteLn(SuiteLang.T('--- Zug ','--- Turn '),t,' ---');
      if t=b then
        rc:=Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'--dropmines=0','unpack',g.HostId])
      else
        rc:=Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'--dropmines=0','unpack',g.HostId,IntToStr(t)]);
      if rc=3 then                          { 0.26: c2nu 0.4.33 - the server sent another turn }
      begin
        WriteLn(SuiteLang.T('planets.nu liefert Zug ','planets.nu does not deliver turn '),t,SuiteLang.T(' nicht, sondern einen anderen (meist den aktuellen).',' but another one (usually the current one).'));
        if UpperCase(Ask(SuiteLang.T('[U] trotzdem ueberschreiben und einlesen, [A] abbrechen (nichts ueberschrieben)? ','[U] overwrite and read it in anyway, [A] abort (nothing overwritten)? ')))<>'U' then
        begin
          WriteLn(SuiteLang.T('Abgebrochen, nichts ueberschrieben.','Aborted, nothing overwritten.'));
          Break;
        end;
        rc:=Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'--dropmines=0','--anyturn','unpack',g.HostId,IntToStr(t)]);
      end;
      Backup(g,'-nachgeholt-'+IntToStr(t));   { 0.26: what c2nu delivered for this turn }
      if rc<>0 then begin WriteLn(SuiteLang.T('Holen von Zug ','Fetching turn '),t,SuiteLang.T(' fehlgeschlagen (Code ',' failed (code '),rc,SuiteLang.T(') - abgebrochen.',') - aborted.')); Break end;
      rc:=VpaBatch(g);
      if rc<>0 then begin WriteLn(SuiteLang.T('VPA64 hat Zug ','VPA64 did not read turn '),t,SuiteLang.T(' nicht eingelesen (Code ',' (code '),rc,SuiteLang.T(') - abgebrochen.',') - aborted.')); Break end;
    end;
    if rc=3 then Exit;                     { nothing was changed }
    if rc<>0 then
    begin
      WriteLn(SuiteLang.T('Den aktuellen Zug jetzt mit [H] holen, damit das Spielverzeichnis wieder stimmt.','Now fetch the current turn with [H] so that the game folder is right again.'));
      Exit;
    end;
    SetStatus(n,g,'geholt');
    NoteNextHost(n,g);
    WriteLn; WriteLn(SuiteLang.T('Fertig: Zuege ','Done: turns '),a,SuiteLang.T(' bis ',' to '),b,SuiteLang.T(' sind in VPA64.',' are in VPA64.'));
  end;

{ ------------------------------------------------- 0.15: delete a game }

{ take the section [Game n] out of VPA64SUITE.INI: its header and its entries
  go, the sections after it are renumbered, Count is lowered.  Every other
  line stays as it is (remarks and blank lines above the next section too). }
function RemoveGameSection (n:integer) : boolean;
  var L : TStringList;
      i, first, last, k : integer;
      t : string;
  begin
    RemoveGameSection:=False;
    L:=TStringList.Create;
    try
      try
        L.LoadFromFile(BaseDir+IniName);
        first:=-1; last:=-1;
        for i:=0 to L.Count-1 do
        begin
          t:=Trim(L[i]);
          if (t<>'') and (t[1]='[') then
          begin
            if first>=0 then Break;
            if SameText(t,'['+GameSection(n)+']') then begin first:=i; last:=i end;
          end
          else if (first>=0) and (t<>'') and (t[1]<>';') and (t[1]<>'#') then last:=i;
        end;
        if first<0 then Exit;
        for i:=last downto first do L.Delete(i);
        while (first<L.Count) and (first>0) and (Trim(L[first])='') and (Trim(L[first-1])='') do L.Delete(first);
        for i:=0 to L.Count-1 do
        begin
          t:=Trim(L[i]);
          if (Length(t)>6) and SameText(Copy(t,1,5),'[Game') and (t[Length(t)]=']') then
          begin
            k:=StrToIntDef(Copy(t,6,Length(t)-6),0);
            if k>n then L[i]:='['+GameSection(k-1)+']';
          end;
        end;
        L.SaveToFile(BaseDir+IniName);
        RemoveGameSection:=True;
      except
        on e:Exception do WriteLn(SuiteLang.T('FEHLER: ','ERROR: '),IniName,SuiteLang.T(' kann nicht geschrieben werden: ',' cannot be written: '),e.Message);
      end;
    finally
      L.Free;
    end;
    Ini.Free;
    Ini:=TIniFile.Create(BaseDir+IniName);
    Ini.CacheUpdates:=True;
    if RemoveGameSection then
    begin
      PutInt('Global','Count',Count-1);
      LoadGlobal;
    end;
  end;

procedure CountTree (const dir:string; var files:integer; var bytes:Int64);
  var sr : TSearchRec;
  begin
    if FindFirst(IncludeTrailingPathDelimiter(dir)+'*',faAnyFile,sr)=0 then
    begin
      repeat
        if (sr.Name<>'.') and (sr.Name<>'..') then
          if (sr.Attr and faDirectory)<>0 then CountTree(IncludeTrailingPathDelimiter(dir)+sr.Name,files,bytes)
          else begin Inc(files); Inc(bytes,sr.Size) end;
      until FindNext(sr)<>0;
      FindClose(sr);
    end;
  end;

procedure ZipTree (z:TZipper; const root, rel:string);
  var sr : TSearchRec;
  begin
    if FindFirst(root+rel+'*',faAnyFile,sr)=0 then
    begin
      repeat
        if (sr.Name<>'.') and (sr.Name<>'..') then
          if (sr.Attr and faDirectory)<>0 then ZipTree(z,root,rel+sr.Name+PathDelim)
          else z.Entries.AddFileEntry(root+rel+sr.Name,rel+sr.Name);
      until FindNext(sr)<>0;
      FindClose(sr);
    end;
  end;

function DeleteTree (const dir:string) : boolean;
  var sr : TSearchRec;
      ok : boolean;
      fn : string;
  begin
    ok:=True;
    if FindFirst(IncludeTrailingPathDelimiter(dir)+'*',faAnyFile,sr)=0 then
    begin
      repeat
        if (sr.Name<>'.') and (sr.Name<>'..') then
        begin
          fn:=IncludeTrailingPathDelimiter(dir)+sr.Name;
          if (sr.Attr and faDirectory)<>0 then ok:=DeleteTree(fn) and ok
          else begin
            if (sr.Attr and faReadOnly)<>0 then FileSetAttr(fn,sr.Attr and not faReadOnly);
            ok:=SysUtils.DeleteFile(fn) and ok;
          end;
        end;
      until FindNext(sr)<>0;
      FindClose(sr);
    end;
    DeleteTree:=RemoveDir(dir) and ok;
  end;

{ [D] of the overview.  Two ways: only out of the list (all files stay), or
  the game directory as well - then only after the name of the directory has
  been typed, and by default after a ZIP of the whole directory has been put
  into <GamesDir>\_geloescht. }
{ 0.39: the folder for the final ZIPs - OldGamesDir= or <GamesDir>\old games }
function OldDir (const games : string) : string;
  begin
    if OldGamesDir<>'' then OldDir:=ExcludeTrailingPathDelimiter(ExpandFileName(AbsPath(OldGamesDir)))
    else OldDir:=games+PathDelim+'old games';
  end;

procedure DeleteGame;
  var n, i, files : integer;
      g, o   : TGame;
      c, dir, zn, games : string;
      bytes  : Int64;
      shared, inside : boolean;
      z      : TZipper;
  begin
    if Count=0 then begin WriteLn(T('Es gibt kein Spiel.','There is no game.')); Exit end;
    n:=StrToIntDef(Ask(T('Welches Spiel loeschen (Nr, Enter = abbrechen)? ','Which game to delete (no., Enter = cancel)? ')),0);
    if (n<1) or (n>Count) then begin WriteLn(T('Abgebrochen.','Cancelled.')); Exit end;
    LoadGame(n,g);
    dir:=ExcludeTrailingPathDelimiter(ExpandFileName(GamePath(g)));
    games:=ExcludeTrailingPathDelimiter(ExpandFileName(AbsPath(GamesDir)));
    files:=0; bytes:=0;
    if DirectoryExists(dir) then CountTree(dir,files,bytes);
    shared:=False;
    for i:=1 to Count do
      if i<>n then
      begin
        LoadGame(i,o);
        if SameText(ExcludeTrailingPathDelimiter(ExpandFileName(GamePath(o))),dir) then shared:=True;
      end;
    { only a directory of its own below the games folder is deleted by the suite }
    inside:=(g.Dir<>'') and (Length(dir)>Length(games)+1) and
            SameText(Copy(dir,1,Length(games)+1),games+PathDelim) and
            not SameText(dir,ExcludeTrailingPathDelimiter(BaseDir));
    WriteLn;
    WriteLn(T('Spiel ','Game '),n,': ',g.Title,'   Host: ',g.Host,' ',g.HostId,T('   Spieler: ','   Player: '),g.Player);
    WriteLn(T('Verzeichnis: ','Folder:      '),dir);
    if DirectoryExists(dir) then WriteLn('             ',files,T(' Dateien, ',' files, '),bytes div 1024,T(' KB (mit den Sicherungen in ARCH)',' KB (with the backups in ARCH)'))
                            else WriteLn(T('             (nicht vorhanden)','             (does not exist)'));
    WriteLn;
    WriteLn(T('[L] Nur aus der Liste nehmen - alle Dateien bleiben','[L] Only take it off the list - all files stay'));
    if not DirectoryExists(dir) then
    else if shared then WriteLn(T('    (Das Verzeichnis wird von einem weiteren Spiel benutzt und bleibt.)','    (The folder is used by another game and stays.)'))
    else if not inside then WriteLn(T('    (Das Verzeichnis liegt nicht im Spieleordner - die Suite loescht es nicht.)','    (The folder is not inside the games folder - the suite does not delete it.)'))
    else begin
      WriteLn(T('[A] Aus der Liste nehmen, als ZIP nach ','[A] Take it off the list, save it as a ZIP in '),OldDir(games),T(' sichern und das Verzeichnis loeschen',' and delete the folder'));
      WriteLn(T('[D] Aus der Liste nehmen und das Verzeichnis ohne Sicherung loeschen','[D] Take it off the list and delete the folder without a backup'));
    end;
    c:=UpperCase(Ask(T('? (Enter = abbrechen) ','? (Enter = cancel) ')));
    if (c='A') and DirectoryExists(dir) and inside and not shared then
    begin
      WriteLn;
      { 0.27: no questions - a final ZIP goes to games\old games, it can be
        restored from there }
      begin
        zn:=OldDir(games)+PathDelim+ExtractFileName(dir)+'-'+FormatDateTime('yyyymmdd-hhnnss',Now)+'.zip';
        WriteLn(T('Sicherung nach ','Backup to '),zn);
        if not DryRun then
        begin
          ForceDirectories(ExtractFilePath(zn));
          z:=TZipper.Create;
          try
            try
              z.FileName:=zn;
              ZipTree(z,IncludeTrailingPathDelimiter(dir),'');
              if z.Entries.Count>0 then z.ZipAllFiles;
            except
              on e:Exception do
              begin
                WriteLn(T('FEHLER bei der Sicherung: ','ERROR during backup: '),e.Message,T(' - nichts geloescht.',' - nothing deleted.'));
                Exit;
              end;
            end;
          finally
            z.Free;
          end;
          if (files>0) and not FileExists(zn) then begin WriteLn(T('Sicherung fehlt - nichts geloescht.','Backup missing - nothing deleted.')); Exit end;
        end;
      end;
      if DryRun then begin WriteLn(T('(Probelauf: nichts geloescht)','(dry run: nothing deleted)')); Exit end;
      if not RemoveGameSection(n) then Exit;
      if DeleteTree(dir) then WriteLn(T('Spiel aus der Liste genommen, gesichert in ','Game taken off the list, saved in '),zn,T(', Verzeichnis geloescht.',', folder deleted.'))
      else WriteLn(T('Spiel aus der Liste genommen. Einige Dateien liessen sich nicht loeschen (noch geoeffnet?): ','Game taken off the list. Some files could not be deleted (still open?): '),dir);
    end
    else if (c='D') and DirectoryExists(dir) and inside and not shared then
    begin                                { 0.39: delete without a backup - asked twice }
      if UpperCase(Ask(T('Wirklich loeschen, ohne Sicherung? Das laesst sich nicht rueckgaengig machen. [J/N]: ',
                         'Really delete, without a backup? This cannot be undone. [Y/N]: ')))<>T('J','Y') then
        begin WriteLn(T('Abgebrochen.','Cancelled.')); Exit end;
      if DryRun then begin WriteLn(T('(Probelauf: nichts geloescht)','(dry run: nothing deleted)')); Exit end;
      if not RemoveGameSection(n) then Exit;
      if DeleteTree(dir) then WriteLn(T('Spiel aus der Liste genommen und geloescht.','Game taken off the list and deleted.'))
      else WriteLn(T('Spiel aus der Liste genommen. Einige Dateien liessen sich nicht loeschen (noch geoeffnet?): ','Game taken off the list. Some files could not be deleted (still open?): '),dir);
    end
    else if c='L' then
    begin
      if DryRun then begin WriteLn(T('(Probelauf: nichts geaendert)','(dry run: nothing changed)')); Exit end;
      if RemoveGameSection(n) then WriteLn(T('Spiel aus der Liste genommen. Die Dateien liegen weiter in ','Game taken off the list. The files stay in '),dir);
    end
    else begin WriteLn(T('Abgebrochen.','Cancelled.')); Exit end;
    FillChar(SrvTurn,SizeOf(SrvTurn),0); FillChar(SrvNoted,SizeOf(SrvNoted),0);
    FillChar(SrvMsg,SizeOf(SrvMsg),0); FillChar(SrvMsgNoted,SizeOf(SrvMsgNoted),0);
    LastCheck:=0;                       { the numbers have moved: ask again }
  end;

{ 0.29: [S] Statistik - with which players of the running planets.nu games
  one has played before, and how it ended (c2nu 0.4.33 'players': Together,
  T1.. in VPA64PLAYERS.INI) }
function NuRaceName (r:integer) : string;
  const N : array [1..12] of string = ('Feds','Lizards','Bird Men','Fury','Privateers','Cyborg',
                                       'Crystals','Empire','Robots','Rebels','Colonies','Horwasp');
  begin
    if (r>=1) and (r<=12) then NuRaceName:=N[r] else NuRaceName:=T('Rasse ','Race ')+IntToStr(r);
  end;

procedure Statistics;
  var i, k, j, cnt, myr, myk, hisr, hisk, slots, better, worse : integer;
      g : TGame;
      ini : TIniFile;
      sec, name, t, fn, st, line : string;
      names, info, games, F, outl, never : TStringList;
      idx : integer;
      nodata : boolean;
  begin
    if IsYes(Ask(SuiteLang.T('Spielerprofile aller planets.nu-Spiele vorher neu holen? (j/N) ','Fetch the player profiles of all planets.nu games first? (y/N) '))) then
      for i:=1 to Count do
      begin
        LoadGame(i,g);
        if g.Host='NU' then FetchPlayers(g,True);
      end;
    names:=TStringList.Create; names.Sorted:=True; names.Duplicates:=dupIgnore; names.CaseSensitive:=False;
    info:=TStringList.Create;          { name=... where he plays now }
    games:=TStringList.Create;         { name|gameid=T line }
    F:=TStringList.Create;
    outl:=TStringList.Create; never:=TStringList.Create;
    nodata:=False;
    try
      for i:=1 to Count do
      begin
        LoadGame(i,g);
        if g.Host<>'NU' then Continue;
        fn:=IncludeTrailingPathDelimiter(GamePath(g))+'VPA64PLAYERS.INI';
        if not FileExists(fn) then begin nodata:=True; Continue end;
        ini:=TIniFile.Create(fn);
        try
          for k:=1 to 30 do
          begin
            sec:=IntToStr(k);
            name:=ini.ReadString(sec,'Name','');
            if (name='') or (k=g.Player) or (ini.ReadString(sec,'Error','')<>'') then Continue;
            names.Add(name);
            idx:=info.IndexOfName(LowerCase(name));
            t:=g.Dir+SuiteLang.T(' als ',' as ')+NuRaceName(ini.ReadInteger(sec,'Race',0));
            if idx<0 then info.Add(LowerCase(name)+'='+t)
            else info.ValueFromIndex[idx]:=info.ValueFromIndex[idx]+', '+t;
            if not ini.ValueExists(sec,'Together') then
            begin
              if games.IndexOfName(LowerCase(name)+'|?')<0 then games.Add(LowerCase(name)+'|?=');
              Continue;
            end;
            cnt:=ini.ReadInteger(sec,'Together',0);
            for j:=1 to cnt do
            begin
              line:=ini.ReadString(sec,'T'+IntToStr(j),'');
              F.Clear; F.Delimiter:=','; F.StrictDelimiter:=True; F.DelimitedText:=line;
              if F.Count<9 then Continue;
              if games.IndexOfName(LowerCase(name)+'|'+F[0])<0 then games.Add(LowerCase(name)+'|'+F[0]+'='+line);
            end;
          end;
        finally
          ini.Free;
        end;
      end;
      WriteLn;
      WriteLn(SuiteLang.T('STATISTIK - mit wem aus den laufenden Spielen du schon gespielt hast','STATISTICS - who in your running games you have played with before'));
      WriteLn(StringOfChar('-',78));
      if names.Count=0 then WriteLn(SuiteLang.T('Keine Spielerprofile vorhanden - im Spiel [I] oder hier neu holen.','No player profiles there - fetch them in the game with [I] or here.'));
      for i:=0 to names.Count-1 do
      begin
        name:=names[i];
        outl.Clear;
        if games.IndexOfName(LowerCase(name)+'|?')>=0 then
        begin
          WriteLn;
          WriteLn(name,SuiteLang.T('  (jetzt: ','  (now: '),info.Values[LowerCase(name)],')');
          WriteLn(SuiteLang.T('    keine Daten - Profile neu holen ([S] mit J oder im Spiel [I])','    no data - fetch the profiles again ([S] with J or [I] in the game)'));
          Continue;
        end;
        better:=0; worse:=0; cnt:=0;
        for j:=0 to games.Count-1 do
        begin
          if Copy(games.Names[j],1,Length(name)+1)<>LowerCase(name)+'|' then Continue;
          F.Clear; F.Delimiter:=','; F.StrictDelimiter:=True; F.DelimitedText:=games.ValueFromIndex[j];
          if F.Count<9 then Continue;
          inc(cnt);
          myr:=StrToIntDef(F[3],0); myk:=StrToIntDef(F[4],0);
          hisr:=StrToIntDef(F[5],0); hisk:=StrToIntDef(F[6],0);
          slots:=StrToIntDef(F[7],0);
          t:=F[8]; for k:=9 to F.Count-1 do t:=t+','+F[k];
          { 0.30: the places decide when both have one; leaving is only a note }
          if F[2]='running' then st:=SuiteLang.T('laeuft noch','still running')
          else if (myk>0) and (hisk>0) then
          begin
            if myk<hisk then begin st:=SuiteLang.T('du vorn','you ahead'); inc(better) end
            else if myk>hisk then begin st:=SuiteLang.T('er vorn','he ahead'); inc(worse) end
            else st:=SuiteLang.T('gleich (Team)','equal (team)');
            if F[2]='idropped' then st:=st+SuiteLang.T(' (du ausgestiegen)',' (you dropped)')
            else if F[2]='hedropped' then st:=st+SuiteLang.T(' (er ausgestiegen)',' (he dropped)');
          end
          else if F[2]='idropped' then st:=SuiteLang.T('du ausgestiegen','you dropped')
          else if F[2]='hedropped' then st:=SuiteLang.T('er ausgestiegen','he dropped')
          else st:=SuiteLang.T('beendet','finished');
          line:='    '+F[1]+' '+Copy(t,1,26)+' ('+IntToStr(slots)+SuiteLang.T('): du ','): you ')+NuRaceName(myr);
          if myk>0 then line:=line+' '+IntToStr(myk)+'.';
          line:=line+SuiteLang.T(', er ',', he ')+NuRaceName(hisr);
          if hisk>0 then line:=line+' '+IntToStr(hisk)+'.';
          outl.Add(line+' - '+st);
        end;
        if cnt=0 then never.Add(name+' ('+info.Values[LowerCase(name)]+')')
        else begin
          WriteLn;
          WriteLn(name,SuiteLang.T('  (jetzt: ','  (now: '),info.Values[LowerCase(name)],')');
          for k:=0 to outl.Count-1 do WriteLn(outl[k]);
          WriteLn(SuiteLang.T('    zusammen ','    together '),cnt,SuiteLang.T(' Spiel(e): du vorn ',' game(s): you ahead '),better,SuiteLang.T(', er vorn ',', he ahead '),worse);
        end;
      end;
      if never.Count>0 then
      begin
        WriteLn;
        WriteLn(SuiteLang.T('Noch nie zusammen gespielt:','Never played together:'));
        for k:=0 to never.Count-1 do WriteLn('    ',never[k]);
      end;
      if nodata then
      begin
        WriteLn;
        WriteLn(SuiteLang.T('Fuer manche Spiele fehlen die Profile - mit J am Anfang neu holen.','Profiles are missing for some games - answer J at the start to fetch them.'));
      end;
    finally
      F.Free; games.Free; info.Free; names.Free; outl.Free; never.Free;
    end;
  end;

procedure GameMenu (n:integer);
  var g : TGame;
      c : string;
  begin
    repeat
      LoadGame(n,g);
      ClearScreen;
      WriteLn('VPA64 Suite ',SuiteVersion,IfThen(DryRun,T('   (Probelauf: Befehle werden nur angezeigt)','   (dry run: commands are only shown)'),''));
      WriteLn;
      WriteLn(T('Spiel ','Game '),n,': ',g.Title,'   Host: ',g.Host,' ',g.HostId,T('   Spieler: ','   Player: '),g.Player,
              T('   Zug: ','   Turn: '),GameTurn(g),'   Status: ',StatusText(g.Status));
      if (Length(NextHost(g))>=7) and (Pos(T('T ','d '),NextHost(g))>0) and (NextHost(g)[1] in ['0'..'9']) then
      begin
        Write(T('Naechster Hostlauf in ','Next host run in '),NextHost(g),T(' (Tage Std:Min)',' (days hrs:min)'));
        if (g.NextHostAt<>'') and (g.NextHostAt[1] in ['0'..'9']) then Write(T(', am ',', on '),g.NextHostAt,T(' laut planets.nu beim letzten Holen',' according to planets.nu at the last fetch'));
        WriteLn;
      end
      else if NextHost(g)<>'' then WriteLn(T('Naechster Hostlauf: ','Next host run: '),NextHost(g));
      WriteLn(T('Verzeichnis: ','Folder: '),GamePath(g));
      if NewTurnThere(n,g) then WriteLn(T('Auf planets.nu liegt Zug ','Turn '),SrvTurn[n],T(' bereit - mit [G] holen und spielen.',' is ready on planets.nu - fetch and play it with [G].'));   { 0.15 }
      if NewMsgThere(n,g) then WriteLn(T('Ein Mitspieler hat geschrieben - mit [M] lesen.','A player has written - read it with [M].'));   { 0.19, 0.20 }
      if not HasAccess(g) then WriteLn(T('Noch kein Zugang zum Server - mit [L] anmelden.','No access to the server yet - log in with [L].'));   { 0.40 }
      WriteLn;
      if IsEN then
        WriteLn('[G] Go: fetch, play, upload (all in a row)')
      else
        WriteLn('[G] Holen, spielen, hochladen (alles nacheinander)');
      WriteLn(T('[T] Zug fertig melden (planets.nu; startet den Host, wo man das darf)',
                '[T] Turn done (planets.nu; starts the host where allowed)'));
      WriteLn;
      WriteLn(T('[H] Zug holen','[H] Fetch turn (holen)'));
      WriteLn(T('[V] VPA64 + hochladen       [U] Zug hochladen',
                '[V] VPA64 + upload          [U] Upload turn'));
      WriteLn;
      WriteLn(T('[L] An-/Ummelden            [S] Spieleliste vom Server',
                '[L] Log in / switch account [S] Server game list'));     { 0.40 }
      WriteLn(T('[B] Sicherung jetzt','[B] Backup now'));
      WriteLn(T('[M] Nachrichten lesen','[M] Read messages    '),IfThen(NewMsgThere(n,g),T(' (NEU) ',' (NEW) '),'       '),
              IfThen(FileExists(VcrSim),T('[K] Kampfsimulator (Kaempfe des Zugs)','[K] Combat simulator (battles of the turn)'),''));
      WriteLn(T('[P] Spielparameter in ','[P] Edit game parameters in '),IniName,T(' bearbeiten',''));
      WriteLn(T('[O] Einstellungen von VPA64 bearbeiten (VPA64.INI, Zusaetze, Fehlerliste)',
                '[O] Options of VPA64 (VPA64.INI, add-ons, mistake list)'));
      if g.Host='NU' then
      begin
        WriteLn(T('[I] Spielerprofile der Mitspieler neu holen (in VPA64: Alt-D, dann P)',
                  '[I] Fetch the player profiles again (in VPA64: Alt-D, then P)'));   { 0.24 }
        WriteLn(T('[#] Fehlende Zuege nachholen (gehostet, aber nie geholt)',
                  '[#] Catch up on missing turns (hosted but never fetched)'));                 { 0.25 }
      end;
      WriteLn;
      WriteLn(T('[?] Anleitung','[?] Guide'));
      WriteLn(T('[Z] Zurueck zur Spieleliste [Q] Ende','[Z] Back to the game list   [Q] Quit'));
      c:=UpperCase(Ask('? '));
      if c='' then Continue;                     { 0.9: empty input just shows the menu again }
      if c='G' then
      begin
        { 0.9: fetch, play, upload; every step only if the one before worked }
        if Fetch(n,g) then
        begin
          Pause;                         { 0.18: read what fetch said before VPA64 covers it }
          if Play(n,g) then
          begin
            Upload(n,g);                 { 0.20: says itself what comes next }
          end
          else WriteLn(T('Nicht hochgeladen.','Not uploaded.'));
        end;
      end
      else if c='H' then Fetch(n,g)
      else if c='V' then begin if Play(n,g) then Upload(n,g) end   { 0.37: after VPA64 always upload }
      else if c='U' then Upload(n,g)
      else if c='L' then Login(g)
      else if c='S' then ServerList(g)
      else if c='B' then Backup(g)
      else if c='T' then RunHost(n,g)
      else if c='M' then ShowMessages(n,g)          { 0.20 }
      else if (c='K') and FileExists(VcrSim) then StartVcrSim(g)   { 0.20 }
      else if c='?' then ShowGuide                { 0.31 }
      else if c='O' then EditVpaIni(g)            { 0.21 }
      else if c='I' then FetchPlayers(g,True)     { 0.24 }
      else if c='#' then CatchUp(n,g)             { 0.25 }
      else if c='P' then EditFile(BaseDir+IniName,'VPA64SUITE.INI.cat',GameSection(n))   { 0.31 }
      else if (c<>'Z') and (c<>'Q') then WriteLn(T('Unbekannte Eingabe: ','Unknown input: '),c);
      if c='Q' then QuitAll:=True;
      { the next menu clears the screen: wait, so that the output can be read.
        0.11: not after VPA64 and the editor - there is nothing to read then }
      if (c<>'Z') and (c<>'Q') and (c<>'E') and (c<>'P') and (c<>'K') and (c<>'O') and (c<>'?') then Pause;
      { 0.21: after the turn is marked done there is nothing left here: back to the list }
      if (c='T') and (g.Status='fertig') then c:='Z';
    until (c='Z') or (c='Q');
  end;

{ ---------------------------------------------- 0.40: the help files
  The collection of help files was Alt-F1 in VPA (VPAHELP.INI).  Now the
  suite keeps it in VPA64SUITE.INI:
    [Helps]  Count=n  Help1=Title|Target  ...   (path relative to the suite)
             Defaults=1   the list was saved by 0.43 or later: taken as it is
    [Global] HelpViewer=   ('' = the program Windows opens the file with)
  0.43: without Defaults= the list is put together when it is read: the
  defaults of 0.43, then the entries of the user, without the defaults of
  older versions.  Nothing is written before the user changes the list.
  Same rules as in the window suite (suite.gd). }

const
  HelpDefaults : array [1..6,1..2] of string = (
    ('Introduction to Planets.nu','https://planets.nu/#/howtoplay'),
    ('Donovan''s VGA Planets Super Site','https://www.donovansvgap.com'),
    ('Friendly-Codes','https://www.donovansvgap.com/help/friendlycodes.htm'),
    ('PHost V4.1h englisch','https://planetscentral.com/doc.cgi/phost-current'),
    ('PHost V4.1h deutsch','https://planetscentral.com/doc.cgi/phost-4.1h-de'),
    ('planets.nu Host Order','https://planets.nu/#/howtoplay/host-order'));
  { the entries of VPAHELP.INI as VPA writes it (vpa4.pas Ini_Init_Help) }
  HelpOldVpa : array [1..5] of string = ('help\help\index.htm','help\teleport.txt','help\starbase.txt',
    'help\unity.txt','help\hostor~1.txt');
  { the examples of VPA64SUITE.INI.beispiel/.example up to 0.42 }
  HelpOldExamples : array [1..3] of string = ('teleport|vpa64\help\teleport.txt','regeln|d:\vgap\hilfe\regeln.htm',
    'rules|d:\vgap\help\rules.htm');

procedure ReloadIni;
  begin
    Ini.Free; Ini:=TIniFile.Create(BaseDir+IniName); Ini.CacheUpdates:=True;
  end;

function IsAbsPath (const p:string) : boolean;
  begin
    IsAbsPath:=(Length(p)>1) and ((p[2]=':') or (p[1]='\') or (p[1]='/'));
  end;

{ 0.43: an entry an older version put there by itself - not one the user changed }
function IsOldDefaultHelp (const title, path:string) : boolean;
  var pl, vrel : string;
      i : integer;
  begin
    IsOldDefaultHelp:=True;
    pl:=LowerCase(StringReplace(path,'/','\',[rfReplaceAll]));
    for i:=1 to High(HelpOldExamples) do if LowerCase(title)+'|'+pl=HelpOldExamples[i] then Exit;
    if (title='') or SameText(title,ExtractFileName(pl)) then
    begin
      vrel:=LowerCase(ExtractFilePath(Vpa64));          { e.g. vpa64\ }
      for i:=1 to High(HelpOldVpa) do if pl=vrel+HelpOldVpa[i] then Exit;
    end;
    IsOldDefaultHelp:=False;
  end;

{ no [Helps] yet, but VPA64HELP.INI / VPAHELP.INI next to VPA64: its entries
  that are not "Empty" (title = file name) and the viewer.  0.43: only read,
  written with the list when the user changes it }
procedure VpaHelps (e:TStringList; out viewer:string);
  var a : TStringList;
      vrel, src, sec, k : string;
      i, p : integer;
      taken : boolean;
  begin
    viewer:='';
    vrel:=ExtractFilePath(Vpa64);                       { e.g. vpa64\ }
    src:=AbsPath(vrel)+'VPA64HELP.INI';
    if vrel='' then src:=BaseDir+'VPA64HELP.INI';
    if not FileExists(src) then src:=ExtractFilePath(src)+'VPAHELP.INI';
    if not FileExists(src) then Exit;
    a:=TStringList.Create;
    try
      try a.LoadFromFile(src) except Exit end;
      sec:=''; taken:=False;
      for i:=0 to a.Count-1 do
      begin
        k:=Trim(a[i]);
        if (k='') or (k[1]=';') or (k[1]='#') then Continue;
        if (k[1]='[') and (Pos(']',k)>0) then
        begin
          sec:=UpperCase(Copy(k,2,Pos(']',k)-2)); taken:=False; Continue;
        end;
        p:=Pos('=',k);
        if (p<=1) or taken then Continue;
        taken:=True;                     { one entry per section: the first key }
        k:=Trim(Copy(k,1,p-1));
        if SameText(k,'Empty') then Continue;
        if sec='LIST-PROGRAM' then
        begin
          { vh.exe is the DOS list viewer of VPA - it does not run on 64-bit Windows }
          if SameText(ExtractFileName(k),'vh.exe') then Continue;
          if IsAbsPath(k) and FileExists(k) then viewer:=k
          else if not IsAbsPath(k) and FileExists(ExtractFilePath(src)+k) then viewer:=vrel+k;
        end
        else if Copy(sec,1,4)='HELP' then
        begin
          if IsAbsPath(k) then e.Add(ExtractFileName(k)+'|'+k)
          else e.Add(ExtractFileName(k)+'|'+vrel+k);
        end;
      end;
    finally
      a.Free;
    end;
  end;

{ 0.43: titles and targets of the list; reading never writes }
procedure LoadHelps (titles, paths:TStringList; out viewer:string);
  var own : TStringList;
      i, b : integer;
      v, ttl, p, vv : string;
      defs : boolean;
  begin
    titles.Clear; paths.Clear;
    viewer:=Trim(Ini.ReadString('Global','HelpViewer',''));
    own:=TStringList.Create;
    try
      if Ini.SectionExists('Helps') then
        for i:=1 to Ini.ReadInteger('Helps','Count',0) do own.Add(Trim(Ini.ReadString('Helps','Help'+IntToStr(i),'')))
      else begin
        VpaHelps(own,vv);
        if viewer='' then viewer:=vv;
      end;
      defs:=Ini.ReadInteger('Helps','Defaults',0)<1;
      if defs then
        for i:=1 to High(HelpDefaults) do begin titles.Add(HelpDefaults[i,1]); paths.Add(HelpDefaults[i,2]) end;
      for i:=0 to own.Count-1 do
      begin
        v:=own[i];
        b:=Pos('|',v);
        if b>0 then begin ttl:=Trim(Copy(v,1,b-1)); p:=Trim(Copy(v,b+1,MaxInt)) end
        else begin ttl:=''; p:=v end;
        if p='' then Continue;
        if defs and ((paths.IndexOf(p)>=0) or IsOldDefaultHelp(ttl,p)) then Continue;
        if ttl='' then ttl:=ExtractFileName(p);
        titles.Add(ttl); paths.Add(p);
      end;
    finally
      own.Free;
    end;
  end;

{ 0.43: takes the lines Help<n> with n>count out of [Helps] }
procedure DropHelpLines (count:integer);
  var L : TStringList;
      i, n, p : integer;
      t : string;
      inHelps, changed : boolean;
  begin
    L:=TStringList.Create;
    try
      try
        L.LoadFromFile(BaseDir+IniName);
        inHelps:=False; changed:=False; i:=0;
        while i<L.Count do
        begin
          t:=Trim(L[i]);
          if Copy(t,1,1)='[' then inHelps:=SameText(t,'[Helps]')
          else if inHelps then
          begin
            p:=Pos('=',t);
            if (p>5) and SameText(Copy(t,1,4),'Help') and TryStrToInt(Trim(Copy(t,5,p-5)),n) and (n>count) then
            begin
              L.Delete(i); changed:=True; Continue;
            end;
          end;
          inc(i);
        end;
        if changed then L.SaveToFile(BaseDir+IniName);
      except
        on e:Exception do WriteLn(SuiteLang.T('FEHLER: ','ERROR: '),IniName,SuiteLang.T(' kann nicht geschrieben werden: ',' cannot be written: '),e.Message);
      end;
    finally
      L.Free;
    end;
    ReloadIni;
  end;

{ 0.43: writes the list; Defaults=1 = take it as it is from now on }
procedure SaveHelps (titles, paths:TStringList; const viewer:string);
  var i : integer;
  begin
    if not Ini.SectionExists('Helps') then PutStr('Global','HelpViewer',viewer);   { taken over from VPAHELP.INI }
    PutStr('Helps','Defaults','1');
    PutInt('Helps','Count',titles.Count);
    for i:=0 to titles.Count-1 do                      { "|" separates title and target in the file }
      PutStr('Helps','Help'+IntToStr(i+1),StringReplace(titles[i],'|','/',[rfReplaceAll])+'|'+paths[i]);
    DropHelpLines(titles.Count);
  end;

procedure OpenHelp (const title, path, HelpView:string);
  var target, viewer : string;
{$ifdef windows}
      r : PtrUInt;
{$endif}
  begin
    if Pos('://',path)>0 then target:=path else target:=AbsPath(path);
    if (Pos('://',target)=0) and not FileExists(target) and not DirectoryExists(target) then
    begin
      WriteLn(T('Hilfe "','Help "'),title,'": ',target,T(' nicht gefunden.',' not found.'));
      Pause; Exit;
    end;
    viewer:=HelpView;
    if Pos('://',target)>0 then viewer:='';            { 0.43: a web address always in the browser }
    if DryRun then begin WriteLn('> ',IfThen(viewer<>'',ExePath(viewer)+' ',''),target); Pause; Exit end;
{$ifdef windows}
    if viewer='' then r:=PtrUInt(ShellExecute(0,'open',PChar(target),nil,nil,SW_SHOWNORMAL))
    else r:=PtrUInt(ShellExecute(0,'open',PChar(ExePath(viewer)),PChar('"'+target+'"'),nil,SW_SHOWNORMAL));
    if r<=32 then
    begin
      if viewer='' then WriteLn(T('Hilfe "','Help "'),title,T('" laesst sich nicht oeffnen (kein Programm fuer diese Dateiart?).','" cannot be opened (no program for this kind of file?).'))
      else WriteLn('HelpViewer "',viewer,T('" laesst sich nicht starten.','" cannot be started.'));
      Pause;
    end;
{$else}
    WriteLn('> ',target);
{$endif}
  end;

{ 0.43: name and target of an entry in two questions; False = nothing entered }
function AskHelp (var ttl, p:string) : boolean;
  var s : string;
      isNew : boolean;
  begin
    AskHelp:=False;
    isNew:=p='';
    if not isNew then WriteLn(T('Enter = unveraendert','Enter = unchanged'));
    if not isNew then WriteLn('   ',ttl);
    s:=Trim(Ask('1. Name: '));
    if s<>'' then ttl:=s;
    if not isNew then WriteLn('   ',p);
    s:=Trim(StringReplace(Ask(T('2. Ziel (Datei oder Internetadresse https://...): ','2. Target (file or web address https://...): ')),'"','',[rfReplaceAll]));
    if s<>'' then
    begin
      if (Pos('://',s)=0) and AnsiStartsText(BaseDir,s) then s:=Copy(s,Length(BaseDir)+1,MaxInt);
      p:=s;
    end;
    if p='' then Exit;
    if ttl='' then ttl:=ExtractFileName(p);
    AskHelp:=True;
  end;

procedure HelpsMenu;
  var titles, paths : TStringList;
      i : integer;
      c, ttl, p, viewer : string;
  begin
    titles:=TStringList.Create; paths:=TStringList.Create;
    try
      repeat
        ReloadIni;                       { it may have been changed in a text editor }
        LoadHelps(titles,paths,viewer);
        ClearScreen;
        WriteLn('VPA64 Suite ',SuiteVersion,T(' - Hilfen',' - help files'));
        WriteLn;
        WriteLn(T('  [T] Tipps und Tricks','  [T] Tips and tricks'));                 { 0.43: always there }
        for i:=1 to titles.Count do WriteLn('  [',i,'] ',titles[i-1]);
        if titles.Count=0 then WriteLn(T('  (noch keine Hilfen eingetragen)','  (no help files yet)'));
        WriteLn;
        WriteLn(T('Dateien geoeffnet mit: ','Files opened with: '),IfThen(viewer='',T('dem Windows-Standardprogramm','the Windows default program'),viewer),
                T('   (HelpViewer in [Global])','   (HelpViewer in [Global])'));
        WriteLn;
        WriteLn(T('[Nr] oeffnen  [+] hinzufuegen  [E] bearbeiten  [-] loeschen  [Enter] zurueck',
                  '[No.] open  [+] Add  [E] Edit  [-] Delete  [Enter] back'));
        c:=UpperCase(Ask('? '));
        i:=StrToIntDef(c,0);
        if (i>=1) and (i<=titles.Count) then OpenHelp(titles[i-1],paths[i-1],viewer)
        else if c='T' then
        begin
          if IsEN then ViewMarkdown(BaseDir+'TIPS.md',BaseDir+'TIPPS.md','VPA64 Suite '+SuiteVersion+' - Tips and tricks')
          else ViewMarkdown(BaseDir+'TIPPS.md',BaseDir+'TIPS.md','VPA64 Suite '+SuiteVersion+' - Tipps und Tricks');
          KeepFontSize;
        end
        else if c='+' then
        begin
          ttl:=''; p:='';
          if AskHelp(ttl,p) then
          begin
            titles.Add(ttl); paths.Add(p);
            SaveHelps(titles,paths,viewer);
          end;
        end
        else if ((c='E') or (c='-')) and (titles.Count>0) then
        begin
          i:=StrToIntDef(Ask(T('Welche Nummer? ','Which number? ')),0);
          if (i<1) or (i>titles.Count) then Continue;
          if c='-' then
          begin
            titles.Delete(i-1); paths.Delete(i-1);
            SaveHelps(titles,paths,viewer);
          end
          else begin
            ttl:=titles[i-1]; p:=paths[i-1];
            if AskHelp(ttl,p) and ((ttl<>titles[i-1]) or (p<>paths[i-1])) then
            begin
              titles[i-1]:=ttl; paths[i-1]:=p;
              SaveHelps(titles,paths,viewer);
            end;
          end;
        end
        else if (c<>'') and (c<>'Z') and (c<>'Q') then begin WriteLn(T('Unbekannte Eingabe: ','Unknown input: '),c); Pause end;
      until (c='') or (c='Z') or (c='Q');
    finally
      titles.Free; paths.Free;
    end;
  end;

procedure MainMenu;
  var ge : TGame;
      c : string;
      n, wait : integer;
      timedOut : boolean;
  begin
    repeat
      { 0.15: ask the server when the time has come (and once at the start) }
      if (AutoCheckMin>0) and ((LastCheck=0) or (SecondsBetween(Now,LastCheck)>=AutoCheckMin*60) or (Now<LastCheck)) then
      begin
        if LastCheck=0 then Write(T('Frage planets.nu nach neuen Zuegen ','Asking planets.nu for new turns '))
        else if SecondsBetween(Now,LastCheck)>=AutoCheckMin*60+120 then       { 0.42: the PC slept }
          Write(T('Zurueck aus dem Ruhezustand - frage planets.nu ','Back from sleep - asking planets.nu '));
        CheckAllGames(False);
      end;
      ClearScreen;
      WriteLn('VPA64 Suite ',SuiteVersion,IfThen(DryRun,T('   (Probelauf: Befehle werden nur angezeigt)','   (dry run: commands are only shown)'),''));
      WriteLn('VPA (c) Alex V. Ivlev, VPA Team   Randmax (c) S. Pietsch, T. Voigt');
      WriteLn('Rewrite (C) 2026 by Steffen Frey (Quapla)');
      WriteLn;
      ShowGames;
      WriteLn;
      if LastCheck>0 then
      begin
        Write(T('planets.nu zuletzt gefragt um ','planets.nu last asked at '),FormatDateTime('hh:nn',LastCheck));
        if AutoCheckMin>0 then Write(T(', wieder in ',', again in '),AutoCheckMin,' min.');
        WriteLn(T('   [A] jetzt fragen','   [A] ask now'));
        for n:=1 to Count do                 { 0.44 }
          if (n<=200) and (SrvErr[n]<>'') then
          begin
            LoadGame(n,ge);
            WriteLn(T('  Keine Antwort fuer ','  No answer for '),ge.Title,': ',Copy(SrvErr[n],1,100));
          end;
        WriteLn;
      end;
      WriteLn(T('[Nr] Spiel waehlen   [N] Neues Spiel   [D] Spiel loeschen',
                '[Nr] Choose a game (number)   [N] New game   [D] Delete game'));
      WriteLn(T('[C] Einstellungen pruefen','[C] Check the settings'));   { 0.36: [I] VGAPSUIT.INI is gone }
      WriteLn(T('[P] Einstellungen der Suite   [S] Statistik (Mitspieler)',
                '[P] Settings of the suite   [S] Statistics (players)'));
      WriteLn(T('[H] Anleitung   [F] Hilfen   [L] Language: English   [Q] Ende',
                '[H] Guide   [F] Help files   [L] Sprache: Deutsch   [Q] Quit'));     { 0.40: [F] }
      wait:=0;
      if AutoCheckMin>0 then
      begin
        wait:=AutoCheckMin*60-SecondsBetween(Now,LastCheck);
        if wait<1 then wait:=1;
      end;
      c:=UpperCase(AskTimed('? ',wait,timedOut));
      if timedOut then Continue;
      if c='' then Continue;
      n:=StrToIntDef(c,0);
      if (n>=1) and (n<=Count) then GameMenu(n)
      else if c='N' then begin NewGame; Pause end
      else if c='D' then begin DeleteGame; Pause end
      else if c='A' then begin CheckAllGames(True) end
      else if c='C' then begin CheckSetup; Pause end
      else if c='S' then begin Statistics; Pause end      { 0.29 }
      else if c='P' then EditFile(BaseDir+IniName,'VPA64SUITE.INI.cat','')     { 0.31 }
      else if (c='H') or (c='?') then ShowGuide                                 { 0.31 }
      else if c='F' then HelpsMenu                                              { 0.40 }
      else if c='L' then
      begin                                                                     { 0.31 }
        if IsEN then Lang:='DE' else Lang:='EN';
        PutStr('Global','Language',Lang);
      end
      else if c<>'Q' then begin WriteLn(T('Unbekannte Eingabe: ','Unknown input: '),c); Pause end;
    until (c='Q') or QuitAll;
  end;

var i : integer;
    first : boolean;
    c : string;
begin
  BaseDir:=ExtractFilePath(ParamStr(0));
  for i:=1 to ParamCount do
    if UpperCase(ParamStr(i))='/DRY' then DryRun:=True;
  SaveConsole;
  SetConsoleIcon(True);
  ConNormalWindow;              { 0.32: menus in a normal window, the views make it large }
  Ini:=TIniFile.Create(BaseDir+IniName);
  Ini.CacheUpdates:=True;
  LoadGlobal;
  { 0.31: the very first start (no language yet) asks for the language and
    shows the guide afterwards }
  first:=Trim(Ini.ReadString('Global','Language',''))='';
  if first then
  begin
    WriteLn('VPA64 Suite ',SuiteVersion);
    repeat
      WriteLn;
      WriteLn('Sprache / Language:   [D] Deutsch   [E] English');
      c:=UpperCase(Ask('? '));
    until (c='D') or (c='E') or (c='Q') or Eof(Input);
    if c='E' then Lang:='EN' else Lang:='DE';
  end;
  if not FileExists(BaseDir+IniName) then
  begin
    if IsEN and FileExists(BaseDir+IniName+'.example') then
    begin                       { 0.31: the English template }
      CopyFileSimple(BaseDir+IniName+'.example',BaseDir+IniName);
      Ini.Free; Ini:=TIniFile.Create(BaseDir+IniName); Ini.CacheUpdates:=True;
      LoadGlobal; Lang:='EN';
      WriteLn(IniName,' created from ',IniName,'.example.');
    end
    else if FileExists(BaseDir+IniName+'.beispiel') then
    begin                       { the template of the distribution, with remarks }
      CopyFileSimple(BaseDir+IniName+'.beispiel',BaseDir+IniName);
      Ini.Free; Ini:=TIniFile.Create(BaseDir+IniName); Ini.CacheUpdates:=True;
      LoadGlobal;
      if first and (c='E') then Lang:='EN';
      WriteLn(IniName,T(' aus ',' created from '),IniName,T('.beispiel angelegt.','.beispiel.'));
    end
    else begin
      SaveGlobalDefaults;
      WriteLn(IniName,T(' mit Vorgaben angelegt.',' created with defaults.'));
    end;
  end;
  if first then
  begin
    PutStr('Global','Language',Lang);
    if not DryRun then ShowGuide;
  end;
  MainMenu;
  SetConsoleIcon(False);
  Ini.CacheUpdates:=False;
  Ini.Free;
end.
