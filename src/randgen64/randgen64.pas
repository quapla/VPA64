{ Randgen64: 64-bit port and changes (C) 2026 by Steffen Frey (GPL version 2, like this file). }
{ RANDGEN64 - generates and updates the planet orders in RANDMAX.INI

  This file is protected by the GPL (version 2), see COPYING / licence.txt.

  History:
    RANDGEN             originally made by Thomas Voigt
    RANDGEN v1.4.11     Hantig Dacian, Oct/28/2004 (C++)
    RANDGEN64 2.0       2026, Steffen Frey and Claude.ai: rewritten in Pascal
                        for 64-bit Windows (Free Pascal), planet ids up to
                        2047, options with - or /

  The calculation is a line-by-line translation of randgen.cpp v1.4.11 and is
  meant to give the same orders.  The C++ program worked with 16-bit and
  32-bit integers and cut numbers off when storing them; the casts below
  (SmallInt(...), LongInt(...)) keep exactly that behaviour, so please do not
  "simplify" them.  Places where this program differs on purpose are marked
  with RANDGEN64. }
program randgen64;

{$mode objfpc}{$H+}
{$Q-}{$R-}                 { integers wrap around as in C }

uses SysUtils;

const
  VersionText = 'RANDGEN64 2.4 (Win64) - Randgen (c) Thomas Voigt, v1.4.11 by Hantig Dacian;'#13#10+
                '64-bit rewrite 2026 by Steffen Frey and Claude.ai';

  PlanetNr    = 2047;      { RANDGEN64: was 500 }
  PlSize      = 85;        { size of a planet record in PDATAx.DAT }

  { defaults (randgen.h) }
  NOFACT            = 170; { if the number of MC per % exceeds this value randgen builds few factories }
  MINTAXDEF         = 40;  { reduce mines if tax per % exceeds this number }
  MiningRateDef     = 100;
  MiningRateLizards = 200;
  MiningRateFeds    = 70;
  TaxRevenue        = 100;
  TaxRevenueFeds    = 200;
  MINETURN          = 20;  { number of turns to mine out a planet }
  GROWTURNSDEF      = 30;  { turns to reach max. pop. in calculation }
  MINNAT            = 1;   { minimum native number for taxation }
  GROWTAXDEF        = 3;   { tax with growth method if the safetax is higher }
  MaxTaxationIncomeDef = 5000;
  SafeTaxRateDef    = 70;
  TransUraniumRateDef = 5;
  PI_VGAP           = 3.14;      { VGA Planets uses 3.14, not the exact value }

  DoNotHide = 0; HideScan = 1; HideBioscan = 2;

  { races and natives (vgapdata.h) }
  Borg = 6; Crystals = 7;
  Bovinoid = 2; Reptilian = 3; Avian = 4; Amorphous = 5; Insectoid = 6; Siliconoid = 9;

  CommentChar = ';';

type
  TTaxMethod = (NoTax, Safetax, Growth);

  { planet record of PDATAx.DAT, 85 bytes }
  TPlanet = packed record
    owner, id : SmallInt;
    fc        : array [0..2] of AnsiChar;
    mines, fact, defense : SmallInt;
    mined     : array [0..3] of LongInt;
    clans, suppl, mc : LongInt;
    ground    : array [0..3] of LongInt;
    density   : array [0..3] of SmallInt;
    coltax, nattax, colhappy, nathappy, govm : SmallInt;
    natives   : LongInt;
    nat_type, temp : SmallInt;
    build_base : SmallInt;
  end;
  PPlanet = ^TPlanet;

  TRandOrder = record
    mFactories, mMines, mDefense : SmallInt;
    mTaxMethod        : TTaxMethod;
    mDesiredHappiness : SmallInt;
    mColTaxMethod     : TTaxMethod;
    mColDesiredHappiness : SmallInt;
    mEarlyTax         : SmallInt;     { RANDGEN64 2.4: growth, but tax up to this % now }
  end;

var
  pdata  : array [0..PlanetNr] of PPlanet;
  orders : array [0..PlanetNr] of AnsiString;   { line of section 2, with its line end; '' = none }
  hasOrder : array [0..PlanetNr] of boolean;

  player        : SmallInt = 0;
  newini        : boolean = False;
  hide          : integer = DoNotHide;
  defense       : LongInt = 21;
  miningrate    : LongInt = -1;
  taxrate       : LongInt = -1;
  nofactLimit   : LongInt = NOFACT;
  mintax        : LongInt = MINTAXDEF;
  gMineTurns    : LongInt = MINETURN;
  growturns     : LongInt = GROWTURNSDEF;
  growtax       : LongInt = GROWTAXDEF;
  maximumTaxationIncome : LongInt = MaxTaxationIncomeDef;
  safeTaxInsteadOfGrowthTaxRate : LongInt = SafeTaxRateDef;
  forceSafeTaxInsteadOfGrowth : boolean = False;
  earlyTaxGain  : LongInt = 10;     { RANDGEN64 2.4: -e, 0 = off }
  transUraniumRate : LongInt = TransUraniumRateDef;
  gUpdate       : boolean = True;
  gForcedUpdate : boolean = False;
  quiet         : boolean = False;

{ ------------------------------------------------------------------ helpers }

function MaxL (a,b:LongInt) : LongInt; begin if a>b then MaxL:=a else MaxL:=b end;
function MinL (a,b:LongInt) : LongInt; begin if a<b then MinL:=a else MinL:=b end;
function MinD (a,b:double) : double; begin if a<b then MinD:=a else MinD:=b end;

{ C: (int)x and (short)x of a floating point number }
function CInt (x:double) : LongInt; begin CInt:=LongInt(Trunc(x)) end;
function CShort (x:double) : SmallInt; begin CShort:=SmallInt(Trunc(x)) end;

{ C: atoi - leading blanks, a sign, then digits }
function AToI (const s:AnsiString) : LongInt;
  var i : integer;
      neg : boolean;
      v : LongInt;
  begin
    i:=1; v:=0; neg:=False;
    while (i<=Length(s)) and (s[i] in [' ',#9,#10,#11,#12,#13]) do Inc(i);
    if (i<=Length(s)) and (s[i] in ['+','-']) then begin neg:=s[i]='-'; Inc(i) end;
    while (i<=Length(s)) and (s[i] in ['0'..'9']) do begin v:=v*10+Ord(s[i])-48; Inc(i) end;
    if neg then AToI:=-v else AToI:=v;
  end;

{ ---------------------------------------------------------------- formulas }

function getIncome (p:PPlanet; numberOfNatives, numberOfColonists, taxRateP, maxAllowedIncome:LongInt) : LongInt;
  var income : LongInt;
  begin
    if p^.nat_type=Amorphous then begin getIncome:=0; Exit end;
    income:=numberOfNatives*taxRateP*p^.govm;
    if income mod 5000>=2500 then income:=income div 5000+1
                             else income:=income div 5000;
    if income>numberOfColonists then income:=numberOfColonists;
    if p^.nat_type=Insectoid then income:=income*2;
    getIncome:=MinL(income,maxAllowedIncome);
  end;

function getHappinessChange (natives, tax, structures, nativeGovernmentType:LongInt) : LongInt;
  begin
    getHappinessChange:=CInt((500-Sqrt(natives)-tax*85-(structures div 2)+50*nativeGovernmentType)/100);
  end;

function getMaxColonistPopulation (p:PPlanet) : LongInt;
  begin
    if p^.owner=Crystals then getMaxColonistPopulation:=1000*p^.temp
    else getMaxColonistPopulation:=CInt(Sin(PI_VGAP*((100-p^.temp)/100.0))*100000);
  end;

function getMiningRate (p:PPlanet) : LongInt;
  begin
    if miningrate<>-1 then getMiningRate:=miningrate
    else case p^.owner of
      1 : getMiningRate:=MiningRateFeds;
      2 : getMiningRate:=MiningRateLizards;
      else getMiningRate:=MiningRateDef;
    end;
  end;

{ the highest tax that leaves the natives' happiness unchanged }
function safetaxFor (nat_type, structures, govm:SmallInt; natives:LongInt) : LongInt;
  var HC : LongInt;
  begin
    HC:=0;                        { desired happiness change: none }
    if nat_type=Avian then HC:=-10;       { Avians get +10, so adjust }
    safetaxFor:=CInt(500-Sqrt(natives)-(structures div 2)+50*govm-100*HC) div 85;
  end;

function safetaxOf (p:PPlanet; numberOfNatives:LongInt) : LongInt;
  var natives : LongInt;
  begin
    if numberOfNatives>0 then natives:=numberOfNatives else natives:=p^.natives;
    safetaxOf:=safetaxFor(p^.nat_type,SmallInt(p^.mines+p^.fact),p^.govm,natives);
  end;

function getNativesPopulationLimitForPlanet (p:PPlanet) : LongInt;
  begin
    if p^.nat_type<>Siliconoid then
      getNativesPopulationLimitForPlanet:=MaxL(CInt(Sin(PI_VGAP*(100-p^.temp)/100.0)*150000),p^.natives)
    else
      getNativesPopulationLimitForPlanet:=MaxL(LongInt(p^.temp)*1000,p^.natives);
  end;

function getGrowthForPlanetWith (natives, nativesLimit:LongInt; nativesType:SmallInt; temp, tax, turns:LongInt) : LongInt;
  var pop, added, popLimit : LongInt;
      j : LongInt;
  begin
    popLimit:=nativesLimit;
    pop:=natives;
    for j:=1 to turns do
    begin
      if nativesType<>Siliconoid then
        added:=CInt((Sin(PI_VGAP*(100-temp)/100.0)*pop/(5.0*(tax+5)))*10+5) div 10      { rounded }
      else
        added:=CInt((temp/100.0*pop/(5.0*(tax+5)))*10+5) div 10;                        { rounded }
      if pop>66000 then added:=added div 2;
      if pop<popLimit then
        if pop+added>popLimit then popLimit:=pop+added;
      pop:=MinL(popLimit,pop+added);
    end;
    getGrowthForPlanetWith:=pop;
  end;

function getGrowthForPlanet (p:PPlanet; turns:LongInt) : LongInt;
  begin
    getGrowthForPlanet:=getGrowthForPlanetWith(p^.natives,getNativesPopulationLimitForPlanet(p),
                                               p^.nat_type,p^.temp,0,turns);
  end;

{ ------------------------------------------------- the order for one planet }

procedure GetPlanet (var o:TRandOrder; p:PPlanet);
  var lFactories, lMaxIncome, mySafetax, i : LongInt;
      lMines, lMines2, lMiningRate, lAvailStructures, lLong, tryFactories, intendedMines, j : SmallInt;
      intended, exitWhile : boolean;
      lPopAfterGrowturns, lPopLimit, colPop, lHC, oldSafetax, extr1, extr2 : LongInt;
      lHappyChange : double;

  { more mines than the tax allowed are possible if the natives are at 41 %
    happiness already, the mines are not built yet, the safe tax is above 0
    and the additional mines do not change the tax rate }
  procedure TryIntendedMines;
    begin
      if not intended then Exit;
      if p^.nathappy<>41 then Exit;
      if not (p^.mines<intendedMines) then Exit;
      oldSafetax:=safetaxOf(p,0);
      if oldSafetax<=0 then Exit;
      j:=intendedMines;
      while j>p^.mines do
      begin
        if oldSafetax<=safetaxFor(p^.nat_type,SmallInt(p^.fact+j),p^.govm,p^.natives) then
        begin
          lMines:=j;
          Break;
        end;
        Dec(j);
      end;
    end;

  begin
    lFactories:=-1; lMaxIncome:=0; mySafetax:=-1;
    lMines:=-1; lAvailStructures:=0; intendedMines:=-1; intended:=False;
    lPopAfterGrowturns:=0; lPopLimit:=0;

    { mines for a planet without natives; factories at maximum by default;
      minerals with low density are not ignored }
    lMiningRate:=SmallInt(getMiningRate(p));
    for i:=0 to 3 do
    begin
      lLong:=CShort(((p^.ground[i]+((gMineTurns-1)*p^.density[i]*transUraniumRate) div 100)*10000.0)
                    /(gMineTurns*lMiningRate*MaxL(p^.density[i],1)));
      lMines:=SmallInt(MaxL(lMines,lLong));
      lMines:=SmallInt(MinL(lMines,32767));
      lMines:=SmallInt(MaxL(0,lMines));
    end;
    if (p^.natives>0) and (p^.nat_type=Reptilian) then lMines:=lMines div 2;

    { now reduce mines and factories because of valuable natives }
    if (p^.natives>0) and (p^.nat_type<>Amorphous) and (p^.owner<>Borg) then
    begin
      lPopLimit:=getNativesPopulationLimitForPlanet(p);
      lPopAfterGrowturns:=getGrowthForPlanet(p,growturns);
      lMaxIncome:=getIncome(p,lPopAfterGrowturns,getMaxColonistPopulation(p),1,maximumTaxationIncome);  { one percent }
      lMaxIncome:=MaxL(lMaxIncome,1);

      if lMaxIncome>nofactLimit then
      begin
        { structures that can stand at the population after the growth turns }
        lHappyChange:=0;
        if (p^.natives>0) and (p^.nat_type=Avian) then lHappyChange:=lHappyChange-10;
        mySafetax:=safetaxOf(p,0);
        repeat
          lAvailStructures:=CShort(1000+100*p^.govm-200*lHappyChange-2*Sqrt(lPopAfterGrowturns)-170*mySafetax);
          if lAvailStructures<=0 then
          begin
            Dec(mySafetax);
            if mySafetax<=0 then begin mySafetax:=0; Break end;
          end;
        until lAvailStructures>0;

        if p^.fact>lAvailStructures then
        begin
          lFactories:=lAvailStructures;
          lMines:=0;
        end
        else begin
          lAvailStructures:=SmallInt(lAvailStructures-p^.fact);
          if p^.mines>lAvailStructures then
          begin
            lFactories:=p^.fact;
            lMines:=lAvailStructures;
            lMines:=SmallInt(MaxL(0,lMines));
          end
          else begin
            lAvailStructures:=SmallInt(lAvailStructures-p^.mines);
            if lMines-p^.mines>=lAvailStructures then
            begin
              tryFactories:=100;
              if lAvailStructures>tryFactories-p^.fact then
              begin
                lFactories:=tryFactories;
                lMines:=SmallInt(lAvailStructures-tryFactories+p^.fact);
              end
              else begin
                tryFactories:=10;
                if lAvailStructures>tryFactories-p^.fact then
                begin
                  lFactories:=tryFactories;
                  lMines:=SmallInt(lAvailStructures-tryFactories+p^.fact);
                end
                else begin
                  lFactories:=p^.fact;
                  lMines:=lAvailStructures;
                end;
              end;
              lMines:=SmallInt(lMines+p^.mines);
            end
            else begin
              if lMines>p^.mines then
                lAvailStructures:=SmallInt(lAvailStructures-lMines+p^.mines);
              lFactories:=SmallInt(p^.fact+lAvailStructures);
            end;
          end;
        end;
      end
      else                          { factories stay at maximum }
      if lMaxIncome>mintax then
      begin
        intended:=True;
        intendedMines:=lMines;
        lMines:=SmallInt((LongInt(lMines)*mintax) div lMaxIncome);
        lMines:=SmallInt(MinL(lMines,(200*mintax) div lMaxIncome));
        if lMines>=intendedMines then intended:=False;
      end;
    end;

    if lMines>600 then lMines:=600;

    { the smallest number of mines that extracts as much as lMines }
    exitWhile:=False;
    lMines2:=lMines;
    while not exitWhile do
    begin
      Dec(lMines2);
      if lMines2<1 then Break;
      if p^.mines>lMines2 then Break;
      for i:=0 to 3 do
      begin
        extr2:=(LongInt(lMines)*p^.density[i]*lMiningRate) div 10000;
        if extr2>p^.ground[i] then extr2:=p^.ground[i];
        extr1:=(LongInt(lMines2)*p^.density[i]*lMiningRate) div 10000;
        if extr1>p^.ground[i] then extr1:=p^.ground[i];
        if extr1<>extr2 then begin exitWhile:=True; Break end;
      end;
    end;
    lMines:=SmallInt(lMines2+1);

    if lFactories<0 then lFactories:=-1;

    { colonist taxation }
    if getMaxColonistPopulation(p)<=p^.clans then
    begin
      o.mColTaxMethod:=Safetax;
      o.mColDesiredHappiness:=70;
    end
    else o.mColTaxMethod:=Growth;

    if ((p^.temp<=14) or (p^.temp>=85)) and (p^.owner<>Crystals) then
    begin
      o.mColTaxMethod:=Safetax;
      o.mColDesiredHappiness:=40;
    end;

    { native taxation }
    if (p^.natives>0) and (p^.nat_type<>Amorphous) then
    begin
      if p^.owner=Borg then               { the choice for the Borg is easy }
      begin
        o.mTaxMethod:=Safetax;
        o.mDesiredHappiness:=30;
        o.mColTaxMethod:=Safetax;
        o.mColDesiredHappiness:=98;
      end
      else if lPopLimit>p^.natives then   { growth possible }
      begin
        colPop:=getMaxColonistPopulation(p);
        { growing only pays if the colonists can collect the additional money
          (or, with Bovinoids, the additional supplies) }
        if (getIncome(p,p^.natives,colPop,safetaxOf(p,0),maximumTaxationIncome)<
            getIncome(p,lPopLimit,colPop,safetaxOf(p,lPopLimit),maximumTaxationIncome))
           or ((p^.nat_type=Bovinoid) and
               (MinD((p^.natives/10.0+9)/10,colPop)<MinD((lPopAfterGrowturns/10.0+9)/10,colPop))) then
        begin
          if (safetaxOf(p,0)<=growtax) and (p^.nat_type<>Bovinoid) then
          begin
            o.mTaxMethod:=Safetax;
            o.mDesiredHappiness:=70;
          end
          else if forceSafeTaxInsteadOfGrowth then
          begin
            o.mTaxMethod:=Safetax;
            o.mDesiredHappiness:=SmallInt(safeTaxInsteadOfGrowthTaxRate);
          end
          else begin
            o.mTaxMethod:=Growth;
            if p^.nat_type=Avian then
            begin
              { happiness the Avians gain in one turn without tax
                (the C++ program passes the native type where the government
                type belongs; kept as it is) }
              lHC:=10+getHappinessChange(p^.natives,0,p^.fact+p^.mines,p^.nat_type);
              if p^.nathappy+lHC>=90 then
                if not (p^.nathappy+lHC>=100) then
                begin                     { do not let them pass 90 % this turn }
                  o.mTaxMethod:=Safetax;
                  o.mDesiredHappiness:=88;
                end;
            end;
          end;
        end
        else begin
          o.mTaxMethod:=Safetax;
          o.mDesiredHappiness:=40;
          TryIntendedMines;
        end;
      end
      else begin
        o.mTaxMethod:=Safetax;
        o.mDesiredHappiness:=40;
        TryIntendedMines;
      end;
    end;

    { RANDGEN64 2.4: early tax.  While the colonists are few, the income from
      the natives is capped at the number of colonist clans already at a low
      tax rate.  Growing the natives brings nothing then (the money cannot be
      collected), the tax does.  So natives that are to grow are taxed up to
      the rate whose last percent still brings earlyTaxGain MC or more - but
      only if the colonists really limit the income (the next percent is cut),
      the rate stays low (-s)
      and the natives stay at 70 % happiness or above. }
    o.mEarlyTax:=0;
    if (earlyTaxGain>0) and (o.mTaxMethod=Growth) and (p^.natives>0) and (p^.clans>0) then
    begin
      j:=0;
      while (j<50) and
            (getIncome(p,p^.natives,p^.clans,j+1,maximumTaxationIncome)-
             getIncome(p,p^.natives,p^.clans,j,maximumTaxationIncome)>=earlyTaxGain) and
            (p^.nathappy+getHappinessChange(p^.natives,j+1,p^.fact+p^.mines,p^.govm)>=70) do Inc(j);
      { the colonists limit the income: at the next percent it reaches their clans }
      { ... and only at a low rate (up to -s, the safetax limit for growth); with
        more colonists the growth of the natives pays and stays first }
      if (j>0) and (j<=growtax) and (p^.natives*LongInt(j+1)*p^.govm div 5000>=p^.clans) then o.mEarlyTax:=j;
    end;

    { factories and mines are not updated if the previous factory order was
      not at maximum, i.e. a valuable planet }
    if (o.mFactories<=0) or gForcedUpdate then
    begin
      o.mFactories:=SmallInt(lFactories);
      o.mMines:=lMines;
    end;

    if o.mDefense>=0 then
    begin
      if defense>=0 then o.mDefense:=SmallInt(MaxL(defense,o.mDefense))
                    else o.mDefense:=-1;
    end;
  end;

function CommentPos (const line:AnsiString) : integer;      { RANDGEN64 2.1: ";" or "#", whichever comes first }
  var a,b : integer;
  begin
    a:=Pos(CommentChar,line); b:=Pos('#',line);
    if (a=0) or ((b>0) and (b<a)) then a:=b;
    CommentPos:=a;
  end;

{ order: the existing line of the planet without its comment ('' = none);
  returns the new line without line end }
function GenerateOrder (const oldOrder:AnsiString; p:PPlanet) : AnsiString;
  var o : TRandOrder;
      s, r : AnsiString;
      k : integer;

  function NumberAfter (c:AnsiChar; var value:SmallInt) : boolean;   { first c in s; a number behind it }
    var q : integer;
    begin
      q:=Pos(c,s);
      NumberAfter:=q>0;
      if (q>0) and (q<Length(s)) and (s[q+1] in ['0'..'9']) then
        value:=SmallInt(AToI(Copy(s,q+1,Length(s))));
    end;

  begin
    FillChar(o,SizeOf(o),0);
    o.mTaxMethod:=NoTax; o.mColTaxMethod:=NoTax;
    o.mFactories:=-1;

    if oldOrder<>'' then
    begin
      { parse the existing line: cut at the comment, upper case, look for the commands }
      s:=oldOrder;
      k:=CommentPos(s);
      if k>0 then s:=Copy(s,1,k-1);
      s:=UpperCase(s);
      NumberAfter('F',o.mFactories);
      NumberAfter('M',o.mMines);
      NumberAfter('D',o.mDefense);
      if (Pos('N',s)>0) and (Pos('XN',s)=0) then o.mTaxMethod:=Growth
      else if NumberAfter('T',o.mDesiredHappiness) then o.mTaxMethod:=Safetax;
      if Pos('C',s)>0 then o.mColTaxMethod:=Growth
      else if NumberAfter('A',o.mColDesiredHappiness) then o.mColTaxMethod:=Safetax;
    end;

    GetPlanet(o,p);

    if p^.id<100 then r:=Format('%.3d ',[p^.id]) else r:=IntToStr(p^.id)+' ';

    { special orders: hide the planet from scan or bioscan }
    if (hide<>DoNotHide) and (p^.defense<20) then
    begin
      if (p^.fact>15) or (p^.mines>20) then
        { the planet has structures to hide already: defense first }
      else if (o.mFactories<0) or (o.mFactories>=15) then r:=r+'f15 '
      else r:=r+'f'+IntToStr(o.mFactories)+' ';
      if hide=HideScan then r:=r+'d15 '
      else if hide=HideBioscan then r:=r+'d20 ';
    end;

    { the regular order }
    r:=r+'f';
    if o.mFactories>=0 then r:=r+IntToStr(o.mFactories);
    r:=r+' m';
    if o.mMines>=0 then r:=r+IntToStr(o.mMines);
    if o.mDefense>=0 then r:=r+' d'+IntToStr(o.mDefense)
    else if o.mDefense=-1 then r:=r+' d';

    if (p^.natives<>0) and (p^.nat_type<>Amorphous) then
    begin
      if (o.mTaxMethod=Growth) and (o.mEarlyTax>0) then      { RANDGEN64 2.4: see GetPlanet }
        r:=r+' t70 xn'+IntToStr(o.mEarlyTax)
      else if o.mTaxMethod=Growth then r:=r+' n'
                             else r:=r+' t'+IntToStr(o.mDesiredHappiness);
    end;

    if o.mColTaxMethod<>Growth then r:=r+' a'+IntToStr(o.mColDesiredHappiness);

    GenerateOrder:=r;
  end;

{ ---------------------------------------------------------------- the files }

function ReadPlanets : boolean;
  var f : file;
      pl : TPlanet;
      number : SmallInt;
      p, fromP, toP, i, found, got : integer;
      err : boolean;
      fname : string;
  begin
    err:=False; found:=0;
    if player<>0 then begin fromP:=player; toP:=player end
                 else begin fromP:=1; toP:=11 end;
    for p:=fromP to toP do
    begin
      fname:='pdata'+IntToStr(p)+'.dat';
      if not FileExists(fname) then fname:=UpperCase(fname);
      if not FileExists(fname) then Continue;
      Assign(f,fname);
      FileMode:=0;
      {$I-} Reset(f,1); {$I+}
      if IOResult<>0 then Continue;
      if not quiet then WriteLn('found planet data of player ',p);
      Inc(found);
      case player of
        0  : player:=p;
        -1 : ;
        else if fromP<>toP then player:=-1;
      end;
      number:=0;
      BlockRead(f,number,2,got);
      if got<>2 then err:=True;
      i:=0;
      while (i<number) and not err do
      begin
        BlockRead(f,pl,PlSize,got);
        if got<>PlSize then begin err:=True; Break end;
        pl.temp:=SmallInt(100-pl.temp);
        { RANDGEN64 2.3: the planet file of a planets.nu game also holds planets
          that were merely seen (other owner or none) - no line for those }
        if (pl.id>0) and (pl.id<=PlanetNr) and (pl.owner=p) then
          if pdata[pl.id]=nil then
          begin
            New(pdata[pl.id]);
            pdata[pl.id]^:=pl;
            pdata[pl.id]^.owner:=p;
          end;
        Inc(i);
      end;
      Close(f);
    end;
    if err then WriteLn('i/o error while reading the planet data')
    else if found=0 then
    begin
      err:=True;
      WriteLn; WriteLn('ERROR : no planet data found !!!');
    end;
    ReadPlanets:=not err;
  end;

const
  NewIniCodes : array [0..36] of string[3] =
    ('NAL','al?','bdm','bum','bt?','ff?','FF?','ee?','mkt','md?','mi?','msc','mf?','pop','trg',
     'cln','gs?','HYP','lfm','nbr','NTP','con','noc','ATT','NUK','dmp','PB?','SMF','LMF','GE?',
     'GB?','GT?','UE?','UB?','UT?','UA?','TM?');

function IsStars (const s:AnsiString) : boolean;
  begin
    IsStars:=Copy(s,1,3)='***';
  end;

{ RANDGEN64 2.1/2.2: a planet line whose remark begins with "keep" ("#keep", the
  remark sign of Randmax, or ";keep") is fixed: it stays exactly as it is until
  the mark is taken away again.  VPA64 sets and removes the mark (K at the
  planet).  Remarks may begin with "#" as well as with ";". }
function IsFixed (const line:AnsiString) : boolean;
  var k : integer;
  begin
    k:=CommentPos(line);
    IsFixed:=(k>0) and ((LowerCase(Copy(line,k+1,4))='keep') or (LowerCase(Copy(line,k+1,4))='fest'));   { 2.2: "keep"; "fest" from 2.1 still counts }
  end;

function GenerateIni : boolean;
  var ini, old : Text;
      line, comment : AnsiString;
      i, id, k : integer;
      haveOld : boolean;
  begin
    GenerateIni:=False;
    for i:=0 to PlanetNr do begin orders[i]:=''; hasOrder[i]:=False end;

    if FileExists('randmax.bak') and not DeleteFile('randmax.bak') then
    begin
      WriteLn('can''t delete RANDMAX.BAK : access denied');
      Exit;
    end;
    haveOld:=FileExists('randmax.ini');
    if haveOld then
    begin
      if not RenameFile('randmax.ini','randmax.bak') then
      begin
        WriteLn('can''t rename RANDMAX.INI to RANDMAX.BAK : access denied');
        Exit;
      end;
    end
    else newini:=True;

    Assign(ini,'randmax.ini');
    {$I-} Rewrite(ini); {$I+}
    if IOResult<>0 then begin WriteLn('can''t open RANDMAX.INI for writing'); Exit end;

    if not newini then
    begin
      Assign(old,'randmax.bak');
      Reset(old);
      { first section: friendly codes, copied up to the line of stars }
      while not Eof(old) do
      begin
        ReadLn(old,line);
        WriteLn(ini,line);
        if IsStars(line) then Break;
      end;
      { second section: the planet orders are collected, everything else is copied }
      while not Eof(old) do
      begin
        ReadLn(old,line);
        if IsStars(line) then Break;
        id:=AToI(line);
        if ((id>0) and (id<=PlanetNr)) or ((id=0) and (Copy(line,1,3)='000')) then
        begin
          orders[id]:=line;
          hasOrder[id]:=True;
        end
        else WriteLn(ini,line);
      end;
    end
    else begin
      if not quiet then WriteLn('creating NEW randmax.ini');
      for i:=Low(NewIniCodes) to High(NewIniCodes) do WriteLn(ini,NewIniCodes[i]);
      WriteLn(ini,'RMT');
      WriteLn(ini,'***');
    end;

    for i:=1 to PlanetNr do
      if pdata[i]<>nil then
      begin
        { RANDGEN64: with -a an existing line stays exactly as it is.  The C++
          program appended a second comment or an empty line to it. }
        if hasOrder[i] and not gUpdate then Continue;
        if hasOrder[i] and IsFixed(orders[i]) then Continue;       { RANDGEN64 2.1 }
        comment:='';
        k:=CommentPos(orders[i]);
        if k>0 then comment:=Copy(orders[i],k,Length(orders[i]));
        if (comment<>'') and (comment[1]='#') then comment:=' '+comment;    { Randmax wants a blank before "#" }
        orders[i]:=GenerateOrder(orders[i],pdata[i])+comment;
        hasOrder[i]:=True;
      end;

    if not hasOrder[0] then WriteLn(ini,'000 n c1');
    for i:=0 to PlanetNr do
      if hasOrder[i] then WriteLn(ini,orders[i]);
    WriteLn(ini,'***');

    if not newini then
    begin
      while not Eof(old) do                { third section }
      begin
        ReadLn(old,line);
        WriteLn(ini,line);
      end;
      Close(old);
    end
    else begin
      WriteLn(ini,'not');
      WriteLn(ini,'cot');
      WriteLn(ini,'hca');
      WriteLn(ini,'cda');
      WriteLn(ini,'nt% 100');
      WriteLn(ini,'cth 40');
      WriteLn(ini,'nth 40');
      WriteLn(ini,'cts 70');
      WriteLn(ini,'nts 70');
      WriteLn(ini,'ntx 70');
      WriteLn(ini,'ctx 70');
      WriteLn(ini,'mmc ',maximumTaxationIncome);
      if player=6 then WriteLn(ini,'mnt 20; this must be put for the Borg')
                  else WriteLn(ini,'# mnt 20 ; this must be put for the Borg');
      WriteLn(ini,'mnn ',MINNAT);
    end;
    Close(ini);
    GenerateIni:=True;
  end;

procedure PrintHelp;
  begin
    WriteLn;
    WriteLn('Usage:  RANDGEN64 [DIRECTORY] [options]      (options with - or /)');
    WriteLn('  -a      do not change existing planet lines, only add missing ones');
    WriteLn('  -b      hide planet from bioscan ("f15 d20" before the order)');
    WriteLn('  -dNNN   defense order for every planet (default 21), -d alone = maximum');
    WriteLn('  -eNNN   tax growing natives while the colonists cap their income, if each %');
    WriteLn('          brings NNN MC or more, up to the -s rate (default 10, -e0 = off; Randmax64 3.7)');
    WriteLn('  -f      force the update of all planet lines (also factories/mines set by hand)');
    WriteLn('  -gNNN   turns for the population calculation (default ',GROWTURNSDEF,')');
    WriteLn('  -h      hide planet from scan ("f15 d15" before the order)');
    WriteLn('  -iNNN   income limit for factory maximization (default ',NOFACT,')');
    WriteLn('  -mNNN   mining rate (default ',MiningRateDef,', Lizards ',MiningRateLizards,', Feds ',MiningRateFeds,')');
    WriteLn('  -n      generate a new randmax.ini (the old one becomes randmax.bak)');
    WriteLn('  -oNNN   turns to mine out a planet (default ',MINETURN,')');
    WriteLn('  -pNN    only for player NN');
    WriteLn('  -q      quiet');
    WriteLn('  -rNNN   income limit for mine reduction (default ',MINTAXDEF,')');
    WriteLn('  -sNN    safetax limit for growth taxation (default ',GROWTAXDEF,')');
    WriteLn('  -tNNN   tax rate (default ',TaxRevenue,', Feds ',TaxRevenueFeds,')');
    WriteLn('  -uNNNNN maximum income per planet (default ',MaxTaxationIncomeDef,')');
    WriteLn('  -vNNN   safe tax the natives at NNN % happiness instead of growing them (default ',SafeTaxRateDef,')');
    WriteLn('  -xNNN   trans uranium rate (default ',TransUraniumRateDef,')');
  end;

procedure ParseArgs (var path:string);
  var i, p : integer;
      a, v : string;
  begin
    for i:=ParamCount downto 1 do
    begin
      a:=ParamStr(i);
      { RANDGEN64: options may start with - or /.  The C++ program knew only -
        and took /p3 for the directory. }
      if (Length(a)<2) or not (a[1] in ['-','/']) or
         ((a[1]='/') and (DirectoryExists(a))) then begin path:=a; Continue end;
      v:=Copy(a,3,3);
      p:=AToI(v);
      case UpCase(a[2]) of
        'A' : gUpdate:=False;
        'B' : hide:=HideBioscan;
        'D' : if v='' then defense:=-1 else if p>0 then defense:=p;
        'E' : if (p>=0) and (p<1000) then earlyTaxGain:=p;     { RANDGEN64 2.4 }
        'F' : begin gForcedUpdate:=True; gUpdate:=True end;
        'G' : if (p>0) and (p<500) then growturns:=p;
        'H' : hide:=HideScan;
        'I' : if (p>0) and (p<500) then nofactLimit:=p;
        'M' : begin miningrate:=p; if (miningrate<=0) or (miningrate>500) then miningrate:=-1 end;
        'N' : newini:=True;
        'O' : if (p>0) and (p<500) then gMineTurns:=p;
        'P' : if (p>0) and (p<12) then player:=p;
        'Q' : quiet:=True;
        'R' : if (p>0) and (p<500) then mintax:=p;
        'S' : if (p>0) and (p<15) then growtax:=p;
        'T' : begin taxrate:=p; if (taxrate<0) or (taxrate>500) then taxrate:=-1 end;
        'U' : begin p:=AToI(Copy(a,3,5)); if p>0 then maximumTaxationIncome:=p end;
        'V' : begin p:=AToI(Copy(a,3,4)); forceSafeTaxInsteadOfGrowth:=True;
                    if p>0 then safeTaxInsteadOfGrowthTaxRate:=p end;
        'X' : begin transUraniumRate:=TransUraniumRateDef; if p>0 then transUraniumRate:=p end;
        else WriteLn('unknown parameter ',a);
      end;
    end;
  end;

var path, oldpath : string;
    i : integer;
begin
  for i:=0 to PlanetNr do pdata[i]:=nil;
  path:='.';
  ParseArgs(path);
  if growturns<gMineTurns then gMineTurns:=growturns;

  oldpath:=GetCurrentDir;
  if not SetCurrentDir(path) then
  begin
    WriteLn; WriteLn('ERROR : can''t change to directory ',path);
    PrintHelp;
    Halt(2);
  end;

  if not quiet then
  begin
    WriteLn(VersionText);
    Write('Setup: tax rate ');        if taxrate<>-1 then Write(taxrate) else Write('default');
    Write(', mining rate ');          if miningrate<>-1 then Write(miningrate) else Write('default');
    Write(', defense ');
    case defense of
      -1 : Write('max');
      0  : Write('none');
      else Write(defense);
    end;
    WriteLn;
    WriteLn('       mine turns ',gMineTurns,', mine income ',mintax,', no-factory income ',nofactLimit,
            ', grow turns ',growturns,', safetax ',growtax,', max income ',maximumTaxationIncome);
    if forceSafeTaxInsteadOfGrowth then WriteLn('       force safe tax: ',safeTaxInsteadOfGrowthTaxRate);
    if hide=HideScan then WriteLn('       hide from scan');
    if hide=HideBioscan then WriteLn('       hide from bioscan');
    if transUraniumRate<>TransUraniumRateDef then WriteLn('       trans uranium rate: ',transUraniumRate);
  end;

  i:=0;
  if ReadPlanets then
  begin
    if not GenerateIni then i:=1
    else if not quiet then WriteLn('randmax.ini written.');
  end
  else begin
    PrintHelp;
    i:=1;
  end;
  SetCurrentDir(oldpath);
  Halt(i);
end.
