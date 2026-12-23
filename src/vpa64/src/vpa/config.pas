{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{$I switches.inc}
Unit    Config;         { INI maintenance unit }

{       Format:
                        ; This is a comment. Next line is empty. Ignored.

                        [Section1]
                        ; unknown sections are ignored

                        [Section2]
                        ; some keys have a value assigned
                        key1=AAA
                        ; some keys don't have any value. ignored.
                        key2
}

Interface

uses TPCompat,    StrF,AuxF;

const   PCONFIG_SRC     : array [1..11] of char = 'PCONFIG.SRC';
var     VPADATA_INI     : string[24]; {4.0a5: was 12}
        VPACLR_INI      : string[24];
const   HConfChg        : boolean = No;
        OptimizeFuel    : boolean = No;
        AutoAdjustWarp  : boolean = No;

type    cfgSec  = (sColor,sMarkers,sInterface,sSystem,sConfig,sPHOST,sRace,sData,sMap,sFreeCISReg,sUnknown);
                   { colors MUST be the first, UNKNOWN - the last }

procedure ReadConfig1;
procedure ReadConfig2 (RWMode:boolean);
function  ReadConfigFile (fnm:str79; sec:cfgSec) : boolean;
procedure WriteHConfig;
procedure WriteDConfig;
procedure InitHullFunc;

{$ifdef VPAMM}
const mo_DisableLFB = 1;
      mo_DisableVesaPal = 2;

const MainOptions : LONGINT = mo_DisableLFB;

const ModeLine:array[1..8] of integer = (
            832,           { htotal }
            696,           { hsync start }
            752,           { hsync end }
            509,           { vtotal }
            481,           { vsync start }
            484,           { vsync end }
            3,             { flags }
            69             { refresh rate }
      );
      UseModeline : boolean = false;
{$endif}

Implementation

uses    UtilExt, {4.1.73: A3}
        Screen,ptcgraph,VPAData,Messages,VPAInit,RST_TRN,ExtFeat,PVCRALG {4.1.71}
{$IFDEF VPACC},
        Hullfunc
{$ENDIF};

const   VPA_INI         : array [1..9] of char = 'VPA64.INI'; {4.0a5}
        HCONFIG_INI     : array [1..11] of char = 'HCONFIG.INI';
        RACES_INI       : array [1..9] of char = 'RACES.INI';

const   SecNames: array [1..101] of char =
      'COLORS MARKERS INTERFACE SYSTEM HCONFIG PHOST RACES DATA MAP MAP  ';

type    cfgKey  = (
  kcPInfo,kcOPInfo,kcBInfo,kcSInfo,kcIInfo,kcWInfo,kcUInfo,kcmPNeut,
  kcmIWeak,kcmIMod,kcmIDang,kcmWorm,
  kcmRoute,kcmTow,kcmTrace,kcmDist,
  kcMsg,kcMsgHL1,kcMsgHL2,kcMsgHL3,
  kcProfile,
  kcRace1,kcRace2,kcRace3,kcRace4,kcRace5,kcRace6,
  kcRace7,kcRace8,kcRace9,kcRace10,kcRace11,

  kiAutoScroll,kiStickyMouse,kiLargePlanets,kiPlanetNames,kiSmallFont,kiScreenSaverTime,
  kiKeepWayPoints,kiAutoUseGravity,kiDullMissions,kiDullMessages,
  kiDeleteRST,kiScrambleShipNames,

  kHelpFile,kResFile,kBadVideoOrMouse,

  kIsMines,kAlchemy,kColFB,kRobFB,kRGA,kSuperRefit,
  kDetectMine,kHissEffect,kWebMines,kSweepRate,kWebSweepRate,kESBonus,
  kFedCrew,kGravity,kMaxIncome,kCloakFB,kCloning,kGambling,kChunnel,
  kTerraformers,kCPDamage,kOneEngTow,kHyperDrive,kNoFuelMove,
  kGloryDevice,kAntiCloak,kAssault,kAdvRef,kBioScan,kRamScoop,
  kTax1,kTax2,kTax3,kTax4,kTax5,kTax6,kTax7,kTax8,kTax9,kTax10,kTax11,
  kMin1,kMin2,kMin3,kMin4,kMin5,kMin6,kMin7,kMin8,kMin9,kMin10,kMin11,

  kRace1,kRace2,kRace3,kRace4,kRace5,kRace6,kRace7,kRace8,kRace9,kRace10,kRace11,

  kAcceptData0,kAcceptData1,kAcceptData2,kAcceptData3,kAcceptData4,kAcceptData5,
  kAcceptData6,kAcceptData7,kAcceptData8,kAcceptData9,kAcceptData10,kAcceptData11,

  kpIsMines,kpAlchemy,kpColFB,kpRobFB,kpRGA,kpSuperRefit,
  kpMineScanRange,kpHissEffect,kpWebMines,kpSweepRate,
  kpIsESBonus,kpESBonus,kpFedCrew,kpGravity,kpGravityRange,kpRoundWells,
  kpMaxIncome,kpTaxRates,kpMinRates,kpPlayerRace,
  kpCloakFB,kpCloning,kpCloneCost,kpWormholes,kpWormPower,
  kpGambling,kpChunnel,kpTerraformers,kpCPDamage,kpOneEngTow,kpNoFuelMove,
  kpHyperDrive,kpHYPGravity,kpGloryDevice,kpAntiCloak,kpAssault,kpAdvRef,
  kpBioScan,kpRamScoop,kpTrueHullByRace,kpScoringMethod,
  kpAccurateFuelModel,

  kmSize,kmWrap,kmExplMap,

  kgMasks,
  kgNone,kgFlag,kgCircle,kgCross,kgSquare,kgRhombe,
  kgPoint,kgRCircle,kgLine,kgDLine,kgGrave,kgCactus,
  kgFlag1,kgFlag2,kgFlag3,kgArrow1,kgArrow2,kgArrow3,
  kgArrow4,kgArrow5,kgArrow6,kgArrow7,kgArrow8,kgNe,
  kgTr,kgDu,kgMo,kgSkull,

  kpNativeTaxRate, kpColonistTaxRate, kpMineHitDamageFor100KT,
  kpWebHitDamageFor100KT, kpUnitsPerTorpRate, kpMaxShipsHissing,
  kpMineHitOdds, kpWebMineHitOdds, kpMineHitOddsWhenCloakedX10,
  kpWebSweepRate, kpMineDecayRate, kpWebMineDecayRate,
  kpWrmTravelDistDivisor, kpWrmTravelWarpSpeed, kpWrmTravelCloaked,

  kiShowFinalHappy, kiAltWormholes,

  kpEnableGive, kpEnableRemote, kpAllowExtendedMissions, kpExtMissionsStartAt,
  kpFreeFighters, kpProductionRate, kpRecycleRate,
  kpDamageLevelForChunnelFail, kpMinimumChunnelDistance, kpAllowAlliedChunneling,
  kpExperienceLevelNames,

  kFont,

  kpGroundKillFactor, kpGroundDefenseFactor, kpMaxColTempSlope, kpClimateLimitsPopulation,
  kpClimateDeathRate, kpCrystalsLikeDesert, kpCrystalSinTemp, kpSweepRange, kpWebSweepRange,
  kpFighterSweepRange, kpFighterSweepRate, kpAllowColoniesSweepWebs,

  kAssimilationRate, kCrystalDesertAdvantage, kClimateLimitsPopulation,
  kEatSupplies, kStructureDecay, kSweepRange, kWebSweepRange, kMineDecay, kWebDecay, 

  kiShowMaxPop, kiShowCombatStrength,

  kpCrystalSinTempBehavior, kpNativeClimateDeathRate, kpRaceGrowthRate,
  kpStructureDecay, kpAllowAlternativeCombat,

  kiShowMineTrack,

  kpNumExperienceLevels,

  kpStarbaseCost, kpBaseFighterCost, kpFreeFighterCost, kpShipFighterCost,
  kpMaximumFightersOnBase, kpMaximumDefenseOnBase, kiOptimizeFuel, kiAutoAdjustWarp,
  kpAllowWraparoundMap, kpWraparoundRectangle,
  kFF1, kFF2, kFF3, kFF4, kFF5, kFF6, kFF7, kFF8, kFF9, kFF10, kFF11,
  kVPAExtra, kEPShipAging, kEPShipAlchemy100KT, kEPShipChunnel, kEPShipHyperjump,
  kEPShipMovement100LY, kEPTrainingScale, kEPAcademyScale, kEPShipBuild10Fighters,
  kEPShipBuild1000TorpUnits,
  kUnknown
);      { UNKNOWN must be the last }

const   ConfKey1= kIsMines;
        ConfKey2= kUnknown;
        DataKey1= kAcceptData0;
        DataKey2= kAcceptData11;
        KeyNames: array [1..38,1..100] of char = (
              'PLANETINFO OLDPLANETINFO BASEINFO SHIPINFO STORMINFO WORMINFO UFOINFO NEUTRALPLANET WEAKSTORM MODERA',
              'TESTORM DANGEROUSSTORM WORMHOLE FLYPATH TOWPATH TRACE DISTLINE MESSAGE HIGHLIGHT/ HIGHLIGHT_ HIGHLIG',
              'HT* PROFILE RACECOLOR1 RACECOLOR2 RACECOLOR3 RACECOLOR4 RACECOLOR5 RACECOLOR6 RACECOLOR7 RACECOLOR8 ',
              'RACECOLOR9 RACECOLOR10 RACECOLOR11 AUTOSCROLL STICKYMOUSE LARGEPLANETS PLANETNAMES SMALLFONT SCREENS',
              'AVERTIME KEEPWAYPOINTS AUTOUSEGRAVITY DULLMISSIONS DULLMESSAGES DELETERST SCRAMBLESHIPNAMES HELPFILE',
              ' RESOURCEFILE BADVIDEOORMOUSE MINES ALCHEMY COLONIALFBUILD ROBOTICFBUILD RGA SUPERREFIT DETECTMINERA',
              'NGE HISSEFFECT WEBMINES SWEEPRATE WEBSWEEPRATE ESBONUS FEDCREWBONUS GRAVITYWELLS MAXINCOME CLOAKFUEL',
              ' CLONING GAMBLING CHUNNEL TERRAFORMERS CLOAKPREVENTDAMAGE ONEENGINETOW HYPERDRIVE NOFUELMOVE GLORYDE',
              'VICE ANTI-CLOAK IMPERIALASSAULT ADVREFINERY BIOSCANNERS RAMSCOOP TAXRATE1 TAXRATE2 TAXRATE3 TAXRATE4',
              ' TAXRATE5 TAXRATE6 TAXRATE7 TAXRATE8 TAXRATE9 TAXRATE10 TAXRATE11 MININGRATE1 MININGRATE2 MININGRATE',
              '3 MININGRATE4 MININGRATE5 MININGRATE6 MININGRATE7 MININGRATE8 MININGRATE9 MININGRATE10 MININGRATE11 ',
              'PLAYERRACE1 PLAYERRACE2 PLAYERRACE3 PLAYERRACE4 PLAYERRACE5 PLAYERRACE6 PLAYERRACE7 PLAYERRACE8 PLAY',
              'ERRACE9 PLAYERRACE10 PLAYERRACE11 ACCEPTDATA0 ACCEPTDATA1 ACCEPTDATA2 ACCEPTDATA3 ACCEPTDATA4 ACCEPT',
              'DATA5 ACCEPTDATA6 ACCEPTDATA7 ACCEPTDATA8 ACCEPTDATA9 ACCEPTDATA10 ACCEPTDATA11 ALLOWMINEFIELDS ALLO',
              'WALCHEMY COLONIESBUILDFIGHTERS ROBOTSBUILDFIGHTERS ALLOWREBELGROUNDATTACK ALLOWSUPERREFIT MINESCANRA',
              'NGE HISSEFFECTRATE ALLOWWEBMINES MINESWEEPRATE ALLOWENGINESHIELDBONUS ENGINESHIELDBONUSRATE ALLOWFED',
              'COMBATBONUS ALLOWGRAVITYWELLS GRAVITYWELLRANGE ROUNDGRAVITYWELLS MAXPLANETARYINCOME RACETAXRATE RACE',
              'MININGRATE PLAYERRACE CLOAKFUELBURN ALLOWSHIPCLONING SHIPCLONECOSTRATE ALLOWWORMHOLES WRMENTRYPOWERX',
              '100 ALLOWGAMBLINGSHIPS ALLOWCHUNNELING ALLOWSCIENCEMISSIONS DAMAGELEVELFORCLOAKFAIL ALLOWONEENGINETO',
              'WING ALLOWNOFUELMOVEMENT ALLOWHYPERWARPS ALLOWHYPERJUMPGRAVWELLS ALLOWGLORYDEVICE ALLOWANTICLOAKSHIP',
              'S ALLOWIMPERIALASSAULT ALLOWADVANCEDREFINERY ALLOWBIOSCANNERS RAMSCOOPFUELPERLY MAPTRUEHULLBYPLAYERR',
              'ACE SCORINGMETHOD USEACCURATEFUELMODEL SIZE WRAP EXPLORE MASKS MARKNONE FLAG CIRCLE CROSS SQUARE RHO',
              'MBE POINT RCIRCLE LINE DLINE GRAVE CACTUS FLAG1 FLAG2 FLAG3 ARROW1 ARROW2 ARROW3 ARROW4 ARROW5 ARROW',
              '6 ARROW7 ARROW8 NE TR DU MO SKULL NATIVETAXRATE COLONISTTAXRATE MINEHITDAMAGEFOR100KT WEBHITDAMAGEFO',
              'R100KT UNITSPERTORPRATE MAXSHIPSHISSING MINEHITODDS WEBMINEHITODDS MINEHITODDSWHENCLOAKEDX10 WEBMINE',
              'SWEEPRATE MINEDECAYRATE WEBMINEDECAYRATE WRMTRAVELDISTDIVISOR WRMTRAVELWARPSPEED WRMTRAVELCLOAKED SH',
              'OWFINALHAPPY ALTWORMHOLES CPENABLEGIVE CPENABLEREMOTE ALLOWEXTENDEDMISSIONS EXTMISSIONSSTARTAT FREEF',
              'IGHTERS PRODUCTIONRATE RECYCLERATE DAMAGELEVELFORCHUNNELFAIL MINIMUMCHUNNELDISTANCE ALLOWALLIEDCHUNN',
              'ELING EXPERIENCELEVELNAMES FONT GROUNDKILLFACTOR GROUNDDEFENSEFACTOR MAXCOLTEMPSLOPE CLIMATELIMITSPO',
              'PULATION CLIMATEDEATHRATE CRYSTALSLIKEDESERT CRYSTALSINTEMP MINESWEEPRANGE WEBMINESWEEPRANGE FIGHTER',
              'SWEEPRANGE FIGHTERSWEEPRATE ALLOWCOLONIESSWEEPWEBS ASSIMILATIONRATE CRYSTALDESERTADVANTAGE CLIMATELI',
              'MITSPOP EATSUPPLIES STRUCTUREDECAY SWEEPRANGE WEBSWEEPRANGE MINEDECAY WEBDECAY SHOWMAXPOP SHOWCOMBAT',
              'STRENGTH CRYSTALSINTEMPBEHAVIOR NATIVECLIMATEDEATHRATE RACEGROWTHRATE STRUCTUREDECAYPERTURN ALLOWALT',
              'ERNATIVECOMBAT SHOWMINETRACK NUMEXPERIENCELEVELS STARBASECOST BASEFIGHTERCOST FREEFIGHTERCOST SHIPFI',
              'GHTERCOST MAXIMUMFIGHTERSONBASE MAXIMUMDEFENSEONBASE OPTIMIZEFUEL AUTOADJUSTWARP ALLOWWRAPAROUNDMAP ',
              'WRAPAROUNDRECTANGLE FF1 FF2 FF3 FF4 FF5 FF6 FF7 FF8 FF9 FF10 FF11 VPAEXTRA EPSHIPAGING EPSHIPALCHEMY',
              '100KT EPSHIPCHUNNEL EPSHIPHYPERJUMP EPSHIPMOVEMENT100LY EPTRAININGSCALE EPACADEMYSCALE EPSHIPBUILD10',
              'FIGHTERS EPSHIPBUILD1000TORPUNITS                                                                   '

        ); 
        MaxKLen = 26;   { max key name len -- used for HCONFIG, VPADATA, RACES, colors, not relevant for PCONFIG }

type    cpptr           = ^ColorProfile;
        ColorProfile    = record
                            next        : cpptr;
                            name        : string[12];
                            colors      : ColorProf;
                          end;
var     cproot  : cpptr;

procedure AddColorProfile (var cp:ColorProfile);
  var   cpp     : cpptr;
  begin
    cpp:=cproot;
    while (cpp<>nil) and (cpp^.name<>cp.name) do cpp:=cpp^.next;
    if cpp=nil then
    begin
      CheckMem(SizeOf(ColorProfile));
      New(cpp);
      cp.next:=cproot; cproot:=cpp;
    end
    else cp.next:=cpp^.next;
    cpp^:=cp;
  end;

procedure InitColorProfiles;
  var   cp      : ColorProfile;
  begin
    cproot:=nil;
    cp.name:='OWN';
    cp.colors[_P_]:=LightBlue; cp.colors[_B_]:=LightCyan;
    cp.colors[_S_]:=Green; cp.colors[_M_]:=Cyan;
    AddColorProfile(cp);
    cp.name:='ENEMY';
    cp.colors[_P_]:=Yellow; cp.colors[_B_]:=LightRed;
    cp.colors[_S_]:=LightRed; cp.colors[_M_]:=Magenta;
    AddColorProfile(cp);
    cp.name:='ALLY';
    cp.colors[_P_]:=Magenta; cp.colors[_B_]:=LightMagenta;
    cp.colors[_S_]:=LightGray; cp.colors[_M_]:=Cyan;
    AddColorProfile(cp);
    FillChar(RaceColor,SizeOf(RaceColor),0);
  end;

procedure AssignRaceColors (r:byte; s:str20);
  var   cpp     : cpptr;
  begin
    Trim(s); Upper(s);
    cpp:=cproot;
    while (cpp<>nil) and (cpp^.name<>s) do cpp:=cpp^.next;
    if cpp<>nil then RaceColor[r]:=cpp^.colors;
  end;

{ This function borrowed from PCC, slightly hacked. }
PROCEDURE ParseCost(VAR costs:T11Costs; CONST s:STRING);
VAR
  i, j   : INTEGER;
  amount : INTEGER;
  race   : INTEGER;
  adr    : ARRAY[0..10, 1..5] OF INTEGER ABSOLUTE costs;
CONST PConfigCost_Types : STRING[5] = '$TDMS';
BEGIN
  { We accept two formats: cargospecs and PHost format.
      Cargospec:  123TDM
      PHost:      T123 D123 M123
    Therefore, we cannot re-use the ParseCargospec nor
    ReadBumCommand routines, but that would produce ugly
    interdependencies anyway. }
  amount := 0;

  { Clear this option completely }
  FillChar(costs, Sizeof(costs), 0);
  race := 0;

  i := 1;
  WHILE TRUE DO BEGIN
    { Skip whitespace }
    WHILE (i <= Length(s)) AND ((s[i] = ' ') OR (s[i] = #9)) DO Inc(i);
    IF i > Length(s) THEN Break;

    { Looking at a cargospec? }
    IF (s[i] >= '0') AND (s[i] <= '9') THEN BEGIN
      { parse the count }
      amount := 0;
      REPEAT
        amount := 10*amount + Ord(s[i])-Ord('0');
        Inc(i);
      UNTIL (i > Length(s)) OR (s[i] < '0') OR (s[i] > '9');
      { now parse the assignments }
      WHILE i <= Length(s) DO BEGIN
        j := Pos(Upcase(s[i]), PConfigCost_Types);
        IF j=0 THEN Break;
        Inc(adr[race, j], amount);
        Inc(i);
      END;
    END ELSE IF s[i] = ',' THEN BEGIN
      { Next race }
      Inc(i);
      Inc(race);
      IF race >= 11 THEN Break;
    END ELSE BEGIN
      j := Pos(Upcase(s[i]), PConfigCost_Types);
      IF j=0 THEN Break;
      { Looking at a PHost-style assignment }
      Inc(i);
      amount := 0;
      WHILE (i <= Length(s)) AND (s[i] >= '0') AND (s[i] <= '9') DO BEGIN
        amount := 10*amount + Ord(s[i])-Ord('0');
        Inc(i);
      END;
      Inc(adr[race, j], amount);
    END;
  END;

  { Now, complete arrayized option }
  WHILE race < 10 DO BEGIN
    FOR i:=1 TO 5 DO adr[race+1, i] := adr[race, i];
    Inc(race);
  END;
END;

{ 4.1.73 (a2): PHost options per player and further PHost keys (PHost games,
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
    AllowAlternativeTowing:=No; TowedShipsBreakFree:=No; AllowTowCloakedShips:=No;    {4.1.81}
    TowedShipsCooperate:=255; F(TowStrengthEngineScale,1); F(TowStrengthDistanceScale,19);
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
    else PHostKey73:=No;
  end;

function ReadConfigFile (fnm:str79; sec:cfgSec) : boolean;
  var   f       : text;
        s,s1    : string;
        ls      : byte absolute s;
        ls1     : byte absolute s1;
        i,j     : byte;
        key     : cfgKey;
        mark    : MarkType;
        Race11  : IArr11 absolute Race;
  function YesNo : boolean;
    begin
      Trim(s); Upper(s);
      YesNo:=(s='YES') or (s='ON') or (s='RULEZ') or (s='EXTERNAL') or (s='ALLIES') or (s='TRUE');
    end;
  procedure GetArray (var a:IArr11);
    var i       : byte;
    begin
      for i:=1 to 11 do
      begin
        Parse(s,s1,',');
        if (ls1=0) and (i>1) then a[i]:=a[i-1]
                             else a[i]:=Value(s1);
      end;
    end;
  procedure GetWraparoundRectangle;
    var i  : byte;
        xy : array[1..4] of integer;
    begin
      for i:=1 to 4 do begin
        Parse(s,s1,',');
        if (ls1=0) and (i>1) then xy[i]:=xy[i-1]
                             else xy[i]:=Value(s1);
      end;
      MapSize := xy[3] - xy[1];
      if (xy[1]<>xy[2]) or (xy[3]<>xy[4]) or (xy[1]+xy[3]<>4000) then begin
        Writeln(#13#10'This game uses a WraparoundRectangle not supported by VPA.'#13#10,
                '  WraparoundRectangle=',xy[1],',',xy[2],',',xy[3],',',xy[4],#13#10,
                'VPA only supports square maps centered at (2000,2000).'#13#10,
                'Map display will be wrong.'#13#10);
        GPause:=Yes;
      end;
    end;

  procedure GetColorProfile;
    var cp      : ColorProfile;
    begin
      Parse(s,s1,','); Upper(s1); cp.name:=s1;
      Parse(s,s1,','); cp.colors[_P_]:=Value(s1);
      Parse(s,s1,','); cp.colors[_B_]:=Value(s1);
      Parse(s,s1,','); cp.colors[_S_]:=Value(s1);
      Parse(s,s1,','); cp.colors[_M_]:=Value(s1);
      AddColorProfile(cp);
    end;
  begin
    ReadConfigFile:=No;
    Assign(f,fnm);
    Reset(f);
    if IOResult<>0 then Exit;
    Writeln('Reading ',fnm,'...');
    while not Eof(f) do
    begin
      Readln(f,s);
      if Pos(#10,s)<>0 then
      begin
        Writeln(#13#10#7'!!! Attention !!!'#13#10,
                'The file ',fnm,' is a UNIX-style text file!'#13#10,
                'Its format is not readable for most non-UNIX programs, including VPA.'#13#10,
                'The contents of this file are ignored.'#13#10,
                'Please provide a DOS-style version of this file.'#13#10);
        GPause:=Yes;
      end;
      Trim(s);
      if (ls=0) or (s[1] in [';','#']) then Continue;
      if (sec=sPHOST) and PHOST and not Addon.NU and PHostKey73(s) then Continue;   {4.1.73: PHost keys per player}
      UtilXConfigLine(s,sec=sPHOST);    {4.1.73: A3 - ExperienceLevels, EPPlanetAging ... (not consumed)}
      if ExtFeatReadConfigFileHook( s, sec ) then Continue;
      if ((s[1]='[') and (s[ls]=']')) or (s[1]='%') then
      begin
      {pconfig.src can have sections delimited with %KEYWORD }
        if (s[1]<>'%') then dec(ls);
        Delete(s,1,1);
        Trim(s); Upper(s);
        if s='PCONFIG' then s:='PHOST';   {4.1.73: PHost writes % PCONFIG too}
        sec:=cfgSec(ItemPos(s,SecNames));
        if sec=sFreeCISReg then
        begin
          StrSubst(s,'_',' ');
          Writeln(s);
          RegVPA:=Yes;
        end;
      end
      {pconfig.src can have sections delimited with %KEYWORD }
      else if sec<sUnknown then
        begin
          i:=Pos('=',s); if i=0 then Continue;
          s1:=Copy(s,1,i-1);
          Trim(s1); Upper(s1);
          Delete(s,1,i); LTrim(s);
          i:=Pos('#',s);
          if i<>0 then begin
            s[0] := chr(i-1); Trim(s);
          end;
          if s1='CRYSTALSPREFERDESERTS' then s1:='CRYSTALSLIKEDESERT';   {4.1.73: PHost's name of the key}
          key:=cfgKey(ItemPos(s1,KeyNames));
          if key<kUnknown then
            case sec of
              sColor    : case key of
                kcPInfo..kcMsgHL3: cColors[ord(key)]:=Value(s);
                kcProfile        : GetColorProfile;
                kcRace1..kcRace11: AssignRaceColors(ord(key)-ord(kcRace1)+1,s);
                          end;
              sMarkers: begin
                mark := MarkType(Ord(key) - Ord(kgNone));
                if (s<>'') and (mark in [mrkNone..LastMark]) then begin
                  while length(s) < 15 do s := s + s[length(s)];  { 15 colors }
                  MarkGroup[mark] := s;
                end
                else if key = kgMasks then begin
                  while s <> '' do begin
                    Parse(s,s1,',');
                    if LastMarkMask < MarkMaskMax then begin
                      Inc(LastMarkMask);
                      MarkMask[LastMarkMask] := s1;
                    end;
                  end;
                end;
              end;
              sInterface: case key of
                kiAutoScroll    : AutoScroll:=YesNo;
                kiStickyMouse   : StickyMouse:=YesNo;
                kiLargePlanets  : LargePlanets:=YesNo;
                kiPlanetNames   : PlanetNames:=YesNo;
                kiSmallFont     : UseSmallFont:=YesNo;
                kiScreenSaverTime: ScreenSaverTime:=Value(s)*60*18;
                kiKeepWayPoints : KeepWayPoints:=YesNo;
                kiAutoUseGravity: AutoUseGravity:=YesNo;
                kiDullMissions  : DullMissions:=YesNo;
                kiDullMessages  : BlankDeadRaces:=not YesNo;
                kiOptimizeFuel  : OptimizeFuel := YesNo;
                kiAutoAdjustWarp: AutoAdjustWarp := YesNo;
                kiDeleteRST     : DeleteRST:=YesNo;
                kiScrambleShipNames: ScrambleShipNames:=YesNo;
                kiShowFinalHappy   : ShowFinalHappy:=YesNo;
                kiAltWormholes  : AltWormholes := YesNo;
                kiShowMaxPop    : ShowMaxPop := YesNo;
                kiShowCombatStrength : ShowCombatStrength := YesNo;
                kiShowMineTrack : ShowMineTrack := YesNo;
                          end;
              sSystem   : case key of
                kHelpFile       : begin Trim(s); HelpName:=V64('',s) end; {4.0a5}
                kResFile        : begin Trim(s); ResName:=s end;
                kBadVideoOrMouse: BadVideoOrMouse:=YesNo;
                kFont           : begin Trim(s); FontName:=s; end;
                          end;
              sConfig   : case key of
                kIsMines        : IsMines:=YesNo;
                kAlchemy        : Alchemy:=YesNo;
                kColFB          : ColFBuild:=YesNo;
                kRobFB          : RobFBuild:=YesNo;
                kRGA            : RGA:=YesNo;
                kSuperRefit     : SuperRefit:=YesNo;
                kDetectMine     : DetectMineRange:=Value(s);
                kHissEffect     : HissEffect:=Value(s);
                kWebMines       : WebMines:=YesNo;
                kSweepRate      : SweepRate:=Value(s);
                kWebSweepRate   : WebSweepRate:=Value(s);
                kSweepRange     : SweepRange:=Value(s);
                kWebSweepRange  : WebSweepRange:=Value(s);
                kESBonus        : ESBonus:=Value(s);
                kFedCrew        : FedCrew:=YesNo;
                kGravity        : Gravity:=YesNo;
                kMaxIncome      : MaxIncome:=Value(s);
                kCloakFB        : CloakFuelBurn:=Value(s);
                kCloning        : Cloning:=YesNo;
                kGambling       : Gambling:=YesNo;
                kChunnel        : Chunnel:=YesNo;
                kTerraformers   : Terraformers:=YesNo;
                kCPDamage       : CloakPreventDamage:=Value(s);
                kOneEngTow      : OneEngineTow:=YesNo;
                kNoFuelMove     : NoFuelMove:=YesNo;
                kHyperDrive     : HyperDrive:=YesNo;
                kGloryDevice    : GloryDevice:=YesNo;
                kAntiCloak      : AntiCloak:=YesNo;
                kAssault        : ImperialAssault:=YesNo;
                kAdvRef         : AdvancedRefinery:=YesNo;
                kBioScan        : BioScanners:=YesNo;
                kRamScoop       : RamScoop:=Value(s);
                kTax1..kTax11   : TaxRate[ord(key)-ord(kTax1)+1]:=Value(s);
                kMin1..kMin11   : MinRate[ord(key)-ord(kMin1)+1]:=Value(s);
                kAssimilationRate        : AssimilationRate:=Value(s);
                kCrystalDesertAdvantage  : CrystalsLikeDesert:=YesNo;
                kClimateLimitsPopulation : ClimateLimitsPopulation:=YesNo;
                kpClimateDeathRate       : ClimateDeathRate:=Value(s);
                kEatSupplies             : OverpopulationEatsSupplies:=YesNo;
                kStructureDecay          : StructureDecay:=Value(s);
                kMineDecay      : MineDecayRate:=Value(s);
                kWebDecay       : WebMineDecayRate:=Value(s);
                kVPAExtra       : VPAExtra:=YesNo;
                kFF1..kFF11     : FreeFighters[ord(key)-ord(kFF1)+1]:=Value(s);
                          end;
      sPHOST    : case key of
                kpIsMines       : IsMines:=YesNo;
                kpAlchemy       : Alchemy:=YesNo;
                kpColFB         : ColFBuild:=YesNo;
                kpRobFB         : RobFBuild:=YesNo;
                kpRGA           : RGA:=YesNo;
                kpSuperRefit    : SuperRefit:=YesNo;
                kpMineScanRange : DetectMineRange:=Value(s);
                kpHissEffect    : HissEffect:=Value(s);
                kpMaxShipsHissing : MaxShipsHissing:=Value(s);
                kpWebMines      : WebMines:=YesNo;
                kpSweepRate     : SweepRate:=Value(s);
                kpWebSweepRate  : WebSweepRate:=Value(s);
                kpUnitsPerTorpRate : GetArray(UnitsPerTorpRate);
                kpMineHitOdds     : MineHitOdds:=Value(s);
                kpWebMineHitOdds  : WebMineHitOdds:=Value(s);
                kpMineHitOddsWhenCloakedX10 : MineHitOddsWhenCloakedX10:=Value(s);
                kpMineDecayRate   : MineDecayRate:=Value(s);
                kpWebMineDecayRate: WebMineDecayRate:=Value(s);
                kpMineHitDamageFor100KT : MineHitDamageFor100KT:=Value(s);
                kpWebHitDamageFor100KT  : WebHitDamageFor100KT :=Value(s);
                kpIsESBonus     : IsESBonus:=YesNo;
                kpESBonus       : ESBonus:=Value(s);
                kpFedCrew       : FedCrew:=YesNo;
                kpGravity       : Gravity:=YesNo;
                kpGravityRange  : GravityRange:=Value(s);
                kpRoundWells    : RoundWells:=YesNo;
                kpMaxIncome     : MaxIncome:=Value(s);
                kpTaxRates      : GetArray(TaxRate);
                kpNativeTaxRate : GetArray(TaxNRate);
                kpColonistTaxRate : GetArray(TaxCRate);
                kpMinRates      : GetArray(MinRate);
                kpPlayerRace    : GetArray(Race11);
                kpCloakFB       : CloakFuelBurn:=Value(s);
                kpCloning       : Cloning:=YesNo;
                kpCloneCost     : GetArray(CloneCost);
                kpWormholes     : Wormholes:=YesNo;
                kpWormPower     : WormPower:=Value(s);
                kpWrmTravelDistDivisor : WrmTravelDistDivisor:=Value(s);
                kpWrmTravelWarpSpeed   : WrmTravelWarpSpeed:=Value(s);
                kpWrmTravelCloaked     : WrmTravelCloaked:=YesNo;
                kpGambling      : Gambling:=YesNo;
                kpChunnel       : Chunnel:=YesNo;
                kpTerraformers  : Terraformers:=YesNo;
                kpCPDamage      : CloakPreventDamage:=Value(s);
                kpOneEngTow     : OneEngineTow:=YesNo;
                kpNoFuelMove    : NoFuelMove:=YesNo;
                kpHyperDrive    : HyperDrive:=YesNo;
                kpHYPGravity    : HYPGravity:=YesNo;
                kpGloryDevice   : GloryDevice:=YesNo;
                kpAntiCloak     : AntiCloak:=YesNo;
                kpAssault       : ImperialAssault:=YesNo;
                kpAdvRef        : AdvancedRefinery:=YesNo;
                kpBioScan       : BioScanners:=YesNo;
                kpRamScoop      : RamScoop:=Value(s);
                kpTrueHullByRace: TrueHullByRace:=YesNo;
                kpScoringMethod : begin Upper(s); if s='NONE' then BlankDeadRaces:=No end;
                kpAccurateFuelModel: AccurateFuelModel:=YesNo;
                kpEnableGive    : EnableGive:=YesNo;
                kpEnableRemote  : EnableRemote:=YesNo;
                kpAllowExtendedMissions : AllowExtendedMissions:=YesNo;
                kpExtMissionsStartAt : ExtMissionsStartAt:=Value(s);
                kpFreeFighters       : GetArray(FreeFighters);
                kpProductionRate     : GetArray(ProductionRate);
                kpRecycleRate        : RecycleRate:=Value(s);
                kpDamageLevelForChunnelFail: DamageLevelForChunnelFail :=Value(s);
                kpMinimumChunnelDistance : MinimumChunnelDistance:=Value(s);
                kpAllowAlliedChunneling  : AllowAlliedChunneling:=YesNo;
                kpExperienceLevelNames   : ExperienceLevelNames:=s;
                kpGroundKillFactor       : GetArray(GroundKillFactor);
                kpGroundDefenseFactor    : GetArray(GroundDefenseFactor);
                kpMaxColTempSlope        : MaxColTempSlope:=Value(s);
                kpClimateLimitsPopulation: ClimateLimitsPopulation:=YesNo;
                kpClimateDeathRate       : ClimateDeathRate:=Value(s);
                kpCrystalsLikeDesert     : CrystalsLikeDesert:=YesNo;
                kpCrystalSinTemp         : CrystalSinTemp:=YesNo;
                kpSweepRange             : SweepRange:=Value(s);
                kpWebSweepRange          : WebSweepRange:=Value(s);
                kpFighterSweepRange      : GetArray(FighterSweepRange);
                kpFighterSweepRate       : GetArray(FighterSweepRate);
                kpAllowColoniesSweepWebs : AllowColoniesSweepWebs:=YesNo;
                kpCrystalSinTempBehavior : CrystalSinTemp:=YesNo;
                kpNativeClimateDeathRate : NativeClimateDeathRate:=Value(s);
                kpRaceGrowthRate         : GetArray(RaceGrowthRate);
                kpStructureDecay         : StructureDecay:=Value(s);
                kpAllowAlternativeCombat : AllowAlternativeCombat:=YesNo;
                kpNumExperienceLevels    : NumExperienceLevels:=Value(s);
                kEPShipAging             : EPShipAging:=Value(s);
                kEPShipAlchemy100KT      : EPShipAlchemy100KT:=Value(s);
                kEPShipChunnel           : EPShipChunnel:=Value(s);
                kEPShipHyperjump         : EPShipHyperjump:=Value(s);
                kEPShipMovement100LY     : EPShipMovement100LY:=Value(s);
                kEPTrainingScale         : GetArray(EPTrainingScale);
                kEPAcademyScale          : GetArray(EPAcademyScale);
                kEPShipBuild10Fighters   : EPShipBuild10Fighters:=Value(s);
                kEPShipBuild1000TorpUnits: EPShipBuild1000TorpUnits:=Value(s);
                kpStarbaseCost           : begin ParseCost(StarbaseCost, s); StarbaseCostSet:=Yes end;
                kpFreeFighterCost        : begin ParseCost(FreeFighterCost, s); FreeFighterCostSet:=Yes end;
                kpBaseFighterCost        : begin ParseCost(BaseFighterCost, s); BaseFighterCostSet:=Yes end;
                kpShipFighterCost        : begin ParseCost(ShipFighterCost, s); ShipFighterCostSet:=Yes end;
                kpMaximumFightersOnBase  : GetArray(MaximumFightersOnBase);
                kpMaximumDefenseOnBase   : GetArray(MaximumDefenseOnBase);
                { Wrap parameters: pconfig.src is always read after map.ini, so it
                  overrides its parameters, which is just what we need.
                  - map.ini is read in ReadConfig1
                  - pconfig.src is read in ReadConfig2, which is called by ReadData
                  - pconfig.src is possibly read again in ReadMessages, called by ReadData
                  MapInit is called after ReadConfig2, but not after ReadMessages,
                  causing this to break when someone changes map geometry via a
                  pconfig.src file transfer. }
                kpAllowWraparoundMap     : MapWrap:=YesNo;
                kpWraparoundRectangle    : GetWraparoundRectangle;
              end;
              sRace     : case key of
                kRace1..kRace11 : begin
                                    i:=Value(s);
                                    if i in [1..11] then Race[ord(key)-ord(kRace1)+1]:=i;
                                  end;
                          end;
              sData     : case key of
                kAcceptData0..kAcceptData11     : AcceptData[ord(key)-ord(kAcceptData0)]:=YesNo;
                          end;
              sMap      : case key of
                kmSize          : MapSize:=Min(Max(Value(s),500),4000); {4.0: smallest map size, not the planet count}
                kmWrap          : MapWrap:=YesNo;
                kmExplMap       : ExplMap:=YesNo;
              end;
            end
          else if sec=sPHOST then PvcrConfigKey(s1,s);   {4.1.71: PHost combat keys for the native combat}
        end;
    end;
    Close(f);
    ReadConfigFile:=Yes;
  end;

const   YNStr   : array [boolean] of string[3] = ('NO','YES');

procedure WriteHConfig;
  var   f       : text;
        s       : string[6];
        s1      : string [MaxKLen];
        key     : cfgKey;
  begin
    Assign(f,addir+HCONFIG_INI);
    Writeln('Writing ',addir,HCONFIG_INI,'...');
    Rewrite(f);
    if IOResult<>0 then Exit;
    for key:=ConfKey1 to ConfKey2 do
    begin
      s:='';
      case key of
        kIsMines        : s:=YNStr[IsMines];
        kAlchemy        : s:=YNStr[Alchemy];
        kColFB          : s:=YNStr[ColFBuild];
        kRobFB          : s:=YNStr[RobFBuild];
        kRGA            : s:=YNStr[RGA];
        kSuperRefit     : s:=YNStr[SuperRefit];
        kDetectMine     : Str(DetectMineRange,s);
        kHissEffect     : Str(HissEffect,s);
        kWebMines       : s:=YNStr[WebMines];
        kSweepRate      : Str(SweepRate,s);
        kWebSweepRate   : Str(WebSweepRate,s);
        kSweepRange     : Str(SweepRange,s);
        kWebSweepRange  : Str(WebSweepRange,s);
        kESBonus        : Str(ESBonus,s);
        kFedCrew        : s:=YNStr[FedCrew];
        kGravity        : s:=YNStr[Gravity];
        kMaxIncome      : Str(MaxIncome,s);
        kCloakFB        : Str(CloakFuelBurn,s);
        kCloning        : s:=YNStr[Cloning];
        kGambling       : s:=YNStr[Gambling];
        kChunnel        : s:=YNStr[Chunnel];
        kTerraformers   : s:=YNStr[Terraformers];
        kCPDamage       : Str(CloakPreventDamage,s);
        kOneEngTow      : s:=YNStr[OneEngineTow];
        kNoFuelMove     : s:=YNStr[NoFuelMove];
        kHyperDrive     : s:=YNStr[HyperDrive];
        kGloryDevice    : s:=YNStr[GloryDevice];
        kAntiCloak      : s:=YNStr[AntiCloak];
        kAssault        : s:=YNStr[ImperialAssault];
        kAdvRef         : s:=YNStr[AdvancedRefinery];
        kBioScan        : s:=YNStr[BioScanners];
        kRamScoop       : Str(RamScoop,s);
        kTax1..kTax11   : Str(TaxRate[ord(key)-ord(kTax1)+1],s);
        kMin1..kMin11   : Str(MinRate[ord(key)-ord(kMin1)+1],s);
        kAssimilationRate         : Str(AssimilationRate,s);
        kCrystalDesertAdvantage   : s:=YNStr[CrystalsLikeDesert];
        kClimateLimitsPopulation  : s:=YNStr[ClimateLimitsPopulation];
        kpClimateDeathRate        : Str(ClimateDeathRate,s);
        kEatSupplies              : s:=YNStr[OverpopulationEatsSupplies];
        kStructureDecay           : Str(StructureDecay,s);
        kMineDecay      : Str(MineDecayRate,s);
        kWebDecay       : Str(WebMineDecayRate,s);
        kVPAExtra       : s:=YNStr[VPAExtra];
        kFF1..kFF11     : Str(FreeFighters[ord(key)-ord(kFF1)+1],s);
      end;
      if (length(s)>0) then
      begin
        ItemStr(KeyNames,word(key),s1);
        RPad(s1,MaxKLen);
        Writeln(f,s1,' = ',s);
      end
    end;
    Close(f);
    HConfChg:=No;
  end;

procedure WriteDConfig;
  var   f       : text;
        s       : string [6];
        s1      : string [MaxKLen];
        key     : cfgKey;
  begin
    Assign(f,addir+VPADATA_INI);
    Reset(f);
    if IOResult=0 then begin Close(f); Exit end;
    Writeln('Writing ',addir,VPADATA_INI,'...');
    Rewrite(f);
    if IOResult<>0 then Exit;
    for key:=DataKey1 to DataKey2 do
    begin
      case key of
        kAcceptData0..kAcceptData11     : s:=YNStr[AcceptData[ord(key)-ord(kAcceptData0)]];
      end;
      ItemStr(KeyNames,word(key),s1);
      RPad(s1,MaxKLen);
      Writeln(f,s1,' = ',s);
    end;
    Close(f);
  end;

procedure WriteRConfig;
  var   f       : text;
        i       : byte;
        s       : string [MaxKLen];
  begin
    Assign(f,addir+RACES_INI);
    Reset(f);
    if IOResult=0 then begin Close(f); Exit end;
    Writeln('Writing ',addir,RACES_INI,'...');
    Rewrite(f);
    if IOResult<>0 then Exit;
    for i:=1 to 11 do
    begin
      ItemStr(KeyNames,word(kRace1)+i-1,s);
      Writeln(f,s,' = ',Race[i]);
    end;
    Close(f);
  end;

procedure ReadMIT;
  var   f       : text;
        s       : string;
        ls      : byte absolute s;
        s1      : str20;
        ls1     : byte absolute s1;
        m,m1    : MITptr;
        n       : int;

  procedure NuMission (num:int; nm:str20; races:word; ina,tna:str20);
    { 4.0a11: built-in planets.nu mission; num = planets.nu number + 1 }
    begin
      New(m); m^.next:=nil;
      if MIT=nil then MIT:=m else m1^.next:=m;
      m1:=m;
      m^.mission:=num;
      m^.param:=races;
      m^.name:=nm;
      m^.iname:=ina; m^.tname:=tna;
      if ina[0]<>#0 then m^.param:=m^.param or MIT_I;
      if tna[0]<>#0 then m^.param:=m^.param or MIT_T;
    end;

  const AllR = $1FFE;                   { races 1..12 }
  begin
    m1:=nil;
    if ADDON.NU then
    begin
      NuMission(16,'Repair Ship',     AllR,   'Ship','');
      NuMission(17,'Destroy Planet',  AllR,   '','');
      NuMission(18,'Tantrum',         AllR,   '','');
      NuMission(19,'Send Fighters',   AllR,   'Target','');
      NuMission(20,'Recv Fighters',   AllR,   '','');
      NuMission(21,'Cloak+Intercpt',  AllR,   'Ship','');
      NuMission(22,'Push Minefield',  AllR,   '','');
      NuMission(23,'Pull Minefield',  AllR,   '','');
      NuMission(24,'Enter Wormhole',  AllR,   '','');
      NuMission(25,'Load Artifact',   AllR,   '','Artifact');
      NuMission(26,'Xfer Artifact',   AllR,   'Target','Artifact');
      NuMission(27,'Build Robots',    AllR,   '','');
      NuMission(28,'Hide in Well',    AllR,   '','');
      NuMission(29,'Hidden Mines',    AllR,   '','');
      NuMission(30,'Call to Hive',    AllR,   '','');
      NuMission(31,'Stack Ships',     AllR,   'Ship','');
      NuMission(32,'Send Money',      AllR,   '','');
      NuMission(33,'Receive Money',   AllR,   '','');
      NuMission(34,'Interdict',       AllR,   '','');
      NuMission(35,'Build Ftrs',      AllR,   '','');
    end;
    if (ADDON.NU) then s := 'NU-MISSION.INI' else s := 'MISSION.INI';   {4.0a12: was MISSION.NU}
    Assign(f,addir+s);
    Reset(f);
    if (IOResult<>0) and ADDON.NU then
    begin                               { the old name still works }
      s:='MISSION.NU';
      Assign(f,addir+s);
      Reset(f);
    end;
    if IOResult<>0 then Exit;
    Writeln('Reading ' + s + '...');
    while not Eof(f) do
    begin
      Readln(f,s);
      n:=Value(Copy(s,1,3));
      if ((n>=20) or (ADDON.NU and (n>=16))) and (n<=999) then {4.0a8: planets.nu missions start at 16}
      begin
        m:=MIT;                         {4.0a11: a line of the file replaces the built-in entry}
        while (m<>nil) and (m^.mission<>n) do m:=m^.next;
        if m=nil then
        begin
          New(m); m^.next:=nil;
          if MIT=nil then MIT:=m else m1^.next:=m;
          m1:=m;
        end;
        m^.mission:=n;
        Delete(s,1,3); Trim(s);
        n:=Pos('/',s);
        if n=0 then m^.param:=$FFE
        else begin
          s1:=Copy(s,n+1,20);
          ls:=n-1;
          Upper(s1);
          m^.param:=0;
          for n:=1 to 11 do
            if Pos(Copy('123456789AB',n,1),s1)<>0 then m^.param:=m^.param or (1 shl n);
        end;
        n:=Pos('*',s);
        if n<>0 then
        begin
          m^.param:=m^.param or MIT_I;
          Delete(s,n,1);
        end;
        n:=Pos('#',s);
        if n<>0 then
        begin
          m^.param:=m^.param or MIT_T;
          Delete(s,n,1);
        end;
        m^.name:=s;
        n:=Pos('(',m^.name);
        if n>0 then begin m^.name[0]:=char(n-1); Trim(m^.name) end;
        m^.iname:='';
        m^.tname:='';
        n:=Pos('I:',s); if n=0 then n:=Pos('i:',s);
        if n>0 then
        begin
          s1:=Copy(s,n+2,20);
          Parse(s1,m^.iname,' )'#9);
        end;
        n:=Pos('T:',s); if n=0 then n:=Pos('t:',s);
        if n>0 then
        begin
          s1:=Copy(s,n+2,20);
          Parse(s1,m^.tname,' )'#9);
        end;
      end;
    end;
    Close(f);
  end;

procedure FinishColorSetup;
  var   cpp,cpp1: cpptr;
        r       : byte;
        f       : text;
        s       : string [MaxKLen];
        s1      : string[5];
  begin
    RaceColor[0,_P_]:=cmPNeut;
    RaceColor[0,_B_]:=cmPNeut;
    RaceColor[0,_S_]:=LightGray;
    RaceColor[0,_M_]:=LightGray;
    AssignRaceColors(12,'ENEMY');
    AssignRaceColors(RACE_UNKNOWN,'ENEMY');
    for r:=1 to 11 do
      if RaceColor[r,_P_]=0 then
        if r=player then AssignRaceColors(r,'OWN') else
        if IsData[r] then AssignRaceColors(r,'ALLY')
                     else AssignRaceColors(r,'ENEMY');
    cpp:=cproot;                { dispose profiles }
    while cpp<>nil do
    begin
      cpp1:=cpp;
      cpp:=cpp^.next;
      Dispose(cpp1);
    end;
    if not RWMode then Exit;
    Assign(f,addir+VPACLR_INI);
    Reset(f);
    if IOResult=0 then begin Close(f); Exit end;
    Writeln('Writing ',addir,VPACLR_INI,'...');
    Rewrite(f);
    if IOResult<>0 then Exit;
    for r:=1 to 11 do
    begin
      ItemStr(KeyNames,word(kcRace1)+r-1,s);
      if r=player then s1:='OWN' else if IsData[r] then s1:='ALLY' else s1:='ENEMY';
      Writeln(f,s,' = ',s1);
    end;
    Close(f);
  end;

procedure ReadConfig1;
  begin
    InitColorProfiles;
    VPADATA_INI:=V64(addir,'VPADAT'+plstr+'.INI'); {4.0a5}
    VPACLR_INI:=V64(addir,'VPACLR'+plstr+'.INI');
    if V64('',VPA_INI)='' then ;
    if addir[0]<>#0 then if V64(addir,VPA_INI)='' then ;
    FileMode:=0 or $40; {PORT: allow shared open}
    ReadConfigFile(VPA_INI,sUnknown);
    if addir[0]<>#0 then ReadConfigFile(addir+VPA_INI,sUnknown);
    ReadConfigFile(addir+VPACLR_INI,sColor);
    FinishColorSetup;
    ReadConfigFile(addir+'MAP.INI',sMap);
    ReadMIT;
  end;

{ 4.1.85: [SLOTS] of VPA64NU.INI (c2nu.pl 0.4.45): number of a player = his race, when they differ.
  The values that belong to a race go along. }
procedure NuSlots;
  var t        : text;
      l        : string;
      n,r,p,c  : int;
      fm       : byte;
      on       : boolean;
  procedure CopyR (var a:IArr11);
    begin a[n]:=a[r] end;
  begin
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(t,addir+'VPA64NU.INI'); Reset(t);
    FileMode:=fm;
    if IOResult<>0 then Exit;
    on:=No;
    while not Eof(t) do
    begin
      ReadLn(t,l);
      if IOResult<>0 then Break;
      if (l<>'') and (l[1]='[') then
      begin
        if on then Break;
        on:=Copy(l,1,7)='[SLOTS]';
        Continue;
      end;
      if not on or (l='') or (l[1]=';') then Continue;
      p:=Pos(';',l); if p>0 then l:=Copy(l,1,p-1);
      p:=Pos('=',l); if p<2 then Continue;
      while (l<>'') and (l[Length(l)]=' ') do Delete(l,Length(l),1);
      Val(Copy(l,p+2,3),r,c); if c<>0 then Continue;
      l:=Copy(l,1,p-1);
      while (l<>'') and (l[Length(l)]=' ') do Delete(l,Length(l),1);
      Val(l,n,c); if c<>0 then Continue;
      if (n<1) or (n>11) or (r<1) or (r>12) then Continue;
      Race[n]:=r;
      if r<=11 then
      begin
        CopyR(TaxRate); CopyR(TaxCRate); CopyR(TaxNRate); CopyR(TaxNBound); CopyR(MinRate); CopyR(FreeFighters);
        CopyR(GroundKillFactor); CopyR(GroundDefenseFactor); CopyR(FighterSweepRange); CopyR(FighterSweepRate);
        CopyR(UnitsPerTorpRate); CopyR(CloneCost); CopyR(ExtraFighterBays);
      end;
    end;
    Close(t);
    if IOResult<>0 then ;
  end;

procedure ReadConfig2 (RWMode:boolean);
  begin
    InitCombatCfgDefaults;              {4.1.71: PHost combat defaults, pconfig.src overrides them}
    if PHOST and not Addon.NU then PHostDefaults73;   {4.1.73: PHost defaults, pconfig.src overrides them}
    if PHOST then PHOSTget:=PHOSTget or byte(not ReadConfigFile(addir+PCONFIG_SRC,sPHOST))
    else begin
      if (not ReadConfigFile(addir+HCONFIG_INI,sConfig)) and RWMode then WriteHConfig;
      if (not ReadConfigFile(addir+RACES_INI,sRace)) and RWMode then WriteRConfig;
    end;
    if Addon.NU then NuSlots;                         {4.1.85}
    if PHOST and not Addon.NU then PHostFinal73;      {4.1.73: dependant defaults, own player's values}
    if not IsESBonus then ESBonus:=0;
    if GravityRange<=0 then Gravity:=No;
  end;

{$IFNDEF VPACC}
type    DHFRec  = record
                    h   : byte;
                    f   : HullFuncs;
                  end;
const   DefaultHullFunc : array [1..40] of DHFRec =
                        ( (h:3;f:hfHeat50), (h:3;f:hfAllWormScan), { Bohemian }
                          (h:7;f:hfAntiCloak),          { Loki }
                          (h:8;f:hfCool50),             { Eros }
                          (h:9;f:hfBioScan),            { Brynhild }
                          (h:21;f:hfCloak),             { Reptile }
                          (h:22;f:hfCloak),             { Lizard }
                          (h:25;f:hfCloak),             { Saurian }
                          (h:26;f:hfCloak),             { White Falcon }
                          (h:27;f:hfCloak),             { Swift Heart }
                          (h:28;f:hfCloak),             { Fearless Wing }
                          (h:29;f:hfAdvCloak),          { Dark Wing }
                          (h:31;f:hfAdvCloak),          { Resolute }
                          (h:32;f:hfCloak),             { Bright Heart }
                          (h:33;f:hfCloak),             { Deth Specula }
                          (h:36;f:hfCloak),             { D7 ColdPain }
                          (h:38;f:hfCloak),             { D3 Thorn }
                          (h:39;f:hfGloryDeviceH),      { D19b Nefarious }
                          (h:41;f:hfGloryDeviceL),      { Saber }
                          (h:42;f:hfGambling),          { Lady Royale }
                          (h:43;f:hfCloak),             { DwarfStar }
                          (h:44;f:hfGravitonic), (h:44;f:hfCloak), { BR4 }
                          (h:45;f:hfGravitonic), (h:45;f:hfCloak), { BR5 }
                          (h:46;f:hfGravitonic), (h:46;f:hfCloak), { Meteor }
                          (h:47;f:hfCloak),             { Red Wind }
                          (h:51;f:hfHyperDrive),        { B200 }
                          (h:56;f:hfChunneling),        { FireCloud }
                          (h:64;f:hfHeat100),           { Onyx }
                          (h:69;f:hfImperialAssault),   { SSD }
                          (h:77;f:hfHyperDrive),        { PL21 }
                          (h:84;f:hfFullBioScan),       { Pawn }
                          (h:87;f:hfHyperDrive),        { Falcon }
                          (h:96;f:hfRamScoop), (h:96;f:hfBioScan), { Cobol }
                          (h:97;f:hfAdvRefinery),       { Aries }
                          (h:104;f:hfRefinery),         { N.Refinery }
                          (h:105;f:hfAlchemy)           { Merlin }
                        );

procedure InitHullFunc;
  var   f       : text;
        hs      : file;
        fnm     : str79;
        HullFull: array [1..NUM_HULLS,1..30] of char;
        s       : string;
        ls      : byte absolute s;
        s1,s2   : str79;
        ls1     : byte absolute s1;
        ls2     : byte absolute s2;
        l       : long;
        hull    : byte;
        func    : byte;
        size    : word;
        i       : int;
        p       : pointer;
  procedure Warning;
    begin
      Writeln(s,' in line ',l,' of ',fnm);
      GPause:=Yes;
    end;
  procedure BadValue;
    begin
      s:='Invalid value of "'+s1+'"';
      Warning;
    end;
  procedure ClearInit;
    begin
      FillChar(HullFunc^,HullFN*2,0);
    end;
  procedure DefaultInit;
    begin
      ClearInit;
      Move(DefaultHullFunc,HullFunc^,SizeOf(DefaultHullFunc));
    end;
  procedure CheckAllow (rp:byte);
    var allow   : boolean;
        rs      : string[2];
        i       : int;
    begin
      if (hull=0) or (func=255) then
      begin
        s:='Hull and Function must be set before "'+s1+'"';
        Warning;
        Exit;
      end;
      rs:=NStr0(rp);
      allow:=No;
      while ls>0 do
      begin
        Parse(s,s2,' '#9);
        if (s2='-') or (s2='-'+rs) then allow:=No else
        if (s2='+') or (s2=rs) or (s2='+'+rs) then allow:=Yes;
      end;
      i:=IsHullFunc(hull,HullFuncs(func));
      if (i<>0) and (not allow) then HullFunc^[i]:=0 else
      if (i=0) and allow then
      begin
        for i:=1 to HullFN do
          if HullFunc^[i]=0 then begin HullFunc^[i]:=func*256+hull; Exit end;
        inc(HullFN,10);
        CheckMem(HullFN*2);
        GetMem(p,HullFN*2);
        FillChar(p^,HullFN*2,0);
        Move(HullFunc^,p^,(HullFN-10)*2);
        FreeMem(HullFunc,(HullFN-10)*2);
        HullFunc:=p;
        HullFunc^[HullFN]:=func*256+hull;
      end;
    end;
  begin
    CheckMem(SizeOf(DefaultHullFunc));
    GetMem(HullFunc,SizeOf(DefaultHullFunc));
    HullFN:=SizeOf(DefaultHullFunc) div 2;
    DefaultInit;

    fnm:=addir+'HULLFUNC.TXT';
    Assign(f,fnm);
    Reset(f);
    if IOResult<>0 then Exit;
    Writeln('Reading ',fnm,'...');

    OpenData(hs,'HULLSPEC.DAT',Yes);
    FillChar(HullFull,SizeOf(HullFull),' ');
    for hull:=1 to Min(FileSize(hs) div 60,NUM_HULLS) do
    begin
      BlockRead(hs,HullFull[hull,1],30);
      BlockRead(hs,s,30);
    end;
    CloseData(hs);

    ClearInit;
    hull:=0; func:=255;
    l:=0;
    while not Eof(f) do
    begin
      Readln(f,s); Trim(s);
      inc(l);
      if (ls=0) or (s[1] in [';','#']) then Continue;
      if Parse(s,s1,'=')=#0 then begin s:='No "=" character'; Warning; Continue end;
      RTrim(s1); LTrim(s);
      if StrCmp(s1,'Initialize',Min(ls1,10)) then
      begin
        if StrCmp(s,'Clear',Min(ls,5)) then ClearInit else
        if StrCmp(s,'Default',Min(ls,7)) then DefaultInit else
        begin BadValue; Continue end;
      end else
      if StrCmp(s1,'Hull',Min(ls1,4)) then
      begin
        hull:=Value(s);
        if (hull<1) or (hull>NUM_HULLS) then
        begin
          hull:=NUM_HULLS;
          while (hull>0) and (not StrCmp(s,HullFull[hull],Min(ls,30))) do dec(hull);
          if hull=0 then begin BadValue; Continue end;
        end;
      end else
      if StrCmp(s1,'Function',Min(ls1,8)) then
      begin
        if s[1] in ['0'..'9'] then func:=Value(s)
        else begin
          func:=byte(HullFunc1);
          while func<=byte(HullFunc2) do
          begin
            ItemStr(HullFuncName,func,s2);
            if StrCmp(s,s2,Min(ls,ls2)) then Break;
            inc(func);
          end;
          if func>byte(HullFunc2) then begin BadValue; func:=255; Continue end;
        end;
      end else
      if StrCmp(s1,'RacesAllowed',Min(ls1,12)) then CheckAllow(Race[player]) else
      if StrCmp(s1,'PlayersAllowed',Min(ls1,14)) then CheckAllow(player) else
      begin s:='Invalid keyword "'+s1+'"'; Warning end;
    end;
    Close(f);

    size:=HullFN*2;
    while (HullFN>1) and (HullFunc^[HullFN]=0) do dec(HullFN);
    i:=1;
    while i<HullFN do
    begin
      if HullFunc^[i]=0 then
      begin
        HullFunc^[i]:=HullFunc^[HullFN];
        dec(HullFN);
        while (HullFN>1) and (HullFunc^[HullFN]=0) do dec(HullFN);
      end;
      inc(i);
    end;
    CheckMem(HullFN*2);
    GetMem(p,HullFN*2);
    Move(HullFunc^,p^,HullFN*2);
    FreeMem(HullFunc,size);
    HullFunc:=p;
  end; { InitHullFunc }
{$ELSE}
procedure InitHullFunc;
  begin
    Hullfunc.LoadHullfuncFile;
  end;
{$ENDIF}

End.
