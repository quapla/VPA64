{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.

  4.1.73: PHost / THost diplomacy (Alt-D), PHost command messages, special
  friendly codes, WinPlan turn keys without VPH35.DLL.

  Parts derived from PCC2ng / PCC2 / PCC 1.x, (C) Stefan Reuther & contributors,
  PCC II License Terms (LICENSE-PCC2.txt):
  - alliance command logic (PCC 1.x phost.pas: ReadAllianceCommands,
    GenAllianceString, SendAllianceCommands, Read/SendTAllianceCommands; kept in
    VPA as cc/phostm.pas but never compiled), c2ng game/alliance/hosthandler.cpp
  - PHost command templates (c2ng game/v3/command.cpp)
  - friendly code list format and the list itself (specs/fcodes.cc, here
    FCODES.TXT / phdfcode.inc), random code rules (c2ng game/spec/friendlycodelist.cpp)
  - WinPlan trailer keys: MAGIC_NUMBERS and setRegistrationKey (c2ng
    game/v3/turnfile.cpp), random number generator (c2ng util/randomnumbergenerator.cpp) }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{$I switches.inc}
Unit PHDiplo;   { 4.1.73 }

Interface

uses TPCompat, AuxF, VPAData;

type  TWinTrailerKeys = array [0..107] of byte;   { vphKey[2], regstr1[2], regstr2[2] }

procedure ClassicDiplomacy;                          { Alt-D under PHost and THost }
procedure PHostCommandList;                          { the PHost command messages (cmdN.txt) }
function  FCIsSpecial (const s:string) : boolean;    { in FCODES.TXT / XTRFCODE.TXT }
function  FCAllowedRandom (const s:fcstr) : boolean; { may RandomFCode make it? }
function  FCPick (forship,base:boolean; const cur:string) : string;   { '' = cancelled }
function  FCRegOnly (const s:string) : boolean;      { flag r and not usable now }
procedure FCRegWarning (const s:string);
procedure WinTrailerKeys (turnnr,playerid:int; const reg; var k:TWinTrailerKeys);
procedure THostAllyFCodes (const arg:string; var codes:string);  { $thost-allies argument -> fcodes }


Implementation

uses StrF, ptcgraph, Screen, Mouse, Keyboard, MsgWin, PHostM, VPACC, NuGame;   {4.1.78}

const RaceColor : array [1..11] of byte =
        (White,Yellow,LightGreen,Brown,Cyan,LightMagenta,LightGray,LightRed,Magenta,LightBlue,LightCyan);
      DipHelp   = 31;                   { help page of the PHost / THost diplomacy }

function IIFStr (b:boolean; const a1,a2:string) : string;
  begin
    if b then IIFStr:=a1 else IIFStr:=a2;
  end;

var   RNames    : record
                    full  : array [1..11,1..30] of char;
                    short : array [1..11,1..20] of char;
                    adj   : array [1..11,1..12] of char;
                  end;
      RNamesOK  : boolean;

procedure LoadRaceNames;
  var f : file;
  begin
    if RNamesOK then Exit;
    FillChar(RNames,SizeOf(RNames),' ');
    if OpenData(f,'RACE.NM',No) then
    begin
      BlockRead(f,RNames,SizeOf(RNames));
      CloseData(f);
    end;
    if IOResult<>0 then ;
    RNamesOK:=Yes;
  end;

function RShort (r:int) : string;
  var s : string;
  begin
    LoadRaceNames;
    if (r<1) or (r>11) then begin RShort:='?'; Exit end;
    s:=RNames.short[r]; Trim(s);
    if s='' then begin s:=RaceName[r]; Trim(s) end;
    RShort:=s;
  end;

function RAdj (r:int) : string;
  var s : string;
  begin
    LoadRaceNames;
    if (r<1) or (r>11) then begin RAdj:='?'; Exit end;
    s:=RNames.adj[r]; Trim(s);
    if s='' then s:=RShort(r);
    RAdj:=s;
  end;

procedure Title (const t:string; const keys,hl:string);
  begin
    ClearDevice;
    SetLineStyle(SolidLn,0,NormWidth);
    SetColor(White);
    OutTextXY(0,0,'Turn '+NStr(today));
    OutTextXY(639-Length(t)*8,0,t);
    Line(639-Length(t)*8,9,639,9);
    SetColor(LightGray);
    OutTextXY(0,14,keys);
    SetColor(White);
    OutTextXY(0,14,hl);
    Line(0,28,639,28);
  end;

procedure Leave (mx,my:int);
  begin
    helpscr:=0;
    DrawRightScreen;
    MoveMouseTo(mx,my);
    MouseDisabled:=False;
    MouseOn;
    ResetMouse;
    if lock<>0 then begin force:=lock; ForceKey:=13 end;
    ch:=2;              { redraw map }
  end;

function CanEdit : boolean;
  begin
    CanEdit:=RWMode and (turn=today) and not SimBlock;
  end;

{ ---------------------------------------------------------------- commands }

{ unlink and free one command of the list (phostm keeps FreePHostCommand private) }
procedure DropCmd (p:PPHostCommand);
  var q : PPHostCommand;
  begin
    if p=nil then Exit;
    if phc=p then phc:=p^.Next
    else begin
      q:=phc;
      while (q<>nil) and (q^.Next<>p) do q:=q^.Next;
      if q=nil then Exit;
      q^.Next:=p^.Next;
    end;
    FreeMem(p,phostcommand_Fixed1+Length(p^.Arg));
  end;

{ PCC 1.x phost.pas:ReadAllianceCommands - apply the queued commands to a }
procedure ReadAllianceCommands (var a:TPHostAllianceRecord);
  var p   : PPHostCommand;
      i,j : int;
  begin
    p:=phc;
    while p<>nil do
    begin
      if (p^.Id>=1) and (p^.Id<=11) then
      case p^.Cmd of
        phc_ConfigAlly:
          for j:=1 to Length(p^.Arg)-1 do
          begin
            i:=Pos(Chr(Ord(p^.Arg[j+1]) or $20),pha_String)-1;
            if i>=0 then
            begin
              i:=1 shl i;
              case p^.Arg[j] of
                '-' : begin
                        a.OfferedTo[p^.Id]:=a.OfferedTo[p^.Id] and not i;
                        a.ConditionalTo[p^.Id]:=a.ConditionalTo[p^.Id] and not i;
                      end;
                '+' : begin
                        a.OfferedTo[p^.Id]:=a.OfferedTo[p^.Id] or i;
                        a.ConditionalTo[p^.Id]:=a.ConditionalTo[p^.Id] and not i;
                      end;
                '~' : begin
                        a.OfferedTo[p^.Id]:=a.OfferedTo[p^.Id] or i;
                        a.ConditionalTo[p^.Id]:=a.ConditionalTo[p^.Id] or i;
                      end;
              end;
            end;
          end;
        phc_AddDropAlly:
          if Ord(p^.Arg[1]) or $20=Ord('a') then a.OfferedTo[p^.Id]:=a.OfferedTo[p^.Id] or pha_Valid
          else a.OfferedTo[p^.Id]:=a.OfferedTo[p^.Id] and not pha_Valid;
        phc_Enemies:
          if Ord(p^.Arg[1]) or $20=Ord('a') then a.OfferedTo[p^.Id]:=a.OfferedTo[p^.Id] or pha_Enemy
          else a.OfferedTo[p^.Id]:=a.OfferedTo[p^.Id] and not pha_Enemy;
      end;
      p:=p^.Next;
    end;
  end;

{ PCC 1.x phost.pas:GenAllianceString }
function GenAllianceString (offer,cond:int) : string;
  var s : string;
      j : int;
  begin
    s:='';
    for j:=0 to 4 do
    begin
      if j<>0 then s:=s+' ';
      if Odd(offer shr j) then
      begin
        if Odd(cond shr j) then s:=s+'~' else s:=s+'+';
      end
      else s:=s+'-';
      s:=s+pha_String[j+1];
    end;
    GenAllianceString:=s;
  end;

{ PCC 1.x phost.pas:SendAllianceCommands - replace the alliance and enemy
  commands by those that lead from old to new }
procedure SendAllianceCommands (var old,new:TPHostAllianceRecord);
  var p,q : PPHostCommand;
      i,j : int;
      s   : string;
  begin
    p:=phc;
    while p<>nil do
    begin
      q:=p^.Next;
      if (p^.Cmd=phc_AddDropAlly) or (p^.Cmd=phc_ConfigAlly) or (p^.Cmd=phc_Enemies) then DropCmd(p);
      p:=q;
    end;
    for i:=1 to 11 do
      if i<>player then
      begin
        if ((new.OfferedTo[i] xor old.OfferedTo[i]) and pha_Enemy)<>0 then
        begin
          if new.OfferedTo[i] and pha_Enemy=0 then s:='drop' else s:='add';
          SetPHostCmd(phc_Enemies,i,s);
        end;
        j:=0;
        if new.OfferedTo[i] and pha_Valid=0 then new.OfferedTo[i]:=new.OfferedTo[i] and pha_Enemy;
        if (old.OfferedTo[i] xor new.OfferedTo[i]) and pha_Valid<>0 then
        begin
          if new.OfferedTo[i] and pha_Valid<>0 then begin s:='add'; j:=1 end else s:='drop';
          SetPHostCmd(phc_AddDropAlly,i,s);
        end;
        s:=GenAllianceString(new.OfferedTo[i],new.ConditionalTo[i]);
        if (new.OfferedTo[i] and pha_Valid<>0) and
           ((j<>0) or (s<>GenAllianceString(old.OfferedTo[i],old.ConditionalTo[i]))) then
          SetPHostCmd(phc_ConfigAlly,i,s);
      end;
  end;

{ the alliance state the host reported (UTIL.DAT 22 and 54) }
procedure HostAlliances (var a:TPHostAllianceRecord);
  var i : int;
  begin
    a:=PAlliance;
    for i:=1 to 11 do
    begin
      a.OfferedTo[i]:=a.OfferedTo[i] and not pha_Enemy;
      if PEnemies and (1 shl i)<>0 then a.OfferedTo[i]:=a.OfferedTo[i] or pha_Enemy;
    end;
  end;

{ c2ng hosthandler.cpp / PCC 1.x ReadTAllianceCommands: THost codes of the
  queued $thost-allies command; 0 none, 1 ff, 2 FF, 3 ee }
procedure ReadTAlliance (var t:array of byte);
  var p   : PPHostCommand;
      i,r : int;
  begin
    for i:=0 to High(t) do t[i]:=0;
    p:=GetPHostCmd(phc_TAlliance,0);
    if p=nil then Exit;
    i:=1;
    while i+2<=Length(p^.Arg) do
    begin
      r:=Pos(UpCase(p^.Arg[i+2]),Elf);
      if (r>=1) and (r<=11) and (r<=High(t)) then
        if p^.Arg[i]='e' then t[r]:=3
        else if p^.Arg[i]='F' then t[r]:=2
        else t[r]:=1;
      inc(i,3);
    end;
  end;

procedure SendTAlliance (var t:array of byte);
  var s : string;
      i : int;
  begin
    s:='';
    for i:=1 to 11 do
      if (i<=High(t)) and (i<>player) then
        case t[i] of
          1 : s:=s+'ff'+LowerCase(Elf[i]);
          2 : s:=s+'FF'+LowerCase(Elf[i]);
          3 : s:=s+'ee'+LowerCase(Elf[i]);
        end;
    if s='' then RemovePHostCmd(phc_TAlliance,0) else SetPHostCmd(phc_TAlliance,0,s);
  end;

procedure THostAllyFCodes (const arg:string; var codes:string);
  var i : int;
  begin
    codes:='';
    i:=1;
    while i+2<=Length(arg) do
    begin
      if (arg[i] in ['e','f','F']) and (arg[i+1]=arg[i]) and (Pos(UpCase(arg[i+2]),Elf)>0) then
        codes:=codes+Copy(arg,i,3);
      inc(i,3);
    end;
  end;

{ ----------------------------------------------------------- race names }

procedure RenameRace;
  var i  : int;
      s  : string;
      p  : PPHostCommand;
      y  : int;
  const LN : array [1..3] of string[12] = ('Full name','Short name','Adjective');
        LL : array [1..3] of byte = (30,20,12);
  begin
    y:=300;
    for i:=1 to 3 do
    begin
      Clear(0,y,639,y+40);
      SetColor(LightGray);
      case i of
        1 : s:=RNames.full[player];
        2 : s:=RNames.short[player];
        3 : s:=RNames.adj[player];
      end;
      Trim(s);
      p:=GetPHostCmd(phc_SetRaceName,i);
      if p<>nil then s:=p^.Arg;
      OutTextXY(4,y,'Race name - '+LN[i]+' (max. '+NStr(LL[i])+'), Enter = keep, Esc = stop:');
      SetColor(White);
      OutTextXY(4,y+12,s);
      s:=GetStrMore(4,y+24,LL[i],s);
      if GetStrKey=27 then Exit;
      Trim(s);
      if s<>'' then
      begin
        SetPHostCmd(phc_SetRaceName,i,s);
        DataChg:=Yes;
      end;
    end;
  end;

{ ------------------------------------------------------- PHost diplomacy }

procedure PHostDiplomacy;
  const CX  : array [0..6] of int = (22,28,34,40,46,52,58);
        CN  : array [0..6] of string[5] = ('Ally','Ship','Plnt','Mine','Comb','Visn','Enemy');
        Y0  = 56;
  var   old,new : TPHostAllianceRecord;
        row     : array [1..11] of byte;
        rows,cur,col,i : int;
        k       : word;
        mx,my   : int;
        edit,chg: boolean;
        msg     : string[80];

  function MineCh (o,c,bit:int) : char;
    begin
      if o and bit=0 then MineCh:='.'
      else if c and bit<>0 then MineCh:='~'
      else MineCh:='+';
    end;

  { 4.1.80: his web mines (minefield level): green = no hit and no drain, red = both, white =
    no alliance report.  As the PHost PDK: PlayersAreAllies and PlayerAllowsAlly - both must
    offer the alliance, a conditional level counts only when we offer it too }
  function WebColor (r:int) : byte;
    begin
      if not PAllyValid then WebColor:=White
      else if (old.OfferedFrom[r] and new.OfferedTo[r] and pha_Valid<>0) and (old.OfferedFrom[r] and pha_Mines<>0) and
              ((old.ConditionalFrom[r] and pha_Mines=0) or (new.OfferedTo[r] and pha_Mines<>0)) then WebColor:=LightGreen
      else WebColor:=LightRed;
    end;

  procedure DrawRow (n:int);
    var r,y,c,bit : int;
        s         : string;
        a,b       : char;
    begin
      r:=row[n];
      y:=Y0+(n-1)*16;
      Clear(1,y-4,638,y+11);
      SetColor(RaceColor[r]);
      s:=Copy(RShort(r),1,19);
      OutTextXY(4,y,s);
      if r=player then
      begin
        SetColor(DarkGray);
        OutTextXY(CX[0]*8,y,'(your race)');
      end
      else begin
        { main offer }
        if new.OfferedTo[r] and pha_Valid<>0 then s:='[X]' else s:='[ ]';
        if (new.OfferedTo[r] xor old.OfferedTo[r]) and pha_Valid<>0 then SetColor(Yellow) else SetColor(White);
        OutTextXY(CX[0]*8,y,s);
        if old.OfferedFrom[r] and pha_Valid<>0 then begin SetColor(LightGreen); OutTextXY(CX[0]*8+32,y,'y') end
        else begin SetColor(DarkGray); OutTextXY(CX[0]*8+32,y,'-') end;
        for c:=1 to 5 do
        begin
          bit:=1 shl (c-1);
          a:=MineCh(new.OfferedTo[r],new.ConditionalTo[r],bit);
          b:=MineCh(old.OfferedFrom[r],old.ConditionalFrom[r],bit);
          if new.OfferedTo[r] and pha_Valid=0 then SetColor(DarkGray)
          else if a<>MineCh(old.OfferedTo[r],old.ConditionalTo[r],bit) then SetColor(Yellow)
          else SetColor(White);
          OutTextXY(CX[c]*8,y,a);
          if b='.' then SetColor(DarkGray) else SetColor(LightGreen);
          if (c=3) and (Race[r]=7) then SetColor(WebColor(r));    {4.1.80: Crystals}
          OutTextXY(CX[c]*8+16,y,b);
        end;
        if new.OfferedTo[r] and pha_Enemy<>0 then s:='[E]' else s:='[ ]';
        if (new.OfferedTo[r] xor old.OfferedTo[r]) and pha_Enemy<>0 then SetColor(Yellow)
        else if new.OfferedTo[r] and pha_Enemy<>0 then SetColor(LightRed) else SetColor(White);
        OutTextXY(CX[6]*8,y,s);
        { status }
        if (old.OfferedFrom[r] and pha_Valid<>0) and (new.OfferedTo[r] and pha_Valid<>0) then
          begin SetColor(LightCyan); s:='allied' end
        else if old.OfferedFrom[r] and pha_Valid<>0 then begin SetColor(LightGreen); s:='offers' end
        else if new.OfferedTo[r] and pha_Enemy<>0 then begin SetColor(LightRed); s:='enemy' end
        else s:='';
        OutTextXY(65*8,y,s);
      end;
      if n=cur then
      begin
        SetColor(White);
        Rectangle(2,y-4,637,y+11);
        if r<>player then
        begin
          SetColor(Yellow);
          Rectangle(CX[col]*8-3,y-3,CX[col]*8+IIF(col=0,42,IIF(col=6,26,26)),y+10);
        end;
      end;
    end;

  procedure DrawFoot;
    var y,i : int;
        crys: boolean;                                  {4.1.80}
    begin
      y:=Y0+rows*16+6;
      Clear(0,y,639,479);
      crys:=No;                                         {4.1.80: a Crystal player other than us}
      for i:=1 to rows do if (row[i]<>player) and (Race[row[i]]=7) then crys:=Yes;
      if crys then
      begin
        SetColor(LightGray);   OutTextXY(4,y+90,'Crystal webs, column Mine:       = safe      = hits + drain        = unknown');
        SetColor(LightGreen);  OutTextXY(4+27*8,y+90,'green');
        SetColor(LightRed);    OutTextXY(4+41*8,y+90,'red');
        SetColor(White);       OutTextXY(4+61*8,y+90,'white');
      end;
      SetColor(LightGray);
      OutTextXY(4,y,   'Column: your offer, then the other player''s offer (green).');
      OutTextXY(4,y+10,'+ offered   ~ conditional (only if he offers it too)   . none');
      OutTextXY(4,y+20,'Ship: no attacks, Plnt: planets, Mine: minefields safe, Comb:');
      OutTextXY(4,y+30,'he fights for you, Visn: shared vision. Levels need the Ally');
      OutTextXY(4,y+40,'offer. Enemy (PHost 4.0i+, CPEnableEnemies): permanent enemy.');
      SetColor(Yellow);
      OutTextXY(4,y+54,'yellow');
      SetColor(LightGray);
      OutTextXY(4+7*8,y+54,'= changed here; sent as PHost command messages with the turn.');
      if not PAllyValid then
      begin
        SetColor(DarkGray);
        OutTextXY(4,y+66,'No alliance report (UTIL.DAT record 22) - host state shown as none.');
      end;
      if msg<>'' then begin SetColor(LightRed); OutTextXY(4,y+78,msg) end;
    end;

  procedure DrawAll;
    var n,c : int;
    begin
      if edit then
        Title('P H O S T   D I P L O M A C Y',
              'Up/Dn Left/Right Space/+/-/~  R race names  D remote default  C commands  F1 Esc',
              'Up/Dn Left/Right Space/+/-/~  R             D                 C           F1 Esc')
      else
        Title('P H O S T   D I P L O M A C Y','View only.   Esc - leave   F1 - help','');
      SetColor(LightGray);
      OutTextXY(4,36,'Race');
      for c:=0 to 6 do OutTextXY(CX[c]*8,36,CN[c]);
      OutTextXY(65*8,36,'state');
      Line(0,48,639,48);
      for n:=1 to rows do DrawRow(n);
      DrawFoot;
    end;

  procedure SetLvl (r,c:int; v:char);   { v: '+', '-', '~', ' ' = next }
    var bit,o : int;
    begin
      msg:='';
      if (r=player) or not edit then Exit;
      chg:=Yes;
      case c of
        0 : if (v='+') or ((v=' ') and (new.OfferedTo[r] and pha_Valid=0)) then
            begin
              new.OfferedTo[r]:=new.OfferedTo[r] or pha_Valid;
              if new.OfferedTo[r] and pha_Enemy<>0 then msg:='Note: he is also marked as your enemy.';
            end
            else new.OfferedTo[r]:=new.OfferedTo[r] and not pha_Valid;
        6 : if (v='+') or ((v=' ') and (new.OfferedTo[r] and pha_Enemy=0)) then
              new.OfferedTo[r]:=new.OfferedTo[r] or pha_Enemy
            else new.OfferedTo[r]:=new.OfferedTo[r] and not pha_Enemy;
        else begin
          bit:=1 shl (c-1);
          if v=' ' then
          begin
            if new.OfferedTo[r] and bit=0 then v:='+'
            else if new.ConditionalTo[r] and bit=0 then v:='~'
            else v:='-';
          end;
          o:=new.OfferedTo[r];
          case v of
            '+' : begin o:=o or bit; new.ConditionalTo[r]:=new.ConditionalTo[r] and not bit end;
            '~' : begin o:=o or bit; new.ConditionalTo[r]:=new.ConditionalTo[r] or bit end;
            '-' : begin o:=o and not bit; new.ConditionalTo[r]:=new.ConditionalTo[r] and not bit end;
          end;
          if (o and bit<>0) and (o and pha_Valid=0) then
          begin
            o:=o or pha_Valid;
            msg:='The Ally offer was switched on too (levels need it).';
          end;
          new.OfferedTo[r]:=o;
        end;
      end;
    end;

  procedure RemoteDefault;
    var p : PPHostCommand;
        s : string;
    begin
      p:=GetPHostCmd(phc_RemoteDefault,0);
      if p=nil then s:='' else s:=LowerCase(p^.Arg);
      if s='' then s:='forbid' else if Copy(s,1,1)='f' then s:='allow' else s:='';
      if s='' then RemovePHostCmd(phc_RemoteDefault,0)
      else SetPHostCmd(phc_RemoteDefault,0,s);
      DataChg:=Yes;
      if s='' then msg:='Remote control default: no command (host setting stays).'
      else msg:='Remote control of new ships: "remote '+s+' default" is sent.';
    end;

  begin
    MouseOff;
    MouseDisabled:=True;
    mx:=MouseX; my:=MouseY;
    LoadRaceNames;
    edit:=CanEdit;
    chg:=No;
    HostAlliances(old);
    new:=old;
    ReadAllianceCommands(new);
    rows:=0;
    for i:=1 to 11 do begin inc(rows); row[rows]:=i end;
    cur:=1; if row[1]=player then cur:=2;
    col:=0;
    msg:='';
    helpscr:=DipHelp;
    DrawAll;
    repeat
      k:=ReadKey;
      case k of
        $4800 : if cur>1 then begin dec(cur); DrawRow(cur+1); DrawRow(cur) end;
        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur) end;
        $4B00 : if col>0 then begin dec(col); DrawRow(cur) end;
        $4D00 : if col<6 then begin inc(col); DrawRow(cur) end;
        $4700 : begin col:=0; DrawRow(cur) end;
        $4F00 : begin col:=6; DrawRow(cur) end;
        32,13 : begin SetLvl(row[cur],col,' '); DrawRow(cur); DrawFoot end;
        ord('+'),ord('=') : begin SetLvl(row[cur],col,'+'); DrawRow(cur); DrawFoot end;
        ord('-') : begin SetLvl(row[cur],col,'-'); DrawRow(cur); DrawFoot end;
        ord('~'),ord('`') : begin if (col>=1) and (col<=5) then SetLvl(row[cur],col,'~'); DrawRow(cur); DrawFoot end;
        ord('a'),ord('A') : if edit and (row[cur]<>player) then   { all levels }
                  begin
                    for i:=1 to 5 do SetLvl(row[cur],i,'+');
                    SetLvl(row[cur],0,'+');
                    DrawRow(cur); DrawFoot;
                  end;
        ord('r'),ord('R') : if edit then begin RenameRace; DrawAll end;
        ord('d'),ord('D') : if edit then begin RemoteDefault; DrawFoot end;
        ord('c'),ord('C') : begin
                    if chg then begin SendAllianceCommands(old,new); DataChg:=Yes; chg:=No end;
                    PHostCommandList;
                    new:=old; ReadAllianceCommands(new);
                    helpscr:=DipHelp;
                    DrawAll;
                  end;
        $3B00 : begin ClearDevice; Help; DrawAll end;
      end;
    until k=27;
    if edit and chg then
    begin
      SendAllianceCommands(old,new);
      DataChg:=Yes;
    end;
    Leave(mx,my);
  end;

{ ------------------------------------------------------- THost diplomacy }

procedure THostDiplomacy;
  const Y0 = 56;
        TN : array [0..3] of string[36] =
          ('-','ff  offer / accept alliance','FF  alliance + vision (3.22.039+)','ee  cancel alliance');
  var   t       : array [0..11] of byte;
        t0      : array [0..11] of byte;
        row     : array [1..11] of byte;
        rows,cur,i,ships : int;
        k       : word;
        mx,my   : int;
        edit    : boolean;

  procedure DrawRow (n:int);
    var r,y : int;
    begin
      r:=row[n];
      y:=Y0+(n-1)*16;
      Clear(1,y-4,638,y+11);
      SetColor(RaceColor[r]);
      OutTextXY(4,y,Copy(RShort(r),1,20));
      SetColor(DarkGray);
      OutTextXY(23*8,y,Elf[r]);
      if t[r]<>t0[r] then SetColor(Yellow) else if t[r]=0 then SetColor(DarkGray) else SetColor(White);
      OutTextXY(26*8,y,TN[t[r]]);
      if t[r]<>0 then
      begin
        SetColor(LightGray);
        case t[r] of
          1 : OutTextXY(62*8,y,'ff'+LowerCase(Elf[r]));
          2 : OutTextXY(62*8,y,'FF'+LowerCase(Elf[r]));
          3 : OutTextXY(62*8,y,'ee'+LowerCase(Elf[r]));
        end;
      end;
      if n=cur then begin SetColor(White); Rectangle(2,y-4,637,y+11) end;
    end;

  procedure DrawAll;
    var n,y : int;
    begin
      if edit then
        Title('T H O S T   D I P L O M A C Y','Up/Dn player  Left/Right/Space change  Del none  F1 Esc',
                                              'Up/Dn         Left/Right/Space         Del       F1 Esc')
      else Title('T H O S T   D I P L O M A C Y','View only.   Esc - leave   F1 - help','');
      SetColor(LightGray);
      OutTextXY(4,36,'Race');
      OutTextXY(26*8,36,'sent with this turn');
      OutTextXY(62*8,36,'code');
      Line(0,48,639,48);
      for n:=1 to rows do DrawRow(n);
      y:=Y0+rows*16+6;
      SetColor(LightGray);
      OutTextXY(4,y,   'THost has no alliance commands: alliances are offered with friendly');
      OutTextXY(4,y+10,'codes (Host 3.22.007+): ffX offer/accept, FFX also share vision,');
      OutTextXY(4,y+20,'eeX cancel (X = player 1..9, a, b). Both players must offer.');
      OutTextXY(4,y+30,'VPA64 puts the codes into the turn file as friendly code changes of');
      OutTextXY(4,y+40,'your first ship; its own friendly code is restored after them, so');
      OutTextXY(4,y+50,'the ship keeps its code. The host reports alliances in messages (F3).');
      if ships=0 then
      begin
        SetColor(LightRed);
        OutTextXY(4,y+66,'You have no ship - the alliance codes cannot be sent this turn.');
      end;
      if not edit then
      begin
        SetColor(DarkGray);
        OutTextXY(4,y+78,'(changes only in the current turn)');
      end;
    end;

  begin
    MouseOff;
    MouseDisabled:=True;
    mx:=MouseX; my:=MouseY;
    LoadRaceNames;
    edit:=CanEdit;
    ReadTAlliance(t0);
    Move(t0,t,SizeOf(t));
    ships:=0;
    for i:=1 to NUM_SHIPS do
      if (TTurn^.data^.ship[i]<>nil) and (TTurn^.data^.ship[i]^.owner=player) and
         (TTurn^.data^.ship[i]^.when=today) then inc(ships);
    rows:=0;
    for i:=1 to 11 do if i<>player then begin inc(rows); row[rows]:=i end;
    cur:=1;
    helpscr:=DipHelp;
    DrawAll;
    repeat
      k:=ReadKey;
      case k of
        $4800 : if cur>1 then begin dec(cur); DrawRow(cur+1); DrawRow(cur) end;
        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur) end;
        32,13,$4D00 : if edit then begin t[row[cur]]:=(t[row[cur]]+1) mod 4; DrawRow(cur) end;
        $4B00 : if edit then begin t[row[cur]]:=(t[row[cur]]+3) mod 4; DrawRow(cur) end;
        $5300,ord('0') : if edit then begin t[row[cur]]:=0; DrawRow(cur) end;
        $3B00 : begin ClearDevice; Help; DrawAll end;
      end;
    until k=27;
    if edit then
    begin
      i:=1;
      while (i<=11) and (t[i]=t0[i]) do inc(i);
      if i<=11 then
      begin
        SendTAlliance(t);
        DataChg:=Yes;
      end;
    end;
    Leave(mx,my);
  end;

procedure ClassicDiplomacy;
  begin
    if Addon.NU then Exit;
    if PHOST then PHostDiplomacy else THostDiplomacy;
  end;

{ ------------------------------------------------- PHost command messages }

const NTempl = 27;
      Templ : array [1..NTempl] of string[44] = (
        'allies add #r',              'allies drop #r',
        'allies config #r +s +p +m +c +v',
        'enemies add #r',             'enemies drop #r',
        'remote control #s',          'remote allow #s',
        'remote forbid #s',           'remote drop #s',
        'remote allow default',       'remote forbid default',
        'give ship #s to #r',         'give planet #p to #r',
        'beamup #s N0 T0 D0 M0 S0 C0 $0',
        'unload #s $0',               'transfer #s $0 to ',
        'show ship #s to #r',         'show planet #p to #r',
        'show minefield ',            'refit #s ',
        'language english',           'filter yes',
        'send config',                'send racenames',
        'send fcodes',                'race short ',
        'race long ');
      TemplInfo : array [1..NTempl] of string[52] = (
        'offer an alliance (PHost)',  'drop an alliance',
        'ally privileges: + yes, ~ conditional, - no',
        'permanent enemy (PHost 4.0i+)','drop permanent enemy',
        'request control of a foreign ship','allow remote control of own ship',
        'forbid remote control',      'give back a controlled ship',
        'new ships may be remote controlled','new ships may not be remote controlled',
        'give a ship away',           'give a planet away',
        'gather cargo from a planet (N T D M S C $)',
        'unload cash/ammo onto a foreign planet','transfer cash/ammo to a foreign ship',
        'show a ship to players',     'show a planet to players',
        'show a minefield (id, to, players)','refit a ship (see PHost docs)',
        'language of the host messages','host-side message filter yes/no',
        'request PCONFIG.SRC (comes in UTIL.DAT)','request the race names',
        'request the friendly code list','change your short race name',
        'change your long race name');

function FillTempl (const t:string; r:int) : string;
  var s : string;
      i : int;
  begin
    s:=t;
    i:=Pos('#r',s);
    if i>0 then begin Delete(s,i,2); if r>0 then Insert(NStr(r),s,i) end;
    i:=Pos('#s',s);
    if i>0 then
    begin
      Delete(s,i,2);
      if (lock and LockHi=LockS) and (lock and LockLo>0) then Insert(NStr(lock and LockLo),s,i);
    end;
    i:=Pos('#p',s);
    if i>0 then
    begin
      Delete(s,i,2);
      if (lock and LockHi=LockP) and (lock and LockLo>0) then Insert(NStr(lock and LockLo),s,i);
    end;
    i:=Pos('  ',s);
    while i>0 do begin Delete(s,i,1); i:=Pos('  ',s) end;
    FillTempl:=s;
  end;

function PickTemplate : int;
  var cur,i,y : int;
      k       : word;
  procedure Draw;
    var i : int;
    begin
      Clear(0,40,639,479);
      SetColor(White);
      OutTextXY(4,36,'Command template (Up/Dn, Enter = take, Esc = back):');
      for i:=1 to NTempl do
      begin
        y:=52+(i-1)*13;
        if i=cur then SetColor(Yellow) else SetColor(LightGray);
        OutTextXY(12,y,Templ[i]);
        if i=cur then SetColor(White) else SetColor(DarkGray);
        OutTextXY(36*8,y,TemplInfo[i]);
      end;
    end;
  begin
    cur:=1;
    Draw;
    repeat
      k:=ReadKey;
      case k of
        $4800 : if cur>1 then begin dec(cur); Draw end;
        $5000 : if cur<NTempl then begin inc(cur); Draw end;
        $4700 : begin cur:=1; Draw end;
        $4F00 : begin cur:=NTempl; Draw end;
      end;
    until (k=13) or (k=27);
    if k=13 then PickTemplate:=cur else PickTemplate:=0;
    i:=0; if i=0 then ;
  end;

procedure PHostCommandList;
  const Y0 = 56;
        PerPage = 22;
  var   cur,top,n,i : int;
        k       : word;
        edit    : boolean;
        msg     : string[80];
        list    : array [1..200] of PPHostCommand;

  procedure Collect;
    var p : PPHostCommand;
    begin
      n:=0;
      p:=phc;
      while (p<>nil) and (n<200) do
      begin
        inc(n); list[n]:=p;
        p:=p^.Next;
      end;
      if cur>n then cur:=n;
      if cur<1 then cur:=1;
      if top>cur then top:=cur;
      if cur>=top+PerPage then top:=cur-PerPage+1;
      if top<1 then top:=1;
    end;

  procedure Draw;
    var i,y : int;
        s   : string;
    begin
      if edit then
        Title('P H O S T   C O M M A N D S','Ins/N new (templates)  Enter/E edit  Del/D delete  T type in  F1 Esc',
                                         'Ins/N                  Enter/E       Del/D         T          F1 Esc')
      else Title('P H O S T   C O M M A N D S','View only.   Esc - leave','');
      SetColor(LightGray);
      OutTextXY(4,36,'Command messages sent to yourself with the turn (CMD'+plstr+'.TXT):');
      Line(0,48,639,48);
      if n=0 then begin SetColor(DarkGray); OutTextXY(12,Y0,'No commands.') end;
      for i:=top to Min(n,top+PerPage-1) do
      begin
        y:=Y0+(i-top)*16;
        s:=PHostCommandString(list[i]);
        if s='' then s:='?';
        if i=cur then SetColor(Yellow) else if s[1]='$' then SetColor(DarkGray) else SetColor(White);
        OutTextXY(12,y,Copy(s,1,76));
        if i=cur then begin SetColor(White); Rectangle(4,y-4,635,y+11) end;
      end;
      SetColor(DarkGray);
      OutTextXY(4,440,'Lines starting with $ are for VPA64 itself ($thost-allies, $send-file).');
      OutTextXY(4,450,'PHost carries out the others; up to 40 characters per command.');
      if msg<>'' then begin SetColor(LightRed); OutTextXY(4,464,msg) end;
    end;

  procedure AddLine (s:string);
    var p : PPHostCommand;
        i : int;
    begin
      Trim(s);
      if s='' then Exit;
      p:=ReverseEngineerPHostCommand(s,FALSE);
      if p=nil then p:=SetPHostCmd(phc_Other,0,s);
      if p=nil then begin msg:='Out of memory.'; Exit end;
      DataChg:=Yes;
      Collect;
      for i:=1 to n do if list[i]=p then cur:=i;
      if cur>=top+PerPage then top:=cur-PerPage+1;
      if cur<top then top:=cur;
    end;

  function Input (const s0:string) : string;
    var s : string;
    begin
      Clear(0,400,639,435);
      SetColor(LightGray);
      OutTextXY(4,404,'Command (max. 40 characters), Enter = take, Esc = cancel:');
      SetColor(White);
      s:=GetStrMore(4,420,40,s0);
      if GetStrKey=27 then s:='';
      Input:=s;
    end;

  begin
    edit:=CanEdit and PHOST and not Addon.NU;
    cur:=1; top:=1; msg:='';
    Collect;
    Draw;
    repeat
      k:=ReadKey;
      msg:='';
      case k of
        $4800 : if cur>1 then begin dec(cur); if cur<top then top:=cur; Draw end;
        $5000 : if cur<n then begin inc(cur); if cur>=top+PerPage then top:=cur-PerPage+1; Draw end;
        $5200,ord('n'),ord('N') : if edit then
                  begin
                    i:=PickTemplate;
                    if i>0 then AddLine(Input(FillTempl(Templ[i],0)));
                    Draw;
                  end;
        ord('t'),ord('T') : if edit then begin AddLine(Input('')); Draw end;
        13,ord('e'),ord('E') : if edit and (n>0) then
                  begin
                    msg:=Input(PHostCommandString(list[cur]));
                    if msg<>'' then
                    begin
                      DropCmd(list[cur]);
                      AddLine(msg);
                      msg:='';
                      Collect;
                    end;
                    Draw;
                  end;
        $5300,ord('d'),ord('D') : if edit and (n>0) then
                  begin
                    DropCmd(list[cur]);
                    DataChg:=Yes;
                    Collect;
                    Draw;
                  end;
        $3B00 : begin i:=helpscr; helpscr:=DipHelp; ClearDevice; Help; helpscr:=i; Draw end;
      end;
    until k=27;
  end;

{ ------------------------------------------------------ friendly codes }

{$I phdfcode.inc}       { FCBuiltin: the lines of FCODES.TXT, made by port/sec/88_diplo.py }

const MaxFC = 300;
type  TFC   = record
                code  : string[3];
                flags : string[15];
                desc  : string[70];
              end;
var   FCList  : array [1..MaxFC] of ^TFC;
      FCN     : int;          { codes of FCODES.TXT }
      FCX     : int;          { + those of XTRFCODE.TXT (FCN+1..FCX) }
      FCLoaded: boolean;

procedure FCAdd (const l:string; extra:boolean);
  var p1,p2 : int;
      s     : string;
  begin
    if FCX>=MaxFC then Exit;
    s:=l;
    while (s<>'') and (s[Length(s)] in [#13,#10,' ',#9]) do Delete(s,Length(s),1);
    if (s='') or (s[1]=';') then Exit;
    inc(FCX);
    New(FCList[FCX]);
    with FCList[FCX]^ do
      if extra then begin code:=Copy(s,1,3); flags:='X'; desc:='' end
      else begin
        p1:=Pos(',',s);
        if p1=0 then begin code:=Copy(s,1,3); flags:=''; desc:='' end
        else begin
          code:=Copy(s,1,p1-1);
          Delete(s,1,p1);
          p2:=Pos(',',s);
          if p2=0 then p2:=Length(s)+1;
          flags:=Copy(s,1,p2-1);
          desc:=Copy(s,p2+1,70);
        end;
      end;
  end;

procedure FCLoad;
  var t   : text;
      l   : string;
      i   : int;
      fn  : string;
      w   : string;
  function TryOpen (const name:string) : boolean;
    begin
      TryOpen:=No;
      if IOResult<>0 then ;
      fn:=addir+name;
      Assign(t,fn);
      FileMode:=0 or $40;
      Reset(t);
      if IOResult=0 then begin TryOpen:=Yes; Exit end;
      fn:=FindShared(name);
      Assign(t,fn);
      Reset(t);
      if IOResult=0 then TryOpen:=Yes;
    end;
  begin
    if FCLoaded then Exit;
    FCLoaded:=Yes;
    FCX:=0;
    if TryOpen('FCODES.TXT') then
    begin
      while not Eof(t) do
      begin
        ReadLn(t,l);
        if IOResult<>0 then Break;
        FCAdd(l,No);
      end;
      Close(t);
    end;
    if FCX=0 then
      for i:=1 to High(FCBuiltin) do FCAdd(FCBuiltin[i],No);
    FCN:=FCX;
    if TryOpen('XTRFCODE.TXT') then        { codes separated by blanks }
    begin
      while not Eof(t) do
      begin
        ReadLn(t,l);
        if IOResult<>0 then Break;
        while l<>'' do
        begin
          while (l<>'') and (l[1] in [' ',#9]) do Delete(l,1,1);
          w:='';
          while (l<>'') and not (l[1] in [' ',#9]) do begin w:=w+l[1]; Delete(l,1,1) end;
          if (w<>'') and (w[1]<>';') then FCAdd(w,Yes);
        end;
      end;
      Close(t);
    end;
    if IOResult<>0 then ;
  end;

function SameCI (const a,b:string) : boolean;
  begin
    SameCI:=UpCase(a)=UpCase(b);
  end;

{4.1.78: the setting of planets.nu a code needs (flags R, B, E before the race part), '' = none }
function FCNuSet (const f:string) : string;
  var i : int;
  begin
    FCNuSet:='';
    i:=1;
    while (i<=Length(f)) and not (f[i] in ['+','-']) do
    begin
      case f[i] of
        'R' : FCNuSet:='fcodesrbx';
        'B' : FCNuSet:='fcodesbdx';
        'E' : FCNuSet:='fcodesextraalchemy';
      end;
      inc(i);
    end;
  end;

function FCIsSpecial (const s:string) : boolean;
  var i : int;
      c : string;
  begin
    FCLoad;
    FCIsSpecial:=No;
    c:=s;
    while (c<>'') and (c[Length(c)]=' ') do Delete(c,Length(c),1);
    if c='' then Exit;
    for i:=1 to FCX do
      if (Pos('u',FCList[i]^.flags)=0) and SameCI(FCList[i]^.code,c) and
         (Addon.NU or (FCNuSet(FCList[i]^.flags)='')) then   {4.1.78: planets.nu: never at random, even with the setting off}
      begin FCIsSpecial:=Yes; Exit end;
  end;

{ c2ng FriendlyCodeList::isAllowedRandomCode }
function FCAllowedRandom (const s:fcstr) : boolean;
  var c : string[3];
  begin
    c:=s;
    FCAllowedRandom:=not (((c[1]='m') or (c[1]='M')) and ((c[2]='f') or (c[2]='F')))
      and (c[1]<>'X') and (c[1]<>'x')
      and (c[1]<>c[2]) and (c[1]<>c[3]) and (c[2]<>c[3])
      and (Pos('#',c)=0) and (Pos('?',c)=0)
      and not FCIsSpecial(c);
  end;

{ the race filter part of the flags (+x / -x) }
function FCRaceOK (const f:string; r:int) : boolean;
  var i,k : int;
      inc_,any : boolean;
  begin
    FCRaceOK:=Yes;
    i:=1;
    while (i<=Length(f)) and not (f[i] in ['+','-']) do inc(i);
    if i>Length(f) then Exit;
    inc_:=f[i]='+';
    any:=No;
    inc(i);
    while i<=Length(f) do
    begin
      k:=Pos(UpCase(f[i]),Elf);
      if k=r then any:=Yes;
      inc(i);
    end;
    if inc_ then FCRaceOK:=any else FCRaceOK:=not any;
  end;

{ flags before the race part }
function FCHas (const f:string; c:char) : boolean;
  var i : int;
  begin
    FCHas:=No;
    for i:=1 to Length(f) do
    begin
      if f[i] in ['+','-'] then Exit;
      if f[i]=c then begin FCHas:=Yes; Exit end;
    end;
  end;

function FCHostOK (const f:string) : boolean;
  begin
    if FCNuSet(f)<>'' then FCHostOK:=Addon.NU and NuSetOn(FCNuSet(f))      {4.1.78}
    else if FCHas(f,'P') then FCHostOK:=PHOST and not Addon.NU
    else if FCHas(f,'T') then FCHostOK:=not PHOST and not Addon.NU
    else FCHostOK:=Yes;
  end;

{ may an unregistered player use registered-only codes here? }
function RegRestricted : boolean;
  begin
    if Addon.NU then RegRestricted:=No
    else if PHOST then RegRestricted:=SWPlan and not AllowRegisteredFunctions   {4.1.73}
    else RegRestricted:=SWPlan;
  end;

function FCFind (const s:string) : int;
  var i : int;
  begin
    FCLoad;
    FCFind:=0;
    for i:=1 to FCN do
      if FCList[i]^.code=s then begin FCFind:=i; Exit end;
    for i:=1 to FCN do
      if SameCI(FCList[i]^.code,s) then begin FCFind:=i; Exit end;
  end;

function FCRegOnly (const s:string) : boolean;
  var i : int;
  begin
    FCRegOnly:=No;
    if not RegRestricted then Exit;
    i:=FCFind(s);
    if i=0 then Exit;
    FCRegOnly:=FCHas(FCList[i]^.flags,'r') and FCHostOK(FCList[i]^.flags);
  end;

procedure FCRegWarning (const s:string);
  begin
    if FCRegOnly(s) then
      NMessageBox('The friendly code "'+s+'" works only for registered players '+
        IIFStr(PHOST,'(PHost: AllowRegisteredFunctions = No)','(THost)')+
        ', and VPA64 found no registration (REG.KEY, registered PLANETS.EXE).','Friendly code');
  end;

function FCDesc (i:int) : string;
  var s : string;
      p,r : int;
      adj : boolean;
  begin
    s:=FCList[i]^.desc;
    p:=Pos('%',s);
    while (p>0) and (p<Length(s)) do
    begin
      adj:=s[p+1]='-';
      if adj then r:=Pos(UpCase(s[p+2]),Elf) else r:=Pos(UpCase(s[p+1]),Elf);
      Delete(s,p,IIF(adj,3,2));
      if r>0 then if adj then Insert(RAdj(r),s,p) else Insert(RShort(r),s,p);
      p:=Pos('%',s);
    end;
    FCDesc:=s;
  end;

function FCPick (forship,base:boolean; const cur:string) : string;
  const PerPage = 24;
        BX = 16; BY = 20; BW = 608; BH = 440;
  var   idx     : array [1..MaxFC] of int;
        n,c,top,i : int;
        k       : word;
        img     : pointer;
        isz     : long;
        f       : string;
        md0     : boolean;

  procedure Draw;
    var i,y : int;
        s   : string;
    begin
      SetFillStyle(SolidFill,Black);
      Bar(BX,BY,BX+BW,BY+BH);
      SetColor(LightGray);
      Rectangle(BX,BY,BX+BW,BY+BH);
      SetColor(White);
      OutTextXY(BX+8,BY+6,'Special friendly codes'+IIFStr(forship,' (ship)',IIFStr(base,' (planet, base)',' (planet)')));
      SetColor(LightGray);
      OutTextXY(BX+8,BY+18,'Up/Dn PgUp/PgDn, letter = jump, Enter = take, Esc = cancel');
      for i:=top to Min(n,top+PerPage-1) do
      begin
        y:=BY+34+(i-top)*16;
        with FCList[idx[i]]^ do
        begin
          if i=c then SetColor(Yellow) else SetColor(White);
          if FCHas(flags,'r') and RegRestricted then if i<>c then SetColor(DarkGray);
          OutTextXY(BX+12,y,code);
          s:=Copy(FCDesc(idx[i]),1,62);
          if FCHas(flags,'r') then s:=s+' (reg.)';
          if i=c then SetColor(White) else SetColor(LightGray);
          OutTextXY(BX+52,y,Copy(s,1,68));
        end;
        if i=c then begin SetColor(Yellow); Rectangle(BX+6,y-3,BX+BW-6,y+10) end;
      end;
      if n=0 then begin SetColor(DarkGray); OutTextXY(BX+12,BY+40,'No list (FCODES.TXT).') end;
    end;

  begin
    FCPick:='';
    FCLoad;
    n:=0;
    for i:=1 to FCN do
      with FCList[i]^ do
      begin
        f:=flags;
        if FCHas(f,'u') or not FCHostOK(f) or not FCRaceOK(f,player) then Continue;
        if forship then
        begin
          if not FCHas(f,'s') then Continue;
          if (lship<>nil) and (lship^.hull>0) then
          begin
            if FCHas(f,'a') and not (IsShipFunc(lship^,hfAlchemy) or IsShipFunc(lship^,hfRefinery) or
                                     IsShipFunc(lship^,hfAdvRefinery)) then Continue;
            if FCHas(f,'c') and (lship^.weapons<=0) and (lship^.bays<=0) and (lship^.launchers<=0) then Continue;
          end;
        end
        else if not (FCHas(f,'p') or (base and FCHas(f,'b'))) then Continue;
        inc(n); idx[n]:=i;
      end;
    c:=1;
    for i:=1 to n do if SameCI(FCList[idx[i]]^.code,cur) then c:=i;
    top:=Max(1,c-PerPage div 2);
    md0:=MouseDisabled;
    MouseOff;
    MouseDisabled:=True;
    isz:=ImageSize(BX,BY,BX+BW,BY+BH);
    GetMem(img,isz);
    GetImage(BX,BY,BX+BW,BY+BH,img^);
    Draw;
    repeat
      k:=ReadKey;
      case k of
        $4800 : if c>1 then dec(c);
        $5000 : if c<n then inc(c);
        $4900 : c:=Max(1,c-PerPage);
        $5100 : c:=Max(1,Min(n,c+PerPage));
        $4700 : c:=1;
        $4F00 : c:=Max(1,n);
        33..126 : if k<>ord('?') then
                  begin
                    i:=1;
                    while (i<=n) and (FCList[idx[i]]^.code[1]<>chr(k)) do inc(i);
                    if i>n then
                    begin
                      i:=1;
                      while (i<=n) and (UpCase(FCList[idx[i]]^.code[1])<>UpCase(chr(k))) do inc(i);
                    end;
                    if i<=n then c:=i;
                  end;
      end;
      if c<top then top:=c;
      if c>=top+PerPage then top:=c-PerPage+1;
      if (k<>13) and (k<>27) then Draw;
    until (k=13) or (k=27);
    PutImage(BX,BY,img^,NormalPut);
    FreeMem(img,isz);
    MouseDisabled:=md0;
    if not md0 then MouseOn;
    if (k=13) and (n>0) then FCPick:=FCList[idx[c]]^.code;
  end;

{ --------------------------------------------- WinPlan trailer (no DLL) }

const NMagic = 311;
      Magic : array [0..NMagic-1] of longint = (
{$I phdmagic.inc}
      );

procedure WinTrailerKeys (turnnr,playerid:int; const reg; var k:TWinTrailerKeys);
  var seed : longword;
      r    : longword;
      i,j  : int;
      ra   : array [0..49] of byte absolute reg;

  procedure Advance;
    begin
      seed:=longword(qword(134775813)*qword(seed)+1);
    end;
  function Rnd16 : longword;
    begin
      Advance;
      Rnd16:=seed shr 16;
    end;
  function RndMax (mx:longword) : longword;
    begin
      Advance;
      RndMax:=(((seed and $FFFF)*mx shr 16)+(seed shr 16)*mx) shr 16;
    end;

  begin
    { c2ng TurnFile::setRegistrationKey: rng(playerId + (turnNr << 16)) }
    seed:=longword(playerid)+(longword(turnnr) shl 16);
    FillChar(k,SizeOf(k),0);
    { regstr1[0] = line 1 xor key, regstr1[1] = key; then regstr2 }
    for j:=0 to 1 do
      for i:=0 to 24 do
      begin
        r:=RndMax(256) and $FF;
        k[8+j*50+25+i]:=r;
        k[8+j*50+i]:=ra[j*25+i] xor r;
      end;
    r:=Rnd16 shl 16;
    r:=r or Rnd16;
    r:=r and $7FFFFFFF;
    i:=turnnr mod NMagic;
    if i<0 then i:=0;
    seed:=longword(Magic[i]) xor r;
    Move(seed,k[0],4);
    Move(r,k[4],4);
  end;

begin
  RNamesOK:=No;
  FCLoaded:=No;
  FCN:=0; FCX:=0;
end.
