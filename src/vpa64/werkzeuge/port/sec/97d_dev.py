# ==== 4.1.79 (G2): BACKLOG 51 a-e, deviations from the hosts (C) 2026 by Steffen Frey, MPL 2.0 ====
# planets.nu rules after its client (nu-2026-12-14.js): Alchemy, getMass, MoveShip, SafePassage,
# MoveIntercepting.  PHost: a chain of interceptors moves from its head on - rule from PCC2ng,
# (C) Stefan Reuther & contributors, game/map/movementpredictor.cpp (PCC II License Terms).

# ---- 51a: planets.nu alchemy in whole lots of 9 supplies; codes in any case; refinery order
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "              if (IsShipFunc(TempShips[i]^,hfAlchemy)) and (fcode<>'NAL') then\n              begin\n                alch      := Sup div 3;",
"""              if Addon.NU and IsShipFunc(TempShips[i]^,hfAlchemy) then
              begin                                  {4.1.79: planets.nu client Alchemy: 9 supplies -> 3 minerals}
                if UpCase(fcode)<>'NAL' then
                begin
                  alch:=Sup div 9;
                  dec(Sup,alch*9);
                  if      UpCase(fcode)='ALT' then T:=T+3*alch
                  else if UpCase(fcode)='ALD' then D:=D+3*alch
                  else if UpCase(fcode)='ALM' then M:=M+3*alch
                  else begin T:=T+alch; D:=D+alch; M:=M+alch end;
                end;
              end
              else
              if (IsShipFunc(TempShips[i]^,hfAlchemy)) and (fcode<>'NAL') then
              begin
                alch      := Sup div 3;""", s)
s = lit(f, "             if (IsShipFunc(TempShips[i]^,hfRefinery)) and (fcode<>'NAL') then\n",
           "             if (IsShipFunc(TempShips[i]^,hfRefinery)) and (fcode<>'NAL') and\n"
           "                not (Addon.NU and (UpCase(fcode)='NAL')) then   {4.1.79}\n", s)
s = lit(f, "((fcode<>'NAL')or (not Phost)) then\n",
           "((fcode<>'NAL')or (not Phost)) and\n"
           "                not (Addon.NU and (UpCase(fcode)='NAL')) then   {4.1.79: NAL stops the Aries too}\n", s)
DMT = """               if Addon.NU then                      {4.1.79: planets.nu takes Dur, Mol, then Tri}
               begin
                 k:=MinL(alch,D); dec(D,k); dec(alch,k);
                 k:=MinL(alch,M); dec(M,k); dec(alch,k);
               end;
"""
a = "               Sup       := Sup  - alch;\n               fuel      := fuel + alch;\n"
s = lit(f, a, a + DMT, s)
a = "               alch := Min(M+D+T,Hulls[hull].fuel-fuel);\n               fuel := fuel + alch;\n"
s = lit(f, a, a + DMT, s)

# ---- 51c: own interceptors move after their target, to the place where it is then
s = lit(f, "var   SimRun : boolean;", """var   SimInt : array [1..NUM_SHIPS] of int;       {4.1.79: simulation: target of an own interceptor, 0 = none}
      SimAim : array [1..NUM_SHIPS] of boolean;   {        it flies to the place of its (own) target}
      SimRun : boolean;""", s)
s = lit(f, """            if GoodShips^[i] then CalcMove(TempShips[i]^,_StdTowPtr(TempShips[i]^),Yes);       {Quapla BUG}
       end;
""", """            if GoodShips^[i] and not (SimRun and (SimInt[i]>0) and (TowedBy^[i]=0)) then   {4.1.79}
              CalcMove(TempShips[i]^,_StdTowPtr(TempShips[i]^),Yes);       {Quapla BUG}
       end;
""", s)
s = lit(f, """     TempShips[i]^.y :=  TempShips[TowedBy^[i]]^.y;
   end;
""", """     TempShips[i]^.y :=  TempShips[TowedBy^[i]]^.y;
   end;
   if SimRun then SimIntercept;                      {4.1.79}
""", s)
s = lit(f, "begin\n  CheckMem(sizeof(GoodShips^)); GetMem(GoodShips, sizeof(GoodShips^));",
"""{4.1.79: the intercept phase: after all other ships, each to the place where its target is now.
  PHost and planets.nu with chainedintercept: the target moves first; planets.nu without it: by
  ship number.  A ring of interceptors keeps the waypoints it has.
  The chain order is derived from PCC2ng game/map/movementpredictor.cpp
  (C) Stefan Reuther & contributors, PCC II License Terms (LICENSE-PCC2.txt) }
procedure SimIntercept;
var
        i,j,q   : int;
        chain   : boolean;
        wait    : array [1..NUM_SHIPS] of boolean;
begin
    if Addon.NU then chain:=NuSetOn('chainedintercept') else chain:=PHOST;
    for i:=1 to NUM_SHIPS do
      wait[i]:=(SimInt[i]>0) and GoodShips^[i] and (TowedBy^[i]=0);
    repeat
      q:=0;
      for i:=1 to NUM_SHIPS do
        if wait[i] then
        begin
          j:=SimInt[i];
          if SimAim[i] then
          begin
            if chain and wait[j] then Continue;
            TempShips[i]^.wx:=TempShips[j]^.x-TempShips[i]^.x;
            TempShips[i]^.wy:=TempShips[j]^.y-TempShips[i]^.y;
          end;
          CalcMove(TempShips[i]^,nil,Yes);
          wait[i]:=No;
          inc(q);
        end;
    until q=0;
    for i:=1 to NUM_SHIPS do
      if wait[i] then CalcMove(TempShips[i]^,nil,Yes);
end;


begin
  CheckMem(sizeof(GoodShips^)); GetMem(GoodShips, sizeof(GoodShips^));""", s)
save(f, s)

f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """      imoved : array [1..NUM_SHIPS] of boolean;      {4.1.78}
      ish    : SRec;
""", "", s)
s = lit(f, """      if e^.owner=player then
      begin
        if (e^.warp>0) and ((e^.wx<>0) or (e^.wy<>0)) then begin tx:=e^.x+e^.wx; ty:=e^.y+e^.wy end;
      end
      else if (e^.mission=-1) and (e^.when=tno) then MoveBy(tx,ty,e^.enemy,e^.warp);
""", """      if e^.owner=player then
      begin       { 4.1.79: RunHost sets the place after the move (Building.SimIntercept) }
        if (e^.warp>0) and ((e^.wx<>0) or (e^.wy<>0)) then begin tx:=e^.x+e^.wx; ty:=e^.y+e^.wy end;
      end
      else if e^.when=tno then ForeignMove(w,j,tx,ty);    {4.1.79: as the foreign ship itself is moved below}
""", s)
i0 = s.index("    { 4.1.78: planets.nu - own ships that intercept own interceptors (client MoveIntercepting):")
i1 = s.index("    { mines are laid before the ships move }\n    LayMines(src,w);")
s = s[:i0] + """    { 4.1.79: own interceptors: RunHost moves them after the other ships, to the place where
      their own target is then.  Not certain, so the waypoint above stays: THost with an own
      interceptor as target, planets.nu when its settings are not known }
    for i:=1 to NUM_SHIPS do
    begin
      SimInt[i]:=0; SimAim[i]:=No;
      if OwnInt(i) then
      begin
        j:=pre^[i]^.intr_ship;
        if j=i then Continue;
        SimInt[i]:=j;
        if (pre^[j]^.owner=player) and not HeldBy(i,p) then
          SimAim[i]:=not OwnInt(j) or (ADDON.NU and NuInfo) or (PHOST and not ADDON.NU);
      end;
    end;
""" + s[i1:]
# the move of a foreign ship, now also for its interceptors (the lines were in HostStep)
s = lit(f, "function HostStep (src:tdptr; tno:int; risk:PRisk) : tdptr;", """{ 4.1.79: the move of foreign ship i (seen in this turn) of the data w from x,y; dx,dy = the
  part of a known waypoint }
procedure ForeignMoveD (w:tdptr; i:int; var x,y,dx,dy:int);
  var s : sptr;
      p : int;
  begin
    s:=w^.ship[i];
    dx:=0; dy:=0;
    if s^.mission=-1 then
    begin
      if not ForeignHeld(i) then MoveBy(x,y,s^.enemy,s^.warp);    {4.1.62: held by an own field}
      p:=WellPlanet(w,x,y);           { the gravity well pulls it to the planet }
      if (p>0) and (s^.warp>1) then begin x:=w^.xyplan[p,1]; y:=w^.xyplan[p,2] end;
    end
    else if (s^.warp>0) and ((s^.wx<>0) or (s^.wy<>0)) then
    begin
      dx:=s^.wx; dy:=s^.wy;
      if Sqrt(Sqr(1.0*dx)+Sqr(1.0*dy))>long(s^.warp)*s^.warp then
      begin
        dx:=Round(dx*long(s^.warp)*s^.warp/Sqrt(Sqr(1.0*s^.wx)+Sqr(1.0*s^.wy)));
        dy:=Round(dy*long(s^.warp)*s^.warp/Sqrt(Sqr(1.0*s^.wx)+Sqr(1.0*s^.wy)));
      end;
      inc(x,dx); inc(y,dy);
    end;
  end;

procedure ForeignMove (w:tdptr; i:int; var x,y:int);
  var dx,dy : int;
  begin
    ForeignMoveD(w,i,x,y,dx,dy);
  end;

function HostStep (src:tdptr; tno:int; risk:PRisk) : tdptr;""", s)
i0 = s.index("        if (mission=-1) then\n        begin\n          if not ForeignHeld(i)")
i1 = s.index("        when:=tno+1;\n      end;\n    end;\n    { ion storms }")
s = s[:i0] + "        ForeignMoveD(w,i,x,y,tx,ty);             {4.1.79: was here}\n        dec(wx,tx); dec(wy,ty);\n" + s[i1:]
save(f, s)

# ---- 51a: the mass a ship moves with (client getMass) / 51b: too little fuel
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """      if (IsShipFunc(p^,hfAlchemy)) and (fcode<>'NAL') then
            _mass :=""", """      if Addon.NU and IsShipFunc(p^,hfAlchemy) then      {4.1.79: 9 supplies -> 3 minerals, NAL in any case}
      begin
        if UpCase(fcode)<>'NAL' then _mass := _mass - (Sup div 9)*6;
      end
      else
      if (IsShipFunc(p^,hfAlchemy)) and (fcode<>'NAL') then
            _mass :=""", s)
s = lit(f, "      if (IsShipFunc(p^,hfRefinery)) and (fcode<>'NAL') then\n",
           "      if (IsShipFunc(p^,hfRefinery)) and (fcode<>'NAL') and not (Addon.NU and (UpCase(fcode)='NAL')) then   {4.1.79}\n", s)
s = lit(f, "          else if NuFuelMods(owner,hull,1000)<>1000 then _move:=fuel/_fuel*_move   {4.1.78: client MoveShip}\n",
           "          else if Addon.NU then _move:=fuel/_fuel*_move   {4.1.78: client MoveShip; 4.1.79: every ship}\n", s)
save(f, s)

# ---- 51d: normal mines of a player who grants us Safe Passage do not hit us
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "function FieldName (i:int) : string;", """{ 4.1.79: planets.nu client MoveShip/SafePassage: normal mines of a player whose level towards
  us is Safe Passage or higher do not hit us.  Only for the course; FieldFoe (sweeping) is as before }
function FieldSafe (i:int) : boolean;
  begin
    FieldSafe:=ADDON.NU and not FieldIsWeb(i) and NuWebLevel(TTurn^.data^.mines[i]^.owner,2);
  end;

function FieldName (i:int) : string;""", s)
s = lit(f, "      if (i<>skip) and FieldFoe(i) and not (FieldIsWeb(i) and NuWebFree(h)) then   {4.1.78}",
           "      if (i<>skip) and FieldFoe(i) and not FieldSafe(i) and not (FieldIsWeb(i) and NuWebFree(h)) then   {4.1.78; 4.1.79}", s)
s = lit(f, "    StartField:=0;\n    for i:=1 to NUM_MINES do\n      if FieldFoe(i) then",
           "    StartField:=0;\n    for i:=1 to NUM_MINES do\n      if FieldFoe(i) and not FieldSafe(i) then   {4.1.79}", s)
save(f, s)

# ---- 51e: THost/PHost: the friendly code list knows the own base of the planet too
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "((lbase<>nil) or (Addon.NU and NuBaseHere))", "((lbase<>nil) or NuBaseHere)", s)
s = lit(f, "{4.1.78: own starbase at the planet shown (planets.nu)}", "{4.1.78: own starbase at the planet shown; 4.1.79: every host}", s)
save(f, s)
