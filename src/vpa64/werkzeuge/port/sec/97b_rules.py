# ==== 4.1.78 (E1): planets.nu game settings (BACKLOG 50c-50e) (C) 2026 by Steffen Frey, MPL 2.0 ====
# Rules after the planets.nu client (nu-2026-12-14.js: turnFuel, getFuelEfficiencyMods, MoveShip,
# MoveIntercepting, HasPlanetImmunity, bdxAmount, getMass, getPlanetCodes and the setting labels).
# Everything only with Addon.NU; THost and PHost are not changed.

# ---- 50c: fuel - Super Transport Freighter and advantage 88
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "PROCEDURE CalcMove (var sh:SRec; tow_sh:sptr; limit_fuel:boolean);\n  VAR",
"""{4.1.78: planets.nu client getFuelEfficiencyMods + turnFuel: the movement fuel of one
  turn (already rounded down) times each percentage, one after the other, rounded up at
  the end; the cloak fuel is not part of it }
function NuFuelMods (owner,hull:int; f:long) : long;
  var v  : double;
      p  : int;
      md : boolean;
  begin
    NuFuelMods:=f;
    if not Addon.NU then Exit;
    v:=f; md:=No;
    if (owner=player) and NuAdvOn(88) then begin v:=v*70; v:=v/100; md:=Yes end;
    if NuHullOf(hull)=18 then
    begin
      p:=NuSetInt('supertransportfuelmod');
      if p>0 then begin v:=v*p; v:=v/100; md:=Yes end;
    end;
    if md then NuFuelMods:=Ceil(v);
  end;

PROCEDURE CalcMove (var sh:SRec; tow_sh:sptr; limit_fuel:boolean);
  VAR""", s)
s = lit(f, "          _fuel:=Int64(_fuel)*_mass*Trunc(_move) div (Int64(_travel)*10000)\n",
           "          _fuel:=NuFuelMods(owner,hull,Int64(_fuel)*_mass*Trunc(_move) div (Int64(_travel)*10000))   {4.1.78}\n", s)
s = lit(f, "          if AccurateFuelModel then _move:=Ln(_pmass/(_pmass-fuel))/_rate\n",
"""          if AccurateFuelModel then _move:=Ln(_pmass/(_pmass-fuel))/_rate
          else if NuFuelMods(owner,hull,1000)<>1000 then _move:=fuel/_fuel*_move   {4.1.78: client MoveShip}
""", s)
s = lit(f, "          if not AccurateFuelModel and PHOST then _mass:=Max(ERND(_pmass/10.0),1);",
           "          if not AccurateFuelModel and PHOST and not Addon.NU then _mass:=Max(ERND(_pmass/10.0),1);   {4.1.78: as without a tow}", s)
# 50d fcodesextraalchemy: the mass the ship moves with (client getMass)
s = lit(f, "      if (IsShipFunc(p^,hfAlchemy)) and (fcode<>'NAL') then\n            _mass :=",
"""      if NuExtraAlchemy(fcode) and (IsShipFunc(p^,hfAlchemy)) then    {4.1.78: 6 supplies -> 1+1}
            _mass := _mass - (Sup div 6)*4
      else
      if (IsShipFunc(p^,hfAlchemy)) and (fcode<>'NAL') then
            _mass :=""", s)
s = lit(f, "procedure CalcMove (var sh:SRec; tow_sh:sptr; limit_fuel:boolean);",
"""function  NuExtraAlchemy (const fc:fcstr) : boolean;   {4.1.78: nad, nat, nam with the planets.nu setting on}
procedure CalcMove (var sh:SRec; tow_sh:sptr; limit_fuel:boolean);""", s)
s = lit(f, "{4.1.78: planets.nu client getFuelEfficiencyMods",
"""function NuExtraAlchemy (const fc:fcstr) : boolean;
  var c : string[3];
  begin
    c:=UpCase(fc);
    NuExtraAlchemy:=Addon.NU and ((c='NAD') or (c='NAT') or (c='NAM')) and NuSetOn('fcodesextraalchemy');
  end;

{4.1.78: planets.nu client getFuelEfficiencyMods""", s)
save(f, s)

# ---- 50d: web mines - diplomacy, Sapphire, drain, friendly codes
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """function NuWebImmune (webowner:int) : boolean;
  var lv : int;
  begin
    NuWebImmune:=No;
    if (not ADDON.NU) or (Race[player]<>7) then Exit;
""", """{ 4.1.78: the web owner's level towards us, from the setting webdiplomacylevel on
  (0 = Safe Passage, 100 = never), protects every race (client MoveShip) }
function NuWebLevel (webowner,need:int) : boolean;
  begin
    if need<=0 then need:=2;
    NuWebLevel:=ADDON.NU and (webowner>=1) and (webowner<=12) and NuRel[webowner].known and
                (NuRel[webowner].lfrom>=need);
  end;

function NuWebImmune (webowner:int) : boolean;
  var lv : int;
  begin
    NuWebImmune:=NuWebLevel(webowner,NuSetInt('webdiplomacylevel'));    {4.1.78: was No}
    if (not ADDON.NU) or (Race[player]<>7) then Exit;
""", s)
s = lit(f, """{ 4.1.55: web sweep points the ship really reaches.""",
"""{ 4.1.78: hull 110 (Sapphire) is free of webs unless the setting sapphirenowebimmunity is on }
function NuSapphire (h:sptr) : boolean;
  begin
    NuSapphire:=ADDON.NU and (h<>nil) and (NuHullOf(h^.hull)=110) and not NuSetOn('sapphirenowebimmunity');
  end;

{ 4.1.78: ship h cannot hit a web: a Sapphire or the ship that tows one }
function NuWebFree (h:sptr) : boolean;
  var m : int;
  begin
    NuWebFree:=NuSapphire(h);
    if (not ADDON.NU) or (h=nil) then Exit;
    m:=h^.mission; if m>=900 then dec(m,900);
    if (m=7) and (h^.tow_ship>=1) and (h^.tow_ship<=NUM_SHIPS) then
      if NuSapphire(TTurn^.data^.ship[h^.tow_ship]) then NuWebFree:=Yes;
  end;

{ 4.1.78: no web drain for ship h: immune to the web, the level of the setting
  webdraindiplomacylevel (0 = as the web immunity), or a Sapphire at its place }
function NuNoDrain (h:sptr; webowner:int) : boolean;
  var i,lv : int;
      o    : sptr;
  begin
    NuNoDrain:=Yes;
    if NuWebImmune(webowner) then Exit;
    lv:=NuSetInt('webdraindiplomacylevel');
    if (lv>0) and NuWebLevel(webowner,lv) then Exit;
    for i:=1 to NUM_SHIPS do
    begin
      o:=TTurn^.data^.ship[i];
      if NuSapphire(o) then
        if (o^.when=turn) and (o^.x=h^.x) and (o^.y=h^.y) then Exit;
    end;
    NuNoDrain:=No;
  end;

{ 4.1.78: mine field n is a web without a friendly code (setting nowebfriendlycodes) }
function NuWebNoFC (n:int) : boolean;
  begin
    NuWebNoFC:=ADDON.NU and (TTurn^.data^.mines[n]^.web and 1=1) and NuSetOn('nowebfriendlycodes');
  end;

{ 4.1.55: web sweep points the ship really reaches.""", s)
s = lit(f, "      if (i<>skip) and FieldFoe(i) then",
           "      if (i<>skip) and FieldFoe(i) and not (FieldIsWeb(i) and NuWebFree(h)) then   {4.1.78}", s)
s = lit(f, "        if NuWebImmune(mines[i]^.owner) then             {4.0.29}",
           "        if NuNoDrain(sh,mines[i]^.owner) then            {4.0.29; 4.1.78: diplomacy, Sapphire}", s)
s = lit(f, """          if (planet[k]<>nil) and (when=turn) and (fcode<>#$FF#$FF#$FF) then
          begin
            OutTextXY(MX0+10*8,136,' FC:');""", """          if (planet[k]<>nil) and (when=turn) and (fcode<>#$FF#$FF#$FF) and not NuWebNoFC(number) then   {4.1.78}
          begin
            OutTextXY(MX0+10*8,136,' FC:');""", s)
s = lit(f, """             (Copy(planet[i]^.fcode,1,2)='mf') then k:=i;
        if k<>0 then""", """             (Copy(planet[i]^.fcode,1,2)='mf') then k:=i;
        if (k<>0) and not NuWebNoFC(number) then   {4.1.78}""", s)
save(f, s)

# ---- 50d: simulation - planets do not fire on scouts/gunboats, order of the interceptors
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, "{ % of fights an own ship loses: against foreign ships at its place and a\n",
"""{ 4.1.78: planets.nu client HasPlanetImmunity: planets with ATT/NUK do not fire on hull 69,
  on squadrons and - setting scoutsplanetimmunity - on scouts and gunboats }
function NuPlanetImmune (hull:int) : boolean;
  begin
    NuPlanetImmune:=No;
    if (not ADDON.NU) or (hull<1) or (hull>NuMaxHull) then Exit;
    case NuHullOf(hull) of
      69,1065,1071,2065,2071      : NuPlanetImmune:=Yes;
      1,27,57,65,71,73,91,98,2085 : NuPlanetImmune:=NuSetOn('scoutsplanetimmunity');
    end;
  end;

{ % of fights an own ship loses: against foreign ships at its place and a
""", s)
s = lit(f, "            (planet[p]^.fcode='ATT') or (planet[p]^.fcode='NUK')) then",
           "            (((planet[p]^.fcode='ATT') or (planet[p]^.fcode='NUK')) and not NuPlanetImmune(sh^.hull))) then   {4.1.78}", s)
s = lit(f, """      ic1,ic2 : int;    {4.1.71}
      tx,ty : int;
  procedure Fill;""", """      ic1,ic2 : int;    {4.1.71}
      tx,ty : int;
      imoved : array [1..NUM_SHIPS] of boolean;      {4.1.78}
      ish    : SRec;
  function OwnInt (n:int) : boolean;                 {4.1.78: own ship that intercepts a known ship}
    var t : int;
    begin
      OwnInt:=No;
      if (n<1) or (n>NUM_SHIPS) then Exit;
      if pre^[n]=nil then Exit;
      if (pre^[n]^.owner<>player) or (pre^[n]^.mission<>8) then Exit;
      t:=pre^[n]^.intr_ship;
      if (t>=1) and (t<=NUM_SHIPS) then OwnInt:=(pre^[t]<>nil);
    end;
  procedure Fill;""", s)
s = lit(f, "    { mines are laid before the ships move }\n    LayMines(src,w);",
"""    { 4.1.78: planets.nu - own ships that intercept own interceptors (client MoveIntercepting):
      without chainedintercept by ship number, the target has moved only if its number is lower;
      with it the target always moves first (a ring of interceptors stays as before) }
    if ADDON.NU and NuInfo then
    begin
      FillChar(imoved,SizeOf(imoved),0);
      repeat
        q:=0;
        for i:=1 to NUM_SHIPS do
          if OwnInt(i) and not imoved[i] then
          begin
            j:=pre^[i]^.intr_ship;
            if NuSetOn('chainedintercept') and OwnInt(j) and not imoved[j] then Continue;
            if OwnInt(j) and not HeldBy(i,p) then
            begin
              ish:=pre^[j]^;
              if imoved[j] then CalcMove(ish,nil,Yes);
              pre^[i]^.wx:=ish.x-pre^[i]^.x; pre^[i]^.wy:=ish.y-pre^[i]^.y;
            end;
            imoved[i]:=Yes;
            inc(q);
          end;
      until q=0;
    end;
    { mines are laid before the ships move }
    LayMines(src,w);""", s)
save(f, s)

# ---- 50d: host run of the planet - bdX and nad/nat/nam
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """              inc(lplan^.funds,Rt);
              dec(credits,Rt);""", """              if Addon.NU and (UpCase(Copy(fcode,1,2))='BD') and (fcode[3] in ['0'..'9','h','H','q','Q']) and
                 NuSetOn('fcodesbdx') then          {4.1.78: planets.nu client bdxAmount}
                case fcode[3] of
                  'h','H' : Rt:=credits div 2;
                  'q','Q' : Rt:=credits div 4;
                  '0'     : Rt:=MinL(100,credits);
                  else      Rt:=MinL((ord(fcode[3])-ord('0'))*10,credits);
                end;
              inc(lplan^.funds,Rt);
              dec(credits,Rt);""", s)
s = lit(f, "              if (IsShipFunc(TempShips[i]^,hfAlchemy)) and (fcode<>'NAL') then\n",
"""              if NuExtraAlchemy(fcode) and IsShipFunc(TempShips[i]^,hfAlchemy) then
              begin                                  {4.1.78: planets.nu, 6 supplies -> 1 of each of the other two}
                alch:=Sup div 6;
                dec(Sup,alch*6);
                if UpCase(fcode[3])<>'T' then T:=T+alch;
                if UpCase(fcode[3])<>'D' then D:=D+alch;
                if UpCase(fcode[3])<>'M' then M:=M+alch;
              end
              else
              if (IsShipFunc(TempShips[i]^,hfAlchemy)) and (fcode<>'NAL') then
""", s)
for c in ('nat', 'nad', 'nam'):
    s = lit(f, "                else if fcode='%s' then begin" % c,
               "                else if (fcode='%s') and not Addon.NU then begin   {4.1.78: planets.nu: setting off = normal alchemy}" % c, s)
save(f, s)

# ---- 50d: help of a special function that the game has switched off / changed
f = 'unit/hullhelp.pas'; s = load(f)
s = lit(f, "implementation\n", "implementation\n\nuses NuGame;   { 4.1.78 }\n", s)
s = lit(f, "    if k='' then Exit;\n    for i:=1 to N do\n", """    if k='' then Exit;
    if (k='webmineimmunity') and NuSetOn('sapphirenowebimmunity') then          { 4.1.78 }
      begin HullFnText:='Switched off in this game: web mines stop and drain it like any other ship.'; Exit end;
    if (k='stealtharmor') and (NuSetInt('simplestealtharmordist')>0) then       { 4.1.78 }
    begin
      Str(NuSetInt('simplestealtharmordist'),k);
      HullFnText:='Enemy ships see it only within '+k+' ly. Not while it is damaged, out of fuel or irradiated.';
      Exit;
    end;
    for i:=1 to N do
""", s)
save(f, s)

# ---- 50e: friendly codes that exist only with a planets.nu setting
f = 'vpa/phdiplo.pas'; s = load(f)
s = lit(f, "uses StrF, ptcgraph, Screen, Mouse, Keyboard, MsgWin, PHostM, VPACC;",
           "uses StrF, ptcgraph, Screen, Mouse, Keyboard, MsgWin, PHostM, VPACC, NuGame;   {4.1.78}", s)
s = lit(f, "function FCIsSpecial (const s:string) : boolean;\n  var i : int;", """{4.1.78: the setting of planets.nu a code needs (flags R, B, E before the race part), '' = none }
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
  var i : int;""", s)
s = lit(f, "      if (Pos('u',FCList[i]^.flags)=0) and SameCI(FCList[i]^.code,c) then",
           "      if (Pos('u',FCList[i]^.flags)=0) and SameCI(FCList[i]^.code,c) and\n"
           "         (Addon.NU or (FCNuSet(FCList[i]^.flags)='')) then   {4.1.78: planets.nu: never at random, even with the setting off}", s)
s = lit(f, "    if FCHas(f,'P') then FCHostOK:=PHOST and not Addon.NU\n",
           "    if FCNuSet(f)<>'' then FCHostOK:=Addon.NU and NuSetOn(FCNuSet(f))      {4.1.78}\n"
           "    else if FCHas(f,'P') then FCHostOK:=PHOST and not Addon.NU\n", s)
save(f, s)

# the planet screen never handed over that the planet has a base (lbase is set in the base screen
# only, where no code can be entered): PBx, dmp and now rbX were not in the list
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "        s:=FCPick(p_s=Sh,(p_s=Pl) and (lbase<>nil),s0);",
           "        s:=FCPick(p_s=Sh,(p_s=Pl) and ((lbase<>nil) or (Addon.NU and NuBaseHere)),s0);", s)
s = lit(f, "procedure SetFCode (p_s:xtype; rnd:boolean);\n  var", """{4.1.78: own starbase at the planet shown (planets.nu)}
function NuBaseHere : boolean;
  var b : bptr;
  begin
    NuBaseHere:=No;
    if ltype<>LockP then Exit;
    if ((lock and LockLo)<1) or ((lock and LockLo)>NUM_PLANETS) then Exit;
    b:=TTurn^.data^.base[lock and LockLo];
    if b<>nil then NuBaseHere:=(b^.owner=player);
  end;

procedure SetFCode (p_s:xtype; rnd:boolean);
  var""", s)
save(f, s)
