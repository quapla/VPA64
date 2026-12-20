# ==== 4.1.71: fixes of original VPA code, taken from VPA-Linux (c) 2026 Pablo Romano Gomez,
#      https://github.com/promano7/vpa-linux (fixes to VPA files: MPL 2.0) - commits named below ====

# B4 (bb13291): Super Spy on a lost planet must not keep our old ownership
f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, """                    if (Owner <> -1) then begin
                      p.owner:=owner;
                      eplan[id].owner:=owner;
                    end;""", """                    if (Owner <> -1) then begin
                      p.owner:=owner;
                      eplan[id].owner:=owner;
                    end
                    { 4.1.71 (VPA-Linux bb13291): the report names no owner (Super Spy) and the record
                      says ours (or a race we have data of): that is an old turn - forget it, else the
                      planet counts as ours today and the real owner's reports are thrown away }
                    else if (p.owner>=-1) and (p.owner<=RACE_UNKNOWN) and ((p.owner=player) or IsData[p.owner]) then
                      p.owner:=-1;""", s)
# B2 (a65026e): Space Dock message - the planet from the header if its name fits
s = lit(f, """  function GetPlanet : int;
    var pn      : int;""", """  { 4.1.71 (VPA-Linux a65026e): the header (-d0XXX) points to the planet of the
    base; several planets can share a name and GetPlanet takes the first }
  function HeaderPlanetMatches : boolean;
    var pn      : int;
    begin
      HeaderPlanetMatches:=No;
      if (msgobj and LockHi)<>LockP then Exit;
      pn:=msgobj and LockLo;
      if (pn<1) or (pn>NUM_PLANETS) then Exit;
      s:=Copy(mm.text[k],i,40);
      Trim(s);
      s1:=PlanName^[pn];
      Trim(s1);
      HeaderPlanetMatches:=(s=s1) or ((Length(s1)>=19) and (Copy(s,1,Length(s1))=s1));
    end;

  function GetPlanet : int;
    var pn      : int;""", s)
s = lit(f, "                            if (mt=mSurrender) or (mt=mSpaceDock) then msgobj:=0; { yes, from text }",
           "                            if mt=mSurrender then msgobj:=0; { yes, from text }\n"
           "                            if (mt=mSpaceDock) and not HeaderPlanetMatches then msgobj:=0;   {4.1.71: VPA-Linux a65026e}", s)
# B3 (a1b7069): 'B' only for a planet VPA holds
s = lit(f, "        'B'     : begin                       { Store building bases, Quapla }",
           "        'B'     : if (id>=1) and (id<=NUM_PLANETS) and (planet[id]<>nil) then   {4.1.71: VPA-Linux a1b7069}\n"
           "                  begin                       { Store building bases, Quapla }", s)
save(f, s)

# B9 (1146a54): emergency save inside a menu - take the reserved block back
f = 'vpa/vpaexit.pas'; s = load(f)
s = lit(f, """    if SimActive then Exit;
    if RWMode then begin
      if not Batch then SaveScr;""", """    if SimActive then Exit;
    if ResMem=nil then LockReservedMemory;   {4.1.71 (VPA-Linux 1146a54): a crash inside a menu freed it - the turn was lost}
    if RWMode then begin
      if not Batch then SaveScr;""", s)
# B12 (e43c6d5): header and version byte written separately (the header is 14 bytes)
s = lit(f, "      BlockWrite(f,DBHeader,DBHeadLen);",
           "      BlockWrite(f,DBHeader,SizeOf(DBHeader)); BlockWrite(f,DBVersion,1);   {4.1.71: VPA-Linux e43c6d5}", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "    BlockWrite(dst,DBHeader,DBHeadLen);",
           "    BlockWrite(dst,DBHeader,SizeOf(DBHeader)); BlockWrite(dst,DBVersion,1);   {4.1.71: VPA-Linux e43c6d5}", s)
# B1 (05e8fb9): no move prediction for foreign ships with incomplete data
s = lit(f, """              CalcMove(h,StdTowPtr(h),No);  
            end;""", """              if (h.hull<>-1) and (h.mission<>-1) and (h.fuel<>-1) and     {4.1.71: VPA-Linux 05e8fb9 -}
                 (h.mass<>-1) and (h.warp<>-1) and (h.El<>-1) then         {  Engines[-1]/Hulls[-1] otherwise}
                CalcMove(h,StdTowPtr(h),No);
            end;""", s)
# B7 (ec0461f): race[] only for owners 1..12
s = lit(f, "      if (colonists=0) then r:=race[player] else r:=race[owner];",
           "      if (colonists=0) or (owner<1) or (owner>NUM_RACES) then r:=race[player] else r:=race[owner];   {4.1.71: VPA-Linux ec0461f}", s)
save(f, s)
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "      if (colo=0) then r:=race[player] else r:=race[lplan^.owner];",
           "      if (colo=0) or (lplan^.owner<1) or (lplan^.owner>NUM_RACES) then r:=race[player] else r:=race[lplan^.owner];   {4.1.71: VPA-Linux ec0461f}", s)
save(f, s)

# B6 (32c75b3): ProcessTabs - up to 9 spaces
f = 'unit/strf.pas'; s = load(f)
s = lit(f, "\ts1\t: string[7];\n  begin\n    i:=Pos(#9,s);",
           "\ts1\t: string[9];        {4.1.71 (VPA-Linux 32c75b3): 9-(i and 7) can be 9 - string[7] overflowed}\n  begin\n    i:=Pos(#9,s);", s)
save(f, s)

# B5 (6be46ec): ini_save - a failed erase left IOResult set and the renames were skipped
f = 'vpa/ini.pas'; s = load(f)
s = lit(f, """        erase(bakfile);
        rename(infile,bakname);
        rename(tmpfile,inname);""", """        erase(bakfile);            if IOResult<>0 then ;   {4.1.71 (VPA-Linux 6be46ec): the first time there is no .BAK -}
        rename(infile,bakname);    if IOResult<>0 then ;   {  the pending error skipped both renames}
        rename(tmpfile,inname);    if IOResult<>0 then ;""", s)
save(f, s)

# B13 (2136b9f): Ctrl-F10 colours readable on black; viewport restored in DrawFleet
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "  CGExtKeyNames: array [1..135] of char =", """  { 4.1.71 (VPA-Linux 2136b9f): colour of each statistics line (Ctrl-F10) - the index
    as colour made line 1 dark blue on black }
  StatColor          : array[1..StatListMax] of byte =
                       ( LightBlue, LightGreen, LightRed, Yellow, LightCyan,
                         LightMagenta, White, LightGray, Brown, Green );

  CGExtKeyNames: array [1..151] of char =""", s)
s = lit(f, "      SetColor(i);\n      {legend}", "      SetColor(StatColor[i]);   {4.1.71}\n      {legend}", s)
s = lit(f, "        SetColor(j);\n        case ( (statList[j] and StatMaskVariant) shr 8 ) of",
           "        SetColor(StatColor[j]);   {4.1.71}\n        case ( (statList[j] and StatMaskVariant) shr 8 ) of", s)
s = lit(f, "        if (k=3) then exit;\n", "        if (k=3) then begin SetViewPort(vp.x1,vp.y1,vp.x2,vp.y2,vp.clip); exit end;   {4.1.71: VPA-Linux 2136b9f}\n", s)
# 15 (f25c5ad): StickyMouseRange in VPA64.INI [Interface]
s = lit(f, "                  extShowScoreValue,extConfirmNotes,kUnknown);",
           "                  extShowScoreValue,extConfirmNotes,extStickyMouseRange,kUnknown);", s)
s = lit(f, "      'KMARK SHOWSCOREVALUE CONFIRMNOTES  ';", "      'KMARK SHOWSCOREVALUE CONFIRMNOTES STICKYMOUSERANGE ';", s)
s = lit(f, "          extConfirmNotes           : begin ConfirmNotes:=YesNo; r:=true;  end;",
           """          extConfirmNotes           : begin ConfirmNotes:=YesNo; r:=true;  end;
          extStickyMouseRange       : begin StickyMouseRange:=Value(s);   {4.1.71: VPA-Linux f25c5ad}
                                        if StickyMouseRange<0 then StickyMouseRange:=0;
                                        if StickyMouseRange>100 then StickyMouseRange:=100;
                                        r:=true; end;""", s)
save(f, s)
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "        StickyMouse     : boolean = On;\n",
           "        StickyMouse     : boolean = On;\n"
           "        StickyMouseRange : int = 1;   {4.1.71 (VPA-Linux f25c5ad): pixels the pointer may move and stay on the object (classic 1)}\n", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "      if (mEv0=EvMouseMove) and StickyMouse and (Abs(MouseX-sx)<2) and (Abs(MouseY-sy)<2) then",
           "      if (mEv0=EvMouseMove) and StickyMouse and (Abs(MouseX-sx)<=StickyMouseRange) and (Abs(MouseY-sy)<=StickyMouseRange) then   {4.1.71}", s)
save(f, s)
f = 'vpa/ini.pas'; s = load(f)
s = lit(f, "   ini_add(ini_file_vpa,'Interface','StickyMouse','',ini_size_bool,@StickyMouse);\n",
           "   ini_add(ini_file_vpa,'Interface','StickyMouse','',ini_size_bool,@StickyMouse);\n"
           "   ini_add(ini_file_vpa,'Interface','StickyMouseRange','',ini_size_int,@StickyMouseRange);   {4.1.71}\n", s)
save(f, s)

# 14 (b346f94 idea, colours by Alexander Bezborodov): PHost build queue position coloured
#    relative to the number of all starbases (GEN score); grey when the hull changed
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, """          if hull_nr<>ue^.hull then SetColor(Red) else SetColor(Green);""", """          if hull_nr<>ue^.hull then SetColor(LightGray)          {4.1.71: the position no longer applies}
          else begin                                         {4.1.71 (VPA-Linux b346f94): share of all bases}
            nbq:=0;
            for ibq:=1 to 11 do inc(nbq,TTurn^.score[ibq][4]);
            if nbq<=0 then SetColor(White)
            else if ue^.qpos*100>nbq*50 then SetColor(LightRed)
            else if ue^.qpos*100>nbq*25 then SetColor(Yellow)
            else if ue^.qpos*100>nbq*10 then SetColor(LightGreen)
            else SetColor(White);
          end;""", s)
save(f, s)
s = load(f)
s = lit(f, "        ue      : PUtil39QueueEntry;\n        no_c    : boolean;\n",
           "        ue      : PUtil39QueueEntry;\n        no_c    : boolean;\n        nbq,ibq : longint;   {4.1.71}\n", s)
save(f, s)
