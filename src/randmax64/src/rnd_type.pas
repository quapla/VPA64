{ Randmax64: 64-bit port and changes (C) 2026 by Steffen Frey (MPL 2.0, see ../LICENSE.txt). }
{$define RANDMAX}
{$define RANDMAX_DOS}

unit rnd_type;

interface


{ ***************************************************************
  Here come the global data structures. 

  To avoid a clash with Pascal utils using randmax, all
  types and functions will have a preceding "rm_". 

  The standard types (planets, ships, bases) follow the classic
  VGAP data structures, so most accessor routines in external
  utils will just have to do a cast.
  ***************************************************************}
type
{$IFNDEF WIN32}
  smallint=integer;
  smallword=word;
{$ENDIF}
  rm_PlanetCommandLineString=string;
  rm_PlanetCommandLinePtr=^rm_PlanetCommandLineString;
  rm_FriendlyCodeType = array[1..3] of char;

      rm_planet=packed record
	       owner,id                 : smallint;
	       fc                       : rm_FriendlyCodeType;
	       mines,factories,defense  : smallint;
	       mined                    : array[1..4] of longint;
	       clans,supplies,mc        : longint;
	       ground                   : array[1..4] of longint;
	       density                  : array[1..4] of smallint;
	       col_tax,nat_tax          : smallint;
	       col_m,nat_m,nat_govm     : smallint;
	       natives                  : longint;
	       nat_type,temp            : smallint;
	       build_base               : smallint; {0 oder 1}
	      end;


      rm_base=packed record
	     id,owner,defense,damage        : smallint;
	     tl                             : array[1..4] of smallint;
	     eng                            : array[1..9] of smallint;
	     hulls                          : array[1..20] of smallint;
	     beams,tubes,torps              : array[1..10] of smallint;
	     fighters,ship_to_fix,fix_rec,po : smallint;
	     to_build                       : array[1..7] of smallint;
		{hull relative,eng,beam,#beams,torp,#torp, bla }
	    end;



      rm_ship=packed record
	    id,owner                      : smallint;
	    fc                            : rm_FriendlyCodeType;
	    warp,wayX,wayY,locX,locY,eng,
	    hull,beamT,beamN,bays,torpT,
	    fish,tubes,mission,primen,
	    towed_ship,dam,crew,col       : smallint;
	    name                          : array[1..20] of char;
	    fuel,trit,dur,moly,suppl      : smallint;
	    dump                          : array[1..7] of smallint;
	       {fuel,trit,dur,moly,col,suppl,planet_to_dump (00 for jetison)}
	    transf                        : array[1..7] of smallint;
	       {fuel,trit,dur,moly,col,suppl,ship_to_transfer}
	    ship_to_intercept             : smallint;
	    mc                            : smallint;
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
  RM_TAX_UNSPECIFIED = 0;
  RM_TAX_GROWTH = 1;
  RM_TAX_SAFE = 2;
  RM_TAX_NONE=3;

  PI = 3.14159;

type

  { tax order helper structure}
  rm_TaxCommand = record
    TaxMethod: longint;         { no tax / safetax / growtax }
    MinClans: longint;          { min clans before we start taxing }
    SafetaxTarget: longint;     { target happyness for safetax }
    MaxTax: longint;            { maximal tax rate }
    TaxRate: longint;           { config in percent }
    DoOvertax: Boolean;         { . }
    MinIncome: longint;         { minimal revenue before we start taxing }
    ClimateLimitsPopulation: Boolean;    { . }
    ClimateLimit: longint;               { limit if climate does not limit population }
  end;


  { main randmax configuration }
  rm_RandmaxConfigType = record
    { taxation }
    BorgAssimilationGrowtax: Boolean;       { Use growtax even if still assimilating }

    DefaultColTax,
    DefaultNatTax:                          rm_TaxCommand; { defaults as initializes from
                                                             the third section and the 000 planet }
    { miscellaneous stuff }
    SwitchToSafeTaxThreshold: double;         { at which percentage of max pop do we switch from growth to safetax? }
    MinCollectPercentage : double;            { nt% value }
    MaxPlanetaryIncome: longint;            { . }
    DoRandomizeFriendlyCodes: Boolean;      { . }
    CrystalDesertAdvantage: Boolean;        { . }
    CrystalSinBehaviour: Boolean;           { . }
    MaxNumHsssShips: longint;               { . }
    HissEffectRate: longint;                { happiness bonus per hissing ship }
    IsWinplan: Boolean;                     { . }
    IsVerbose: Boolean;                     { . }
    DoSellSupplies: Boolean;                { sell supplies on all planets }
    MaxSupplies: Integer;                   { supplies to keep if selling is enabled }
{    NU: Boolean;     }                     { use Planets.Nu structures calculation}
    DefaultUseNU : Boolean;                 { use Planets.Nu structures calculation}
    DefaultNUNoSupplies : Boolean;          { use NU no supplies calculation, uses only MC }

   end;


CONST 
      hullnr = 105;
      engnr  =   9;
      torpnr =  10;
      beamnr =  10;

      gen_size=157; { sizeof() always returns a multiple of 4 in Delphi }

type
      planet = rm_planet;
      planetptr = ^planet;
      planet_data  = array[1..RM_NUM_PLANETS] of planetptr;

      base = rm_base;
      baseptr=^rm_base;
      base_data = array[1..RM_NUM_PLANETS] of baseptr;

      ship = rm_ship;
      shipptr=^rm_ship;
      ship_data=array[1..RM_NUM_SHIPS] of shipptr;


      hull      = packed record
		    name              : array [1..30] of char; {longname}
		    nr, bla ,
		    trit,dur,moly,
		    fuel,crew,eng,
		    mass,tech,cargo,
		    bays,tubes,beams,
		    MC                : smallint;
		  end;

      engine        = packed record
			name          : array [1..20] of char;
			MC,
			trit,dur,moly,
			tech          : smallint;
			power         : array [1..9] of record
					      X,Y    : smallint;
					end
		      end;

      torp          = packed record
			name          : array [1..20] of char;
			unitcost,MC,
			trit,dur,moly,
			mass,tech,
			kill,destroy  : smallint;
		      end;

      beam          = packed record
			name          : array [1..20] of char;
			MC,
			trit,dur,moly,
			mass,tech,
			kill,destroy  : smallint;
		      end;



      mining       = array[1..4] of array[1..3] of longint;
                              { mined, in ground, density }
     reg_array = array [1..2] of array [1..25] of longint;
      reg_arrayptr = ^reg_array;

  (* Score of a player *)
  tscore=record
    wPlanets,wCapitalShips,wFreighters,wBases:smallint;
  end;
  pscorearray=^tscorearray;
  tscorearray=array[1..11]of tscore;
      
  (* GEN??.DAT turn, scores ...*)
  pgendata=^tgendata;
  tgendata=packed record
    sDataHost:array[0..9]of char;
    sTimeHost:array[0..7]of char;
    Scores:tscorearray;  (*Score of each player (player's nr. = index)*)
    wPlayer:smallint;                  (*player ID*)
    bpassword:array[0..20]of char; (* Password
                The password has 10 characters (padded with NULs). Each
                character of the password is calculated as follows:
                ch[i] = pw[i]-pw[19-i]+32  where pw=this array indexed from
                                           0 to 19, i runs from 0 to 9 *)
    lCS_Ship:longint;  (*BYTE-wise checksum over SHIP??.DAT  & SHIP??.DIS  (offset 0x81)*)
    lCS_Planet:longint;(*BYTE-wise checksum over PDATA??.DAT & PDATA??.DIS (offset 0x85)*)
    lCS_Base:longint;  (*BYTE-wise checksum over BDATA??.DAT & BDATA??.DIS (offset 0x89)*)
    wpasswordchange:smallint;  (*0, if the password has changed 13dec*)
    bnewpassword:array[0..9]of char; (*New password, if any: each byte is increased by 32h (50 dec)*)
    wTurnNr:smallint;      (*Current turn number                               (offset 0x99)*)
    wCheck:smallint;       (*Checksum over file timestamp = sum of bytes at 0 to 17 *)
  end;
  (* +118 10 BYTEs   (second part of password data)
                Signature 1 is these 10 bytes.
                Increase the first byte by 1, the second by 2 and so on.
                The result is Signature 2. *)

(*  Thinking about this a bit more (always a good idea) the last ten bytes
in the files are the same as the second ten bytes of the sig in the gen
file incremented by their index + one.*)

  (* packed GEN??.DAT turn, scores ...*)
  tgenrst=packed record
    sDataHost:array[0..9]of char;
    sTimeHost:array[0..7]of char;
    Scores:array[1..11]of tscore;  (*Score of each player (player's nr. = index)*)
    wPlayer:smallint;                  (*?*)
    bUnknown:array[0..19]of char;
    wUnknown:array[1..6]of smallint;
    wTurnNr:smallint;      (*Current turn number *)
    wCheck:smallint;       (*Checksum over file ???*)
  end;

  (* FIZZ.BIN *)
  tfizzrst=packed record
    bchecksums:array[1..11,1..3]of longint; (*11 records of 12 bytes for each race.
      Undefined if this race  doesn't play in this directory:
                 +0     DWORD   Checksum for ships, equal to the number in
                                GENx.DAT, increased by 667
                 +4     DWORD   Checksum for planets, equal to the number in
                                GENx.DAT, increased by 1667
                 +8     DWORD   Checksum for starbases, equal to the number in
                                GENx.DAT, increased by 1262*)
    lunknown:longint; (* +132    DWORD   ? (probably unused)*)
    breg1:array[0..99]of byte; (* +136 25 DWORDs  String 1 (encrypted) *)
    breg2:array[0..99]of byte; (* +236 25 DWORDs  String 2 (encrypted) *)
    lchecksum:longint; (*+336    DWORD   Checksum. Equal to the sum of all DWORDs in the above
                                        strings, increased by 668 (a number having nothing in common with 13).*)
  end;


  pcontrol=^tcontrol;
  tcontrol=packed record
    sfile,pfile,bfile:array[1..500]of longint;
    wzero:smallint;
  end;

  pcontrol999=^tcontrol999;
  tcontrol999=packed record
    sfile,pfile,bfile:array[1..500]of longint;
    sfile999:array[1..999]of longint;
  end;

 
      str80        = string[80];
      str20        = string[20];
      str15        = string[15];
      str25        = string[25];
      c20          = array[1..20] of char;
      c10          = record
                       b: array[1..10] of char;
                     end;  

type RM_LOG_TYPE = (RM_BEFORE, RM_AFTER, RM_LOG, RM_PROCESS);
                     

VAR   planets          : planet_data;
      planet_scannedby : array[1..RM_NUM_PLANETS,1..11] of boolean;
      bases            : base_data;
      ships            : ship_data;
      names            : array[1..RM_NUM_PLANETS] of str15;
      newpath,oldpath  : str80;
      hulls            : array[1..hullnr] of hull;
      torps            : array[1..torpnr] of torp;
      beams            : array[1..beamnr] of beam;
      engs             : array[1..engnr] of engine;
      truehull         : array[1..11,1..20] of smallint;
      xyplan           : packed array[1..RM_NUM_PLANETS, 1..3] of smallint;

      PlayerFizzData : tfizzrst;
      PlayerControlData: tcontrol;
      mPath: String;


  { main config }
  rm_RandmaxConfig: rm_RandmaxConfigType;
      

function rm_IsPlanetExist(pID: Longint): boolean;
function rm_IsShipExist(pID: Longint): boolean;
function rm_IsBaseExist(pID: Longint): boolean;

procedure rm_GetPlanetData(pID: Longint; var pPlanet: rm_Planet);  { return the data of a single planet }
procedure rm_GetShipData(pID: Longint; var pShip: rm_Ship);   { return the data of a single ship }
procedure rm_GetBaseData(pID: Longint; var pBase: rm_Base);    { return the data of a single base }
procedure rm_SetPlanetData(pID: Longint; pPlanet: rm_Planet);   { set the data of a single planet }
procedure rm_SetShipData(pID: Longint; pShip: rm_Ship);       { set the data of a single ship }
procedure rm_SetBaseData(pID: Longint; pBase: rm_Base);       { set the data of a single base }

procedure rm_LogMessage(pMessage: String; pLogType: RM_LOG_TYPE);        { print a message (default is stdout) }
procedure rm_Fail(pMessage: String);        { exit program with an error message }


{$ifdef RANDMAX_DOS}
procedure assert(pCond: Boolean);
function IntToStr(pInt: longint): String;
function BoolToStr(b: Boolean): String;
function LowerCase (S : String ) : String;

{$endif}


implementation

{$ifdef RANDMAX_GUI}
uses randmax_gui, sysutils, dialogs;
{$endif}



{$ifdef RANDMAX_DOS}
procedure assert(pCond: Boolean);
begin
  if not(pCond) then begin
    writeln('assertion failed!');
    halt;
  end;
end;


function IntToStr(pInt: longint): String;
var
  lStr: String;
begin
  str(pInt, lStr);
  IntToStr := lStr;
end;

function BoolToStr(b: Boolean): string;
begin
  if b then
    BoolToStr := 'True'
  else
    BoolToStr := 'False';
end;

function LowerCase (S : String ) : String;
 Var
  I : longint;
begin
  for I := 1 to length(s)  do
    if ((S[I]>='A') and (S[I]<='Z'))  then
      S[I] :=  Chr( Ord( S[I] ) + 32 );
  LowerCase := S;
end;
{$endif}


{$ifdef RANDMAX}


function rm_IsPlanetExist(pID: Longint): boolean;
begin
  rm_IsPlanetExist := (planets[pID] <> nil);
end;

{ return true if a ship exists }
function rm_IsShipExist(pID: Longint): boolean;
begin
  rm_IsShipExist := (ships[pID] <> nil);
end;

{ return true if a base exists }
function rm_IsBaseExist(pID: Longint): boolean;
begin
  rm_IsBaseExist := (bases[pID] <> nil);
end;


{ return the data of a single planet }
procedure rm_GetPlanetData(pID: Longint; var pPlanet: rm_Planet);
begin
  assert(rm_IsPlanetExist(pID));
  pPlanet := planets[pID]^;
end;

{ return the data of a single ship }
procedure rm_GetShipData(pID: Longint; var pShip: rm_Ship);
begin
  assert(rm_IsShipExist(pID));
  pShip := ships[pID]^;
end;

{ return the data of a single base }
procedure rm_GetBaseData(pID: Longint; var pBase: rm_Base);
begin
  assert(rm_IsBaseExist(pID));
  pBase := bases[pID]^;
end;

{ set the data of a single planet }
procedure rm_SetPlanetData(pID: Longint; pPlanet: rm_Planet);
begin
  assert(rm_IsPlanetExist(pID));
  planets[pID]^ := pPlanet;
end;

{ set the data of a single ship }
procedure rm_SetShipData(pID: Longint; pShip: rm_Ship);
begin
  assert(rm_IsShipExist(pID));
  ships[pID]^ := pShip;
end;

{ set the data of a single base }
procedure rm_SetBaseData(pID: Longint; pBase: rm_Base);
begin
  assert(rm_IsBaseExist(pID));
  bases[pID]^ := pBase;
end;

{$endif}



{ print a message (default is stdout) }
procedure rm_LogMessage(pMessage: String; pLogType: RM_LOG_TYPE);
begin
{$ifdef RANDMAX_GUI}
  frmRandmax.Log(pMessage, pLogType);
{$else}
  if (pLogType=RM_LOG) or ((rm_RandmaxConfig.IsVerbose) and (pLogType in [RM_AFTER, RM_PROCESS]))
  then writeln(pMessage);
{$endif}
end;

{ error exit }
procedure rm_Fail(pMessage: String);
begin
{$ifdef RANDMAX_GUI}
  MessageDlg(pMessage, mtError, [mbOK], 0);
{$else}
  writeln(pMessage);
{$endif}
  halt;
end;


end.
