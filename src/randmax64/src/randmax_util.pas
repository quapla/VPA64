unit randmax_util;

interface

{$define RANDMAX}

{ ***************************************************************
  Here come the global data structures. 

  To avoid a clash with Pascal utils using randmax, all
  types and functions will have a preceding "rm_". 

  The standard types (planets, ships, bases) follow the classic
  VGAP data structures, so most accessor routines in external
  utils will just have to do a cast.
  ***************************************************************}
type
  rm_PlanetCommandLineString=string;
  rm_PlanetCommandLinePtr=^rm_PlanetCommandLineString;
  rm_FriendlyCodeType = array[1..3] of char;

  { tax order helper structure}
  rm_TaxCommand = record
    TaxMethod: Integer;
    MinClans: Integer;
    SafetaxTarget: Integer;
    MaxTaxRate: Integer;
    DoOvertax: Boolean;
    MinIncome: Integer;
  end;

      rm_planet=record
	       owner,id                 : integer;
	       fc                       : rm_FriendlyCodeType;
	       mines,factories,defense  : integer;
	       mined                    : array[1..4] of longint;
	       clans,supplies,mc        : longint;
	       ground                   : array[1..4] of longint;
	       density                  : array[1..4] of integer;
	       col_tax,nat_tax          : integer;
	       col_m,nat_m,nat_govm     : integer;
	       natives                  : longint;
	       nat_type,temp            : integer;
	       build_base               : integer; {0 oder 1}
	      end;

      rm_base=record
	     id,owner,defense,damage        : integer;
	     tl                             : array[1..4] of integer;
	     eng                            : array[1..9] of integer;
	     hulls                          : array[1..20] of integer;
	     beams,tubes,torps              : array[1..10] of integer;
	     fighters,ship_to_fix,fix_rec,po : integer;
	     to_build                       : array[1..7] of integer;
		{hull relative,eng,beam,#beams,torp,#torp, bla }
	    end;



      rm_ship=record
	    id,owner                      : integer;
	    fc                            : rm_FriendlyCodeType;
	    warp,wayX,wayY,locX,locY,eng,
	    hull,beamT,beamN,bays,torpT,
	    fish,tubes,mission,primen,
	    towed_ship,dam,crew,col       : integer;
	    name                          : array[1..20] of char;
	    fuel,trit,dur,moly,suppl      : integer;
	    dump                          : array[1..7] of integer;
	       {fuel,trit,dur,moly,col,suppl,planet_to_dump (00 for jetison)}
	    transf                        : array[1..7] of integer;
	       {fuel,trit,dur,moly,col,suppl,ship_to_transfer}
	    ship_to_intercept             : integer;
	    mc                            : integer;
	   end;

const
  NoNatives=0;
  Humanoid=1;
  Bovinoid=2;
  Reptilian=3;
  Avian=4;
  Amorphous=5;
  Insectoid=6;
  Amphibian=7;
  Ghipsoldal=8;
  Siliconoid=9;

{ ********************************************************
  * RANDMAX CORE TYPES AND VARIABLES                     *
  *                                                      *
  * The following types, constants and variables are     *
  * used by randmax.                                     *
  ********************************************************}

const
  RM_NUM_PLANETS=2047; {RANDMAX64: was 500}
  RM_NUM_SHIPS=2047; {RANDMAX64: was 999}
  RM_FC_LIMIT =  1000;
  rm_TAX_UNSPECIFIED = 0;
  rm_TAX_GROWTH = 1;
  rm_TAX_SAFE = 2;

  PI = 3.14159;

type

  { main randmax configuration }
  rm_RandmaxConfigType = record
    { colonist taxation }
    DoTaxColonists: Boolean;                { Tax colonists at all? }
    TaxColonistMethod: longint;             { growth/safetax }
    TaxColonistMinClans: longint;           { min clans before we start taxing }
    TaxColonistSafetaxTarget: longint;      { target happyness for safetax }
    ColonistMaxTax: longint;                { maximal tax rate }
    ColonistTaxRate: longint;               { config in percent }
    DoColonistOvertax: Boolean;             { . }
    MinColonistIncome: longint;             { minimal revenue before we start taxing }
    ClimateLimitsPopulationCol: Boolean;    { . }
    ClimateLimitCol: longint;               { limit if climate does not limit population }
    BorgAssimilationGrowtax: Boolean;       { Use growtax even if still assimilating }

    { native taxation }
    DoTaxNatives: Boolean;                  { Tax natives at all? }
    TaxNativesMethod: longint;              { growth/safetax }
    TaxNativesMinClans: longint;            { min clans before we start taxing }
    TaxNativesSafetaxTarget: longint;       { target happyness for safetax }
    NativesMaxTax: longint;                 { maximal tax rate }
    NativesTaxRate: longint;                { config in percent }
    MinNativesIncome: longint;              { minimal revenue before we start taxing }
    DoNativesOvertax: Boolean;              { . }
    ClimateLimitsPopulationNat: Boolean;    { . }
    ClimateLimitNat: longint;               { limit if climate does not limit population }

    { miscellaneous stuff }
    SwitchToSafeTaxThreshold: real;         { at which percentage of max pop do we switch from growth to safetax? }
    MinCollectPercentage : real;            { nt% value }
    MaxPlanetaryIncome: longint;            { . }
    DoRandomizeFriendlyCodes: Boolean;      { . }
    CrystalDesertAdvantage: Boolean;        { . }
    CrystalSinBehaviour: Boolean;           { . }
    MaxNumHsssShips: longint;               { . }
    HissEffectRate: longint;                { happiness bonus per hissing ship }
    IsWinplan: Boolean;                     { . }
  end;

var
  { main config }
  rm_RandmaxConfig: rm_RandmaxConfigType;

  { randmax orders }
  rm_PlanetOrders: array[0..RM_NUM_PLANETS] of rm_PlanetCommandLinePtr;
  rm_NumSafeFCs: integer;
  rm_SafeFCs: array[1..RM_FC_LIMIT] of rm_FriendlyCodeType;

  { technical stuff }
  rm_PlayerDirectory: String;
  rm_RandmaxIniName: String;
  rm_CommandLine: String;
  rm_Player: Integer;

{ *********************************************************
  * DATA ACCESSOR FUNCTIONS                               *
  *********************************************************}

function rm_InitPlayerData : Boolean;   { read global data }
function rm_WritePlayerData : Boolean;  { Write player data, including checksum correction }
procedure rm_GetPlanetData(pID: Integer; var pPlanet: rm_Planet);  { return the data of a single planet }
function rm_IsShipExist(pID: Integer): boolean;  { return true if a ship exists }
function rm_ShipOrbits(pShipID: Integer; pPlanetID: Integer): Boolean;  { return true if a ship orbits the given planet }
procedure rm_GetShipData(pID: Integer; var pShip: rm_Ship);   { return the data of a single ship }
function rm_IsBaseExist(pID: Integer): boolean;  { return true if a ship exists }
procedure rm_GetBaseData(pID: Integer; var pBase: rm_Base);    { return the data of a single base }
procedure rm_SetPlanetData(pID: Integer; pPlanet: rm_Planet);   { set the data of a single planet }
procedure rm_SetShipData(pID: Integer; pShip: rm_Ship);       { set the data of a single ship }
procedure rm_SetBaseData(pID: Integer; pBase: rm_Base);       { set the data of a single base }
procedure rm_LogMessage(pMessage: String);                        { print a message (default is stdout) }

{ *********************************************************
  * BUILD FUNCTIONS                                       *
  *********************************************************}
procedure rm_BuildFactories(pPlanetID: Integer; pFactories: Integer);
procedure rm_BuildMines(pPlanetID: Integer; pMines: Integer);
procedure rm_BuildDefense(pPlanetID: Integer; pDefense: Integer);
procedure rm_BuildSBDefense(pPlanetID: Integer; pDefense: Integer);
procedure rm_BuildSBFighters(pPlanetID: Integer; pFighters: Integer);


{ *********************************************************
  * RANDMAX HELPER FUNCTIONS                              *
  *********************************************************}

function rm_NativeHappyChange(pPlanetID : Integer; pTax: integer) : Integer;
function rm_ColonistHappyChange(pPlanetID : Integer; pTax: integer) : Integer;
function rm_NativeTaxToTarget(pPlanetID: Integer; pDesiredHappyChange: integer): Integer;
function rm_ColonistTaxToTarget(pPlanetID: Integer; pDesiredHappyChange: integer): Integer;
function rm_MaxColPopulation(pPlanetID : Integer) : integer;
function rm_ColGrowthRate(pPlanetID : Integer): real;
function rm_MaxNatPopulation(pPlanetID : Integer) : integer;
function rm_NatGrowthRate(pPlanetID : Integer): real;
function rm_ColIncome(pPlanetID: Integer; pTax: Integer): Integer;
function rm_NatIncome(pPlanetID: Integer; pTax: Integer): Integer;
function rm_HisssEffect(pPlanetID: Integer): Integer;
procedure rm_AddFriendlyCodeToList(pFC: rm_FriendlyCodeType);
procedure rm_AddDefaultFriendlyCodes;
function rm_DoesFCMatch(pFC, pPattern: rm_FriendlyCodeType): Boolean;
function rm_IsFCProtected(pFC: rm_FriendlyCodeType): Boolean;
function rm_GenerateRandomFC: rm_FriendlyCodeType;

function rm_MaxFactories(pPlanetID: Integer): Integer;
function rm_MaxMines(pPlanetID: Integer): Integer;
function rm_MaxDefense(pPlanetID: Integer): Integer;

{ *********************************************************
  * UTILITY FUNCTIONS                                     *
  *********************************************************}
function Min(i,j :longint) : longint;
function Max(i,j :longint) : longint;
function StrTok(pStr: String; pSeparators: String) : String;


implementation

{$ifdef RANDMAX_GUI}
uses randmax_gui;
{$endif}




{ **********************************************************
  * ACCESSOR FUNCTIONS                                     *
  *                                                        *
  * All access to the basic data will be done via these    *
  * accessor functions. Programs that want to use randmax  *
  * code will have to redefine these functions.            *
  *                                                        *
  * Currently the following compiler switches are known:   *
  * RANDMAX - the standalone randmax program               *
  * VPA     - VPA wrapper                                  *
 ***********************************************************}

{$ifdef RANDMAX}
{ Read player data }
function rm_InitPlayerData : Boolean;
begin
end;

{ Write player data, including checksum correction }
function rm_WritePlayerData : Boolean;
begin
end;

{ return the data of a single planet }
procedure rm_GetPlanetData(pID: Integer; var pPlanet: rm_Planet);
begin
end;

{ return true if a ship exists }
function rm_IsShipExist(pID: Integer): boolean;
begin
end;

function rm_ShipOrbits(pShipID: Integer; pPlanetID: Integer): Boolean;
begin
end;

{ return the data of a single ship }
procedure rm_GetShipData(pID: Integer; var pShip: rm_Ship);
begin
end;

{ return true if a base exists }
function rm_IsBaseExist(pID: Integer): boolean;
begin
end;

{ return the data of a single base }
procedure rm_GetBaseData(pID: Integer; var pBase: rm_Base);
begin
end;

{ set the data of a single planet }
procedure rm_SetPlanetData(pID: Integer; pPlanet: rm_Planet);
begin
end;

{ set the data of a single ship }
procedure rm_SetShipData(pID: Integer; pShip: rm_Ship);
begin
end;

{ set the data of a single base }
procedure rm_SetBaseData(pID: Integer; pBase: rm_Base);
begin
end;

{ print a message (default is stdout) }
procedure rm_LogMessage(pMessage: String);
begin
{$ifdef RANDMAX_GUI}
  frmRandmax.Log(pMessage);
{$else}
  writeln(pMessage);
{$endif}
end;
{$endif (ifdef RANDMAX)}


{$ifdef VPA}
{ duplicate the above functions for use in VPA }

{$endif (ifdef VPA)}


{ *********************************************************
  * RANDMAX BUILD  FUNCTIONS                              *
  *                                                       *
  * The following functions perform very simple building  *
  * tasks                                                 *
  *********************************************************}

{ **********************************************
  build up factories
  **********************************************}
procedure rm_BuildFactories(pPlanetID: Integer; pFactories: Integer);
var
  lPlanet: rm_planet;
  lNewStructures: Integer;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  lNewStructures := max(0, pFactories - lPlanet.Factories);
  lNewStructures := min(lNewStructures, lPlanet.Supplies);
  lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/4));
  lNewStructures := min(lNewStructures, rm_MaxFactories(pPlanetID));
  { sell supplies if necessary }
  if (lPlanet.MC < 3*lNewStructures) then begin
    lPlanet.Supplies := lPlanet.Supplies - (3*lNewStructures - lPlanet.MC);
    lPlanet.MC := lPlanet.MC + (3*lNewStructures - lPlanet.MC);
  end;

  lPlanet.MC := lPlanet.MC - 3*lNewStructures;
  lPlanet.Supplies := lPlanet.Supplies - lNewStructures;
  lPlanet.Factories := lPlanet.Factories + lNewStructures;
  rm_SetPlanetData(pPlanetID, lPlanet);
end;

{ **********************************************
  build up mines
  **********************************************}
procedure rm_BuildMines(pPlanetID: Integer; pMines: Integer);
var
  lPlanet: rm_planet;
  lNewStructures: Integer;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  lNewStructures := max(0, pMines - lPlanet.Mines);
  lNewStructures := min(lNewStructures, lPlanet.Supplies);
  lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/5));
  lNewStructures := min(lNewStructures, rm_MaxMines(pPlanetID));
  { sell supplies if necessary }
  if (lPlanet.MC < 4*lNewStructures) then begin
    lPlanet.Supplies := lPlanet.Supplies - (4*lNewStructures - lPlanet.MC);
    lPlanet.MC := lPlanet.MC + (4*lNewStructures - lPlanet.MC);
  end;

  lPlanet.MC := lPlanet.MC - 4*lNewStructures;
  lPlanet.Supplies := lPlanet.Supplies - lNewStructures;
  lPlanet.Mines := lPlanet.Mines + lNewStructures;
  rm_SetPlanetData(pPlanetID, lPlanet);
end;

{ **********************************************
  build up defense
  **********************************************}
procedure rm_BuildDefense(pPlanetID: Integer; pDefense: Integer);
var
  lPlanet: rm_planet;
  lNewStructures: Integer;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  lNewStructures := max(0, pDefense - lPlanet.Defense);
  lNewStructures := min(lNewStructures, lPlanet.Supplies);
  lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/11));
  lNewStructures := min(lNewStructures, rm_MaxDefense(pPlanetID));
  { sell supplies if necessary }
  if (lPlanet.MC < 10*lNewStructures) then begin
    lPlanet.Supplies := lPlanet.Supplies - (10*lNewStructures - lPlanet.MC);
    lPlanet.MC := lPlanet.MC + (10*lNewStructures - lPlanet.MC);
  end;

  lPlanet.MC := lPlanet.MC - 10*lNewStructures;
  lPlanet.Supplies := lPlanet.Supplies - lNewStructures;
  lPlanet.Defense := lPlanet.Defense + lNewStructures;
  rm_SetPlanetData(pPlanetID, lPlanet);
end;

{ **********************************************
  build up starbase defense
  **********************************************}
procedure rm_BuildSBDefense(pPlanetID: Integer; pDefense: Integer);
var
  lPlanet: rm_planet;
  lBase:   rm_base;
  lNewStructures: Integer;
begin
  if (not rm_IsBaseExist(pPlanetID))
  then exit;
  
  rm_GetPlanetData(pPlanetID, lPlanet);
  rm_GetBaseData(pPlanetID, lBase);
  lNewStructures := max(0, pDefense - lBase.Defense);
  lNewStructures := min(lNewStructures, lPlanet.Mined[3]);
  lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/10));
  lNewStructures := min(lNewStructures, 200);
  { sell supplies if necessary }
  if (lPlanet.MC < 10*lNewStructures) then begin
    lPlanet.Supplies := lPlanet.Supplies - (10*lNewStructures - lPlanet.MC);
    lPlanet.MC := lPlanet.MC + (10*lNewStructures - lPlanet.MC);
  end;

  lPlanet.MC := lPlanet.MC - 10*lNewStructures;
  lPlanet.Mined[3] := lPlanet.Mined[3] - lNewStructures;
  lBase.Defense := lBase.Defense + lNewStructures;
  rm_SetPlanetData(pPlanetID, lPlanet);
  rm_SetBaseData(pPlanetID, lBase);
end;

procedure rm_BuildSBFighters(pPlanetID: Integer; pFighters: Integer);
var
  lPlanet: rm_planet;
  lBase:   rm_base;
  lNewStructures: Integer;
begin
  if (not rm_IsBaseExist(pPlanetID))
  then exit;
  
  rm_GetPlanetData(pPlanetID, lPlanet);
  rm_GetBaseData(pPlanetID, lBase);
  lNewStructures := max(0, pFighters - lBase.Fighters);
  lNewStructures := min(lNewStructures, trunc(lPlanet.Mined[2]/3));
  lNewStructures := min(lNewStructures, trunc(lPlanet.Mined[4]/2));
  lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/100));
  lNewStructures := min(lNewStructures, 60);
  { sell supplies if necessary }
  if (lPlanet.MC < 100*lNewStructures) then begin
    lPlanet.Supplies := lPlanet.Supplies - (100*lNewStructures - lPlanet.MC);
    lPlanet.MC := lPlanet.MC + (100*lNewStructures - lPlanet.MC);
  end;

  lPlanet.MC := lPlanet.MC - 100*lNewStructures;
  lPlanet.Mined[2] := lPlanet.Mined[2] - 3*lNewStructures;
  lPlanet.Mined[4] := lPlanet.Mined[4] - 2*lNewStructures;
  lBase.Fighters := lBase.Fighters + lNewStructures;
  rm_SetPlanetData(pPlanetID, lPlanet);
  rm_SetBaseData(pPlanetID, lBase);
end;


 { ********************************************************
  * RANDMAX HELPER FUNCTIONS                              *
  *                                                       *
  * The following functions perform miscelleanous atomary *
  * tasks used by randmax                                 *
  *********************************************************}


{ **********************************************
  for a fixed planet, calculate native happy
  change for a given tax
  **********************************************}
function rm_NativeHappyChange(pPlanetID : Integer; pTax: integer) : Integer;
var
  lPlanet: rm_planet;
  lHappyChange: real;
  lGovm, lClans, lStructures, lTax: real;
   h,g,n,mf,tax     : real;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  lGovm       := lPlanet.Nat_govm;
  lClans      := lPlanet.natives;
  lStructures := lPlanet.Mines + lPlanet.Factories;
  lTax := pTax;

  lHappyChange :=   5
                  + lGovm/2
                  - sqrt(lClans/10000)
                  - (lStructures/200)
                  - (lTax*0.85);
  if (lPlanet.nat_type = Avian)
  then lHappyChange := lHappyChange + 5;

  rm_NativeHappyChange := trunc(lHappyChange);
end;

{ **********************************************
  for a fixed planet, calculate native happy
  change for a given tax
  **********************************************}
function rm_ColonistHappyChange(pPlanetID : Integer; pTax: integer) : Integer;
var
  lPlanet: rm_planet;
  lHappyChange: real;
  lClans, lStructures, lTax: real;
  lClimateModifier: real;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  lClans      := lPlanet.Clans;
  lStructures := lPlanet.Mines + lPlanet.Factories;
  lTax := pTax;

   if (rm_RandmaxConfig.CrystalDesertAdvantage AND (lPlanet.Owner=7))
   then lClimateModifier := abs(lPlanet.temp - 100)/66
   else lClimateModifier := abs(lPlanet.temp - 50)/33;

   lHappyChange :=   10
                   - sqrt(lClans/10000)
                   - lClimateModifier
                   - (lStructures/300)
                   - (lTax*0.8);
   rm_ColonistHappyChange := trunc(lHappyChange);
end;

{ **********************************************
  Calculate tax required for a certain happy
  change
  **********************************************}
function rm_NativeTaxToTarget(pPlanetID: Integer; pDesiredHappyChange: integer): Integer;
var
  lTax: Integer;
begin
  { not nice, but the easiest way to account for
    Tims trunc() rounding in happy change }
  lTax := 100;
  while((lTax > 0) and (rm_NativeHappyChange(pPlanetID, lTax) < pDesiredHappyChange))
  do dec(lTax);
  rm_NativeTaxToTarget := min(lTax, rm_RandmaxConfig.NativesMaxTax);
end;

{ **********************************************
  Calculate tax required for a certain happy
  change
  **********************************************}
function rm_ColonistTaxToTarget(pPlanetID: Integer; pDesiredHappyChange: integer): Integer;
var
  lTax: Integer;
begin
  { not nice, but the easiest way to account for
    Tims trunc() rounding in happy change }
  lTax := 100;
  while((lTax > 0) and (rm_ColonistHappyChange(pPlanetID, lTax) < pDesiredHappyChange))
  do dec(lTax);
  rm_ColonistTaxToTarget := min(lTax, rm_RandmaxConfig.ColonistMaxTax);
end;


{ **********************************************
  for a fixed planet, calculate population
  limit for colonists
  **********************************************}
function rm_MaxColPopulation(pPlanetID : Integer) : integer;
var
  lMaxClans: real;
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if not(rm_RandmaxConfig.ClimateLimitsPopulationCol) then begin
    lMaxClans := rm_RandmaxConfig.ClimateLimitCol;
  end
  else begin
    lMaxClans := round(100000*sin(lPlanet.temp*PI/100));
    if ((lPlanet.Owner = 7) and rm_RandmaxConfig.CrystalDesertAdvantage) then begin
      if rm_RandmaxConfig.CrystalSinBehaviour
      then lMaxClans := round(100000*sin(lPlanet.temp*PI/200))
      else lMaxClans := round(1000*lPlanet.temp);
    end;
  end;

  { Yeah, desert and arctic worlds are unhandled. Since the growth rate
    on these planets will be zero we don't care. }
  rm_MaxColPopulation := trunc(lMaxClans);
end;

{ **********************************************
  for a fixed planet, calculate population
  growth rate for colonists
  we are not concerned about happyness, just
  climate
  **********************************************}
function rm_ColGrowthRate(pPlanetID : Integer): real;
var
  lRate: real;
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  if (rm_RandmaxConfig.CrystalDesertAdvantage) and (lPlanet.owner = 7) then begin
    if (rm_RandmaxConfig.CrystalSinBehaviour) then begin
      if (lPlanet.temp < 15)
      then lRate := 0
      else lRate := 5*sin(lPlanet.temp * PI / 200);
    end
    else lRate := 5 * lPlanet.temp/100;
  end
  else begin
    if (lPlanet.temp < 15) or (lPlanet.temp > 84)
    then lRate := 0
    else lRate := 5*sin(lPlanet.temp * PI / 100);
  end;

  rm_ColGrowthRate := lRate;
end;


{ **********************************************
  for a fixed planet, calculate population
  limit for natives
  **********************************************}
function rm_MaxNatPopulation(pPlanetID : Integer) : integer;
var
  lMaxClans: real;
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  if not(rm_RandmaxConfig.ClimateLimitsPopulationNat) then begin
    lMaxClans := rm_RandmaxConfig.ClimateLimitNat;
  end
  else begin
    lMaxClans := trunc(156000.0*sin(lPlanet.temp * PI / 100));
    if ((lPlanet.nat_type = Siliconoid) and rm_RandmaxConfig.CrystalDesertAdvantage)
    then lMaxClans := 1000*lPlanet.temp;
  end;

  rm_MaxNatPopulation := trunc(lMaxClans);
end;

{ **********************************************
  for a fixed planet, calculate population
  growth rate for colonists
  we are not concerned about happyness, just
  climate
  **********************************************}
function rm_NatGrowthRate(pPlanetID : Integer): real;
var
  lRate: real;
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  if (rm_RandmaxConfig.CrystalDesertAdvantage) and (lPlanet.nat_type = Siliconoid)
  then lRate := 4*(lPlanet.temp/100)
  else lRate := 4*sin(lPlanet.temp * PI /100);

  rm_NatGrowthRate := lRate;
end;

{ **********************************************
  for a fixed planet, calculate colonist
  income for a given tax rate
  **********************************************}
function rm_ColIncome(pPlanetID: Integer; pTax: Integer): Integer;
var
  lPlanet: rm_planet;
  lIncome: real;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  lIncome := trunc((lPlanet.Clans * lPlanet.Col_Tax * 5 + 2500)/5000);
  rm_ColIncome := trunc((lIncome * rm_RandmaxConfig.ColonistTaxRate + 50)/100);
end;

{ **********************************************
  for a fixed planet, calculate native
  income for a given tax rate
  **********************************************}
function rm_NatIncome(pPlanetID: Integer; pTax: Integer): Integer;
var
  lPlanet: rm_planet;
  lIncome: longint;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  lIncome := trunc((lPlanet.Natives * lPlanet.nat_govm * lPlanet.nat_tax + 2500)/5000);
  if (lPlanet.nat_type = Insectoid)
  then lIncome := lIncome * 2;

  rm_NatIncome := trunc((lIncome * rm_RandmaxConfig.NativesTaxRate + 50)/100);
end;

{ **********************************************
  for a fixed planet, calculate
  the maximal number of factories
  **********************************************}
function rm_MaxFactories(pPlanetID: Integer): Integer;
var
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (lPlanet.Clans <= 100)
  then rm_MaxFactories := lPlanet.Clans
  else rm_MaxFactories := 100 + round(SQRT(lPlanet.Clans - 100));
end;

{ **********************************************
  for a fixed planet, calculate
  the maximal number of mines
  **********************************************}
function rm_MaxMines(pPlanetID: Integer): Integer;
var
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (lPlanet.Clans <= 200)
  then rm_MaxMines := lPlanet.Clans
  else rm_MaxMines := 200 + round(SQRT(lPlanet.Clans - 200));
end;


{ **********************************************
  for a fixed planet, calculate
  the maximal number of defense posts
  **********************************************}
function rm_MaxDefense(pPlanetID: Integer): Integer;
var
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (lPlanet.Clans <= 50)
  then rm_MaxDefense := lPlanet.Clans
  else rm_MaxDefense := 50 + round(SQRT(lPlanet.Clans - 50));
end;


{ ***************************************************
  return the happiness bonus from hisssing ships
  ***************************************************}
function rm_HisssEffect(pPlanetID: Integer): Integer;
var
  i: Integer;
  lEffect: Integer;
  lShip: rm_ship;
  lShipCount: Integer;
begin
  lEffect := 0;
  lShipCount := 0;
  for i:=1 to RM_NUM_SHIPS do begin
    if (rm_IsShipExist(i)) then begin
      rm_GetShipData(i, lShip);
      if (lShip.Owner = 2) and (lShip.Mission = 9) and (rm_ShipOrbits(i, pPlanetID) ) then begin
        inc(lShipCount);
        if (lShipCount <= rm_RandmaxConfig.MaxNumHsssShips)
        then lEffect := lEffect + rm_RandmaxConfig.HissEffectRate;
      end;
    end;
  end;
  rm_HisssEffect := lEffect;
end;

{ ***************************************************
  add a fc (pattern) to the protected list
  ***************************************************}
procedure rm_AddFriendlyCodeToList(pFC: rm_FriendlyCodeType);
begin
  if (rm_NumSafeFCs > RM_FC_LIMIT)
  then exit;

  inc(rm_NumSafeFCs);
  rm_SafeFCs[rm_NumSafeFCs] := pFC;
end;

{ ***************************************************
  add all default fc patterns to the protected list
  ***************************************************}
procedure rm_AddDefaultFriendlyCodes;
begin
  rm_AddFriendlyCodeToList('con');
  rm_AddFriendlyCodeToList('noc');
  rm_AddFriendlyCodeToList('bum');
  rm_AddFriendlyCodeToList('mf?');
  rm_AddFriendlyCodeToList('ATT');
  rm_AddFriendlyCodeToList('NUK');
  rm_AddFriendlyCodeToList('dmp');
  rm_AddFriendlyCodeToList('PB0');
  rm_AddFriendlyCodeToList('000');
end;


{ ***************************************************
  check if a friendly code matches another (pattern)
  ***************************************************}
function rm_DoesFCMatch(pFC, pPattern: rm_FriendlyCodeType): Boolean;
var
  lMatch: Boolean;
  i: Integer;
begin
  lMatch := True;
  for i := 1 to 3 do begin
    case pPattern[i] of
      '*': begin { match, terminate comparison }
             rm_DoesFCMatch := lMatch;
             exit;
           end;
      '?': ;       { match, do nothing }
      '0': lMatch := lMatch and (pFC[i] in ['0'..'9']);
      else lMatch := lMatch and (pFC[i] = pPattern[i]);
    end;
  end;
  rm_DoesFCMatch := lMatch;
end;

{ ***************************************************
  check if a friendly code matches an protected pattern
  ***************************************************}
function rm_IsFCProtected(pFC: rm_FriendlyCodeType): Boolean;
var
  i: Integer;
  lResult: Boolean;
begin
  lResult := False;
  for i:=1 to rm_NumSafeFCs do begin
    if (rm_DoesFCMatch(pFC, rm_SafeFCs[i]))
    then lResult := True;
  end;

  rm_IsFCProtected := lResult;
end;

{ ***************************************************
  check if a friendly code matches an protected pattern
  ***************************************************}
function rm_GenerateRandomFC: rm_FriendlyCodeType;
var
  i, lCount: Integer;
  lRet: rm_FriendlyCodeType;
begin
  lCount := 0;

  while(lCount < 1000) do begin
    for i:=1 to 3 do begin
      if (random(2) = 0)
      then lRet[i] := chr(random(26) + 65)
      else lRet[i] := chr(random(26) + 97);
    end;
    { return FC if it is not protected }
    if (not rm_IsFCProtected(lRet)) then begin
      rm_GenerateRandomFC := lRet;
      exit;
    end;
    inc(lCount);
  end;

  { no FC found in 1000 tries }
  rm_LogMessage('Could not generate an unprotected friendly code, please check if "???" or "*??" is among the reserved friendly codes');
  rm_GenerateRandomFC := lRet;
end;



function Min(i,j :longint) : longint;
begin
     if (i<j) then Min:=i
     else Min:=j;
end;

function Max(i,j :longint) : longint;
begin
     if (i>j) then Max:=i
     else Max:=j;
end;

Var
  mStrTokPos: Integer;
  mStrTokStr: String;

function StrTok(pStr: String; pSeparators: String) : String;
var lReturnStr: String;
begin
  if Length(pStr) > 0 then begin
    mStrTokPos := 1;
    mStrTokStr := pStr;
  end;
  lReturnStr := '';

  { skip blanks }
  while (mStrTokPos <= Length(mStrTokStr)) and (pos(mStrTokStr[mStrTokPos], pSeparators) > 0)
    do inc(mStrTokPos);

  { return next token }
  while (mStrTokPos <= Length(mStrTokStr)) and (pos(mStrTokStr[mStrTokPos], pSeparators) = 0)
  do begin
    lReturnStr := lReturnStr + mStrTokStr[mStrTokPos];
    inc(mStrTokPos);
  end;

  while (mStrTokPos <= Length(mStrTokStr)) and (pos(mStrTokStr[mStrTokPos], pSeparators) > 0)
  do inc(mStrTokPos);

  StrTok := lReturnStr;
end;

end.
