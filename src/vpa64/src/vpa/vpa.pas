{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{$I switches.inc}
Program	VPA;		(* VGA Planets Assistant *)
{$A-,B-,D+,E+,F-,G+,I-,L+,N+,O-,P+,Q-,R-,S-,T-,V-,X+}

{$R vpa64.res}
uses TPCompat,	AuxF,Screen,VPA2,VPAInit,VPAExit,Building,Messages,Report,VCS,Simul,Manager,VPAData,
{$IFDEF TASKS}
    Tasks,
{$ENDIF}  
  Scores,ScrSaver,Details;   {4.1.73: A3 - Details again (Ctrl-F1)}

const	Fault	: boolean = No;

var	ExitPr0	: pointer;

procedure WriteHex(w : word);
  var i : int;
  const hexdig : array[0..15] of char='0123456789ABCDEF';
  begin
    for i := 3 downto 0 do
     Write(hexdig[(w shr (4*i)) and 15]);
  end;

procedure Terminate; far;
  begin
    ExitProc:=ExitPr0;
    CloseGraphics;
    if ExitCode=216 then Writeln(#7'ERROR: General Protection Fault. Please report to author.') else
{    if ExitCode=249 then Writeln(#7'FATAL ERROR! System crash is possible! Please report to author.') else}
    if ExitCode=250 then Writeln(#7'ERROR: NOT ENOUGH MEMORY') else
    if ExitCode=251 then Writeln(#7'ERROR: Internal memory management fault. Please report to author.') else
    if ExitCode=252 then Writeln(#7'ERROR: Error writing VPA database') else
    if ExitCode=253 then Writeln(#7'ERROR: Error reading VPA database') else
    if ExitCode=254 then Writeln(#7'ERROR: VPA database is corrupt') else
    if ExitCode>0 then
      Writeln(#7'Error ',ExitCode,' has occurred. Please report to author.');
    if ErrorAddr<>nil then begin
      Write('Error address is ');
      WriteHex(long(ErrorAddr) shr 16);
      Write(':');
      WriteHex(long(ErrorAddr) and 65535);
      Writeln('.');
    end;
    if not Fault and not (ExitCode in [249,251..254]) then
    begin
      Fault:=Yes;
      ExitPr0:=ExitProc;
      ExitProc:=@Terminate;
      Writeln;
      SaveAll;
      ExitProc:=ExitPr0;
    end;
    ExitCode:=0;
    ErrorAddr:=nil;
  end;

Begin
  EarlyLog('main program');                  {4.1.73}
  ExitPr0:=ExitProc;
  ExitProc:=@Terminate;
  if StartVPA then
  begin
    InitVCR;
    DrawMap(Yes);
    StartLog('checking the simulation');
    StartShow:=No;
    if SimStart then DrawMap(Yes)      {4.1.48: the check of the plan}
    else DrawMap(Yes);                 {4.1.63: the start line goes}
    if not GameOverScreen then         {4.1.68: the final standings}
    begin
      DrawStartHint;                   {4.1.66: in the start screen, not the page}
      MgrAuto;                         {4.1.83: the planet manager sets a new turn}
    end;
    StartLog('ready (simulation check done)');    
    repeat
      WriteFreeMem;
      Main;
      case ch of
{enter} 13	: ScreenSaver;
{b}	ord('b'),
{c}	ord('c'): BaseBuild;
{f1}	$3B00	: Help;
{_f1	$5400	: DetailedInfo;}
{^f1}	$5E00	: if (ltype=LockW) or (ltype=LockS) then DetailedInfo;   {4.1.73: A3}
{f2}	$3C00	: SaveChanges;
{f3}    $3D00	: ViewMessages;
{_f3}	$5600	: TransmitObject;
{f4}    $3E00	: WriteReport('','');
{f5}    $3F00	: CombatSimulation;
{$IFDEF TASKS}
{f8}    $4200	: TaskProgramming;
{$ENDIF}
{f10}	$4400	: ScoreScreens($4400);   {4.1.39}
{~d}	$2000	: if not SimBlock then ScoreScreens($2000);   {4.1.21, 4.1.39; 4.1.48 not in the simulation}
{~s}	$1F00	: SimComparePage(No);     {4.1.48}
{~r}	$1300	: ManagerPages;          {4.1.82}
{~x}	$2D00	: if not SimBlock then Break;    {4.1.48}
{~f4}	$6B00	: if not SimBlock then Break;
      end;
      if ch=2 then DrawMap(Yes);
    until False;
  end;
  QuitVPA;
  ExitProc:=ExitPr0;
End.
