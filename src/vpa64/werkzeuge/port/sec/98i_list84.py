# ==== 4.1.84: backlog 69, 75, 78, 79, 80 and the end of the fight in the combat simulator ====
# (C) 2026 by Steffen Frey, MPL 2.0.

# ---- 69 (G18): the colour of the mining rate was random when nothing was calculated
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """        add    : int;
  begin
    l:=0;
    if p<>nil then
     with p^ do
      if (owner>0) and (owner<=11) and (Nrace<>-1) and (mines<>-1) and (NTDMc<>0) then begin
""", """        add    : int;
  begin
    l:=0;
    if plimited<>nil then plimited^:=False;           {4.1.84}
    if p<>nil then
     with p^ do
      if (owner>0) and (owner<=11) and (Nrace<>-1) and (mines<>-1) and (NTDMc<>0) then begin
""", s)

# ---- 78: Alt-Shift-E: from the escape point only the own ship reaches the warp well of a planet in the next turn
s = lit(f, "procedure EscCompute (n,w:int);                                  {4.1.46}\n",
"""procedure EscCompute (n,w:int);                                  {4.1.46}
var       EscPl : array [1..EscMax] of int;                      {4.1.84: planet for the next turn}
procedure EscSpecial (n:int);                                    {4.1.84}
""", s)
s = lit(f, "{ 4.1.29: a foreign ship on the same place (it could intercept or tow) }\nfunction EnemyHere",
"""{ 4.1.84: of the escape points at warp 9 only those from which the ship reaches the warp well of a
  planet in the next turn, again with warp 9, while the interceptor, 1 ly beside, reaches it with
  no waypoint at all.  EscPl = this planet; one entry for each planet. }
procedure EscSpecial (n:int);
  const RM = 170;
  type  TReach = array [-RM..RM,-RM..RM] of boolean;
        TPt    = record ex,ey,wx,wy,pl : int end;
  var   R    : ^TReach;
        sh   : sptr;
        tr,x,y,fx,fy,i,p,k,m : int;
        l    : longint;
        Pt   : array [1..EscMax] of TPt;
  function Diff_ (a,b:int) : longint;
    var d : longint;
    begin
      d:=longint(a)-b;
      if MapWrap then
      begin
        if d>MapSize div 2 then d:=d-MapSize
        else if d<-(MapSize div 2) then d:=d+MapSize;
      end;
      Diff_:=d;
    end;
  function Into (dx,dy:longint) : boolean;               { can a ship end in the well around dx,dy }
    var a,b : int;
        u,v : longint;
    begin
      Into:=Yes;
      for a:=-GravityRange to GravityRange do
        for b:=-GravityRange to GravityRange do
          if not RoundWells or (longint(a)*a+longint(b)*b<=longint(GravityRange)*GravityRange) then
          begin
            u:=dx+a; v:=dy+b;
            if u*u+v*v<=longint(tr)*tr then Exit;
            if (Abs(u)<=RM) and (Abs(v)<=RM) then if R^[u,v] then Exit;
          end;
      Into:=No;
    end;
  begin
    EscCompute(n,9);
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (EscN=0) then Exit;
    if not Gravity then begin EscN:=0; Exit end;
    tr:=81;
    if ADDON.NU and NuHullGravitonic(sh^.hull) then tr:=162;
    New(R);
    FillChar(R^,SizeOf(R^),0);
    for x:=-(2*tr+3) to 2*tr+3 do
      for y:=-(2*tr+3) to 2*tr+3 do
      begin
        l:=longint(x)*x+longint(y)*y;
        if l<=longint(tr)*tr then Continue;
        HostMove(x,y,tr,fx,fy);
        if (Abs(fx)<=RM) and (Abs(fy)<=RM) then R^[fx,fy]:=Yes;
      end;
    k:=0; m:=0;
    with TTurn^.data^ do
      for i:=1 to EscN do
      begin
        HostMove(EscX[i],EscY[i],tr,fx,fy);              { here the interceptor ends }
        for p:=1 to NUM_PLANETS do
          if (xyplan[p,1]>0) and not NuPlanetoid(p) then
          begin
            l:=Sqr(Diff_(xyplan[p,1],sh^.x+EscX[i]))+Sqr(Diff_(xyplan[p,2],sh^.y+EscY[i]));
            if (l<Sqr(longint(tr)-2)) or (l>Sqr(longint(tr)+8)) then Continue;
            if not Into(Diff_(xyplan[p,1],sh^.x+EscX[i]),Diff_(xyplan[p,2],sh^.y+EscY[i])) then Continue;
            if Into(Diff_(xyplan[p,1],sh^.x+fx),Diff_(xyplan[p,2],sh^.y+fy)) then Continue;
            if k<EscMax then
            begin
              Inc(k);
              with Pt[k] do begin ex:=EscX[i]; ey:=EscY[i]; wx:=EscWX[i]; wy:=EscWY[i]; pl:=p end;
            end;
          end;
      end;
    Dispose(R);
    EscN:=k;
    for i:=1 to k do
      with Pt[i] do
      begin EscX[i]:=ex; EscY[i]:=ey; EscWX[i]:=wx; EscWY[i]:=wy; EscPl[i]:=pl end;
  end;

{ 4.1.29: a foreign ship on the same place (it could intercept or tow) }
function EnemyHere""", s)
save(f, s)

f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "  ship+10000 = turn,old waypoint. }\nprocedure EscapeShip;\n",
"""  ship+10000 = turn,old waypoint. }
var   EscWas : array [1..NUM_SHIPS] of byte;             {4.1.84: warp before Alt-Shift-E, plus 1}

procedure EscapeShip (special:boolean);                  {4.1.84: special = Alt-Shift-E, see EscSpecial}
""", s)
s = lit(f, "      hs^.wx:=ox; hs^.wy:=oy;\n      IonFixSet(n+10000,0,0,No);\n      ChangeData(Sh,n);\n      if showT then DrawMap(Yes);\n      Say('Escape: old",
"""      hs^.wx:=ox; hs^.wy:=oy;
      if EscWas[n]>0 then begin hs^.warp:=EscWas[n]-1; EscWas[n]:=0 end;      {4.1.84}
      IonFixSet(n+10000,0,0,No);
      ChangeData(Sh,n);
      if showT then DrawMap(Yes);
      Say('Escape: old""", s)
s = lit(f, "    EscCompute(n,w);\n    if EscN=0 then begin Say(",
"""    if special then w:=9;                                {4.1.84}
    if special and not Gravity then begin Say('Escape: no warp wells in this game',''); Exit end;
    if special then EscSpecial(n) else EscCompute(n,w);
    if special and (EscN=0) then
    begin Say('Escape: from here no point with a planet that only you reach','Warp 9 now and in the next turn; Alt-E shows all points'); Exit end;
    if EscN=0 then begin Say(""", s)
s = lit(f, "      Line(sx,sy,x2,y2);\n      SetLineStyle(SolidLn,0,NormWidth);\n      Circle(x2,y2,4);\n      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);\n",
"""      Line(sx,sy,x2,y2);
      if special then                                    {4.1.84: the way of the next turn}
      begin
        with TTurn^.data^ do
        begin
          if planet[EscPl[k]]=nil then SetColor(White)
          else if planet[EscPl[k]]^.owner=player then SetColor(LightGreen)
          else if planet[EscPl[k]]^.owner>0 then SetColor(LightRed) else SetColor(White);
          Abs2Scr(xyplan[EscPl[k],1],xyplan[EscPl[k],2],ax,ay);
        end;
        Line(x2,y2,ax,ay);
        SetLineStyle(SolidLn,0,NormWidth);
        Circle(ax,ay,6);
        SetColor(White);
      end;
      SetLineStyle(SolidLn,0,NormWidth);
      Circle(x2,y2,4);
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
""", s)
s = lit(f, "      if (hs^.fuel<25) or (Hulls[hs^.hull].engines<2) then m:=m+' no tow break';\n",
"""      if special then
        m:='Escape '+NStr0(k)+'/'+NStr0(EscN)+' warp 9: '+NStr0(hs^.x+EscX[k])+','+NStr0(hs^.y+EscY[k])+
           ', next turn '+Copy(PlName(EscPl[k],Yes),1,24);
      if not special and ((hs^.fuel<25) or (Hulls[hs^.hull].engines<2)) then m:=m+' no tow break';
""", s)
s = lit(f, "      if hs^.warp=0 then hs^.warp:=w;\n", "      if special then begin EscWas[n]:=hs^.warp+1; hs^.warp:=9 end;      {4.1.84}\n      if hs^.warp=0 then hs^.warp:=w;\n", s)
s = lit(f, "{~e}    $1200   : if not WebAltE then EscapeShip;", "{~_e}   $F000   : EscapeShip(Yes);                       {4.1.84: Alt-Shift-E}\n{~e}    $1200   : if not WebAltE then EscapeShip(No);", s)
save(f, s)

# ---- 79 (G19): transfer to a ship without data
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "          else if ShipIsCloaking(TTurn^.data^.ship[TSh]^.owner,TTurn^.data^.ship[TSh]^.mission) then {Destination Cloaked} \n            if VPAExtra then OuttextXY(MX0,CY0+72,'Transfer to cloaked')\n            else OuttextXY(MX0,CY0+72,'No Transfer to cloaked') ; \n",
"""          else if (TSh>=1) and (TSh<=NUM_SHIPS) then             {4.1.84: a ship without data - was an access to nil}
            if TTurn^.data^.ship[TSh]<>nil then
              if ShipIsCloaking(TTurn^.data^.ship[TSh]^.owner,TTurn^.data^.ship[TSh]^.mission) then {Destination Cloaked}
                if VPAExtra then OuttextXY(MX0,CY0+72,'Transfer to cloaked')
                else OuttextXY(MX0,CY0+72,'No Transfer to cloaked') ;
""", s)
save(f, s)

# ---- 75: costs of a starbase only where they are not the usual ones
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "  var c    : TFullPrice;\n      j,id : int;\n      sT,sD,sM,sF : longint;\n", "  var c,c0 : TFullPrice;\n      j,id : int;\n      sT,sD,sM,sF : longint;\n", s)
s = lit(f, "    GetBaseCost(player,c);\n    PlanetoidBaseCost(lplan,c);\n    sT:=0; sD:=0;",
"""    GetBaseCost(player,c);
    c0:=c;
    PlanetoidBaseCost(lplan,c);
    if (c.Tri=c0.Tri) and (c.Dur=c0.Dur) and (c.Mol=c0.Mol) and (c.MC=c0.MC) and (c.Supplies=c0.Supplies) then Exit;   {4.1.84: only special costs}
    sT:=0; sD:=0;""", s)
save(f, s)

# ---- the end of the fight in the simulator, when it is the result of more than 74.9 % of the fights
f = 'vpa/tcombat.pas'; s = load(f)
s = lit(f, "procedure SetPal;\n\nImplementation\n", """procedure SetPal;
procedure EndShow (lr:LRtype; destroyed,snd:boolean; xl,yl,xr,yr:int);   {4.1.84: how a fight ends, outside of the fight}

Implementation
""", s)
s = lit(f, "    SetFillStyle(1,White);\n    Bar(xs[lr],ys[lr]-25,xs[lr]+15,ys[lr]-16);\n  end;\n",
"""    SetFillStyle(1,White);
    Bar(xs[lr],ys[lr]-25,xs[lr]+15,ys[lr]-16);
  end;

{ 4.1.84: the explosion of ship lr or the boarding party on ship lr, with the pictures as they
  stand on the screen (xl,yl and xr,yr = boxes of 104 x 104); the screen is as before afterwards
  - the caller loads the picture of a destroyed ship again.  A key ends it. }
procedure Blast (x,y:int); forward;

procedure EndShow (lr:LRtype; destroyed,snd:boolean; xl,yl,xr,yr:int);
  var bg   : pointer;
      size : longint;
      i,xx,yy : int;
      sb   : boolean;
  procedure Rest (ms:int);
    var n : int;
    begin
      for n:=1 to ms div 20 do if not KeyPressed then PreciseDelay(20);
    end;
  begin
    while KeyPressed do if ReadKey=0 then ;
    sb:=Beep; Beep:=snd;
    size:=ImageSize(0,0,479,479);
    GetMem(bg,size);
    GetImage(0,0,479,479,bg^);
    x[Left]:=xl+(104-img[Left]^[1]) div 2;    y[Left]:=yl+(104-img[Left]^[2]) div 2;
    x[Right]:=xr+(104-img[Right]^[1]) div 2;  y[Right]:=yr+(104-img[Right]^[2]) div 2;
    if destroyed then
    begin
      if lr=Left then begin xx:=xl; yy:=yl end else begin xx:=xr; yy:=yr end;
      for i:=1 to 14 do                                  { hits all over the ship }
      begin
        if KeyPressed then Break;
        if Beep then Sound(100+Random(500));
        Blast(xx+20+Random(64),yy+25+Random(54));
        PreciseDelay(25);
      end;
      SetFillStyle(SolidFill,Black);
      Bar(xx,yy,xx+103,yy+103);
      LoadPic(lr,ExplPic,No,No,Yes,Yes);
      SetPal;
      if useSVGA then
      begin
        convertImage(img[lr]^,img256);
        PortPutPic(xx+(104-img[lr]^[1]) div 2,yy+(104-img[lr]^[2]) div 2,img256,NormalPut);
      end
      else PortPutPic(xx+(104-img[lr]^[1]) div 2,yy+(104-img[lr]^[2]) div 2,img[lr]^,NormalPut);
      if Beep then
        for i:=1 to 60 do begin if KeyPressed then Break; Sound(100+Random(500)); PreciseDelay(5) end;
      if Beep then NoSound;
      Rest(1200);
    end
    else begin
      Lemmings(lr);
      Rest(900);
    end;
    NoSound;
    SetWriteMode(NormalPut);
    PutImage(0,0,bg^,NormalPut);
    FreeMem(bg,size);
    Beep:=sb;
  end;
""", s)
save(f, s)

f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "procedure FindWorstCase(lr:LRType);\n", """{ 4.1.84: after many fights: what happens to a ship in more than 74.9 % of them is shown }
procedure ShowEnd (des1,cap1,des2,cap2,n:longint);
  var redraw : boolean;
  procedure One (lr:LRType; des,cap:longint);
    begin
      if (n<=0) or KeyPressed then Exit;
      if 1000.0*des>749.0*n then
      begin
        EndShow(lr,Yes,VCSet and 8<>0,SX[Left]+RX,RY,SX[Right]+RX,RY);
        LoadPicture(lr); DrawPicture(lr);                 { its own picture again }
      end
      else if 1000.0*cap>749.0*n then
        EndShow(lr,No,VCSet and 8<>0,SX[Left]+RX,RY,SX[Right]+RX,RY);
    end;
  begin
    One(Left,des1,cap1);
    if d.planet=0 then One(Right,des2,cap2) else One(Right,0,des2+cap2);
  end;

procedure FindWorstCase(lr:LRType);
""", s)
s = s.replace("  var redraw : boolean;\n  procedure One (lr:LRType; des,cap:longint);", "  procedure One (lr:LRType; des,cap:longint);")
s = lit(f, "  maxDam := 0;\n  minDam := 9999;\n", "  if (v[Left].name[1]=#0) or (v[Right].name[1]=#0) then Exit;      {4.1.84: without both there is no fight}\n  maxDam := 0;\n  minDam := 9999;\n", s)
s = lit(f, "  StartCombat(idx,false);\n  WriteStats;\n", "  StartCombat(idx,false);\n  WriteStats;\n  ShowEnd(destr[Left],captu[Left],destr[Right],captu[Right],119);      {4.1.84}\n", s)
s = lit(f, "'Captured    : '+NStr0(des[lr]+cap[lr])+' ('+s+'%)')\n      else begin", "'Captured    : '+NStr0(des[lr]+cap[lr])+' ('+F1(100.0*(des[lr]+cap[lr])/n)+'%)')      {4.1.84: was the percentage of the destroyed}\n      else begin", s)
s = lit(f, "        OutTextXY(SX[lr],ResY+6*12,'Captured    : '+NStr0(cap[lr])+' ('+t+'%)');\n      end;\n    end;\n    result:=On;\n",
           "        OutTextXY(SX[lr],ResY+6*12,'Captured    : '+NStr0(cap[lr])+' ('+t+'%)');\n      end;\n    end;\n    result:=On;\n    ShowEnd(des[Left],cap[Left],des[Right],cap[Right],n);      {4.1.84}\n", s)
save(f, s)

# ---- 81: fuel and cargo of a foreign ship can be set (for towing and planning)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "procedure EscSpecial (n:int);                                    {4.1.84}\n",
"""procedure EscSpecial (n:int);                                    {4.1.84}
var       MassWas : array [1..NUM_SHIPS] of int;                 {4.1.84: seen mass + 2 of a foreign ship with a load set by the player, 0 = as seen}
procedure MassSwap;                                              {4.1.84: seen <-> set, twice = as before}
""", s)
s = lit(f, "{ 4.1.29: a foreign ship on the same place (it could intercept or tow) }\nfunction EnemyHere",
"""{ 4.1.84: the database keeps the mass that was seen, not the one the player has set for planning }
procedure MassSwap;
  var i,m : int;
  begin
    if (TEnd=nil) or (TEnd^.data=nil) then Exit;
    for i:=1 to NUM_SHIPS do
      if (MassWas[i]<>0) and (TEnd^.data^.ship[i]<>nil) then
      begin
        m:=TEnd^.data^.ship[i]^.mass;
        TEnd^.data^.ship[i]^.mass:=MassWas[i]-2;
        MassWas[i]:=m+2;
      end;
  end;

{ 4.1.29: a foreign ship on the same place (it could intercept or tow) }
function EnemyHere""", s)
save(f, s)

f = 'vpa/vpaexit.pas'; s = load(f)
s = lit(f, "        if DataChg then SaveGameData;\n        SaveData;\n", "        MassSwap;                 {4.1.84}\n        if DataChg then SaveGameData;\n        SaveData;\n        MassSwap;\n", s)
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "      if ((M=-1) and (mass<>-1)) then OutTextXY(MX0,152,'Ne+Crgo:'+FuelCargoMass(lship)+' kt');\n",
"""      if (M=-1) and (mass<>-1) then
      begin
        if (MassWas[lock and LockLo]<>0) and not SimActive then      {4.1.84: set by the player}
        begin
          SetColor(Yellow);
          OutTextXY(MX0,152,'Ne+Crgo:'+NStr0(mass-Hulls[hull].mass)+' kt');
        end
        else OutTextXY(MX0,152,'Ne+Crgo:'+FuelCargoMass(lship)+' kt');
        if RWMode and (turn=today) and (owner<>player) then
        begin SetColor(White); OutTextXY(MX0+3*8,152,'C') end;
      end;
""", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "{c}     ord('c'): begin\n                    if RWMode and (turn=today) then begin\n",
"""{c}     ord('c'): if ForeignLoad then else begin             {4.1.84}
                    if RWMode and (turn=today) then begin
""", s)
s = lit(f, "{n}     ord('n'): if Abs(distlock) and LockHi=LockS then NextPoint\n", "{n}     ord('n'): if ForeignLoad then else                    {4.1.84}\n                  if Abs(distlock) and LockHi=LockS then NextPoint\n", s)
import re as _re84
_m = _re84.search(r"\nprocedure ShipInfo;\n(?=  var|var|  const)", s[s.index('mplementation'):] if 'mplementation' in s else s)
_i = (s.index('mplementation') if 'mplementation' in s else 0) + _m.start()
s = s[:_i] + """
{ 4.1.84: c or n on a foreign ship with unknown cargo: fuel and cargo in kt, for the mass in a tow and in
  the simulation.  Empty = as seen.  In the real turn the seen mass stays in the database. }
function ForeignLoad : boolean;
  var s   : string[6];
      v,c,n : int;
  begin
    ForeignLoad:=No;
    if not RWMode or (turn<>today) or (ltype<>LockS) or (distlock<>0) or (lship=nil) then Exit;
    if (lship^.owner=player) or (lship^.fuel<>-1) or (lship^.M<>-1) or (lship^.hull<1) then Exit;
    ForeignLoad:=Yes;
    n:=lock and LockLo;
    MouseDisabled:=True;
    Clear(MX0,152,639,159);
    SetColor(Yellow);
    OutTextXY(MX0,152,'Ne+Crgo:');
    s:=GetStr(MX0+8*8,152,5);
    if GetStrKey=13 then
    begin
      Val(s,v,c);
      if s='' then
      begin
        if (MassWas[n]<>0) and not SimActive then begin lship^.mass:=MassWas[n]-2; MassWas[n]:=0 end;
      end
      else if (c=0) and (v>=0) and (v<=20000) then
      begin
        if (MassWas[n]=0) and not SimActive then MassWas[n]:=lship^.mass+2;
        lship^.mass:=Hulls[lship^.hull].mass+v;
      end;
    end;
    ShipInfo;
  end;
""" + s[_i:]
s = lit(f, "procedure ShipInfo;\n", "procedure ShipInfo;\nfunction  ForeignLoad : boolean;      {4.1.84}\n", s, 1) if s.count("procedure ShipInfo;\n") == 1 else s.replace("procedure ShipInfo;\n", "procedure ShipInfo;\nfunction  ForeignLoad : boolean;      {4.1.84}\n", 1)
save(f, s)
