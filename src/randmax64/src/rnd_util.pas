{ Randmax64: 64-bit port and changes (C) 2026 by Steffen Frey (MPL 2.0, see ../LICENSE.txt). }
unit rnd_util;

interface


{$define RANDMAX}
{undef RANDMAX_GUI}
{undefine ECHOVIEW}

uses rnd_type;


var

  { RANDMAX64: True for a planets.nu game: structure limits are cut off, not rounded }
  rm_NuHost: Boolean;

  { randmax orders }
  rm_PlanetOrders: array[0..RM_NUM_PLANETS] of rm_PlanetCommandLinePtr;
  rm_NumSafeFCs: longint;
  rm_SafeFCs: array[1..RM_FC_LIMIT] of rm_FriendlyCodeType;
  


{ *********************************************************
  * DATA ACCESSOR FUNCTIONS                               *
  *********************************************************}
function rm_ShipOrbits(pShipID: Longint; pPlanetID: Longint): Boolean;  { return true if a ship orbits the given planet }
procedure rm_LogDebug(pMessage: String);                        { print a message (default is stdout) }
procedure rm_PrintPlanet(pPlanetID: Integer; pLogType: RM_LOG_TYPE);


{ *********************************************************
  * BUILD FUNCTIONS                                       *
  *********************************************************}
procedure rm_BuildFactories(pPlanetID: Longint; pFactories: Longint);
procedure rm_BuildMines(pPlanetID: Longint; pMines: Longint);
procedure rm_BuildDefense(pPlanetID: Longint; pDefense: Longint);
procedure rm_BuildSBDefense(pPlanetID: Longint; pDefense: Longint);
procedure rm_BuildSBFighters(pPlanetID: Longint; pFighters: Longint);
procedure rm_SellSupplies(pPlanetID: Longint; pMaxSupplies: Longint);


{ *********************************************************
  * RANDMAX HELPER FUNCTIONS                              *
  *********************************************************}

function rm_NativeHappyChange(pPlanetID : Longint; pTax: Longint) : Longint;
function rm_ColonistHappyChange(pPlanetID : Longint; pTax: Longint) : Longint;
function rm_NativeTaxToTarget(pPlanetID: Longint; pDesiredHappiness: Longint): Longint;
function rm_ColonistTaxToTarget(pPlanetID: Longint; pDesiredHappiness: Longint): Longint;
function rm_MaxColPopulation(pPlanetID : Longint) : Longint;
function rm_ColGrowthRate(pPlanetID : Longint): double;
function rm_MaxNatPopulation(pPlanetID : Longint) : Longint;
function rm_NatGrowthRate(pPlanetID : Longint): double;
function rm_ColIncome(pPlanetID: Longint; pTax: Longint): Longint;
function rm_NatIncome(pPlanetID: Longint; pTax: Longint): Longint;
function rm_Income(pPlanetID: Longint; pNatTax: Longint; pColTax: Longint): Longint;
function rm_NatIncomePerPercent(pPlanetID: Longint): Longint;
function rm_HisssEffect(pPlanetID: Longint): Longint;
procedure rm_AddFriendlyCodeToList(pFC: rm_FriendlyCodeType);
procedure rm_AddDefaultFriendlyCodes;
function rm_DoesFCMatch(pFC, pPattern: rm_FriendlyCodeType): Boolean;
function rm_IsFCProtected(pFC: rm_FriendlyCodeType): Boolean;
function rm_GenerateRandomFC(var pResult: rm_FriendlyCodeType): Boolean;

function rm_MaxFactories(pPlanetID: Longint): Longint;
function rm_MaxMines(pPlanetID: Longint): Longint;
function rm_MaxDefense(pPlanetID: Longint): Longint;

{ *********************************************************
  * UTILITY FUNCTIONS                                     *
  *********************************************************}
function Min(i,j :longint) : longint;
function Max(i,j :longint) : longint;
function StrTok(pStr: String; pSeparators: String) : String;


implementation

{$ifdef RANDMAX_GUI}
uses randmax_gui, sysutils;
{$endif}
{$ifdef ECHOVIEW}
[...]
{$endif}

{$ifdef RANDMAX_DOS}
uses rand_io;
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



function rm_ShipOrbits(pShipID: Longint; pPlanetID: Longint): Boolean;
begin
  rm_ShipOrbits := (    rm_IsShipExist(pShipID)
                   and rm_IsPlanetExist(pPlanetID)
                   and (ships[pShipID]^.locX = xyplan[pPlanetID][1])
                   and (ships[pShipID]^.locY = xyplan[pPlanetID][2]));
end;

procedure rm_LogDebug(pMessage: String);
begin
{$ifdef RANDMAX_GUI}
  frmRandmax.Log('DEBUG: ' + pMessage, RM_LOG);
{$else}
  writeln(pMessage);
{$endif}
end;

procedure rm_PrintPlanet(pPlanetID: Integer; pLogType: RM_LOG_TYPE);
var
  lPlanet: rm_planet;
  lBase:   rm_base;
  lStr:    String;
begin
  if (rm_IsBaseExist(pPlanetID))
  then rm_GetBaseData(pPlanetID, lBase);

  rm_GetPlanetData(pPlanetID, lPlanet);

  rm_LogMessage('Planet: ' + IntToStr(pPlanetID) + '  temp: ' +  IntToStr(100-lPlanet.temp), pLogType);
  if (lPlanet.natives > 0) then begin
    lStr := 'Nat pop: ' + IntToStr(lPlanet.natives) + ' max: ' + IntToStr(rm_MaxNatPopulation(pPlanetID));
    lStr := lStr +  '  happy: ' + IntToStr(lPlanet.nat_m) + '  tax: ' +  IntToStr(lPlanet.nat_tax);
    lStr := lStr +  '  happy change: ' + IntToStr(rm_NativeHappyChange(pPlanetID, lPlanet.nat_tax));
    rm_LogMessage(lStr, pLogType);
  end
  else rm_LogMessage('no natives', pLogType);

  lStr := 'Col pop: ' + IntToStr(lPlanet.clans) + ' max: ' + IntToStr(rm_MaxColPopulation(pPlanetID));
  lStr := lStr + '  happy: ' + IntToStr(lPlanet.col_m) + '  tax: ' +  IntToStr(lPlanet.col_tax);
  lStr := lStr + '  happy change: ' + IntToStr(rm_ColonistHappyChange(pPlanetID, lPlanet.col_tax));
  rm_LogMessage(lStr, pLogType);
  rm_LogMessage('N: ' + IntToStr(lPlanet.mined[1]) + '  T: ' + IntToStr(lPlanet.mined[2]) +
                '  D: ' + IntToStr(lPlanet.mined[3]) +  '  M: ' + IntToStr(lPlanet.mined[4]), pLogType);
  rm_LogMessage('f: ' + IntToStr(lPlanet.factories) + '  m: ' + IntToStr(lPlanet.mines) +
                '  d: ' + IntToStr(lPlanet.defense) +  '  supp: ' + IntToStr(lPlanet.supplies) +
                '  mc: ' + IntToStr(lPlanet.mc), pLogType);
  if (rm_IsBaseExist(pPlanetID))
  then rm_LogMessage('base defense: ' + IntToStr(lbase.defense) + '  fighters: ' + IntToStr(lBase.fighters), pLogType);
  rm_LogMessage('', pLogType);
end;

{$endif (ifdef RANDMAX)}


{$ifdef VPA}
{ duplicate the above functions for use in VPA }

{$endif (ifdef VPA)}

{$ifdef ECHOVIEW}
function rm_InitPlayerData(pSubdir: String; pPlayer: Integer) : Boolean;   { read global data }
begin
end;

function rm_WritePlayerData(pSubdir: String; pPlayer: Integer): Boolean;  { Write player data, including checksum correction }
begin
end;

procedure rm_GetPlanetData(pID: Longint; var pPlanet: rm_Planet);  { return the data of a single planet }
begin
end;

function rm_IsPlanetExist(pID: Longint): boolean;  { return true if a ship exists }
begin
end;

function rm_IsShipExist(pID: Longint): boolean;  { return true if a ship exists }
begin
end;

function rm_ShipOrbits(pShipID: Longint; pPlanetID: Longint): Boolean;  { return true if a ship orbits the given planet }
begin
end;

procedure rm_GetShipData(pID: Longint; var pShip: rm_Ship);   { return the data of a single ship }
begin
end;

function rm_IsBaseExist(pID: Longint): boolean;  { return true if a ship exists }
begin
end;

procedure rm_GetBaseData(pID: Longint; var pBase: rm_Base);    { return the data of a single base }
begin
end;

procedure rm_SetPlanetData(pID: Longint; pPlanet: rm_Planet);   { set the data of a single planet }
begin
end;

procedure rm_SetShipData(pID: Longint; pShip: rm_Ship);       { set the data of a single ship }
begin
end;

procedure rm_SetBaseData(pID: Longint; pBase: rm_Base);       { set the data of a single base }
begin
end;

procedure rm_LogMessage(pMessage: String);                        { print a message (default is stdout) }
begin
end;

procedure rm_LogDebug(pMessage: String);                        { print a message (default is stdout) }
begin
end;

procedure rm_PrintPlanet(pPlanetID: Integer);
begin
end;

{$endif (ifdef ECHOVIEW)}

{ *********************************************************
  * RANDMAX BUILD  FUNCTIONS                              *
  *                                                       *
  * The following functions perform very simple building  *
  * tasks                                                 *
  *********************************************************}

{ **********************************************
  build up factories
  **********************************************}
procedure rm_BuildFactories(pPlanetID: Longint; pFactories: Longint);
var
  lPlanet: rm_planet;
  lNewStructures: Longint;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  lNewStructures := max(0, pFactories - lPlanet.Factories);
  
  if rm_RandmaxConfig.DefaultNUNoSupplies then begin     {Quapla uses No supplies}
    lNewStructures := min(lNewStructures, trunc((lPlanet.MC)/4));
    lNewStructures := min(lNewStructures, rm_MaxFactories(pPlanetID) - lPlanet.Factories);
  end else begin
    lNewStructures := min(lNewStructures, lPlanet.Supplies);
    lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/4));
    lNewStructures := min(lNewStructures, rm_MaxFactories(pPlanetID) - lPlanet.Factories);
    { sell supplies if necessary }
    if (lPlanet.MC < 3*lNewStructures) then begin
      lPlanet.Supplies := lPlanet.Supplies - (3*lNewStructures - lPlanet.MC);
      lPlanet.MC := lPlanet.MC + (3*lNewStructures - lPlanet.MC);
    end;
  end;
  
  lNewStructures := max(lNewStructures, 0);

  if (lNewStructures > 0) then
    rm_LogMessage('building ' + IntToStr(lNewStructures) + ' factories on planet ' + IntToStr(pPlanetID)+ 
                    ' from '+IntToStr(lPlanet.MC)+'$ and '+IntToStr(lPlanet.Supplies)+
                    'S - NU-No-Supp: '+ BoolToStr(rm_RandmaxConfig.DefaultNUNoSupplies), RM_PROCESS);
  
  if rm_RandmaxConfig.DefaultNUNoSupplies then    {Quapla uses No supplies}
    lPlanet.MC := lPlanet.MC - 4*lNewStructures
  else begin
    lPlanet.MC := lPlanet.MC - 3*lNewStructures;
    lPlanet.Supplies := lPlanet.Supplies - lNewStructures;
  end;
  lPlanet.Factories := lPlanet.Factories + lNewStructures;
  
  rm_SetPlanetData(pPlanetID, lPlanet);
end;

{ **********************************************
  build up mines
  **********************************************}
procedure rm_BuildMines(pPlanetID: Longint; pMines: Longint);
var
  lPlanet: rm_planet;
  lNewStructures: Longint;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  lNewStructures := max(0, pMines - lPlanet.Mines);
  
  if rm_RandmaxConfig.DefaultNUNoSupplies then begin     {Quapla uses No supplies}
    lNewStructures := min(lNewStructures, trunc((lPlanet.MC)/5));
    lNewStructures := min(lNewStructures, rm_MaxMines(pPlanetID)  - lPlanet.Mines);  
  end else begin 
    lNewStructures := min(lNewStructures, lPlanet.Supplies);
    lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/5));
    lNewStructures := min(lNewStructures, rm_MaxMines(pPlanetID)  - lPlanet.Mines);
    { sell supplies if necessary }
    if (lPlanet.MC < 4*lNewStructures) then begin
      lPlanet.Supplies := lPlanet.Supplies - (4*lNewStructures - lPlanet.MC);
      lPlanet.MC := lPlanet.MC + (4*lNewStructures - lPlanet.MC);
    end;
  end;
  
  lNewStructures := max(lNewStructures, 0);

  if (lNewStructures > 0) then
    rm_LogMessage('building ' + IntToStr(lNewStructures) + ' mines on planet ' + IntToStr(pPlanetID)+ 
                    ' from '+IntToStr(lPlanet.MC)+'$ and '+IntToStr(lPlanet.Supplies)+
                    'S - NU-No-Supp: '+ BoolToStr(rm_RandmaxConfig.DefaultNUNoSupplies), RM_PROCESS);

  if rm_RandmaxConfig.DefaultNUNoSupplies then      {Quapla uses No supplies}
    lPlanet.MC := lPlanet.MC - 5*lNewStructures
  else begin
    lPlanet.MC := lPlanet.MC - 4*lNewStructures;
    lPlanet.Supplies := lPlanet.Supplies - lNewStructures;
  end;
  
  lPlanet.Mines := lPlanet.Mines + lNewStructures;
  rm_SetPlanetData(pPlanetID, lPlanet);
end;

{ **********************************************
  build up defense
  **********************************************}
procedure rm_BuildDefense(pPlanetID: Longint; pDefense: Longint);
var
  lPlanet: rm_planet;
  lNewStructures: Longint;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  lNewStructures := max(0, pDefense - lPlanet.Defense);
  
  if rm_RandmaxConfig.DefaultNUNoSupplies then begin      {Quapla uses No supplies}
    lNewStructures := min(lNewStructures, trunc((lPlanet.MC)/11));
    lNewStructures := min(lNewStructures, rm_MaxDefense(pPlanetID) - lPlanet.Defense);
  end else begin
    lNewStructures := min(lNewStructures, lPlanet.Supplies);
    lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/11));
    lNewStructures := min(lNewStructures, rm_MaxDefense(pPlanetID) - lPlanet.Defense);
    { sell supplies if necessary }
    if (lPlanet.MC < 10*lNewStructures) then begin
      lPlanet.Supplies := lPlanet.Supplies - (10*lNewStructures - lPlanet.MC);
      lPlanet.MC := lPlanet.MC + (10*lNewStructures - lPlanet.MC);
    end;
  end;
  lNewStructures := max(lNewStructures, 0);
  
  if (lNewStructures > 0) then 
      rm_LogMessage('building ' + IntToStr(lNewStructures) + ' defense posts on planet ' + IntToStr(pPlanetID)+ 
                    ' from '+IntToStr(lPlanet.MC)+'$ and '+IntToStr(lPlanet.Supplies)+
                    'S - NU-No-Supp: '+ BoolToStr(rm_RandmaxConfig.DefaultNUNoSupplies), RM_PROCESS);

  if rm_RandmaxConfig.DefaultNUNoSupplies then       {Quapla uses No supplies}
    lPlanet.MC := lPlanet.MC - 11*lNewStructures
  else begin
    lPlanet.MC := lPlanet.MC - 10*lNewStructures;
    lPlanet.Supplies := lPlanet.Supplies - lNewStructures;
  end;
  
  lPlanet.Defense := lPlanet.Defense + lNewStructures;
  rm_SetPlanetData(pPlanetID, lPlanet);
end;

{ **********************************************
  build up starbase defense
  **********************************************}
procedure rm_BuildSBDefense(pPlanetID: Longint; pDefense: Longint);
var
  lPlanet: rm_planet;
  lBase:   rm_base;
  lNewStructures: Longint;
begin
  if (not rm_IsBaseExist(pPlanetID))
  then exit;
  
  rm_GetPlanetData(pPlanetID, lPlanet);
  rm_GetBaseData(pPlanetID, lBase);
  lNewStructures := max(0, pDefense - lBase.Defense);
  lNewStructures := min(lNewStructures, lPlanet.Mined[3]);
  if rm_RandmaxConfig.DefaultNUNoSupplies then
    lNewStructures := min(lNewStructures, trunc((lPlanet.MC)/10))
  else begin
    lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/10));
      { sell supplies if necessary }
    if (lPlanet.MC < 10*lNewStructures) then begin
      lPlanet.Supplies := lPlanet.Supplies - (10*lNewStructures - lPlanet.MC);
      lPlanet.MC := lPlanet.MC + (10*lNewStructures - lPlanet.MC);
    end;
  end;
  lNewStructures := min(lNewStructures, 200- lBase.Defense);
  lNewStructures := max(lNewStructures, 0);

  if (lNewStructures > 0)
  then rm_LogMessage('building ' + IntToStr(lNewStructures) + ' base defense posts on base ' + IntToStr(pPlanetID),
                     RM_PROCESS);

  lPlanet.MC := lPlanet.MC - 10*lNewStructures;
  lPlanet.Mined[3] := lPlanet.Mined[3] - lNewStructures;
  lBase.Defense := lBase.Defense + lNewStructures;
  rm_SetPlanetData(pPlanetID, lPlanet);
  rm_SetBaseData(pPlanetID, lBase);
end;

{ **********************************************
  build up starbase fighters
  **********************************************}
procedure rm_BuildSBFighters(pPlanetID: Longint; pFighters: Longint);
var
  lPlanet: rm_planet;
  lBase:   rm_base;
  lNewStructures: Longint;
begin
  if (not rm_IsBaseExist(pPlanetID))
  then exit;

  rm_GetPlanetData(pPlanetID, lPlanet);
  rm_GetBaseData(pPlanetID, lBase);
  lNewStructures := max(0, pFighters - lBase.Fighters);
  lNewStructures := min(lNewStructures, trunc(lPlanet.Mined[2]/3));
  lNewStructures := min(lNewStructures, trunc(lPlanet.Mined[4]/2));
  if rm_RandmaxConfig.DefaultNUNoSupplies then
    lNewStructures := min(lNewStructures, trunc((lPlanet.MC)/100))
  else begin
    lNewStructures := min(lNewStructures, trunc((lPlanet.Supplies + lPlanet.MC)/100));
    { sell supplies if necessary }
    if (lPlanet.MC < 100*lNewStructures) then begin
      lPlanet.Supplies := lPlanet.Supplies - (100*lNewStructures - lPlanet.MC);
      lPlanet.MC := lPlanet.MC + (100*lNewStructures - lPlanet.MC);
    end;
  end;
  lNewStructures := min(lNewStructures, 60 - lBase.Fighters);
  lNewStructures := max(lNewStructures, 0);

  if (lNewStructures > 0)
  then rm_LogMessage('building ' + IntToStr(lNewStructures)  + ' fighters on base ' + IntToStr(pPlanetID), RM_PROCESS);

  lPlanet.MC := lPlanet.MC - 100*lNewStructures;
  lPlanet.Mined[2] := lPlanet.Mined[2] - 3*lNewStructures;
  lPlanet.Mined[4] := lPlanet.Mined[4] - 2*lNewStructures;
  lBase.Fighters := lBase.Fighters + lNewStructures;
  rm_SetPlanetData(pPlanetID, lPlanet);
  rm_SetBaseData(pPlanetID, lBase);
end;


{ **********************************************
  sell supplies
  **********************************************}
procedure rm_SellSupplies(pPlanetID: Longint; pMaxSupplies: Longint);
var
  lPlanet: rm_planet;
begin
  if rm_RandmaxConfig.DefaultNUNoSupplies then exit;
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (lPlanet.Supplies > pMaxSupplies) then begin
    if (lPlanet.Supplies - pMaxSupplies > 0) then begin
      writeln('selling ' ,  (lPlanet.Supplies - pMaxSupplies) , ' supplies on planet ' , (pPlanetID));
      rm_LogMessage('selling ' +  IntToStr(lPlanet.Supplies - pMaxSupplies) + ' supplies on planet ' + 
        IntToStr(pPlanetID),RM_PROCESS);
      lPlanet.mc := lPlanet.mc + (lPlanet.Supplies - pMaxSupplies);
      lPlanet.Supplies := pMaxSupplies;
    end;
  end;
  rm_SetPlanetData(pPlanetID, lPlanet);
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
function rm_NativeHappyChange(pPlanetID : Longint; pTax: Longint) : Longint;
var
  lPlanet: rm_planet;
  lHappyChange: double;
  lGovm, lClans, lStructures, lTax: longint;  {Quapla 2018}
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  lGovm       := lPlanet.Nat_govm;
  lClans      := lPlanet.natives;
  lStructures := lPlanet.Mines + lPlanet.Factories;
  lTax := pTax;
  
  if lClans<0 then lClans:=0;
  
  {writeln('lGovm:',int(lGovm),' lClans:',int(lClans),' lStructures:',int(lStructures),' lTax:',int(lTax));}
  { RANDMAX64: V3.4 had "if DefaultUSENU then" in front of this formula, which left
    the value undefined for all other hosts.  The formula is the same for every host. }
  lHappyChange :=   5
                  + lGovm/2
                  - sqrt(lClans/10000)
                  - (lStructures/200)
                  - (lTax*0.85);
  if (lPlanet.nat_type = Avian)
  then lHappyChange := lHappyChange + 10;

  rm_NativeHappyChange := trunc(lHappyChange);
end;

{ **********************************************
  for a fixed planet, calculate native happy
  change for a given tax
  **********************************************}
function rm_ColonistHappyChange(pPlanetID : Longint; pTax: Longint) : Longint;
var
  lPlanet: rm_planet;
  lHappyChange: double;
  lClans, lStructures, lTax: longint;
  lClimateModifier: double;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  lClans      := lPlanet.Clans;
  lStructures := lPlanet.Mines + lPlanet.Factories;
  lTax := pTax;

{**** Not sure about this....
   if (rm_RandmaxConfig.CrystalDesertAdvantage AND (lPlanet.Owner=7))
   then lClimateModifier := lPlanet.temp/66
   else lClimateModifier := abs(lPlanet.temp - 50)/33;
****}

   if (rm_RandmaxConfig.CrystalDesertAdvantage AND (lPlanet.Owner=7))
   then lClimateModifier := abs(100 - lPlanet.temp)/33
   else lClimateModifier := abs( 50 - lPlanet.temp)/33;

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
function rm_NativeTaxToTarget(pPlanetID: Longint; pDesiredHappiness: Longint): Longint;
var
  lTax: Longint;
  lPlanet: rm_planet;
begin
   rm_GetPlanetData(pPlanetID, lPlanet);
 { not nice, but the easiest way to account for
    Tims trunc() rounding in happy change }
  lTax := 100;
  while((lTax > 0)
       and (lPlanet.nat_m + rm_NativeHappyChange(pPlanetID, lTax)  + rm_HisssEffect(pPlanetID) < pDesiredHappiness))
  do dec(lTax);
  rm_NativeTaxToTarget := min(lTax, rm_RandmaxConfig.DefaultNatTax.MaxTax);
end;

{ **********************************************
  Calculate tax required for a certain happy
  change
  **********************************************}
function rm_ColonistTaxToTarget(pPlanetID: Longint; pDesiredHappiness: Longint): Longint;
var
  lTax: Longint;
  lPlanet: rm_planet;
  lCurrHappy: Integer;
begin
   rm_GetPlanetData(pPlanetID, lPlanet);
  { not nice, but the easiest way to account for
    Tims trunc() rounding in happy change }
  lTax := 100;
  { The current happiness is min(col_m + HisssEffect, 100) }
  lCurrHappy := min(lPlanet.col_m + rm_HisssEffect(pPlanetID), 100);
  while((lTax > 0) and (lCurrHappy + rm_ColonistHappyChange(pPlanetID, lTax) < pDesiredHappiness))
  do dec(lTax);
  rm_ColonistTaxToTarget := min(lTax, rm_RandmaxConfig.DefaultColTax.MaxTax);
end;


{ **********************************************
  for a fixed planet, calculate population
  limit for colonists
  **********************************************}
function rm_MaxColPopulation(pPlanetID : Longint) : Longint;
var
  lMaxClans: double;
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (not rm_RandmaxConfig.DefaultColTax.ClimateLimitsPopulation) then begin
    lMaxClans := rm_RandmaxConfig.DefaultColTax.ClimateLimit;
  end
  else begin
    lMaxClans := round(100000*sin(lPlanet.temp*PI/100));
    if ((lPlanet.Owner = 7) and rm_RandmaxConfig.CrystalDesertAdvantage) then begin
      if rm_RandmaxConfig.CrystalSinBehaviour
      then lMaxClans := round(100000*sin((100-lPlanet.temp)*PI/200))
      else lMaxClans := round(1000*(100-lPlanet.temp));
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
function rm_ColGrowthRate(pPlanetID : Longint): double;
var
  lRate: double;
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  if (rm_RandmaxConfig.CrystalDesertAdvantage) and (lPlanet.owner = 7) then begin
    if (rm_RandmaxConfig.CrystalSinBehaviour) then begin
      if ((100-lPlanet.temp) < 15)
      then lRate := 0
      else lRate := 5*sin((100-lPlanet.temp) * PI / 200);
    end
    else lRate := 5 * (100-lPlanet.temp)/100;
  end
  else begin
    if ((100-lPlanet.temp) < 15) or ((100-lPlanet.temp) > 84)
    then lRate := 0
    else lRate := 5*sin((100-lPlanet.temp) * PI / 100);
  end;

  rm_ColGrowthRate := lRate;
end;


{ **********************************************
  for a fixed planet, calculate population
  limit for natives
  **********************************************}
function rm_MaxNatPopulation(pPlanetID : Longint) : Longint;
var
  lMaxClans: double;
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  if not(rm_RandmaxConfig.DefaultNatTax.ClimateLimitsPopulation) then begin
    lMaxClans := rm_RandmaxConfig.DefaultNatTax.ClimateLimit;
  end
  else begin
    lMaxClans := trunc(156000.001*sin((100-lPlanet.temp) * PI / 100));
    if ((lPlanet.nat_type = Siliconoid) and rm_RandmaxConfig.CrystalDesertAdvantage)
    then lMaxClans := 1000.0*(100-lPlanet.temp);
  end;

  rm_MaxNatPopulation := trunc(lMaxClans);
end;

{ **********************************************
  for a fixed planet, calculate population
  growth rate for colonists
  we are not concerned about happyness, just
  climate
  **********************************************}
function rm_NatGrowthRate(pPlanetID : Longint): double;
var
  lRate: double;
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  if (rm_RandmaxConfig.CrystalDesertAdvantage) and (lPlanet.nat_type = Siliconoid)
  then lRate := 4*((100-lPlanet.temp)/100)
  else lRate := 4*sin((100-lPlanet.temp) * PI /100);

  rm_NatGrowthRate := lRate;
end;

{ **********************************************
  for a fixed planet, calculate colonist
  income for a given tax rate
  **********************************************}
function rm_ColIncome(pPlanetID: Longint; pTax: Longint): Longint;
var
  lPlanet: rm_planet;
  lIncome: double;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  lIncome := trunc((lPlanet.Clans * pTax * 5 + 2500)/5000);
  rm_ColIncome := trunc((lIncome * rm_RandmaxConfig.DefaultColTax.TaxRate + 50)/100);
end;

{ **********************************************
  for a fixed planet, calculate native
  income for a given tax rate
  **********************************************}
function rm_NatIncome(pPlanetID: Longint; pTax: Longint): Longint;
var
  lPlanet: rm_planet;
  lIncome: longint;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  lIncome := trunc((lPlanet.Natives * lPlanet.nat_govm * pTax + 2500)/5000);
  lIncome := min(lIncome, lPlanet.clans);
  if (lPlanet.nat_type = Insectoid)
  then lIncome := lIncome * 2;

  rm_NatIncome := trunc((lIncome * rm_RandmaxConfig.DefaultNatTax.TaxRate + 50)/100);
end;

{ **********************************************
  for a fixed planet, calculate total income
  **********************************************}
function rm_Income(pPlanetID: Longint; pNatTax: Longint; pColTax: Longint): Longint;
var
  lIncome: longint;
begin
  lIncome := min(rm_RandmaxConfig.MaxPlanetaryIncome,
                   rm_ColIncome(pPlanetID, pColTax) + rm_NatIncome(pPlanetID, pNatTax));
  rm_Income := lIncome;
end;



{ **********************************************
  for a fixed planet, calculate native
  income for 1% tax, not taking into ccount the number of clans
  **********************************************}
function rm_NatIncomePerPercent(pPlanetID: Longint): Longint;
var
  lPlanet: rm_planet;
  lIncome: longint;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  lIncome := trunc((lPlanet.Natives * lPlanet.nat_govm + 2500)/5000);
  if (lPlanet.nat_type = Insectoid)
  then lIncome := lIncome * 2;

  rm_NatIncomePerPercent := trunc((lIncome * rm_RandmaxConfig.DefaultNatTax.TaxRate + 50)/100);
end;

{ RANDMAX64: THost and PHost round the root, planets.nu cuts it off }
function rm_StructRound(pValue: Double): Longint;
begin
  if rm_NuHost or rm_RandmaxConfig.DefaultUseNU   { V3.4: -x / unu, or planets.nu detected }
  then rm_StructRound := trunc(pValue)
  else rm_StructRound := round(pValue);
end;

{ **********************************************
  for a fixed planet, calculate
  the maximal number of factories
  **********************************************}
function rm_MaxFactories(pPlanetID: Longint): Longint;
var
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (lPlanet.Clans <= 100)
  then rm_MaxFactories := lPlanet.Clans
  else rm_MaxFactories := 100 + rm_StructRound(SQRT(lPlanet.Clans - 100));
end;

{ **********************************************
  for a fixed planet, calculate
  the maximal number of mines
  **********************************************}
function rm_MaxMines(pPlanetID: Longint): Longint;
var
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (lPlanet.Clans <= 200)
  then rm_MaxMines := lPlanet.Clans
  else rm_MaxMines := 200 + rm_StructRound(SQRT(lPlanet.Clans - 200));
end;


{ **********************************************
  for a fixed planet, calculate
  the maximal number of defense posts
  **********************************************}
function rm_MaxDefense(pPlanetID: Longint): Longint;
var
  lPlanet: rm_planet;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (lPlanet.Clans <= 50)
  then rm_MaxDefense := lPlanet.Clans
  else rm_MaxDefense := 50 + rm_StructRound(SQRT(lPlanet.Clans - 50));
end;


{ ***************************************************
  return the happiness bonus from hisssing ships
  ***************************************************}
function rm_HisssEffect(pPlanetID: Longint): Longint;
var
  i: Longint;
  lEffect: Longint;
  lShip: rm_ship;
  lShipCount: Longint;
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
  i: Longint;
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
  i: Longint;
  lResult: Boolean;
begin
  lResult := False;
  for i:=1 to rm_NumSafeFCs do begin
    if (rm_DoesFCMatch(pFC, rm_SafeFCs[i]))
    then lResult := True;
  end;
  { mfX friendly code }
  if (pFC[1] = 'm') and (pFC[2] = 'f')
  then lResult := True;

  rm_IsFCProtected := lResult;
end;

{ ***************************************************
  check if a friendly code matches an protected pattern
  ***************************************************}
function rm_GenerateRandomFC(var pResult: rm_FriendlyCodeType): Boolean;
var
  i, lCount: Longint;
begin
  lCount := 0;

  while(lCount < 1000) do begin
    for i:=1 to 3 do begin
      if (random(2) = 0)
      then pResult[i] := chr(random(26) + 65)
      else pResult[i] := chr(random(26) + 97);
    end;
    { return FC if it is not protected }
    if (not rm_IsFCProtected(pResult)) then begin
      rm_GenerateRandomFC := True;
      exit;
    end;
    inc(lCount);
  end;

  { no FC found in 1000 tries }
  rm_LogMessage('Could not generate an unprotected friendly code.', RM_LOG);
  rm_LogMessage('Please check if "???" or "*??" is among the reserved friendly codes', RM_LOG);
  rm_GenerateRandomFC := False;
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
  mStrTokPos: Longint;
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
