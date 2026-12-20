# 4.1.71 (ion): ion storm movement and drag rules for THost and PHost.
#
# Rules (THost = Host 3.22.003+, PHost 4):
#   speed: more than 250 MeV warp 8, else radius below 200 warp 6, else warp 2/3/4
#          at random (20/48/32 %)  - Stefan Reuther, ion.html; phost4doc formulas.html
#   heading: changes by up to +-10 degrees per turn.  HOST moves along the reported
#          heading and picks the new one afterwards; PHost picks it before moving
#          (phost4doc pcontrol.html, MoveIonStorms) - VPA-Linux b052e9d
#   drag:  0.75 x warp^2 along the new heading, before the ships move.
#          HOST: 150 MeV or more (class 4/5, ion.html); PHost: more than 150 MeV,
#          and voltage/radius change in MoveIonStorms before IonStormEffects, a
#          growing storm by 2*Random(6), a weakening one by -(4..14).
# planets.nu (Addon.NU, NUION) keeps the code of 4.1.27 unchanged.
#
# Parts taken from VPA-Linux 9a1fab3, 8ce074a, b052e9d (VPA/EXTFEAT.PAS,
# (c) 2026 Pablo Romano Gomez, MPL 2.0); speed rules derived from PCC2 / Stefan
# Reuther's ion storm description (c) Stefan Reuther.

# ---------------------------------------------------------------- vpadata.pas
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """function  IonDragAt (sx,sy,moves:int; var d:TIonDrag) : boolean;
function  IonFixed (sh:int; var dx,dy:int) : boolean;""",
"""function  IonDragAt (sx,sy,moves:int; var d:TIonDrag) : boolean;
{ 4.1.71: ion storm rules of THost (Host 3.22.003+) and PHost, see IonWarpRange }
function  IonWarpRange (ion:iptr; var w1,w2:int) : int;
function  IonWarpChance (ion:iptr; w:int) : int;
procedure IonNextPos (ion:iptr; moves:int; var px,py:int);
function  IonDrags (ion:iptr) : boolean;
function  IonFixed (sh:int; var dx,dy:int) : boolean;""", s)

s = lit(f, """function IonDragAt (sx,sy,moves:int; var d:TIonDrag) : boolean;
  var i,v,best,c,n : int;
      px,py        : long;
      dd,bd        : long;
      g            : real;
  begin
    FillChar(d,SizeOf(d),0);
    IonDragAt:=No;
    best:=0; bd:=0;
    if (TTurn=nil) or (TTurn^.data=nil) then Exit;
""",
"""{ 4.1.71: ion storm rules for THost and PHost.
  Speed rules of Host 3.22.003 and later, the same in PHost - derived from PCC2,
  Stefan Reuther's ion storm description (ion.html), (c) Stefan Reuther; PHost:
  phost4doc formulas.html.  Taken from VPA-Linux 9a1fab3 (IonFcGetWarps),
  (c) 2026 Pablo Romano Gomez, MPL 2.0:
    more than 250 MeV: warp 8, else radius below 200: warp 6,
    else warp 2 (20%), 3 (48%) or 4 (32%) at random.
  Returns the likely warp, w1..w2 the possible ones.  planets.nu: its own warp. }
function IonWarpRange (ion:iptr; var w1,w2:int) : int;
  begin
    if Addon.NU then
    begin
      w1:=ion^.warp; w2:=w1;
    end
    else if ion^.voltage>250 then begin w1:=8; w2:=8 end
    else if ion^.radius<200 then begin w1:=6; w2:=6 end
    else begin w1:=2; w2:=4 end;
    if w1=w2 then IonWarpRange:=w1 else IonWarpRange:=3;
  end;

{ 4.1.71: chance in % that the storm moves at warp w next turn }
function IonWarpChance (ion:iptr; w:int) : int;
  var w1,w2 : int;
  begin
    IonWarpRange(ion,w1,w2);
    if (w<w1) or (w>w2) then IonWarpChance:=0
    else if w1=w2 then IonWarpChance:=100
    else if w=2 then IonWarpChance:=20
    else if w=3 then IonWarpChance:=48
    else IonWarpChance:=32;
  end;

{ 4.1.71: likely centre after 1 or 2 moves (likely warp, heading unchanged) }
procedure IonNextPos (ion:iptr; moves:int; var px,py:int);
  var w,w1,w2 : int;
      d       : real;
  begin
    w:=IonWarpRange(ion,w1,w2);
    d:=1.0*w*w*moves;
    px:=ion^.x+Round(Sin(ion^.heading*Pi/180.0)*d);
    py:=ion^.y+Round(Cos(ion^.heading*Pi/180.0)*d);
  end;

{ 4.1.71: does the storm drag ships next turn (THost/PHost)?  The same test for
  the Alt-I distance mode, S-Drag, the map and the simulation.
  HOST: storms of 150 MeV or more (class 4 and 5, ion.html); a growing storm
  from 143 MeV on is counted, as in VPA-Linux daa69b4 (the order of growth and
  ship effects is not documented for HOST).
  PHost: more than 150 MeV, and the voltage changes before the effects
  (MoveIonStorms before IonStormEffects, pcontrol.html): growing storms gain
  2*Random(6) (0..10), weakening ones lose 4..14 MeV (formulas.html).  Counted
  when it is more likely than not: growing from 145, weakening from 159 MeV. }
function IonDrags (ion:iptr) : boolean;
  var v : int;
  begin
    v:=ion^.voltage;
    if PHOST then
    begin
      if ion^.grow then IonDrags:=v>=145 else IonDrags:=v>=159;
    end
    else IonDrags:=(v>=150) or (ion^.grow and (v>=143));
  end;

{ 4.1.71: THost/PHost part of IonDragAt.  The storm moves at its likely warp
  (IonWarpRange); prob counts all possible warps (with their chance) and
  headings (+-10 degrees). }
function IonDragHost (sx,sy,moves:int; var d:TIonDrag) : boolean;
  var i,best,c,w,w1,w2,wl : int;
      px,py            : int;
      dd               : long;
      g,dr,ex,ey,sum   : real;
      drag,res         : boolean;
  begin
    IonDragHost:=No; res:=No;
    best:=0;
    with TTurn^.data^ do
      for i:=1 to 50 do
        if ion[i]<>nil then
        begin
          IonNextPos(ion[i],moves,px,py);
          dd:=Sqr(long(px)-sx)+Sqr(long(py)-sy);
          if dd>long(ion[i]^.radius)*ion[i]^.radius then Continue;
          drag:=IonDrags(ion[i]);
          if (best=0) or (drag and not res) or
             ((drag=res) and (ion[i]^.voltage>ion[best]^.voltage)) then
          begin
            best:=i; res:=drag;
          end;
        end;
    if best=0 then Exit;
    IonDragHost:=res;
    d.ion:=best;
    with TTurn^.data^.ion[best]^ do
    begin
      d.volt:=voltage;
      if res and (d.volt<150) then d.volt:=150;   { growing: dragging next turn }
      wl:=IonWarpRange(TTurn^.data^.ion[best],w1,w2);
      dr:=0.75*wl*wl;
      d.dist:=Round(dr);
      d.dx:=Round(Sin(heading*Pi/180.0)*dr);
      d.dy:=Round(Cos(heading*Pi/180.0)*dr);
      if Gravity then g:=GravityRange+0.5 else g:=0.5;
      sum:=0;
      for w:=w1 to w2 do
        for c:=-10 to 10 do
        begin
          ex:=Sin((heading+c)*Pi/180.0)*0.75*w*w-d.dx;
          ey:=Cos((heading+c)*Pi/180.0)*0.75*w*w-d.dy;
          if Sqrt(ex*ex+ey*ey)<=g then sum:=sum+IonWarpChance(TTurn^.data^.ion[best],w);
        end;
      d.prob:=Round(sum/21);
    end;
  end;

function IonDragAt (sx,sy,moves:int; var d:TIonDrag) : boolean;
  var i,v,best,c,n : int;
      px,py        : long;
      dd,bd        : long;
      g            : real;
  begin
    FillChar(d,SizeOf(d),0);
    IonDragAt:=No;
    best:=0; bd:=0;
    if (TTurn=nil) or (TTurn^.data=nil) then Exit;
    if not Addon.NU then begin IonDragAt:=IonDragHost(sx,sy,moves,d); Exit end;   {4.1.71: THost/PHost}
""", s)
s = lit(f, """{ 4.1.27: ion storm drag of a position.  planets.nu cloudy storms add up""",
"""{ 4.1.27: ion storm drag of a position (4.1.71: planets.nu only, THost and
  PHost in IonDragHost).  planets.nu cloudy storms add up""", s)
save(f, s)

# ---------------------------------------------------------------- simul.pas
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """      if IonDragAt(src^.ship[i]^.x,src^.ship[i]^.y,1,idr) and (idr.prob>=50) then""",
"""      if IonDragAt(src^.ship[i]^.x,src^.ship[i]^.y,1,idr) and ((idr.prob>=50) or not Addon.NU) then   {4.1.71: THost/PHost always}""", s)
s = lit(f, """        with w^.ion[i]^ do MoveBy(x,y,heading,warp);""",
"""        with w^.ion[i]^ do
        begin
          if not Addon.NU then warp:=IonWarpRange(w^.ion[i],ic1,ic2);   {4.1.71: THost/PHost speed rules}
          MoveBy(x,y,heading,warp);
        end;""", s)
s = lit(f, """      idr   : TIonDrag;
      tx,ty : int;""", """      idr   : TIonDrag;
      ic1,ic2 : int;    {4.1.71}
      tx,ty : int;""", s)
save(f, s)

# ---------------------------------------------------------------- vpa2.pas (map: storms next turn)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """            if warp>0 then
            begin
              Abs2Scr(x+Round(Sin(heading*Pi/180.0)*long(warp)*warp),
                      y+Round(Cos(heading*Pi/180.0)*long(warp)*warp),xx,yy);""",
"""            if not Addon.NU then                 {4.1.71: THost/PHost speed rules}
            begin
              IonNextPos(ion[i],1,x2,y2);
              Abs2Scr(x2,y2,xx,yy);
              SetColor(IIF(showI,IIF(voltage<50,LightGreen,IIF(voltage<150,White,LightRed)),Black));
              DashDotWCircle(xx,yy,long(radius)*ratio2 div ratio1);
            end
            else if warp>0 then
            begin
              Abs2Scr(x+Round(Sin(heading*Pi/180.0)*long(warp)*warp),
                      y+Round(Cos(heading*Pi/180.0)*long(warp)*warp),xx,yy);""", s)
save(f, s)

# ---------------------------------------------------------------- extfeat.pas
f = 'vpa/extfeat.pas'; s = load(f)

# Alt-O: THost/PHost forecast with outlines
s = lit(f, """procedure SetIonStormColors;
  var     x1, y1          : int;     {Screen 0-479}""",
"""{ 4.1.71: Alt-O for THost and PHost: where the ion storms will be in one and
  two turns, drawn as dotted outlines (nothing filled).  Taken from VPA-Linux
  9a1fab3, 8ce074a and b052e9d (IonFcGetCenters, IonFcLikely, DrawIonForecast),
  (c) 2026 Pablo Romano Gomez, MPL 2.0; speed rules derived from PCC2 (Stefan
  Reuther, ion.html), see IonWarpRange.  All possible centres are computed
  (warps x headings +-10; HOST keeps the heading on the first move, PHost
  already changes it).  Next turn: dense dots at the likely position (likely
  warp, heading unchanged) with a white cross, sparse dots around all of the
  area it may cover; the turn after: the same in dark grey. }
const IonFcMax = 3969;               { (3 warps x 21 headings)^2 }
type  IonFcCenters = record
        n    : int;
        x, y : array [1..IonFcMax] of int;
      end;

procedure IonFcMove (x,y,heading,warp:int; var nx,ny:int);
  var d : real;
  begin
    d:=1.0*warp*warp;
    nx:=x+Round(Sin(heading*Pi/180.0)*d);
    ny:=y+Round(Cos(heading*Pi/180.0)*d);
  end;

procedure IonFcGetCenters (ion:iptr; turns:int; var c:IonFcCenters);
  var w1,w2,i,j,a,a1,amax,x1,y1 : int;
  begin
    c.n:=0;
    IonWarpRange(ion,w1,w2);
    if PHOST then amax:=10 else amax:=0;
    for i:=w1 to w2 do
      for a1:=-amax to amax do
      begin
        IonFcMove(ion^.x,ion^.y,ion^.heading+a1,i,x1,y1);
        if turns<2 then
        begin
          inc(c.n); c.x[c.n]:=x1; c.y[c.n]:=y1;
        end
        else
          for j:=w1 to w2 do
            for a:=-10 to 10 do
            begin
              inc(c.n);
              IonFcMove(x1,y1,ion^.heading+a1+a,j,c.x[c.n],c.y[c.n]);
            end;
      end;
  end;

procedure IonFcDraw (ion:iptr; turns:int; col:byte);
  var c          : IonFcCenters;
      i,j,na,fx,fy,sx,sy : int;
      rs         : long;
      r,th,ux,uy,dx,dy,b,q,rho : real;
  begin
    IonFcGetCenters(ion,turns,c);
    IonNextPos(ion,turns,fx,fy);
    r:=ion^.radius;
    rs:=long(ion^.radius)*ratio2 div ratio1;
    na:=Round(2*Pi*rs/(4*turns));            { a dot every 4 (8) pixels }
    if na<16 then na:=16;
    if na>720 then na:=720;
    for j:=0 to na-1 do
    begin
      th:=2*Pi*j/na;
      ux:=Sin(th); uy:=Cos(th);
      if Abs2Scr(fx+Round(r*ux),fy+Round(r*uy),sx,sy) then PutPixel(sx,sy,col);
      if not Odd(j) then
      begin
        rho:=r;                                { the farthest circle in this direction }
        for i:=1 to c.n do
        begin
          dx:=c.x[i]-fx; dy:=c.y[i]-fy;
          b:=dx*ux+dy*uy;
          q:=b*b-dx*dx-dy*dy+r*r;
          if (q>=0) and (b+Sqrt(q)>rho) then rho:=b+Sqrt(q);
        end;
        if (rho>r+1.5) and Abs2Scr(fx+Round(rho*ux),fy+Round(rho*uy),sx,sy) then PutPixel(sx,sy,col);
      end;
    end;
    if Abs2Scr(fx,fy,sx,sy) then
    begin
      SetColor(IIF(turns<2,White,DarkGray));
      SetLineStyle(SolidLn,0,NormWidth);
      Line(sx-3,sy,sx+3,sy);
      Line(sx,sy-3,sx,sy+3);
    end;
  end;

procedure IonForecastHost;
  var k : int;
  begin
    DrawMap(Yes);
    MouseOff;
    SetViewPort(0,0,479,479,ClipOn);
    with TTurn^.data^ do
    begin
      for k:=1 to 50 do
        if (ion[k]<>nil) and (ion[k]^.voltage>0) and (ion[k]^.radius>0) then
          IonFcDraw(ion[k],2,DarkGray);
      for k:=1 to 50 do
        if (ion[k]<>nil) and (ion[k]^.voltage>0) and (ion[k]^.radius>0) then
          with ion[k]^ do
            IonFcDraw(ion[k],1,IIF(voltage<50,cmIWeak,IIF(voltage<150,cmIMod,cmIDang)));
    end;
    SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
    Clear(0,0,479,24);
    SetColor(Yellow);
    if PHOST then OutTextXY(0,4,'Ion forecast PHost: dots +1 turn, grey +2')
             else OutTextXY(0,4,'Ion forecast HOST: dots +1 turn, grey +2');
    MouseOn;
  end;

procedure SetIonStormColors;
  var     x1, y1          : int;     {Screen 0-479}""", s)
s = lit(f, """  begin
    k2 := 0;
    xa := 479; xb := 0;   { Umgekehrte Anfangswerte""",
"""  begin
    if not ADDON.NU then begin IonForecastHost; Exit end;   {4.1.71: THost/PHost}
    k2 := 0;
    xa := 479; xb := 0;   { Umgekehrte Anfangswerte""", s)

# Alt-I distance mode: THost/PHost use IonDragAt (same test as S-Drag)
s = lit(f, """    {storms drag for 75% of own movement}
    d:=Round( long(ion^.warp*ion^.warp) * 0.75 );
""",
"""    {storms drag for 75% of own movement}
    d:=Round( long(ion^.warp*ion^.warp) * 0.75 );
    if not ADDON.NU then   {4.1.71: THost/PHost: likely warp, heading +-10, all possible warps}
    begin
      wl:=IonWarpRange(ion,w1,w2);
      d:=Round(0.75*wl*wl);
      CompensateDrag(mx, my, ion^.heading, d);
      Abs2Scr(mx,my,px,py);
      MoveMouseTo(px,py);
      WriteCoord;
      LockDistTarget(mx,my);
      for w:=w1 to w2 do
        for i:=-10 to 10 do begin
          if w<>wl then color:=DarkGray
          else if Abs(i)>5 then color:=LightGreen
          else color:=White;
          x:=mx; y:=my;
          Drag(x, y, ion^.heading+i, Round(0.75*w*w));
          if Abs2Scr(x,y,x1,y1) then PutPixel(x1,y1,color);
        end;
      Exit;
    end;
""", s)
s = lit(f, """  sx := dlx; sy := dly;
""",
"""  sx := dlx; sy := dly;
  if not ADDON.NU then   {4.1.71: THost/PHost: the same test as IonDragAt (S-Drag, map, simulation)}
  begin
    Clear(0,0,479,24);
    SetColor(Yellow);
    if IonDragAt(sx,sy,1,idr) then
    begin
      OutTextXY(0,4,'inside Ion Storm '+NStr0(idr.ion)+' - '+NStr0(TTurn^.data^.ion[idr.ion]^.voltage)+
                ' MeV, drag '+NStr0(idr.dist)+' ly, '+NStr0(idr.prob)+'% sure');
      HandleStorm(mx, my, TTurn^.data^.ion[idr.ion]);
    end
    else OutTextXY(0,4,'Not inside any Ion Storms (dragging next turn)');
    Exit;
  end;
""", s)
s = lit(f, """    color   : int;""", """    color   : int;
    w,w1,w2,wl : int;    {4.1.71}""", s)
s = lit(f, """  dstr    : int;
  PrTurn  : tptr;
  inside  : boolean;
""", """  dstr    : int;
  PrTurn  : tptr;
  inside  : boolean;
  idr     : TIonDrag;   {4.1.71}
""", s)
save(f, s)
