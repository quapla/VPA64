# ==== 4.1.74 B1: fixes (C) 2026 by Steffen Frey, MPL 2.0 ====
# 36: cc/vpacc.pas NUM_PLANETS = 500 shadowed VPAData.NUM_PLANETS (2047) in every unit that
#     uses VPACC after VPAData (vpa2, vpa3, vpa4, building, msgread, messages, screen, vpainit ...)
# 38: '+' on the real turn always asks before the simulation starts
# 39: planets.nu mail editor (Alt-D): Esc asks "Save message? Y/N" as in F3, no Ctrl-Enter

# ---- 36: one planet/ship limit for the whole program
f = 'cc/vpacc.pas'; s = load(f)
s = lit(f, """CONST NUM_SHIPS   = 2047;  {4.0: was 999}
       {$IFDEF VPA510}
          NUM_PLANETS = 510;       {experimental for 510 planets}
       {$ELSE}
          NUM_PLANETS = 500;       {Standard 500 planets}
       {$ENDIF}""",
"""{4.1.74: the same limits as VPAData. These constants shadow VPAData's in every unit that names
 VPACC after VPAData; with 500 here planets 501+ of planets.nu games were not drawn, not
 selectable and missing in many loops.}
CONST NUM_SHIPS   = VPAData.NUM_SHIPS;    {4.0: was 999; 4.1.74: from VPAData (2047)}
      NUM_PLANETS = VPAData.NUM_PLANETS;  {4.1.74: was 500 (510 with VPA510); from VPAData}""", s)
save(f, s)

# PHost build queue (util.dat record 39): ids above the array are no entry
f = 'cc/phostm.pas'; s = load(f)
s = lit(f, "  IF (queue<>NIL) AND (queue^[base].bid=base)",
           "  IF (queue<>NIL) AND (base>=1) AND (base<=NUM_PLANETS) AND (queue^[base].bid=base)   {4.1.74: range}", s)
save(f, s)

# vpainit LoadMap/MergeMaps: the merged XYPLAN.DAT of a classic game keeps its 500 records
# (classic multi-map game only: DFiles and ExplMap; planets.nu writes its own XYPLAN.DAT)
f = 'vpa/vpainit.pas'; s = load(f)
a = s.index('  procedure MergeMaps;')
b = s.index('  begin\n    if TEnd^.data=nil then Exit;\n    Writeln(\'Reading starmap...\');', a)
mm = s[a:b]
n = mm.count('NUM_PLANETS')
assert n == 6, n
mm = mm.replace("    const Xsum  = 998681;",
                "    const Xsum  = 998681;\n          XYN   = 500;   {4.1.74: classic XYPLAN.DAT has 500 records (NUM_PLANETS is 2047 now)}", 1)
mm = mm.replace('var   pxy1  : array [1..NUM_PLANETS] of xypair;', 'var   pxy1  : array [1..XYN] of xypair;   {4.1.74: XYN}', 1)
mm = mm.replace('NUM_PLANETS', 'XYN')
s = s[:a] + mm + s[b:]
save(f, s)

# ---- 38: '+' asks every time when no simulation is running
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "{+}     ord('+'): if SimActive or (SimWas and (turn=today) and (TTurn^.next=nil)) then SimKey(1)   {4.1.61: else asks first}",
           "{+}     ord('+'): if SimActive then SimKey(1)   {4.1.61: else asks first; 4.1.74: always asks, also after an earlier simulation}", s)
s = lit(f, "{ 4.1.55: + on the real turn without a simulation so far }",
           "{ 4.1.55: + on the real turn without a running simulation (4.1.74: every time) }", s)
save(f, s)
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, "{ 4.1.55: starts False;: the simulation was used in this session (then + goes on) }",
           "{ 4.1.55: starts False;: the simulation was used in this session (4.1.74: + asks anyway) }", s)
save(f, s)

# ---- 39: Alt-D mail editor: Esc -> "Save message? Y/N" (as F3), Ctrl-Enter is a new line
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """      sent (VGAP message lines): Enter starts a new line (paragraph), Ctrl-Enter
      puts it into the outbox, Esc cancels.  #13 in inp = paragraph end }""",
"""      sent (VGAP message lines): Enter starts a new line (paragraph); 4.1.74: Esc asks
      "Save message? Y/N" as F3 does: Y/Enter into the outbox, N/Esc throws it away;
      Ctrl-Enter is a new line like Enter.  #13 in inp = paragraph end }""", s)
s = lit(f, """          OutTextXY(44*8,EY+20,   'Enter      new line');
          OutTextXY(44*8,EY+32,   'Ctrl-Enter into the outbox');
          OutTextXY(44*8,EY+44,   'Esc        cancel');""",
"""          OutTextXY(44*8,EY+20,   'Enter      new line');
          OutTextXY(44*8,EY+32,   'Esc        end: save?');           {4.1.74: no Ctrl-Enter}
          OutTextXY(44*8,EY+44,   '           Y outbox, N discard');""", s)
s = lit(f, """            13    : begin
                      t:=inp; Insert(#13,t,cp+1);
                      if Wrap(t) then begin inp:=t; inc(cp) end;
                    end;
            27    : if inp<>'' then
                    begin
                      Clear(44*8,EY+140,639,EY+150);
                      SetColor(Yellow);
                      OutTextXY(44*8,EY+140,'Throw it away? (Y/N)');
                      q:=ReadKey;
                      if not ((q=ord('y')) or (q=ord('Y')) or (q=ord('j')) or (q=ord('J'))) then kk:=0;
                    end;""",
"""            10,13 : begin                  {4.1.74: Ctrl-Enter (10) is a new line too}
                      t:=inp; Insert(#13,t,cp+1);
                      if Wrap(t) then begin inp:=t; inc(cp) end;
                    end;
            27    : begin                  {4.1.74: as F3: Save message? Y/N}
                      doSave:=No;
                      if inp<>'' then
                      begin
                        Clear(44*8,EY+140,639,EY+150);
                        SetColor(LightGray);
                        OutTextXY(44*8,EY+140,'Save message? Y/N');
                        SetColor(Yellow);
                        OutTextXY((44+14)*8,EY+140,'Y N');
                        repeat q:=ReadKey
                        until (q=13) or (q=27) or (q=ord('y')) or (q=ord('Y')) or (q=ord('j')) or (q=ord('J'))
                              or (q=ord('n')) or (q=ord('N'));
                        doSave:=(q=13) or (q=ord('y')) or (q=ord('Y')) or (q=ord('j')) or (q=ord('J'));
                      end;
                    end;""", s)
s = lit(f, """        until (kk=10) or (kk=27);
        if (kk=10) and (inp<>'') then           { 4.1.42: as a normal outbox message }""",
"""        until kk=27;
        if doSave and (inp<>'') then              { 4.1.42: as a normal outbox message; 4.1.74: Esc + Y }""", s)
s = lit(f, """          ok   : boolean;
          t    : AnsiString;
      function Wrap (const s:AnsiString) : boolean;""",
"""          ok   : boolean;
          doSave : boolean;                 {4.1.74: Esc answered with Y}
          t    : AnsiString;
      function Wrap (const s:AnsiString) : boolean;""", s)
s = lit(f, """        inp:=''; cp:=0;
        lbot:=EY-16; Draw;""", """        inp:=''; cp:=0; doSave:=No;          {4.1.74}
        lbot:=EY-16; Draw;""", s)
save(f, s)
