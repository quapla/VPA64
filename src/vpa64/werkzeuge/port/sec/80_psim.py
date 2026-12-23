# ==== 4.1.73 (a2): PHost combat simulator, PHost options per player, battle order ====
# - vcs.pas: in PHost games (not planets.nu) the F5 simulator, its statistics and the
#   forecast of the simulation set the units up with the PHost rules: the planet as in PHost
#   (damage, beams, fighters, bays, mass; tubes with PlanetsHaveTubes, PlanetaryTorpsPerTube,
#   UseBaseTorpsInCombat), Lizard damage limit 150%, Fed bonus PHost style, ExtraFighterBays,
#   EngineShieldBonusRate per player, AllowESBonusAgainstPlanets, experience level per unit
#   (EMod* via PVCRALG).  Derived from PCC2ng game/sim/run.cpp (packPlanet,
#   applyShipModificators, unpackPlanet), (C) Stefan Reuther & contributors, PCC II License.
# - config.pas: PHost per player options read per player ("a,b,c" - fewer values repeat the
#   last one), further PHost keys with the PHost defaults of PCC2ng hostconfiguration.cpp.
# - vpadata.pas: the new option variables, PlCfg (value of a player), battle order (PCC2ng
#   game/battleorderrule.cpp) for the ship lists of building.pas and vpa2.pas.
# THost and planets.nu are unchanged, except: THost battle order (negative and not three
# digit friendly codes are not numeric) and AllowEngineShieldBonus=No.

# ---------------------------------------------------------------- vpadata.pas: options, PlCfg, battle order
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "\nImplementation\n\nuses    SysUtils, NuGame, {4.1.1}\n", r"""
{ 4.1.73 (a2): PHost options per player.  pconfig.src "a,b,c,..." (fewer values
  repeat the last one, PHost rule).  The old scalar of the option (MineHitOdds,
  SweepRate, ...) keeps the value of the own player; PlCfg gives the value of
  player pl in PHost games (not planets.nu), elsewhere the scalar.  Defaults:
  PHost defaults of PCC2ng hostconfiguration.cpp. }
const   pDetectMineRange  : IArr11 = (200,200,200,200,200,200,200,200,200,200,200);  { MineScanRange }
        pHissEffect       : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);                        { HissEffectRate }
        pSweepRate        : IArr11 = (4,4,4,4,4,4,4,4,4,4,4);                        { MineSweepRate }
        pWebSweepRate     : IArr11 = (3,3,3,3,3,3,3,3,3,3,3);                        { WebMineSweepRate }
        pESBonus          : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);                        { EngineShieldBonusRate }
        pMaxIncome        : IArr11 = (5000,5000,5000,5000,5000,5000,5000,5000,5000,5000,5000); { MaxPlanetaryIncome }
        pCloakFuelBurn    : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pMineHitOdds      : IArr11 = (1,1,1,1,1,1,1,1,1,1,1);
        pWebMineHitOdds   : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pMineHitOddsWhenCloakedX10 : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pMineDecayRate    : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pWebMineDecayRate : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pRecycleRate      : IArr11 = (75,75,75,75,75,75,75,75,75,75,75);
        pClimateDeathRate : IArr11 = (10,10,10,10,10,10,10,10,10,10,10);
        pSweepRange       : IArr11 = (10,10,10,10,10,10,10,10,10,10,10);             { MineSweepRange }
        pWebSweepRange    : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);                        { WebMineSweepRange }
        pStructureDecay   : IArr11 = (1,1,1,1,1,1,1,1,1,1,1);                        { StructureDecayPerTurn }
{ 4.1.73 (a2): further PHost keys (PHost defaults; per player where PHost has arrays).
  Yes/No arrays hold 1/0, EMod* arrays are indexed by the experience level 1..10. }
        AllowPlanetAttacks        : boolean = Yes;
        PlanetsAttackKlingons     : boolean = No;
        PlanetsAttackRebels       : boolean = No;
        AllowESBonusAgainstPlanets: boolean = Yes;
        AllowRegisteredFunctions  : boolean = Yes;
        UseBaseTorpsInCombat      : IArr11 = (1,1,1,1,1,1,1,1,1,1,1);
        PlanetaryTorpsPerTube     : IArr11 = (3,3,3,3,3,3,3,3,3,3,3);
        ExtraFighterBays          : IArr11 = (3,0,0,0,0,0,0,0,0,0,0);
        FuelUsagePerFightFor100KT : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        FuelUsagePerTurnFor100KT  : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        MineOddsWarpBonusX100     : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        CloakMineOddsWarpBonusX100: IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        WebMineOddsWarpBonusX100  : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        MineTravelSafeWarp        : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        CloakedMineTravelSafeWarp : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        WebMineTravelSafeWarp     : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        ScanRange                 : IArr11 = (300,300,300,300,300,300,300,300,300,300,300);
        SensorRange               : IArr11 = (200,200,200,200,200,200,200,200,200,200,200);
        DarkSenseRange            : IArr11 = (200,200,200,200,200,200,200,200,200,200,200);
        WrmScanRange              : IArr11 = (100,100,100,100,100,100,100,100,100,100,100);
        EModExtraFighterBays      : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        EModEngineShieldBonusRate : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        EModPlanetaryTorpsPerTube : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
function  PlCfg (const a:IArr11; sc:longint; pl:int) : longint;   {4.1.73}
function  PlOwn (const a:IArr11) : longint;                       {4.1.73: value of the own player}

{ 4.1.73 (a2): battle order (PCC2ng game/battleorderrule.cpp, derived from PCC2ng
  (C) Stefan Reuther & contributors, PCC II License Terms) }
function  FCodeNumeric (const fc:fcstr; var n:int) : boolean;     { numeric friendly code of this host }
function  ShipBattleOrder (const fc:fcstr; kill,armed,enemy,fuel:boolean) : int;
function  PlanetBattleOrder (const fc:fcstr; defense:boolean) : int;   { PHost; -1 = THost (none) }
function  PlanetBattleOrderAt (x,y:int) : int;                    { -1 = no planet or not known }
procedure BattleOrderSortKey (s:sptr; var r:ShipSortRecord; pb:int);   { ship list, PHost and THost }

Implementation

uses    SysUtils, NuGame, {4.1.1}
""", s)
s = lit(f, "\nend.\n", r"""

{ ---- 4.1.73 (a2): PHost options per player ---- }
function PlCfg (const a:IArr11; sc:longint; pl:int) : longint;
  begin
    if PHOST and not Addon.NU and (pl>=1) and (pl<=11) then PlCfg:=a[pl] else PlCfg:=sc;
  end;

function PlOwn (const a:IArr11) : longint;
  begin
    if (player>=1) and (player<=11) then PlOwn:=a[player] else PlOwn:=a[1];
  end;

{ ---- 4.1.73 (a2): battle order, derived from PCC2ng game/battleorderrule.cpp and
  game/spec/friendlycodelist.cpp (isNumeric), (C) Stefan Reuther & contributors ---- }
function FCodeNumeric (const fc:fcstr; var n:int) : boolean;
  var   i,e,a   : int;
        neg,ph  : boolean;
  begin
    FCodeNumeric:=False; n:=1000;
    ph:=PHOST and not Addon.NU;
    i:=1; e:=3;
    if ph and ((PHOSTver='') or (PHOSTver>='4.0h') or ((PHOSTver<'4') and (PHOSTver>='3.4j'))) then
    begin                                       { space padded codes (PHost 4.0h, 3.4j) }
      while (e>=1) and (fc[e]=' ') do dec(e);
      while (i<=e) and (fc[i]=' ') do inc(i);
      if i>e then Exit;
    end;
    neg:=No;
    if ph and ((PHOSTver='') or (PHOSTver>='2.9')) and (fc[i]='-') then
    begin                                       { negative codes (PHost 2.9) }
      neg:=Yes; inc(i);
      if i>e then Exit;
    end;
    a:=0;
    while i<=e do
    begin
      if not (fc[i] in ['0'..'9']) then Exit;
      a:=a*10+ord(fc[i])-ord('0');
      inc(i);
    end;
    if neg then n:=-a else n:=a;
    FCodeNumeric:=True;
  end;

function ShipBattleOrder (const fc:fcstr; kill,armed,enemy,fuel:boolean) : int;
  var   n       : int;
  begin
    if not FCodeNumeric(fc,n) then n:=1000;
    if PHOST and not Addon.NU then
    begin
      if n=1000 then
        if kill then n:=1000 else if armed then n:=1002 else n:=1004;
    end
    else begin
      if not fuel then n:=1000;
      if n=1000 then
      begin
        if not kill then inc(n,10);
        if not enemy then inc(n,5);
      end;
    end;
    ShipBattleOrder:=n;
  end;

function PlanetBattleOrder (const fc:fcstr; defense:boolean) : int;
  var   n       : int;
  begin
    PlanetBattleOrder:=-1;
    if not (PHOST and not Addon.NU) then Exit;
    if (fc='ATT') or (fc='NUK') then n:=0
    else if not FCodeNumeric(fc,n) then
      if defense then n:=1001 else n:=1003;
    PlanetBattleOrder:=n;
  end;

function PlanetBattleOrderAt (x,y:int) : int;
  var   i       : int;
  begin
    PlanetBattleOrderAt:=-1;
    if (TTurn=nil) or not (PHOST and not Addon.NU) then Exit;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (xyplan[i,1]=x) and (xyplan[i,2]=y) and (x<>-1) then
        begin
          if (planet[i]<>nil) and (planet[i]^.fcode<>#$FF#$FF#$FF) and (planet[i]^.defense>=0) then
            PlanetBattleOrderAt:=PlanetBattleOrder(planet[i]^.fcode,planet[i]^.defense>0);
          Exit;
        end;
  end;

{ the key of the ship list "battle order" (lower first):
  PHost: numeric friendly code 1000+fc (blue: before the planet at this place,
  green: after it), Kill mission 2000+id, armed 3000+id, unarmed 4000+id (as
  the host: 1000/1002/1004), no fuel 5000+id;
  THost: as before, but only three digits 000..999 are numeric (no sign) }
procedure BattleOrderSortKey (s:sptr; var r:ShipSortRecord; pb:int);
  var   fc      : int;
        armed,kill,num : boolean;
  begin
    with s^ do
    if (fuel<>-1) and (mission<>-1) and (enemy<>-1) and (fcode<>#$FF#$FF#$FF) then
    begin
      armed:=(weapons>0) or (bays>0) or (launchers>0);
      kill:=(mission=4);
      num:=FCodeNumeric(fcode,fc) and (fc>=-99) and (fc<=999);
      if PHOST and not Addon.NU then
      begin
        if fuel<=0 then
        begin
          r.key:=r.id+5000; r.icon:=ICON_SHIP_NO_FUEL; r.color:=COLOR_SHIP_NO_FUEL;
        end
        else if num then
        begin
          r.key:=fc+1000;
          if not armed then begin r.icon:=ICON_SHIP_PASSIVE; r.color:=COLOR_SHIP_PASSIVE end
          else if ((pb>=0) and (fc<pb)) or ((pb<0) and (fc<0)) then
            begin r.icon:=ICON_SHIP_BEFORE_PLANET; r.color:=COLOR_SHIP_BEFORE_PLANET end
          else begin r.icon:=ICON_SHIP_AFTER_PLANET; r.color:=COLOR_SHIP_AFTER_PLANET end;
        end
        else if kill then
          begin r.key:=r.id+2000; r.icon:=ICON_SHIP_NO_FC; r.color:=COLOR_SHIP_NO_FC end
        else if armed then
          begin r.key:=r.id+3000; r.icon:=ICON_SHIP_NO_FIGHT; r.color:=COLOR_SHIP_NO_FIGHT end
        else
          begin r.key:=r.id+4000; r.icon:=ICON_SHIP_PASSIVE; r.color:=COLOR_SHIP_PASSIVE end;
      end
      else if fuel<=0 then
        begin r.key:=r.id+5000; r.icon:=ICON_SHIP_NO_FUEL; r.color:=COLOR_SHIP_NO_FUEL end
      else if not armed then
        begin r.key:=r.id+4000; r.icon:=ICON_SHIP_PASSIVE; r.color:=COLOR_SHIP_PASSIVE end
      else if not ((mission=4) or (enemy<>0)) then
        begin r.key:=r.id+3000; r.icon:=ICON_SHIP_NO_FIGHT; r.color:=COLOR_SHIP_NO_FIGHT end
      else if num then
        begin r.key:=fc+1000; r.icon:=ICON_SHIP_AFTER_PLANET; r.color:=COLOR_SHIP_AFTER_PLANET end
      else
        begin r.key:=r.id+2000; r.icon:=ICON_SHIP_NO_FC; r.color:=COLOR_SHIP_NO_FC end;
    end
    else r.key:=r.id+6000;                     { enemy ships }
  end;

end.
""", s)
save(f, s)

# ---------------------------------------------------------------- config.pas: PHost keys per player
f = 'vpa/config.pas'; s = load(f)
s = lit(f, "function ReadConfigFile (fnm:str79; sec:cfgSec) : boolean;\n  var   f       : text;\n", r"""{ 4.1.73 (a2): PHost options per player and further PHost keys (PHost games,
  not planets.nu).  PHostKey73 takes one line of pconfig.src: True = done.  An
  option that VPA had as one value is read for each player ("a,b,c,..." - fewer
  values repeat the last one, PHost rule); its old scalar gets the value of the
  own player.  PHostDefaults73: the PHost defaults (PCC2ng hostconfiguration.cpp)
  before pconfig.src; PHostFinal73: the options that follow others by default. }
const   Ph73Set : set of byte = [];     { dependant keys given in pconfig.src }
        Ph73DSR = 1; Ph73MSR = 2; Ph73WMD = 3; Ph73CTW = 4; Ph73WTW = 5;

procedure PHostDefaults73;
  procedure F (var a:IArr11; v:int);
    var i : byte;
    begin for i:=1 to 11 do a[i]:=v; end;
  begin
    F(pDetectMineRange,200); F(pHissEffect,5); F(pSweepRate,4); F(pWebSweepRate,3);
    F(pESBonus,0); F(pMaxIncome,5000); F(pCloakFuelBurn,5); F(pMineHitOdds,1);
    F(pWebMineHitOdds,5); F(pMineHitOddsWhenCloakedX10,5); F(pMineDecayRate,5);
    F(pWebMineDecayRate,5); F(pRecycleRate,75); F(pClimateDeathRate,10);
    F(pSweepRange,10); F(pWebSweepRange,5); F(pStructureDecay,1);
    AllowPlanetAttacks:=Yes; PlanetsAttackKlingons:=No; PlanetsAttackRebels:=No;
    AllowESBonusAgainstPlanets:=Yes; AllowRegisteredFunctions:=Yes;
    F(UseBaseTorpsInCombat,1); F(PlanetaryTorpsPerTube,3);
    F(ExtraFighterBays,0); ExtraFighterBays[1]:=3;
    F(FuelUsagePerFightFor100KT,0); F(FuelUsagePerTurnFor100KT,0);
    F(MineOddsWarpBonusX100,0); F(CloakMineOddsWarpBonusX100,0); F(WebMineOddsWarpBonusX100,0);
    F(MineTravelSafeWarp,0); F(CloakedMineTravelSafeWarp,0); F(WebMineTravelSafeWarp,0);
    F(ScanRange,300); F(SensorRange,200); F(DarkSenseRange,200); F(WrmScanRange,100);
    F(EModExtraFighterBays,0); F(EModEngineShieldBonusRate,0); F(EModPlanetaryTorpsPerTube,0);
    DamageLevelForChunnelFail:=100; MinimumChunnelDistance:=100; AllowAlliedChunneling:=Yes;
    IsESBonus:=No; ESBonus:=0;          { PHost: AllowEngineShieldBonus = No, EngineShieldBonusRate = 0 }
    Ph73Set:=[];
  end;

procedure PHostFinal73;
  begin
    if not (Ph73DSR in Ph73Set) then DarkSenseRange:=SensorRange;
    if not (Ph73MSR in Ph73Set) then pDetectMineRange:=SensorRange;
    if not (Ph73WMD in Ph73Set) then pWebMineDecayRate:=pMineDecayRate;
    if not (Ph73CTW in Ph73Set) then CloakedMineTravelSafeWarp:=MineTravelSafeWarp;
    if not (Ph73WTW in Ph73Set) then WebMineTravelSafeWarp:=MineTravelSafeWarp;
    DetectMineRange:=PlOwn(pDetectMineRange); HissEffect:=Max(0,Min(PlOwn(pHissEffect),255));
    SweepRate:=PlOwn(pSweepRate); WebSweepRate:=PlOwn(pWebSweepRate);
    ESBonus:=Max(0,Min(PlOwn(pESBonus),255)); MaxIncome:=PlOwn(pMaxIncome);
    CloakFuelBurn:=PlOwn(pCloakFuelBurn); MineHitOdds:=PlOwn(pMineHitOdds);
    WebMineHitOdds:=PlOwn(pWebMineHitOdds); MineHitOddsWhenCloakedX10:=PlOwn(pMineHitOddsWhenCloakedX10);
    MineDecayRate:=PlOwn(pMineDecayRate); WebMineDecayRate:=PlOwn(pWebMineDecayRate);
    RecycleRate:=PlOwn(pRecycleRate); ClimateDeathRate:=PlOwn(pClimateDeathRate);
    SweepRange:=PlOwn(pSweepRange); WebSweepRange:=PlOwn(pWebSweepRange);
    StructureDecay:=PlOwn(pStructureDecay);
  end;

function PHostKey73 (line:string) : boolean;
  var   key,s,s1 : string;
        i       : int;
  function YN (t:string) : boolean;
    begin
      Trim(t); Upper(t);
      YN:=(t='YES') or (t='ON') or (t='TRUE') or (t='1');
    end;
  procedure GA (var a:IArr11);          { per player, fewer values repeat the last }
    var i : byte;
    begin
      for i:=1 to 11 do
      begin
        Parse(s,s1,',');
        if (Length(s1)=0) and (i>1) then a[i]:=a[i-1] else a[i]:=Value(s1);
      end;
    end;
  procedure GB (var a:IArr11);          { per player Yes/No -> 1/0 }
    var i : byte;
    begin
      for i:=1 to 11 do
      begin
        Parse(s,s1,',');
        if (Length(s1)=0) and (i>1) then a[i]:=a[i-1] else a[i]:=IIF(YN(s1),1,0);
      end;
    end;
  begin
    PHostKey73:=No;
    i:=Pos('=',line); if i=0 then Exit;
    key:=Copy(line,1,i-1); Trim(key); Upper(key);
    s:=Copy(line,i+1,255);
    i:=Pos('#',s); if i<>0 then s:=Copy(s,1,i-1);
    Trim(s);
    PHostKey73:=Yes;
    if      key='MINESCANRANGE'      then begin GA(pDetectMineRange); DetectMineRange:=PlOwn(pDetectMineRange); Include(Ph73Set,Ph73MSR) end
    else if key='HISSEFFECTRATE'     then begin GA(pHissEffect); HissEffect:=Max(0,Min(PlOwn(pHissEffect),255)) end
    else if key='MINESWEEPRATE'      then begin GA(pSweepRate); SweepRate:=PlOwn(pSweepRate) end
    else if key='WEBMINESWEEPRATE'   then begin GA(pWebSweepRate); WebSweepRate:=PlOwn(pWebSweepRate) end
    else if key='ENGINESHIELDBONUSRATE' then begin GA(pESBonus); ESBonus:=Max(0,Min(PlOwn(pESBonus),255)) end
    else if key='MAXPLANETARYINCOME' then begin GA(pMaxIncome); MaxIncome:=PlOwn(pMaxIncome) end
    else if key='CLOAKFUELBURN'      then begin GA(pCloakFuelBurn); CloakFuelBurn:=PlOwn(pCloakFuelBurn) end
    else if key='MINEHITODDS'        then begin GA(pMineHitOdds); MineHitOdds:=PlOwn(pMineHitOdds) end
    else if key='WEBMINEHITODDS'     then begin GA(pWebMineHitOdds); WebMineHitOdds:=PlOwn(pWebMineHitOdds) end
    else if key='MINEHITODDSWHENCLOAKEDX10' then begin GA(pMineHitOddsWhenCloakedX10); MineHitOddsWhenCloakedX10:=PlOwn(pMineHitOddsWhenCloakedX10) end
    else if key='MINEDECAYRATE'      then begin GA(pMineDecayRate); MineDecayRate:=PlOwn(pMineDecayRate) end
    else if key='WEBMINEDECAYRATE'   then begin GA(pWebMineDecayRate); WebMineDecayRate:=PlOwn(pWebMineDecayRate); Include(Ph73Set,Ph73WMD) end
    else if key='RECYCLERATE'        then begin GA(pRecycleRate); RecycleRate:=PlOwn(pRecycleRate) end
    else if key='CLIMATEDEATHRATE'   then begin GA(pClimateDeathRate); ClimateDeathRate:=PlOwn(pClimateDeathRate) end
    else if key='MINESWEEPRANGE'     then begin GA(pSweepRange); SweepRange:=PlOwn(pSweepRange) end
    else if key='WEBMINESWEEPRANGE'  then begin GA(pWebSweepRange); WebSweepRange:=PlOwn(pWebSweepRange) end
    else if key='STRUCTUREDECAYPERTURN' then begin GA(pStructureDecay); StructureDecay:=PlOwn(pStructureDecay) end
    else if key='ALLOWPLANETATTACKS' then AllowPlanetAttacks:=YN(s)
    else if key='PLANETSATTACKKLINGONS' then PlanetsAttackKlingons:=YN(s)
    else if key='PLANETSATTACKREBELS' then PlanetsAttackRebels:=YN(s)
    else if key='ALLOWESBONUSAGAINSTPLANETS' then AllowESBonusAgainstPlanets:=YN(s)
    else if key='ALLOWREGISTEREDFUNCTIONS' then AllowRegisteredFunctions:=YN(s)
    else if key='USEBASETORPSINCOMBAT' then GB(UseBaseTorpsInCombat)
    else if key='PLANETARYTORPSPERTUBE' then GA(PlanetaryTorpsPerTube)
    else if key='EXTRAFIGHTERBAYS'   then GA(ExtraFighterBays)
    else if key='FUELUSAGEPERFIGHTFOR100KT' then GA(FuelUsagePerFightFor100KT)
    else if key='FUELUSAGEPERTURNFOR100KT'  then GA(FuelUsagePerTurnFor100KT)
    else if key='MINEODDSWARPBONUSX100'      then GA(MineOddsWarpBonusX100)
    else if key='CLOAKMINEODDSWARPBONUSX100' then GA(CloakMineOddsWarpBonusX100)
    else if key='WEBMINEODDSWARPBONUSX100'   then GA(WebMineOddsWarpBonusX100)
    else if key='MINETRAVELSAFEWARP'         then GA(MineTravelSafeWarp)
    else if key='CLOAKEDMINETRAVELSAFEWARP'  then begin GA(CloakedMineTravelSafeWarp); Include(Ph73Set,Ph73CTW) end
    else if key='WEBMINETRAVELSAFEWARP'      then begin GA(WebMineTravelSafeWarp); Include(Ph73Set,Ph73WTW) end
    else if key='SCANRANGE'          then GA(ScanRange)
    else if key='SENSORRANGE'        then GA(SensorRange)
    else if key='DARKSENSERANGE'     then begin GA(DarkSenseRange); Include(Ph73Set,Ph73DSR) end
    else if key='WRMSCANRANGE'       then GA(WrmScanRange)
    else if key='EMODEXTRAFIGHTERBAYS'      then GA(EModExtraFighterBays)
    else if key='EMODENGINESHIELDBONUSRATE' then GA(EModEngineShieldBonusRate)
    else if key='EMODPLANETARYTORPSPERTUBE' then GA(EModPlanetaryTorpsPerTube)
    else PHostKey73:=No;
  end;

function ReadConfigFile (fnm:str79; sec:cfgSec) : boolean;
  var   f       : text;
""", s)
s = lit(f, "      if ExtFeatReadConfigFileHook( s, sec ) then Continue;\n",
           "      if (sec=sPHOST) and PHOST and not Addon.NU and PHostKey73(s) then Continue;   {4.1.73: PHost keys per player}\n"
           "      if ExtFeatReadConfigFileHook( s, sec ) then Continue;\n", s)
s = lit(f, "    if PHOST then PHOSTget:=PHOSTget or byte(not ReadConfigFile(addir+PCONFIG_SRC,sPHOST))\n",
           "    if PHOST and not Addon.NU then PHostDefaults73;   {4.1.73: PHost defaults, pconfig.src overrides them}\n"
           "    if PHOST then PHOSTget:=PHOSTget or byte(not ReadConfigFile(addir+PCONFIG_SRC,sPHOST))\n", s)
s = lit(f, "    if not IsESBonus then ESBonus:=0;\n",
           "    if PHOST and not Addon.NU then PHostFinal73;      {4.1.73: dependant defaults, own player's values}\n"
           "    if not IsESBonus then ESBonus:=0;\n", s)
save(f, s)

# ---------------------------------------------------------------- vcs.pas: PHost unit setup
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "procedure WriteAtt;\n", r"""
{ ===========================================================================
  4.1.73 (a2): PHost combat simulator (PHost games, not planets.nu).  The
  units are set up with the PHost rules before PVCRALG fights.  Derived from
  PCC2ng game/sim/run.cpp (packPlanet, applyShipModificators, unpackPlanet,
  plimit, getDamageTech), (C) Stefan Reuther & contributors, used under the
  PCC II License Terms (see LICENSE-PCC2.txt); VPA64 changes: the VPA unit
  record (v[]), the race classes of the simulator, the Fed shield bonus shown
  after the fight (as planets.nu), base torpedoes kept as their value in mc.
  =========================================================================== }
const PhSimLvl  : array [LRType] of byte = (0,0);   { experience level of each unit (input, 0 = none) }
      PhPlnTT   : int = 1;          { planet: torpedo tech of the base }
      PhPlnBTC  : longint = 0;      { planet: torpedoes stored at the base, their value in mc }
      PhTorpT   : int = 0;          { planet: torpedo type of the last fight }
      PhTorps0  : int = 0;          { planet: torpedoes at the start of the last fight }
      PhTorps1  : int = 0;          { and after it }

function PhOn : boolean;
  begin
    PhOn:=PHOST and not Addon.NU;
  end;

function PhRound (x:double) : longint;     { roundToInt of PCC2ng: halves away from zero }
  begin
    if x<0 then PhRound:=-Trunc(-x+0.5) else PhRound:=Trunc(x+0.5);
  end;

function PhPl (lr:LRType) : int;           { the player whose options apply (as SimOwner of TCombat) }
  var p,rc : int;
  function RC0 (p:int) : int;
    begin if Race[p] in [1,2,5] then RC0:=Race[p] else RC0:=3; end;
  begin
    rc:=v[lr].owner; if not (rc in [1,2,5]) then rc:=3;
    if (PvcrSimPlayer[lr]>=1) and (PvcrSimPlayer[lr]<=11) and (RC0(PvcrSimPlayer[lr])=rc) then
      begin PhPl:=PvcrSimPlayer[lr]; Exit end;
    PhPl:=1;
    for p:=11 downto 1 do if RC0(p)=rc then PhPl:=p;
  end;

function PhLvlOn : boolean;                { the game has experience levels (PHost 4) }
  begin
    PhLvlOn:=PhOn and (NumExperienceLevels>0) and (PHOSTver>='4');
  end;

function PhLvl (lr:LRType) : int;
  begin
    if PhLvlOn then PhLvl:=Min(PhSimLvl[lr],Min(NumExperienceLevels,10)) else PhLvl:=0;
  end;

function PhEMod (const a:IArr11; lvl:int) : int;
  begin
    if (lvl>=1) and (lvl<=10) then PhEMod:=a[lvl] else PhEMod:=0;
  end;

function PhESB (lr:LRType; pln:boolean) : longint;   { engine shield bonus in % }
  var b : longint;
  begin
    b:=0;
    if IsESBonus and ((not pln) or AllowESBonusAgainstPlanets) then b:=pESBonus[PhPl(lr)];
    PhESB:=b+PhEMod(EModEngineShieldBonusRate,PhLvl(lr));
  end;

function PhDamTech (tech,dmg:int) : int;   { getDamageTech: tech the damaged base can use }
  var m : int;
  begin
    m:=(100-dmg) div 10;
    if tech>m then tech:=m;
    if tech<=0 then tech:=1;
    PhDamTech:=tech;
  end;

function PhPlnTorpType : int;              { torpedo type of the planet (PlanetsHaveTubes) }
  var ed,t : longint;
  begin
    ed:=longint(v[Right].shpw)*(100-Max(0,Min(v[Right].dam,100))) div 100;
    t:=PhRound(Sqrt(ed/2.0));
    if (v[Right].crew<>0) and (PhDamTech(PhPlnTT,v[Right].Tl)>t) then t:=PhDamTech(PhPlnTT,v[Right].Tl);
    if t>10 then t:=10;
    if t<0 then t:=0;
    PhPlnTorpType:=t;
  end;

{ the units of d as PHost sets them up (after the THost setup of StartCombat
  and DoSimFights, which this replaces) }
procedure PhUnits (pln:boolean);
  var lr        : LRType;
      pl,lvl,lim,bonus,h,dm,bdef,bftr,tt,tubes : int;
      ed,ebd,t,n : longint;
      armed,fed,base : boolean;
  begin
    for lr:=Left to Right do
    if not (pln and (lr=Right)) then
    with d.dd[lr] do
    begin
      pl:=PhPl(lr); lvl:=PhLvl(lr); h:=v[lr].hull;
      armed:=(v[lr].weaps>0) or (v[lr].bays>0) or (v[lr].launs>0);
      fed:=(race=1) and (VCSet and 1=0);
      dam:=v[lr].dam; crew:=v[lr].crew;
      wl:=v[lr].Wl; weaps:=v[lr].weaps; bays:=v[lr].bays;
      tl:=v[lr].Tl; launs:=v[lr].launs; tfn:=v[lr].TFn;
      d.shpw[lr]:=v[lr].shpw;                           { engine shield bonus }
      t:=PhESB(lr,pln);
      if (t<>0) and (v[lr].El in [1..9]) then inc(d.shpw[lr],t*Engines[v[lr].El].cost div 100);
      if fed then inc(d.shpw[lr],50);                   { Fed: +50 kt, shields +25 after the fight }
      d.shld[lr]:=Max(0,Min(v[lr].shld,100-dam));
      if not armed then d.shld[lr]:=0;                  { freighters have no shields }
      bonus:=ExtraFighterBays[pl]+PhEMod(EModExtraFighterBays,lvl);
      if bays<>0 then inc(bays,bonus);
      if not fed then                                   { damage limits, Lizards 150 % }
      begin
        lim:=IIF(race=2,150,100);
        launs:=Min(launs,Hulls[h].launchers-longint(Hulls[h].launchers)*dam div lim);
        bays:=Min(bays,(Hulls[h].bays+bonus)-longint(Hulls[h].bays+bonus)*dam div lim);
        weaps:=Min(weaps,Hulls[h].weapons-longint(Hulls[h].weapons)*dam div lim);
      end;
      weaps:=Max(0,weaps); bays:=Max(0,bays); launs:=Max(0,launs);
      if launs=0 then tl:=0;
      if (launs=0) and (bays=0) then tfn:=0;
      if weaps=0 then wl:=0;
      if lvl>0 then weaps:=weaps or (lvl shl 8);        { PVCRALG: the level in the high byte }
    end;
    if pln then
    with d.dd[Right] do
    begin
      pl:=PhPl(Right); lvl:=PhLvl(Right);
      dm:=Max(0,Min(v[Right].dam,100));                  { planet damage }
      base:=v[Right].crew<>0;
      if base then begin bdef:=v[Right].launs; bftr:=v[Right].TFn end else begin bdef:=0; bftr:=0 end;
      ed:=longint(v[Right].shpw)*(100-dm) div 100;
      ebd:=(longint(v[Right].shpw)+bdef)*(100-dm) div 100;
      id:=0; crew:=0; dam:=dm;
      tfn:=PhRound(Sqrt(ed))+bftr;
      wl:=PhRound(Sqrt(ed/2.0));
      if base and (PhDamTech(v[Right].Wl,v[Right].Tl)>wl) then wl:=PhDamTech(v[Right].Wl,v[Right].Tl);
      if wl<1 then wl:=1;
      if wl>10 then wl:=10;
      t:=PhRound(Sqrt(ebd/3.0));
      if t>IIF(AllowAlternativeCombat,20,10) then t:=IIF(AllowAlternativeCombat,20,10);
      weaps:=t or (lvl shl 8);
      bays:=tfn-bftr;
      if base then inc(bays,5);
      tl:=0; launs:=0;
      d.shpw[Right]:=100+ed+longint(bdef)*(100-dm) div 100;
      d.shld[Right]:=v[Right].shld;
      PhTorpT:=0; PhTorps0:=0; PhTorps1:=0;
      if CombatCfg.PlanetsHaveTubes then
      begin
        tt:=PhPlnTorpType;
        tubes:=Min(PhRound(Sqrt(ebd/4.0)),20);
        n:=longint(PlanetaryTorpsPerTube[pl]+PhEMod(EModPlanetaryTorpsPerTube,lvl))*tubes;
        if (UseBaseTorpsInCombat[pl]<>0) and (tt>0) and (Torps[tt].cost>0) then
          inc(n,PhPlnBTC div Torps[tt].cost);
        if n>255 then n:=255;
        if n<0 then n:=0;
        if (tt>0) and (tubes>0) then
        begin
          tl:=tt;
          launs:=smallint(word(tubes or (n shl 8)));   { PVCRALG: tubes low byte, torpedoes high byte }
          PhTorpT:=tt; PhTorps0:=n; PhTorps1:=n;
        end;
      end;
      bfn:=tfn;
    end;
  end;

{ after the fight: the Fed shield bonus (PHost: +25 % after each fight), the
  torpedoes the planet has left }
procedure PhAfterFight (pln:boolean);
  var lr : LRType;
  begin
    if pln and (PhTorps0>0) then PhTorps1:=VcrObjInfo(vsRight).numTorps;
    if VCSet and 1=0 then
      for lr:=Left to Right do
        if ((lr=Left) or not pln) and (d.dd[lr].race=1) and (d.dd[lr].crew>0) and (d.dd[lr].dam<100) and
           not (d.dd[lr].pic in [ExplPic,SurrPic]) then
          d.shld[lr]:=Min(d.shld[lr]+25,Max(0,100-d.dd[lr].dam));
  end;

{ R (take the result) for a PHost planet: unpackPlanet of PCC2ng }
procedure PhPlanetResult;
  var nb : longint;
  begin
    v[Right].dam:=Max(0,Min(d.dd[Right].dam,100));
    if v[Right].crew<>0 then
    begin
      nb:=longint(v[Right].TFn)-(bfn-d.dd[Right].tfn);  { fighters lost: first those of the base }
      if nb<0 then begin v[Right].shpw:=Max(0,v[Right].shpw+nb); v[Right].TFn:=0 end
              else v[Right].TFn:=nb;
      if (PhTorpT>0) and (PhTorps1<PhTorps0) and (UseBaseTorpsInCombat[PhPl(Right)]<>0) then
        PhPlnBTC:=Max(0,PhPlnBTC-longint(PhTorps0-PhTorps1)*Torps[PhTorpT].cost);
    end;
  end;

{ the result lines of a PHost planet }
procedure PhWritePlanet;
  var nb,df : longint;
  begin
    nb:=longint(v[Right].TFn)-(bfn-d.dd[Right].tfn);
    df:=v[Right].shpw;
    if (v[Right].crew<>0) and (nb<0) then df:=Max(0,df+nb);
    OutTextXY(SX[Right],ResY+2*12,'Defense     : '+NStr0(df));
    if v[Right].crew<>0 then OutTextXY(SX[Right],ResY+3*12,'Fighters    : '+NStr0(Max(nb,0)));
    if PhTorps0>0 then OutTextXY(SX[Right],ResY+4*12,'Torpedoes   : '+NStr0(PhTorps1));
  end;

{ the experience level and the engine shield bonus beside the unit }
procedure PhDrawExtra (lr:LRType);
  var t : longint;
  begin
    Clear(SX[lr]+21*8,192,SX[lr]+26*8-1,199);
    if PhLvlOn then
    begin
      SetColor(White);
      OutTextXY(SX[lr]+21*8,192,'Lvl '+NStr0(PhLvl(lr)));
    end;
    if PhOn and (v[lr].hull<>0) then
    begin
      Clear(SX[lr]+16*8,120,SX[lr]+24*8-1,127);
      t:=PhESB(lr,v[Right].hull=0);
      SetColor(LightGray);
      if t<>0 then OutTextXY(SX[lr]+16*8,120,'ESB '+NStr0(t)+'%');
    end;
  end;

{ the PHost lines of the planet: damage, torpedo tech and torpedoes of the base }
procedure PhDrawPln;
  var tt : int;
  begin
    Clear(SX[Right],156,SX[Right]+24*8-1,180+7);
    SetColor(White);
    OutTextXY(SX[Right],156,'Damage      : '+NStr0(Max(0,Min(v[Right].dam,100)))+'%');
    if (v[Right].crew<>0) and CombatCfg.PlanetsHaveTubes then
    begin
      OutTextXY(SX[Right],168,' Torp. tech : '+NStr0(PhPlnTT));
      tt:=PhPlnTorpType;
      if (UseBaseTorpsInCombat[PhPl(Right)]<>0) and (tt>0) and (Torps[tt].cost>0) then
        OutTextXY(SX[Right],180,' Base torps : '+NStr0(PhPlnBTC div Torps[tt].cost)+' '+Torps[tt].name);
    end;
  end;

{ a real planet/base: the base torpedoes as their value, no damage, level 0 }
procedure PhFromBase (b:bptr);
  var i : int;
  begin
    v[Right].dam:=0;
    PhSimLvl[Right]:=0;                 {4.1.73: A3 hook - experience level of the planet, once known}
    PhPlnBTC:=0;
    if b=nil then Exit;
    PhPlnTT:=Max(1,b^.Tl);
    for i:=1 to 10 do
      if b^.TT[i]>0 then inc(PhPlnBTC,longint(b^.TT[i])*Torps[i].cost);
  end;

procedure WriteAtt;
""", s)
# NuShieldMax: in PHost the shield is at most 100 less the damage, Lizards too
s = lit(f, "    m:=100-IIF(v[lr].owner=2,Max(v[lr].dam-50,0),v[lr].dam);\n",
           "    m:=100-IIF((v[lr].owner=2) and not (PHOST and not Addon.NU),Max(v[lr].dam-50,0),v[lr].dam);   {4.1.73: PHost: 100-damage}\n", s)
# the planet keeps its damage in PHost
s = lit(f, "      v[Right].dam:=0;\t{ pln: damage is always 0 }\n",
           "      if not PhOn then v[Right].dam:=0;\t{ pln: damage is always 0 }   {4.1.73: PHost: planet damage}\n", s, 2)
# the PHost setup before the fight, the bonus after it
s = lit(f, "    if Addon.NU and NuInfo then NuRules(pln);\n    if PvcrOn then PvcrFight(Show) else {4.1.71}\n    Combat(d,Show,VCSpeed,VCSet and 8<>0,No);\n    NuCombatDefaults;\n",
           "    if PhOn then PhUnits(pln);         {4.1.73: the PHost units}\n"
           "    if Addon.NU and NuInfo then NuRules(pln);\n    if PvcrOn then PvcrFight(Show) else {4.1.71}\n    Combat(d,Show,VCSpeed,VCSet and 8<>0,No);\n    NuCombatDefaults;\n"
           "    if PhOn then PhAfterFight(pln);    {4.1.73}\n", s)
s = lit(f, "      if Addon.NU and NuInfo then NuRules(pln);\n      if PvcrOn then                    {4.1.71: PHost: the fights spread over the PHost seeds}\n",
           "      if PhOn then PhUnits(pln);       {4.1.73: the PHost units}\n"
           "      if Addon.NU and NuInfo then NuRules(pln);\n      if PvcrOn then                    {4.1.71: PHost: the fights spread over the PHost seeds}\n", s)
# R: the result of a PHost planet
s = lit(f, "\telse begin\n\t  v[Right].shpw:=Max(v[Right].shpw-Round(v[Right].shpw*dam/100)-Max(bfn-tfn-v[Right].TFn,0),0);\n",
           "\telse if PhOn then PhPlanetResult   {4.1.73}\n\telse begin\n\t  v[Right].shpw:=Max(v[Right].shpw-Round(v[Right].shpw*dam/100)-Max(bfn-tfn-v[Right].TFn,0),0);\n", s)
s = lit(f, "      else begin\n\tStr(Max(v[Right].shpw-Round(v[Right].shpw*dam/100)-Max(bfn-tfn-v[Right].TFn,0),0),s);\n",
           "      else if PhOn then PhWritePlanet   {4.1.73}\n      else begin\n\tStr(Max(v[Right].shpw-Round(v[Right].shpw*dam/100)-Max(bfn-tfn-v[Right].TFn,0),0),s);\n", s)
# drawing: level, ESB, the PHost planet lines
s = lit(f, "      OutTextXY(SX[lr],192,'Owning race : '+RName[owner]);\n      DrawPicture(lr);\n",
           "      OutTextXY(SX[lr],192,'Owning race : '+RName[owner]);\n      PhDrawExtra(lr);                  {4.1.73}\n      DrawPicture(lr);\n", s)
s = lit(f, "      OutTextXY(SX[Right],192,'Owning race : '+RName[owner]);\n      if crew=0 then pic:=RFPlan[Random(12)+1]\n",
           "      OutTextXY(SX[Right],192,'Owning race : '+RName[owner]);\n"
           "      if PhOn then begin PhDrawPln; PhDrawExtra(Right) end;   {4.1.73}\n"
           "      if crew=0 then pic:=RFPlan[Random(12)+1]\n", s)
# editing the PHost planet lines (9 damage, 10 torpedo tech, 11 base torpedoes)
s = lit(f, "procedure ModPln (n:byte);\n", r"""procedure PhModPln (n:byte);             {4.1.73: the PHost lines of the planet}
  var s : str20; a,k,tt,x1,y : int;
  begin
    x1:=SX[Right]+14*8;
    case n of
      9 : begin
            y:=156; Clear(x1,y,x1+4*8-1,y+7);
            s:=GetStr(x1,y,3); Val(s,k,a);
            if (k>0) or ((k=0) and (s[1]='0')) then v[Right].dam:=Max(0,Min(k,100));
          end;
      10: if (v[Right].crew<>0) and CombatCfg.PlanetsHaveTubes then
            if (ch=ord('-')) and (PhPlnTT>1) then dec(PhPlnTT)
            else if (ch=ord('+')) and (PhPlnTT<10) then inc(PhPlnTT);
      11: if (v[Right].crew<>0) and CombatCfg.PlanetsHaveTubes then
          begin
            tt:=PhPlnTorpType;
            y:=180; Clear(x1,y,x1+10*8-1,y+7);
            s:=GetStr(x1,y,4); Val(s,k,a);
            if ((k>0) or ((k=0) and (s[1]='0'))) and (tt>0) then PhPlnBTC:=longint(Max(0,k))*Torps[tt].cost;
          end;
    end;
    DrawPln;
  end;

procedure ModPln (n:byte);
""", s)
s = lit(f, "  begin\n    case n of\n      0\t: begin FillShip(Right,rhull0); DrawShip(Right) end;\n",
           "  begin\n    if PhOn and (n in [9..11]) then begin PhModPln(n); Exit end;   {4.1.73}\n    case n of\n      0\t: begin FillShip(Right,rhull0); DrawShip(Right) end;\n", s)
s = lit(f, "\t\t  else if (pp in [0,1,2,3,5,6,8,12]) and (v[pn].hull=0) then\n",
           "\t\t  else if ((pp in [0,1,2,3,5,6,8,12]) or (PhOn and (pp in [9,11]))) and (v[pn].hull=0) then   {4.1.73}\n", s)
s = lit(f, "\t\t  else if (pp in [0,4,7,12]) and (v[pn].hull=0) then\n",
           "\t\t  else if ((pp in [0,4,7,12]) or (PhOn and (pp=10))) and (v[pn].hull=0) then   {4.1.73}\n", s)
# X / Shift-X: experience level of the unit; E in PHost sets the bonus of all players
s = lit(f, "\tord('r'): if result then begin GetResult; ClearResult; ClearStats end;\n",
"""\tord('x'),ord('X'): if PhLvlOn and (v[pn].name[1]<>#0) then   {4.1.73: experience level of the unit}
\t\t  begin
\t\t    if ch=ord('x') then PhSimLvl[pn]:=(PhSimLvl[pn]+1) mod (Min(NumExperienceLevels,10)+1)
\t\t    else PhSimLvl[pn]:=(PhSimLvl[pn]+Min(NumExperienceLevels,10)) mod (Min(NumExperienceLevels,10)+1);
\t\t    ClearResult; ClearStats; DrawShip(pn);
\t\t  end;
\tord('r'): if result then begin GetResult; ClearResult; ClearStats end;
""", s)
s = lit(f, "\t\t    Val(s,ESBonus,a);\n\t\t    if ESBonus>100 then ESBonus:=100;\n",
           "\t\t    Val(s,ESBonus,a);\n\t\t    if ESBonus>100 then ESBonus:=100;\n"
           "\t\t    if PhOn then begin for a:=1 to 11 do pESBonus[a]:=ESBonus; IsESBonus:=Yes; DrawShip(Left); DrawShip(Right) end;   {4.1.73}\n", s)
s = lit(f, "    if ESBonus=0 then s:='OFF' else s:=NStr(ESBonus)+'%';\n",
           "    if ESBonus=0 then s:='OFF' else s:=NStr(ESBonus)+'%';\n"
           "    if PhOn then                       {4.1.73: per player - the values of the two units}\n"
           "      if PhESB(Left,v[Right].hull=0)<>PhESB(Right,No) then s:='L/R'\n"
           "      else if PhESB(Left,v[Right].hull=0)=0 then s:='OFF' else s:=NStr(PhESB(Left,v[Right].hull=0))+'%';\n", s)
# accept a known ship/planet: level (A3 hook), base torpedoes
s = lit(f, "      PvcrSimPlayer[lr]:=owner;         {4.1.71}\n",
           "      PvcrSimPlayer[lr]:=owner;         {4.1.71}\n      PhSimLvl[lr]:=0;                  {4.1.73: A3 hook - experience level of the ship (GetShipExpLevel(ship_id))}\n", s)
s = lit(f, "\tPvcrSimPlayer[lr]:=owner;           {4.1.71}\n",
           "\tPvcrSimPlayer[lr]:=owner;           {4.1.71}\n\tPhSimLvl[lr]:=0;                    {4.1.73: A3 hook - experience level of the ship (GetShipExpLevel(ship_id))}\n", s)
s = lit(f, "\tWl:=b^.Wl;\n      end;\n    end;\n    DrawShip(Right);\n  end;\n",
           "\tWl:=b^.Wl;\n      end;\n    end;\n    PhFromBase(b);                      {4.1.73}\n    DrawShip(Right);\n  end;\n", s)
s = lit(f, "\t  Wl:=Max(1,bb^.Wl);\n\tend;\n      end;\n",
           "\t  Wl:=Max(1,bb^.Wl);\n\tend;\n      end;\n      PhFromBase(bb);                   {4.1.73}\n", s)
save(f, s)

# ---------------------------------------------------------------- tcombat.pas: the rank in the simulator
f = 'vpa/tcombat.pas'; s = load(f)
s = lit(f, "        if ((caps and 2) <> 0) and not simul then   { the simulator has no experience levels }\n",
           "        if ((caps and 2) <> 0) and ((not simul) or (((word(vcr.dd[lr].weaps) shr 8) and $FF)>0)) then   {4.1.73: the simulator has levels}\n", s)
save(f, s)

# ---------------------------------------------------------------- per player use of the options (other owners)
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "              if ((m^.web and 1=0) and (r1<=sweeprange)) then begin         {Mines?}\n                m^.units:=MaxL(0,m^.units-sweep1*SweepRate);\n",
           "              if ((m^.web and 1=0) and (r1<=PlCfg(pSweepRange,sweeprange,realshipowner(j)))) then begin   {Mines?}  {4.1.73: per player}\n"
           "                m^.units:=MaxL(0,m^.units-sweep1*PlCfg(pSweepRate,SweepRate,realshipowner(j)));\n", s)
s = lit(f, "              end else if (r1<=websweeprange) then begin                    {WEBS?}\n                m^.units:=MaxL(0,m^.units-long(sweep1*WebSweepRate));\n",
           "              end else if (r1<=PlCfg(pWebSweepRange,websweeprange,realshipowner(j))) then begin   {WEBS?}  {4.1.73: per player}\n"
           "                m^.units:=MaxL(0,m^.units-long(sweep1*PlCfg(pWebSweepRate,WebSweepRate,realshipowner(j))));\n", s)
s = lit(f, "            if (m^.web and 1=0) then m^.units:=Trunc(m^.units*(100.0-MineDecayRate)/100.0)\n            else m^.units:=Trunc(m^.units*(100.0-WebMineDecayRate)/100.0);\n",
           "            if (m^.web and 1=0) then m^.units:=Trunc(m^.units*(100.0-PlCfg(pMineDecayRate,MineDecayRate,m^.owner))/100.0)   {4.1.73: per player}\n"
           "            else m^.units:=Trunc(m^.units*(100.0-PlCfg(pWebMineDecayRate,WebMineDecayRate,m^.owner))/100.0);\n", s)
s = lit(f, "          if (m^.web and 1=0) then m^.units:=Trunc(m1^.units*(100.0-MineDecayRate)/100.0)\n          else m^.units:=Trunc(m1^.units*(100.0-WebMineDecayRate)/100.0);\n",
           "          if (m^.web and 1=0) then m^.units:=Trunc(m1^.units*(100.0-PlCfg(pMineDecayRate,MineDecayRate,m^.owner))/100.0)   {4.1.73: per player}\n"
           "          else m^.units:=Trunc(m1^.units*(100.0-PlCfg(pWebMineDecayRate,WebMineDecayRate,m^.owner))/100.0);\n", s)
# battle order list: PHost / THost rules (planets.nu: as before)
s = lit(f, "    if (ShipSortTableType = 1) then\n    for i := 1 to ShipSortTableIndex do\n    with TempShips[ShipSortTablePtr^[i].id]^ do\n",
           "    if (ShipSortTableType = 1) and not Addon.NU then   {4.1.73: battle order of PHost / THost}\n"
           "    for i := 1 to ShipSortTableIndex do\n"
           "      BattleOrderSortKey(TempShips[ShipSortTablePtr^[i].id],ShipSortTablePtr^[i],PlanetBattleOrderAt(x,y))\n"
           "    else\n"
           "    if (ShipSortTableType = 1) then\n    for i := 1 to ShipSortTableIndex do\n    with TempShips[ShipSortTablePtr^[i].id]^ do\n", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "    if (ShipSortTableType = 1) then\n    for i := 1 to ShipSortTableIndex do\n     with TTurn^.data^.ship[ShipSortTablePtr^[i].id]^ do\n",
           "    if (ShipSortTableType = 1) and not Addon.NU then   {4.1.73: battle order of PHost / THost}\n"
           "    for i := 1 to ShipSortTableIndex do\n"
           "      BattleOrderSortKey(TTurn^.data^.ship[ShipSortTablePtr^[i].id],ShipSortTablePtr^[i],PlanetBattleOrderAt(lx,ly))\n"
           "    else\n"
           "    if (ShipSortTableType = 1) then\n    for i := 1 to ShipSortTableIndex do\n     with TTurn^.data^.ship[ShipSortTablePtr^[i].id]^ do\n", s)
save(f, s)
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "      p := units * (100.0 - IIF(web and 1=0,MineDecayRate,WebMineDecayRate))/100.0;\n",
           "      p := units * (100.0 - IIF(web and 1=0,PlCfg(pMineDecayRate,MineDecayRate,owner),PlCfg(pWebMineDecayRate,WebMineDecayRate,owner)))/100.0;   {4.1.73: per player}\n", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "        _fuel:=Max(Hulls[hull].mass*CloakFuelBurn div 100,CloakFuelBurn);\n",
           "        _fuel:=Max(Hulls[hull].mass*PlCfg(pCloakFuelBurn,CloakFuelBurn,owner) div 100,PlCfg(pCloakFuelBurn,CloakFuelBurn,owner));   {4.1.73: per player}\n", s)
s = lit(f, "          if l>MaxIncome then l:=MaxIncome;\n\t\t  if ADDON.NUNS then inc(l,factories);\n",
           "          if l>PlCfg(pMaxIncome,MaxIncome,owner) then l:=PlCfg(pMaxIncome,MaxIncome,owner);   {4.1.73: per player}\n\t\t  if ADDON.NUNS then inc(l,factories);\n", s)
save(f, s)
