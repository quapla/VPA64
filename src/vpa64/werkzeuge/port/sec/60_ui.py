# ==== 4.1.72: start screen (c) 2026, Alt-F2 = saved turn, Alt-F1 -> suite, Alt-D editor 15 lines,
#      zoom in the escape point chooser ====
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "    StartC(26*8+72,'2026');", "    StartC(26*8+72,'(c) 2026');            {4.1.72}", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
# F11 also switches the window in some setups (like Alt-Enter): the saved turns are on Alt-F2 as well
s = lit(f, "{F11}   $8500   : GoTurn;\n", "{F11}   $8500   : GoTurn;\n{~f2}   $6900   : GoTurn;                    {4.1.72: F11 can be the window switch}\n", s)
save(f, s)

# Alt-F1: the help collection (VPAHELP.INI, external viewer) is in the VPA64 Suite now
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, """begin
  Mouseoff;
	ini_showmenu(ini_file_vpahelp,true);
	DrawRightScreen;
	Drawmap(TRUE);
	ForceKey:=13;
  Mouseon; 
end;""", """begin                                     {4.1.72: the help files live in the VPA64 Suite now}
  Clear(0,454,479,479);
  SetColor(Yellow);
  OutTextXY(4,458,'Help files: in the VPA64 Suite - button');
  OutTextXY(4,468,'"Help files" (VPA64SUITE.INI [Helps])');
end;""", s)
save(f, s)

# Alt-D: the editor has 15 lines (as many as a message in F3); the list moves up so it stays visible
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "          inp    : AnsiString;\n          rs     : string[20];\n",
           "          inp    : AnsiString;\n          rs     : string[20];\n          lbot   : int;                    {4.1.72: lowest line of the list (the editor sits below)}\n", s)
s = lit(f, """        Line(0,440,639,440);
        { the newest messages that fit, counted back from "top" }
        y:=436; first:=top+1;""", """        if lbot>=436 then Line(0,440,639,440);
        { the newest messages that fit, counted back from "top" }
        y:=lbot; first:=top+1;""", s)
s = lit(f, """        if n=0 then begin SetColor(LightGray); OutTextXY(8,40,'No messages.') end;
        SetColor(LightGray);
        OutTextXY(0,468,'Enter - write""", """        if n=0 then begin SetColor(LightGray); OutTextXY(8,40,'No messages.') end;
        if lbot<436 then Exit;                 {4.1.72: the editor is below}
        SetColor(LightGray);
        OutTextXY(0,468,'Enter - write""", s)
s = lit(f, "      const EY = 262;                      { first line of the editor }",
           "      const EY = 312;                      { first line of the editor; 4.1.72: 15 lines (was 262, 20) }", s)
s = lit(f, "      function Wrap (const s:AnsiString) : boolean;   { fills ls/ll/nl; No when over 20 lines }",
           "      function Wrap (const s:AnsiString) : boolean;   { fills ls/ll/nl; No when over 15 lines }", s)
s = s.replace("              if nl>=20 then begin Wrap:=No; Exit end;", "              if nl>=15 then begin Wrap:=No; Exit end;   {4.1.72}")
assert s.count("if nl>=15 then") == 2
s = lit(f, """      begin
        inp:=''; cp:=0;
        repeat
          Wrap(inp); Where;
          Clear(0,EY-10,639,479);
          SetColor(DarkGray); Rectangle(0,EY-6,41*8+4,EY+20*10+1);""", """      begin
        inp:=''; cp:=0;
        lbot:=EY-16; Draw;                 {4.1.72: the older messages move up above the editor}
        repeat
          Wrap(inp); Where;
          Clear(0,EY-10,639,479);
          SetColor(DarkGray); Rectangle(0,EY-6,41*8+4,EY+15*10+1);""", s)
s = lit(f, "          OutTextXY(44*8,EY+116,  NStr0(nl)+' of 20 lines');", "          OutTextXY(44*8,EY+116,  NStr0(nl)+' of 15 lines');", s)
save(f, s)
s = load(f)
s = lit(f, "      rs:=RName[r]; Trim(rs);\n", "      rs:=RName[r]; Trim(rs);\n      lbot:=436;                          {4.1.72}\n", s)
s = lit(f, "          13    : if canEdit then begin Write1; Load; top:=n; Draw end;",
           "          13    : if canEdit then begin Write1; lbot:=436; Load; top:=n; Draw end;   {4.1.72: list back to full height}", s)
save(f, s)

# Alt-E escape points: zoom with Tab / Shift-Tab / wheel, a click chooses (like the sweep chooser)
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, """      Say(m,'<- -> choose   Ctrl-Enter set   Esc cancel');
      kk:=ReadKey;
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=EscN;
        $4D00,$5000 : if k<EscN then inc(k) else k:=1;
      end;
    until (kk=13) or (kk=10) or (kk=27);""", """      Say(m,'<- -> choose  Tab/wheel zoom  Ctrl-Enter set  Esc');
      ClickKeys:=Yes;                     {4.1.72: zoom and clicks as in the sweep chooser}
      WheelZoom:=Yes;
      kk:=ReadKey;
      WheelZoom:=No;
      ClickKeys:=No;
      if kk=$FD00 then                    { a click: the nearest escape point }
      begin
        Scr2Abs(MouseX,MouseY,ax,ay);
        j:=k; bd:=1E18;
        for i:=1 to EscN do
        begin
          dd:=Sqr(1.0*hs^.x+EscX[i]-ax)+Sqr(1.0*hs^.y+EscY[i]-ay);
          if dd<bd then begin bd:=dd; j:=i end;
        end;
        k:=j;
      end;
      if (kk=9) or (kk=$0F00) or (kk=$9400) or (kk=$FB00) or (kk=$FC00) then
        if Abs2Scr(hs^.x+EscX[k],hs^.y+EscY[k],x2,y2) then begin MouseX:=x2; MouseY:=y2 end;   { zoom around the point }
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=EscN;
        $4D00,$5000 : if k<EscN then inc(k) else k:=1;
        9,$FB00     : if ratioN<NRatios then Zoom(1);
        $0F00,$FC00 : if ratioN>1 then Zoom(255);
        $9400       : Zoom(0);
      end;
    until (kk=13) or (kk=10) or (kk=27);""", s)
save(f, s)
s = load(f)
s = lit(f, "  var n,ox,oy,w,k,i,sx,sy,x2,y2 : int;\n      hs : sptr;\n      m  : string[79];\n      kk : word;\n      a0,a,best : double;\n",
           "  var n,ox,oy,w,k,i,sx,sy,x2,y2 : int;\n      hs : sptr;\n      m  : string[79];\n      kk : word;\n      a0,a,best : double;\n      ax,ay,j : int;           {4.1.72}\n      bd,dd : double;\n", s)
save(f, s)

# 4.1.72: the start line in the console window
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "'======    64-bit rewrite 2026 by Steffen Frey and Claude.ai    ======'",
           "'======        Rewrite (C) 2026 by Steffen Frey (Quapla)        ======'", s)
save(f, s)
