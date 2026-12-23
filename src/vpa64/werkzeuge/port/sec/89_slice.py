# 4.1.73 (a6): planets.nu slices (Shift-B), backlog item 25.
# - Ctrl-J (was Ctrl-L) chooses the homeworld of the slice under the pointer, only among
#   the planets INSIDE its circle; the circle lies around the homeworld found, else around
#   the X (expected place). No planet inside: hint "enlarge it with Ctrl-H".
# - Ctrl-H changes the circle radius of that slice (also inside the Ctrl-J choice; the key C
#   of 4.1.70 is gone). Outside a slice circle Ctrl-H draws the hyperjump circles as before.
# - Ctrl-L is again "planet connections" (extfeat) on layer B, too.
# Key codes (ptccrt, kmGO32): Ctrl-J and Ctrl-Enter both give 10, Ctrl-H and Backspace both
# give 8. Ctrl-H is told apart by the Ctrl state (as DrawHYPCircles did), Ctrl-J by the J key
# being held and Enter not (GetAsyncKeyState); otherwise 10 stays Ctrl-Enter = set waypoint.
# NU only (Addon.NU and NuShowB); THost/PHost unchanged.

# ---------------------------------------------------------------- vpa2.pas
f = 'vpa/vpa2.pas'; s = load(f)

# the radius: any value 1..3000 ly, stored as before (r<slice>=ly)
s = lit(f, """          Val(Copy(l,p+1,4),SecRad[k],code);
          if (code<>0) or (SecRad[k]<10) or (SecRad[k]>999) then SecRad[k]:=81;""",
"""          Val(Copy(l,p+1,5),SecRad[k],code);
          if (code<>0) or (SecRad[k]<1) or (SecRad[k]>3000) then SecRad[k]:=81;   {4.1.73: A6 - any radius 1..3000}""", s)

# drawing: a large circle must not overflow the 16-bit int
s = lit(f, "      r:=SecRad[k]*ratio2 div ratio1;            {4.1.70}",
           "      r:=MinL(30000,long(SecRad[k])*ratio2 div ratio1);   {4.1.70; 4.1.73: A6 - large circles}", s)

# panel texts
s = lit(f, """      PanLine(LightGray,'Ctrl-K: name');
      PanLine(LightGray,'Ctrl-L: homeworld');
    end;""",
"""      PanLine(LightGray,'Ctrl-K: name');
      PanLine(LightGray,'Ctrl-J: homeworld');   {4.1.73: A6 - was Ctrl-L}
    end;
    PanLine(LightGray,'Ctrl-H: circle');        {4.1.73: A6}""", s)

# SecChooseHW: replaced as a whole (from its comment to the Ctrl-K procedure)
a = s.find("{4.1.66: Ctrl-L - the homeworld of the slice under the pointer by hand: the")
b = s.find("{4.1.42: Ctrl-K - the player names the slice under the cursor}")
assert a > 0 and b > a and s.count("procedure SecChooseHW;") == 1
s = s[:a] + r"""{4.1.73: A6 - Ctrl-J and Ctrl-Enter both come as 10 (ptccrt): it is Ctrl-J only while the
  J key is held and Enter is not (GetAsyncKeyState); else Ctrl-Enter as before}
{$IFDEF WINDOWS}
function SecAsyncKey (vk:longint) : smallint; stdcall; external 'user32.dll' name 'GetAsyncKeyState';
{$ENDIF}
function SecCtrlJ : boolean;
  begin
{$IFDEF WINDOWS}
    SecCtrlJ:=((SecAsyncKey(Ord('J')) and $8000)<>0) and ((SecAsyncKey($0D) and $8000)=0);
{$ELSE}
    SecCtrlJ:=No;
{$ENDIF}
  end;

{4.1.73: A6 - Ctrl-H and Backspace both come as 8: Ctrl-H while Ctrl or the H key is held
  (and Backspace is not)}
function SecCtrlH : boolean;
  begin
{$IFDEF WINDOWS}
    SecCtrlH:=((KbdFlags and KbdCtrl<>0) or ((SecAsyncKey(Ord('H')) and $8000)<>0)) and
              ((SecAsyncKey($08) and $8000)=0);
{$ELSE}
    SecCtrlH:=KbdFlags and KbdCtrl<>0;
{$ENDIF}
  end;

{4.1.73: A6 - the slice for Ctrl-J / Ctrl-H: its name or circle under the pointer; with
  angle also the slice the pointer is in by its direction from the centre; -1 none }
function SecUnderPtr (angle:boolean) : int;
  var ax,ay,k : int;
      a,step  : double;
  begin
    SecUnderPtr:=-1;
    if not SecDone then SecCompute;
    if not SecOK then Exit;
    Scr2Abs(MouseX,MouseY,ax,ay);
    k:=SecAtLabel;
    if k<0 then k:=SecAtPoint(ax,ay);
    if (k<0) and angle then
    begin
      step:=2*Pi/SecN;
      a:=SecAT2(ay-SecCY,ax-SecCX)-SecA0;
      while a<-step/2 do a:=a+2*Pi;
      while a>=2*Pi-step/2 do a:=a-2*Pi;
      k:=Round(a/step);
      if (k<0) or (k>=SecN) then k:=-1;
    end;
    SecUnderPtr:=k;
  end;

{4.1.73: A6 - the centre of the circle of slice k: the homeworld found, else the X}
procedure SecCentre (k:int; var cx,cy:double);
  begin
    if SecHW[k]>0 then begin cx:=TTurn^.data^.xyplan[SecHW[k],1]; cy:=TTurn^.data^.xyplan[SecHW[k],2] end
    else begin cx:=SecCX+SecR0*Cos(SecA0+k*2*Pi/SecN); cy:=SecCY+SecR0*Sin(SecA0+k*2*Pi/SecN) end;
  end;

{4.1.73: A6 - the circle of slice k on the map (white, solid)}
procedure SecDrawCircle (k:int);
  var cx,cy : double;
      xx,yy : int;
  begin
    SecCentre(k,cx,cy);
    SetViewPort(0,0,479,479,ClipOn);
    Abs2Scr(Round(cx),Round(cy),xx,yy);
    SetColor(White);
    DrawWCircle(xx,yy,MinL(30000,long(SecRad[k])*ratio2 div ratio1));
    SetViewPort(0,0,639,479,ClipOn);
  end;

{4.1.73: A6 - Ctrl-H: the radius of the circle of slice k, typed in the panel; Yes = changed}
function SecEditRad (k:int) : boolean;
  var ss : string;
      v,code : int;
  begin
    SecEditRad:=No;
    PanLine(Yellow,'HW circle [ly]:');
    ss:=GetStrMore(MX0,PanY,4,NStr0(SecRad[k]));
    if GetStrKey=27 then Exit;
    Trim(ss);
    Val(ss,v,code);
    if (code<>0) or (v<1) or (v>3000) then Exit;
    if v=SecRad[k] then Exit;
    SecRad[k]:=v;
    SecLabSave;
    SecEditRad:=Yes;
  end;

{4.1.73: A6 - Ctrl-H on layer B with the pointer in a slice circle (or on its name)}
procedure SecCircle;
  var k : int;
  begin
    k:=SecUnderPtr(No);
    if k<0 then Exit;
    DrawMap(Yes);
    SecDrawCircle(k);
    SecPanel(k);
    SecEditRad(k);
    SecPanK:=0;
    PanClear;
    DrawMap(Yes);
  end;

{4.1.66: Ctrl-L - the homeworld of the slice under the pointer by hand.
 4.1.73: A6 - now Ctrl-J, and only the planets INSIDE the circle of the slice (around the
  homeworld found, else around the X) can be chosen: arrows or a click choose, Enter,
  Ctrl-Enter or a double click set, Del back to the guess, Ctrl-H the circle, Esc back }
procedure SecChooseHW;
  const NMax = 250;
  var ax,ay,k,i,j,n,cur,top,xx,yy : int;
      cx,cy,d,td : double;
      pl : array [1..NMax] of int;
      dd : array [1..NMax] of double;
      kk : word;
      lt : longint;
  procedure Build;                     {the planets within the circle, nearest first}
    var q,jj,tq : int;
    begin
      n:=0;
      for q:=1 to NUM_PLANETS do
        with TTurn^.data^ do
          if (xyplan[q,1]>=0) and not NuPlanetoid(q) then
          begin
            d:=Sqrt(Sqr(xyplan[q,1]-cx)+Sqr(xyplan[q,2]-cy));
            if d>SecRad[k] then Continue;
            if n<NMax then inc(n) else if d>=dd[n] then Continue;
            pl[n]:=q; dd[n]:=d;
            jj:=n;
            while (jj>1) and (dd[jj-1]>dd[jj]) do
            begin tq:=pl[jj]; pl[jj]:=pl[jj-1]; pl[jj-1]:=tq; td:=dd[jj]; dd[jj]:=dd[jj-1]; dd[jj-1]:=td; dec(jj) end;
          end;
      cur:=1; top:=1;
      for q:=1 to n do if pl[q]=SecHW[k] then cur:=q;
    end;
  begin
    k:=SecUnderPtr(Yes);
    if k<0 then Exit;
    if k=0 then
    begin
      Clear(0,464,479,479);
      SetColor(Yellow);
      OutTextXY(4,466,'Ctrl-J: your own slice - put the cursor into another');
      Exit;
    end;
    lt:=0;
    SecCentre(k,cx,cy);
    Build;
    ClickKeys:=Yes;
    repeat
      DrawMap(Yes);
      SecDrawCircle(k);
      SetViewPort(0,0,479,479,ClipOn);
      if n>0 then
      begin
        Abs2Scr(TTurn^.data^.xyplan[pl[cur],1],TTurn^.data^.xyplan[pl[cur],2],xx,yy);
        SetColor(Yellow);
        Circle(xx,yy,7);
      end
      else begin
        Clear(0,464,479,479);
        SetColor(Yellow);
        OutTextXY(4,466,'No planet in the circle - enlarge it with Ctrl-H');
      end;
      SetViewPort(0,0,639,479,ClipOn);
      PanClear;
      PanLine(Yellow,'Slice '+SecName(k)+': homeworld');
      PanLine(LightGray,'HW circle: '+NStr0(SecRad[k])+' ly');
      if n=0 then
      begin
        PanLine(LightRed,'No planet in the');
        PanLine(LightRed,'circle - enlarge');
        PanLine(LightRed,'it with Ctrl-H');
      end;
      if cur<top then top:=cur;
      if cur>top+9 then top:=cur-9;
      for i:=top to Min(n,top+9) do
        PanLine(IIF(i=cur,White,DarkGray),NStr0(pl[i])+'  '+NStr0(Round(dd[i]))+' ly'+Copy(' *',1,2*Ord(pl[i]=SecSet[k])));
      if n>0 then
      begin
        PanLine(LightGray,'Up/Down, click:');
        PanLine(LightGray,'  planet');
        PanLine(LightGray,'Enter, Ctrl-Enter,');
        PanLine(LightGray,'double click: set');
      end;
      PanLine(LightGray,'Ctrl-H: circle');
      PanLine(LightGray,'Del: the guess');
      PanLine(LightGray,'Esc: back');
      kk:=ReadKey;
      if (kk=8) and SecCtrlH then         {Ctrl-H (not Backspace): the circle}
      begin
        ClickKeys:=No;
        if SecEditRad(k) then Build;
        ClickKeys:=Yes;
        kk:=0;
      end;
      if kk=10 then kk:=13;
      if (kk=13) and (n=0) then kk:=0;
      if (kk=$FD00) and (n>0) then       {a click picks the nearest planet in the circle; again or with Ctrl: set}
      begin
        Scr2Abs(MouseX,MouseY,ax,ay);
        if Sqr(1.0*ax-cx)+Sqr(1.0*ay-cy)<=Sqr(1.0*SecRad[k]+5) then
        begin
          j:=cur; d:=1E12;
          for i:=1 to n do
          begin
            td:=Sqr(1.0*TTurn^.data^.xyplan[pl[i],1]-ax)+Sqr(1.0*TTurn^.data^.xyplan[pl[i],2]-ay);
            if td<d then begin d:=td; j:=i end;
          end;
          if (j=cur) and ((KbdFlags and KbdCtrl<>0) or ((MsTimer-lt>=0) and (MsTimer-lt<500))) then kk:=13;
          cur:=j; lt:=MsTimer;
        end;
      end;
      if n>0 then
        case kk of
          $4800 : if cur>1 then dec(cur);
          $5000 : if cur<n then inc(cur);
          $4900 : cur:=Max(1,cur-10);
          $5100 : cur:=Min(n,cur+10);
        end;
    until (kk=13) or (kk=27) or (kk=$5300);
    ClickKeys:=No;
    if kk<>27 then
    begin
      if kk=13 then SecSet[k]:=pl[cur] else SecSet[k]:=0;
      SecLabSave;
      SecDone:=No;
    end;
    SecPanK:=0;
    PanClear;
    DrawMap(Yes);
  end;

""" + s[b:]

# the keys of the main loop: Ctrl-J the homeworld, Ctrl-H the circle, Ctrl-L back to extfeat
s = lit(f, "{^h}    8       : if KbdFlags and KbdCtrl<>0 then DrawHYPCircles;",
"""{^h}    8       : if Addon.NU and NuShowB and SecCtrlH and (SecUnderPtr(No)>=0) then begin SecCircle; MouseMove; ch:=0 end   {4.1.73: A6 - layer B: the slice circle}
                  else if KbdFlags and KbdCtrl<>0 then DrawHYPCircles;""", s)
s = lit(f, "{^l}    12      : if Addon.NU and NuShowB then begin SecChooseHW; DrawMap(Yes); MouseMove; ch:=0 end;   {4.1.66; 4.1.68 the key is used}",
           "{^l: 4.1.73: A6 - planet connections (extfeat) also on layer B; the slice homeworld is Ctrl-J}", s)
s = lit(f, """{^ent}  10,
{auml}    132   : if RWMode then SetWayPoint;""",
"""{^ent}  10      : if Addon.NU and NuShowB and SecCtrlJ then begin SecChooseHW; MouseMove; ch:=0 end   {4.1.73: A6 - Ctrl-J (also 10): the slice homeworld, was Ctrl-L}
                  else if RWMode then SetWayPoint;
{auml}    132   : if RWMode then SetWayPoint;""", s)
save(f, s)

# ---------------------------------------------------------------- extfeat.pas
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "{^l}    12      : if not (Addon.NU and NuShowB) then ShowConnections;   {4.1.68: on layer B Ctrl-L is the homeworld}",
           "{^l}    12      : ShowConnections;   {4.1.73: A6 - on layer B, too (the homeworld is Ctrl-J now)}", s)
save(f, s)
