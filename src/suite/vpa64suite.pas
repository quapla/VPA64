{$MODE OBJFPC}{$H+}
program VPA64Suite;
{ VPA64 Suite - central management of VGA Planets games around VPA64.
  First draft.  Replaces the menu of VGAPSUIT.BAT for the cases
    planets.nu        (through c2nu.pl)
    PlanetsCentral    (through c2connect.pl)
    result files      (RST from an inbox folder, TRN to an outbox folder)
  with VPA64 as the client and Randmax64 as an optional step before playing.

  Everything is configured in VPA64SUITE.INI next to the program.
  Start with /DRY to see the commands without running them. }

{$ifdef windows}{$R vpa64suite.res}{$endif}     { the icon; made from vpa64.ico with windres }

uses {$ifdef windows}Windows,{$endif} SysUtils, StrUtils, Classes, IniFiles, DateUtils, zipper, Process;

const
  SuiteVersion = '0.20';
  IniName      = 'VPA64SUITE.INI';

type
  TGame = record
    Dir, Title, Host, HostId : string;
    Player  : integer;
    Randmax : boolean;
    RandmaxOptions : string;
    HostDays, HostTime : string;
    Status  : string;
    Inbox, RstFile, Outbox : string;
    NextHostAt : string;
    Randgen : boolean;        { 0.7: Randgen64 runs before every Randmax64 }
    RandgenOptions : string;      { 0.6: next host run as the server reported it at the last fetch }
  end;

var
  Ini     : TIniFile;
  BaseDir : string;
  DryRun  : boolean = False;
  LastPlayOk : boolean = False;  { 0.11: VPA64 ended without an error }
  QuitAll : boolean = False;     { 0.8: [Q] in a game menu ends the program }
  { [Global] }
  Perl, C2nu, C2connect, Vpa64, Randmax64, Randgen64, Editor, GamesDir, VpaOptions : string;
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

{ ------------------------------------------------------------------ helpers }

function Ask (const prompt:string) : string;
  var s : string;
  begin
    Write(prompt);
    if Eof(Input) then begin Ask:='q'; Exit end;
    ReadLn(s);
    Ask:=Trim(s);
  end;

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
function AskTimed (const prompt:string; secs:integer; out timedOut:boolean) : string;
{$ifdef windows}
  var h    : THandle;
      mode, n : DWORD;
      rec  : TInputRecord;
      stop : QWord;
      left : Int64;
  begin
    timedOut:=False;
    h:=GetStdHandle(STD_INPUT_HANDLE);
    if (secs<=0) or not GetConsoleMode(h,mode) then begin AskTimed:=Ask(prompt); Exit end;
    Write(prompt);
    stop:=GetTickCount64+QWord(secs)*1000;
    repeat
      left:=Int64(stop)-Int64(GetTickCount64);
      if left<=0 then begin timedOut:=True; AskTimed:=''; WriteLn; Exit end;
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
    Ask('Weiter mit Enter ...');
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
      on e:Exception do WriteLn('FEHLER: ',IniName,' kann nicht geschrieben werden: ',e.Message);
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

procedure LoadGlobal;
  begin
    Perl      :=Ini.ReadString('Global','Perl','perl.exe');
    C2nu      :=Ini.ReadString('Global','C2nu','c2nu\c2nu.pl');
    C2connect :=Ini.ReadString('Global','C2connect','c2nu\c2connect.pl');
    Vpa64     :=Ini.ReadString('Global','Vpa64','vpa64\vpa64.exe');
    Randmax64 :=Ini.ReadString('Global','Randmax64','randmax64\randmax64.exe');
    Randgen64 :=Ini.ReadString('Global','Randgen64','randgen64\randgen64.exe');
    Editor    :=Ini.ReadString('Global','Editor','notepad.exe');
    GamesDir  :=Ini.ReadString('Global','GamesDir','games');
    VpaOptions:=Ini.ReadString('Global','VpaOptions','/FI');
    BackupBeforeFetch:=Ini.ReadBool('Global','BackupBeforeFetch',True);
    BackupKeyFiles:=Ini.ReadBool('Global','BackupKeyFiles',True);
    Count     :=Ini.ReadInteger('Global','Count',0);
    AutoCheckMin:=Ini.ReadInteger('Global','AutoCheckMinutes',10);     { 0.15 }
    if (AutoCheckMin>0) and (AutoCheckMin<2) then AutoCheckMin:=2;
  end;

procedure SaveGlobalDefaults;
  begin
    PutStr('Global','Perl',Perl);
    PutStr('Global','C2nu',C2nu);
    PutStr('Global','C2connect',C2connect);
    PutStr('Global','Vpa64',Vpa64);
    PutStr('Global','Randmax64',Randmax64);
    PutStr('Global','Randgen64',Randgen64);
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
    g.Randmax :=Ini.ReadBool(s,'Randmax',False);
    g.RandmaxOptions:=Ini.ReadString(s,'RandmaxOptions','');
    g.HostDays:=Ini.ReadString(s,'HostDays','');
    g.HostTime:=Ini.ReadString(s,'HostTime','');
    g.Status  :=Ini.ReadString(s,'Status','neu');
    g.Inbox   :=Ini.ReadString(s,'Inbox','');
    g.RstFile :=Ini.ReadString(s,'RstFile','');
    g.Outbox  :=Ini.ReadString(s,'Outbox','');
    g.NextHostAt:=Ini.ReadString(s,'NextHost','');
    g.Randgen :=Ini.ReadBool(s,'Randgen',True);
    g.RandgenOptions:=Ini.ReadString(s,'RandgenOptions','-d21');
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
    PutBool(s,'Randmax',g.Randmax);
    PutStr(s,'RandmaxOptions',g.RandmaxOptions);
    PutBool(s,'Randgen',g.Randgen);
    PutStr(s,'RandgenOptions',g.RandgenOptions);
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
          NextHost:=Format('%dT %.2d:%.2d',[mins div 1440,(mins mod 1440) div 60,mins mod 60]);
          Exit;
        end;
        NextHost:='Host faellig/gelaufen';   { shown unless HostDays/HostTime give a time }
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
        NextHost:=Format('%dT %.2d:%.2d',[mins div 1440,(mins mod 1440) div 60,mins mod 60]);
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
    WriteLn('Naechster Hostlauf laut planets.nu: ',v);
  end;

{ run a program and wait; workdir = directory to run in }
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
        WriteLn('FEHLER: Verzeichnis nicht gefunden: ',workdir);
        Run:=-1; Exit;
      end;
      try
        Run:=ExecuteProcess(exe,args);
      except
        on e:Exception do
        begin
          WriteLn('FEHLER: ',exe,' laesst sich nicht starten (',e.Message,')');
          Run:=-1;
        end;
      end;
    finally
      SetCurrentDir(old);
      RestoreConsole;            { 0.9 }
    end;
  end;

{ ------------------------------------------------------------------ actions }

{ zip of the game directory (without ARCH) into <game>\ARCH }
procedure Backup (const g:TGame);
  var z   : TZipper;
      sr  : TSearchRec;
      dir, arch, zn : string;
      n   : integer;
  begin
    dir:=IncludeTrailingPathDelimiter(GamePath(g));
    arch:=dir+'ARCH';
    zn:=arch+PathDelim+'zug'+GameTurn(g)+'-'+FormatDateTime('yyyymmdd-hhnnss',Now)+'.zip';
    WriteLn('Sicherung nach ',zn);
    if DryRun then Exit;
    if not DirectoryExists(dir) then begin WriteLn('  (Spielverzeichnis fehlt noch)'); Exit end;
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
      if BackupKeyFiles then WriteLn('  ',n,' Dateien gesichert (vollstaendig, mit den Zugangsdateien - nicht weitergeben).')
                        else WriteLn('  ',n,' Dateien gesichert (ohne die Zugangsdateien).');
    except
      on e:Exception do WriteLn('  FEHLER bei der Sicherung: ',e.Message);
    end;
    z.Free;
  end;

function Fetch (n:integer; var g:TGame) : boolean;
  var gd, src, before : string;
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
      if g.HostId<>'' then rc:=Run(gd,ExePath(Perl),[AbsPath(C2connect),'rst',g.HostId,IntToStr(g.Player)])
                      else rc:=Run(gd,ExePath(Perl),[AbsPath(C2connect),'rst']);
      WriteLn('Die RST-Datei packt VPA64 beim Start selbst aus.');
    end
    else begin                          { FILE: RST from the inbox folder }
      src:=IncludeTrailingPathDelimiter(AbsPath(g.Inbox))+g.RstFile;
      WriteLn('Kopiere ',src,' nach ',gd);
      rc:=0;
      if not DryRun then
      begin
        if not FileExists(src) then begin WriteLn('FEHLER: ',src,' nicht gefunden'); rc:=-1 end
        else if not RenameFile(src,IncludeTrailingPathDelimiter(gd)+ExtractFileName(src)) then
          begin WriteLn('FEHLER: Datei laesst sich nicht verschieben'); rc:=-1 end;
      end;
      if LowerCase(ExtractFileExt(g.RstFile))<>'.rst' then
        WriteLn('Hinweis: gepackte Ergebnisse (ZIP) bitte vorher auspacken - noch nicht eingebaut.');
    end;
    if rc<>0 then begin WriteLn('Holen fehlgeschlagen (Code ',rc,').'); Exit end;
    SetStatus(n,g,'geholt');
    if (g.Host='NU') and not DryRun then
    begin
      NoteNextHost(n,g);
      { 0.9: say clearly whether the server delivered a new turn }
      if (before<>'-') and (GameTurn(g)=before) then
        WriteLn('HINWEIS: Der Server hat wieder Zug ',before,' geliefert - der Host ist noch nicht gelaufen.')
      else WriteLn('Zug ',GameTurn(g),' geholt.');
    end;
    Fetch:=True;
  end;

{ 0.17: a game without randmax.ini gets the template of the distribution
  (randmax.ini.beispiel next to randmax64.exe) before Randgen64 runs for the
  first time - Randgen64 then keeps its first and third section.  The lines
  for the Federation and the Cyborg are switched on by the race of the game.
  An existing randmax.ini is never touched. }
procedure InitRandmaxIni (const g:TGame);
  var dst, src : string;
      L : TStringList;
      f : TIniFile;
      race, i : integer;
      t : string;
  begin
    dst:=IncludeTrailingPathDelimiter(GamePath(g))+'randmax.ini';
    if FileExists(dst) then Exit;
    src:=ExtractFilePath(AbsPath(Randmax64))+'randmax.ini.beispiel';
    if not FileExists(src) then Exit;
    WriteLn('Lege randmax.ini aus der Vorlage an (',src,').');
    if DryRun then Exit;
    race:=0;
    if FileExists(IncludeTrailingPathDelimiter(GamePath(g))+'VPA64NU.INI') then
    begin
      f:=TIniFile.Create(IncludeTrailingPathDelimiter(GamePath(g))+'VPA64NU.INI');
      try race:=f.ReadInteger('GAME','Race',0); finally f.Free end;
    end;
    L:=TStringList.Create;
    try
      try
        L.LoadFromFile(src);
        for i:=0 to L.Count-1 do
        begin
          t:=L[i];
          if (race=1) and ((Copy(t,1,9)='# ctr 200') or (Copy(t,1,9)='# ntr 200')) then L[i]:=Copy(t,3,Length(t));
          if (race=6) and (Copy(t,1,5)='# bag') then L[i]:=Copy(t,3,Length(t));
          if (race=6) and (Copy(t,1,7)='mnt 100') then L[i]:='mnt 20     # Cyborg: Hoechststeuer Eingeborene 20 %';
        end;
        L.SaveToFile(dst);
        if race=1 then WriteLn('  Foederation: ctr 200 und ntr 200 eingeschaltet.');
        if race=6 then WriteLn('  Cyborg: mnt 20 und bag eingeschaltet.');
      except
        on e:Exception do WriteLn('  FEHLER: ',e.Message);
      end;
    finally
      L.Free;
    end;
  end;

procedure RunRandmax (const g:TGame);
  var args : array of string;
      opt  : TStringList;
      i, rc : integer;
      hasS : boolean;
  begin
    opt:=TStringList.Create;
    try
      opt.Delimiter:=' ';
      { 0.7: Randgen64 first - it brings the planet lines of randmax.ini up to date }
      if g.Randgen then
      begin
        if not FileExists(ExePath(Randgen64)) and not DryRun then
          WriteLn('Randgen64 nicht gefunden (',ExePath(Randgen64),') - Randmax64 laeuft ohne.')
        else begin
          InitRandmaxIni(g);                 { 0.17 }
          opt.DelimitedText:=g.RandgenOptions;
          { 0.17: the computed value for the safetax limit unless the game names its own }
          hasS:=False;
          for i:=0 to opt.Count-1 do
            if (Length(opt[i])>=2) and (opt[i][1] in ['-','/']) and (opt[i][2] in ['s','S']) then hasS:=True;
          if not hasS then opt.Add('-s5');
          SetLength(args,opt.Count+2);
          args[0]:=GamePath(g);
          args[1]:='-p'+IntToStr(g.Player);
          for i:=0 to opt.Count-1 do args[i+2]:=opt[i];
          rc:=Run(ExtractFilePath(AbsPath(Randgen64)),AbsPath(Randgen64),args);
          if rc<>0 then
          begin
            WriteLn('Randgen64 fehlgeschlagen (Code ',rc,') - Randmax64 wird nicht gestartet.');
            Exit;
          end;
        end;
      end;
      opt.Clear;
      opt.DelimitedText:=g.RandmaxOptions;
      { 0.18: always for the own player only.  The planet file of a planets.nu
        game also holds planets of others that were merely seen; without -p
        Randmax worked on those too and ended with runtime error 207. }
      hasS:=False;
      for i:=0 to opt.Count-1 do
        if (Length(opt[i])>=2) and (opt[i][1] in ['-','/']) and (opt[i][2] in ['p','P']) then hasS:=True;
      if not hasS then opt.Insert(0,'-p'+IntToStr(g.Player));
      SetLength(args,opt.Count+1);
      for i:=0 to opt.Count-1 do args[i]:=opt[i];
      args[opt.Count]:=GamePath(g);
      rc:=Run(ExtractFilePath(AbsPath(Randmax64)),AbsPath(Randmax64),args);
      if rc<>0 then
      begin
        WriteLn;
        WriteLn('FEHLER: Randmax64 ist mit Code ',rc,' abgebrochen - die Planeten wurden NICHT bearbeitet.');
      end;
    finally
      opt.Free;
    end;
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
          old:=Pos('[VCRS]',UpperCase(sl.Text))=0;   { 0.16: written by c2nu.pl 0.4.19 and later }
        except
          old:=True;
        end;
      finally
        sl.Free;
      end;
    end;
    if not old then Exit;
    WriteLn('VPA64NU.INI ist aelter als diese Version - sie wird aus dem gespeicherten Zug neu geschrieben.');
    if Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'nuini'])<>0 then
      WriteLn('HINWEIS: Das hat nicht geklappt. Sternkarte und Wurmloecher erscheinen erst nach dem naechsten Abholen.');
  end;

procedure MarkSeen (n:integer; const g:TGame); forward;      { 0.19 }

{ 0.20: the turn was marked done ([T]) - also before a change in VPA64 }
function WasReady (const g:TGame) : boolean;
  begin
    WasReady:=(g.Status='fertig') or (g.Status='hostlauf') or (g.Status='geaendert-fertig');
  end;

{ 0.20: say what is still to do after VPA64 ran on its own ([V]) }
procedure PlayHint (const g:TGame);
  begin
    if g.Status='geaendert-fertig' then
      WriteLn('HINWEIS: Die Aenderungen sind noch nicht auf dem Server - mit [U] hochladen.',sLineBreak,
              '         Der Zug war schon fertig gemeldet; nach dem Hochladen meldet die Suite ihn wieder fertig.')
    else if g.Status='geaendert' then
      WriteLn('HINWEIS: Die Aenderungen sind noch nicht auf dem Server - mit [U] hochladen',
              IfThen(g.Host='NU',', dann mit [T] fertig melden.','.'));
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
      rc:=Run(vdir,AbsPath(Vpa64),args);
    finally
      opt.Free;
    end;
    Play:=rc=0;
    LastPlayOk:=rc=0;
    if rc<>0 then begin WriteLn('VPA64 wurde mit Code ',rc,' beendet.'); Exit end;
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

function Upload (n:integer; var g:TGame) : boolean;
  var gd, trn, dst : string;
      rc : integer;
  begin
    gd:=GamePath(g);
    if g.Host='NU' then rc:=Run(gd,ExePath(Perl),[AbsPath(C2nu),'maketurn'])
    else if g.Host='PCC' then rc:=Run(gd,ExePath(Perl),[AbsPath(C2connect),'trn',IntToStr(g.Player)])
    else begin
      trn:=IncludeTrailingPathDelimiter(gd)+'PLAYER'+IntToStr(g.Player)+'.TRN';
      dst:=IncludeTrailingPathDelimiter(AbsPath(g.Outbox))+'player'+IntToStr(g.Player)+'.trn';
      WriteLn('Kopiere ',trn,' nach ',dst);
      rc:=0;
      if not DryRun then
      begin
        if not FileExists(trn) then begin WriteLn('FEHLER: keine TRN-Datei - erst mit VPA64 spielen und speichern'); rc:=-1 end
        else begin
          ForceDirectories(AbsPath(g.Outbox));
          CopyFileSimple(trn,dst);
        end;
      end;
    end;
    Upload:=rc=0;
    if rc<>0 then begin WriteLn('Hochladen fehlgeschlagen (Code ',rc,').'); Exit end;
    if g.Host<>'NU' then begin SetStatus(n,g,'gesendet'); Exit end;
    { 0.20: planets.nu - a turn that was marked done is marked again }
    if WasReady(g) then
    begin
      if Run(gd,ExePath(Perl),[AbsPath(C2nu),'ready'])=0 then
      begin
        SetStatus(n,g,'fertig');
        WriteLn('Hochgeladen und wieder fertig gemeldet.');
      end
      else begin
        SetStatus(n,g,'gespielt');
        WriteLn('Hochgeladen, aber das Fertigmelden ging nicht - mit [T] nochmal.');
      end;
    end
    else begin
      SetStatus(n,g,'gespielt');
      WriteLn('Hochgeladen. Mit [T] fertig melden.');
    end;
  end;

procedure Login (const g:TGame);
  var user, pw, script : string;
  begin
    if g.Host='FILE' then begin WriteLn('Dieses Spiel hat keinen Server.'); Exit end;
    WriteLn('Die Anmeldung laeuft ueber c2nu.pl / c2connect.pl. Das Skript speichert den');
    WriteLn('Zugangsschluessel im Spielverzeichnis. Benutzername und Passwort werden dem');
    WriteLn('Skript auf der Befehlszeile uebergeben und von der Suite nicht gespeichert.');
    user:=Ask('Benutzername: ');
    if user='' then Exit;
    pw:=Ask('Passwort (wird angezeigt): ');
    if pw='' then Exit;
    if g.Host='NU' then script:=AbsPath(C2nu) else script:=AbsPath(C2connect);
    if not DryRun then ForceDirectories(GamePath(g));
    if DryRun then WriteLn('> [',GamePath(g),'] ',ExePath(Perl),' ',script,' login ',user,' ***')
    else begin
      { not through Run: the password must not be echoed }
      SetCurrentDir(GamePath(g));
      try
        ExecuteProcess(ExePath(Perl),[script,'login',user,pw]);
        RestoreConsole;
      except
        on e:Exception do WriteLn('FEHLER: ',e.Message);
      end;
      SetCurrentDir(BaseDir);
    end;
  end;

procedure ServerList (const g:TGame);
  begin
    if g.Host='NU' then Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'list'])
    else if g.Host='PCC' then Run(GamePath(g),ExePath(Perl),[AbsPath(C2connect),'list'])
    else WriteLn('Dieses Spiel hat keinen Server.');
  end;

{ ------------------------------------------------------------------ menus }

{ ---------------------------------------------- 0.15: is a new turn there? }

{ run a program without showing it and return what it printed }
function RunCapture (const workdir, exe:string; const args:array of string; out text:string) : boolean;
  var pr  : TProcess;
      buf : array [0..4095] of char;
      n,i : integer;
      t0  : QWord;
  begin
    RunCapture:=False; text:='';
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
            if GetTickCount64-t0>30000 then begin pr.Terminate(1); Break end;   { the server does not answer }
          end;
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

procedure CheckGame (n:integer; const g:TGame);
  var txt, line : string;
      L : TStringList;
      i : integer;
  begin
    if (n<1) or (n>200) or (g.Host<>'NU') or (g.HostId='') then Exit;
    if not DirectoryExists(GamePath(g)) then Exit;
    if not FileExists(IncludeTrailingPathDelimiter(GamePath(g))+'c2nu.ini') then Exit;   { never logged in here }
    if not RunCapture(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'info',g.HostId,'--brief'],txt) then Exit;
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
      if g.Host='NU' then WriteLn('(noch kein Zug geholt - der Simulator startet ohne die Kaempfe dieses Spiels)')
      else WriteLn('(nur bei planets.nu bekommt der Simulator die Kaempfe des Zugs)');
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
        WriteLn('Kampfsimulator gestartet.');
      except
        on e:Exception do WriteLn('FEHLER: ',VcrSim,' laesst sich nicht starten (',e.Message,')');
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
    RaceShort:='Spieler '+IntToStr(r);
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
      WriteLn('Noch keine Nachrichten gespeichert (VPA64CHAT.TXT fehlt) - erst den Zug holen.');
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
      all:=UpperCase(Ask(IfThen(newc>0,IntToStr(newc)+' neue Nachricht(en). ','')+
                         '[Enter] nur neue und die letzten 15, [A] alle, [D] ohne Diplomatie-Meldungen: '));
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
        if F[3]='O' then head:='an '+RaceShort(g,r)
        else if F[3]='P' then head:=RaceShort(g,r)+' an alle'
        else head:=IfThen(Copy(F[0],1,1)='m','Diplomatie',RaceShort(g,r));
        head:='Zug '+F[1]+IfThen(F[2]<>'',' '+F[2],'')+'  '+head;
{$ifdef windows}
        if con then
          if isnew then SetConsoleTextAttribute(h,FOREGROUND_GREEN or FOREGROUND_RED or FOREGROUND_INTENSITY)
          else if F[3]='O' then SetConsoleTextAttribute(h,FOREGROUND_BLUE or FOREGROUND_GREEN or FOREGROUND_INTENSITY);
{$endif}
        WriteLn(IfThen(isnew,'NEU ','    ')+head);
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
      if shown=0 then WriteLn('Keine Nachrichten.');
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
    WriteLn('Antworten: in VPA64 mit Alt-D, dann Enter auf dem Spieler.');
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
        if verbose then WriteLn('Frage planets.nu nach Spiel ',i,' (',g.Title,') ...');
        CheckGame(i,g);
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
    WriteLn(Format('%-3s %-14s %-5s %-10s %-3s %-4s %-16s %s',['Nr','Verzeichnis','Host','Spiel','Sp','Zug','Status','naechster Host in']));
    WriteLn(StringOfChar('-',78));
    for i:=1 to Count do
    begin
      LoadGame(i,g);
      st:=g.Status;
      if NewTurnThere(i,g) then           { 0.15 }
      begin
        st:='NEU: Zug '+IntToStr(SrvTurn[i]);
        any:=True;
{$ifdef windows}
        if con then SetConsoleTextAttribute(h,FOREGROUND_GREEN or FOREGROUND_INTENSITY);
{$endif}
        if NewMsgThere(i,g) then st:=st+' +Msg';       { 0.19 }
      end
      else if NewMsgThere(i,g) then                    { 0.19: a player wrote }
      begin
        st:='NEUE NACHRICHT';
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
    if any then WriteLn('Neuer Zug liegt bereit: Nummer des Spiels eingeben, dann [G].');
    if Count=0 then WriteLn('(noch keine Spiele - [N] legt eines an, [I] uebernimmt VGAPSUIT.INI)');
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
            WriteLn('  uebersprungen (Pfad ausserhalb des Spielordners): ',name);
            Inc(skipped);
            Continue;
          end;
          if FileExists(dir+StringReplace(name,'/',PathDelim,[rfReplaceAll])) then begin Inc(skipped); Continue end;
          want.Add(name);
        end;
        if want.Count>0 then u.UnZipFiles(want);
        n:=want.Count;
        Write('startup.zip entpackt (',zn,'): ',n,' Dateien');
        if skipped>0 then Write(', ',skipped,' uebersprungen (schon vorhanden)');
        WriteLn('.');
      except
        on e:Exception do WriteLn('FEHLER beim Entpacken von ',zn,': ',e.Message);
      end;
    finally
      want.Free;
      u.Free;
    end;
  end;

procedure NewGame;
  var g : TGame;
      s : string;
  begin
    WriteLn; WriteLn('Neues Spiel anlegen (leere Eingabe bricht ab)');
    g.Dir:=Ask('Verzeichnis unter "'+GamesDir+'": ');
    if g.Dir='' then Exit;
    g.Title:=g.Dir;
    s:=UpperCase(Ask('Host: [N] planets.nu  [P] PlanetsCentral  [F] RST-Dateien: '));
    if s='' then Exit;
    case s[1] of
      'N' : g.Host:='NU';
      'P' : g.Host:='PCC';
      else  g.Host:='FILE';
    end;
    if g.Host='NU' then g.HostId:=Ask('Spielnummer bei planets.nu: ')
    else if g.Host='PCC' then g.HostId:=Ask('Pfad auf dem Server (u/benutzer/...): ')
    else g.HostId:='';
    g.Player:=StrToIntDef(Ask('Spielernummer (1-11): '),1);
    g.Randmax:=UpperCase(Ask('Randmax64 vor dem Spielen laufen lassen? [J/N]: '))='J';
    g.RandmaxOptions:='';
    g.Randgen:=g.Randmax; g.RandgenOptions:='-d21'; g.NextHostAt:='';
    g.HostDays:='SMTWTFS'; g.HostTime:='00:00';
    g.Status:='neu';
    g.Inbox:=''; g.RstFile:=''; g.Outbox:='';
    if g.Host='FILE' then
    begin
      g.Inbox:=Ask('Ordner, in dem die RST-Datei ankommt: ');
      g.RstFile:=Ask('Name der RST-Datei (z. B. player'+IntToStr(g.Player)+'.rst): ');
      g.Outbox:=Ask('Ordner fuer die TRN-Datei: ');
    end;
    Inc(Count);
    PutInt('Global','Count',Count);
    SaveGame(Count,g);
    if not DryRun then
    begin
      ForceDirectories(GamePath(g));
      UnpackStartup(GamePath(g));
    end;
    WriteLn('Spiel ',Count,' angelegt: ',GamePath(g));
    if g.Host<>'FILE' then WriteLn('Als Naechstes im Spielmenue [L] Anmelden, dann [H] Zug holen.');
  end;

{ take the games over from the INI of the batch suite }
procedure ImportVgapSuit;
  var old : TIniFile;
      fn, s, ph : string;
      i, nr, added : integer;
      g : TGame;
  begin
    fn:=Ask('Pfad zur VGAPSUIT.INI: ');
    if fn='' then Exit;
    if not FileExists(fn) then begin WriteLn('Nicht gefunden: ',fn); Exit end;
    old:=TIniFile.Create(fn);
    added:=0;
    try
      nr:=old.ReadInteger('Global','Nr',0);
      for i:=1 to nr do
      begin
        s:='Spiel'+IntToStr(i);
        g.Dir:=old.ReadString(s,'game','');
        if g.Dir='' then Continue;
        g.Title:=g.Dir;
        ph:=UpperCase(old.ReadString(s,'phost','n'));
        if ph='NU' then g.Host:='NU' else if ph='PCC' then g.Host:='PCC' else g.Host:='FILE';
        g.HostId:=old.ReadString(s,'Name','');
        g.Player:=old.ReadInteger(s,'gnr',1);
        g.Randmax:=(g.Host<>'FILE');
        g.RandmaxOptions:='';
        g.HostDays:=old.ReadString(s,'hostdays','');
        g.HostTime:=old.ReadString(s,'hosttime','');
        g.Status:='uebernommen';
        g.Inbox:=''; g.RstFile:=''; g.Outbox:='';
        if g.Host='FILE' then
        begin
          g.HostId:='';
          g.Inbox:='Up-Down'; g.Outbox:='Up-Down';
          g.RstFile:=old.ReadString(s,'gdir','');
        end;
        Inc(Count); Inc(added);
        SaveGame(Count,g);
      end;
      PutInt('Global','Count',Count);
      finally
      old.Free;
    end;
    WriteLn(added,' Spiele uebernommen. Die Spielverzeichnisse selbst wurden nicht angefasst;');
    WriteLn('"GamesDir" in ',IniName,' muss auf den Ordner zeigen, in dem sie liegen.');
  end;

procedure CheckSetup;
  procedure Chk (const what, p:string; needed:boolean);
    begin
      if FileExists(ExePath(p)) then WriteLn('  ok      ',what,': ',ExePath(p))
      else if needed then WriteLn('  FEHLT   ',what,': ',ExePath(p))
      else WriteLn('  fehlt   ',what,': ',ExePath(p),'  (nur fuer manche Spiele noetig)');
    end;
  begin
    WriteLn('Pruefung der Einstellungen in ',IniName,':');
    Chk('VPA64',Vpa64,True);
    Chk('Randmax64',Randmax64,False);
    Chk('Randgen64',Randgen64,False);
    Chk('Perl',Perl,False);
    Chk('c2nu.pl (planets.nu)',C2nu,False);
    Chk('c2connect.pl (PlanetsCentral)',C2connect,False);
    if DirectoryExists(AbsPath(GamesDir)) then WriteLn('  ok      Spieleordner: ',AbsPath(GamesDir))
                                           else WriteLn('  FEHLT   Spieleordner: ',AbsPath(GamesDir));
    { 0.19: RESOURCE.PLN belongs next to vpa64.exe (VPA64 also finds it one folder up) }
    if FileExists(ExtractFilePath(ExePath(Vpa64))+'RESOURCE.PLN') then
      WriteLn('  ok      RESOURCE.PLN: ',ExtractFilePath(ExePath(Vpa64)),'RESOURCE.PLN')
    else if FileExists(BaseDir+'RESOURCE.PLN') then WriteLn('  ok      RESOURCE.PLN: ',BaseDir,'RESOURCE.PLN')
    else WriteLn('  FEHLT   RESOURCE.PLN: ',ExtractFilePath(ExePath(Vpa64)),'RESOURCE.PLN  (ohne sie startet VPA64 nicht)');
    if not FileExists(ExePath(Perl)) then
    begin
      WriteLn('  Hinweis: Perl braucht man fuer planets.nu und PlanetsCentral. Ein portables Perl');
      WriteLn('  nach perl\ entpacken (siehe perl\LIESMICH.txt), den Pfad bei "Perl=" eintragen');
      WriteLn('  oder Perl in den Suchpfad (PATH) aufnehmen.');
    end;
    WriteLn('  Gemeinsame Dateien (PLANET.NM, RACE.NM, *SPEC.DAT, TRUEHULL.DAT ...) sucht VPA64 im');
    WriteLn('  Spielordner, dann in vpa64\ und dann hier in ',BaseDir);
  end;

{ 0.8: [T] of VGAPSUIT.BAT - "c2nu.pl runhost" marks the turn as done and
  asks planets.nu to run the host (games that turn "when you are ready") }
procedure RunHost (n:integer; var g:TGame);
  var rc : integer;
  begin
    if g.Host<>'NU' then
    begin
      WriteLn('Den Host von hier aus starten geht nur bei planets.nu.');
      Exit;
    end;
    WriteLn('Der Zug wird bei planets.nu als fertig gemeldet und der Host gestartet.');
    if (g.Status='geaendert') or (g.Status='geaendert-fertig') then
      WriteLn('ACHTUNG: In VPA64 wurde seit dem letzten Hochladen etwas geaendert - erst [U].');
    { 0.20: first only "done" - that works in every game; starting the host
      only where the server lets this player do it }
    rc:=Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'ready']);
    if rc<>0 then begin WriteLn('Fertigmelden fehlgeschlagen (Code ',rc,').'); Exit end;
    SetStatus(n,g,'fertig');
    rc:=Run(GamePath(g),ExePath(Perl),[AbsPath(C2nu),'runhost']);
    if rc=0 then WriteLn('Fertig gemeldet, Host gestartet. Mit [H] den neuen Zug holen.')
    else WriteLn('Fertig gemeldet. Den Host hat der Server nicht gestartet (das darf meist nur der Spielleiter).');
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
        on e:Exception do WriteLn('FEHLER: ',IniName,' kann nicht geschrieben werden: ',e.Message);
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
procedure DeleteGame;
  var n, i, files : integer;
      g, o   : TGame;
      c, dir, zn, games : string;
      bytes  : Int64;
      shared, inside : boolean;
      z      : TZipper;
  begin
    if Count=0 then begin WriteLn('Es gibt kein Spiel.'); Exit end;
    n:=StrToIntDef(Ask('Welches Spiel loeschen (Nr, Enter = abbrechen)? '),0);
    if (n<1) or (n>Count) then begin WriteLn('Abgebrochen.'); Exit end;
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
    WriteLn('Spiel ',n,': ',g.Title,'   Host: ',g.Host,' ',g.HostId,'   Spieler: ',g.Player);
    WriteLn('Verzeichnis: ',dir);
    if DirectoryExists(dir) then WriteLn('             ',files,' Dateien, ',bytes div 1024,' KB (mit den Sicherungen in ARCH)')
                            else WriteLn('             (nicht vorhanden)');
    WriteLn;
    WriteLn('[L] Nur aus der Liste nehmen - alle Dateien bleiben');
    if not DirectoryExists(dir) then
    else if shared then WriteLn('    (Das Verzeichnis wird von einem weiteren Spiel benutzt und bleibt.)')
    else if not inside then WriteLn('    (Das Verzeichnis liegt nicht im Spieleordner - die Suite loescht es nicht.)')
    else WriteLn('[A] Aus der Liste nehmen UND das Verzeichnis mit allen Dateien loeschen');
    c:=UpperCase(Ask('? (Enter = abbrechen) '));
    if (c='A') and DirectoryExists(dir) and inside and not shared then
    begin
      WriteLn;
      WriteLn('Das loescht ',files,' Dateien endgueltig, auch Zugdateien, Datenbank und Sicherungen.');
      if Ask('Zur Bestaetigung den Verzeichnisnamen eintippen ('+ExtractFileName(dir)+'): ')<>ExtractFileName(dir) then
        begin WriteLn('Name stimmt nicht - nichts geloescht.'); Exit end;
      if UpperCase(Ask('Vorher alles als ZIP nach '+games+PathDelim+'_geloescht sichern? [J/n] '))<>'N' then
      begin
        zn:=games+PathDelim+'_geloescht'+PathDelim+ExtractFileName(dir)+'-'+FormatDateTime('yyyymmdd-hhnnss',Now)+'.zip';
        WriteLn('Sicherung nach ',zn);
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
                WriteLn('FEHLER bei der Sicherung: ',e.Message,' - nichts geloescht.');
                Exit;
              end;
            end;
          finally
            z.Free;
          end;
          if (files>0) and not FileExists(zn) then begin WriteLn('Sicherung fehlt - nichts geloescht.'); Exit end;
        end;
      end;
      if DryRun then begin WriteLn('(Probelauf: nichts geloescht)'); Exit end;
      if not RemoveGameSection(n) then Exit;
      if DeleteTree(dir) then WriteLn('Spiel aus der Liste genommen, Verzeichnis geloescht.')
      else WriteLn('Spiel aus der Liste genommen. Einige Dateien liessen sich nicht loeschen (noch geoeffnet?): ',dir);
    end
    else if c='L' then
    begin
      if DryRun then begin WriteLn('(Probelauf: nichts geaendert)'); Exit end;
      if RemoveGameSection(n) then WriteLn('Spiel aus der Liste genommen. Die Dateien liegen weiter in ',dir);
    end
    else begin WriteLn('Abgebrochen.'); Exit end;
    FillChar(SrvTurn,SizeOf(SrvTurn),0); FillChar(SrvNoted,SizeOf(SrvNoted),0);
    FillChar(SrvMsg,SizeOf(SrvMsg),0); FillChar(SrvMsgNoted,SizeOf(SrvMsgNoted),0);
    LastCheck:=0;                       { the numbers have moved: ask again }
  end;

procedure GameMenu (n:integer);
  var g : TGame;
      c : string;
  begin
    repeat
      LoadGame(n,g);
      ClearScreen;
      WriteLn('VPA64 Suite ',SuiteVersion,IfThen(DryRun,'   (Probelauf: Befehle werden nur angezeigt)',''));
      WriteLn;
      WriteLn('Spiel ',n,': ',g.Title,'   Host: ',g.Host,' ',g.HostId,'   Spieler: ',g.Player,
              '   Zug: ',GameTurn(g),'   Status: ',g.Status);
      if (Length(NextHost(g))>=7) and (Pos('T ',NextHost(g))>0) and (NextHost(g)[1] in ['0'..'9']) then
      begin
        Write('Naechster Hostlauf in ',NextHost(g),' (Tage Std:Min)');
        if (g.NextHostAt<>'') and (g.NextHostAt[1] in ['0'..'9']) then Write(', am ',g.NextHostAt,' laut planets.nu beim letzten Holen');
        WriteLn;
      end
      else if NextHost(g)<>'' then WriteLn('Naechster Hostlauf: ',NextHost(g));
      WriteLn('Verzeichnis: ',GamePath(g));
      if NewTurnThere(n,g) then WriteLn('Auf planets.nu liegt Zug ',SrvTurn[n],' bereit - mit [G] holen und spielen.');   { 0.15 }
      if NewMsgThere(n,g) then WriteLn('Ein Mitspieler hat geschrieben - mit [M] lesen.');   { 0.19, 0.20 }
      WriteLn;
      WriteLn('[G] Holen',IfThen(g.Randmax,IfThen(g.Randgen,', Randgen64, Randmax64',', Randmax64'),''),', spielen, hochladen (alles nacheinander)');
      WriteLn('[T] Zug fertig melden (planets.nu; startet den Host, wo man das darf)');
      WriteLn;
      WriteLn('[H] Zug holen               [R] ',IfThen(g.Randgen,'Randgen64 + Randmax64','Randmax64 laufen lassen'));
      WriteLn('[V] VPA64 starten           [U] Zug hochladen');
      WriteLn;
      WriteLn('[L] Anmelden am Server      [S] Spieleliste vom Server');
      WriteLn('[B] Sicherung jetzt         [E] randmax.ini bearbeiten');
      WriteLn('[M] Nachrichten lesen',IfThen(NewMsgThere(n,g),' (NEU) ','       '),
              IfThen(FileExists(VcrSim),'[K] Kampfsimulator (Kaempfe des Zugs)',''));
      WriteLn('[P] Spielparameter in ',IniName,' bearbeiten');
      WriteLn;
      WriteLn('[Z] Zurueck zur Spieleliste [Q] Ende');
      c:=UpperCase(Ask('? '));
      if c='' then Continue;                     { 0.9: empty input just shows the menu again }
      if c='G' then
      begin
        { 0.9: fetch, Randgen64/Randmax64, play, upload; every step only if the one before worked }
        if Fetch(n,g) then
        begin
          if g.Randmax then RunRandmax(g);
          Pause;                         { 0.18: read what fetch, Randgen64 and Randmax64 said before VPA64 covers it }
          if Play(n,g) then
          begin
            Upload(n,g);                 { 0.20: says itself what comes next }
          end
          else WriteLn('Nicht hochgeladen.');
        end;
      end
      else if c='H' then Fetch(n,g)
      else if c='V' then begin if Play(n,g) then PlayHint(g) end
      else if c='R' then RunRandmax(g)
      else if c='U' then Upload(n,g)
      else if c='L' then Login(g)
      else if c='S' then ServerList(g)
      else if c='B' then Backup(g)
      else if c='T' then RunHost(n,g)
      else if c='M' then ShowMessages(n,g)          { 0.20 }
      else if (c='K') and FileExists(VcrSim) then StartVcrSim(g)   { 0.20 }
      else if c='E' then Run('',ExePath(Editor),[IncludeTrailingPathDelimiter(GamePath(g))+'randmax.ini'])
      else if c='P' then
      begin
        Run('',ExePath(Editor),[BaseDir+IniName]);
        Ini.Free; Ini:=TIniFile.Create(BaseDir+IniName); Ini.CacheUpdates:=True; LoadGlobal;
      end
      else if (c<>'Z') and (c<>'Q') then WriteLn('Unbekannte Eingabe: ',c);
      if c='Q' then QuitAll:=True;
      { the next menu clears the screen: wait, so that the output can be read.
        0.11: not after VPA64 and the editor - there is nothing to read then }
      if (c<>'Z') and (c<>'Q') and (c<>'E') and (c<>'P') and not ((c='V') and LastPlayOk and not (g.Status='geaendert') and not (g.Status='geaendert-fertig')) and (c<>'K') then Pause;
    until (c='Z') or (c='Q');
  end;

procedure MainMenu;
  var c : string;
      n, wait : integer;
      timedOut : boolean;
  begin
    repeat
      { 0.15: ask the server when the time has come (and once at the start) }
      if (AutoCheckMin>0) and ((LastCheck=0) or (SecondsBetween(Now,LastCheck)>=AutoCheckMin*60)) then
      begin
        if LastCheck=0 then WriteLn('Frage planets.nu nach neuen Zuegen ...');
        CheckAllGames(False);
      end;
      ClearScreen;
      WriteLn('VPA64 Suite ',SuiteVersion,IfThen(DryRun,'   (Probelauf: Befehle werden nur angezeigt)',''));
      WriteLn('VPA (c) Alex V. Ivlev, VPA Team   Randmax (c) S. Pietsch, T. Voigt');
      WriteLn('64-Bit-Neufassung 2026: Steffen Frey und Claude.ai');
      WriteLn;
      ShowGames;
      WriteLn;
      if LastCheck>0 then
      begin
        Write('planets.nu zuletzt gefragt um ',FormatDateTime('hh:nn',LastCheck));
        if AutoCheckMin>0 then Write(', wieder in ',AutoCheckMin,' Min.');
        WriteLn('   [A] jetzt fragen');
        WriteLn;
      end;
      WriteLn('[Nr] Spiel waehlen   [N] Neues Spiel   [D] Spiel loeschen');
      WriteLn('[I] VGAPSUIT.INI uebernehmen   [C] Einstellungen pruefen');
      WriteLn('[P] ',IniName,' bearbeiten   [Q] Ende');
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
      else if c='I' then begin ImportVgapSuit; Pause end
      else if c='C' then begin CheckSetup; Pause end
      else if c='P' then
      begin
        Run('',ExePath(Editor),[BaseDir+IniName]);
        Ini.Free; Ini:=TIniFile.Create(BaseDir+IniName); Ini.CacheUpdates:=True; LoadGlobal;
      end
      else if c<>'Q' then begin WriteLn('Unbekannte Eingabe: ',c); Pause end;
    until (c='Q') or QuitAll;
  end;

var i : integer;
begin
  BaseDir:=ExtractFilePath(ParamStr(0));
  for i:=1 to ParamCount do
    if UpperCase(ParamStr(i))='/DRY' then DryRun:=True;
  SaveConsole;
  SetConsoleIcon(True);
  Ini:=TIniFile.Create(BaseDir+IniName);
  Ini.CacheUpdates:=True;
  LoadGlobal;
  if not FileExists(BaseDir+IniName) then
  begin
    if FileExists(BaseDir+IniName+'.beispiel') then
    begin                       { the template of the distribution, with remarks }
      CopyFileSimple(BaseDir+IniName+'.beispiel',BaseDir+IniName);
      Ini.Free; Ini:=TIniFile.Create(BaseDir+IniName); Ini.CacheUpdates:=True;
      LoadGlobal;
      WriteLn(IniName,' aus ',IniName,'.beispiel angelegt.');
    end
    else begin
      SaveGlobalDefaults;
      WriteLn(IniName,' mit Vorgaben angelegt.');
    end;
  end;
  MainMenu;
  SetConsoleIcon(False);
  Ini.CacheUpdates:=False;
  Ini.Free;
end.
