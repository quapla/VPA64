# ==== 4.1.81 (h1): towing in the future simulation and in RunHost, Cloak+Intercept (backlog 59, 52b) ====
# (C) 2026 by Steffen Frey, MPL 2.0.  Rules: planets.nu client nu-2026-12-14.js (MoveTowing, MoveShip);
# PHost: documentation phost.de/phost4doc (advanced, formulas, config, missions), facts only;
# THost: donovansvgap.com (movement, undocumented), facts only.  No foreign code taken.

# ---------------------------------------------------------------- PHost options
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "        EModPlanetaryTorpsPerTube : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);\n",
"""        EModPlanetaryTorpsPerTube : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
{ 4.1.81: PHost towing }
        AllowAlternativeTowing    : boolean = No;
        TowedShipsBreakFree       : boolean = No;
        AllowTowCloakedShips      : boolean = No;
        TowedShipsCooperate       : byte = 255;    { 0 No, 1 Yes, 2 Allies, 255 not given: No before 4.0e, else Yes }
        TowStrengthEngineScale    : IArr11 = (1,1,1,1,1,1,1,1,1,1,1);
        TowStrengthDistanceScale  : IArr11 = (19,19,19,19,19,19,19,19,19,19,19);
""", s)
save(f, s)

f = 'vpa/config.pas'; s = load(f)
s = lit(f, "    DamageLevelForChunnelFail:=100; MinimumChunnelDistance:=100; AllowAlliedChunneling:=Yes;\n",
"""    DamageLevelForChunnelFail:=100; MinimumChunnelDistance:=100; AllowAlliedChunneling:=Yes;
    AllowAlternativeTowing:=No; TowedShipsBreakFree:=No; AllowTowCloakedShips:=No;    {4.1.81}
    TowedShipsCooperate:=255; F(TowStrengthEngineScale,1); F(TowStrengthDistanceScale,19);
""", s)
s = lit(f, "    else if key='EMODPLANETARYTORPSPERTUBE' then GA(EModPlanetaryTorpsPerTube)\n",
"""    else if key='EMODPLANETARYTORPSPERTUBE' then GA(EModPlanetaryTorpsPerTube)
    else if key='ALLOWALTERNATIVETOWING'   then AllowAlternativeTowing:=YN(s)        {4.1.81: towing}
    else if key='TOWEDSHIPSBREAKFREE'      then TowedShipsBreakFree:=YN(s)
    else if key='ALLOWTOWCLOAKEDSHIPS'     then AllowTowCloakedShips:=YN(s)
    else if key='TOWSTRENGTHENGINESCALE'   then GA(TowStrengthEngineScale)
    else if key='TOWSTRENGTHDISTANCESCALE' then GA(TowStrengthDistanceScale)
    else if key='TOWEDSHIPSCOOPERATE' then
    begin
      Upper(s);
      if (s='ALLIES') or (s='2') then TowedShipsCooperate:=2
      else TowedShipsCooperate:=IIF(YN(s),1,0);
    end
""", s)
save(f, s)

# ---------------------------------------------------------------- RunHost
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "      SimRun : boolean;          {4.1.50: RunHost works for the simulation (Simul.HostStep)}\n",
"""      SimRun : boolean;          {4.1.50: RunHost works for the simulation (Simul.HostStep)}
{ 4.1.81: how the tow orders went in the last RunHost }
const trNone=0; trHold=1; trAssume=2; trFree=3;       { holds; holds, data unknown; held until the tower had no fuel }
      trWarp=4; trStrong=5; trEngine=6; trFuel=7; trLost=8; trSelf=9; trHere=10; trHull=11; trHyp=12;
      trCloak=13; trLoop=14;
var   TowRes  : array [1..NUM_SHIPS] of byte;         { of the tower: tr... }
      TowTgt  : array [1..NUM_SHIPS] of int;          { of the tower: the ship it was to tow }
      TowStop : array [1..NUM_SHIPS] of byte;         { of the tower: 1 stopped by a debris disk, 2 by a star cluster }
      SimWx,SimWy : array [1..NUM_SHIPS] of int;      { simulation: the waypoint ordered for an interceptor (SimInt>0) }
""", s)
# the mass of a towed ship comes from TowThem now
a = s.index("{taken from vpadata.pas}\nfunction _StdTowPtr(h: SRec): sptr;")
b = s.index("    _StdTowPtr := h1;\nend;\n", a) + len("    _StdTowPtr := h1;\nend;\n")
assert b - a < 500
s = s[:a] + s[b:]

s = lit(f, "          if SimAim[i] then\n          begin\n",
           "          if SimAim[i] or (TowedBy^[j]<>0) then           {4.1.81: a towed target, foreign too, is at the tower's place}\n          begin\n", s)
s = lit(f, """    for i:=1 to NUM_SHIPS do
      if wait[i] then CalcMove(TempShips[i]^,nil,Yes);
end;
""", """    for i:=1 to NUM_SHIPS do
      if wait[i] then CalcMove(TempShips[i]^,nil,Yes);
end;

{4.1.81: the tow phase.  Before: every tow of a ship with all data known held, the foreign ones never.
  planets.nu and THost: the towers one after the other by ship number.  PHost: conflicts first (broken
  tows, several towers, chains and rings), then the moves.  A tower that fails moves on alone, without
  the foreign mass.  The place of the ship to tow is enough; what is not known of it: the tow holds.}
procedure TowPhase;
var
        i,j,k,c   : int;
        nufree    : boolean;                              { planets.nu game without fuel }
        act,done  : array [1..NUM_SHIPS] of boolean;
        str_      : array [1..NUM_SHIPS] of double;       { PHost: strength of the tower }
        found     : boolean;
        fm        : SRec;

  function Grav (h:sptr) : int;
    begin
      if IsShipFunc(h^,hfGravitonic) then Grav:=2 else Grav:=1;
    end;

  function CanTow (h:sptr) : boolean;                     { also: can resist }
    begin
      CanTow:=No;
      if (h^.hull<1) or (h^.hull>NUM_HULLS) then Exit;
      if Hulls[h^.hull].engines>1 then CanTow:=Yes
      else if not Addon.NU then
        CanTow:=OneEngineTow or (PHOST and IsShipFunc3(h^,SPC_Tow,-1,-1));
    end;

  function Way (dx,dy:int) : double;
    begin
      Way:=Sqrt(Sqr(1.0*dx)+Sqr(1.0*dy));
    end;

  function AllyShips (o,t:int) : boolean;                 { PHost: o offers t the ship level }
    begin
      AllyShips:=No;
      if (o<1) or (o>NUM_RACES) or (t<1) or (t>NUM_RACES) then Exit;
      AllyShips:=(o=t) or (alliance[0,o,t]>=2) or ((alliance[0,o,t]=1) and (alliance[0,t,o]>0));
    end;

  { the ship to tow for the mass: of a partly known one only what is seen, no alchemy and the like }
  function Load (j:int) : sptr;
    begin
      Load:=TempShips[j];
      if GoodShips^[j] then Exit;
      fm:=TempShips[j]^;
      fm.fcode:='NAL'; fm.mission:=0; fm.T:=0; fm.D:=0; fm.M:=0; fm.Sup:=0; fm.damage:=0; fm.launchers:=0; fm.bays:=0;
      Load:=@fm;
    end;

  { PHost: strength of tower h with the mass of the towed ship e, or (e=nil) resistance of h }
  function Strength (h,e:sptr) : double;
    var c : SRec;
        d : double;
        n,o : int;
    begin
      Strength:=0;
      if (h^.fuel<=0) or (h^.El<1) or (h^.El>9) or (h^.hull<1) or (h^.hull>NUM_HULLS) then Exit;
      c:=h^;
      if e=nil then begin if c.mission=7 then c.tow_ship:=0 end;
      CalcMove(c,e,Yes);                                  { waypoint, warp and fuel limit the way }
      if (h^.fcode='HYP') and (c.fcode='hyp') then d:=350
      else d:=Way(h^.wx-c.wx,h^.wy-c.wy);
      n:=Hulls[h^.hull].engines*Grav(h);
      if IsShipFunc3(h^,SPC_Level2Tow,-1,-1) then inc(n,2);
      o:=Min(Max(h^.owner,1),11);
      Strength:=Sqr(1.0*Engines[h^.El].tech)*n*h^.warp*TowStrengthEngineScale[o]+d*TowStrengthDistanceScale[o];
    end;

  { does the ship e resist the tower h: trHold, trAssume, trWarp, trStrong }
  function Resist (id,ie:int; both:boolean) : int;
    var h,e : sptr;
        w,n : int;
        r,d : double;
    begin
      Resist:=trHold;
      h:=TempShips[id]; e:=TempShips[ie];
      if PHOST and not Addon.NU then
      begin
        n:=TowedShipsCooperate;
        if n=255 then if (PHOSTver='') or (PHOSTver>='4.0e') then n:=1 else n:=0;
        if (n>=1) and (h^.owner=e^.owner) then Exit;
        if (n=2) and AllyShips(e^.owner,h^.owner) then Exit;
        if AllowAlternativeTowing then
        begin
          if not GoodShips^[ie] then begin Resist:=trAssume; Exit end;
          r:=Strength(e,nil);
          if r<str_[id]-0.001 then Exit;
          if r<=str_[id]+0.001 then                       { equal: experience, since 4.0j }
            if ((PHOSTver<>'') and (PHOSTver<'4.0j')) or (ShipExperience(id)>ShipExperience(ie)) then Exit;
          Resist:=trStrong;
          Exit;
        end;
      end;
      if (e^.hull>=1) and (e^.hull<=NUM_HULLS) then if not CanTow(e) then Exit;
      if not GoodShips^[ie] then begin Resist:=trAssume; Exit end;
      w:=h^.warp;
      if not (both and (id>ie)) then w:=w*Grav(h);        { PHost: both tow each other: only the lower number }
      d:=Way(e^.wx,e^.wy);
      if SimRun and (SimInt[ie]>0) then d:=Way(SimWx[ie],SimWy[ie]);
      if (e^.warp>=w) and (d>long(e^.warp)*e^.warp) and ((e^.fuel>=25) or nufree) then Resist:=trWarp;
    end;

  { can the tower i try at all: trHold or why not }
  function Try_ (i,j:int) : int;
    var h,e : sptr;
        n   : int;
    begin
      h:=TempShips[i]; e:=TempShips[j];
      Try_:=trHold;
      if (h^.fuel<=0) and not nufree then Try_:=trFuel
      else if not CanTow(h) then Try_:=trEngine
      else if TowedBy^[i]<>0 then Try_:=trSelf
      else if (e^.when<>turn) or (e^.x<>h^.x) or (e^.y<>h^.y) then Try_:=IIF(TowedBy^[j]<>0,trLost,trHere)
      else if Addon.NU then
      begin
        n:=NuHullOf(Max(e^.hull,0));
        if (n=108) or (n=205) or ((n=115) and (e^.mass>=5000)) then Try_:=trHull;
      end
      else begin
        if HyperDrive and (h^.fcode='HYP') and (h^.fuel>=50) and (h^.warp>0) and (Way(h^.wx,h^.wy)>0) and
           IsShipFunc(h^,hfHyperDrive) then Try_:=trHyp;
        if PHOST and not AllowTowCloakedShips and GoodShips^[j] and not AllyShips(e^.owner,h^.owner) then
          if ShipIsCloaking(e^.owner,e^.mission) and IsShipFunc3(e^,SPC_Cloak,SPC_HardenedCloak,-1) then Try_:=trCloak;
      end;
    end;

  { planets.nu: a tow stops one step before a debris disk or a star cluster (client MoveShip) }
  procedure NuStop (id,x0,y0,wx0,wy0:int);
    var h : sptr;
        dx,dy,ma,mi,n,m,k,p,q,px,py,lx,ly,wh : int;
        xmaj : boolean;
    begin
      h:=TempShips[id];
      dx:=wx0-h^.wx; dy:=wy0-h^.wy;                       { the move without the gravity well }
      if (dx=0) and (dy=0) then Exit;
      xmaj:=Abs(dx)>Abs(dy);
      ma:=Max(Abs(dx),Abs(dy)); mi:=Min(Abs(dx),Abs(dy));
      lx:=0; ly:=0;
      for n:=1 to ma do
      begin
        m:=Trunc(n*(mi/ma)+0.5);
        if xmaj then begin p:=n; q:=m end else begin p:=m; q:=n end;
        if dx<0 then p:=-p;
        if dy<0 then q:=-q;
        px:=x0+p; py:=y0+q;
        wh:=0;
        for k:=1 to Min(NUM_PLANETS,NuMaxPlan) do
          if NuDebris[k]>1 then
            if (TTurn^.data^.xyplan[k,1]>0) and
               (Way(px-TTurn^.data^.xyplan[k,1],py-TTurn^.data^.xyplan[k,2])<=NuDebris[k]) then begin wh:=1; Break end;
        if wh=0 then
          for k:=1 to NuStN do
            if NuSt[k].kind=stStar then
              if Way(px-NuSt[k].x,py-NuSt[k].y)<=NuSt[k].r1 then begin wh:=2; Break end;
        if wh<>0 then
        begin
          TowStop[id]:=wh;
          h^.x:=x0+lx; h^.y:=y0+ly;
          h^.wx:=wx0-lx; h^.wy:=wy0-ly;
          if (h^.warp>1) and ((lx<>0) or (ly<>0)) then
          begin
            Location(h^.x,h^.y);
            h^.x:=LocationX; h^.y:=LocationY;
          end;
          Exit;
        end;
        lx:=p; ly:=q;
      end;
    end;

  { the tower i moves with j }
  procedure TowThem (i,j:int; c:int);
    var h,e : sptr;
        x0,y0,wx0,wy0,ex,ey,n : int;
        fc  : fcstr;
        d,m : double;
    begin
      h:=TempShips[i]; e:=TempShips[j];
      x0:=h^.x; y0:=h^.y; wx0:=h^.wx; wy0:=h^.wy;
      fc:=h^.fcode;
      if Addon.NU then
      begin
        if h^.fcode='HYP' then h^.fcode:='hyp';           { the client tows, it does not jump }
        n:=NuHullOf(Max(e^.hull,0));
        if (n>=171) and (n<=173) and (h^.warp>3) then h^.warp:=3;      { trade station }
      end;
      CalcMove(h^,Load(j),Yes);
      h^.fcode:=fc;
      if Addon.NU then NuStop(i,x0,y0,wx0,wy0);
      TowedBy^[j]:=i;
      TowRes[i]:=c;
      ex:=e^.x+e^.wx; ey:=e^.y+e^.wy;
      e^.x:=h^.x; e^.y:=h^.y;
      if e^.mission=7 then e^.tow_ship:=0;
      if PHOST and not Addon.NU and TowedShipsBreakFree and GoodShips^[j] and (h^.fuel<=0) and
         ((h^.wx<>0) or (h^.wy<>0)) and (e^.warp>0) and ((e^.wx<>0) or (e^.wy<>0)) then
      begin       { PHost: the tower has no fuel left: the other one flies the rest of the turn }
        m:=Min(long(h^.warp)*h^.warp*Grav(h),Trunc(Way(wx0,wy0)));
        d:=Way(wx0-h^.wx,wy0-h^.wy);
        if m>=1 then d:=1.0-d/m else d:=0;                { the part left }
        e^.wx:=ex-e^.x; e^.wy:=ey-e^.y;
        m:=Way(e^.wx,e^.wy);
        d:=d*Min(long(e^.warp)*e^.warp*Grav(e),Trunc(m));
        if d>=1 then
        begin
          TowRes[i]:=trFree;
          e^.wx:=Round(e^.wx*d/m); e^.wy:=Round(e^.wy*d/m);
          CalcMove(e^,nil,Yes);
          e^.wx:=ex-e^.x; e^.wy:=ey-e^.y;
          Exit;
        end;
      end;
      e^.warp:=0;                                         { all hosts: speed 0, waypoint = place }
      if (e^.mission<>-1) or GoodShips^[j] then begin e^.wx:=0; e^.wy:=0 end;
      if Addon.NU and GoodShips^[j] and ((e^.mission=8) or (e^.mission=21)) then e^.intr_ship:=0;
    end;

  function Better (a,b:int) : boolean;                    { PHost: tower a before tower b }
    var la,lb : boolean;
    begin
      if AllowAlternativeTowing then
      begin
        if Abs(str_[a]-str_[b])>0.001 then begin Better:=str_[a]>str_[b]; Exit end;
      end
      else begin
        la:=IsShipFunc3(TempShips[a]^,SPC_Level2Tow,-1,-1);
        lb:=IsShipFunc3(TempShips[b]^,SPC_Level2Tow,-1,-1);
        if la<>lb then begin Better:=la; Exit end;
      end;
      Better:=a<b;
    end;

begin
    nufree:=Addon.NU and NuSetOn('unlimitedfuel');
    for i:=1 to NUM_SHIPS do
    begin
      TowedBy^[i]:=0; TowRes[i]:=trNone; TowTgt[i]:=0; TowStop[i]:=0; act[i]:=No; done[i]:=No; str_[i]:=0;
      if GoodShips^[i] then
        with TempShips[i]^ do
          if mission=7 then
          begin
            if (tow_ship<1) or (tow_ship>NUM_SHIPS) or (tow_ship=i) then tow_ship:=0
            else if TempShips[tow_ship]=nil then begin TowTgt[i]:=tow_ship; TowRes[i]:=trHere; tow_ship:=0 end
            else TowTgt[i]:=tow_ship;
          end;
    end;
    if not PHOST or Addon.NU then
    begin
      for i:=1 to NUM_SHIPS do
        if (TowTgt[i]<>0) and (TowRes[i]=trNone) then
        begin
          j:=TowTgt[i];
          c:=Try_(i,j);
          if c=trHold then c:=Resist(i,j,No);
          if c<=trAssume then TowThem(i,j,c)
          else begin TowRes[i]:=c; TempShips[i]^.tow_ship:=0 end;
        end;
      Exit;
    end;
    { PHost }
    for i:=1 to NUM_SHIPS do
      if (TowTgt[i]<>0) and (TowRes[i]=trNone) then
      begin
        j:=TowTgt[i];
        TowRes[i]:=Try_(i,j);
        act[i]:=TowRes[i]=trHold;
        if act[i] and AllowAlternativeTowing then str_[i]:=Strength(TempShips[i],Load(j));
      end;
    for i:=1 to NUM_SHIPS do                              { broken tows }
      if act[i] then done[i]:=(TowTgt[TowTgt[i]]=i) and act[TowTgt[i]];
    for i:=1 to NUM_SHIPS do
      if act[i] then
      begin
        TowRes[i]:=Resist(i,TowTgt[i],done[i]);
        act[i]:=TowRes[i]<=trAssume;
        done[i]:=No;
      end;
    for i:=1 to NUM_SHIPS do                              { several towers; TowedBy = the best one }
      if act[i] then
      begin
        j:=TowTgt[i]; k:=TowedBy^[j];
        if k=0 then TowedBy^[j]:=i
        else if Better(i,k) then begin act[k]:=No; TowRes[k]:=trLost; TowedBy^[j]:=i end
        else begin act[i]:=No; TowRes[i]:=trLost end;
      end;
    repeat                                                { chains from their first ship on, then rings }
      found:=No; k:=0;
      for i:=1 to NUM_SHIPS do
        if act[i] and not done[i] then
          if TowedBy^[i]=0 then
          begin
            done[i]:=Yes; found:=Yes;
            j:=TowTgt[i];
            if act[j] then begin act[j]:=No; TowRes[j]:=trSelf; TowedBy^[TowTgt[j]]:=0 end;
          end
          else if k=0 then k:=i
          else if Better(i,k) then k:=i;
      if not found and (k<>0) then
      begin
        found:=Yes;
        j:=TowedBy^[k];                                   { its own tower fails }
        act[j]:=No; TowRes[j]:=trLoop; TowedBy^[k]:=0;
      end;
    until not found;
    for i:=1 to NUM_SHIPS do TowedBy^[i]:=0;
    for i:=1 to NUM_SHIPS do
      if (TowTgt[i]<>0) and not act[i] then TempShips[i]^.tow_ship:=0;
    for i:=1 to NUM_SHIPS do
      if act[i] then TowThem(i,TowTgt[i],TowRes[i]);
end;
""", s)
a = s.index("   for i:=1 to NUM_SHIPS do TowedBy^[i]:=0;\n   \n   for i:=1 to NUM_SHIPS do\n     if (TempShips[i]<>nil) then")
b = s.index("   {7a. normal, HYP}\n", a)
assert b - a < 1300 and "{no tow resolution}" in s[a:b]
s = s[:a] + "   TowPhase;                                         {4.1.81: was: every known tow holds, lowest Id}\n\n" + s[b:]
s = lit(f, """            if GoodShips^[i] and not (SimRun and (SimInt[i]>0) and (TowedBy^[i]=0)) then   {4.1.79}
              CalcMove(TempShips[i]^,_StdTowPtr(TempShips[i]^),Yes);       {Quapla BUG}
""", """            if GoodShips^[i] and not (SimRun and (SimInt[i]>0) and (TowedBy^[i]=0)) then   {4.1.79}
              if not (TowRes[i] in [trHold..trFree]) and       {4.1.81: moved in the tow phase}
                 ((TowedBy^[i]=0) or (warp=0)) then
                if Addon.NU and (TowRes[i]=trFuel) then
                begin                                       { client: the mass of the other ship still counts }
                  tow_ship:=TowTgt[i];
                  CalcMove(TempShips[i]^,TempShips[TowTgt[i]],Yes);
                  tow_ship:=0;
                end
                else CalcMove(TempShips[i]^,nil,Yes);
""", s)
a = s.index("   {7a. TOW using TowedBy}\n")
b = s.index("   if SimRun then SimIntercept;", a)
assert b - a < 330
s = s[:a] + s[b:]
save(f, s)

# ---------------------------------------------------------------- the simulation
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, "function HostStep (src:tdptr; tno:int; risk:PRisk) : tdptr;\n  var g     : TGlob;\n",
"""{ 4.1.81: what was assumed or failed with the tows of a simulated turn; shown on its map }
const MaxNote = 60;
var   TowNote  : array [1..MaxNote] of record t:int; s:string[56] end;
      TowNoteN : int;

procedure NoteTow (tno:int; const s:string);
  begin
    Log(s);
    if TowNoteN>=MaxNote then Exit;
    inc(TowNoteN);
    TowNote[TowNoteN].t:=tno; TowNote[TowNoteN].s:=Copy(s,1,56);
  end;

procedure ClearNotes (tno:int);
  var i,n : int;
  begin
    n:=0;
    for i:=1 to TowNoteN do
      if TowNote[i].t<>tno then begin inc(n); TowNote[n]:=TowNote[i] end;
    TowNoteN:=n;
  end;

{ 4.1.81: missions that follow a ship: Intercept, planets.nu Cloak and Intercept of the Bird Men }
function IntMission (m:int) : boolean;
  begin
    IntMission:=(m=8) or (ADDON.NU and (m=21) and ((Race[player]=3) or NuAdvOn(63)));
  end;

function HostStep (src:tdptr; tno:int; risk:PRisk) : tdptr;
  var g     : TGlob;
      tRes  : array [1..NUM_SHIPS] of byte;          {4.1.81: how the tows went (Building.tr...)}
      tStop : array [1..NUM_SHIPS] of byte;
      tBy   : array [1..NUM_SHIPS] of int;           {        the towed ship: its (own) tower}
      tEnd  : array [1..NUM_SHIPS] of record x,y,warp,wx,wy:int end;
""", s)
s = lit(f, "      if (pre^[n]^.owner<>player) or (pre^[n]^.mission<>8) then Exit;\n",
           "      if (pre^[n]^.owner<>player) or not IntMission(pre^[n]^.mission) then Exit;   {4.1.81}\n", s)
s = lit(f, """        if buf^[k]<>nil then buf^[k]^:=pre^[k]^;
    end;
""", """        if buf^[k]<>nil then buf^[k]^:=pre^[k]^;
    end;
  procedure TakeTows (p:int);     {4.1.81: the tows of the last RunHost: all, or of the ships that start at planet p}
    var k,t : int;
    begin
      for k:=1 to NUM_SHIPS do
        if pre^[k]<>nil then
          if (pre^[k]^.owner=player) and (TowTgt[k]<>0) and ((p=0) or (startpl[k]=p)) then
          begin
            t:=TowTgt[k];
            if tBy[t]=k then tBy[t]:=0;
          end;
      for k:=1 to NUM_SHIPS do
        if pre^[k]<>nil then
          if (pre^[k]^.owner=player) and (TowTgt[k]<>0) and ((p=0) or (startpl[k]=p)) then
          begin
            tRes[k]:=TowRes[k]; tStop[k]:=TowStop[k];
            t:=TowTgt[k];
            if (tRes[k] in [trHold..trFree]) and (buf^[t]<>nil) then
            begin
              tBy[t]:=k;
              tEnd[t].x:=buf^[t]^.x; tEnd[t].y:=buf^[t]^.y; tEnd[t].warp:=buf^[t]^.warp;
              tEnd[t].wx:=buf^[t]^.wx; tEnd[t].wy:=buf^[t]^.wy;
            end;
          end;
    end;
  procedure SayTow (i,j:int);     {4.1.81}
    var a,b,t : string[12];
    begin
      a:='Ship '+NStr0(i); b:=NStr0(j); t:=': tow of ';
      case tRes[i] of
        trAssume : NoteTow(tno+1,a+' tows '+b+' (foreign, data unknown: assumed to hold)');
        trFree   : NoteTow(tno+1,a+': no fuel left, '+b+' breaks free and flies on');
        trWarp   : NoteTow(tno+1,a+t+b+' breaks: its warp '+NStr0(pre^[j]^.warp)+', far waypoint');
        trStrong : NoteTow(tno+1,a+t+b+' breaks: it is not weaker');
        trEngine : NoteTow(tno+1,a+': one engine, cannot tow');
        trFuel   : NoteTow(tno+1,a+': no fuel, cannot tow');
        trLost   : NoteTow(tno+1,a+t+b+' lost: another ship tows it');
        trSelf   : NoteTow(tno+1,a+': is towed itself, does not tow '+b);
        trHere   : NoteTow(tno+1,a+': ship '+b+' not here, no tow');
        trHull   : NoteTow(tno+1,a+': ship '+b+' cannot be towed');
        trHyp    : NoteTow(tno+1,a+': hyperjump, does not tow '+b);
        trCloak  : NoteTow(tno+1,a+': ship '+b+' cloaks, no tow');
        trLoop   : NoteTow(tno+1,a+t+b+' fails: that ship tows in a ring');
      end;
      if tStop[i]=1 then NoteTow(tno+1,a+': tow stops before the debris disk');
      if tStop[i]=2 then NoteTow(tno+1,a+': tow stops before the star cluster');
    end;
""", s)
s = lit(f, "    FillChar(startpl,SizeOf(startpl),0);\n    SimRun:=Yes;\n",
"""    FillChar(startpl,SizeOf(startpl),0);
    FillChar(tRes,SizeOf(tRes),0); FillChar(tStop,SizeOf(tStop),0); FillChar(tBy,SizeOf(tBy),0);   {4.1.81}
    ClearNotes(tno+1);
    SimRun:=Yes;
""", s)
s = lit(f, "      if (s=nil) or (s^.owner<>player) or (s^.mission<>8) then Continue;\n",
           "      if (s=nil) or (s^.owner<>player) or not IntMission(s^.mission) then Continue;   {4.1.81: 21 too}\n", s)
s = lit(f, "        if j=i then Continue;\n        SimInt[i]:=j;\n",
           "        if j=i then Continue;\n        if HeldBy(i,p) then Continue;        {4.1.81: stays where it is, also if its target is towed}\n        SimInt[i]:=j;\n        SimWx[i]:=src^.ship[i]^.wx; SimWy[i]:=src^.ship[i]^.wy;     {4.1.81: for the tow}\n", s)
s = lit(f, """        if q>0 then inP^[q]:=Yes;
      end;
""", """        if q>0 then inP^[q]:=Yes;
      end;
    TakeTows(0);                              {4.1.81}
""", s)
s = lit(f, "        if (startpl[i]=p) and (buf^[i]<>nil) and (w^.ship[i]<>nil) then w^.ship[i]^:=buf^[i]^;\n",
           "        if (startpl[i]=p) and (buf^[i]<>nil) and (w^.ship[i]<>nil) then w^.ship[i]^:=buf^[i]^;\n      TakeTows(p);                            {4.1.81}\n", s)
a = s.index("    { towing: the tow order stays; the towed ship keeps its own waypoint and warp }\n")
b = s.index("    { the primary orders of the own starbases (after the move) }\n", a)
assert b - a < 800
s = s[:a] + """    { 4.1.81: towing: the order stays while the tow holds; the towed ship has warp 0 and its place
      as waypoint, as the hosts leave it (before: its own waypoint and warp) }
    for i:=1 to NUM_SHIPS do
    begin
      if (pre^[i]=nil) or (pre^[i]^.owner<>player) or (pre^[i]^.mission<>7) then Continue;
      j:=pre^[i]^.tow_ship;
      if (tRes[i]<>trNone) and (j>=1) and (j<=NUM_SHIPS) then SayTow(i,j);
      if w^.ship[i]=nil then Continue;
      with w^.ship[i]^ do
      begin
        mission:=7;
        if (tRes[i] in [trNone..trFree,trFuel]) and (tBy[i]=0) then tow_ship:=j else tow_ship:=0;
        if ADDON.NU and (tRes[i] in [trHold..trAssume]) and (fuel<=0) and (Race[owner]<>12) and
           not NuSetOn('unlimitedfuel') then
        begin                                 { client MoveShip }
          warp:=0; mission:=1; tow_ship:=0;
          NoteTow(tno+1,'Ship '+NStr0(i)+': no fuel left, the tow order ends');
        end;
      end;
    end;

""" + s[b:]
s = lit(f, "      if src^.ship[i]^.when<>tno then Continue;\n      with s^ do\n      begin\n",
"""      if src^.ship[i]^.when<>tno then Continue;
      if tBy[i]<>0 then                       {4.1.81: towed by an own ship: where the tower is}
        if w^.ship[tBy[i]]<>nil then
        begin
          s^.x:=tEnd[i].x; s^.y:=tEnd[i].y; s^.warp:=tEnd[i].warp; s^.wx:=tEnd[i].wx; s^.wy:=tEnd[i].wy;
          if (tRes[tBy[i]]<>trFree) and (tBy[tBy[i]]=0) then begin s^.x:=w^.ship[tBy[i]]^.x; s^.y:=w^.ship[tBy[i]]^.y end;   { + ion storm drag }
          if s^.mission=7 then s^.tow_ship:=0;
          s^.when:=tno+1;
          Continue;
        end;
      with s^ do
      begin
""", s)
# the notes on the map of the simulated turn
s = lit(f, "procedure SimDrawMap;\n  var i,xx,yy : int;\n", "procedure SimDrawMap;\n  var i,n,xx,yy : int;\n", s)
s = lit(f, "    OutTextXY(479-15*8,24,'SIMULATION T+'+NStr0(SimK));\n",
"""    OutTextXY(479-15*8,24,'SIMULATION T+'+NStr0(SimK));
    n:=0;                                     {4.1.81: the tows: what was assumed, what failed}
    for i:=1 to TowNoteN do
      if TowNote[i].t=today then
      begin
        inc(n);
        if n<=6 then OutTextXY(3,26+n*10,TowNote[i].s)
        else if n=7 then OutTextXY(3,26+n*10,'...');
      end;
""", s)
save(f, s)
