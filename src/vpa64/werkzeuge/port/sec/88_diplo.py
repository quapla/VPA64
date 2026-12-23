# 4.1.73 (A4): PHost/THost diplomacy (Alt-D), PHost command messages, message editor,
# special friendly codes (FCODES.TXT), util.dat 22/54, WinPlan turn keys without VPH35.DLL.
# New unit port/files/phdiplo.pas (+ phdmagic.inc, FCODES.TXT -> phdfcode.inc) is copied into vpa/.
# Parts derived from PCC2ng/PCC2 (C) Stefan Reuther & contributors, PCC II License Terms.
import os as _os
_pf = _os.path.join(_os.path.dirname(_os.path.abspath(__file__)), 'files')

def _cp(name):
    s = open(_os.path.join(_pf, name), encoding='latin-1').read()
    save('vpa/' + name, s)

_cp('phdiplo.pas')
_cp('phdmagic.inc')

# the friendly code list built into VPA64 (same text as FCODES.TXT, which overrides it when present)
_fl = []
for _l in open(_os.path.join(_pf, 'FCODES.TXT'), encoding='latin-1').read().replace('\r', '').split('\n'):
    if _l.strip() and not _l.startswith(';'):
        _fl.append(_l.strip())
_inc = ['{ 4.1.73: made by port/sec/88_diplo.py from FCODES.TXT - derived from PCC2 specs/fcodes.cc,',
        '  (C) Stefan Reuther & contributors, PCC II License Terms }',
        'const FCBuiltin : array [1..%d] of string[90] = (' % len(_fl)]
for _i, _l in enumerate(_fl):
    _inc.append("  '" + _l.replace("'", "''") + "'" + (',' if _i < len(_fl) - 1 else ');'))
save('vpa/phdfcode.inc', '\n'.join(_inc) + '\n')

# ---- phostm: enemies (util.dat 54) and "report seen" flag
f = 'cc/phostm.pas'; s = load(f)
s = lit(f, "VAR PAlliance:TPHostAllianceRecord;\n",
           "VAR PAlliance:TPHostAllianceRecord;\n"
           "VAR PEnemies   : WORD;      {4.1.73: util.dat 54, bit i = player i is a permanent enemy}\n"
           "    PAllyValid : BOOLEAN;   {4.1.73: util.dat 22 seen for the own race}\n", s)
save(f, s)

# ---- msgread: util.dat 22 like c2ng (short record, level flag alone counts) and 54
f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, """          22    : begin                                 { Alliance }
                    BlockRead(f,util_all,Sizeof(util_all));
                    for i:=0 to 4 do begin
                      k:=32+(1 shl i);
                      for j:=1 to 11 do begin
                        if ((util_all[j] and k)=k) then alliance[i,race,j]:=2;
                        if ((util_all[j+11] and k)=k) then alliance[i,j,race]:=2;
                        if ((util_all[j+22] and k)=k) then alliance[i,race,j]:=1;
                        if ((util_all[j+33] and k)=k) then alliance[i,j,race]:=1;
                      end;
                    end;
                  end;
""", """          22    : if uh.rsize>=22 then begin            { Alliance }
                    {4.1.73: as c2ng udata/parser.cpp processAlliances - the conditional
                     bytes are optional (older PHost: 22 bytes), a level counts by its
                     own bit (0x20 is the main "ally" offer, not needed for a level),
                     conditional only together with the offer. Values as before:
                     2 = offered, 1 = conditional, 0 = none }
                    FillChar(util_all,Sizeof(util_all),0);
                    BlockRead(f,util_all,Min(uh.rsize,Sizeof(util_all)));
                    for i:=0 to 4 do begin
                      k:=1 shl i;
                      for j:=1 to 11 do begin
                        if (util_all[j] and k)<>0 then
                          alliance[i,race,j]:=IIF((util_all[j+22] and k)<>0,1,2)
                        else alliance[i,race,j]:=0;
                        if (util_all[j+11] and k)<>0 then
                          alliance[i,j,race]:=IIF((util_all[j+33] and k)<>0,1,2)
                        else alliance[i,j,race]:=0;
                      end;
                    end;
                    if race=player then begin   {4.1.73: for the diplomacy screen (Alt-D); bit $20 -> pha_Valid}
                      for j:=1 to 11 do begin
                        PAlliance.OfferedTo[j]:=(util_all[j] and $1F) or IIF((util_all[j] and $20)<>0,pha_Valid,0);
                        PAlliance.OfferedFrom[j]:=(util_all[j+11] and $1F) or IIF((util_all[j+11] and $20)<>0,pha_Valid,0);
                        PAlliance.ConditionalTo[j]:=util_all[j+22] and $1F;
                        PAlliance.ConditionalFrom[j]:=util_all[j+33] and $1F;
                      end;
                      PAllyValid:=Yes;
                    end;
                  end;
          54    : if (race=player) and (uh.rsize>=2) then begin   {4.1.73: permanent enemies (PHost 4.0i+)}
                    BlockRead(f,util_buf,2);
                    PEnemies:=util_buf[1] or (word(util_buf[2]) shl 8);
                  end;
""", s)
save(f, s)

# ---- scores: Alt-D under PHost / THost
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "Mouse,Keyboard,NuGame,Messages;",
           "Mouse,Keyboard,NuGame,Messages,PHDiplo {4.1.73};", s)
s = lit(f, "    if not (Addon.NU and NuInfo) then Exit;\n    MouseOff;\n    MouseDisabled:=True;\n    mx:=MouseX; my:=MouseY;\n    OpenData(f,'RACE.NM',Yes);\n    Seek(f,11*30);\n    BlockRead(f,RName,11*20);\n    CloseData(f);\n    rows:=0;\n    for i:=1 to 11 do\n      if NuRel[i].known",
           "    if not Addon.NU then begin ClassicDiplomacy; Exit end;   {4.1.73: PHost / THost diplomacy}\n"
           "    if not (Addon.NU and NuInfo) then Exit;\n    MouseOff;\n    MouseDisabled:=True;\n    mx:=MouseX; my:=MouseY;\n    OpenData(f,'RACE.NM',Yes);\n    Seek(f,11*30);\n    BlockRead(f,RName,11*20);\n    CloseData(f);\n    rows:=0;\n    for i:=1 to 11 do\n      if NuRel[i].known", s)
save(f, s)

# ---- messages: PHost command list (C), WinPlan size, classic message encoding
f = 'vpa/messages.pas'; s = load(f)
s = lit(f, "        PHostM\n{$ENDIF}{,PVCR};", "        PHostM,PHDiplo   {4.1.73}\n{$ENDIF}{,PVCR};", s)
s = lit(f, """    j:=0;
    with m do
      for k:=1 to 20 do
      begin""", """    j:=0;
    with m do
      for k:=1 to IIF(Addon.NU,20,Max(lines,1)) do   {4.1.73: THost/PHost - only the lines used, each ends with 26 (as PCC2ng)}
      begin""", s)
s = lit(f, "\tWriteKey('Forward');\n",
           "\tWriteKey('Forward');\n"
           "\tif PHOST and not Addon.NU then WriteKey('Cmds');   {4.1.73: PHost command messages}\n", s)
s = lit(f, """	while not KeyPressed do
	  if Timer>t0+1 then begin DrawCursor; t0:=Timer end;
	if cur then DrawCursor;
	ch:=ReadKey;""", """	if WPMess and not Addon.NU then      {4.1.73: WinPlan takes at most 600 characters a message}
	begin
	  Clear((MsgX+26)*8,KeyY+8,(MsgX+47)*8,KeyY+15);
	  if msize>WPMax then SetColor(LightRed) else SetColor(cMsg);
	  OutTextXY((MsgX+26)*8,KeyY+8,'WinPlan '+NStr(Max(msize,0))+'/'+NStr(WPMax));
	end;
	while not KeyPressed do
	  if Timer>t0+1 then begin DrawCursor; t0:=Timer end;
	if cur then DrawCursor;
	ch:=ReadKey;""", s)
s = lit(f, """	ord('s'): if msgn[msgt]>0 then
		  begin
		    FileMessage(m);""", """	ord('c'): if PHOST and not Addon.NU then   {4.1.73: the PHost command messages (CMDn.TXT)}
		  begin
		    PHostCommandList;
		    helpscr:=6;
		    DrawMsgScreen;
		    WriteMsgLine(m_In);
		    ii:=succ(msgt);
		  end;
	ord('s'): if msgn[msgt]>0 then
		  begin
		    FileMessage(m);""", s)
save(f, s)

# ---- vpadata: random friendly codes never special
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "        Screen,ExtFeat,VPA3,Building,Keyboard\n", "        Screen,ExtFeat,VPA3,Building,Keyboard,PHDiplo {4.1.73}\n", s)
s = lit(f, """procedure RandomFCode (var s:fcstr);
  begin
    s[1]:=FCChar[Random(36)];
    s[2]:=FCChar[36+Random(26)];
    s[3]:=FCChar[Random(62)];
  end;""", """procedure RandomFCode (var s:fcstr);
  var n : int;
  begin
    n:=0;
    repeat                              {4.1.73: never a special code (FCODES.TXT, XTRFCODE.TXT), as PCC2ng}
      s[1]:=FCChar[Random(36)];
      s[2]:=FCChar[36+Random(26)];
      s[3]:=FCChar[Random(62)];
      inc(n);
    until FCAllowedRandom(s) or (n>200);
  end;""", s)
save(f, s)

# ---- vpa3: friendly code picker ("?") and registered-only warning
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "{$IFDEF VPACC}\n     ,Hullfunc\n{$ENDIF};", "{$IFDEF VPACC}\n     ,Hullfunc\n{$ENDIF}\n     ,PHDiplo {4.1.73};", s)
s = lit(f, """      s:=GetStr(MX0+7*8,l0,3);
      MouseDisabled:=False;""", """      s:=GetStr(MX0+7*8,l0,3);
      if (s='?') and (GetStrKey=13) then     {4.1.73: list of the special codes}
        s:=FCPick(p_s=Sh,(p_s=Pl) and (lbase<>nil),s0);
      MouseDisabled:=False;""", s)
s = lit(f, """    else s:=s0;
    Move(s[1],rs,3);
    Clear(MX0+7*8,l0,639,l0+7);""", """    else s:=s0;
    if (not rnd) and (s<>s0) then FCRegWarning(s);   {4.1.73: registered-only code, player not registered}
    Move(s[1],rs,3);
    Clear(MX0+7*8,l0,639,l0+7);""", s)
save(f, s)

# ---- rst_trn: VPH35.DLL optional, THost alliance codes, PHost commands
f = 'vpa/rst_trn.pas'; s = load(f)
s = lit(f, "{$IFDEF VPACC},\n        PHostM\n{$ENDIF};", "{$IFDEF VPACC},\n        PHostM\n{$ENDIF},PHDiplo {4.1.73};", s)
s = lit(f, "\tCloseData(f);\n\tOpenData(f,'VPH35.DLL',Yes);\n",
           "\tCloseData(f);\n"
           "\tif not OpenData(f,'VPH35.DLL',No) then      {4.1.73: not needed any more - the keys are computed}\n"
           "\t  Writeln('No VPH35.DLL - VPA64 computes the WinPlan turn keys (as PCC2ng).');\n", s)
s = lit(f, "\tsnfirst\t: boolean;\n  procedure PutI2 (i:int);",
           "\tsnfirst\t: boolean;\n"
           "\twk\t: TWinTrailerKeys;\t{4.1.73}\n"
           "\ttShip\t: int;\t\t{4.1.73: first own ship - carries the THost alliance codes}\n"
           "\ttFC\t: fcstr;\n"
           "  procedure PutI2 (i:int);", s)
s = lit(f, """  procedure SendPHostCommands;
    var s, s1 : string;
        p, p0 : PPHostCommand;
    begin""", """  { 4.1.73: THost alliances ($thost-allies in CMDn.TXT): the codes ffX/FFX/eeX as
    friendly code changes of the first own ship, then its own code again
    (derived from PCC2ng TurnFile::sendTHostAllies) }
  procedure SendTAllies(const arg:string);
    var codes : string;
        i     : int;
    begin
      THostAllyFCodes(arg, codes);
      if codes='' then Exit;
      if tShip<=0 then begin
        Writeln('No ship - the THost alliance codes are not sent.');
        Exit;
      end;
      i := 1;
      while i+2 <= length(codes) do begin
        k := tShip;
        PutCmd(1, 7);
        BlockWrite(cmd, codes[i], 3);
        inc(i, 3);
      end;
      k := tShip;
      PutCmd(1, 7);
      BlockWrite(cmd, tFC, 3);
    end;
  procedure SendPHostCommands;
    var s, s1 : string;
        p, p0 : PPHostCommand;
    begin""", s)
s = lit(f, """      while p<>nil do begin
        if p^.Cmd=phc_SendFile then""", """      while p<>nil do begin
        if (p^.Cmd=phc_TAlliance) and not PHOST then SendTAllies(p^.arg) else   {4.1.73}
        if p^.Cmd=phc_SendFile then""", s)
s = lit(f, "    OpenRW(dat,'SHIP'+plstr+'.DAT',Yes);\n    OpenRW(dis,'SHIP'+plstr+'.DIS',Yes);\n",
           "    tShip:=0;                  {4.1.73}\n"
           "    OpenRW(dat,'SHIP'+plstr+'.DAT',Yes);\n    OpenRW(dis,'SHIP'+plstr+'.DIS',Yes);\n", s)
s = lit(f, "      k:=h.when;\t{corresponds to ID in DAT/DIS}\n      DiffArr(1,h.fcode,h0.fcode,3);\n",
           "      k:=h.when;\t{corresponds to ID in DAT/DIS}\n"
           "      if (tShip=0) and (h.owner=player) then begin tShip:=k; Move(h.fcode,tFC,3) end;   {4.1.73}\n"
           "      DiffArr(1,h.fcode,h0.fcode,3);\n", s)
s = lit(f, """      OpenData(dat,'VPH35.DLL',Yes);
      Seek(dat,(today-2)*4+347);""", """      if not OpenData(dat,'VPH35.DLL',No) then
      begin                     {4.1.73: no VPH35.DLL - vphKey and garbled reg strings as PCC2ng}
        WinTrailerKeys(today,player,PlanetsRegInfo,wk);
        BlockWrite(trn,wk,SizeOf(wk));
      end
      else begin
      Seek(dat,(today-2)*4+347);""", s)
s = lit(f, """      for i:=1 to 25 do byte(s[i+25]):=byte(s[i+25]) xor byte(PlanetsRegInfo[2,i]);
      BlockWrite(trn,s[26],25);
""", """      for i:=1 to 25 do byte(s[i+25]):=byte(s[i+25]) xor byte(PlanetsRegInfo[2,i]);
      BlockWrite(trn,s[26],25);
      end;                      {4.1.73}
""", s)
save(f, s)

# ---- vpa2: Alt-D on the map reaches the diplomacy for every host
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "{~d}    $2000   : if Addon.NU then Exit;   {4.1.21: diplomacy}",
           "{~d}    $2000   : Exit;                    {4.1.21: diplomacy; 4.1.73: PHost / THost too}", s)
save(f, s)
