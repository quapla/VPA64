{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{
  VPA / PCC Glue

  Some definitions to make PCC source code work inside VPA. Not
  all of this is actually used.
}
UNIT VPACC;

INTERFACE

USES TPCompat, Screen, VPAData;

{4.1.74: the same limits as VPAData. These constants shadow VPAData's in every unit that names
 VPACC after VPAData; with 500 here planets 501+ of planets.nu games were not drawn, not
 selectable and missing in many loops.}
CONST NUM_SHIPS   = VPAData.NUM_SHIPS;    {4.0: was 999; 4.1.74: from VPAData (2047)}
      NUM_PLANETS = VPAData.NUM_PLANETS;  {4.1.74: was 500 (510 with VPA510); from VPAData}
                                   {redundant not needed, Quapla 19.3.23?}

CONST MaxHulls = NUM_HULLS;
CONST HullCnt  = NUM_HULLS;

{ type aliases }
TYPE Str15 = STRING[15];
     Str63 = STRING[63];

{ VCR record. This one's needed for PHost instant battle result }
TYPE TWho   = LRType;

TYPE TVCRObject=RECORD
	   Name                  : ARRAY[1..20] OF CHAR; { Name }
	   Damage                : INTEGER;              { Damage % }
	   Crew                  : INTEGER;              { Crew }
	   Id                    : INTEGER;              { ID }
	   Owner                 : INTEGER;              { Owner (PHost/PlayerRace encoding is resolved during load) }
	   Pic                   : BYTE;                 { Picture }
	   Hull                  : BYTE;                 { Hull or 0 }
	   BeamType              : INTEGER;              { Beam ID }
	   BeamCount             : INTEGER;              { Beam Type }
	   FighterCount          : INTEGER;              { # Fighterbays }
	   TorpType              : INTEGER;              { Torpedo type }
	   TFCount               : INTEGER;              { # Torps/Fighters }
	   TLauncherCount        : INTEGER;              { # Torp launchers }
     END;

{--- Full VCR Record ---}
     TVCR=RECORD
	   PsRandSeedInit  : WORD;                      { Randomizer initial value }
	   Magic           : WORD;                      { PHost magic number }
	   PlanetTemp      : INTEGER;                   { Planet Temp }
	   BattleType      : INTEGER;                   { Battle type (0=s/s, 1=s/p) }
	   Mass            : ARRAY[Left..Right] OF INTEGER;    { Masses (kt) }
	   Objs            : ARRAY[Left..Right] OF TVCRObject; { Warriors }
	   Shield          : ARRAY[Left..Right] OF INTEGER;    { Shields % }
     END;

{ Variable name aliases }
VAR gr       : BOOLEAN ABSOLUTE GrMode;
VAR GameDir  : STRING[Sizeof(addir)-1] ABSOLUTE addir;
VAR PlayerStr : STRING[Sizeof(plstr)-1] ABSOLUTE plstr;
VAR PlayerId  : INTEGER ABSOLUTE player;

{ some string literals }
CONST Leerstring : STRING[1] = '';
CONST Kilotons   : STRING[3] = ' kt';
CONST LetterH    : STRING[1] = 'H';
CONST PlusStr    : STRING[1] = '+';
CONST MinusStr   : STRING[1] = '-';
CONST ClosePar   : STRING[1] = ')';
CONST StartIdStr : STRING[3] = ' (#';
CONST YesStr     : STRING[3] = 'Yes';
CONST NoStr      : STRING[2] = 'No';
CONST DATExt     : STRING[4] = '.dat';
CONST DISExt     : STRING[4] = '.dis';
CONST CCExt      : STRING[3] = '.cc';
CONST Percent    : STRING[1] = '%';
CONST OutOfMemory: STRING[13] = 'Out of memory';
CONST SpacerStr  : STRING[3] = ' - ';
CONST Lightyears : STRING[3] = ' ly';
CONST Megacredits: STRING[3] = ' mc';
CONST ColonSP    : STRING[2] = ': ';
CONST Elf        : STRING[11] = '123456789AB';

{ was there an error? }
CONST Error      : BOOLEAN = FALSE;

PROCEDURE CatChar(VAR s:STRING; c:CHAR);
PROCEDURE Strip1(VAR s:STRING);
PROCEDURE RedrawScreen;
FUNCTION  Malloc(size:WORD):POINTER;
FUNCTION  Realloc(count:WORD; old:POINTER; oldsz:WORD):POINTER;
FUNCTION  itoa(l:LONGINT):Str15;

(*PROCEDURE AddListItem(value:INTEGER; CONST text:STRING);*)
FUNCTION SimpleListbox(CONST title:STRING; wi,he:INTEGER; val:INTEGER):INTEGER;

{ Simple version of TDosStream }
CONST stCreate    = $3C00;       { Create file }
      stOpenRead  = $3D00;       { Read only }
      stOpenWrite = $3D01;       { Write only }
      stOpen      = $3D02;       { Random access }

TYPE TDosStream = OBJECT
           handle : INTEGER;
           status : INTEGER;
           CONSTRUCTOR Init(CONST fn : STRING; mode : WORD);
           DESTRUCTOR  Done; VIRTUAL;   {PORT: Free Pascal constructors need an object with a method table}
           FUNCTION    PRead(VAR buf; size : WORD):WORD;
           FUNCTION    PWrite(VAR buf; size : WORD):WORD;
           PROCEDURE   Seek(pos:LONGINT);
           FUNCTION    GetPos:LONGINT;
           FUNCTION    GetSize:LONGINT;
           PROCEDURE   Read(VAR buf; size : WORD);
           PROCEDURE   Write(VAR buf; size : WORD);
      PRIVATE
           FUNCTION    LSeek(pos:LONGINT; whence:INTEGER):LONGINT;
     END;
     PDosStream = ^TDosStream;

     { originally, TStream was the base class of TDosStream }
     PStream    = PDosStream;

PROCEDURE OpenFile(CONST Name:Str15; ResID:INTEGER);
PROCEDURE CloseFile;

VAR ofStream : PDosStream;
VAR RaceIDs  : ARRAY[1..11] OF INTEGER ABSOLUTE Race;

IMPLEMENTATION

USES StrF, VPA2, ptcgraph;

PROCEDURE CatChar(VAR s:STRING; c:CHAR);
BEGIN
  s := s + c;
END;

PROCEDURE Strip1(VAR s:STRING);
BEGIN
  Trim(s);
END;

PROCEDURE RedrawScreen;
BEGIN
  DrawMap(True);
END;

FUNCTION Malloc(size:WORD):POINTER;
VAR p : POINTER;
BEGIN
  IF MaxAvail < size THEN Malloc := NIL ELSE BEGIN
    GetMem(p, size);
    Fillchar(p^, size, 0);
    Malloc := p;
  END;
END;

FUNCTION Realloc(count:WORD; old:POINTER; oldsz:WORD):POINTER;
VAR p : POINTER;
BEGIN
  p := Malloc(count);
  IF p<>NIL THEN BEGIN
    IF count>oldsz THEN count:=oldsz;
    IF count<>0 THEN Move(old^, p^, count);
    FreeMem(old, oldsz);
  END;
  Realloc := p;
END;

{*** TDosStream **********************************************************}
{
  Cut & paste & hacked from the library used by PCC. Which in turn stole
  it years ago from Turbo Vision.
}

CONSTRUCTOR TDosStream.Init(CONST fn : STRING; mode : WORD);
BEGIN
  Status := 0;
  Handle := DosOpen(fn, mode, Status);
END;

DESTRUCTOR TDosStream.Done;
BEGIN
  IF Handle >= 0 THEN DosClose(Handle);
END;

FUNCTION TDosStream.PRead(VAR buf; size : WORD):WORD;
VAR err : INTEGER;
    n   : WORD;
BEGIN
  PRead := 0;
  IF Status <> 0 THEN Exit;          { refuse read when there was an error }
  n := DosRead(Handle, buf, size, err);
  IF err <> 0 THEN BEGIN Status := err; n := 0 END;
  PRead := n;
END;

FUNCTION TDosStream.PWrite(VAR buf; size : WORD):WORD;
VAR err : INTEGER;
    n   : WORD;
BEGIN
  PWrite := 0;
  IF Status <> 0 THEN Exit;          { go on holiday after error }
  n := DosWrite(Handle, buf, size, err);
  IF err <> 0 THEN BEGIN Status := err; n := 0 END;
  PWrite := n;
END;

PROCEDURE TDosStream.Seek(pos:LONGINT);
BEGIN
  IF Status=0 THEN LSeek(pos, 0);
END;

FUNCTION TDosStream.GetPos:LONGINT;
BEGIN
  IF Status=0 THEN GetPos:=LSeek(0, 1) ELSE GetPos := -1;
END;

FUNCTION TDosStream.GetSize:LONGINT;
VAR L : LONGINT;
BEGIN
  IF Status=0 THEN BEGIN
    L := LSeek(0, 1);
    GetSize := LSeek(0, 2);
    LSeek(L, 0);
  END ELSE GetSize := -1;
END;

PROCEDURE TDosStream.Read(VAR buf; size : WORD);
BEGIN
  IF PRead(Buf, Size)<>Size THEN BEGIN
    FillChar(Buf, Size, 0);
    IF Status=0 THEN Status:=1;
  END;
END;

PROCEDURE TDosStream.Write(VAR buf; size : WORD);
BEGIN
  IF PWrite(Buf, Size)<>Size THEN BEGIN
    IF Status=0 THEN Status:=1;
  END;
END;

FUNCTION TDosStream.LSeek(pos:LONGINT; whence:INTEGER):LONGINT;
BEGIN
  LSeek := DosSeek(Handle, pos, whence);
END;

(*
{ NOTE: VPA assumes that the values come in in order 1..N, so be
  careful with this one. }
CONST MenuItemCount : INTEGER = 0;

PROCEDURE AddListItem(value:INTEGER; CONST text:STRING);
BEGIN
  AddMenuItem(text, 7, FALSE);
  Inc(MenuItemCount);
END;*)

FUNCTION SimpleListbox(CONST title:STRING; wi,he:INTEGER; val:INTEGER):INTEGER;
BEGIN
  MouseOff;
  SetColor(White);
  SetLineStyle(SolidLn, 0, 1);
  SetFillStyle(SOLIDFILL, 0);
  Bar(5, 100, wi+11, 112);
  Rectangle(5, 100, wi+11, 112);
  SetTextJustify(0, 2);
  OutTextXY(10, 102, title);

  ChooseMenu(8, 124, 10, 8+wi, he, White, White, val, FALSE, FALSE,-1);
  NewMenu;
  IF MenuKey<>27 THEN SimpleListbox:=MenuValue ELSE SimpleListbox:=-1;
  DrawMap(True);

  MouseOn;
END;

FUNCTION itoa(L:LONGINT):Str15;
VAR s:Str15;
BEGIN
  Str(L,s);
  itoa:=s;
END;

{
  Open a (specification) file. Check game dir first, then
  current directory. In PCC, this also tries the resource file.
}
PROCEDURE OpenFile(CONST Name:Str15; ResID:INTEGER);
VAR PS:PStream;
BEGIN
  PS := New(PDosStream, Init(addir + Name, stOpenRead));
  IF PS^.Status<>0 THEN BEGIN
    Dispose(PS, Done);
    PS := New(PDosStream, Init(Name, stOpenRead));
    IF PS^.Status<>0 THEN BEGIN
      Dispose(PS, Done);
      IF ResID<>0 THEN BEGIN Writeln(#13#10'Can''t read file ',name); Halt END;
      PS := NIL;
    END ELSE Writeln('Reading ', name, '...');
  END ELSE Writeln('Reading ', addir, name, '...');
  ofStream:=PS;
END;

{
  Close file opened with last OpenFile
}
PROCEDURE CloseFile;
BEGIN
  IF (ofStream<>NIL) THEN Dispose(ofStream,Done);
  ofStream:=NIL;
END;

END.
