# ==== 4.1.73 (A1): util.dat fixes + file transfer hardening, CrystalsPreferDeserts, PHost movement
#      rounding, chunnel rules per host, start: QuickEdit off, no DirectDraw mode scan, early start log ====
# Parts of the PHost rules are derived from PCC2ng (C) Stefan Reuther & contributors (PCC II License):
#   game/map/shippredictor.cpp computeMovementStep, game/map/chunnelmission.cpp,
#   game/hostversion.cpp isValidChunnelDistance2 / getMinimumFuelToInitiateChunnel,
#   game/v3/attachmentunpacker.cpp KIND_MAP / hasInvalidCharacter.

# ---------------------------------------------------------------- msgread.pas
f = 'vpa/msgread.pas'; s = load(f)

# (5) file name check for util.dat file transfers (type 27/34; A3 reuses it for type 59)
s = lit(f, "PROCEDURE ReadMessages (race:byte; lookmsg:boolean);\n", """{4.1.73: names of files sent in UTIL.DAT (type 27, 34, 59) are checked before anything is written.
  Refused: path parts (\\ / : ..), drive letters, characters outside ASCII 33..126, names longer
  than 8.3, executables and the files of the game and of VPA64 itself.  The list follows
  game/v3/attachmentunpacker.cpp (KIND_MAP, hasInvalidCharacter), derived from PCC2ng
  (C) Stefan Reuther & contributors, PCC II License.}
function TransferWildMatch (const pat,nam:string; pi,ni:integer) : boolean;
  begin
    while pi<=Length(pat) do
    begin
      if pat[pi]='*' then
      begin
        while (pi<=Length(pat)) and (pat[pi]='*') do inc(pi);
        if pi>Length(pat) then begin TransferWildMatch:=True; Exit end;
        while ni<=Length(nam) do
        begin
          if TransferWildMatch(pat,nam,pi,ni) then begin TransferWildMatch:=True; Exit end;
          inc(ni);
        end;
        TransferWildMatch:=False; Exit;
      end;
      if ni>Length(nam) then begin TransferWildMatch:=False; Exit end;
      if (pat[pi]<>'?') and (pat[pi]<>nam[ni]) then begin TransferWildMatch:=False; Exit end;
      inc(pi); inc(ni);
    end;
    TransferWildMatch:=ni>Length(nam);
  end;

function IsSafeTransferName (const name:string) : boolean;
  const NBad = 60;
        Bad  : array [1..NBad] of string[12] = (
          '*.EXE','*.COM','*.BAT','*.OVR','*.SYS','*.DLL','*.CMD','*.PS1','*.VBS','*.JS',
          '*.SCR','*.PIF','*.LNK','*.MSI','*.CPL','*.HTA','*.WSF','*.REG','*.Q','*.QC',
          '*.INI','*.DB','*.TRN','*.RST','*.LOG','VPA*','VPH*.DLL','WINPLAN*','C2NU.*','C2CONNECT.*',
          'C2RST.TXT','C2TRN.TXT','FIZZ.BIN','KEY.REG','GEN*.DAT','PDATA*.*','SHIP*.DAT','BDATA*.*','CONTROL.DAT','CONTRL*.DAT',
          'KORE*.DAT','SKORE*.DAT','MDATA*.DAT','MESS*.DAT','TARGET*.*','UTIL*.DAT','VCR*.DAT','CMD*.TXT','CONFIG*.CC','CP*.CC',
          'XYPLAN*.DAT','LEECH*.DAT','RESOURCE.PLN','DISTTABL.DAT','PTCPAS.CFG','AUTORUN.INF','SHIP*.DIS','*.CHR','*.HLP','*.MSG');
  var n   : string[80];
      i,d : integer;
  begin
    IsSafeTransferName:=False;
    if (Length(name)=0) or (Length(name)>12) then Exit;
    n:=name;
    d:=0;
    for i:=1 to Length(n) do
    begin
      if (n[i]<=' ') or (n[i]>#126) or (n[i] in ['\\','/',':','*','?','"','<','>','|']) then Exit;
      n[i]:=UpCase(n[i]);
      if n[i]='.' then inc(d);
    end;
    if (Pos('..',n)>0) or (n[1]='.') or (d>1) then Exit;
    i:=Pos('.',n);
    if (i=0) and (Length(n)>8) then Exit;
    if (i>9) or ((i>0) and (Length(n)-i>3)) then Exit;
    for i:=1 to NBad do
      if TransferWildMatch(Bad[i],n,1,1) then Exit;
    IsSafeTransferName:=True;
  end;

PROCEDURE ReadMessages (race:byte; lookmsg:boolean);
""", s)

s = lit(f, """      WriteFile:=No;
      i:=Pos('.',fn);
      if i<>0 then
      begin
        s:=fn;
        Delete(s,1,i);
        if (ls>0) and (Pos(s,'EXE,COM,BAT,OVR,SYS')<>0) then
        begin
          Writeln(#13#10#7'                     !!! SECURITY VIOLATION !!!'#7#13#10+
                  #13#10'An attempt has been made to transmit an executable file via '+UTIL_DAT+'.'+
                  #13#10'This might cause a security breach, virus infection or data destruction.',
                  #13#10'The attempt is denied by VPA. The name of the file was "'+fn+'".'+
                  #13#10'Please report this to your game master immediately!');
          GPause:=Yes;
          Exit;
        end;
      end;
""", """      WriteFile:=No;
      if not IsSafeTransferName(fn) then       {4.1.73: path parts, executables, game and VPA64 files}
      begin
        Writeln(#7'util.dat file transfer refused: ',fn);
        Writeln('  (',UTIL_DAT,' tried to write a file that could damage the game or the program;',
                ' nothing was written - please tell your game master)');
        GPause:=Yes;
        Exit;
      end;
""", s)

# (4) records shorter than VPA's structures (older PHost) must not read into the next record
s = lit(f, "        rep       : RepairRec;                        {4.1.71}\n",
"""        rep       : RepairRec;                        {4.1.71}

    {4.1.73: inside ReadUtilData every BlockRead(f,...) reads at most up to the end of the
      current record (newpos) and fills the rest of the structure with zeros: records of older
      PHost versions are shorter than VPA's structures and must not read into the next record.
      The record header itself is read with System.BlockRead.}
    procedure BlockRead (var ff:file; var buf; count:longint);
      var avail : longint;
      begin
        if count<=0 then Exit;
        FillChar(buf,count,0);
        avail:=newpos-FilePos(ff);
        if avail<count then
          if avail>0 then count:=avail else count:=0;
        if count>0 then System.BlockRead(ff,buf,count);
      end;
""", s)
s = lit(f, "        BlockRead(f,uh,SizeOf(uh),rcount);\n        if rcount < SizeOf(uh) Then Break;\n        newpos := filepos(f) + uh.rsize;\n",
           "        System.BlockRead(f,uh,SizeOf(uh),rcount);     {4.1.73: header outside the record limit}\n        if rcount < SizeOf(uh) Then Break;\n        newpos := filepos(f) + uh.rsize;\n", s)

# type 4: supplies only in the long (35 byte) record
s = lit(f, """                    p.supplies := util_ss.supplies;
                    newpln := newpln OR (NP_Owner OR NP_NTDM_Funds OR NP_MFD_FCode OR NP_Supplies);""",
"""                    if uh.rsize>=SizeOf(util_ss) then           {4.1.73: older PHost: 31 bytes, no supplies}
                    begin
                      p.supplies := util_ss.supplies;
                      newpln := newpln OR (NP_Owner OR NP_NTDM_Funds OR NP_MFD_FCode OR NP_Supplies);
                    end
                    else newpln := newpln OR (NP_Owner OR NP_NTDM_Funds OR NP_MFD_FCode);""", s)

# (1) type 5: "and 128" cleared every flag except the base flag
s = lit(f, """                    if (util_ex.base =1) then
                      TEnd^.data^.eplan[util_ex.pid].activity := TEnd^.data^.eplan[util_ex.pid].activity or 128
                      else TEnd^.data^.eplan[util_ex.pid].activity := TEnd^.data^.eplan[util_ex.pid].activity and 128;""",
"""                    if uh.rsize>=SizeOf(util_ex) then          {4.1.73: base flag only if the record has it}
                    if (util_ex.base =1) then
                      TEnd^.data^.eplan[util_ex.pid].activity := TEnd^.data^.eplan[util_ex.pid].activity or 128
                      else TEnd^.data^.eplan[util_ex.pid].activity := TEnd^.data^.eplan[util_ex.pid].activity and not 128; {4.1.73: was "and 128"}""", s)

# type 19: PHost < 1.3 has no base owner
s = lit(f, "                    if (TEnd^.data^.ship[util_surr.sid]<>NIL) then\n",
           "                    if (TEnd^.data^.ship[util_surr.sid]<>NIL) and (uh.rsize>=SizeOf(util_surr)) then {4.1.73}\n", s)

# type 34: a record shorter than the 13 byte header must not give a huge file size
s = lit(f, "          34    : if lookmsg and (race=player) then\n",
           "          34    : if lookmsg and (race=player) and (uh.rsize>=13) then   {4.1.73}\n", s)

# type 49/50: the score header must be complete, otherwise rsize would wrap around
s = lit(f, "          49, 50: if lookmsg then begin\n",
           "          49, 50: if lookmsg and (uh.rsize>=Sizeof(util_exp)) then begin   {4.1.73}\n", s)
save(f, s)

# ---------------------------------------------------------------- config.pas
# (2) PHost's key is CrystalsPreferDeserts; the old (wrong) name CrystalsLikeDesert still works
f = 'vpa/config.pas'; s = load(f)
s = lit(f, "          key:=cfgKey(ItemPos(s1,KeyNames));\n",
           "          if s1='CRYSTALSPREFERDESERTS' then s1:='CRYSTALSLIKEDESERT';   {4.1.73: PHost's name of the key}\n"
           "          key:=cfgKey(ItemPos(s1,KeyNames));\n", s)
save(f, s)

# ---------------------------------------------------------------- vpadata.pas
f = 'vpa/vpadata.pas'; s = load(f)
# (3) PHost: partial movement rounds away from zero (derived from PCC2ng shippredictor.cpp)
s = lit(f, "  procedure CalcMovePHOST;      {Also includes NU}\n",
"""  {4.1.73: PHost rounds a partial move away from zero and keeps the sign (-10.3 -> -11);
    Ceil gave -10 for ships flying west or south.  Derived from PCC2ng
    (C) Stefan Reuther & contributors, game/map/shippredictor.cpp computeMovementStep.}
  function RoundAway (v:double) : long;
    begin
      if v>=0 then RoundAway:=Ceil(v) else RoundAway:=-Ceil(-v);
    end;

  procedure CalcMovePHOST;      {Also includes NU}
""", s)
s = lit(f, """          if wx=0 then dx:=0 else if (addon.nu) then dx:=Round(wx*_move/_sdist) else dx:=Ceil(wx*_move/_sdist);
          if wy=0 then dy:=0 else if (addon.nu) then dy:=Round(wy*_move/_sdist) else dy:=Ceil(wy*_move/_sdist);""",
"""          if wx=0 then dx:=0 else if (addon.nu) then dx:=Round(wx*_move/_sdist) else dx:=RoundAway(wx*_move/_sdist); {4.1.73}
          if wy=0 then dy:=0 else if (addon.nu) then dy:=Round(wy*_move/_sdist) else dy:=RoundAway(wy*_move/_sdist);""", s)

# (6) chunnel rules per host
s = lit(f, "function  IsAllied(bit:int;r1,r2:int):boolean;\n",
"""function  IsAllied(bit:int;r1,r2:int):boolean;
{4.1.73: chunnel rules per host (derived from PCC2ng chunnelmission.cpp / hostversion.cpp)}
function  ChunnelMinFuel : int;                 { fuel of the initiator: PHost 51, THost/planets.nu 50 }
function  ChunnelDistOK (d2:long) : boolean;    { squared distance initiator - mate }
function  ChunnelOwnerOK (o1,o2:int) : boolean; { owner of initiator o1 and of mate o2 }
""", s)
s = lit(f, "      IsAllied:=FALSE;\nend;\n",
"""      IsAllied:=FALSE;
end;

{4.1.73: chunnel rules per host.  Derived from PCC2ng (C) Stefan Reuther & contributors
  (PCC II License): game/map/chunnelmission.cpp, game/hostversion.cpp.
  PHost: initiator needs 51 kt fuel, distance >= MinimumChunnelDistance, another owner only with
  AllowAlliedChunneling and a full ship alliance both ways.  THost: 50 kt, the host compares
  ERND(Sqrt(d2))>=100, i.e. d2>=9901, same owner only.  planets.nu: as before.}
function ChunnelMinFuel : int;
begin
  if PHOST and not Addon.NU then ChunnelMinFuel:=51 else ChunnelMinFuel:=50;
end;

function ChunnelDistOK (d2:long) : boolean;
begin
  if (not PHOST) and (not Addon.NU) then ChunnelDistOK:=d2>=9901
  else ChunnelDistOK:=d2>=long(MinimumChunnelDistance)*long(MinimumChunnelDistance);
end;

function ChunnelOwnerOK (o1,o2:int) : boolean;
begin
  if o1=o2 then ChunnelOwnerOK:=True
  else if PHOST and not Addon.NU then
  begin
    if (not AllowAlliedChunneling) or (o1<1) or (o1>NUM_RACES) or (o2<1) or (o2>NUM_RACES) then
      ChunnelOwnerOK:=False
    else if (o1=player) or (o2=player) then     { the own alliances are known from UTIL.DAT }
      ChunnelOwnerOK:=(alliance[0,o1,o2]>=2) and (alliance[0,o2,o1]>=2)
    else ChunnelOwnerOK:=True;                   { two other races: not known, as before }
  end
  else ChunnelOwnerOK:=PHOST and AllowAlliedChunneling;   { THost: never; planets.nu: unchanged }
end;
""", s)

# (7) the start log goes on with the clock that TPCompat started (seconds since process creation)
s = lit(f, "    if StartT0=0 then begin StartT0:=t; Rewrite(f) end\n",
           "    if StartT0=0 then StartT0:=StartLogT0;     {4.1.73: same clock as TPCompat.EarlyLog}\n"
           "    if StartT0=0 then begin StartT0:=t; Rewrite(f) end\n", s)
save(f, s)

# ---------------------------------------------------------------- building.pas (host simulation)
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """               if (warp=0) and (fuel>=50) and (damage<DamageLevelForChunnelFail) and
                (_UnderTow(i)=0) then""", """               if (warp=0) and (fuel>=ChunnelMinFuel) and (damage<DamageLevelForChunnelFail) and {4.1.73}
                (_UnderTow(i)=0) then""", s)
s = lit(f, """                      ((owner=TempShips[i]^.owner) or ((Phost)and(AllowAlliedChunneling)) )and
                      (damage<DamageLevelForChunnelFail) and
                      (IsShipFunc3(fh1^,SPC_Chunneling,SPC_ChunnelTarget,-1)) and (_UnderTow(fc)=0) and
                      (Distance2Wrap(xx,yy,x,y)>=MinimumChunnelDistance*MinimumChunnelDistance)""",
"""                      ChunnelOwnerOK(TempShips[i]^.owner,owner) and ((fuel>0) or Addon.NU) and {4.1.73: mate needs fuel}
                      (damage<DamageLevelForChunnelFail) and
                      (IsShipFunc3(fh1^,SPC_Chunneling,SPC_ChunnelTarget,-1)) and (_UnderTow(fc)=0) and
                      ChunnelDistOK(Distance2Wrap(xx,yy,x,y))""", s)
save(f, s)

# ---------------------------------------------------------------- vpa2.pas (flight path display)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """               (warp=0) and (fuel>=50) and (damage<DamageLevelForChunnelFail) and
               (IsShipFunc3(fh^,SPC_Chunneling,SPC_ChunnelOthers,""",
"""               (warp=0) and (fuel>=ChunnelMinFuel) and (damage<DamageLevelForChunnelFail) and {4.1.73}
               (IsShipFunc3(fh^,SPC_Chunneling,SPC_ChunnelOthers,""", s)
s = lit(f, """                  ( (owner=fh^.owner)or ((Phost)and(AllowAlliedChunneling)) )and
                   (damage<DamageLevelForChunnelFail) and
                   (IsShipFunc3(fh1^,SPC_Chunneling,SPC_ChunnelTarget,-1)) and (UnderTow(fc)=0) and
                   (Distance2(xx,yy,x,y)>=MinimumChunnelDistance*MinimumChunnelDistance)""",
"""                  ChunnelOwnerOK(fh^.owner,owner) and                                {4.1.73}
                   (damage<DamageLevelForChunnelFail) and
                   (IsShipFunc3(fh1^,SPC_Chunneling,SPC_ChunnelTarget,-1)) and (UnderTow(fc)=0) and
                   ChunnelDistOK(Distance2(xx,yy,x,y))""", s)
s = lit(f, """                      (warp=0) and (fuel>=50)  and (damage<DamageLevelForChunnelFail) and """,
"""                      (warp=0) and (fuel>=ChunnelMinFuel)  and (damage<DamageLevelForChunnelFail) and {4.1.73}""", s)
s = lit(f, "(UnderTow(i)=0) and (Distance2(h^.x,h^.y,x,y)>=MinimumChunnelDistance*MinimumChunnelDistance) and ",
           "(UnderTow(i)=0) and ChunnelDistOK(Distance2(h^.x,h^.y,x,y)) and {4.1.73} ", s)
s = lit(f, "( (owner=h^.owner) or ((Phost) and (AllowAlliedChunneling))) then ",
           "ChunnelOwnerOK(owner,h^.owner) and ((h^.damage<DamageLevelForChunnelFail) or Addon.NU) then {4.1.73}", s)
save(f, s)

# ---------------------------------------------------------------- vpa4.pas (mistake list)
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "                  if not ((warp=0) and (fuel>=50) and (damage<DamageLevelForChunnelFail) \n",
           "                  if not ((warp=0) and (fuel>=ChunnelMinFuel) and (damage<DamageLevelForChunnelFail) {4.1.73}\n", s)
s = lit(f, """                     and ((owner=chs^.owner)or ((Phost)and(AllowAlliedChunneling)) )
                     and (damage<DamageLevelForChunnelFail) and (IsShipFunc3(chs^,SPC_Chunneling,-1,-1))""",
"""                     and ChunnelOwnerOK(owner,chs^.owner)                                {4.1.73}
                     and (((not Addon.NU) and (chs^.damage<DamageLevelForChunnelFail))   {4.1.73: damage of the mate}
                          or (Addon.NU and (damage<DamageLevelForChunnelFail)))
                     and (IsShipFunc3(chs^,SPC_Chunneling,-1,-1))""", s)
s = lit(f, "                  end else if (Distance2(s^.x,s^.y,chs^.x,chs^.y)<MinimumChunnelDistance*MinimumChunnelDistance)\n",
           "                  end else if not ChunnelDistOK(Distance2(s^.x,s^.y,chs^.x,chs^.y))   {4.1.73}\n", s)
save(f, s)

# ---------------------------------------------------------------- start (backlog 24)
# TPCompat is the first unit that is initialised (first in the program's uses, depends only on
# Windows/SysUtils).  It
#  - starts VPA64START.LOG with the seconds since Windows created the process,
#  - switches QuickEdit off (a click into the console starts a selection there, and a selection
#    stops every output of the program until the next click),
#  - lets the ptcgraph unit initialisation see a ptcpas.cfg with "GDI": ptcgraph's initialisation
#    asks its window thread for the list of display modes, which created a DirectDraw console
#    (ddraw.dll, DirectDrawCreate, EnumDisplayModes) although VPA64 uses only the GDI window.
#    The working directory points to %TEMP%\VPA64PTC during that time; the first EarlyLog after
#    ptcgraph (PortWin's initialisation) switches it back.  Environment VPA64_PTCDIRECTX=1 = old way.
f = 'unit/tpcompat.pas'; s = load(f)
s = lit(f, "function  MsTimer : longint;      { milliseconds, for measuring short times }\n",
"""function  MsTimer : longint;      { milliseconds, for measuring short times }

{ 4.1.73: VPA64START.LOG from the first unit initialisation on.  Times are seconds since
  Windows created the process (StartLogT0 = that moment in SysUtils.Now*86400). }
const StartLogT0 : double = 0;
procedure EarlyLog (const what:string);
""", s)
s = lit(f, """{ 4.0a21: VPA64 reads single keys from the console while it starts.""",
"""{ 4.1.73: start log and the GDI-only display mode list (see EarlyLog in the interface) }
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

{ 4.0a21: VPA64 reads single keys from the console while it starts.""", s)
s = lit(f, "      SetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),ConInMode0);\n",
           "      SetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),ConInMode0 or $0080);   {4.1.73: ENABLE_EXTENDED_FLAGS: QuickEdit as before}\n", s)
s = lit(f, """  ConInKnown:=GetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),ConInMode0);
  OldExit:=ExitProc;
  ExitProc:=@RestoreConsoleMode;
""", """  EarlyLog('first unit initialisation (TPCompat)');                 {4.1.73}
  ConInKnown:=GetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),ConInMode0);
  { 4.1.73: QuickEdit off ($0040) with ENABLE_EXTENDED_FLAGS ($0080): a click into the console
    window must not start a selection - a selection stops all output of VPA64 }
  if ConInKnown then
    SetConsoleMode(GetStdHandle(STD_INPUT_HANDLE),(ConInMode0 or $0080) and not DWORD($0040));
  OldExit:=ExitProc;
  ExitProc:=@RestoreConsoleMode;
  PtcUseGdi;                                                         {4.1.73}
""", s)
save(f, s)

f = 'unit/portwin.pas'; s = load(f)
s = lit(f, "uses Windows, ptcgraph, ptc, ptcwrapper;\n", "uses TPCompat, Windows, ptcgraph, ptc, ptcwrapper;   {4.1.73: TPCompat for EarlyLog}\n", s)
s = lit(f, "initialization\n  TeeStart;\n",
           "initialization\n  EarlyLog('graphics unit ready (display mode list), PortWin');   {4.1.73: also back to the working directory}\n  TeeStart;\n", s)
save(f, s)

f = 'unit/keyboard.pas'; s = load(f)
s = lit(f, "uses ptccrt, Mouse, PortWin, SysUtils {$IFDEF WINDOWS}, Windows{$ENDIF};\n",
           "uses TPCompat, ptccrt, Mouse, PortWin, SysUtils {$IFDEF WINDOWS}, Windows{$ENDIF};   {4.1.73: TPCompat for EarlyLog}\n", s)
s = lit(f, "Begin\n  Head:=0; Tail:=0;\n", "Begin\n  EarlyLog('Keyboard');                  {4.1.73}\n  Head:=0; Tail:=0;\n", s)
save(f, s)

f = 'unit/mouse.pas'; s = load(f)
s = lit(f, "uses SysUtils, ptcgraph, ptc, ptcwrapper, Keyboard;\n",
           "uses TPCompat, SysUtils, ptcgraph, ptc, ptcwrapper, Keyboard;   {4.1.73: TPCompat for EarlyLog}\n", s)
s = lit(f, "Begin\n  FillChar(HandlerTable,SizeOf(HandlerTable),0);\n",
           "Begin\n  EarlyLog('Mouse');                     {4.1.73}\n  FillChar(HandlerTable,SizeOf(HandlerTable),0);\n", s)
save(f, s)

f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, "Begin\n  ExitPr0:=ExitProc;\n", "Begin\n  EarlyLog('main program');                  {4.1.73}\n  ExitPr0:=ExitProc;\n", s)
save(f, s)
