{ Randmax64: 64-bit port and changes (C) 2026 by Steffen Frey (MPL 2.0, see ../LICENSE.txt). }
{$define RANDMAX}
{$define RANDMAX_DOS}

{$ifdef RANDMAX_GUI}
unit RANDMAX;

interface

function rm_Main(pCommandline: String): Boolean;

implementation

uses randmax_gui, rnd_util, rnd_type, sysutils, rand_io, dialogs;
{$else}
program RandMAX (input,output);

uses rnd_util, rnd_type, rand_io, dos;
{$endif}

var
 { technical stuff }
  rm_CommandLine: String;
  rm_PlayerDirectory: String;
  rm_Player: longint;
  
const rm_RandmaxIniName : String = 'randmax.ini';



{ ********************************************************
  * RANDMAX CORE FUNCTIONS                               *
  *                                                      *
  * The following functions control the main randmax     *
  * behaviour.                                           *
  ********************************************************}


{ ****************************
  Init default configuration
  ****************************}
procedure rm_InitRandmax;
begin
  randomize;
  { Friendly Codes }
  rm_NumSafeFCs := 0;
  
  { config }
  with rm_RandmaxConfig do begin
    BorgAssimilationGrowtax := True;        { Use growtax even if still assimilating }

    { miscellaneous stuff }
    SwitchToSafeTaxThreshold := 0.9;        { at which percentage of max pop do we switch from growth to safetax? }
    MinCollectPercentage := 0.5;            { nt% value }
    MaxPlanetaryIncome := 5000;             { . }
    MaxNumHsssShips := 10;                  { . }
    DoRandomizeFriendlyCodes := True;       { . }
    CrystalDesertAdvantage := True;         { . }
    CrystalSinBehaviour := True;            { . }
    HissEffectRate := 5;                    { . }
    IsWinplan := False;                     { . }
    IsVerbose := False;                     { . }
    with DefaultColTax do begin
      TaxMethod := RM_TAX_GROWTH;
      MinClans  := 1;
      SafetaxTarget := 40;
      MaxTax := 100;
      DoOvertax := True;
      MinIncome := 1;
      TaxRate := 100;
      ClimateLimitsPopulation := True;
      ClimateLimit:= 10;
    end;
    DefaultNatTax := DefaultColTax;
  end; { with rm_RandmaxConfig }
end;


{ **********************************************
  process a 3rd-section order
  **********************************************}
procedure HandleS3Command(pCommand: String; pBoolParam: Boolean; pIntParam: longint);
begin
  with rm_RandmaxConfig do begin
    pCommand := LowerCase(pCommand);
    
    if rm_RandmaxConfig.IsVerbose then begin
      if (length(pCommand)>0) then begin 
        write(pCommand);
        if pIntParam>0 then write(' ',pIntParam) else
                            write(' ',pBoolParam);
        writeln('');
      end;
    end;

    if (pCommand = 'ctx') then begin
      if (pBoolParam) then begin
        DefaultColTax.TaxMethod  := RM_TAX_GROWTH;
        if (pIntParam >= 0) then begin
          if (pIntParam <= 10)
          then DefaultColTax.MinClans := pIntParam * 10000
          else DefaultColTax.MinClans := pIntParam;
        end;
      end
      else DefaultColTax.TaxMethod  := RM_TAX_NONE;
    end;

    if (pCommand = 'ntx') then begin
      DefaultNatTax.TaxMethod  := RM_TAX_GROWTH;
      if (pBoolParam) then begin
        DefaultNatTax.TaxMethod  := RM_TAX_GROWTH;
        if (pIntParam >= 0) then begin
          if (pIntParam <= 10)
          then DefaultNatTax.MinClans := pIntParam * 10000
          else DefaultNatTax.MinClans := pIntParam;
        end;
      end
      else DefaultNatTax.TaxMethod  := RM_TAX_NONE;
    end;

    if (pCommand = 'cts') then begin
      DefaultColTax.TaxMethod  := RM_TAX_SAFE;
      if (pBoolParam) then begin
        if (pIntParam >= 0) then begin
          if (pIntParam <= 10)
          then DefaultColTax.MinClans := pIntParam * 10000
          else DefaultColTax.MinClans := pIntParam;
        end;
      end
      else DefaultColTax.TaxMethod  := RM_TAX_NONE;
    end;

    if (pCommand = 'nts') then begin
      DefaultNatTax.TaxMethod  := RM_TAX_SAFE;
      if (pBoolParam) then begin
        if (pIntParam >= 0) then begin
          if (pIntParam <= 10)
          then DefaultNatTax.MinClans := pIntParam * 10000
          else DefaultNatTax.MinClans := pIntParam;
        end;
      end
      else DefaultNatTax.TaxMethod  := RM_TAX_NONE;
    end;

    if (pCommand = 'cth') and (pIntParam >= 0)
    then DefaultColTax.SafetaxTarget := pIntParam;

    if (pCommand = 'nth') and (pIntParam >= 0)
    then DefaultNatTax.SafetaxTarget := pIntParam;

    if (pCommand = 'gst') and (pIntParam >= 0) and (pIntParam <= 100)
    then SwitchToSafeTaxThreshold := pIntParam/100;

    if (pCommand = 'nt%') and (pIntParam >= 0) and (pIntParam <= 100)
    then MinCollectPercentage := pIntParam/100;

    if (pCommand = 'mnt') and (pIntParam >= 0)
    then DefaultNatTax.MaxTax := pIntParam;

    if (pCommand = 'mct') and (pIntParam >= 0)
    then DefaultColTax.MaxTax := pIntParam;

    if (pCommand = 'mmc') and (pIntParam > 0)
    then MaxPlanetaryIncome := pIntParam;

    if (pCommand = 'mnc') and (pIntParam >= 0)
    then DefaultNatTax.MinClans := pIntParam;

    if (pCommand = 'mcc') and (pIntParam >= 0)
    then DefaultColTax.MinClans := pIntParam;

    if (pCommand = 'mcm') and (pIntParam >= 0)
    then DefaultColTax.MinIncome := pIntParam;

    if (pCommand = 'mnm') and (pIntParam >= 0)
    then DefaultNatTax.MinIncome := pIntParam;

    if (pCommand = 'hca')
    then {ignore};

    if (pCommand = 'not')
    then DefaultNatTax.DoOvertax := pBoolParam;

    if (pCommand = 'cot')
    then DefaultColTax.DoOvertax := pBoolParam;

    if (pCommand = 'rno')
    then DoRandomizeFriendlyCodes := not(pBoolParam);

    if (pCommand = 'ssp') then begin
      DoSellSupplies  := pBoolParam;
      if (pIntParam >= 0)
      then MaxSupplies := pIntParam;
    end;

    if (pCommand = 'cda')
    then CrystalDesertAdvantage := pBoolParam;

    if (pCommand = 'csn')
    then CrystalSinBehaviour := pBoolParam;

    if (pCommand = 'cco') then begin
      DefaultColTax.ClimateLimitsPopulation := not pBoolParam;
      if (pIntParam >= 0)
      then DefaultColTax.ClimateLimit := 10000*pIntParam;
    end;

    if (pCommand = 'nco') then begin
      DefaultNatTax.ClimateLimitsPopulation := not pBoolParam;
      if (pIntParam >= 0)
      then DefaultNatTax.ClimateLimit := 10000*pIntParam;
    end;

    if (pCommand = 'wpl')
    then IsWinplan := pBoolParam;

    if (pCommand = 'bag')
    then BorgAssimilationGrowtax := pBoolParam;

    if (pCommand = 'ctr') and (pIntParam >= 0)
    then DefaultColTax.TaxRate := pIntParam;

    if (pCommand = 'ntr') and (pIntParam >= 0)
    then DefaultNatTax.TaxRate := pIntParam;

    if (pCommand = 'mhs') and (pIntParam >= 0)
    then MaxNumHsssShips := pIntParam;

    if (pCommand = 'her')  and (pIntParam >= 0)
    then HissEffectRate := pIntParam;
    
    { UseNU (unu) and NUNoSupplies (nus) added in section 3}
    if (pCommand = 'unu') 
    then DefaultUseNU := pBoolParam;
    
    if (pCommand = 'nus') 
    then DefaultNUNoSupplies := pBoolParam;

    {writeln('Handle: ', pCommand, ' ', pBoolParam, ' ', pIntParam);}
  end;
end;

{ **********************************************
  read randmax.ini and update configuration
  **********************************************}
function rm_ParseRandmaxIni(pName: String): Boolean;
var
  lLine, lStrID, lStrCommand, lStrParam: String;
  lIni: Text;
  lFC: rm_FriendlyCodeType;
  lID, lIntParam: longint;
  lCode: Integer;
  lBoolParam: Boolean;
begin

  for lID := 0 to RM_NUM_PLANETS do
    if (rm_PlanetOrders[lID] <> nil) then begin
      dispose(rm_PlanetOrders[lID]);
      rm_PlanetOrders[lID] := nil;
    end;

  { open randmax.ini }
{$i-}
  Assign(lIni, pName);
  Reset(lIni);
  if (ioresult <> 0) then begin
    rm_LogMessage('Error: Could not open ' +  rm_RandmaxIniName, RM_LOG);
    rm_ParseRandmaxIni := False;
    exit;
  end;

  { read first section }
  Readln(lIni, lLine);
  while (copy(lLine, 1, 3) <> '***') and (ioresult = 0) and not(eof(lIni)) do begin
    if (Length(lLine) > 0) and (lLine[1] <> '#') then begin
      if (LowerCase(lLine) = 'default')
      then rm_AddDefaultFriendlyCodes
      else begin
        lFC[1] := lLine[1]; lFC[2] := lLine[2]; lFC[3] := lLine[3];
        rm_AddFriendlyCodeToList(lFC);
      end;
    end;
    Readln(lIni, lLine);
  end;

  { read second section }
  Readln(lIni, lLine);
  while (copy(lLine, 1, 3) <> '***') and (ioresult = 0) and not(eof(lIni)) do begin
    if (Length(lLine) > 0) and (lLine[1] <> '#') then begin
      lLine := strtok(lLine, '#');

      lStrID := strtok(lLine, ' '+ #9);
      val(lStrID, lID, lCode);
      if (lCode <> 0) or (lID < 0) or (lID > RM_NUM_PLANETS)
      then rm_LogMessage('Error: Illegal planet ID "' + lStrID + '" in file ' + rm_RandmaxIniName, RM_LOG)
      else begin
        if (rm_PlanetOrders[lID] = nil)
        then new(rm_PlanetOrders[lID])
        else rm_LogMessage('Warning: Duplicate planet ID "' + lStrID + '" in file ' + rm_RandmaxIniName, RM_LOG);
        rm_PlanetOrders[lID]^ := lLine;
      end;
    end;
    Readln(lIni, lLine);
  end;
  
   if rm_RandmaxConfig.IsVerbose then Writeln('Using Parameters from 3rd Randmax.ini section: ');
   
  { read third section }
  while (ioresult = 0) and not(Eof(lIni)) do begin
    Readln(lIni, lLine);
    if (lLine[1] = '#') then continue; {Bug cleared by Quapla 2018}
    lLine := strtok(lLine, '#');
    lStrCommand := strtok(lLine, ' '+ #9);
    lStrParam   := strtok('', ' ' + #9);
    {writeln(lLine,'> ',lStrCommand,': ',lStrParam);  }
    if (Length(lStrParam)>0) and (lStrParam[1] = '#')
    then lStrParam := ''
    else lStrParam := strtok(lStrParam, ' ' + #9);

    lBoolParam := True;
    lIntParam := -1;

    if (Length(lStrParam) > 0) then begin
      { is there a numeric parameter? }
      val(lStrParam, lID, lCode);
      if (lCode = 0)
      then begin 
        lIntParam := lID;
        if (lID=0) then lBoolParam := False;
      end else
        if (lowercase(lStrParam) = 'no') or (lowercase(lStrParam) = 'n') or 
           (lowercase(lStrParam) = '0') or (lowercase(lStrParam) = 'false')
        then lBoolParam := False;
    end;
    {writeln(lLine,'> ',lStrCommand,': ',lStrParam,'>> ',lStrCommand, '= ', lBoolParam, '/', lIntParam);  }
    HandleS3Command(lStrCommand, lBoolParam, lIntParam);
  end;
  if rm_RandmaxConfig.IsVerbose then Writeln('');
  Close(lIni);
{$i+}
  rm_ParseRandmaxIni := True;
end;

{ **********************************************
  command line help 
  **********************************************}
procedure ShowHelp;
begin
  rm_LogMessage('', RM_LOG);
  rm_LogMessage('Randmax commandline options:', RM_LOG);
  rm_LogMessage('  -h:   show this help screen', RM_LOG);
  rm_LogMessage('  -pN:  randomize only planets of player N (1..11)', RM_LOG);
  rm_LogMessage('  -r:   don''t randomize friendly codes', RM_LOG);
  rm_LogMessage('  -cN:  tax colonists on all planets with growth-tax, min N million', RM_LOG);
  rm_LogMessage('  -nN:  tax natives on all planets with growth-tax, min N million', RM_LOG);
  rm_LogMessage('  -tN:  safetax colonists on all planets to happyness 70, min N million', RM_LOG);
  rm_LogMessage('  -aN:  safetax natives on all planets to happyness 70, min N million', RM_LOG);
  rm_LogMessage('  -d:   dump a default randmax.ini', RM_LOG);
  rm_LogMessage('  -sN:  on all planets with more than N supplies, sell the excess supplies', RM_LOG);
  rm_LogMessage('  -w:   Winplan compatibility (obsolete)', RM_LOG);
  rm_LogMessage('  -v:   verbose (detailed output)', RM_LOG);
  rm_LogMessage('  -x:   use Planets.NU structure calculations', RM_LOG);
  rm_LogMessage('  -y:   use Planets.NU no supplies calculations', RM_LOG);
  rm_LogMessage('        or unu / nus in randmax.ini', RM_LOG);
  rm_LogMessage('', RM_LOG);
  rm_LogMessage('Example: randmax -c1 -n0 -w "c:\games\vga planets\vpwork1"', RM_LOG);
  rm_LogMessage('      or randmax -wc1n0 "c:\games\vga planets\vpwork1"', RM_LOG);
end;

procedure ErrorExit(pMessage: String);
begin
{$ifdef RANDMAX_DOS}
  rm_LogMessage(pMessage, RM_LOG);
  ShowHelp;
  halt;
{$endif}
{$ifdef RANDMAX_GUI}
  MessageDlg('Error: ' + pMessage, mtError, [mbOK], 0);
  halt;
{$endif}
end;

{ **********************************************
  write a really small randmax.ini
  **********************************************}
procedure rm_DumpDefaultIni(pPath: String);
var
  lOldPath: String;
  lIni: Text;
begin
{$i-}
    rm_RenameFile(pPath + 'randmax.ini', pPath + 'randmax.ini.bak');
    Assign(lIni, pPath + 'randmax.ini');
    Reset(lIni);
    if (ioresult = 0) then begin
      rm_LogMessage('randmax.ini already exists and will not be overwritten.', RM_LOG);
      chdir(lOldPath);
      exit;
    end;
    Rewrite(lIni);
    Writeln(lIni, 'default');
    Writeln(lIni, '***');
    Writeln(lIni, '000 f d20 n c');
    Close(lIni);
{$i+}
end;


{ **********************************************
  get working dir and
  execute commands given on command-line level
  **********************************************}
procedure rm_ParseCommandLine(pCommandLine: String; pSecondTime: Boolean);
var
  lWorkingDir, lStr, lTmpStr: String;
  lPosition, lNumberPos, lIntValue: longint;
  lError: Integer;
  IsOption: Boolean;
  lDumpIni: Boolean;
  lDoContinue: Boolean;
begin;
{$ifdef RANDMAX_GUI}
  pCommandLine := trim(pCommandLine);
{$endif}
  lWorkingDir := '';
  lPosition := 1;
  IsOption := False;
  lDumpIni := False;

  { go through the string character by character. }
  while (lPosition <= Length(pCommandLine)) do begin

    lDoContinue := False;
    { first case: '-' starts an options block }
    if (pCommandLine[lPosition] = '-') then begin
      { option blocks should be separated }
      if (IsOption) then begin
        ErrorExit('illegal parameter: --');
      end;
      IsOption := True;
      inc(lPosition);
      lDoContinue := True;
    end;


    { second case: ' ' terminates an option block and is otherwise ignored }
    if (pCommandLine[lPosition] = ' ') and not(lDoContinue) then begin
      IsOption := False;
      inc(lPosition);
      lDoContinue := True;
    end;

    { third case: we are not in an option block, then this has to be a path }
    if  not(lDoContinue) then begin
      if (not IsOption) then begin
        if (lWorkingDir <> '')
        then ErrorExit('two working directories specified.');

        if (pCommandLine[lPosition] = '"') then begin
          { command line is enclosed in quotes }
          inc(lPosition);
          while (lPosition <= Length(pCommandLine)) and (pCommandLine[lPosition] <> '"') do begin
            lWorkingDir := lWorkingDir + pCommandLine[lPosition];
            inc(lPosition);
          end;
          if (lPosition > Length(pCommandLine))
          then ErrorExit('unterminated string.');
          inc(lPosition);
        end
        else begin
          { no quotes }
          while (lPosition <= Length(pCommandLine)) and (pCommandLine[lPosition] <> ' ') do begin
            lWorkingDir := lWorkingDir + pCommandLine[lPosition];
            inc(lPosition);
          end;
        end;
        rm_PlayerDirectory := lWorkingDir;
      end    { if not(IsOption) }
      else begin
        lIntValue := 0;
        { this has to be an option. Process it }
        lTmpStr := LowerCase(pCommandLine);
        if (pos(lTmpStr[lPosition],  'hprcntadswvx') > 0) then begin
          { a known option }
          if (pos(lTmpStr[lPosition],  'pcntas') > 0) then begin
            { we need a number }
            lNumberPos := lPosition+1;
            { skip ws }
            while (lNumberPos <= Length(pCommandLine)) and (pCommandLine[lNumberPos] = ' ')
            do inc(lNumberPos);
            lStr := '';
            while (lNumberPos <= Length(pCommandLine)) and (pCommandLine[lNumberPos] in ['0'..'9']) do begin
              lStr := lStr + pCommandLine[lNumberPos];
              inc(lNumberPos);
            end;

            val(lStr, lIntValue, lError);
            if (lError > 0) or (lStr = '')
            then ErrorExit('Error: numeric value expected after "' + pCommandLine[lPosition] + '" option.');
          end;

          { writeln('option: ' + lTmpStr[lPosition]); }
          case lTmpStr[lPosition] of
            'h': begin
                   ShowHelp;
                   halt;
                 end;
            'p': begin
                   if (lIntValue < 1) or (lIntValue > 11)
                   then ErrorExit('option -p must be followed by a player number')
                   else rm_Player := lIntValue;
                 end;
            'r': rm_RandmaxConfig.DoRandomizeFriendlyCodes := false;
            'c': begin
                   rm_RandmaxConfig.DefaultColTax.TaxMethod := rm_TAX_GROWTH;
                   rm_RandmaxConfig.DefaultColTax.MinClans := 10000*lIntValue;
                 end;
            'n': begin
                   rm_RandmaxConfig.DefaultNatTax.TaxMethod := rm_TAX_GROWTH;
                   rm_RandmaxConfig.DefaultNatTax.MinClans := 10000*lIntValue;
                 end;
            't': begin
                   rm_RandmaxConfig.DefaultColTax.TaxMethod := rm_TAX_SAFE;
                   rm_RandmaxConfig.DefaultColTax.MinClans := 10000*lIntValue;
                 end;
            'a': begin
                   rm_RandmaxConfig.DefaultNatTax.TaxMethod := rm_TAX_SAFE;
                   rm_RandmaxConfig.DefaultNatTax.MinClans := 10000*lIntValue;
                 end;
            'd': lDumpIni := True;
            's': begin
                   rm_RandmaxConfig.DoSellSupplies := True;
                   writeln('s');
                   rm_RandmaxConfig.MaxSupplies := lIntValue;
                   writeln('Set Sell Supps');
                 end;
            'w': rm_RandmaxConfig.IsWinplan := True;
            'v': rm_RandmaxConfig.IsVerbose := True;
            'x': rm_RandmaxConfig.DefaultUseNU := True;
            'y': rm_RandmaxConfig.DefaultNUNoSupplies := True;
            else ;
          end; { case}
          IsOption := False;
          if (lNumberPos > lPosition)
          then lPosition := lNumberPos;
        end
        else ErrorExit('unknown option: -' + lTmpStr[lPosition]);  { known option }
        inc(lPosition);

      end;  { option }
    end;
  end; { while processing command line }

  if (rm_PlayerDirectory = '')
  then rm_PlayerDirectory := '.';
  if (rm_PlayerDirectory[Length(rm_PlayerDirectory)] = '\')
  then rm_PlayerDirectory := copy(rm_PlayerDirectory, 1, Length(rm_PlayerDirectory)-1);
  
  if (lDumpIni and pSecondTime)
  then rm_DumpDefaultIni(rm_PlayerDirectory);
end;


{ **********************************************
  Tax natives
  **********************************************}
procedure  rm_ProcessNativeTaxes(pPlanetID: longint; pNatTax: rm_TaxCommand);
var
  lPlanet: rm_planet;
  lCurrHappiness: longint;
  lHappyGainPerTurn: longint;
  lTax: longint;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (lPlanet.natives = 0) or (lPlanet.nat_type = Amorphous)
  then exit;
  if (lPlanet.Clans = 0)
  then exit; 

  lTax := 0;
  lCurrHappiness  := min(lPlanet.nat_m + rm_HisssEffect(pPlanetID), 100);
  lHappyGainPerTurn := rm_NativeHappyChange(pPlanetID, 0) + rm_HisssEffect(pPlanetID);

  { check if we are over the minimum population }
  if (pNatTax.MinClans > lPlanet.natives) then begin
    lPlanet.nat_tax := 0;
    rm_SetPlanetData(pPlanetID, lPlanet);
    exit;
  end;

  if (pNatTax.TaxMethod = RM_TAX_GROWTH) then begin

    { conditions for growth: population under safetax threshold, and growth rate > 0 }
    if (rm_RandmaxConfig.SwitchToSafeTaxThreshold * rm_MaxNatPopulation(pPlanetID) > lPlanet.natives)
       and (rm_NatGrowthRate(pPlanetID) > 0)
    then begin
      if (lCurrHappiness + lHappyGainPerTurn > 100) then begin
        { we need to tax them }
        if pNatTax.DoOvertax
        { tax them such that they achieve 70 next turn }
        then lTax := rm_NativeTaxToTarget(pPlanetID, max(70-lHappyGainPerTurn, 40))
        else lTax := rm_NativeTaxToTarget(pPlanetID, 70);
      end
      else lTax := 0;
    end;

    { if growth is possible, but the population is over the threshold, then
      we tax to happiness 70 }
    if (rm_RandmaxConfig.SwitchToSafeTaxThreshold * rm_MaxNatPopulation(pPlanetID) < lPlanet.natives)
       and (rm_MaxNatPopulation(pPlanetID) > lPlanet.natives)
       and (rm_NatGrowthRate(pPlanetID) > 0)
    then begin
      pNatTax.TaxMethod := RM_TAX_SAFE;
      pNatTax.SafetaxTarget := max(70, pNatTax.SafetaxTarget);
    end;

    { if no growth is possible, then we try to tax them to the target }
    if (rm_MaxNatPopulation(pPlanetID) <= lPlanet.natives)
       or (rm_NatGrowthRate(pPlanetID) = 0)
    then begin
      pNatTax.TaxMethod := RM_TAX_SAFE;
      { target tax is already configured }
    end;
  end;   { strategy is growtax }

  if (pNatTax.TaxMethod = rm_TAX_SAFE) then begin
    lTax := rm_NativeTaxToTarget(pPlanetID, pNatTax.SafetaxTarget);
  end;

  { do we collect the minimum income?  RANDMAX64 3.7: lTax, the tax set below -
    nat_tax:=0 here was overwritten at once }
  if (rm_NatIncome(pPlanetID, lTax) < pNatTax.MinIncome)
  then lTax := 0;

  lTax := min(lTax, pNatTax.MaxTax);
  lPlanet.Nat_Tax := lTax;
  rm_SetPlanetData(pPlanetID, lPlanet);
end;

{ **********************************************
  tax colonists
  **********************************************}
procedure  rm_ProcessColonistTaxes(pPlanetID: Integer; pColTax: rm_TaxCommand);
var
  lPlanet: rm_planet;
  lCurrHappiness: Integer;
  lHappyGainPerTurn: Integer;
  lTax: Integer;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);
  if (lPlanet.Clans = 0)
  then exit;
  
  lCurrHappiness  := min(lPlanet.col_m + rm_HisssEffect(pPlanetID), 100);
  lHappyGainPerTurn := rm_ColonistHappyChange(pPlanetID, 0) + rm_HisssEffect(pPlanetID);
  lTax := 0;

  { check if we are over the minimum population }
  if (pColTax.MinClans > lPlanet.clans) then begin
    lPlanet.col_tax := 0;
    rm_SetPlanetData(pPlanetID, lPlanet);
    exit;
  end;

  if (pColTax.TaxMethod = RM_TAX_GROWTH) then begin
    { conditions for growth: population under safetax threshold, and growth rate > 0 }
    if (rm_RandmaxConfig.SwitchToSafeTaxThreshold * rm_MaxColPopulation(pPlanetID) > lPlanet.clans)
       and (rm_ColGrowthRate(pPlanetID) > 0)
    then begin
      if (lCurrHappiness + lHappyGainPerTurn > 100) then begin
        { we need to tax them }
        if pColTax.DoOvertax
        { tax them such that they achieve 70 next turn }
        then lTax := rm_ColonistTaxToTarget(pPlanetID, max(70-lHappyGainPerTurn, 40))
        else lTax := rm_ColonistTaxToTarget(pPlanetID, 70);
      end
      else lTax := 0;
    end;

    { if growth is possible, but the population is over the threshold, then
      we tax to happiness 70 }
    if (rm_RandmaxConfig.SwitchToSafeTaxThreshold * rm_MaxColPopulation(pPlanetID) < lPlanet.clans)
       and (rm_MaxColPopulation(pPlanetID) > lPlanet.clans)
       and (rm_ColGrowthRate(pPlanetID) > 0)
    then begin
      pColTax.TaxMethod := RM_TAX_SAFE;
      pColTax.SafetaxTarget := max(70, pColTax.SafetaxTarget);
    end;

    { if no growth is possible, then we try to tax them to the target }
    if (rm_MaxColPopulation(pPlanetID) <= lPlanet.clans)
       or (rm_ColGrowthRate(pPlanetID) = 0)
    then begin
      pColTax.TaxMethod := RM_TAX_SAFE;
      { target tax is already configured }
    end;
  end;   { strategy is growtax }

  if (pColTax.TaxMethod = RM_TAX_SAFE) then begin
    lTax := rm_ColonistTaxToTarget(pPlanetID, pColTax.SafetaxTarget);
  end;

  { borg assimilation tax }
  if ((rm_RandmaxConfig.BorgAssimilationGrowtax = true) and (lPlanet.owner = 6)) then begin
    if ((lPlanet.natives > lPlanet.clans/5) and (lPlanet.nat_type <> Amorphous))
    then lTax := rm_ColonistTaxToTarget(pPlanetID, 99);
  end;

  { do we collect the minimum income? }
  if (rm_ColIncome(pPlanetID, lTax) < pColTax.MinIncome)
  then lTax := 0;           { RANDMAX64 3.7: was col_tax:=0, overwritten below }

  lTax := min(lTax, pColTax.MaxTax);
  lPlanet.Col_Tax := lTax;
  rm_SetPlanetData(pPlanetID, lPlanet);
end;


{ **********************************************
  do several things:
  (a) reduce taxes if sum of income is larger than
      the maximum allowed income
  (b) reduce native taxes if there are not enough clans
  (c) check for the last percent
  (d) decrease the tax if the income remains constant
     (very low population)
  **********************************************}
procedure rm_CutTaxes(pPlanetID: Integer);
var
  lPlanet: rm_planet;
  lIncome,
  lIncomeDiff: longint;
begin
  rm_GetPlanetData(pPlanetID, lPlanet);

  { (b) reduce native taxes if there are not enough clans and
    (d) decrease the tax if the income remains constant is actually the
    same because the clan reduction happens in the income subfunction }
  lIncome := rm_NatIncome(pPlanetID, lPlanet.nat_tax);
  while (lIncome = rm_NatIncome(pPlanetID, lPlanet.Nat_Tax-1)) and (lPlanet.Nat_Tax > 0)
  do dec(lPlanet.nat_tax);

  { (c) check for the last percent }
  lIncomeDiff := lIncome - rm_NatIncome(pPlanetID, lPlanet.Nat_Tax-1);
  if (lIncomeDiff < rm_RandmaxConfig.MinCollectPercentage * rm_NatIncomePerPercent(pPlanetID))
     and (lPlanet.nat_tax > 0) 
  then dec(lPlanet.nat_tax); { we do not collect enough with the last percent }

  {  (a) reduce taxes if sum of income is larger than
      the maximum allowed income }
  lIncome := rm_NatIncome(pPlanetID, lPlanet.nat_tax) + rm_ColIncome(pPlanetID, lPlanet.col_tax);
  while (lIncome > rm_RandmaxConfig.MaxPlanetaryIncome) and (rm_RandmaxConfig.MaxPlanetaryIncome > 0) do begin
    { reduce the bigger of the two incomes }
    if rm_NatIncome(pPlanetID, lPlanet.nat_tax) > rm_ColIncome(pPlanetID, lPlanet.col_tax) then begin
      lIncomeDiff := rm_NatIncome(pPlanetID, lPlanet.nat_tax) - rm_NatIncome(pPlanetID, lPlanet.nat_tax-1);
      if (lIncome - lIncomeDiff >  rm_RandmaxConfig.MaxPlanetaryIncome) then begin
        { still too much - keep decreasing the tax }
        dec(lPlanet.Nat_Tax);
        lIncome := rm_NatIncome(pPlanetID, lPlanet.nat_tax) + rm_ColIncome(pPlanetID, lPlanet.col_tax);
      end
      else begin
        { now we are under the limit. Check for the last percent.
          We actually lose lIncome - Max_Income, this must be fewer than
          (100-nt%)% * income_per_percent }
        if (  lIncome - rm_RandmaxConfig.MaxPlanetaryIncome
             > (1 - rm_RandmaxConfig.MinCollectPercentage)* rm_NatIncomePerPercent(pPlanetID))
        then dec(lPlanet.Nat_Tax);
        lIncome := lIncome - lIncomeDiff; { to get out of the while loop }
      end;
    end
    else begin
      { colonist income is larger, reduce colonist tax }
      lIncomeDiff := rm_ColIncome(pPlanetID, lPlanet.col_tax) - rm_ColIncome(pPlanetID, lPlanet.col_tax-1);
      if (lIncome - lIncomeDiff >  rm_RandmaxConfig.MaxPlanetaryIncome) then begin
        { still too much - keep decreasing the tax }
        dec(lPlanet.Col_Tax);
        lIncome := rm_NatIncome(pPlanetID, lPlanet.Nat_Tax) + rm_ColIncome(pPlanetID, lPlanet.col_tax);
      end
      else begin
        { now we are under the limit. Check for the last percent.
          We actually lose lIncome - Max_Income, this must be fewer than
          (100-nt%)% * income_per_percent }
        if (  lIncome - rm_RandmaxConfig.MaxPlanetaryIncome
             > (1- rm_RandmaxConfig.MinCollectPercentage)* rm_ColIncome(pPlanetID, 1 {1% tax }))
        then dec(lPlanet.Col_Tax);
        lIncome := lIncome - lIncomeDiff; { to get out of the while loop }
      end;
    end; { if native_income > col_income }
  end; { while income too large}

  { now it is still possible that the income exceeds the maximum income. }
  while  (lPlanet.nat_tax > 0) and
         (rm_Income(pPlanetID, lPlanet.nat_tax, lPlanet.col_tax) = rm_Income(pPlanetID, lPlanet.nat_tax-1, lPlanet.col_tax))
  do dec(lPlanet.nat_tax);

  while  (lPlanet.col_tax > 0) and
         (rm_Income(pPlanetID, lPlanet.nat_tax, lPlanet.col_tax) = rm_Income(pPlanetID, lPlanet.nat_tax, lPlanet.col_tax-1))
  do dec(lPlanet.col_tax);

  rm_SetPlanetData(pPlanetID, lPlanet);
end; { procedure }

function rm_GetPlanetCommands(pPlanetID: Integer): String;
begin
  if (rm_PlanetOrders[pPlanetID] <> nil)
  then rm_GetPlanetCommands := rm_PlanetOrders[pPlanetID]^
  else if (rm_PlanetOrders[0] <> nil)
  then rm_GetPlanetCommands := rm_PlanetOrders[0]^
  else rm_GetPlanetCommands := ''; { no order found }
end;

{ **********************************************
  do the building stuff (no taxation) and
  initialize the taxation configuration 
  **********************************************}
procedure rm_ProcessBuildOrders(pPlanetID: Integer; var pNatTax: rm_TaxCommand;var pColTax: rm_TaxCommand);
var
  lString, lToken, lOrder, lNumToken: String;
  i, lNumValue, lMaxSupplies: longint;
  lErrCode: Integer;
  lAbortProcessing, ProcessOrder: Boolean;
  lSellSupplies: Boolean;
begin
  { Order of processing: Special order, 00-order }
  if (rm_GetPlanetCommands(pPlanetID) = '')
  then exit
  else lToken := strtok(rm_GetPlanetCommands(pPlanetID), ' '+ #9);

{$ifndef RANDMAX_GUI}
  val(lToken, lNumValue, lErrCode);
{$else}
  lNumValue := strtoint(lToken);
  lErrCode := 0;
{$endif}
  if (lErrCode > 0) or  not((lNumValue=pPlanetID) or (lNumValue = 0)) then halt; { this should never happen }

  lSellSupplies := rm_RandmaxConfig.DoSellSupplies;
  lMaxSupplies  := rm_RandmaxConfig.MaxSupplies;
  lAbortProcessing := False;
  lToken := strtok('', ' '+ #9);
  while (lToken <> '') and (not lAbortProcessing) do begin
    if (pos('#', lToken)>0) then begin
      lAbortProcessing := True;
      { process up to the comment }
      lToken := strtok(lToken, '#');
      if (lToken = '')
      then exit;
    end;

    { separate command from numerical value }
    ProcessOrder := True;
    i:=1;
    lOrder := '';
    lNumToken := '';
    while (i <= length(lToken)) and (lToken[i] in ['a'..'z','A'..'Z']) do begin
      lOrder := lOrder + lToken[i];
      inc(i);
    end;

     while (i <= length(lToken)) do begin
      lNumToken := lNumToken + lToken[i];
      inc(i);
    end;
    lNumValue := -1;
    if (lNumToken <> '') then begin
      val(lNumToken, lNumValue, lErrCode);
      if (lErrCode <> 0) then begin
        rm_LogMessage('Error in randmax.ini, planet ' + IntToStr(pPlanetID) + ': Illegal numerical value "'
                      + lNumToken + '"', RM_LOG);
        ProcessOrder := False;
      end;
    end;

    { now process the command }
    if (ProcessOrder) then begin
      lOrder := LowerCase(lOrder);

      if (lOrder = 'm') then { build mines }
               if (lNumValue >= 0)
               then rm_BuildMines(pPlanetID, lNumValue)
               else rm_BuildMines(pPlanetID, MAXINT);

      if (lOrder = 'f') then  { build factories }
               if (lNumValue >= 0)
               then rm_BuildFactories(pPlanetID, lNumValue)
               else rm_BuildFactories(pPlanetID, MAXINT);

      if (lOrder = 'd') then { build defense }
               if (lNumValue >= 0)
               then rm_BuildDefense(pPlanetID, lNumValue)
               else rm_BuildDefense(pPlanetID, MAXINT);

      if (lOrder = 'sd') then { build starbase defense }
               if (lNumValue >= 0)
               then rm_BuildSBDefense(pPlanetID, lNumValue)
               else rm_BuildSBDefense(pPlanetID, MAXINT);

      if (lOrder = 'sf') then { build starbase fighters }
               if (lNumValue >= 0)
               then rm_BuildSBFighters(pPlanetID, lNumValue)
               else rm_BuildSBFighters(pPlanetID, MAXINT);

      if (lOrder = 's') then { sell supplies }
               if (lNumValue >= 0)
               then rm_SellSupplies(pPlanetID, lNumValue)
               else rm_SellSupplies(pPlanetID, MAXINT);

      if (lOrder = 'l') then { don't sell supplies (overrides the -s command given in the command line). }
               lSellSupplies := False;

      if (lOrder = 'n') then { tax natives with growtax }
               begin
                 pNatTax.TaxMethod := RM_TAX_GROWTH;
                 if (lNumValue >= 0)
                 then pNatTax.SafetaxTarget := lNumValue;
               end;

      if (lOrder = 't') then  { tax natives with safetax }
               begin
                 pNatTax.TaxMethod := RM_TAX_SAFE;
                 if (lNumValue >=0)
                 then pNatTax.SafetaxTarget := lNumValue;
               end;

      if (lOrder = 'c') then  { tax colonists with growtax }
               begin
                 pColTax.TaxMethod := RM_TAX_GROWTH;
                 if (lNumValue >= 0)
                 then pColTax.SafetaxTarget := lNumValue;
               end;

      if (lOrder = 'a') then  { tax colonists with growtax }
               begin
                 pColTax.TaxMethod := RM_TAX_SAFE;
                 if (lNumValue >= 0)
                 then pColTax.SafetaxTarget := lNumValue;
               end;

      if (lOrder = 'mn') then { (min natives) Tax natives only if the number of clans exceeds N }
               if (lNumValue >= 0)
               then pNatTax.MinClans := lNumValue;

      if (lOrder = 'mc') then  { (min colonists) Tax colonists only if the number of clans exceeds N. }
               if (lNumValue >= 0)
               then pColTax.MinClans := lNumValue;

      if (lOrder = 'ntc') then { (no tax colonists) Don't tax colonists at all.  }
               pColTax.TaxMethod := RM_TAX_NONE;

      if (lOrder = 'xn') then { RANDMAX64 3.7: highest native tax rate on this planet (Randgen64 2.4: early tax) }
               if (lNumValue >= 0)
               then pNatTax.MaxTax := lNumValue;

      if (lOrder = 'ntn') then { (no tax natives) Don't tax natives at all. (Overrides the ntx command in section 3.) }
               pNatTax.TaxMethod := RM_TAX_NONE;

    end; { if (ProcessOrder) }

    lToken := strtok('', ' '+ #9);
  end;

  { finally sell supplies }
  if (lSellSupplies)
  then rm_SellSupplies(pPlanetID, lMaxSupplies);

end;

{ **********************************************
  execute commands for all planets
  **********************************************}
{ RANDMAX64 3.5: the player's race of a planets.nu game (VPA64NU.INI, "Race = n"
  in [GAME]); 0 if not known.  The planet file of such a game also holds
  planets of other players that were merely seen - without -p they must not
  be worked on (unknown values, -1, ended in runtime error 207). }
function rm_NuRace(pDir: String): Integer;
var
  lFile: Text;
  lLine, lKey: String;
  lPos, lVal, lCode: Integer;
begin
  rm_NuRace := 0;
{$i-}
  Assign(lFile, pDir + '\VPA64NU.INI');
  Reset(lFile);
  if (ioresult <> 0) then exit;
  while not(eof(lFile)) do begin
    Readln(lFile, lLine);
    if (ioresult <> 0) then break;
    lPos := Pos('=', lLine);
    if (lPos > 0) then begin
      lKey := UpCase(Copy(lLine, 1, lPos - 1));
      while (Length(lKey) > 0) and (lKey[Length(lKey)] in [' ', #9]) do Delete(lKey, Length(lKey), 1);
      if (lKey = 'RACE') then begin
        lLine := Copy(lLine, lPos + 1, 255);
        while (Length(lLine) > 0) and (lLine[1] in [' ', #9]) do Delete(lLine, 1, 1);
        while (Length(lLine) > 0) and (lLine[Length(lLine)] in [' ', #9, #13]) do Delete(lLine, Length(lLine), 1);
        Val(lLine, lVal, lCode);
        if (lCode = 0) and (lVal >= 1) and (lVal <= 11) then rm_NuRace := lVal;
        break;
      end;
    end;
  end;
  Close(lFile);
  if (ioresult <> 0) then ;
{$i+}
end;

{ RANDMAX64 3.6: does the planets.nu game run without supplies? c2nu writes
  "NU-NoSupplies = Yes" into VPA64ADDON.ini (VPAADDON.ini with the old VPA).
  In such a game factories yield megacredits and every structure is paid in
  megacredits only, so the planets never hold supplies. }
function rm_NuNoSupplies(pDir: String): Boolean;
const lNames: array[1..2] of String = ('VPA64ADDON.ini', 'VPAADDON.ini');
var
  lFile: Text;
  lLine, lKey: String;
  lPos, i, j: Integer;
begin
  rm_NuNoSupplies := False;
{$i-}
  for i := 1 to 2 do begin
    Assign(lFile, pDir + '\' + lNames[i]);
    Reset(lFile);
    if (ioresult <> 0) then continue;
    while not(eof(lFile)) do begin
      Readln(lFile, lLine);
      if (ioresult <> 0) then break;
      lPos := Pos('=', lLine);
      if (lPos > 0) then begin
        lKey := Copy(lLine, 1, lPos - 1);
        for j := 1 to Length(lKey) do lKey[j] := UpCase(lKey[j]);
        if (Pos('NU-NOSUPPLIES', lKey) > 0) then begin
          lLine := Copy(lLine, lPos + 1, 255);
          for j := 1 to Length(lLine) do lLine[j] := UpCase(lLine[j]);
          rm_NuNoSupplies := (Pos('YES', lLine) > 0);
          break;
        end;
      end;
    end;
    Close(lFile);
    if (ioresult <> 0) then ;
    exit;
  end;
{$i+}
end;

const rm_NuRaceTold : Boolean = False;

procedure rm_ProcessPlanets;
var
  lPlanetID: Integer;
  lPlanet: rm_planet;
  lNatTax, lColTax: rm_TaxCommand;
  lFC: rm_FriendlyCodeType;
  lintNatTax, lintColTax: Integer;
begin
  { RANDMAX64 3.5 }
  if rm_NuHost and (rm_Player = 0) then begin
    rm_Player := rm_NuRace(rm_PlayerDirectory);
    if (rm_Player <> 0) and not rm_NuRaceTold then writeln('planets.nu game, no -p given: working on the planets of player ', rm_Player, ' only');
    rm_NuRaceTold := True;
  end;
  for lPlanetID := 1 to RM_NUM_PLANETS do begin
    if (rm_IsPlanetExist(lPlanetID)) then begin

      rm_GetPlanetData(lPlanetID, lPlanet);
      if (lPlanet.clans < 0) then continue;        { RANDMAX64 3.5: a planet that was only seen }
      { are we restricted to a certain player? }
      if ((rm_Player = 0) or ((rm_player in [1..11]) and (rm_player = lPlanet.owner)))
         and (lPlanet.Owner > 0) then begin
        rm_PrintPlanet(lPlanetID, RM_BEFORE);
        lintNatTax := lPlanet.nat_tax;
        lintColTax := lPlanet.col_tax;
        { randomize FC if not protected }
        if (rm_RandmaxConfig.DoRandomizeFriendlyCodes and (not rm_IsFCProtected(lPlanet.fc))
            and rm_GenerateRandomFC(lFC)) then begin
          lPlanet.fc := lFC;
          rm_SetPlanetData(lPlanetID, lPlanet);
        end;

        { first initialize tax strategies with the default order,
          then override with the special order }
        lNatTax := rm_RandmaxConfig.DefaultNatTax;
        lColTax := rm_RandmaxConfig.DefaultColTax;

        { process randmax.ini line, build stuff }
        rm_ProcessBuildOrders(lPlanetID, lNatTax, lColTax);

        { process taxation orders }
        rm_ProcessNativeTaxes(lPlanetID, lNatTax);
        rm_ProcessColonistTaxes(lPlanetID, lColTax);
        rm_CutTaxes(lPlanetID);

        rm_GetPlanetData(lPlanetID, lPlanet);
{$ifdef RANDMAX_DOS}
        if (rm_RandmaxConfig.IsVerbose) then begin
{$endif}
          rm_LogMessage('', RM_PROCESS);
          rm_LogMessage('Order for planet ' + IntToStr(lPlanetID) + ': ' + rm_GetPlanetCommands(lPlanetID), RM_PROCESS);
          if (lPlanet.nat_tax <> lintNatTax)
          then rm_logMessage('setting native tax on planet ' + IntToStr(lPlanet.ID) + ' to '
                             + IntToStr(lPlanet.nat_tax) + '%', RM_PROCESS);
          if (lPlanet.col_tax <> lintColTax)
          then rm_logMessage('setting colonist tax on planet ' + IntToStr(lPlanet.ID) + ' to '
                             + IntToStr(lPlanet.col_tax) + '%', RM_PROCESS);
          rm_PrintPlanet(lPlanetID, RM_AFTER);
{$ifdef RANDMAX_DOS}
        end
        else write('.');
{$endif}
      end;
    end;
  end;
end;

{ RANDMAX64: is the game in pDir a planets.nu game?  Yes if c2nu.pl has written
  VPA64NU.INI there, or if VPA64ADDON.INI / VPAADDON.INI says "NU = Yes". }
function rm_DetectNu(pDir: String): Boolean;
var
  lFile: Text;
  lLine, lKey, lVal: String;
  lPos, lTry: Integer;
  lName: String;
begin
  rm_DetectNu := False;
{$i-}
  Assign(lFile, pDir + '\VPA64NU.INI');
  Reset(lFile);
  if (ioresult = 0) then begin
    Close(lFile);
    if (ioresult <> 0) then ;
    rm_DetectNu := True;
    exit;
  end;
  for lTry := 1 to 2 do begin
    if (lTry = 1) then lName := 'VPA64ADDON.INI' else lName := 'VPAADDON.INI';
    Assign(lFile, pDir + '\' + lName);
    Reset(lFile);
    if (ioresult = 0) then begin
      while not(eof(lFile)) and (ioresult = 0) do begin
        Readln(lFile, lLine);
        lPos := Pos('=', lLine);
        if (lPos > 0) then begin
          lKey := UpCase(Copy(lLine, 1, lPos - 1));
          lVal := UpCase(Copy(lLine, lPos + 1, 255));
          while (Length(lKey) > 0) and (lKey[Length(lKey)] in [' ', #9]) do Delete(lKey, Length(lKey), 1);
          while (Length(lKey) > 0) and (lKey[1] in [' ', #9]) do Delete(lKey, 1, 1);
          while (Length(lVal) > 0) and (lVal[1] in [' ', #9]) do Delete(lVal, 1, 1);
          if (lKey = 'NU') and (Copy(lVal, 1, 3) = 'YES') then rm_DetectNu := True;
        end;
      end;
      Close(lFile);
      if (ioresult <> 0) then ;
      exit;                             { the first file that exists decides }
    end;
  end;
{$i+}
end;

{ **********************************************
  Main procedure
  **********************************************}
function rm_Main(pCommandline: String): Boolean;
begin
{$ifdef RANDMAX_DOS}
  writeln('RANDMAX64 3.7 (Win64, bis 2047 Planeten/Schiffe) - Randmax V3.0 (c) Steffen Pietsch, Thomas Voigt;');
  writeln('V3.4 bugfixed & optimized for Planets.NU by Quapla; 64-bit rewrite 2026 by Steffen Frey and Claude.ai');
  writeln('RANDMAX64 was invoked with parameters ' + pCommandLine);
{$endif}
  { init core randmax data }
  rm_InitRandmax;


  { find out in which directory we are working }
  rm_ParseCommandLine(pCommandLine, false);

  { RANDMAX64: planets.nu game? }
  rm_NuHost := rm_DetectNu(rm_PlayerDirectory);
{$ifdef RANDMAX_DOS}
  if rm_NuHost
  then writeln('planets.nu game found (VPA64NU.INI / NU = Yes in VPA64ADDON.INI): same as -x');
{$endif}


  { parse randmax.ini }
  if not(rm_ParseRandmaxIni(rm_PlayerDirectory + '\' + rm_RandmaxIniName)) then begin
    rm_Main := false;
    exit;
  end;

  { again - command line overrides randmax.ini third section }
  rm_ParseCommandLine(pCommandLine, true);
  
  if rm_NuHost then rm_RandmaxConfig.DefaultUseNU := True;   { RANDMAX64: detected game counts like -x }
  if rm_NuHost and rm_NuNoSupplies(rm_PlayerDirectory)       { RANDMAX64 3.6: detected, counts like -y / nus }
  then rm_RandmaxConfig.DefaultNUNoSupplies := True;
  if rm_RandmaxConfig.DefaultUSENU then        writeln('RANDMAX calculating with NU Structures (limits cut off, not rounded)')
                                   else        writeln('RANDMAX calculating with THost/PHost structures (limits rounded)');
  if rm_RandmaxConfig.DefaultNUNoSupplies then writeln('RANDMAX calculating with NU No Supplies');
  

  { read player data }
  if (not rm_InitPlayerData(rm_PlayerDirectory, rm_Player)) then begin
    rm_Main := false;
    rm_LogMessage('could not read player files in ' + rm_PlayerDirectory, RM_LOG);
    rm_LogMessage('please make sure that randmax can find the following files: ' , RM_LOG);
    CheckFiles(rm_PlayerDirectory, rm_Player);
    exit;
  end;


  { Everything prepared, go go go }
  rm_ProcessPlanets;

  { Write data and exit }
  if (not rm_WritePlayerData(rm_RandmaxIniName, rm_Player))
  then exit;
end;

{$ifndef RANDMAX_GUI}
var
  lCommandLine: String;
  i: longint;
  lResult: Boolean;
begin
  { this is the main() stub for the DOS randmax version.
    We want to parse the command line separately, after all randmax -f my_randmax.ini should be treated
    equal to randmax -fmy_randmax.ini. So we just assemble the command line and pass it to randmax }
  lCommandLine := '';

  for i:=1 to ParamCount do begin
    lCommandLine := lCommandLine + ' ' + ParamStr(i);
  end;
  lResult := rm_Main(lCommandLine);
{$endif}

end.

