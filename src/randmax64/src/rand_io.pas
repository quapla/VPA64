{ Randmax64: 64-bit port and changes (C) 2026 by Steffen Frey (MPL 2.0, see ../LICENSE.txt). }
{ ***************************************************************
  This is the unit where randmax reads and writes the player data.

  If randmax is integrated into other programs, these routines
  are probably not neccesary.

  Most of the code comes from the old randmax or plantabl. All of
  the checksum stuff was written by Stefan Glasauer (thanks!).
  
  No attempt has been made to tidy up messy code. 
  ***************************************************************}
unit rand_IO;


interface

uses rnd_type; {RANDMAX64: dos is in the implementation part}



function Read_Playerdata(pPlayer: smallint; pPath: String): Boolean;
function Write_Playerdata: Boolean;
function ReadXYData(pPath: String): Boolean;
procedure rm_RenameFile(pOldName, pNewName: String);
function computegenchecks(race:smallint): boolean;
function computeracecontrol(arace:smallint) : Boolean;
procedure computefizz;

function rm_InitPlayerData(pSubdir: String; pPlayer: Integer) : Boolean;   { read global data }
function rm_WritePlayerData(pSubdir: String; pPlayer: Integer): Boolean;  { Write player data, including checksum correction }

function CheckFiles(pSubdir: String; pPlayer: Integer) : Boolean;


implementation

{$ifdef RANDMAX_GUI}
uses SysUtils, rnd_util, randmax_gui;
{$endif}

{$ifdef RANDMAX_DOS}
uses dos;
{$endif}

type
  tbytearr=array[1..$FFFF]of byte;

const
  PATH_LENGTH = 255;
  gamedir = '.';
  
var
  mPlayerIsActive: array[1..11] of boolean;



function checksum(var item;size:word):longint;
var
  i:word;
  sum:longint;
begin
  sum:=0;
  for i:=1 to size do
    sum:=sum+tbytearr(item)[i];
  checksum:=sum;
end;


function getchecksum(s:string):longint;
var
  f:file;
  buf:pointer;
  lResult: longint;
begin
  getchecksum := 0;
  assign(f,s);
  {$I-}reset(f,1);{$I+}
  if ioresult=0 then begin
    getmem(buf,filesize(f));
    blockread(f,buf^,filesize(f));
    lResult:=checksum(buf^,filesize(f));
    freemem(buf,filesize(f));
    close(f);
  end;
  getchecksum := lResult;
end;


function genname(pPlayer: Integer): String;
begin
  genname := mPath + '\gen' + IntToStr(pPlayer) + '.dat';
end;

function playercontrolname(pPlayer: Integer): String;
begin
  playercontrolname := mPath + '\contrl' + IntToStr(pPlayer) + '.dat';
end;


function shipname(pPlayer: Integer): String;
begin
  shipname := mPath + '\ship' + IntToStr(pPlayer) + '.dat';
end;

function planname(pPlayer: Integer): String;
begin
  planname := mPath + '\pdata' + IntToStr(pPlayer) + '.dat';
end;

function basename(pPlayer: Integer): String;
begin
  basename := mPath + '\bdata' + IntToStr(pPlayer) + '.dat';
end;

function xyname(pPlayer: Integer): String;
begin
  xyname := mPath + '\xyplan' + IntToStr(pPlayer) + '.dat';
end;

function controlname: String;
begin
  controlname := mPath + '\control.dat';
end;



function bakname(basename: String): string;
begin
  bakname := copy(basename, 0, Length(basename)-3) + 'bak';
end;

function disname(basename: String): string;
begin
  disname := copy(basename, 0, Length(basename)-3) + 'dis';
end;


procedure GetSignature2(pPlayer: Integer; var pRet: c10);
var
  gen:tgendata;
  i: Integer;
  f : file;
begin
{$i-}
  { read gen.dat }
  assign(f,genname(pPlayer));

  reset(f,1);
  
  blockread(f,gen,GEN_SIZE);
  close(f);
{$i+}

  if (ioresult = 0) then begin
    { pw signature from gen.dat }
    for i:=10 to 19 do pRet.b[i-9] := chr(ord(gen.bpassword[i])+ i - 9);
  end
  else rm_LogMessage('could not read ' + genname(pPlayer), RM_LOG);

end;



function computegenchecks(race:smallint) : Boolean;
var
  gen:tgendata;
  i:word;
  f:file;
  lResult: Boolean;
begin
  assign(f,bakname(genname(race)));
  {$I-}erase(f);{$I+}
  i:=ioresult;
  assign(f,genname(race));
  {$I-}reset(f,1);{$I+}

  lResult := (ioresult=0);
  if lResult then begin
    blockread(f,gen,GEN_SIZE);
    close(f);
    rename(f,bakname(genname(race)));

    gen.lCS_ship:=getchecksum(shipname(race));
    gen.lCS_ship:=gen.lCS_ship+getchecksum(disname(shipname(race)));
    gen.lCS_planet:=getchecksum(planname(race));
    gen.lCS_planet:=gen.lCS_planet+getchecksum(disname(planname(race)));
    gen.lCS_base:=getchecksum(basename(race));
    gen.lCS_base:=gen.lCS_base+getchecksum(disname(basename(race)));

    assign(f,genname(race));
    {$I-}rewrite(f,1);{$I+}
    lResult := (ioresult=0);
    if lResult then begin
      blockwrite(f,gen,GEN_SIZE);
      close(f);
    end
    else  rm_LogMessage('could not write ' + genname(race), RM_LOG);

  end
  else rm_LogMessage('fatal error: can''t read ' + genname(race), RM_LOG);

  lResult := lResult and (ioresult = 0);
  computegenchecks := lResult; 
end;

procedure computefizz;
var
  gen:tgendata;
  fizz:tfizzrst;
  i:word;
  f:file;
begin
  assign(f,mPath + '\fizz.bak');
  {$I-}erase(f);{$I+}
  i:=ioresult;
  assign(f,mPath + '\fizz.bin');
  {$I-}reset(f,1);{$I+}
  if ioresult=0 then begin
    blockread(f,fizz,sizeof(fizz));
    close(f);
    rename(f,mPath + '\fizz.bak');
    for i:=1 to 11 do begin
      assign(f,genname(i));
      {$I-}reset(f,1);{$I+}
      if ioresult=0 then begin
        blockread(f,gen,GEN_SIZE);
        close(f);
        fizz.bchecksums[i,1]:=gen.lCS_ship+667;
        fizz.bchecksums[i,2]:=gen.lCS_planet+1667;
        fizz.bchecksums[i,3]:=gen.lCS_base+1262;
      end;

    end;
    assign(f,mPath + '\fizz.bin');
    {$I-}rewrite(f,1);{$I+}
    if ioresult=0 then begin
      blockwrite(f,fizz,sizeof(fizz));
      close(f);
    end;
  end;
end;


function computeracecontrol(arace:smallint) : Boolean;
var
  control:pcontrol999; (*size 9996*)
  f:file;
  n,i:word;
  ship:rm_ship;
  base:rm_base;
  planet:rm_planet;
  host999, lResult:boolean;
begin

  lResult := True;
  new(control);
  fillchar(control^,sizeof(tcontrol999),0);
  rm_RenameFile(playercontrolname(arace), bakname(playercontrolname(arace)));
    host999:=false;
    assign(f,shipname(arace));
    {$I-}reset(f,1);{$I+}
    if ioresult=0 then begin
      blockread(f,n,sizeof(n));
      for i:=1 to n do begin
        blockread(f,ship,sizeof(ship));
        if ship.id<1 then {RANDMAX64}
        else if ship.id<=500 then
          control^.sfile[ship.id]:=checksum(ship,sizeof(ship))
        else if ship.id<=999 then begin
          control^.sfile999[ship.id]:=checksum(ship,sizeof(ship));
          host999:=true;
        end;
      end;
      close(f);

    assign(f,planname(arace));
    {$I-}reset(f,1);{$I+}
    if ioresult=0 then begin
      blockread(f,n,sizeof(n));
      for i:=1 to n do begin
        blockread(f,planet,sizeof(planet));
        if (planet.id>=1) and (planet.id<=500) then {RANDMAX64}
          control^.pfile[planet.id]:=checksum(planet,sizeof(planet));
      end;
      close(f);
    end
    else lResult := false;

    assign(f,basename(arace));
    {$I-}reset(f,1);{$I+}
    if ioresult=0 then begin
      blockread(f,n,sizeof(n));
      for i:=1 to n do begin
        blockread(f,base,sizeof(base));
        if (base.id>=1) and (base.id<=500) then {RANDMAX64}
          control^.bfile[base.id]:=checksum(base,sizeof(base));
      end;
      close(f);
    end
    else lResult := false;

    assign(f,playercontrolname(arace));
    {$I-}rewrite(f,1);{$I+}
    if ioresult=0 then begin
      if host999 then
        blockwrite(f,control^,sizeof(tcontrol999))
      else
        blockwrite(f,control^,sizeof(tcontrol));
      close(f);
    end
    else lResult := false;
  end;
  dispose(control);
  computeracecontrol := lResult;
end;


procedure computecontrol;
var
  control:pcontrol;
  f:file;
  n,i,race:word;
  ship:rm_ship;
  base:rm_base;
  planet:rm_planet;
begin
  new(control);
  fillchar(control^,sizeof(tcontrol),0);

  rm_RenameFile(controlname, bakname(controlname));
  for race:=1 to 11 do begin
{$ifdef WRITE_SHIPS}
    assign(f,shipname(race));
    {$I-}reset(f,1);{$I+}
    if ioresult=0 then begin
      blockread(f,n,sizeof(n));
      for i:=1 to n do begin
        blockread(f,ship,sizeof(ship));
        control^.sfile[ship.id]:=checksum(ship,sizeof(ship));
      end;
      close(f);
    end;
{$endif}

    assign(f,planname(race));
    {$I-}reset(f,1);{$I+}
    if ioresult=0 then begin
      blockread(f,n,sizeof(n));
      for i:=1 to n do begin
        blockread(f,planet,sizeof(planet));
        if (planet.id>=1) and (planet.id<=500) then {RANDMAX64}
          control^.pfile[planet.id]:=checksum(planet,sizeof(planet));
      end;
      close(f);
    end;

    assign(f,basename(race));
    {$I-}reset(f,1);{$I+}
    if ioresult=0 then begin
      blockread(f,n,sizeof(n));
      for i:=1 to n do begin
        blockread(f,base,sizeof(base));
        if (base.id>=1) and (base.id<=500) then {RANDMAX64}
          control^.bfile[base.id]:=checksum(base,sizeof(base));
      end;
      close(f);
    end;
  end;

  assign(f,controlname);
  {$I-}rewrite(f,1);{$I+}
  if ioresult=0 then begin
    blockwrite(f,control^,sizeof(tcontrol));
    close(f);
  end;
  dispose(control);
end;


FUNCTION write_planets(pPlayer: Integer) : boolean;
  var plfile         : file;
      lCount,i       : smallint;
      dummypl        : rm_planet;
      lBuffer        : c10;
   begin
{$i-}
    rm_RenameFile(planname(pPlayer), bakname(planname(pPlayer)));
    assign(plfile,planname(pPlayer));
    rewrite(plfile,1);

    lCount := 0;
    for i:=1 to RM_NUM_PLANETS do
      if (planets[i] <> nil) then begin
        dummypl := planets[i]^;
        if (planet_scannedby[i,pPlayer])
        then inc(lCount);
      end;

    blockwrite(plfile, lCount, 2);
    for i:=1 to RM_NUM_PLANETS do
      if (rm_IsPlanetExist(i)) then begin
        rm_GetPlanetData(i, dummypl);
        if (planet_scannedby[i,pPlayer])
        then blockwrite(plfile, dummypl, sizeof(dummypl));
      end;
    GetSignature2(pPlayer, lBuffer);
    blockwrite(plfile, lBuffer, 10);
    close(plfile);

    write_planets := (ioresult=0);
{$i+}
  end;

FUNCTION write_ships(pPlayer: Integer) : boolean;
  var plfile         : file;
      lCount,i       : smallint;
      dummy          : rm_ship;
      lBuffer        : c10;
  begin
{$i-}
{
    rm_RenameFile(shipname(pPlayer), bakname(shipname(pPlayer)));
    assign(plfile, shipname(pPlayer));
    rewrite(plfile,1);

    lCount := 0;
    for i:=1 to RM_NUM_SHIPS do
      if (rm_IsShipExist(i)) then begin
        rm_GetShipData(i, dummy);
        if (dummy.owner = pPlayer)
        then inc(lCount);
      end;

    blockwrite(plfile, lCount, 2);
    for i:=1 to RM_NUM_SHIPS do
      if (rm_IsShipExist(i)) then begin
        rm_GetShipData(i, dummy);
        if (dummy.owner = pPlayer)
        then blockwrite(plfile, dummy, sizeof(dummy));
      end;
    GetSignature2(pPlayer, lBuffer);
    blockwrite(plfile, lBuffer, 10);

    close(plfile);

    write_ships := (ioresult=0);
    }
    write_ships := true;
{$i+}
  end;

FUNCTION write_bases(pPlayer: Integer) : boolean;
  var plfile         : file;
      lCount,i       : smallint;
      dummy          : rm_base;
      gen:tgendata;
      lResult: boolean;
      lBuffer: c10;
begin
{$i-}

    rm_RenameFile(basename(pPlayer), bakname(basename(pPlayer)));
    assign(plfile, basename(pPlayer));
    rewrite(plfile,1);

    lCount := 0;
    for i:=1 to RM_NUM_PLANETS do
      if (rm_IsBaseExist(i)) then begin
        rm_GetBaseData(i, dummy);
        if (dummy.owner = pPlayer)
        then inc(lCount);
      end;

    blockwrite(plfile, lCount, 2);
    for i:=1 to RM_NUM_PLANETS do
      if (rm_IsBaseExist(i)) then begin
        rm_GetBaseData(i, dummy);
        if (dummy.owner = pPlayer)
        then blockwrite(plfile, dummy, sizeof(dummy));
      end;
    { pw signature from gen.dat }
    GetSignature2(pPlayer, lBuffer);
    blockwrite(plfile, lBuffer, 10);
    close(plfile);

    write_bases := (ioresult=0);
{$i+}
  end;

  
function Write_Single_Player_Data(pPlayer: smallint) : Boolean;
var
  lPlayerStr : String;
begin
  lPlayerStr := IntToStr(pPlayer);


  Write_Single_Player_Data :=   write_planets(pPlayer)
                            and  write_ships(pPlayer)
                            and  write_bases(pPlayer)
                            and  computegenchecks(pPlayer)
                            and  computeracecontrol(pPlayer);
end;


{***************************************************
  this stuff works
  **************************************************}
FUNCTION read_planets(pPlayer: smallint) : boolean;
  var plfile         : file;
      dummy          : boolean;
      number,i,j     : smallint;
      dummypl        : planet;
      k: Integer;
      size: longint;
      dummystr: String;
  begin
    if (ioresult=0) then dummy:=true else dummy:=false;

{$i-}
    dummystr := copy(planname(pPlayer), 3, length(planname(pPlayer)));
    assign(plfile,planname(pPlayer));
    reset(plfile,1);
    if (ioresult=0) then dummy:=true else dummy:=false;
    if dummy then
      begin
        size:=sizeof(dummypl);
        blockread(plfile,number,2);
        for i:=1 to number do
         if dummy then
          begin
            blockread(plfile,dummypl,size,k);
            if (dummypl.id < 1) or (dummypl.id > RM_NUM_PLANETS) then begin {RANDMAX64}
              rm_LogMessage('Warning: planet id ' + inttostr(dummypl.id) + ' out of range, ignored', RM_LOG);
              if ((k<size)or(ioresult<>0)) then dummy:=false;
              continue;
            end;
            if ((planets[dummypl.id] <> nil) and (planets[dummypl.id]^.owner > 0))
            then begin
				{rm_fail('Error: Inconsistent data, planet ' + inttostr(dummypl.id) + ' is defined twice!');}
				rm_LogMessage('Error: Inconsistent data, planet ' + inttostr(dummypl.id) + ' is defined twice!', RM_LOG);
				continue;
			end;
            new(planets[dummypl.id]);
            for j:=1 to 4 do if (dummypl.density[j]=100) then dummypl.density[j]:=99;
            planets[dummypl.id]^:=dummypl;
            planet_scannedby[dummypl.id][pPlayer] := true;

            if ((k<size)or(ioresult<>0)) then dummy:=false;
          end;

        close(plfile);
      end;
    if (ioresult<>0) then dummy:=false;
    read_planets:=dummy;
{$i+}
  end;

FUNCTION read_bases(pPlayer: smallint) : boolean;

  var bafile          : file;
      dummy           : boolean;
      i,number,size : smallint;
      dummyba         : base;
  begin
{$i-}
    size:=sizeof(dummyba);
    assign(bafile,basename(pPLayer));
    reset(bafile,1);
    dummy:=(ioresult=0);
    if dummy then
      begin
	blockread(bafile,number,2);
	for i:=1 to number do
	  begin
	    blockread(bafile,dummyba,size);
	    if (dummyba.owner<>0) and (dummyba.id >= 1) and (dummyba.id <= RM_NUM_PLANETS) then {RANDMAX64}
	      begin
                if (bases[dummyba.id] <> nil)
                then rm_fail('fatal error: Inconsistent data, basis ' + inttostr(dummyba.id) + ' is defined twice!');
		new(bases[dummyba.id]);
		bases[dummyba.id]^:=dummyba;
	      end;
	  end;
	close(bafile);
      end;
    read_bases:=dummy;
{$i+}
  end;


FUNCTION read_ships(pPlayer: smallint) : boolean;

  var shfile          : file;
      dummy           : boolean;
      i,number,size : smallint;
      dummysh         : ship;
  begin
{$i-}
     size:=sizeof(dummysh);
     assign(shfile,shipname(pPlayer));
     reset(shfile,1);
     dummy:=(ioresult=0);
     if dummy then
      begin
	blockread(shfile,number,2);
	for i:=1 to number do
	  begin
	    blockread(shfile,dummysh,size);
	    if (dummysh.owner<>0) and (dummysh.id >= 1) and (dummysh.id <= RM_NUM_SHIPS) then {RANDMAX64}
	      begin
                if (ships[dummysh.id] <> nil) then begin
                   rm_LogMessage('fatal error: Inconsistent data, ship ' + inttostr(dummysh.id) + ' is defined twice!',
                   RM_LOG);
                   ships[dummysh.id] := nil;
                end
                else begin
                     new(ships[dummysh.id]);
		     ships[dummysh.id]^:=dummysh;
                end;
	      end;
	  end;
	close(shfile);
      end;
    read_ships:=(dummy and (ioresult=0));
{$i+}
  end;



procedure rm_RenameFile(pOldName, pNewName: String);
var lFile : file;
begin
{$i-}
    assign(lFile,pNewName);
    erase(lFile);
    if (ioresult<>0) then ;
    assign(lFile,pOldName);
    rename(lFile,pNewName);
    if (ioresult<>0) then ;
 {$i+}
end;

procedure clear_planets;
 var i:smallint;
 begin
  for i:=1 to RM_NUM_PLANETS do if planets[i]<>nil
   then begin
      dispose(planets[i]) {RANDMAX64: was release()};
      planets[i]:=nil;
      if bases[i]<>nil then begin dispose(bases[i]) {RANDMAX64: was release()}; bases[i]:=nil; end;
    end;
  for i:=1 to RM_NUM_SHIPS do
    if ships[i]<>nil then begin dispose(ships[i]) {RANDMAX64: was release()}; ships[i]:=nil; end;
 end;


function ReadXYData(pPath: String): Boolean;
var
  lFile: File;
  lBytes: integer;
  lResult: Boolean;
begin
{$i-}

     assign (lFile, pPath + '\XYPLAN.DAT');
     reset (lFile,1);
     if (ioresult=0) then begin
       fillchar(xyplan, sizeof(xyplan), 0);
       blockread(lFile, xyplan, sizeof(xyplan), lBytes); {RANDMAX64: up to 2047 planets}
       lResult := (lBytes >= 3000);
       close(lFile);
     end
     else lResult := False;

     ReadXYData := lResult;
{$i+}
end;

function Read_Single_Player_Data(pPlayer: smallint) : Boolean;
begin
  Read_Single_Player_Data :=     read_planets(pPlayer)
                            and  read_ships(pPlayer)
                            and  read_bases(pPlayer);
end;


function Read_Playerdata(pPlayer: smallint; pPath: String): Boolean;
var
  lPlayer: smallint;
  lResult: Boolean;
  i: Integer;
begin
  mPath := pPath;
    for i:=1 to RM_NUM_PLANETS do planets[i]:=nil;
    for i:=1 to RM_NUM_PLANETS do bases[i]:=nil;
    for i:=1 to RM_NUM_SHIPS do ships[i]:=nil;

  for i:=1 to 11 do mPlayerIsActive[i] := False;
  lResult := false;
  if (pPlayer > 0) then begin
    mPlayerIsActive[pPlayer] := Read_Single_Player_Data(pPlayer);
  end
  else begin
    for lPlayer := 1 to 11
    do mPlayerIsActive[lPlayer] := Read_Single_Player_Data(lPlayer);
  end;
  for i:= 1 to 11 do lResult := lResult or mPlayerIsActive[i];

  Read_Playerdata := lResult;
end;

function Write_Playerdata: Boolean;
var
  lPlayer: smallint;
  lResult: Boolean;
begin
  lResult := True;
  for lPlayer := 1 to 11 do
    if (mPlayerIsActive[lPlayer]) then begin
     lResult := lResult and Write_Single_Player_Data(lPlayer);
  end;
  computecontrol;
  ComputeFizz;
  Write_Playerdata := lResult;
end;

{ Read player data }
function rm_InitPlayerData(pSubdir: String; pPlayer: Integer) : Boolean;
var
  lOldPath: String;
  lResult: Boolean;
  lGamePath: String;
  i,j: Integer;
begin
{$i-}
  if (ioresult<>0)
  then rm_LogMessage('InitPlayerData: something is wrong', RM_LOG);

{$ifdef RANDMAX_GUI}
  GetDir(0, lOldPath);
{$else}
  lOldPath:=fexpand('.');
{$endif}
  chdir(pSubdir);

  if (ioresult <> 0) then begin
    rm_LogMessage('cannot chdir to ' + pSubdir, RM_LOG);
    rm_InitPlayerData := false;
    exit;
  end;

{$ifdef RANDMAX_GUI}
  GetDir(0, lGamePath);
{$else}
  lGamePath:=fexpand('.');
{$endif}
  chdir(lOldPath);
{$i+}

    for i:=1 to RM_NUM_PLANETS do
      for j:=1 to 11 do
        planet_scannedby[i][j] := false;  

  lResult := Read_Playerdata(pPlayer, lGamePath);
  if (lResult) then begin
    if (not ReadXYData(lGamePath))
    then lResult := ReadXYData(lOldPath)
  end;

  rm_InitPlayerData := lResult;
end;


function IsFileAvailable(pSubdir: String; pFile: String; pSubdirOnly: Boolean; pSilent: Boolean) : Boolean;
var
  lOldPath,
  lGamePath: String;
  lResult: Boolean;
  lFile : File;
begin
{$i-}

  lResult := false;
  if (pSubdir<>'') then begin
    {$ifdef RANDMAX_GUI}
      GetDir(0, lOldPath);
    {$else}
      lOldPath:=fexpand('.');
    {$endif}
      chdir(pSubdir);

     assign(lFile,pFile);
     reset(lFile,1);
     close(lFile);

     lResult := (ioresult = 0);
     if (lResult and not(pSilent))
     then rm_LogMessage(pFile + ' found in ' + pSubdir + '\', RM_LOG);

    {$ifdef RANDMAX_GUI}
      GetDir(0, lGamePath);
    {$else}
      lGamePath:=fexpand('.');
    {$endif}
      chdir(lOldPath);
  end;
  if not(lResult) then begin
    if (not pSubdirOnly or (pSubdir = '')) then begin
       assign(lFile,pFile);
       reset(lFile,1);
       close(lFile);

       lResult := (ioresult = 0);
       if (lResult)
       then rm_LogMessage(pFile + ' found in .', RM_LOG);
    end;
  end;

  if not(lResult or pSilent)
  then rm_LogMessage('Error: ' + pFile +  ' not found!', RM_LOG);
{$i+}
  IsFileAvailable := lResult;
end;




function CheckFiles(pSubdir: String; pPlayer: Integer) : Boolean;
var
  lResult,
  lFoundPlayer: Boolean;
  lPlayerList: array[1..11] of boolean;
  i: Integer;
begin
  lResult := True;
  lFoundPlayer := False;

  lResult := IsFileAvailable(pSubdir, 'randmax.ini', true, false) and lResult;
  lResult := IsFileAvailable(pSubdir, 'XYPLAN.DAT', false, false) and lResult;
  lResult := IsFileAvailable(pSubdir, controlname, true, false) and lResult;
  { RANDMAX64: fizz.bin is not required any more.  A game fetched from
    planets.nu has none until VPA64 has run once; VPA64 creates the file and
    its checksums at every start (ComputeFizz below skips a missing file). }
  if not IsFileAvailable(pSubdir, 'fizz.bin', false, true)
  then rm_LogMessage('fizz.bin not found - not needed, VPA64 creates it at its next start', RM_LOG);

  for i:=1 to 11 do if ((pPlayer=0) or (i = pPlayer)) then begin
    lPlayerList[i] := IsFileAvailable(pSubdir, planname(i),true, true);
    if (lPlayerList[i]) then begin
      lFoundPlayer := True;
      rm_LogMessage(planname(i) + ' found, assuming player ' + inttostr(i) + ' is active', RM_LOG);

      lResult := IsFileAvailable(pSubdir, shipname(i), true, false) and lResult;
      lResult := IsFileAvailable(pSubdir, planname(i), true, false) and lResult;
      lResult := IsFileAvailable(pSubdir, basename(i), true, false) and lResult;
      lResult := IsFileAvailable(pSubdir, genname(i), true, false) and lResult;
      lResult := IsFileAvailable(pSubdir, playercontrolname(i), true, false) and lResult;
    end;
  end;

  if (not lFoundPlayer)
  then rm_LogMessage('Error: No player data found.', RM_LOG);


  CheckFiles := lResult;
end;


{ Write player data, including checksum correction }
function rm_WritePlayerData(pSubdir: String; pPlayer: Integer) : Boolean;
begin
  rm_WritePlayerData := Write_Playerdata;
end;

end.
