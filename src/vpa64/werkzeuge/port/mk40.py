#!/usr/bin/env python3
"""VPA 4.0 changes, applied to the port tree made by mkport.py (in place).
usage: mk40.py <port-tree>

Step 1: ship numbers up to 2047 instead of 999.
planets.nu gives numbers above 999 to some objects (e.g. Horwasp hives and pods),
and builds beyond the nominal ship limit are possible. 2047 is the largest number
VPA's object reference word can hold (LockLo = $07FF).
Not changed: the classic data files written by c2nu (SHIPn.DAT, SHIPXYn.DAT with 999
slots, CONTRLn.DAT) - ships above 999 reach VPA through the TARGET files only."""
import re, sys, os
T = sys.argv[1]
ENC = 'latin-1'
def load(f): return open(os.path.join(T, f), encoding=ENC).read()
def save(f, s): open(os.path.join(T, f), 'w', encoding=ENC).write(s)
report = {}
def sub(f, pattern, repl, s, expect=None, flags=0):
    s2, n = re.subn(pattern, repl, s, flags=flags)
    report.setdefault(f, 0); report[f] += n
    if expect is not None: assert n == expect, (f, pattern, n)
    assert n > 0, (f, pattern)
    return s2

# ---- vpadata: the constants and tables
f = 'vpa/vpadata.pas'; s = load(f)
s = sub(f, r"const   NUM_SHIPS    = 999;", "const   NUM_SHIPS    = 2047;  {4.0: was 999; 2047 is the most the lock word (LockLo) can hold}", s, 1)
s = sub(f, r"NUM_MAX      = 999;", "NUM_MAX      = NUM_SHIPS; {4.0: was 999}", s, 1)
s = sub(f, r"Version = '3\.83a';", "Version = '4.1.13';", s, 1)
s = sub(f, r"splan   : array \[1\.\.999\] of int;", "splan   : array [1..NUM_SHIPS] of int;", s, 1)
s = sub(f, r"Changed : array \[xtype,0\.\.1000 div 8\] of byte;", "Changed : array [xtype,0..(NUM_SHIPS+1) div 8] of byte; {4.0}", s, 1)
s = sub(f, r"for i:=0 to 999 do", "for i:=0 to NUM_SHIPS do", s, 1)
s = sub(f, r"\(i<=999\)", "(i<=NUM_SHIPS)", s, 1)
s = sub(f, r"\(k>999\)", "(k>NUM_SHIPS)", s, 1)
s = sub(f, r"for i:=1 to 999 do", "for i:=1 to NUM_SHIPS do", s, 2)
save(f, s)

# ---- vpainit: everything except the SHIPXY file, which keeps its 999 slots
f = 'vpa/vpainit.pas'; s = load(f)
keep = "LargeSXY:=(FileSize(f)>=SizeOf(SVRec)*999);\n          for k:=1 to 999 do"
assert s.count(keep) == 1
s = s.replace(keep, "@@KEEP@@")
s = sub(f, r"\b999\b", "NUM_SHIPS", s)
s = s.replace("@@KEEP@@", keep)
save(f, s)

# ---- files where every 999 is a ship number
for f in ('vpa/report.pas', 'vpa/extfeat.pas'):
    s = load(f); s = sub(f, r"\b999\b", "NUM_SHIPS", s); save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
keep = "i   := 999;"            # minefield display, not a ship number
assert s.count(keep) == 1
s = s.replace(keep, "@@KEEP@@"); s = sub(f, r"\b999\b", "NUM_SHIPS", s); s = s.replace("@@KEEP@@", keep)
save(f, s)

for f in ('vpa/building.pas', 'vpa/vpa4.pas'):
    s = load(f); s = sub(f, r"for (\w+):=1 to 999 do", r"for \1:=1 to NUM_SHIPS do", s); save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = sub(f, r"for i:=1 to 999 do", "for i:=1 to NUM_SHIPS do", s, 5)
s = sub(f, r"\(number>999\)", "(number>NUM_SHIPS)", s, 1)
save(f, s)

# the database writer
f = 'vpa/vpaexit.pas'; s = load(f)
s = sub(f, r"for i:=0 to 999 do", "for i:=0 to NUM_SHIPS do", s, 1)
s = sub(f, r"\(i<=999\)", "(i<=NUM_SHIPS)", s, 1)
s = sub(f, r"for i:=1 to 999 do", "for i:=1 to NUM_SHIPS do", s, 1)
save(f, s)

# PCC-derived code has its own copy of the constant
f = 'cc/vpacc.pas'; s = load(f)
s = sub(f, r"CONST NUM_SHIPS   = 999;", "CONST NUM_SHIPS   = 2047;  {4.0: was 999}", s, 1)
save(f, s)

# quality assurance list: ships are stored as 1000+number
f = 'vpa/vpa4.pas'; s = load(f)
s = sub(f, r"\(\(i>1000\) and \(i<2000\)\)", "((i>1000) and (i<=1000+NUM_SHIPS))", s, 1)
save(f, s)
print('4.0 step 1 replacements:', report)
report.clear()

# =====================================================================
# Step 2: twelve races. planets.nu has the classic eleven plus The Horwasp
# Plague (race 12). Owner number 12 was VPA's slot for "unknown / game host";
# that slot is now 13. Player numbers for the own data files stay 1..11,
# because the files written by c2nu only know eleven players.
f = 'vpa/vpadata.pas'; s = load(f)
s = sub(f, r"(const   NUM_SHIPS    = 2047;[^\n]*\n)", r"\1        NUM_RACES    = 12;    {4.0: the classic eleven and the Horwasp}\n        RACE_UNKNOWN = 13;    {4.0: unknown owner / game host, was 12}\n", s, 1)
s = sub(f, r"RaceHull: array \[1\.\.11,1\.\.20\] of word;", "RaceHull: array [1..NUM_RACES,1..20] of word; {4.0: row 12 stays empty, TRUEHULL.DAT has eleven}", s, 1)
s = sub(f, r"RaceName: array \[0\.\.12,1\.\.12\] of char;", "RaceName: array [0..RACE_UNKNOWN,1..12] of char;", s, 1)
s = sub(f, r"RaceFull: array \[1\.\.12,1\.\.30\] of char;", "RaceFull: array [1..RACE_UNKNOWN,1..30] of char;\n        MsgRaceFull: array [1..12,1..30] of char; {4.0: names for the message screens, where 12 is still the game host}", s, 1)
s = sub(f, r"alliance: array\[0\.\.4,1\.\.11,1\.\.11\] of byte;", "alliance: array[0..4,1..NUM_RACES,1..NUM_RACES] of byte;", s, 1)
s = sub(f, r"IsData  : array \[-1\.\.11\] of boolean = \(No,No,No,No,No,No,No,No,No,No,No,No,No\);", "IsData  : array [-1..RACE_UNKNOWN] of boolean = (No,No,No,No,No,No,No,No,No,No,No,No,No,No,No); {4.0: was -1..11; owner 12 read past the end}", s, 1)
s = sub(f, r"Race    : array \[1\.\.12\] of int = \(1,2,3,4,5,6,7,8,9,10,11,12\);", "Race    : array [1..RACE_UNKNOWN] of int = (1,2,3,4,5,6,7,8,9,10,11,12,13);", s, 1)
s = sub(f, r"SpecMisn: array \[1\.\.11\] of string\[12\] =", "SpecMisn: array [1..RACE_UNKNOWN] of string[12] =", s, 1)
s = sub(f, r"'Web Mines','Dark Sense','Bld Fighters','Grnd Attack','Bld Fighters'\);", "'Web Mines','Dark Sense','Bld Fighters','Grnd Attack','Bld Fighters','Swarm','');", s, 1)
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = sub(f, r"RaceColor       : array \[0\.\.12\] of ColorProf;", "RaceColor       : array [0..RACE_UNKNOWN] of ColorProf;", s, 1)
s = sub(f, r"const elf                  : array\[0\.\.11\] of char = '0123456789AB';", "const elf                  : array[0..12] of char = '0123456789ABC';", s, 1)
save(f, s)

f = 'vpa/config.pas'; s = load(f)
s = sub(f, r"AssignRaceColors\(12,'ENEMY'\);", "AssignRaceColors(12,'ENEMY');\n    AssignRaceColors(RACE_UNKNOWN,'ENEMY');", s, 1)
save(f, s)

f = 'vpa/vpainit.pas'; s = load(f)
s = sub(f, r"BlockRead\(f,RaceHull,SizeOf\(RaceHull\)\);", "FillChar(RaceHull,SizeOf(RaceHull),0);\n    BlockRead(f,RaceHull,11*20*2); {4.0: the file has eleven rows}", s, 1)
s = sub(f, r"RaceFull\[12\]:='The Game Host                 ';", "RaceFull[12]:='The Horwasp Plague            ';\n    RaceFull[RACE_UNKNOWN]:='Unknown                       ';\n    Move(RaceFull,MsgRaceFull,SizeOf(MsgRaceFull));\n    MsgRaceFull[12]:='The Game Host                 ';", s, 1)
s = sub(f, r"RaceName\[12\]:='\?\?\?\?\?\?\?\?\?\?  ';", "RaceName[12]:='Horwasp     ';\n    RaceName[RACE_UNKNOWN]:='??????????  ';", s, 1)
save(f, s)

# message screens: receiver/sender number 12 is the game host
f = 'vpa/messages.pas'; s = load(f)
s = sub(f, r"\bRaceFull\[", "MsgRaceFull[", s, 5)
save(f, s)
f = 'vpa/building.pas'; s = load(f)
s = sub(f, r"WriteXY\(MsgX\+6,MsgY\+1\+i,RaceFull\[i\]\);", "WriteXY(MsgX+6,MsgY+1+i,MsgRaceFull[i]);", s, 3)
save(f, s)

# territory overview: one colour per owner
f = 'vpa/extfeat.pas'; s = load(f)
s = sub(f, r"const RaceColor : array \[1\.\.11\] of word =\n      \(White,Yellow,LightGreen,Brown,Cyan,LightMagenta,\n       LightGray,LightRed,Magenta,LightBlue,LightCyan\);", "const RaceColor : array [1..RACE_UNKNOWN] of word =\n      (White,Yellow,LightGreen,Brown,Cyan,LightMagenta,\n       LightGray,LightRed,Magenta,LightBlue,LightCyan,Green,DarkGray);", s, 1)
save(f, s)
print('4.0 step 2 replacements:', report)
report.clear()

# =====================================================================
# Step 3: planet numbers up to 2047, database format 7, 232 hull types.
f = 'vpa/vpadata.pas'; s = load(f)
s = sub(f, r"NUM_PLANETS = 500;       \{Standard 500 planets\}", "NUM_PLANETS = 2047;      {4.0: was 500}", s, 1)
# several loops walk planets and minefields together and use the planet count for both,
# so the minefield table must be as long as the planet table. Minefield numbers above
# 500 are still not processed (literal 500 in the minefield code), see open items.
s = sub(f, r"NUM_MINES    = 500;", "NUM_MINES    = NUM_PLANETS; {4.0: table size only, was 500}", s, 1)
s = sub(f, r"NUM_HULLS\t = 220;", "NUM_HULLS\t = 232;   {4.0: was 220; planets.nu has 232 hull types}", s, 1)
s = sub(f, r"DBVersion       : byte = 6;", "DBVersion       : byte = 7;   {4.0: was 6; tables for 2047 planets and ships}", s, 1)
# tolerant reading of the planet-sized blocks
s = sub(f, r"if b\.tag=E_TAG then BlockRead\(f,eplan,SizeOf\(eplan\)\) else\n        if b\.tag=N_TAG then BlockRead\(f,newplan,SizeOf\(newplan\)\) else\n        if b\.tag=XY_TAG then BlockRead\(f,xyplan,SizeOf\(xyplan\)\) else[^\n]*\n",
 """if b.tag=E_TAG then begin BlockRead(f,eplan,MinL(b.size,SizeOf(eplan))); Seek(f,fp+b.size) end else
        if b.tag=N_TAG then begin BlockRead(f,newplan,MinL(b.size,SizeOf(newplan))); Seek(f,fp+b.size) end else
        if b.tag=XY_TAG then begin BlockRead(f,xyplan,MinL(b.size,SizeOf(xyplan))); Seek(f,fp+b.size) end else
""", s, 1)
s = sub(f, r"i := Min\(b\.size, NUM_PLANETS\+1\);", "i := MinL(b.size, SizeOf(BuildQ^)); {4.0: was NUM_PLANETS+1 bytes, i.e. only half of the table}", s, 1)
conv = r"""{4.0: one-time conversion of a version 6 database (VPA up to 3.83) to version 7.
 Only the tables whose size depends on the number of planets and ships change:
 they are padded to the new size, everything else is copied unchanged.
 The old file is kept as VPAn.DB6.}
procedure ConvertDatabase6;
  const BufSize = 60000;
  var   src,dst         : file;
        tb              : TBlock;
        b               : DBlock;
        buf             : pointer;
        fpT,fpEnd,want  : long;
        got             : word;
        fill            : byte;
        ok              : boolean;
        bak             : string[80];
  procedure CopyBytes (count:long);
    var k : long;
    begin
      while ok and (count>0) do
      begin
        k:=count; if k>BufSize then k:=BufSize;
        BlockRead(src,buf^,k,got);
        if got<>k then ok:=No else BlockWrite(dst,buf^,k);
        Dec(count,k);
      end;
    end;
  procedure PadBytes (count:long; value:byte);
    var k : long;
    begin
      FillChar(buf^,BufSize,value);
      while count>0 do
      begin
        k:=count; if k>BufSize then k:=BufSize;
        BlockWrite(dst,buf^,k);
        Dec(count,k);
      end;
    end;
  begin
    Writeln('Converting VPA database to the 4.0 format (one time)...');
    bak:=addir+dbname+'6';
    Assign(dst,bak); Erase(dst); if IOResult<>0 then ;
    Assign(src,addir+dbname); Rename(src,bak);
    if IOResult<>0 then begin Writeln('ERROR: can''t rename ',addir,dbname,' to ',bak); Halt end;
    FileMode:=$40; Reset(src,1);
    Assign(dst,addir+dbname); Rewrite(dst,1);
    if IOResult<>0 then RunError(252);
    GetMem(buf,BufSize);
    ok:=Yes;
    BlockWrite(dst,DBHeader,DBHeadLen);
    Seek(src,DBHeadLen);
    while ok and not Eof(src) do
    begin
      BlockRead(src,tb,SizeOf(tb),got);
      if (got<>SizeOf(tb)) or (tb.tag<>T_TAG) or (tb.size<0) then begin ok:=No; Break end;
      fpEnd:=FilePos(src)+tb.size;
      if fpEnd>FileSize(src) then begin ok:=No; Break end;
      fpT:=FilePos(dst);
      BlockWrite(dst,tb,SizeOf(tb));
      while ok and (FilePos(src)+SizeOf(b)<=fpEnd) do
      begin
        BlockRead(src,b,SizeOf(b),got);
        if (got<>SizeOf(b)) or (b.size<0) or (FilePos(src)+b.size>fpEnd) then begin ok:=No; Break end;
        want:=b.size; fill:=0;
        if b.tag=E_TAG    then begin want:=long(NUM_PLANETS)*SizeOf(EPln); b.number:=NUM_PLANETS end else
        if b.tag=N_TAG    then begin want:=NUM_PLANETS; b.number:=NUM_PLANETS end else
        if b.tag=XY_TAG   then begin want:=long(NUM_PLANETS)*4; fill:=$FF; b.number:=NUM_PLANETS end else
        if b.tag=PEXP_TAG then begin want:=NUM_PLANETS; fill:=$FF; b.number:=NUM_PLANETS end else
        if b.tag=SEXP_TAG then begin want:=NUM_SHIPS; fill:=$FF; b.number:=NUM_SHIPS end else
        if b.tag=BQ_TAG   then begin want:=long(NUM_PLANETS+1)*2; b.number:=NUM_PLANETS+1 end;
        got:=0;
        if want>=b.size then
        begin
          fpEnd:=fpEnd;                 { nothing to skip }
          tb.size:=b.size; b.size:=want;
          BlockWrite(dst,b,SizeOf(b));
          CopyBytes(tb.size);
          PadBytes(want-tb.size,fill);
        end
        else begin                      { table was larger than now: cut }
          tb.size:=b.size; b.size:=want;
          BlockWrite(dst,b,SizeOf(b));
          CopyBytes(want);
          Seek(src,FilePos(src)+tb.size-want);
        end;
      end;
      if ok then
      begin
        CopyBytes(fpEnd-FilePos(src));  { odd bytes at the end of the turn, if any }
        tb.size:=FilePos(dst)-fpT-SizeOf(tb);
        Seek(dst,fpT+4); BlockWrite(dst,tb.size,4);
        Seek(dst,FileSize(dst));
      end;
    end;
    if IOResult<>0 then ok:=No;
    FreeMem(buf,BufSize);
    Close(src); Close(dst);
    if IOResult<>0 then ;
    if not ok then
    begin                               { put the old file back }
      Erase(dst); if IOResult<>0 then ;
      Assign(src,bak); Rename(src,addir+dbname);
      Writeln('ERROR: VPA database is damaged, conversion not possible.');
      RunError(254);
    end;
    Writeln('  done. The old database is kept as ',bak);
  end;

procedure ReadTurnList;"""
s = sub(f, r"procedure ReadTurnList;(?=\n  var   id)", lambda m: conv, s, 1)
s = sub(f, r"      BlockRead\(f,id,DBHeadLen\);\n      if Copy\(id,1,14\)<>DBHeader then RunError\(254\);\n",
 """      BlockRead(f,id,DBHeadLen);
      if Copy(id,1,14)<>DBHeader then RunError(254);
      if byte(id[15])=6 then            {4.0: old format, convert once}
      begin
        Close(f);
        ConvertDatabase6;
        Assign(f,addir+dbname);
        Reset(f,1);
        BlockRead(f,id,DBHeadLen);
      end;
""", s, 1)
# places that used the planet count although they mean something else
s = sub(f, r"if \(xt=Sh\) and \(id>NUM_PLANETS\) then", "if (xt=Sh) and (id>500) then {4.0: layout of the control file, not the planet count}", s, 1)
s = sub(f, r"if \(k<1\) or \(k>500\) or NoMem\(SizeOf\(MRec\)\) then Exit;", "if (k<1) or (k>NUM_MINES) or NoMem(SizeOf(MRec)) then Exit;", s, 1)
save(f, s)

f = 'vpa/vpaexit.pas'; s = load(f)
s = sub(f, r"for i:=1 to 500 do\n(\s*)if mines\[i\]<>nil then", r"for i:=1 to NUM_MINES do {4.0: must match the count taken above}\n\1if mines[i]<>nil then", s, 1)
save(f, s)

f = 'vpa/config.pas'; s = load(f)
s = sub(f, r"MapSize:=Min\(Max\(Value\(s\),NUM_PLANETS\),4000\);", "MapSize:=Min(Max(Value(s),500),4000); {4.0: smallest map size, not the planet count}", s, 1)
save(f, s)

f = 'vpa/vpainit.pas'; s = load(f)
# KOREn.DAT holds 500 minefield records
s = sub(f, r"(Seek\(f,\$66\);\n\s*)for i:=1 to NUM_PLANETS do", r"\1for i:=1 to 500 do {4.0: the file has 500 minefield records}", s, 1)
# files from c2nu have 500 or 510 entries; read what is there
s = sub(f, r"    BlockRead\(f, PlanName\^, SizeOf\(TPlanName\)\);", "    BlockRead(f, PlanName^, MinL(FileSize(f),SizeOf(TPlanName))); {4.0: the file is shorter than the table}", s, 1)
s = sub(f, r"(  procedure LoadXYPlan; \{ f must be opened; f gets closed \}\n    var i,a : int;\n  xy  : xypair;\n    begin\n      for i:=1 to )NUM_PLANETS( do)", r"\1Min(FileSize(f) div 6,NUM_PLANETS)\2 {4.0: only the planets the file has}", s, 1)
# hull specifications: read the records the file has, leave the rest empty
s = sub(f, r"    OpenData\(f,'HULLSPEC\.DAT',Yes\);\n    for i:=1 to NUM_HULLS do\n", "    OpenData(f,'HULLSPEC.DAT',Yes);\n    FillChar(Hulls,SizeOf(Hulls),0);\n    for i:=1 to NUM_HULLS do FillChar(Hulls[i].name,SizeOf(Hulls[i].name),' ');\n    for i:=1 to Min(FileSize(f) div 60,NUM_HULLS) do   {4.0: c2nu writes 221 records so far}\n", s, 1)
save(f, s)

f = 'vpa/config.pas'; s = load(f)
s = sub(f, r"    OpenData\(hs,'HULLSPEC\.DAT',Yes\);\n    for hull:=1 to NUM_HULLS do\n", "    OpenData(hs,'HULLSPEC.DAT',Yes);\n    FillChar(HullFull,SizeOf(HullFull),' ');\n    for hull:=1 to Min(FileSize(hs) div 60,NUM_HULLS) do\n", s, 1)
save(f, s)
print('4.0 step 3 replacements:', report)
report.clear()

# =====================================================================
# Step 4: the Horwasp can be chosen as primary enemy of a ship.
f = 'vpa/vpa3.pas'; s = load(f)
s = sub(f, r"for i:=1 to 11 do AddMenuItem\(RaceName\[i\],cSInfo,No\);\n    ChooseMenu\(x,y,x2,x\+17\*8-1,12,cSInfo,Yellow,en\+1,No,Yes,-1\);",
        "for i:=1 to NUM_RACES do AddMenuItem(RaceName[i],cSInfo,No); {4.0: was 1..11}\n    ChooseMenu(x,y,x2,x+17*8-1,NUM_RACES+1,cSInfo,Yellow,en+1,No,Yes,-1);", s, 1)
s = sub(f, r"UnLockReservedMemory\(MenuSize\(MX0,yy,631,12,Yes\)\);\n    if ChooseEnemy", "UnLockReservedMemory(MenuSize(MX0,yy,631,NUM_RACES+1,Yes));\n    if ChooseEnemy", s, 1)
save(f, s)
print('4.0 step 4 replacements:', report)
report.clear()

# =====================================================================
# Step 5 (4.0a5): every file of the program is called VPA64... instead of
# VPA... (database VPA64_n.DB).  Old files are taken over once by copying
# (TPCompat.V64); the old files are never changed.
E = re.escape
def lit(f, old, new, s, expect=1):
    return sub(f, E(old), new.replace('\\', '\\\\'), s, expect)

f = 'unit/strf.pas'; s = load(f)
s = lit(f, "filename= string[12];", "filename= string[24]; {4.0a5: was 12; VPA64 names are longer than 8.3}", s)
save(f, s)

f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, "                    name        : filename;\n                    flag        : byte;",
           "                    name        : string[12]; {4.0a5: message format, stays 12}\n                    flag        : byte;", s)
s = lit(f, "VPA_MSG         : array [1..7] of char = 'VPA.MSG';", "VPA_MSG         : array [1..9] of char = 'VPA64.MSG'; {4.0a5}", s)
s = lit(f, "VPAMSG_DAT      : array [1..10] of char = 'VPAMSG.DAT';", "VPAMSG_DAT      : array [1..12] of char = 'VPA64MSG.DAT'; {4.0a5}", s)
s = lit(f, "    Assign(t,VPA_MSG);", "    if V64('',VPA_MSG)='' then ; {4.0a5: take over an old VPA.MSG}\n    Assign(t,VPA_MSG);", s)
s = lit(f, "'VPAMSG'+plstr+'.DAT'", "'VPA64MSG'+plstr+'.DAT'", s)
save(f, s)
for f in ('vpa/messages.pas', 'vpa/vpaexit.pas'):
    s = load(f); s = lit(f, "'VPAMSG'+plstr+'.DAT'", "'VPA64MSG'+plstr+'.DAT'", s); save(f, s)

# the four central open routines translate and take over
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "    OpenData:=No;\n    if IOResult<>0 then {PORT: drop stale I/O error};",
           "    OpenData:=No;\n    if IOResult<>0 then {PORT: drop stale I/O error};\n    if addir[0]<>#0 then if V64('',name)='' then ; {4.0a5}\n    name:=V64(addir,name); {4.0a5: VPA64 file names}", s)
s = lit(f, "    Exists:=No;\n    if IOResult<>0 then {PORT};", "    Exists:=No;\n    if IOResult<>0 then {PORT};\n    name:=V64(addir,name); {4.0a5}", s)
s = lit(f, "    OpenRW:=Yes;\n    if IOResult<>0 then {PORT};", "    OpenRW:=Yes;\n    if IOResult<>0 then {PORT};\n    name:=V64(addir,name); {4.0a5}", s)
s = lit(f, "  begin\n    if IOResult<>0 then {PORT};\n    Assign(f,addir+name);\n    Rewrite(f,1);", "  begin\n    if IOResult<>0 then {PORT};\n    name:=V64(addir,name); {4.0a5}\n    Assign(f,addir+name);\n    Rewrite(f,1);", s)
# conversion: when the old VPAn.DB is still there, no second backup is needed
s = lit(f, "    Writeln('  done. The old database is kept as ',bak);",
           "    if FileExistsDos(addir+'VPA'+plstr+'.DB') then\n    begin                               {4.0a5: the untouched VPAn.DB is the backup}\n      Assign(src,bak); Erase(src); if IOResult<>0 then ;\n      Writeln('  done. The old database VPA',plstr,'.DB stays unchanged.');\n    end\n    else Writeln('  done. The old database is kept as ',bak);", s)
save(f, s)

f = 'vpa/ini.pas'; s = load(f)
s = lit(f, "      inname:=addir+'VPA.INI';\n      bakname:=addir+'VPA.BAK';", "      inname:=addir+V64(addir,'VPA.INI'); {4.0a5}\n      bakname:=addir+'VPA64.BAK';", s)
s = lit(f, "Assign(tmpfile,addir+'VPA.TMP');", "Assign(tmpfile,addir+'VPA64.TMP');", s)
s = lit(f, "      inname:=addir+'VPACM'+plstr+'.INI';\n      bakname:=addir+'VPACM'+plstr+'.BAK';", "      inname:=addir+V64(addir,'VPACM'+plstr+'.INI'); {4.0a5}\n      bakname:=addir+'VPA64CM'+plstr+'.BAK';", s)
s = lit(f, "Assign(tmpfile,addir+'VPACM'+plstr+'.TMP');", "Assign(tmpfile,addir+'VPA64CM'+plstr+'.TMP');", s)
s = lit(f, "      inname:=addir+'VPAADDON.INI';\n      bakname:=addir+'VPAADDON.BAK';", "      inname:=addir+V64Newer(addir,'VPAADDON.INI'); {4.0a5}\n      bakname:=addir+'VPA64ADDON.BAK';", s)
s = lit(f, "Assign(tmpfile,addir+'VPAADDON.TMP');", "Assign(tmpfile,addir+'VPA64ADDON.TMP');", s)
s = lit(f, "      inname:='VPAHELP.INI';\n      bakname:='VPAHELP.BAK';", "      inname:=V64('','VPAHELP.INI'); {4.0a5}\n      bakname:='VPA64HELP.BAK';", s)
s = lit(f, "Assign(tmpfile,'VPAHELP.TMP');", "Assign(tmpfile,'VPA64HELP.TMP');", s)
s = lit(f, "GetIniFile:='VPA.INI';", "GetIniFile:=V64('','VPA.INI');", s)
s = lit(f, "GetIniFile:=addir+'VPACM'+plstr+'.INI';", "GetIniFile:=addir+V64(addir,'VPACM'+plstr+'.INI');", s)
s = lit(f, "GetIniFile:=addir+'VPAADDON.INI';", "GetIniFile:=addir+V64Newer(addir,'VPAADDON.INI');", s)
s = lit(f, "GetIniFile:='VPAHELP.INI';", "GetIniFile:=V64('','VPAHELP.INI');", s)
save(f, s)

f = 'vpa/config.pas'; s = load(f)
s = lit(f, "var     VPADATA_INI     : string[12];\n        VPACLR_INI      : string[12];", "var     VPADATA_INI     : string[24]; {4.0a5: was 12}\n        VPACLR_INI      : string[24];", s)
s = lit(f, "VPA_INI         : array [1..7] of char = 'VPA.INI';", "VPA_INI         : array [1..9] of char = 'VPA64.INI'; {4.0a5}", s)
s = lit(f, "    VPADATA_INI:='VPADAT'+plstr+'.INI';\n    VPACLR_INI:='VPACLR'+plstr+'.INI';",
           "    VPADATA_INI:=V64(addir,'VPADAT'+plstr+'.INI'); {4.0a5}\n    VPACLR_INI:=V64(addir,'VPACLR'+plstr+'.INI');\n    if V64('',VPA_INI)='' then ;\n    if addir[0]<>#0 then if V64(addir,VPA_INI)='' then ;", s)
s = lit(f, "kHelpFile       : begin Trim(s); HelpName:=s end;", "kHelpFile       : begin Trim(s); HelpName:=V64('',s) end; {4.0a5}", s)
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "HelpName        : string[79] = 'VPA.HLP';", "HelpName        : string[79] = 'VPA64.HLP'; {4.0a5}", s)
s = lit(f, "VPASCR_INI      : string[12] = '';", "VPASCR_INI      : string[24] = ''; {4.0a5: was 12}", s)
save(f, s)

f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "VPAVCR	: array [1..10] of char = 'VPAVCR.INI';", "VPAVCR	: array [1..12] of char = 'VPA64VCR.INI'; {4.0a5}", s)
s = lit(f, "Assign(f,addir+'VPAVCR.INI');", "Assign(f,addir+V64(addir,'VPAVCR.INI')); {4.0a5}", s)
save(f, s)

f = 'vpa/rst_trn.pas'; s = load(f)
s = lit(f, "'VPASNM'+plstr+'.DAT'", "'VPA64SNM'+plstr+'.DAT'", s, 4)
s = lit(f, "snb_:='VPASNB'+plstr+'.DAT';", "snb_:='VPA64SNB'+plstr+'.DAT';", s)
s = lit(f, "s:='VPATRN.TMP';", "s:='VPA64TRN.TMP';", s)
save(f, s)
f = 'vpa/tasks.pas'; s = load(f); s = lit(f, "'VPATSK'+plstr+'.DAT'", "'VPA64TSK'+plstr+'.DAT'", s, 2); save(f, s)
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "'VPASTA'+", "'VPA64STA'+", s, 2)
s = lit(f, "'VPANOT'+plstr+'.DAT'", "'VPA64NOT'+plstr+'.DAT'", s, 2)
save(f, s)

f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "VPACTLIST_INI : string[12] = '';", "VPACTLIST_INI : string[24] = ''; {4.0a5: was 12}", s)
s = lit(f, "VPACTLIST_INI:='VPACTL'+plstr+'.INI';", "VPACTLIST_INI:='VPA64CTL'+plstr+'.INI';", s)
s = lit(f, "VPASCR_INI:='VPASCR'+plstr+'.INI';", "VPASCR_INI:='VPA64SCR'+plstr+'.INI';", s)
s = lit(f, "dbname:='VPA'+plstr+'.DB';", "dbname:='VPA64_'+plstr+'.DB'; {4.0a5: was VPAn.DB}", s)
s = lit(f, "    Write('Reading VPA database file ',addir,dbname,'...');", "    if V64(addir,dbname)='' then ; {4.0a5: take over an old VPAn.DB once}\n    Write('Reading VPA64 database file ',addir,dbname,'...');", s)
s = lit(f, "Writeln('Use: VPA race [dir]", "Writeln('VPA64 '+Version+' - VGA Planets Assistant for Windows (64 bit)'#13#10+\n            'Use: VPA64 race [dir]", s)
s = lit(f, "Writeln(' or  VPA /?   for help')", "Writeln(' or  VPA64 /?   for help')", s)
s = lit(f, "#13#10'-= VGA Planets Assistant '+Version+'  (c)", "#13#10'-= VPA64 '+Version+' - VGA Planets Assistant  (c)", s)
save(f, s)
print('4.0 step 5 replacements:', report)

f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "    if not (player in [1..11]) then\n      begin Writeln('Race = 1..11'); Halt end;",
           "    if not (player in [1..NUM_RACES]) then {4.0a5: was 1..11}\n      begin Writeln('VPA64 '+Version+': Race = 1..12'); Halt end;", s)
s = lit(f, "is  a number in 1..11'", "is  a number in 1..12'", s)
save(f, s)
print('4.0 step 5b replacements:', report)

f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "    dbname:='VPA64_'+plstr+'.DB'; {4.0a5: was VPAn.DB}",
           "    if player=12 then\n      Writeln('NOTE: playing as race 12 (Horwasp) is experimental - score table and'#13#10+\n              '      race settings of the host only know 11 races.');\n    dbname:='VPA64_'+plstr+'.DB'; {4.0a5: was VPAn.DB}", s)
save(f, s)

# 4.0a6: "c" (cargo) over a planet that is not ours: the original set p:=nil and
# then read p^ (harmless under DOS, access violation under Windows).
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "if (p^.Nrace>0) and (p^.natives>0) then OutTextXY(MX0,CY0+94,NStr(p^.natives)+' of '+NatRace[p^.Nrace]);",
           "if (lplan<>nil) and (lplan^.Nrace>0) and (lplan^.natives>0) then {4.0a6: was p^ after p:=nil}\n            OutTextXY(MX0,CY0+94,NStr(lplan^.natives)+' of '+NatRace[lplan^.Nrace]);", s)
save(f, s)

# 4.0a6: movement forecast for ships whose engine or warp is unknown (foreign
# ships): the original indexed the engine table with whatever was there.
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "      _fuel:=Engines[El].burn[warp];",
           "      if (El<1) or (El>9) or (warp<1) or (warp>9) then _fuel:=0 {4.0a6: unknown engine/warp}\n      else _fuel:=Engines[El].burn[warp];", s)
s = lit(f, "        ef:=Engines[El].burn[warp];",
           "        if (El<1) or (El>9) or (warp<1) or (warp>9) then ef:=0 {4.0a6}\n        else ef:=Engines[El].burn[warp];", s)
save(f, s)

# =====================================================================
# 4.0a7: enlarged window (unit PortWin), switch /W for the plain 640x480 window;
# wider zones for scrolling the map with the mouse at the top and bottom edge.
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "uses\n  StrF,ptcgraph,Screen,Mouse,", "uses\n  PortWin, {4.0a7}\n  StrF,ptcgraph,Screen,Mouse,", s)
s = lit(f, "    InitGraph(gd,gm,bgiDir);\n    GrErr(-1);", "    PortBeforeInitGraph; {4.0a7: enlarged window}\n    InitGraph(gd,gm,bgiDir);\n    GrErr(-1);\n    PortAfterInitGraph;\n    PortSavePalette;", s)
s = lit(f, "    'S' : useSVGA := true;", "    'S' : useSVGA := true;\n    'W' : BigWindow := False; {4.0a7: plain 640x480 window}", s)
s = lit(f, "#13#10'         /S            to  run VPA in SVGA mode',", "#13#10'         /W            to  use the small 640x480 window'+\n        #13#10'         /FS           for full screen (largest 4:3 picture)'+\n        #13#10'         /FI           for full screen (whole-number enlargement)'+\n        #13#10'         /FF           for full screen (whole screen, picture stretched)',", s)
s = lit(f, " [/R] [/S] [/REP:frm,rep]", " [/R] [/W] [/REP:frm,rep]", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "((MouseX<8) or (MouseX>471) or (MouseY<8) or (MouseY>477)) then",
           "((MouseX<8) or (MouseX>471) or (MouseY<14) or (MouseY>465)) then {4.0a7: top/bottom were 8 and 2 pixels}", s)
save(f, s)

# =====================================================================
# 4.0a8
# (1) the map does not scroll when the program itself put the pointer into the
#     scroll zone (switching to another planet/ship/base)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "      if AutoScroll and\n        ((MouseX<8)", "      if AutoScroll and (not MouseProgPos) and {4.0a8}\n        ((MouseX<8)", s)
# (2) the name of an extended mission was taken from the first line of the
#     mission file for every mission
s = lit(f, "while (mp<>nil) and (mp^.mission<>mission) and (mission = 899) do mp:=mp^.next;",
           "while (mp<>nil) and (mp^.mission<>mission) do mp:=mp^.next; {4.0a8: was stopped by 'and (mission = 899)'}", s)
save(f, s)

# (3) planets.nu: missions above 15 are not PHost extended missions
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "    PortBeforeInitGraph; {4.0a7: enlarged window}",
           "    if ADDON.NU then ExtMissionsStartAt:=200; {4.0a8: keep the PHost meanings of missions 20..38 away from planets.nu missions}\n    PortBeforeInitGraph; {4.0a7: enlarged window}", s)
save(f, s)
f = 'vpa/config.pas'; s = load(f)
s = lit(f, "      if (n>=20) and (n<=999) then", "      if ((n>=20) or (ADDON.NU and (n>=16))) and (n<=999) then {4.0a8: planets.nu missions start at 16}", s)
save(f, s)

# (4) mission menu: under planets.nu any mission can be entered by its number
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "        inter   : str40;\n        hull    : int;\n  label again, again2;",
           "        inter   : str40;\n        hull    : int;\n        nuitem  : int;      {4.0a8}\n        hasext  : boolean;\n  label again, again2;", s)
s = lit(f, "    ChooseMenu(x,y,x2,x+17*8-1,mn,cSInfo,Yellow,mis,No,No,-1);\n    NewMenu;\n    repeat\n      if MenuKey=27 then Break;\n      mis:=MenuValue;\n      md1:=No; md2:=No;\n      if (mis=16)and(AllowExtendedMissions) then\n      begin",
"""    hasext:=(mn=16);
    nuitem:=0;
    if ADDON.NU then                    {4.0a8: mission by number}
    begin
      AddMenuItem('Mission nr.',cSInfo,No);
      inc(mn); nuitem:=mn;
      if (mis=0) and (misn>15) and (misn<900) then mis:=nuitem;
    end;
    ChooseMenu(x,y,x2,x+17*8-1,mn,cSInfo,Yellow,mis,No,No,-1);
    NewMenu;
    repeat
      if MenuKey=27 then Break;
      mis:=MenuValue;
      md1:=No; md2:=No;
      if (nuitem<>0) and (mis=nuitem) then
      begin
        Clear(x,y,x+17*8-1,y+17*8-1);
        SetColor(Yellow);
        OutTextXY(x,y,'Mission by number');
        SetColor(cSInfo);
        OutTextXY(x,y+16,'Number =');
        if (misn>15) and (misn<900) then inter:=NStr0(misn) else inter:='';
        s:=GetStrMore(x+9*8,y+16,5,inter);
        if ls=0 then Break;
        Val(s,mis,mn);
        if (mn<>0) or (mis<1) or (mis>899) then Break;
        if mis>15 then
        begin
          OutTextXY(x,y+24,'I =');
          if misn=mis then inter:=NStr0(value2) else inter:='0';
          s:=GetStrMore(x+4*8,y+24,5,inter);
          if ls=0 then Break;
          Val(s,MenuData,mn);
          if (mn<>0) or (MenuData<0) or (MenuData>10000) then Break;
          OutTextXY(x,y+32,'T =');
          if misn=mis then inter:=NStr0(value1) else inter:='0';
          s:=GetStrMore(x+4*8,y+32,5,inter);
          if ls=0 then Break;
          Val(s,MenuData2,mn);
          if (mn<>0) or (MenuData2<0) or (MenuData2>10000) then Break;
          md1:=Yes; md2:=Yes;
        end;
      end else
      if hasext and (mis=16) then
      begin""", s)
s = lit(f, "UnLockReservedMemory(MenuSize(MX0,192,MX0+17*8-1,16,No));", "UnLockReservedMemory(MenuSize(MX0,192,MX0+17*8-1,17,No)); {4.0a8: one more line}", s)

# (5) starbase primary orders above 6 (planets.nu)
s = lit(f, """    NewMenu; UnLockReservedMemory(MenuSize(MX0,136,631,6,Yes));
    for i:=1 to 6 do AddMenuItem(BaseOrd[i],cBInfo,No);
    ChooseMenu(MX0,136,MX0,631,6,cBInfo,Yellow,lbase^.order,No,Yes,-1);
    NewMenu; LockReservedMemory;
    with lbase^ do
    if (MenuKey<>27) and (MenuValue<>order) then
    begin
      order:=MenuValue;
      ChangeData(Ba,lock and LockLo);
      Clear(MX0+8,128,639,128+7);
      SetColor(cBInfo);
      OutTextXY(MX0+8,128,BaseOrd[order]);
    end;""",
"""    NewMenu; UnLockReservedMemory(MenuSize(MX0,136,631,7,Yes));
    for i:=1 to 6 do AddMenuItem(BaseOrd[i],cBInfo,No);
    nn:=6;
    if ADDON.NU then begin AddMenuItem('Order nr.',cBInfo,No); nn:=7 end; {4.0a8}
    sel:=lbase^.order;
    if (sel<0) or (sel>6) then sel:=IIF(nn=7,7,0);
    ChooseMenu(MX0,136,MX0,631,nn,cBInfo,Yellow,sel,No,Yes,-1);
    NewMenu; LockReservedMemory;
    neworder:=MenuValue;
    if (MenuKey<>27) and (nn=7) and (MenuValue=7) then
    begin                               {4.0a8: planets.nu order by number}
      neworder:=lbase^.order;
      SetColor(Yellow);
      OutTextXY(MX0,136,'Order nr =');
      if lbase^.order>6 then st:=NStr0(lbase^.order) else st:='';
      st:=GetStrMore(MX0+11*8,136,3,st);
      Val(st,vv,ee);
      if (byte(st[0])<>0) and (ee=0) and (vv>=0) and (vv<=255) then neworder:=vv;
      Clear(MX0,136,639,136+7);
    end;
    with lbase^ do
    if (MenuKey<>27) and (neworder<>order) then
    begin
      order:=neworder;
      ChangeData(Ba,lock and LockLo);
      Clear(MX0+8,128,639,128+7);
      SetColor(cBInfo);
      OutTextXY(MX0+8,128,BaseOrdName(order));
    end;""", s)
s = lit(f, "procedure SetBaseOrder;\n  var   i       : byte;\n  begin", "procedure SetBaseOrder;\n  var   i       : byte;\n        nn,sel,neworder,vv,ee : int;   {4.0a8}\n        st      : str40;\n  begin", s)
save(f, s)

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "function OpenData (var f:file; name:filename; mustbe:boolean) : boolean;\n  begin",
"""function BaseOrdName (o:int) : str20;
  { 4.0a8: planets.nu has primary orders above 6; their names are not known here }
  begin
    if (o>=0) and (o<=6) then BaseOrdName:=BaseOrd[o]
    else BaseOrdName:='NU order '+NStr0(o);
  end;

function OpenData (var f:file; name:filename; mustbe:boolean) : boolean;
  begin""", s)
s = lit(f, "procedure CalcMove (var sh:SRec; tow_sh:sptr; limit_fuel:boolean);\nprocedure CalcMovement", "function  BaseOrdName (o:int) : str20;\nprocedure CalcMove (var sh:SRec; tow_sh:sptr; limit_fuel:boolean);\nprocedure CalcMovement", s)
save(f, s)
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "OutTextXY(MX0,128,' '+BaseOrd[order]);", "OutTextXY(MX0,128,' '+BaseOrdName(order)); {4.0a8}", s)
save(f, s)
f = 'vpa/report.pas'; s = load(f)
s = lit(f, "bOrder	: ss:=BaseOrd[b^.order];", "bOrder	: ss:=BaseOrdName(b^.order); {4.0a8}", s)
save(f, s)

# =====================================================================
# 4.0a9: database conversion tolerates unreadable parts inside a turn.
# Old databases can contain data without a block header (seen: ion storm
# records in three turns).  VPA 3.83 silently ignored the rest of such a turn;
# the converter now skips the unreadable bytes and continues with the next
# valid block of the same turn.
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "        ok              : boolean;\n        bak             : string[80];\n  procedure CopyBytes (count:long);",
"""        ok              : boolean;
        bak             : string[80];
        b2              : DBlock;       {4.0a9}
        p0,pp,qq        : long;
        skipped         : long;
        skipturns       : int;
        found,turnbad   : boolean;
  function GoodHdr (var h:DBlock; after:long) : boolean;
    { after = file position behind the header }
    var c : array [1..4] of char absolute h;
        i : int;
    begin
      GoodHdr:=No;
      for i:=1 to 4 do if not (c[i] in ['A'..'Z']) then Exit;
      if (h.size<0) or (after+h.size>fpEnd) then Exit;
      GoodHdr:=Yes;
    end;
  procedure CopyBytes (count:long);""", s)
s = lit(f, "    ok:=Yes;\n    BlockWrite(dst,DBHeader,DBHeadLen);\n    Seek(src,DBHeadLen);",
           "    ok:=Yes; skipped:=0; skipturns:=0;\n    BlockWrite(dst,DBHeader,DBHeadLen);\n    Seek(src,DBHeadLen);", s)
s = lit(f, "      fpT:=FilePos(dst);\n      BlockWrite(dst,tb,SizeOf(tb));\n      while ok and (FilePos(src)+SizeOf(b)<=fpEnd) do\n      begin\n        BlockRead(src,b,SizeOf(b),got);\n        if (got<>SizeOf(b)) or (b.size<0) or (FilePos(src)+b.size>fpEnd) then begin ok:=No; Break end;",
"""      fpT:=FilePos(dst);
      BlockWrite(dst,tb,SizeOf(tb));
      turnbad:=No;
      while ok and (FilePos(src)+SizeOf(b)<=fpEnd) do
      begin
        p0:=FilePos(src);
        BlockRead(src,b,SizeOf(b),got);
        if got<>SizeOf(b) then begin ok:=No; Break end;
        if not GoodHdr(b,p0+SizeOf(b)) then
        begin                           {4.0a9: look for the next valid block of this turn}
          found:=No; pp:=p0+1;
          while (not found) and (pp+SizeOf(b)<=fpEnd) do
          begin
            Seek(src,pp); BlockRead(src,b,SizeOf(b),got);
            if (got=SizeOf(b)) and GoodHdr(b,pp+SizeOf(b)) then
            begin
              qq:=pp+SizeOf(b)+b.size;
              if qq=fpEnd then found:=Yes
              else if qq+SizeOf(b)<=fpEnd then
              begin
                Seek(src,qq); BlockRead(src,b2,SizeOf(b2),got);
                if (got=SizeOf(b2)) and GoodHdr(b2,qq+SizeOf(b2)) then found:=Yes;
              end;
            end;
            if not found then inc(pp);
          end;
          if not turnbad then begin turnbad:=Yes; inc(skipturns) end;
          if not found then
          begin
            inc(skipped,fpEnd-p0);
            Seek(src,fpEnd);
            Break;
          end;
          inc(skipped,pp-p0);
          Seek(src,pp+SizeOf(b));
        end;""", s)
s = lit(f, "    if IOResult<>0 then ok:=No;\n    FreeMem(buf,BufSize);\n    Close(src); Close(dst);",
           "    if IOResult<>0 then ok:=No;\n    if ok and (skipped>0) then\n      Writeln('  NOTE: ',skipped,' unreadable bytes in ',skipturns,' old turn(s) were left out.');\n    FreeMem(buf,BufSize);\n    Close(src); Close(dst);", s)
save(f, s)

# =====================================================================
# 4.0a10: planets.nu writes the race name in brackets in some messages
# ("there are (Privateer) forces living on ..."); accept that.
f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, "      s:=Copy(mm.text[k],i,40);\n      LTrim(s);\n      r:=1;\n      while (r<=11) and (not StrCmp(s,RaceName[r],RLen(RaceName[r]))) do inc(r);",
           "      s:=Copy(mm.text[k],i,40);\n      LTrim(s);\n      if (s[0]<>#0) and (s[1]='(') then Delete(s,1,1); {4.0a10: planets.nu puts the name in brackets}\n      r:=1;\n      while (r<=11) and (not StrCmp(s,RaceName[r],RLen(RaceName[r]))) do inc(r);", s)
save(f, s)

# =====================================================================
# 4.0a11: names of the planets.nu ship missions and starbase orders
# (taken from the planets.nu client: ShipMissions / StarbaseMissions).
f = 'vpa/config.pas'; s = load(f)
s = lit(f, "        m,m1    : MITptr;\n        n       : int;\n\n  begin\n    if (ADDON.NU) then s := 'MISSION.NU' else s := 'MISSION.INI';",
"""        m,m1    : MITptr;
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
      NuMission(17,'Destroy Planet',  1 shl 8,'','');
      NuMission(18,'Tantrum',         AllR,   '','');
      NuMission(19,'Send Fighters',   1 shl 8,'Target','');
      NuMission(20,'Recv Fighters',   1 shl 8,'','');
      NuMission(21,'Cloak+Intercpt',  AllR,   'Ship','');
      NuMission(22,'Push Minefield',  AllR,   '','');
      NuMission(23,'Pull Minefield',  AllR,   '','');
      NuMission(24,'Enter Wormhole',  AllR,   '','');
      NuMission(25,'Load Artifact',   AllR,   '','Artifact');
      NuMission(26,'Xfer Artifact',   AllR,   'Target','Artifact');
      NuMission(27,'Build Robots',    1 shl 9,'','');
      NuMission(28,'Hide in Well',    AllR,   '','');
      NuMission(29,'Hidden Mines',    1 shl 5,'','');
      NuMission(30,'Call to Hive',    1 shl 12,'','');
      NuMission(31,'Stack Ships',     AllR,   'Ship','');
      NuMission(32,'Send Money',      AllR,   '','');
      NuMission(33,'Receive Money',   AllR,   '','');
      NuMission(34,'Interdict',       AllR,   '','');
      NuMission(35,'Build Ftrs',      AllR,   '','');
    end;
    if (ADDON.NU) then s := 'MISSION.NU' else s := 'MISSION.INI';""", s)
s = lit(f, "        New(m); m^.next:=nil;\n        if MIT=nil then MIT:=m else m1^.next:=m;\n        m1:=m;\n        m^.mission:=n;\n        Delete(s,1,3); Trim(s);",
"""        m:=MIT;                         {4.0a11: a line of the file replaces the built-in entry}
        while (m<>nil) and (m^.mission<>n) do m:=m^.next;
        if m=nil then
        begin
          New(m); m^.next:=nil;
          if MIT=nil then MIT:=m else m1^.next:=m;
          m1:=m;
        end;
        m^.mission:=n;
        Delete(s,1,3); Trim(s);""", s)
save(f, s)

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """    if (o>=0) and (o<=6) then BaseOrdName:=BaseOrd[o]
    else BaseOrdName:='NU order '+NStr0(o);""",
"""    if (o>=0) and (o<=6) then BaseOrdName:=BaseOrd[o]
    else if (o>=7) and (o<=23) then BaseOrdName:=NuBaseOrd[o]   {4.0a11}
    else BaseOrdName:='NU order '+NStr0(o);""", s)
s = lit(f, "function BaseOrdName (o:int) : str20;\n  { 4.0a8:",
"""{ 4.0a11: starbase primary orders of planets.nu above 6 (StarbaseMissions) }
const NuBaseOrd : array [7..23] of string[17] =
        ('Send Megacredits','Recv Megacredits','Lay Mines','Lay Web Mines','Mine Sweep',
         'Send Fighters','Receive Fighters','Upgrade to CCC','Make Homeworld',
         'Send Duranium','Receive Duranium','Send Tritanium','Receive Tritanium',
         'Send Molybdenum','Recv Molybdenum','Send Supplies','Receive Supplies');

function BaseOrdName (o:int) : str20;
  { 4.0a8:""", s)
save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, """    NewMenu; UnLockReservedMemory(MenuSize(MX0,136,631,7,Yes));
    for i:=1 to 6 do AddMenuItem(BaseOrd[i],cBInfo,No);
    nn:=6;
    if ADDON.NU then begin AddMenuItem('Order nr.',cBInfo,No); nn:=7 end; {4.0a8}
    sel:=lbase^.order;
    if (sel<0) or (sel>6) then sel:=IIF(nn=7,7,0);
    ChooseMenu(MX0,136,MX0,631,nn,cBInfo,Yellow,sel,No,Yes,-1);
    NewMenu; LockReservedMemory;
    neworder:=MenuValue;
    if (MenuKey<>27) and (nn=7) and (MenuValue=7) then""",
"""    NewMenu; UnLockReservedMemory(MenuSize(MX0,136,631,24,Yes));
    for i:=1 to 6 do begin AddMenuItem(BaseOrd[i],cBInfo,No); ords[i]:=i end;
    nn:=6; nrItem:=0;
    if ADDON.NU then
    begin                               {4.0a11: planets.nu orders by name; 14 and 15 only by number}
      for i:=7 to 23 do
        if not (i in [14,15]) then
        begin
          AddMenuItem(BaseOrdName(i),cBInfo,No);
          inc(nn); ords[nn]:=i;
        end;
      AddMenuItem('Order nr.',cBInfo,No);
      inc(nn); nrItem:=nn; ords[nn]:=-1;
    end;
    sel:=0;
    for i:=1 to nn do if ords[i]=lbase^.order then sel:=i;
    if (sel=0) and (lbase^.order<>0) and (nrItem<>0) then sel:=nrItem;
    ChooseMenu(MX0,136,MX0,631,nn,cBInfo,Yellow,sel,No,Yes,-1);
    NewMenu; LockReservedMemory;
    neworder:=lbase^.order;
    if (MenuKey<>27) and (MenuValue>=1) and (MenuValue<=nn) and (MenuValue<>nrItem) then neworder:=ords[MenuValue];
    if (MenuKey<>27) and (MenuValue=0) then neworder:=0;
    if (MenuKey<>27) and (nrItem<>0) and (MenuValue=nrItem) then""", s)
s = lit(f, "        nn,sel,neworder,vv,ee : int;   {4.0a8}", "        nn,sel,neworder,vv,ee : int;   {4.0a8}\n        nrItem  : int;                 {4.0a11}\n        ords    : array [1..30] of int;", s)
save(f, s)

# =====================================================================
# 4.0a12: planets.nu special missions and starbase orders are offered only when
# the planets.nu client would offer them (unit NuGame, data from VPA64NU.INI).
# Only with ADDON.NU; the standard missions 1..15 and PHost stay as they are.
# DullMissions switches the filter off, as for the standard missions.
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "uses\n  PortWin, {4.0a7}", "uses\n  PortWin, {4.0a7}\n  NuGame,  {4.0a12}", s)
s = lit(f, "    if ADDON.NU then ExtMissionsStartAt:=200; {4.0a8:", "    if ADDON.NU then NuLoad(addir+'VPA64NU.INI'); {4.0a12}\n    if ADDON.NU then ExtMissionsStartAt:=200; {4.0a8:", s)
save(f, s)

f = 'vpa/config.pas'; s = load(f)
for a, b in (("NuMission(17,'Destroy Planet',  1 shl 8,'','');", "NuMission(17,'Destroy Planet',  AllR,   '','');"),
             ("NuMission(19,'Send Fighters',   1 shl 8,'Target','');", "NuMission(19,'Send Fighters',   AllR,   'Target','');"),
             ("NuMission(20,'Recv Fighters',   1 shl 8,'','');", "NuMission(20,'Recv Fighters',   AllR,   '','');"),
             ("NuMission(27,'Build Robots',    1 shl 9,'','');", "NuMission(27,'Build Robots',    AllR,   '','');"),
             ("NuMission(29,'Hidden Mines',    1 shl 5,'','');", "NuMission(29,'Hidden Mines',    AllR,   '','');"),
             ("NuMission(30,'Call to Hive',    1 shl 12,'','');", "NuMission(30,'Call to Hive',    AllR,   '','');")):
    s = lit(f, a, b, s)
s = lit(f, "    if (ADDON.NU) then s := 'MISSION.NU' else s := 'MISSION.INI';\n    Assign(f,addir+s);\n    Reset(f);\n    if IOResult<>0 then Exit;",
"""    if (ADDON.NU) then s := 'NU-MISSION.INI' else s := 'MISSION.INI';   {4.0a12: was MISSION.NU}
    Assign(f,addir+s);
    Reset(f);
    if (IOResult<>0) and ADDON.NU then
    begin                               { the old name still works }
      s:='MISSION.NU';
      Assign(f,addir+s);
      Reset(f);
    end;
    if IOResult<>0 then Exit;""", s)
save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "uses    Mouse,Keyboard,Screen,ptcgraph,StrF,VPA2,VPA4,Ini", "uses    NuGame, {4.0a12}\n        Mouse,Keyboard,Screen,ptcgraph,StrF,VPA2,VPA4,Ini", s)
s = lit(f, "function ChooseMission (var misn:int; var md1,md2:boolean; sh:sptr; race:int; no_tow1,no_plan1:boolean;\n                         x,y,x2:int; value1, value2 :long) : boolean;",
"""{ 4.0a12: would the planets.nu client offer special mission m (VPA64 number =
  planets.nu number + 1) for this ship?  Conditions as in the client. }
function NuMissionOK (m:int; sh:sptr; race:int; atplanet,othership:boolean) : boolean;
  var   h       : long;
        cloak,ok: boolean;
  begin
    NuMissionOK:=Yes;
    if (not ADDON.NU) or DullMissions or (m<16) or (m>35) then Exit;
    if not NuInfo then
    begin                               { no VPA64NU.INI: only the race is known }
      case m of
        17,19,20 : NuMissionOK:=(race=8);
        27       : NuMissionOK:=(race=9);
        29       : NuMissionOK:=(race=5);
        30       : NuMissionOK:=(race=12);
      end;
      Exit;
    end;
    h:=NuHullOf(sh^.hull);
    cloak:=IsShipFunc(sh^,hfCloak) or IsShipFunc(sh^,hfAdvCloak);
    ok:=Yes;
    case m of
      16    : ok:=(h=1090) or ((h=90) and NuSetOn('sageclassfrigatecanrepair'));
      17    : ok:=(h=70) and NuAdv[44];
      18    : ok:=(h=111);
      19,20 : ok:=((h=70) or ((h=72) and NuSetOn('hrossfightertransfer'))) and NuAdv[57];
      21    : ok:=cloak and NuAdv[63] and
                  ((not NuSetOn('racehullsonlycloakandintercept')) or NuIsRaceHull(h));
      22,23 : ok:=(h=113);
      24    : ok:=(NuSetInt('maxwormholes')>0);
      25    : ok:=atplanet and (NuSetOn('emorkslegacy') or (NuArtifacts>0));
      26    : ok:=NuSetOn('emorkslegacy') or (NuArtifacts>0);
      27    : ok:=NuAdv[71];
      28    : ok:=(Hulls[sh^.hull].mass<60) and NuAdv[73];
      29    : ok:=(race=5) and (sh^.launchers>0) and NuAdv[85];
      30    : ok:=(race=12) and (h=115) and NuAdv[86];
      31    : ok:=NuAdv[87] and othership and
                  ((h=92) or (h=95) or (h=98) or ((h>=100) and (h<=103)));
      32,33 : ok:=(h>=171) and (h<=173);
      34    : ok:=(h=123);
      35    : ok:=(h=30) and NuSetOn('fighterfactoryshipset') and atplanet;
    end;
    NuMissionOK:=ok;
  end;

function ChooseMission (var misn:int; var md1,md2:boolean; sh:sptr; race:int; no_tow1,no_plan1:boolean;
                         x,y,x2:int; value1, value2 :long) : boolean;""", s)
s = lit(f, "        nuitem  : int;      {4.0a8}\n        hasext  : boolean;\n  label again, again2;",
"""        nuitem  : int;      {4.0a8}
        hasext  : boolean;
  label again, again2;
  function MitOK (p:MITptr) : boolean;  {4.0a12: entry is for this race and, with planets.nu, available}
    begin
      MitOK:=(p^.param and (1 shl race)<>0) and
             ((p^.mission=misn) or NuMissionOK(p^.mission,sh,race,not no_plan1,not no_tow1));
    end;""", s)
s = lit(f, "if mp^.param and (1 shl race)<>0 then", "if MitOK(mp) then", s, 3)
s = lit(f, "          AddMenuItem('Ext. Misn.',cSInfo,No);", "          if ADDON.NU then AddMenuItem('NU-Ext.Misn.',cSInfo,No) {4.0a12}\n                      else AddMenuItem('Ext. Misn.',cSInfo,No);", s)
s = lit(f, "    if ADDON.NU then                    {4.0a8: mission by number}", "    if ADDON.NU and DullMissions then   {4.0a8: mission by number; 4.0a12: only with DullMissions}", s)

# starbase orders
s = lit(f, "procedure SetBaseOrder;\n  var   i       : byte;",
"""{ 4.0a12: own trade station (planets.nu hull 171..173) at warp 0, undamaged,
  within 100 ly of planet pid - as the planets.nu client checks it }
function NuTradeStationNear (pid:int) : boolean;
  var   k       : int;
        h       : sptr;
        nh      : long;
        px,py   : int;
  begin
    NuTradeStationNear:=No;
    if (pid<1) or (pid>NUM_PLANETS) then Exit;
    px:=TTurn^.data^.xyplan[pid,1]; py:=TTurn^.data^.xyplan[pid,2];
    for k:=1 to NUM_SHIPS do
    begin
      h:=TTurn^.data^.ship[k];
      if (h<>nil) and (h^.when=turn) and (h^.owner=player) and (h^.warp=0) and (h^.damage=0) then
      begin
        nh:=NuHullOf(h^.hull);
        if (nh>=171) and (nh<=173) and (Distance2(px,py,h^.x,h^.y)<=long(100)*100) then
        begin
          { The client's "not at a planet" test never fires (it reads ship.X/ship.Y,
            which do not exist), so the orders are offered with a station in orbit too. }
          NuTradeStationNear:=Yes; Exit;
        end;
      end;
    end;
  end;

{ 4.0a12: would the planets.nu client offer primary order o (7..23) for the base at planet pid? }
function NuOrderOK (o,pid:int) : boolean;
  var   ts : boolean;
  begin
    NuOrderOK:=Yes;
    if DullMissions or (not NuInfo) then Exit;
    ts:=NuTradeStationNear(pid);
    case o of
      7,8    : NuOrderOK:=NuAdv[38] or ts;
      9      : NuOrderOK:=NuAdv[39];
      10     : NuOrderOK:=NuAdv[39] and (Race[player]=7);
      11     : NuOrderOK:=NuAdv[40] or NuAdv[41];
      12,13  : NuOrderOK:=NuAdv[57] and (Race[player]=8);
      16..21 : NuOrderOK:=ts;
      22,23  : NuOrderOK:=ts and (not ADDON.NUNS);
    end;
  end;

procedure SetBaseOrder;
  var   i       : byte;""", s)
s = lit(f, """      for i:=7 to 23 do
        if not (i in [14,15]) then
        begin
          AddMenuItem(BaseOrdName(i),cBInfo,No);
          inc(nn); ords[nn]:=i;
        end;
      AddMenuItem('Order nr.',cBInfo,No);
      inc(nn); nrItem:=nn; ords[nn]:=-1;""",
"""      for i:=7 to 23 do
        if (i=lbase^.order) or
           ((not (i in [14,15])) and NuOrderOK(i,lock and LockLo)) then   {4.0a12}
        begin
          AddMenuItem(BaseOrdName(i),cBInfo,No);
          inc(nn); ords[nn]:=i;
        end;
      if DullMissions then              {4.0a12: by number only with DullMissions}
      begin
        AddMenuItem('Order nr.',cBInfo,No);
        inc(nn); nrItem:=nn; ords[nn]:=-1;
      end;""", s)
save(f, s)

# =====================================================================
# 4.0a13
# (1) combat animation four times as fast on every speed step, with exact waits
f = 'vpa/tcombat.pas'; s = load(f)
s = lit(f, "Implementation\n\nuses    ptcgraph,StrF,Screen,Keyboard;",
"""Implementation

uses    ptcgraph,StrF,Screen,Keyboard;

{ 4.0a13: every wait of the combat animation is a quarter of the DOS value and
  exact (PreciseDelay); hides Delay of unit AuxF inside this unit }
procedure Delay (ms:word);
  begin
    PreciseDelay(ms/4);
  end;

{ 4.0a13: rounding of the combat formulas.  THost and PHost round a half to the
  even number (as Round does), planets.nu rounds a half up. }
function VRound (x:double) : long;
  var   r : long;
  begin
    if Addon.NU then
    begin
      r:=Trunc(x+0.5);
      if (x+0.5<0) and (r<>x+0.5) then dec(r);  { floor for negative values }
      VRound:=r;
    end
    else VRound:=Round(x);
  end;""", s)
s = lit(f, "    j:=Round(shld[lr]-(damg/(shpw[lr]+1))*80-1);", "    j:=VRound(shld[lr]-(damg/(shpw[lr]+1))*80-1);", s)
s = lit(f, "      dam[lr]:=Round(dam[lr]+(j/(shpw[lr]+1))*80+1);", "      dam[lr]:=VRound(dam[lr]+(j/(shpw[lr]+1))*80+1);", s)
s = lit(f, "crew[lr]:=Round(crew[lr]-(kill/(shpw[lr]+1))*80);", "crew[lr]:=VRound(crew[lr]-(kill/(shpw[lr]+1))*80);", s)
s = lit(f, "    damg:=Round((bexpl0*bb[lr,n])/100);\n    kill:=Round((bkill0*bb[lr,n])/100);", "    damg:=VRound((bexpl0*bb[lr,n])/100);\n    kill:=VRound((bkill0*bb[lr,n])/100);", s)
save(f, s)

# (2) simulator set-up by planets.nu rules (only with Addon.NU)
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "      bays:=Round(Sqrt(v[Right].shpw));  	{ bays }\n      tfn:=bays+v[Right].TFn;			{ TFn }",
"""      bays:=Round(Sqrt(v[Right].shpw));  	{ bays }
      tfn:=bays+v[Right].TFn;			{ TFn }
      if Addon.NU then                  {4.0a13: planets.nu: fewer bays than fighters}
      begin
        bays:=Trunc(Sqrt(v[Right].shpw));
        tfn:=Round(Sqrt(Max(v[Right].shpw,1)-0.75))+v[Right].TFn;
        if v[Right].shpw<1 then tfn:=v[Right].TFn;
      end;""", s)
s = lit(f, "	d.shld[lr]:=Min(d.shld[lr]+25,100-d.dd[lr].dam);",
           "	if not Addon.NU then            {4.0a13: planets.nu recharges the Fed shields after the fight}\n	d.shld[lr]:=Min(d.shld[lr]+25,100-d.dd[lr].dam);", s)
s = lit(f, "    Combat(d,Show,VCSpeed,VCSet and 8<>0,No);",
"""    Combat(d,Show,VCSpeed,VCSet and 8<>0,No);
    if Addon.NU and (VCSet and 1=0) then        {4.0a13: Fed shields +25% after the fight}
      for lr:=Left to Right do
        if ((lr=Left) or not pln) and (d.dd[lr].race=1) and (d.dd[lr].crew>0) and (d.dd[lr].dam<100) then
          d.shld[lr]:=Min(d.shld[lr]+25,100-d.dd[lr].dam);""", s)
save(f, s)

# (3) planet simulator: structure limits of planets.nu (the planet screen already had them)
f = 'vpa/plansim.pas'; s = load(f)
s = lit(f, "else  MaxMonPlanet:=myRND (200+SQRT (in_.CLANS -200));", "else if Addon.NU then MaxMonPlanet:=trunc(200+SQRT (in_.CLANS -200)) {4.0a13: planets.nu cuts off}\nelse  MaxMonPlanet:=myRND (200+SQRT (in_.CLANS -200));", s)
s = lit(f, "        MaxPlanetStruct:=Round(Sqrt(trunc(colonists)-limit))+limit;", "        if Addon.NU then MaxPlanetStruct:=Trunc(Sqrt(trunc(colonists)-limit))+limit {4.0a13}\n        else MaxPlanetStruct:=Round(Sqrt(trunc(colonists)-limit))+limit;", s)
save(f, s)

# (4) full screen switches /FS and /FI
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "    'W' : BigWindow := False; {4.0a7: plain 640x480 window}",
"""    'W' : BigWindow := False; {4.0a7: plain 640x480 window}
    'F' : if (byte(parm[0])>=3) and (UChr[byte(parm[3])]='S') then FullScreen:=1   {4.0a13: /FS}
          else if (byte(parm[0])>=3) and (UChr[byte(parm[3])]='I') then FullScreen:=2 {/FI}
          else if (byte(parm[0])>=3) and (UChr[byte(parm[3])]='F') then FullScreen:=3 {4.0a18: /FF}
          else InvalidParm(parm);""", s)
save(f, s)

# =====================================================================
# 4.0a14: smoother map scrolling.
# (1) the map is drawn with the window locked, so only complete pictures appear
# (2) scrolling with the mouse at the edge: many small steps instead of a
#     20 ly step every 110 ms (same speed)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "procedure DrawMap (clr:boolean);\n  var   xx,yy     : int;",
"""procedure DrawMap0 (clr:boolean); forward;

procedure DrawMap (clr:boolean);        {4.0a14: draw with the window locked}
  begin
    LockScreen;
    DrawMap0(clr);
    UnlockScreen;
  end;

procedure DrawMap0 (clr:boolean);
  var   xx,yy     : int;""", s)
s = lit(f, "procedure MouseRtPress;\n", "const ScrollStep   : int  = 20;         {4.0a14: step of the automatic scrolling}\n      LastScrollMs : long = 0;\n      scrDt        : long = 0;\n\nprocedure MouseRtPress;\n", s)
s = lit(f, "      ss:=IIF(mEvent<>0,20,50);", "      ss:=IIF(mEvent<>0,ScrollStep,50); {4.0a14: was 20}", s)
s = lit(f, "        EvRtPress       : if (Timer<mt0) or (Timer>=mt0+2) then\n                            begin MouseRtPress; mt0:=Timer end;",
"""        EvRtPress       : if mEvent<>0 then
                          begin         {4.0a14: automatic scrolling in small steps}
                            scrDt:=MsTimer-LastScrollMs;
                            if (scrDt>=20) or (scrDt<0) then
                            begin
                              if (scrDt>110) or (scrDt<0) then scrDt:=110;
                              ScrollStep:=Max(1,(20*scrDt+55) div 110);
                              MouseRtPress;
                              LastScrollMs:=MsTimer;
                              mt0:=Timer;
                            end
                            else PreciseDelay(1);
                          end
                          else if (Timer<mt0) or (Timer>=mt0+2) then
                            begin MouseRtPress; mt0:=Timer end;""", s)
save(f, s)

# ---- 4.0a16: common files are also looked for next to VPA64.EXE and one level above
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "    FileMode:=mode or $40; {PORT: allow shared open}\n    Assign(f,name);\n    Reset(f,1);",
           "    FileMode:=mode or $40; {PORT: allow shared open}\n    Assign(f,FindShared(name)); {4.0a16}\n    Reset(f,1);", s)
s = lit(f, "    begin\n      Assign(f,name);\n      Reset(f,1);\n      if (IOResult<>0) or (FileSize(f)=0) then\n        if mustbe then begin Writeln(#13#10'Can''t read file ',name); Halt end",
           "    begin\n      Assign(f,FindShared(name)); {4.0a16}\n      Reset(f,1);\n      if (IOResult<>0) or (FileSize(f)=0) then\n        if mustbe then begin Writeln(#13#10'Can''t read file ',name,' (looked in ',addir,', the current directory, the VPA64 directory and the one above)'); Halt end", s)
save(f, s)
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "  begin\n    Assign(f,name);\n    Reset(f);\n    if (IOResult<>0) or EOF(f) then",
           "  begin\n    Assign(f,FindShared(name)); {4.0a16}\n    Reset(f);\n    if (IOResult<>0) or EOF(f) then", s)
save(f, s)

# ---- 4.0a17: the 64-bit rewrite is named in the banner (original authors stay in line 1)
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "    30 Years Anniversary !    ======================='#13#10);",
           "    30 Years Anniversary !    ======================='#13#10+\n          '======    64-bit rewrite 2026 by Steffen Frey and Claude.ai    ======'#13#10); {4.0a17}", s)
save(f, s)

# ---- 4.0a19: minefields.  (A) fields that were not seen this turn are shown
# aged, with a dash-dot outline; (B) the mine simulation uses the THost
# formula for THost and planets.nu; (C) planets.nu cuts the radius off.
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "function DecayMineUnits( units: long; web: boolean ): long;\nfunction MineRadius( units: long ): int;",
"""function DecayMineUnits( units: long; web: boolean ): long;
function AgedMineUnits( units: long; web: byte; when: int ): long; {4.0a19}
function MineRadius( units: long ): int;""", s)
s = lit(f, "function MineRadius( units: long ): int;\nbegin\n  if (PHOST) then\n    MineRadius:=Round(Sqrt(MaxL(units,0)))",
"""{ 4.0a19: size today of a mine field that was last seen in turn 'when'.
  The stored units are those of that turn (bit 2 of web: without that turn's
  decay); one decay is added for every turn since.  An estimate: sweeping,
  laying and explosions in between are unknown. }
function AgedMineUnits( units: long; web: byte; when: int ): long;
var n : int;
begin
  if (web and 4=4) then units:=DecayMineUnits(units,(web and 1=1));
  n:=turn-when;
  while (n>0) and (units>0) do
  begin
    units:=DecayMineUnits(units,(web and 1=1));
    Dec(n);
  end;
  AgedMineUnits:=MaxL(units,0);
end;

function MineRadius( units: long ): int;
begin
  if ADDON.NU then                              {4.0a19: planets.nu cuts off}
    MineRadius:=Trunc(Sqrt(MaxL(units,0)))
  else
  if (PHOST) then
    MineRadius:=Round(Sqrt(MaxL(units,0)))""", s)
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = lit(f, """        if (m^.web and 1=0) then m^.units:=Trunc(m^.units*(100.0-MineDecayRate)/100.0)
                      else m^.units:=Trunc(m^.units*(100.0-WebMineDecayRate)/100.0);
      end;
    end;
  end;""",
"""        {4.0a19: was the PHost formula for every host; DecayMineUnits is the
         same for PHost and takes the THost formula for THost and planets.nu}
        m^.units:=MaxL(DecayMineUnits(m^.units,(m^.web and 1=1)),0);
      end;
    end;
  end;""", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "procedure DrawXCircle (x,y,r:int);\n  { Draw circle by several line segments to allow XOR-Mode }",
"""{ 4.0a19: circle with a dash-dot outline, for aged mine fields }
procedure DashDotCircle (x,y,r:int);
  var   x1,y1,n,i,k : int;
        a,p         : real;
  begin
    if (x<-r) or (x>479+r) or (y<-r) or (y>479+r) then Exit; {completely outside}
    x1:=x-IIF(x<240,479,0);
    y1:=y-IIF(y<240,479,0);
    if long(r)*r>long(x1)*x1+long(y1)*y1 then Exit;     {completely inside}
    if r<3 then begin Circle(x,y,r); Exit end;
    n:=Round(2*Pi*r/14);                        {one dash and one dot every 14 pixels}
    if n<6 then n:=6;
    if n>700 then n:=700;
    p:=2*Pi/n;
    for i:=0 to n-1 do
    begin
      a:=i*p;
      for k:=0 to 3 do                          {dash: 55 % of the period}
        Line(x+Round(r*Cos(a+p*0.55*k/4)),    y+Round(r*Sin(a+p*0.55*k/4)),
             x+Round(r*Cos(a+p*0.55*(k+1)/4)),y+Round(r*Sin(a+p*0.55*(k+1)/4)));
      x1:=x+Round(r*Cos(a+p*0.78)); y1:=y+Round(r*Sin(a+p*0.78));   {dot}
      Line(x1,y1,x1,y1);
    end;
  end;

procedure DashDotWCircle (x,y,r:int);
  var   xw,yw   : boolean;
  begin
    DashDotCircle(x,y,r);
    if MapWrap and (ratioN=1) then
    begin
      xw:=(x-r<0) or (x+r>479);
      yw:=(y-r<0) or (y+r>479);
      if xw then DashDotCircle(x-Sign(x-r)*480,y,r);
      if yw then DashDotCircle(x,y-Sign(y-r)*480,r);
      if xw and yw then DashDotCircle(x-Sign(x-r)*480,y-Sign(y-r)*480,r);
    end;
  end;

procedure DrawXCircle (x,y,r:int);
  { Draw circle by several line segments to allow XOR-Mode }""", s)
s = lit(f, """          SetColor(IIF(showM,RaceColor[owner,_M_],Black));
          if (web and 4=4) then begin
            r := Round(Sqrt(MaxL(DecayMineUnits(units,(web and 1=1)),0))*ratio2/ratio1);
            DrawWCircle(xx,yy,r);
            HatchWCircle(xx, yy, r, round(r/5)); 
          end else begin
            r := Round(Sqrt(MaxL(units,0))*ratio2/ratio1);
            DrawWCircle(xx,yy,r);
            if (web and 1=1) then HatchWCircle(xx, yy, r, round(r/5));
          end;""",
"""          SetColor(IIF(showM,RaceColor[owner,_M_],Black));
          if when<turn then begin       {4.0a19: not seen this turn - aged size, dash-dot outline}
            if AgedMineUnits(units,web,when)>0 then
            begin
              if ADDON.NU then r := Round(MineRadius(AgedMineUnits(units,web,when))*long(ratio2)/ratio1)
                          else r := Round(Sqrt(AgedMineUnits(units,web,when))*ratio2/ratio1);
              DashDotWCircle(xx,yy,r);
              if (web and 1=1) then HatchWCircle(xx, yy, r, round(r/5));
            end;
          end else
          if (web and 4=4) then begin
            if ADDON.NU then r := Round(MineRadius(DecayMineUnits(units,(web and 1=1)))*long(ratio2)/ratio1) {4.0a19}
            else
            r := Round(Sqrt(MaxL(DecayMineUnits(units,(web and 1=1)),0))*ratio2/ratio1);
            DrawWCircle(xx,yy,r);
            HatchWCircle(xx, yy, r, round(r/5)); 
          end else begin
            if ADDON.NU then r := Round(MineRadius(units)*long(ratio2)/ratio1) {4.0a19}
            else
            r := Round(Sqrt(MaxL(units,0))*ratio2/ratio1);
            DrawWCircle(xx,yy,r);
            if (web and 1=1) then HatchWCircle(xx, yy, r, round(r/5));
          end;""", s)
s = lit(f, """      if (web and 4=4) then
        decunits:=DecayMineUnits( units, (web and 1=1) )
      else
        decunits:=units;
""",
"""      if when<turn then
        decunits:=AgedMineUnits( units, web, when )     {4.0a19: aged to today}
      else
      if (web and 4=4) then
        decunits:=DecayMineUnits( units, (web and 1=1) )
      else
        decunits:=units;
""", s)
s = lit(f, "                   else OutTextXY(MX0,88,'('+NStr(turn-when)+Proper(turn-when,' turn')+' ago)');",
"""                   else begin
                     OutTextXY(MX0,88,'('+NStr(turn-when)+Proper(turn-when,' turn')+' ago)');
                     OutTextXY(MX0,96,'aged, estimate');        {4.0a19}
                   end;""", s)
save(f, s)

# ---- 4.0a20: planets.nu games take host settings straight from VPA64NU.INI
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "procedure OpenGraph;\n",
"""{ 4.0a20: planets.nu sends every game setting with every turn (c2nu.pl writes
  them to VPA64NU.INI).  Those that have a counterpart in VPA's host
  configuration are taken over; a changed value is reported and saved to
  HCONFIG.INI on exit.  Only for planets.nu games. }
procedure NuApplyConfig;
  procedure SetInt (const key,name:string; var v:int);
    begin
      if NuSet(key)='' then Exit;
      if v<>NuSetInt(key) then
      begin
        Writeln('planets.nu: ',name,' ',v,' -> ',NuSetInt(key),'  (',key,')');
        v:=NuSetInt(key);
        HConfChg:=Yes;
      end;
    end;
  procedure SetBool (const key,name:string; var v:boolean; inverse:boolean);
    const YN : array [boolean] of string[3] = ('No','Yes');
    var n : boolean;
    begin
      if NuSet(key)='' then Exit;
      n:=NuSetOn(key) xor inverse;
      if v<>n then
      begin
        Writeln('planets.nu: ',name,' ',YN[v],' -> ',YN[n],'  (',key,')');
        v:=n;
        HConfChg:=Yes;
      end;
    end;
  begin
    if not NuInfo then Exit;
    SetInt ('structuredecayrate','STRUCTUREDECAY',StructureDecay);
    SetBool('nowarpwells','GRAVITYWELLS',Gravity,Yes);
    SetBool('cloningenabled','CLONING',Cloning,No);
    SetBool('nominefields','MINES',IsMines,Yes);
  end;

procedure OpenGraph;
""", s)
s = lit(f, "    if ADDON.NU then NuLoad(addir+'VPA64NU.INI'); {4.0a12}\n",
           "    if ADDON.NU then NuLoad(addir+'VPA64NU.INI'); {4.0a12}\n    if ADDON.NU then NuApplyConfig; {4.0a20}\n", s)
save(f, s)

# ---- 4.0a22: program icon (vpa64.res is made from vpa64.ico with windres)
import shutil
for _n in ('vpa64.res','vpa64.ico','vpa64.rc'):
    shutil.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)),'files',_n), os.path.join(T,'vpa',_n))
f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, "uses TPCompat,\tAuxF,Screen,", "{$R vpa64.res}\nuses TPCompat,\tAuxF,Screen,", s)
save(f, s)

# ---- 4.0a23: forecast in the ship panel (Beam'd, Pill:, Refit).  It took the
# planet from the map cursor, which need not be where the ship is, and it
# dropped a planet whose neutronium is unknown - then nothing was beamed up.
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "   x_:=mmx;\n   y_:=mmy;\n",
"""   x_:=mmx;
   y_:=mmy;
   {4.0a23: the forecast for a ship is made where the ship is}
   if (ShpNum>0) and (ShpNum<=NUM_SHIPS) then
     if TTurn^.data^.ship[ShpNum]<>nil then
     begin
       x_:=TTurn^.data^.ship[ShpNum]^.x;
       y_:=TTurn^.data^.ship[ShpNum]^.y;
     end;
""", s)
s = lit(f, """          if (lplan^.Nc = -1) or (lplan^.N = -1) or (lplan^.Nm =- 1) then 
          begin
            lplan := nil;
          end;     """,
"""          if (lplan^.Nc = -1) or (lplan^.N = -1) or (lplan^.Nm =- 1) then 
          begin
            if ShpNum>0 then
            begin       {4.0a23: partly known planet - what is unknown counts as nothing}
              if lplan^.N<0 then lplan^.N:=0;
              if lplan^.T<0 then lplan^.T:=0;
              if lplan^.D<0 then lplan^.D:=0;
              if lplan^.M<0 then lplan^.M:=0;
              if lplan^.supplies<0 then lplan^.supplies:=0;
              if lplan^.funds<0 then lplan^.funds:=0;
            end
            else
            lplan := nil;
          end;     """, s)
save(f, s)

# ---- 4.0.26
# (1) cargo dialog over a foreign planet: the line with the natives sat 6 pixels
#     below "Unload to" (letters are 8 high) and on top of whatever was there
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "            OutTextXY(MX0,CY0+94,NStr(lplan^.natives)+' of '+NatRace[lplan^.Nrace]);",
           "            begin {4.0.26: own, cleared line; was CY0+94}\n              Clear(MX0,CY0+96,639,CY0+96+7);\n              OutTextXY(MX0,CY0+96,NStr(lplan^.natives)+' of '+NatRace[lplan^.Nrace]);\n            end;", s)
save(f, s)
# (2) the forecast column (Beam'd) was only made for Fed and Fascist ships,
#     because it shares its code with "Pill:" and "Refit"
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "        if (sh<>nil) and ((sh^.owner=4) or (sh^.owner=1)) {and (sh^.weapons>0) and (sh^.fuel>0) and (sh^.mission=9)}",
           "        if (sh<>nil) and ((sh^.owner=4) or (sh^.owner=1) or\n           ((sh^.owner=player) and (sh^.when=turn) and (sh^.mission>=11) and (sh^.mission<=15))) {4.0.26: beam up missions of every race}", s)
save(f, s)

# ---- 4.0.27: unloading megacredits at planets.nu is stored as mission + 900
# (the amount in the tow field; c2nu.pl takes the 900 off again when it makes
# the turn).  The forecasts took such a mission for an unknown one: no beam up.
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "Ships^[i]^:= h1^;",
           "Ships^[i]^:= h1^;\n        if (Ships^[i]^.owner=player) and (Ships^[i]^.mission>=900) then\n        begin {4.0.27: the real mission; the megacredits are off the ship already}\n          Dec(Ships^[i]^.mission,900);\n          Ships^[i]^.tow_ship:=0;\n        end;", s, 4)
# the Beam'd column shows fuel and what was beamed up, not cargo that did not change
s = lit(f, """          OutTextXY(MX0+100, 248+2*8, Nstr0(Ships^[ShpNum]^.fuel));
          OutTextXY(MX0+100, 248+6*8, Nstr0(Ships^[ShpNum]^.Sup));
          OutTextXY(MX0+100, 248+3*8, Nstr0(Ships^[ShpNum]^.T));
          OutTextXY(MX0+100, 248+4*8, Nstr0(Ships^[ShpNum]^.D));
          OutTextXY(MX0+100, 248+5*8, Nstr0(Ships^[ShpNum]^.M));""",
"""          OutTextXY(MX0+100, 248+2*8, Nstr0(Ships^[ShpNum]^.fuel));
          {4.0.27: only what the mission changes}
          if Ships^[ShpNum]^.Sup<>Sup then OutTextXY(MX0+100, 248+6*8, Nstr0(Ships^[ShpNum]^.Sup));
          if Ships^[ShpNum]^.T<>T then OutTextXY(MX0+100, 248+3*8, Nstr0(Ships^[ShpNum]^.T));
          if Ships^[ShpNum]^.D<>D then OutTextXY(MX0+100, 248+4*8, Nstr0(Ships^[ShpNum]^.D));
          if Ships^[ShpNum]^.M<>M then OutTextXY(MX0+100, 248+5*8, Nstr0(Ships^[ShpNum]^.M));""", s)
save(f, s)
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "((sh^.owner=player) and (sh^.when=turn) and (sh^.mission>=11) and (sh^.mission<=15))) {4.0.26: beam up missions of every race}",
           "((sh^.owner=player) and (sh^.when=turn) and\n            (((sh^.mission>=11) and (sh^.mission<=15)) or ((sh^.mission>=911) and (sh^.mission<=915))))) {4.0.26: beam up missions of every race; 4.0.27: also with megacredits unloaded (+900)}", s)
save(f, s)

# ---- 4.0.28: planets.nu web mine fields - where to sweep without being hit.
# A ship is "in" a web if distance - Trunc(Sqrt(units)) < 1; it is hit only
# where distance <= Sqrt(units).  The map points in between are marked, and a
# sweeping ship says what it removes and whether web drain follows.
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "uses    ptcgraph,Screen,Mouse,StrF,Keyboard,VPA3,", "uses    NuGame, {4.0.29}\n        ptcgraph,Screen,Mouse,StrF,Keyboard,VPA3,", s)
s = lit(f, "{ 4.0a19: circle with a dash-dot outline, for aged mine fields }\nprocedure DashDotCircle (x,y,r:int);",
"""{ 4.0.29: planets.nu, crystalwebimmunity = 0 (classic rule): a Crystal player
  is immune to all web mines; 2 (standard since 2021): only to his own }
{ 4.1.3, after the planets.nu client: 0 immune to all webs, 1 immune to the
  webs of non-Crystal players, 2 immune only to the own webs }
function NuWebImmune (webowner:int) : boolean;
  var lv : int;
  begin
    NuWebImmune:=No;
    if (not ADDON.NU) or (Race[player]<>7) then Exit;
    lv:=NuSetInt('crystalwebimmunity');
    if lv=0 then NuWebImmune:=Yes
    else if (lv=1) and (webowner>=1) and (webowner<=NUM_RACES) then NuWebImmune:=(Race[webowner]<>7);
  end;

{ 4.0.28: the map points around a web mine field (centre x,y in map
  coordinates) on which a ship sweeps the web but stands outside the circle }
procedure DrawWebSweetSpots (x,y:int; units:long; color:byte);
  var   dx,dy,px,py,rt : int;
        n,lim          : long;
  begin
    if units<=0 then Exit;
    rt:=Trunc(Sqrt(units));
    lim:=long(rt+1)*(rt+1);
    for dx:=-(rt+1) to rt+1 do
    begin
      n:=units-long(dx)*dx;
      if n<0 then dy:=0 else dy:=Trunc(Sqrt(n));
      repeat
        n:=long(dx)*dx+long(dy)*dy;
        if n>=lim then Break;
        if n>units then
        begin
          if Abs2Scr(x+dx,y+dy,px,py) then PutPixel(px,py,color);
          if dy<>0 then if Abs2Scr(x+dx,y-dy,px,py) then PutPixel(px,py,color);
        end;
        Inc(dy);
      until False;
    end;
  end;

{ 4.0a19: circle with a dash-dot outline, for aged mine fields }
procedure DashDotCircle (x,y,r:int);""", s)
s = lit(f, """          Abs2Scr(x,y,xx,yy);
          SetColor(IIF(showM,RaceColor[owner,_M_],Black));
          if when<turn then begin       {4.0a19""",
"""          Abs2Scr(x,y,xx,yy);
          {4.0.28: planets.nu, foreign web seen this turn, map enlarged enough}
          if ADDON.NU and (web and 1=1) and (when=turn) and (owner<>player) and (ratio2>=2*ratio1) and not NuWebImmune(owner) then
            DrawWebSweetSpots(x,y,units,IIF(showM,LightGreen,Black));
          SetColor(IIF(showM,RaceColor[owner,_M_],Black));
          if when<turn then begin       {4.0a19""", s)
# the ship panel: forecast for a sweeping ship inside a foreign web
s = lit(f, "procedure ShipInfo;\n  var   s       : string[18];",
"""{ 4.0.28: planets.nu.  Ship 'number' has the mission Mine Sweep and stands in a
  foreign web mine field.  Host order: sweep, decay, web drain - all before
  the ship moves.  The line says how many units all own sweepers in that web
  remove, the radius after sweep and decay, and whether the ship is still in
  the web then (web drain). }
procedure WebSweepLine (number:word; y0:int);
  var   i,j,rt,mis : int;
        d          : real;
        sw,u       : long;
        drain      : boolean;
        sh         : sptr;
  function RealMission (m:int) : int;
    begin
      if m>=900 then RealMission:=m-900 else RealMission:=m;
    end;
  function InWeb (s:sptr; m:mptr) : boolean;
    begin
      InWeb:=Sqrt(1.0*Sqr(1.0*s^.x-m^.x)+Sqr(1.0*s^.y-m^.y))-Trunc(Sqrt(m^.units))<1;
    end;
  begin
    sh:=TTurn^.data^.ship[number];
    if (sh=nil) or (sh^.owner<>player) or (sh^.when<>turn) then Exit;
    if (RealMission(sh^.mission)<>2) or (sh^.fuel<=0) or (sh^.weapons<=0) or (sh^.Wl<=0) then Exit;
    with TTurn^.data^ do
    for i:=1 to NUM_MINES do
      if mines[i]<>nil then
      if (mines[i]^.web and 1=1) and (mines[i]^.when=turn) and (mines[i]^.owner<>player) and (mines[i]^.units>0) then
      if InWeb(sh,mines[i]) then
      begin
        sw:=0;
        for j:=1 to NUM_SHIPS do
          if ship[j]<>nil then
          if (ship[j]^.owner=player) and (ship[j]^.when=turn) and (RealMission(ship[j]^.mission)=2) and
             (ship[j]^.fuel>0) and (ship[j]^.weapons>0) and (ship[j]^.Wl>0) then
            if InWeb(ship[j],mines[i]) then
              sw:=sw+long(ship[j]^.weapons)*ship[j]^.Wl*ship[j]^.Wl*WebSweepRate;
        u:=MaxL(mines[i]^.units-sw,0);
        if u>0 then u:=MaxL(DecayMineUnits(u,Yes),0);
        rt:=Trunc(Sqrt(u));
        d:=Sqrt(1.0*Sqr(1.0*sh^.x-mines[i]^.x)+Sqr(1.0*sh^.y-mines[i]^.y));
        drain:=(u>0) and (d-rt<1);
        Clear(MX0,y0,639,y0+7);
        if NuWebImmune(mines[i]^.owner) then             {4.0.29}
        begin
          SetColor(LightGreen);
          OutTextXY(MX0,y0,'W'+NStr0(i)+' -'+NStr0(sw)+' R'+NStr0(rt)+' immune');
          Exit;
        end;
        SetColor(IIF(drain,LightRed,LightGreen));
        if drain then OutTextXY(MX0,y0,'W'+NStr0(i)+' -'+NStr0(sw)+' R'+NStr0(rt)+' DRAIN')
                 else OutTextXY(MX0,y0,'W'+NStr0(i)+' -'+NStr0(sw)+' R'+NStr0(rt)+' ok');
        Exit;
      end;
  end;

procedure ShipInfo;
  var   s       : string[18];""", s)
s = lit(f, """   {$IFDEF VPACC}
      if (turn=today) and PHOST and EnableRemote then begin
        SetColor(cSInfo);""",
"""      if ADDON.NU and (turn=today) then WebSweepLine(number,CY0+96); {4.0.28}
   {$IFDEF VPACC}
      if (turn=today) and PHOST and EnableRemote then begin
        SetColor(cSInfo);""", s)
save(f, s)


# ---- 4.0.29: planets.nu - 11 torpedo types everywhere on the ship side, the
# rules of standard games in the combat simulator, Hiss only on own hulls.
# Everything follows the settings of the game (VPA64NU.INI), so a classic
# game, where they are off, keeps the old behaviour.
def litw(f, old, new, s, expect=1):
    """like lit, but any run of blanks/tabs/newlines in 'old' matches any other run"""
    pat = r'\s+'.join(E(x) for x in old.split())
    return sub(f, pat, new.replace('\\', '\\\\'), s, expect)
NT = "IIF(ADDON.NU,11,10)"

f = 'vpa/tcombat.pas'; s = load(f)
s = litw(f, "procedure TCombatInit (VCRPalette:boolean); procedure TCombatFinish; procedure LoadPic",
"""procedure TCombatInit (VCRPalette:boolean);
procedure TCombatFinish;
{ 4.0.29: planets.nu rules that differ from fight to fight.  The values below
  are those of every THost fight; the simulator changes them for one fight. }
const   NuTorpMiss : array [LRtype] of int = (35,35);   { torpedoes fired by this side: random 1..100 below this misses }
        NuTorpDist : array [LRtype] of int = (300,300); { torpedoes of this side fire below this distance }
        NuFtrDef   : array [LRtype] of int = (0,0);     { % of the fighter shots at this side that miss }
procedure NuCombatDefaults;
procedure LoadPic""", s)
s = lit(f, "procedure FireTorpedo (lr:LRtype; n:byte);",
"""procedure NuCombatDefaults;
  begin
    NuTorpMiss[Left]:=35;  NuTorpMiss[Right]:=35;
    NuTorpDist[Left]:=300; NuTorpDist[Right]:=300;
    NuFtrDef[Left]:=0;     NuFtrDef[Right]:=0;
  end;

procedure FireTorpedo (lr:LRtype; n:byte);""", s)
s = lit(f, "yeah:=RND(1,100)>=35;", "yeah:=RND(1,100)>=NuTorpMiss[lr]; {4.0.29: was 35}", s)
s = litw(f, "if tl[lr] in [1..10] then begin texpl0:=", "if tl[lr] in [1..11] then {4.0.29: Quantum}\n      begin\n        texpl0:=", s)
s = lit(f, "if (Dist<300) and (launs[lr]>0) and (tfn[lr]>0) then", "if (Dist<NuTorpDist[lr]) and (launs[lr]>0) and (tfn[lr]>0) then {4.0.29: was 300}", s)
s = litw(f, "Hit(nlr,2,2); if Show then GetStep;",
"""{4.0.29: elusive ships, Fed frigates: part of the fighter shots miss}
        if (NuFtrDef[nlr]<=0) or (RND(1,100)>NuFtrDef[nlr]) then Hit(nlr,2,2);
        if Show then GetStep;""", s)
save(f, s)

f = 'unit/screen.pas' if False else 'vpa/screen.pas'; s = load(f)
s = litw(f, """function EnterTorp (x,y,ha0:int; restore: boolean) : int;
  const xsize=10; lines=10; cI=White; cH=Yellow; cB=White;
  var   i : int;  isres:boolean;
  begin
    NewMenu;  isres:=(ResMem<>nil);
    if restore and isres then UnLockReservedMemory(MenuSize(x,y,x+xsize*8,lines,Yes));
    for i:=1 to 10 do AddMenuItem(Torps[i].name,cI,No);
    ChooseMenu(x,y,x,x+xsize*8,lines,cB,cH,ha0,No,restore,-1);
    if (MenuKey=13) and (MenuValue>0) and (MenuValue<=10) then begin
      for i:=1 to 10 do if Torps[i].name=MenuString then""",
"""function EnterTorp (x,y,ha0:int; restore: boolean) : int;
  const xsize=10; cI=White; cH=Yellow; cB=White;
  var   i,lines : int;  isres:boolean;
  begin
    lines:=""" + NT + """;             {4.0.29: planets.nu has 11 torpedo types}
    NewMenu;  isres:=(ResMem<>nil);
    if restore and isres then UnLockReservedMemory(MenuSize(x,y,x+xsize*8,lines,Yes));
    for i:=1 to lines do AddMenuItem(Torps[i].name,cI,No);
    ChooseMenu(x,y,x,x+xsize*8,lines,cB,cH,ha0,No,restore,-1);
    if (MenuKey=13) and (MenuValue>0) and (MenuValue<=lines) then begin
      for i:=1 to lines do if Torps[i].name=MenuString then""", s)
save(f, s)

f = 'vpa/vcs.pas'; s = load(f)
s = litw(f, "uses TPCompat, VPAData,ptcgraph,Screen,Mouse,Keyboard,StrF,AuxF,TCombat;",
            "uses TPCompat,\tVPAData,ptcgraph,Screen,Mouse,Keyboard,StrF,AuxF,TCombat,NuGame;", s)
s = lit(f, "if not (tl0 in [1..10]) then tl0:=10;", "if (not (tl0 in [1..11])) or ((tl0=11) and not Addon.NU) then tl0:=10; {4.0.29}", s)
s = lit(f, "v[lr].Tl:=IIF(tl0 in [1..10],tl0,10);", "v[lr].Tl:=IIF((tl0>=1) and (tl0<=IIF(Addon.NU,11,10)),tl0,10); {4.0.29}", s)
s = lit(f, "if (v[lr].Tl<10) then inc(v[lr].Tl);", "if (v[lr].Tl<IIF(Addon.NU,11,10)) then inc(v[lr].Tl); {4.0.29}", s)
s = lit(f, "(MenuValue<>v[lr].Tl) and (k in [1..10]) then", "(MenuValue<>v[lr].Tl) and (k in [1..11]) then", s)
s = litw(f, "alw_rnd : int; procedure InitVCS;",
"""alw_rnd	: int;
	nunote	: string[79];           {4.0.29}

procedure InitVCS;""", s)
s = litw(f, "procedure StartCombat (RND:byte; Show:boolean); var f : file;",
"""{ 4.0.29: planets.nu - what differs from the plain fight for these two ships.
  All of it comes from the settings of the game, so a classic game changes nothing.
    - torpedoes hit an elusive ship (squadrons; single gunboats where the game
      says so) only with the given rate, Quantum torpedoes a gravitonic ship
    - torpedo types have their own combat range
    - part of the fighter shots at an elusive ship or a Fed frigate miss }
procedure NuRules (pln:boolean);
  var	lr,nlr	: LRType;
	m,k,fd	: int;
  function Frigate (lr:LRType) : boolean;   { 4.1.3: frigateHulls of the planets.nu client }
    const fh : array [1..22] of int = (4,10,11,33,41,64,75,89,90,1004,1011,1025,1033,1038,1062,1064,
                                       2004,2011,2025,3004,3025,3033);
    var	i,h : int;
    begin
      Frigate:=No;
      h:=NuHullOf(v[lr].hull);
      for i:=1 to 22 do if fh[i]=h then Frigate:=Yes;
    end;
  procedure Note (const t:string);
    begin
      if Length(nunote)+Length(t)+2<=79 then
      begin
        if nunote<>'' then nunote:=nunote+', ';
        nunote:=nunote+t;
      end;
    end;
  const	side : array [LRType] of char = ('L','R');
  begin
    for lr:=Left to Right do
    if not (pln and (lr=Right)) then
    begin
      nlr:=LRType(byte(lr) xor 1);
      if (v[lr].launs>0) and (v[lr].Tl>=1) and (v[lr].Tl<=11) then     { torpedoes fired by lr }
      begin
        NuTorpDist[lr]:=NuTorpRange[v[lr].Tl];
        if not (pln and (nlr=Right)) then
        begin
          m:=NuTorpMiss[lr];
          if NuHullElusive(v[nlr].hull) then
          begin
            k:=NuSetInt('torpedomissrateforsinglegunboats');
            if k<=0 then k:=90;
            if k>m then m:=k;             { 4.1.3, as the client: hit if random 1..100 >= miss rate }
          end;
          if (v[lr].Tl=11) and NuHullGravitonic(v[nlr].hull) then
          begin
            k:=NuSetInt('quantumtorpedomissrateforgravitonics');
            if (k>0) and (k>m) then m:=k;
          end;
          if m>101 then m:=101;
          NuTorpMiss[lr]:=m;
        end;
        if NuTorpMiss[lr]<>35 then Note(side[lr]+' torps miss '+NStr0(NuTorpMiss[lr])+'%');
        if NuTorpDist[lr]<>300 then Note(side[lr]+' torp range '+NStr0(NuTorpDist[lr]));
      end;
      fd:=0;                                                            { fighters shooting at lr }
      if NuHullElusive(v[lr].hull) then fd:=NuSetInt('elusivefighterdefense');
      if (v[lr].owner=1) and (VCSet and 1=0) and Frigate(lr) then
      begin
        k:=NuSetInt('fedfrigatefighterdefense');
        if k>fd then fd:=k;
      end;
      if fd>100 then fd:=100;
      NuFtrDef[lr]:=fd;
      if (fd>0) and (v[nlr].bays>0) then Note('fighters miss '+side[lr]+' '+NStr0(fd)+'%');
    end;
    if (not pln) and NuSetOn('galacticpower') and
       (NuHullOf(v[Right].hull)=70) and (NuHullOf(v[Left].hull)<>70) then
      Note('Gorbie fights from the left: swap');
  end;

procedure WriteNuNote;
  begin
    Clear(0,PromptY-14,639,PromptY-14+7);
    if nunote='' then Exit;
    SetColor(Yellow);
    OutTextXY(0,PromptY-14,Copy('NU: '+nunote,1,79));
  end;

procedure StartCombat (RND:byte; Show:boolean);
  var	f	: file;""", s)
s = lit(f, "    Combat(d,Show,VCSpeed,VCSet and 8<>0,No);",
"""    NuCombatDefaults;                   {4.0.29}
    nunote:='';
    if Addon.NU and NuInfo then NuRules(pln);
    Combat(d,Show,VCSpeed,VCSet and 8<>0,No);
    NuCombatDefaults;""", s)
s = litw(f, "WriteAtt; WriteResult; if Show then for lr:=Left to Right do",
"""WriteAtt;
    WriteResult;
    WriteNuNote;                        {4.0.29}
    if Show then
      for lr:=Left to Right do""", s)
save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
s = litw(f, "for yy := 1 to 10 do begin nt := sub_units", "for yy := 1 to " + NT + " do begin {4.0.29}\n        nt := sub_units", s)
s = litw(f, "for y:=1 to 10 do begin nt := r * r /", "for y:=1 to " + NT + " do {4.0.29}\n    begin\n      nt := r * r /", s)
s = lit(f, "    NewMenu; UnLockReservedMemory(MenuSize(MX0+8,136,MX0+15*8,12,Yes));\n    for y:=1 to 10 do AddMenuItem(Torps[y].name+'  '+NStr(IIF(y=t,n,0)),LightGray,No);",
           "    NewMenu; UnLockReservedMemory(MenuSize(MX0+8,136,MX0+15*8," + NT + "+2,Yes));\n    for y:=1 to " + NT + " do AddMenuItem(Torps[y].name+'  '+NStr(IIF(y=t,n,0)),LightGray,No); {4.0.29}", s)
s = lit(f, "ChooseMenu(MX0+8,136,MX0+8,MX0+15*8,12,LightGray,Yellow,t,Yes,Yes,-1);", "ChooseMenu(MX0+8,136,MX0+8,MX0+15*8," + NT + "+2,LightGray,Yellow,t,Yes,Yes,-1);", s)
s = lit(f, "    if (GetStrKey=13) and (n>0) then\n    begin\n      if MenuValue=12 then nnn:=trunc(n)",
           "    if (GetStrKey=13) and (n>0) and (MenuValue<>" + NT + "+1) then {4.0.29: not the separator line}\n    begin\n      if MenuValue=" + NT + "+2 then nnn:=trunc(n)", s)
s = lit(f, "      if MenuValue=12 then OutTextXY(MX0,72,NStr0(n)+' units')", "      if MenuValue=" + NT + "+2 then OutTextXY(MX0,72,NStr0(n)+' units')", s)
s = litw(f, "for x:=1 to 10 do if TFBuilt(lock and LockLo,x)>0", "for x:=1 to " + NT + " do {4.0.29}\n      if TFBuilt(lock and LockLo,x)>0", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = litw(f, "for i:=1 to 10 do begin Str(units/(i*i*(UnitsPerTorpRate[owner]/100)):9:2,s);",
            "for i:=1 to " + NT + " do {4.0.29}\n        begin\n          Str(units/(i*i*(UnitsPerTorpRate[owner]/100)):9:2,s);", s)
s = litw(f, "{ More info } Y0 := 256;", "{ More info }\n        Y0 := 256+IIF(ADDON.NU,8,0); {4.0.29: one torpedo line more}", s)
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = lit(f, "uses    ptcgraph,Screen,StrF,TCombat,Keyboard,Mouse,ExtFeat,vpa4,vpa2", "uses    NuGame, {4.0.29}\n        ptcgraph,Screen,StrF,TCombat,Keyboard,Mouse,ExtFeat,vpa4,vpa2", s)
# torpedo type 11 was counted as fighters: fighters move to tr[12]
s = lit(f, "tr : array [0..11] of int;", "tr : array [0..12] of int; {4.0.29: 1..11 torpedoes, 12 fighters}", s)
s = lit(f, "if (bays>0) then inc(tr[11],TFnum);", "if (bays>0) then inc(tr[12],TFnum);", s)
s = lit(f, "inc(tr[11],lbase^.fighters);", "inc(tr[12],lbase^.fighters);", s)
s = lit(f, "if tr[11]>0 then s:=s+'F: '+NStr0(tr[11])+' | ';", "if tr[12]>0 then s:=s+'F: '+NStr0(tr[12])+' | ';", s)
s = litw(f, "for i:=1 to 10 do OutTextXY(MX0,108+10*8+i*8,Torps[i].name+'   : '+NStr0(tr[i])) ; OutTextXY(MX0,108+10*8+11*8,'Fighters : '+NStr0(tr[11])) ;",
"""for i:=1 to """ + NT + """ do
        OutTextXY(MX0,108+10*8+i*8,Torps[i].name+'   : '+NStr0(tr[i])) ;
      OutTextXY(MX0,108+10*8+(""" + NT + """+1)*8,'Fighters : '+NStr0(tr[12])) ;""", s)
# Hiss: only Lizard hulls where the game says so (the list of own hulls is
# known only for the player's race)
s = lit(f, "(h^.x=x) and (h^.y=y) and (h^.mission in [9,ExtMissionsStartAt+11]) and\n           (h^.weapons>0) and (h^.fuel>0) then inc(hn);",
"""(h^.x=x) and (h^.y=y) and (h^.mission in [9,ExtMissionsStartAt+11]) and
           (h^.weapons>0) and (h^.fuel>0) and
           ((not ADDON.NU) or (Race[player]<>2) or (not NuSetOn('racehullsonlyhiss')) or
            NuIsRaceHull(NuHullOf(h^.hull))) then inc(hn); {4.0.29}""", s)
save(f, s)


# ---- 4.1.0: planets.nu - launchers and torpedoes of type 11 (Quantum) in the
# stock of a starbase.  BRec gets 11 places for both.  BDATAn.DAT/.DIS keep the
# VGAP3 layout with 10; the eleventh comes from and goes to VPA64BASEn.INI
# (c2nu.pl 0.4.14).  Database version 8: base records are 158 bytes, records
# of 154 bytes (version 7 and converted version 6 files) are still read.
f = 'vpa/vpadata.pas'; s = load(f)
s = litw(f, "WW,LL,TT : array [1..10] of int; {11 TT not yet possible, save / build parts NU-TODU}",
"""WW          : array [1..10] of int;
                    LL,TT       : array [1..11] of int; {4.1.0: 11 = Quantum (planets.nu); not in BDATAn.DAT}""", s)
s = lit(f, "TF          : array [0..10] of int;  { 0 - fighters }", "TF          : array [0..11] of int;  { 0 - fighters } {4.1.0: was 0..10}", s)
s = lit(f, "DBVersion       : byte = 7;", "DBVersion       : byte = 8;   {4.1.0: was 7; base records with 11 launcher/torpedo places}\n        DBVersion7      : byte = 7;", s)
s = lit(f, "      if byte(id[15])<>DBVersion then\n", "      if (byte(id[15])<>DBVersion) and (byte(id[15])<>7) then {4.1.0: 7 differs only in the base records, see B_TAG}\n", s)
s = lit(f, "function  BDSearch (id:int) : int;\nprocedure LoadBDis (id:int; var b:BRec);\n",
"""function  BDSearch (id:int) : int;
procedure LoadBDis (id:int; var b:BRec);
{ 4.1.0: a base as it stands in BDATAn.DAT/.DIS (without the planet number) }
type    BDatRec = array [1..154] of byte;
var     BaseDatBuf : BDatRec;
procedure BaseFromDat (var d:BDatRec; var b:BRec);
procedure BaseToDat (var b:BRec; var d:BDatRec);
procedure ReadBaseDat (var f:file; var b:BRec);
function  Base11Get (old:boolean; id:int; var l,t:int) : boolean;
procedure Base11Save;
""", s)
s = litw(f, """procedure LoadBDis (id:int; var b:BRec);
  var   i       : int;
        f       : file;
  begin
    i:=BDSearch(id);            { MUST be i<>0 }
    OpenRW(f,xFName[Ba]+plstr+'.DIS',Yes);
    Seek(f,BDis^[i].fpos);
    BlockRead(f,b,BRecordSize-2);
    CloseData(f);
  end;""",
"""{ 4.1.0: file layout: owner..WW (92 bytes), 10 launchers, 10 torpedoes, fighters..cBn (22 bytes) }
procedure BaseFromDat (var d:BDatRec; var b:BRec);
  begin
    Move(d[1],b,112);
    b.LL[11]:=0;
    Move(d[113],b.TT,20);
    b.TT[11]:=0;
    Move(d[133],b.fighters,22);
  end;

procedure BaseToDat (var b:BRec; var d:BDatRec);
  begin
    Move(b,d[1],112);
    Move(b.TT,d[113],20);
    Move(b.fighters,d[133],22);
  end;

procedure ReadBaseDat (var f:file; var b:BRec);
  var d : BDatRec;
  begin
    BlockRead(f,d,BRecordSize-2);
    BaseFromDat(d,b);
  end;

{ 4.1.0: VPA64BASEn.INI, written by c2nu.pl 0.4.14 on every unpack:
    [NOW]  planet=launchers,torpedoes   of type 11 on the base, as ordered
    [OLD]  the same at the beginning of the turn
  VPA64 rewrites [NOW] when it saves; c2nu.pl reads it for the turn file. }
function Base11Get (old:boolean; id:int; var l,t:int) : boolean;
  var   tf      : text;
        s       : string;
        want    : string[5];
        sec     : string[5];
        p,q     : int;
        k,code  : long;
        fm      : byte;
  begin
    Base11Get:=No; l:=0; t:=0;
    if not Addon.NU then Exit;
    if old then want:='[OLD]' else want:='[NOW]';
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(tf,addir+'VPA64BASE'+plstr+'.INI'); Reset(tf);
    FileMode:=fm;
    if IOResult<>0 then Exit;
    sec:='';
    while not Eof(tf) do
    begin
      ReadLn(tf,s);
      if IOResult<>0 then Break;
      if s='' then Continue;
      if s[1]='[' then sec:=Copy(s,1,5)
      else if sec=want then
      begin
        p:=Pos('=',s); q:=Pos(',',s);
        if (p>1) and (q>p) then
        begin
          Val(Copy(s,1,p-1),k,code);
          if (code=0) and (k=id) then
          begin
            Val(Copy(s,p+1,q-p-1),k,code); if code=0 then l:=k;
            Val(Copy(s,q+1,255),k,code);   if code=0 then t:=k;
            Base11Get:=Yes;
            Break;
          end;
        end;
      end;
    end;
    Close(tf);
    if IOResult<>0 then ;
  end;

procedure Base11Save;
  var   tf      : text;
        i,id,pass,l,t : int;
        b       : bptr;
        ol,ot   : array [1..2] of ^IntArr;
  begin
    if (not Addon.NU) or (BDis=nil) or (BDisN<=0) then Exit;
    if IOResult<>0 then ;
    GetMem(ol[1],BDisN*2); GetMem(ol[2],BDisN*2);
    for i:=1 to BDisN do
    begin
      Base11Get(Yes,BDis^[i].id,l,t);
      ol[1]^[i]:=l; ol[2]^[i]:=t;
    end;
    Assign(tf,addir+'VPA64BASE'+plstr+'.INI'); Rewrite(tf);
    if IOResult=0 then
    begin
      Writeln(tf,'; launchers and torpedoes of type 11 (Quantum) on the own starbases');
      Writeln(tf,'; planet=launchers,torpedoes   [NOW] as ordered, [OLD] at the beginning of the turn');
      for pass:=1 to 2 do
      begin
        if pass=1 then Writeln(tf,'[NOW]') else Writeln(tf,'[OLD]');
        for i:=1 to BDisN do
        begin
          id:=BDis^[i].id;
          l:=ol[1]^[i]; t:=ol[2]^[i];
          if pass=1 then
          begin
            b:=TEnd^.data^.base[id];
            if b<>nil then begin l:=b^.LL[11]; t:=b^.TT[11] end;
          end;
          Writeln(tf,id,'=',l,',',t);
        end;
      end;
      Close(tf);
    end;
    if IOResult<>0 then ;
    FreeMem(ol[1],BDisN*2); FreeMem(ol[2],BDisN*2);
  end;

procedure LoadBDis (id:int; var b:BRec);
  var   i       : int;
        f       : file;
  begin
    i:=BDSearch(id);            { MUST be i<>0 }
    OpenRW(f,xFName[Ba]+plstr+'.DIS',Yes);
    Seek(f,BDis^[i].fpos);
    ReadBaseDat(f,b);           {4.1.0}
    CloseData(f);
    Base11Get(Yes,id,b.LL[11],b.TT[11]);
  end;""", s)
s = litw(f, "if base[k]=nil then New(base[k]); BlockRead(f,base[k]^,SizeOf(BRec));",
"""if base[k]=nil then New(base[k]);
            if b.size div b.number-2=BRecordSize-2 then   {4.1.0: record of database version 7}
            begin
              BlockRead(f,BaseDatBuf,BRecordSize-2);
              BaseFromDat(BaseDatBuf,base[k]^);
            end
            else BlockRead(f,base[k]^,SizeOf(BRec));""", s)
save(f, s)

f = 'vpa/vpainit.pas'; s = load(f)
s = litw(f, "BlockRead(f,b.owner,BRecordSize-2); if (base[k]=nil) or Diff(b,base[k]^,SizeOf(BRec)) then",
"""ReadBaseDat(f,b);           {4.1.0}
            if racenr=player then Base11Get(No,k,b.LL[11],b.TT[11]);
            if (base[k]=nil) or Diff(b,base[k]^,SizeOf(BRec)) then""", s)
s = litw(f, "BlockRead(f,b,BRecordSize-2); { owner MUST be = player }", "ReadBaseDat(f,b);   { owner MUST be = player } {4.1.0}", s)
s = litw(f, "TF[0]:=b.fighters; Move(b.TT[1],TF[1],10*2);",
"""TF[0]:=b.fighters;
              Move(b.TT[1],TF[1],10*2);
              Base11Get(Yes,k,b.LL[11],TF[11]); {4.1.0}""", s)
save(f, s)

f = 'vpa/rst_trn.pas'; s = load(f)
s = litw(f, "BlockRead(dat,b,BRecordSize-2); BlockRead(dis,b0,BRecordSize-2);",
            "ReadBaseDat(dat,b);         {4.1.0: BRec is no longer the file layout}\n      ReadBaseDat(dis,b0);", s)
save(f, s)

f = 'vpa/vpaexit.pas'; s = load(f)
s = litw(f, "BlockWrite(f,p^,xISize[xt]-4); Seek(f,fp); isum:=ReadAndSum(f,xISize[xt]);",
"""if xt=Ba then                {4.1.0: BRec is no longer the file layout}
	  begin
	    BaseToDat(base[k]^,BaseDatBuf);
	    BlockWrite(f,BaseDatBuf[3],BRecordSize-4);
	  end
	  else BlockWrite(f,p^,xISize[xt]-4);
	  Seek(f,fp);
	  isum:=ReadAndSum(f,xISize[xt]);""", s)
s = litw(f, "end; CloseData(ctrl1); CloseData(ctrl2); end;",
"""end;
    CloseData(ctrl1);
    CloseData(ctrl2);
    Base11Save;                         {4.1.0}
  end;""", s)
s = litw(f, "else Writeln('Updating VPA database...'); OpenRW(f,dbname,Yes);",
"""else Writeln('Updating VPA database...');
    OpenRW(f,dbname,Yes);
    Seek(f,DBHeadLen-1);                {4.1.0: a version 7 file becomes version 8 with the first save}
    BlockWrite(f,DBVersion,1);""", s)
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = litw(f, "ta : array [1..10] of boolean; {NU-TODU Change, 11 not yet possible?}", "ta              : array [1..11] of boolean;             {4.1.0}", s)
s = lit(f, "for ii := 1 to 10 do begin b0.WW[ii]:=0; b0.LL[ii]:=0; b0.TT[ii]:=0; end;", "for ii := 1 to 10 do begin b0.WW[ii]:=0; b0.LL[ii]:=0; b0.TT[ii]:=0; end;\n    b0.LL[11]:=0; b0.TT[11]:=0; {4.1.0}", s)
s = litw(f, "if ADDON.NU then ii:=IIF(j=bldH,maxH,IIF(j=bldE,9,IIF(j=bldT,10,10))) {11 - not yet possible, DB flaws NU-TODO}",
            "if ADDON.NU then ii:=IIF(j=bldH,maxH,IIF(j=bldE,9,IIF(j=bldT,11,10))) {4.1.0: Quantum launchers}", s)
s = lit(f, "if (lship^.Tl>=1)and(lship^.Tl<=10) then bldN[bldT]:=lship^.Tl", "if (lship^.Tl>=1)and(lship^.Tl<=IIF(ADDON.NU,11,10)) then bldN[bldT]:=lship^.Tl", s, 2)
s = lit(f, "for i:=1 to 10 do lbase^.LL[i]:=0;", "for i:=1 to 11 do lbase^.LL[i]:=0; {4.1.0}", s)
s = lit(f, "for i:=1 to 10 do lbase^.TT[i]:=0;", "for i:=1 to 11 do lbase^.TT[i]:=0;", s)
s = litw(f, "{recycle lunchers} for i:=1 to 10 do", "{recycle lunchers}\n       for i:=1 to 11 do {4.1.0}", s)
s = litw(f, "for i:=1 to 10 do begin inc(tr[i],lbase^.TT[i]);", "for i:=1 to 11 do begin {4.1.0}\n        inc(tr[i],lbase^.TT[i]);", s)
save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "NewMenu; UnLockReservedMemory(MenuSize(MX0+8,208,631,11,Yes));", "NewMenu; UnLockReservedMemory(MenuSize(MX0+8,208,631," + NT + "+1,Yes)); {4.1.0}", s)
s = lit(f, "while (i<=10) and (Torps[i].tech<=lbase^.Tl) do", "while (i<=" + NT + ") and (Torps[i].tech<=lbase^.Tl) do", s)
s = lit(f, "ChooseMenu(MX0+8,208,MX0+8,631,11,cBInfo,Yellow,1,No,Yes,-1);", "ChooseMenu(MX0+8,208,MX0+8,631," + NT + "+1,cBInfo,Yellow,1,No,Yes,-1);", s)
s = litw(f, "for x:=1 to 10 do if lbase^.LL[x]-b.LL[x]>0", "for x:=1 to 11 do {4.1.0}\n      if lbase^.LL[x]-b.LL[x]>0", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = litw(f, "for i:=1 to 10 do if LL[i]<>0 then", "for i:=1 to 11 do {4.1.0}\n        if LL[i]<>0 then", s)
s = litw(f, "for i:=1 to 10 do if TT[i]<>0 then Say(", "for i:=1 to 11 do\n        if TT[i]<>0 then Say(", s)
save(f, s)


# ---- 4.1.1: planets.nu stellar cartography - star clusters, nebulas, black
# holes and debris disks as a map layer of their own (Shift+K, flag "K"),
# info panel on click, a warning line for the own ship, common mistakes,
# and the special rules of planetoids (base cost, no dock, mining, colonists).
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "        LockU   = $3800;        { UFO }\n", "        LockU   = $3800;        { UFO }\n        LockX   = $4800;        { 4.1.1: stellar object (planets.nu), number = place in NuSt }\n", s)
s = lit(f, "function PlanetCanBuildBase(p:pptr) : boolean;\nfunction PlanetMayBuildBase(id:int) : boolean;\n",
"""function PlanetCanBuildBase(p:pptr) : boolean;
function PlanetMayBuildBase(id:int) : boolean;
function  PlanetIdOf (p:pptr) : int;                         {4.1.1: 0 if p is not a planet of the current turn}
function  NuPlanetoid (id:int) : boolean;                    {4.1.1: planets.nu, planet in a debris disk}
function  NuPlanetoidMaxClans (id:int) : long;               {4.1.1: clans a planetoid supports}
procedure PlanetoidBaseCost (p:pptr; var c:TFullPrice);      {4.1.1: mining station instead of a starbase}
""", s)
s = lit(f, "uses    Screen,ExtFeat,VPA3,Building", "uses    NuGame, {4.1.1}\n        Screen,ExtFeat,VPA3,Building", s)
s = lit(f, "function PlanetCanBuildBase(p:pptr) : boolean;\nvar sbc : TFullPrice;\nbegin\n  GetBaseCost(p^.owner, sbc);",
"""function PlanetIdOf (p:pptr) : int;
  var i : int;
  begin
    PlanetIdOf:=0;
    if p=nil then Exit;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if planet[i]=p then begin PlanetIdOf:=i; Exit end;
  end;

function NuPlanetoid (id:int) : boolean;
  begin
    NuPlanetoid:=Addon.NU and (id>=1) and (id<=NuMaxPlan) and (NuDebris[id]>0);
  end;

{ planets.nu client: 0 clans, 500 with a mining station; the hot/cold world
  rules of Fury, Robots, Rebels and Colonies still apply where the planetoid
  has a temperature }
function NuPlanetoidMaxClans (id:int) : long;
  var m : long;
      p : pptr;
  begin
    m:=0;
    if TTurn^.data^.base[id]<>nil then m:=500;
    p:=TTurn^.data^.planet[id];
    if (p<>nil) and (p^.owner>=1) and (p^.owner<=NUM_RACES) and (p^.climate>=0) and (p^.climate<=100) then
    begin                               { climate = 100 - temperature }
      if (Race[p^.owner] in [4,9,10,11]) and (100-p^.climate>80) and (m<60) then m:=60;
      if (Race[p^.owner]=10) and (100-p^.climate<=19) then m:=90000;
    end;
    NuPlanetoidMaxClans:=m;
  end;

procedure PlanetoidBaseCost (p:pptr; var c:TFullPrice);
  begin
    if (not Addon.NU) or (NuDebrisN=0) then Exit;
    if NuPlanetoid(PlanetIdOf(p)) then
    begin
      c.MC:=480; c.Tri:=242; c.Dur:=70; c.Mol:=160; c.Supplies:=0;
    end;
  end;

function PlanetCanBuildBase(p:pptr) : boolean;
var sbc : TFullPrice;
begin
  GetBaseCost(p^.owner, sbc);""", s)
s = lit(f, "GetBaseCost(p^.owner, sbc);", "GetBaseCost(p^.owner, sbc);\n  PlanetoidBaseCost(p, sbc); {4.1.1}", s, 2)
s = lit(f, "l:=Round(long(NTDMm)*mines/100* MinRate[owner]/100*IIF(Nrace=3,2,1)) {different calc NU}",
"""begin
            l:=Round(long(NTDMm)*mines/100* MinRate[owner]/100*IIF(Nrace=3,2,1)); {different calc NU}
            if NuDebrisN>0 then           {4.1.1: a mining station doubles the rate}
            begin
              add:=PlanetIdOf(p);
              if NuPlanetoid(add) then if TTurn^.data^.base[add]<>nil then
                l:=Round(long(NTDMm)*mines/100* MinRate[owner]/100*IIF(Nrace=3,2,1)*2);
            end;
          end""", s)
save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "GetBaseCost(owner, sbc);", "GetBaseCost(owner, sbc);\n      PlanetoidBaseCost(lplan, sbc); {4.1.1}", s, 2)
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "uses    Keyboard,VHLP,SVGA,dos", "uses    NuGame, {4.1.1}\n        Keyboard,VHLP,SVGA,dos", s)
s = litw(f, "OutTextXY(584,8,'N'); if Addon.teleport then begin",
"""OutTextXY(584,8,'N');
    if Addon.NU then begin              {4.1.1: stellar cartography}
      SetColor(IIF(NuShowK,White,DarkGray));
      OutTextXY(576,8,'K');
    end;
    if Addon.teleport then begin""", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "uses Screen, Mouse, StrF, Keyboard, VPA2, INI,dos", "uses NuGame, {4.1.1}\n     Screen, Mouse, StrF, Keyboard, VPA2, INI,dos", s)
s = litw(f, "if not shift then begin lck:=LockP; for i:=1 to NUM_PLANETS do Check(xyplan[i,1],xyplan[i,2]);",
"""if not shift then
      begin
        lck:=LockX;                     {4.1.1: first, so that a star wins over the planet in its core}
        if Addon.NU and NuShowK then
          for i:=1 to NuStN do
            if NuSt[i].kind<>stDebris then  {4.1.10: debris disks further down, with Shift}
              Check(NuSt[i].x,NuSt[i].y)
            else begin                      {4.1.11: a click on the rim of a debris disk picks the disk, like a circle marker}
              dd:=Round(Abs(Sqrt(1.0*Distance2(mx,my,NuSt[i].x,NuSt[i].y))-NuSt[i].r1));
              dd:=dd*dd;
              if dd<nd then begin nd:=dd; nx:=NuSt[i].x; ny:=NuSt[i].y; n:=i or LockX end;
            end;
        lck:=LockP;
        for i:=1 to NUM_PLANETS do Check(xyplan[i,1],xyplan[i,2]);""", s)
s = litw(f, "oneclan,accurate,ion : boolean; end;", "oneclan,accurate,ion : boolean;\n   stellar,planetoid : boolean; {4.1.2}\nend;", s)
s = lit(f, "   ini_add(ini_file_cmistakes,'Base','B-RMT_TMx','',ini_size_boolinv,@CMistakes.rmt_tmx);",
"   ini_add(ini_file_cmistakes,'Planets','P-Planetoid','',ini_size_boolinv,@CMistakes.planetoid); {4.1.2}\n   ini_add(ini_file_cmistakes,'Base','B-RMT_TMx','',ini_size_boolinv,@CMistakes.rmt_tmx);", s)
s = lit(f, "   ini_add(ini_file_cmistakes,'Ships','S-TowWarn','',ini_size_boolinv,@CMistakes.towwarn);",
"   ini_add(ini_file_cmistakes,'Ships','S-Stellar','',ini_size_boolinv,@CMistakes.stellar); {4.1.2}\n   ini_add(ini_file_cmistakes,'Ships','S-TowWarn','',ini_size_boolinv,@CMistakes.towwarn);", s)
s = litw(f, "if ((not CMistakes.lowfuel) and (owner=player) and (warp>0)) then begin",
"""if Addon.NU and (not CMistakes.stellar) and (owner=player) then        {4.1.1: course ends in a star, black hole or debris disk}
                if StellarFatal(s) then begin
                  AddMenuItem('S-Stellar:'+Nstr(i),Red,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              if ((not CMistakes.lowfuel) and (owner=player) and (warp>0)) then begin""", s)
s = litw(f, "if ((not CMistakes.base) and (TTurn^.data^.base[i]=NIL)) and (build=0) then begin",
"""if NuPlanetoid(i) and (not CMistakes.planetoid) and (owner=player) and (when=turn) then   {4.1.1: more clans than a planetoid supports}
                    if colonists>NuPlanetoidMaxClans(i) then begin
                      AddMenuItem('P-Planetoid:'+Nstr(i),IIF(supplies>0,Yellow,Red),No);
                      ids[mline]:=i;
                      inc(mline);
                    end;
                  if ((not CMistakes.base) and (TTurn^.data^.base[i]=NIL)) and (build=0) then begin""", s)
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = lit(f, "if (turn<today) or (ltype<>LockP) or (lplan=nil) {or (lbase=nil)} then Exit;",
"""if (turn<today) or (ltype<>LockP) or (lplan=nil) {or (lbase=nil)} then Exit;
  if NuPlanetoid(lock and LockLo) then Exit; {4.1.1: a mining station has no dock and no tech levels}""", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "procedure DrawWCircle (x,y,r:int);\n", "procedure DrawWCircle (x,y,r:int);\nfunction  StellarWarning (sh:sptr; var fatal:boolean) : string;   {4.1.1}\nfunction  StellarFatal (sh:sptr) : boolean;\n", s, 1) if s.count("procedure DrawWCircle (x,y,r:int);\n")==1 else lit(f, "procedure DrawWCircle (x,y,r:int);\nprocedure", "procedure DrawWCircle (x,y,r:int);\nfunction  StellarWarning (sh:sptr; var fatal:boolean) : string;   {4.1.1}\nfunction  StellarFatal (sh:sptr) : boolean;\nprocedure", s)
s = lit(f, "procedure DrawMap0 (clr:boolean); forward;",
"""{ 4.1.1: planets.nu stellar cartography.
  star cluster: core (yellow, double line) and the reach of its radiation
                (red dash-dot); a neutron star in cyan
  nebula:       a marker in the centre of every circle - click it for the data
  black hole:   core and the bands of the ergosphere as concentric circles
  debris disk:  brown circle around the planetoid that carries the radius }
const NuNebOn : int = 0;                 {4.1.6: nebula whose circle is on the map, 0 = none}

{ 4.1.10: the debris disks become stellar objects (kind stDebris), so that they
  can be clicked like a circle marker (Shift+click, the planetoid in the centre
  keeps the plain click) and show their radius }
procedure NuAddDebris;
  var i,k : int;
  begin
    if NuDebrisAdded or (TTurn=nil) then Exit;
    NuDebrisAdded:=Yes;
    { 4.1.13: 4.1.12 stored the disks as brown radius markers - take them out again }
    if (NuDebrisN>0) and (TEnd<>nil) and (TEnd^.data<>nil) then
      with TEnd^.data^ do
      for i:=1 to nmark do
        if (mark^[i].mtype=mrkRCircle) and (mark^[i].color=Brown) and (mark^[i].bind=0) then
          for k:=1 to NUM_PLANETS do
            if (k<=NuMaxPlan) and (NuDebris[k]>1) and (NuDebris[k]=mark^[i].radius) and
               (xyplan[k,1]=mark^[i].x) and (xyplan[k,2]=mark^[i].y) then
            begin mark^[i].mtype:=mrkNone; DataChg:=Yes; Break end;
    if NuDebrisN>0 then
      with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (i<=NuMaxPlan) and (NuDebris[i]>1) and (NuStN<NuStMax) and (xyplan[i,1]>=0) then
        begin
          Inc(NuStN);
          with NuSt[NuStN] do
          begin
            kind:=stDebris; x:=xyplan[i,1]; y:=xyplan[i,2];
            r1:=NuDebris[i]; r2:=r1; a:=i; b:=0;
            name:='Asteroid field';
          end;
        end;
  end;

procedure DrawStellar (erase:boolean);   {4.1.2: erase = paint everything black}
  var   i,k,xx,yy,r,st : int;
  procedure SC (c:byte);
    begin
      if erase then SetColor(Black) else SetColor(c);
    end;
  begin
    NuAddDebris;
    SetLineStyle(SolidLn,0,NormWidth);
    for i:=1 to NuStN do
    with NuSt[i] do
    begin
      Abs2Scr(x,y,xx,yy);
      case kind of
        stDebris :                      {4.1.10}
          begin
            SC(Brown);
            DrawWCircle(xx,yy,long(r1)*ratio2 div ratio1);
          end;
        stStar :
          begin
            r:=long(r1)*ratio2 div ratio1;
            SC(IIF(NuNeutronStar(i),LightCyan,Yellow));
            DrawWCircle(xx,yy,r);
            if r>3 then DrawWCircle(xx,yy,r-1);
            SC(IIF(NuNeutronStar(i),Cyan,LightRed));
            DashDotWCircle(xx,yy,long(r2)*ratio2 div ratio1);
          end;
        stNebula :
          if (xx>=4) and (xx<=475) and (yy>=4) and (yy<=475) then
          begin
            SC(LightMagenta);
            Line(xx-3,yy,xx,yy-3); Line(xx,yy-3,xx+3,yy);
            Line(xx+3,yy,xx,yy+3); Line(xx,yy+3,xx-3,yy);
            PutPixel(xx,yy,IIF(erase,Black,LightMagenta));
          end;
        stBlackHole :
          begin
            SC(White);
            r:=long(r1)*ratio2 div ratio1;
            DrawWCircle(xx,yy,r);
            if r>3 then DrawWCircle(xx,yy,r-1);
            if long(a)*ratio2 div ratio1>=3 then st:=1 else st:=3;
            k:=st;
            while k<=9 do
            begin
              SC(IIF(k=9,LightGray,DarkGray));
              DrawWCircle(xx,yy,long(r1+k*a)*ratio2 div ratio1);
              Inc(k,st);
            end;
          end;
      end;
    end;
    if erase or (ltype<>LockX) then NuNebOn:=0     {4.1.6: circle of the nebula that is clicked}
    else begin
      i:=lock and LockLo;
      if (i>=1) and (i<=NuStN) and (NuSt[i].kind=stNebula) then NuNebOn:=i else NuNebOn:=0;
    end;
    if NuNebOn>0 then
    begin
      Abs2Scr(NuSt[NuNebOn].x,NuSt[NuNebOn].y,xx,yy);
      SetColor(Magenta);
      DrawWCircle(xx,yy,long(NuSt[NuNebOn].r1)*ratio2 div ratio1);
    end;
  end;

{ 4.1.1: what the course of a ship means near stellar objects.  The rules are
  those of the planets.nu client: a course that comes closer than radius+1 to
  the core of a star or black hole is lethal; so is a debris disk for hulls
  of 200 kt and more and four freighters (not warned for the Evil Empire); in
  the ergosphere the warp must not be higher than the number of the band the
  ship ends in; radiation = Ceil(temp/100*(1-distance/Sqrt(mass))), highest
  value along this turn's way. }
function StellarWarning (sh:sptr; var fatal:boolean) : string;
  const Shielded : array [1..29] of int =
          (6,33,34,35,36,37,38,39,40,41,68,93,1068,1093,1033,1006,2006,3033,2033,1041,
           1039,107,120,1034,1038,2038,1058,2048,2034);
  var   x2,y2,ex,ey,i,k,band,rad,h,mis : long;
        d,spd,dd                       : double;
        big,hyp,chun                   : boolean;
        px,py,code,tgt                 : long;
        fcs                            : string[3];
  begin
    StellarWarning:=''; fatal:=No;
    if (not Addon.NU) or (sh=nil) or ((NuStN=0) and (NuDebrisN=0)) then Exit;
    if (sh^.hull<1) or (sh^.x<0) then Exit;
    x2:=sh^.x; y2:=sh^.y;
    if sh^.warp>0 then begin x2:=sh^.x+sh^.wx; y2:=sh^.y+sh^.wy end;
    h:=NuHullOf(sh^.hull);
    mis:=sh^.mission; if mis>=900 then Dec(mis,900);
    fcs:=sh^.fcode;
    { 4.1.7: hyperjump - the way is the jump itself: to the waypoint if it is
      340..360 LY away, else 350 LY in its direction }
    d:=Sqrt(Sqr(1.0*sh^.wx)+Sqr(1.0*sh^.wy));
    hyp:=HyperDrive and IsShipFunc(sh^,hfHyperDrive) and (fcs='HYP') and (sh^.warp>0) and (d>0);
    if hyp and ((d<340) or (d>360)) then
    begin
      x2:=sh^.x+Round(sh^.wx*350.0/d);
      y2:=sh^.y+Round(sh^.wy*350.0/d);
    end;
    { 4.1.7: chunnel - a ship with the device, warp 0 and the number of the
      target ship as friendly code.  A chunnel through the core of a black
      hole is lethal (through a star cluster it is safe). }
    chun:=No;
    if (not hyp) and (sh^.warp=0) and IsShipFunc(sh^,hfChunneling) then
    begin
      while (Length(fcs)>0) and (fcs[Length(fcs)]=' ') do Delete(fcs,Length(fcs),1);
      Val(fcs,tgt,code);
      if (fcs<>'') and (code=0) and (tgt>=1) and (tgt<=NUM_SHIPS) then
        if TTurn^.data^.ship[tgt]<>nil then
          if TTurn^.data^.ship[tgt]^.x>=0 then
          begin
            chun:=Yes;
            x2:=TTurn^.data^.ship[tgt]^.x; y2:=TTurn^.data^.ship[tgt]^.y;
          end;
    end;
    k:=NuCoreOnCourse(sh^.x,sh^.y,x2,y2);
    if chun then
    begin
      k:=0;
      for i:=1 to NuStN do
        if NuSt[i].kind=stBlackHole then
          if NuSegDist(NuSt[i].x,NuSt[i].y,sh^.x,sh^.y,x2,y2)<=NuSt[i].r1+1 then k:=i;
    end;
    if k>0 then
    begin
      fatal:=Yes;
      if NuSt[k].kind=stStar then StellarWarning:='STAR CORE: LOST'
                             else StellarWarning:='BLACK HOLE: LOST';
      if hyp then
        if NuSt[k].kind=stStar then StellarWarning:='HYP->STAR: LOST'
                               else StellarWarning:='HYP->BH: LOST';
      if chun then StellarWarning:='CHUNNEL->BH: LOST';
      Exit;
    end;
    if chun then Exit;
    big:=(Hulls[sh^.hull].mass>=200) or (h=14) or (h=17) or (h=18) or (h=109);
    if big and (NuDebrisN>0) and (sh^.owner>=1) and (sh^.owner<=NUM_RACES) then
    if Race[sh^.owner]<>8 then
      with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (i<=NuMaxPlan) and (NuDebris[i]>1) then
          if NuSegDist(xyplan[i,1],xyplan[i,2],sh^.x,sh^.y,x2,y2)<=NuDebris[i]+1 then
          begin
            fatal:=Yes;
            StellarWarning:='DEBRIS DISK: LOST';
            Exit;
          end;
    { where the ship is after this turn }
    spd:=Sqr(1.0*sh^.warp);
    if NuHullGravitonic(sh^.hull) then spd:=2*spd;
    d:=Sqrt(Sqr(1.0*sh^.wx)+Sqr(1.0*sh^.wy));
    if (sh^.warp<=0) or (d=0) then begin ex:=sh^.x; ey:=sh^.y end
    else if d<=spd then begin ex:=x2; ey:=y2 end
    else begin ex:=sh^.x+Round(sh^.wx*spd/d); ey:=sh^.y+Round(sh^.wy*spd/d) end;
    if hyp then begin ex:=x2; ey:=y2 end;
    band:=NuBlackHoleBand(ex,ey);
    if hyp then
    begin                               { 4.1.7: the ergosphere bends a jump - where it ends is not known }
      band:=-1;
      for i:=1 to NuStN do
        if NuSt[i].kind=stBlackHole then
          if NuSegDist(NuSt[i].x,NuSt[i].y,sh^.x,sh^.y,x2,y2)<=NuSt[i].r2 then
            begin StellarWarning:='HYP bent by BH'; Exit end;
    end
    else if (sh^.warp>0) and (d>0) and (spd>0) then
    begin                               { 4.1.7, as the client: the end point of every turn on the way }
      dd:=spd; k:=0;
      repeat
        if dd>=d then begin px:=x2; py:=y2 end
        else begin px:=sh^.x+Round(sh^.wx*dd/d); py:=sh^.y+Round(sh^.wy*dd/d) end;
        i:=NuBlackHoleBand(px,py);
        if (i>=0) and (sh^.warp>i) then
        begin
          fatal:=Yes;
          StellarWarning:='BH BAND '+NStr0(i)+': WARP>'+NStr0(i);
          Exit;
        end;
        Inc(k);
        if dd>=d then Break;
        dd:=dd+spd;
      until k>=40;
    end;
    rad:=NuRadiationSeg(sh^.x,sh^.y,ex,ey);
    if rad>0 then
    begin
      if (sh^.owner>=1) and (sh^.owner<=NUM_RACES) then if Race[sh^.owner]=9 then rad:=0;
      for i:=1 to 29 do if h=Shielded[i] then rad:=0;
      if (mis=10) or ((mis=9) and (Race[sh^.owner]=3)) then
        if (h=29) or (h=31) then rad:=Round(rad/3) else rad:=Round(rad/2);
      if rad>0 then begin StellarWarning:='Radiation: -'+NStr0(rad); Exit end;
    end;
    if band>0 then begin StellarWarning:='BH band '+NStr0(band)+': warp<='+NStr0(band); Exit end;
    if mis=3 then                       { Lay Mines }
    begin
      for i:=1 to NuStN do              { 4.1.7: mine fields drift towards a black hole }
        if NuSt[i].kind=stBlackHole then
          if Sqrt(Sqr(1.0*ex-NuSt[i].x)+Sqr(1.0*ey-NuSt[i].y))<=NuSt[i].r2+50 then
            begin StellarWarning:='BH near: mines drift'; Exit end;
      for i:=1 to NuStN do
        if NuSt[i].kind=stStar then
          if Sqrt(Sqr(1.0*ex-NuSt[i].x)+Sqr(1.0*ey-NuSt[i].y))<=NuSt[i].r1+10 then
            begin StellarWarning:='Star <10LY: no mines'; Exit end;
      if NuDebrisN>0 then
        with TTurn^.data^ do
        for i:=1 to NUM_PLANETS do
          if (i<=NuMaxPlan) and (NuDebris[i]>1) then
            if Sqrt(Sqr(1.0*ex-xyplan[i,1])+Sqr(1.0*ey-xyplan[i,2]))<=NuDebris[i] then
              begin StellarWarning:='In debris: no mines'; Exit end;
    end;
    k:=NuNebulaIntensity(ex,ey);
    if k>0 then
    begin
      if mis=10 then StellarWarning:='Nebula: cloak fails'
                else StellarWarning:='Nebula: seen <'+NStr0(NuNebulaVisibility(k))+'LY';
    end;
  end;

function StellarFatal (sh:sptr) : boolean;
  var f : boolean;
  begin
    if StellarWarning(sh,f)='' then ;
    StellarFatal:=f;
  end;

procedure DrawMap0 (clr:boolean); forward;""", s)
s = litw(f, """SetColor(IIF(showU,color,Black));
            DrawWCircle(xx,yy,long(radius)*ratio2 div ratio1);
          end;
      end;""",
"""SetColor(IIF(showU,color,Black));
            DrawWCircle(xx,yy,long(radius)*ratio2 div ratio1);
          end;
      end;
      if Addon.NU and NuShowK then DrawStellar(No); {4.1.1}""", s)
s = lit(f, "{_m}    ord('M'): begin showM:=not showM; WriteShows; MouseMove; DrawMap(No) end;",
"""{_k}    ord('K'): if Addon.NU then     {4.1.1; 4.1.2: erase the layer itself, drop a stellar lock}
                  begin
                    NuShowK:=not NuShowK;
                    if not NuShowK then
                    begin
                      SetViewPort(0,0,479,479,ClipOn);     {4.1.5: only inside the map}
                      DrawStellar(Yes);
                      SetViewPort(0,0,639,479,ClipOn);
                      if ltype=LockX then begin lock:=0; ltype:=0; ClearInfo end;
                    end;
                    WriteShows; MouseMove; DrawMap(Yes);
                  end;
{_m}    ord('M'): begin showM:=not showM; WriteShows; MouseMove; DrawMap(No) end;""", s)
s = litw(f, "if (otype=LockU) and (ufo[nn]<>nil) then with ufo[nn]^ do begin lx:=x; ly:=y; end else",
"""if (otype=LockU) and (ufo[nn]<>nil) then
    with ufo[nn]^ do
    begin
      lx:=x; ly:=y;
    end else
    if (otype=LockX) and (nn>=1) and (nn<=NuStN) then   {4.1.1}
    begin
      lx:=NuSt[nn].x; ly:=NuSt[nn].y;
    end else""", s)
s = lit(f, "        LockU   :       UFOInfo;\n", "        LockU   :       UFOInfo;\n        LockX   :       StellarInfo; {4.1.1}\n", s)
s = lit(f, "procedure UFOInfo;\n  var   u       : uptr;",
"""{ 4.1.1: info panel of a stellar object }
procedure StellarInfo;
  var   n,y0,k,v,xx,yy : int;
  procedure L (c:byte; const t:string);
    begin
      SetColor(c);
      OutTextXY(MX0,y0,t);
      Inc(y0,8);
    end;
  begin
    ClearInfo;
    if ltype<>LockX then Exit;
    n:=lock and LockLo;
    if (n<1) or (n>NuStN) then Exit;
    y0:=72;
    with NuSt[n] do
    begin
      L(White,name);
      case kind of
        stStar :
          begin
            if NuNeutronStar(n) then L(LightGray,'Neutron star cluster') else L(LightGray,'Star cluster');
            Inc(y0,8);
            L(cUInfo,'Center:('+NStr0(x)+','+NStr0(y)+')');
            L(cUInfo,'Core   : '+NStr0(r1)+' LY');
            L(cUInfo,'Halo   : '+NStr0(r2)+' LY');
            L(cUInfo,'Temp   : '+NStr0(b));
            L(cUInfo,'Mass   : '+NStr0(a));
            Inc(y0,8);
            if not NuNeutronStar(n) then
            begin
              if a>0 then k:=Trunc(b/100*(1-r1/Sqrt(a)))+1 else k:=0;
              L(Yellow,'Radiation at core:');
              L(Yellow,' up to '+NStr0(k));
              L(LightGray,'kills crew+clans');
              L(LightGray,'(cloaked: half)');
              Inc(y0,8);
            end;
            L(LightRed,'Core: ship is lost');
            L(LightGray,'No mines <10 LY');
          end;
        stNebula :
          begin
            L(LightGray,'Nebula');
            Inc(y0,8);
            L(cUInfo,'Center:('+NStr0(x)+','+NStr0(y)+')');
            L(cUInfo,'Radius   : '+NStr0(r1)+' LY');
            L(cUInfo,'Intensity: '+NStr0(a));
            L(cUInfo,'Gas      : '+NStr0(b));
            Inc(y0,8);
            k:=NuNebulaIntensity(x,y);
            v:=NuNebulaVisibility(k);
            L(Yellow,'In the centre:');
            L(Yellow,' density '+NStr0(k));
            L(Yellow,' seen within '+NStr0(v)+' LY');
            Inc(y0,8);
            L(LightGray,'Cloak fails');
            L(LightGray,' (not adv. cloak)');
            L(LightGray,'Mines decay 3x');
            L(LightGray,'No ramscoop');
          end;
        stBlackHole :
          begin
            L(LightGray,'Black hole');
            Inc(y0,8);
            L(cUInfo,'Center:('+NStr0(x)+','+NStr0(y)+')');
            L(cUInfo,'Core   : '+NStr0(r1)+' LY');
            L(cUInfo,'9 bands: '+NStr0(a)+' LY each');
            L(cUInfo,'Outer  : '+NStr0(r2)+' LY');
            Inc(y0,8);
            L(LightRed,'Core: ship is lost');
            L(Yellow,'Max warp at turn');
            L(Yellow,'end (LY to centre)');
            Inc(y0,8);
            for k:=1 to 9 do            {4.1.10}
              L(LightGray,'Warp '+NStr0(k)+' to '+NStr0(r1+k*a)+' LY');
            L(LightGray,'faster = lost');
          end;
        stDebris :                      {4.1.10}
          begin
            L(cUInfo,'Radius: '+NStr0(r1)+' LY');      {4.1.13: short form}
            if (a>=1) and (a<=NUM_PLANETS) then L(cUInfo,'around planet '+NStr0(a));
            Inc(y0,8);
            L(LightRed,'Hulls >=200 kt and');
            L(LightRed,'big freighters die');
            L(LightGray,'No mine fields');
            L(LightGray,'No warp wells');
            L(LightGray,'No growth');
          end;
      end;
      { 4.1.6: the extent of a clicked nebula circle is part of the map layer
        (DrawStellar); MouseLtPress redraws the map when it changes }
    end;
  end;

procedure UFOInfo;
  var   u       : uptr;""", s)
s = lit(f, "      if ADDON.NU and (turn=today) then WebSweepLine(number,CY0+96); {4.0.28}",
"""      if ADDON.NU and (turn=today) then WebSweepLine(number,CY0+96); {4.0.28}
      if ADDON.NU and (turn=today) and (owner=player) then      {4.1.1}
      begin
        stw:=StellarWarning(TTurn^.data^.ship[number],stf);
        if stw<>'' then
        begin
          Clear(MX0,CY0+96,639,CY0+103);        { same line as the web sweep forecast: the hazard wins }
          SetColor(IIF(stf,LightRed,Yellow));
          OutTextXY(MX0,CY0+96,stw);
        end;
      end;""", s)
s = lit(f, "procedure ShipInfo;\n  var   s       : string[18];", "procedure ShipInfo;\n  var   stw     : string[24]; {4.1.1}\n        stf     : boolean;\n        s       : string[18];", s)
save(f, s)


# ---- 4.1.2: say so when VPA64NU.INI is too old for the star map
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "    if ADDON.NU then NuLoad(addir+'VPA64NU.INI'); {4.0a12}",
"""    if ADDON.NU then NuLoad(addir+'VPA64NU.INI'); {4.0a12}
    if ADDON.NU and NuInfo and not NuHasStellar then {4.1.2}
      Writeln('planets.nu: VPA64NU.INI has no star map yet (needs c2nu.pl 0.4.15+): fetch again or run "c2nu.pl nuini"');""", s)
save(f, s)

# ---- 4.1.3: simulator - the bonus mass against carriers starts at 140 kt on
# planets.nu (client: rightObj.Mass >= 140), THost keeps "more than 140"
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "(alw_rnd>=400) and (d.shpw[Right]>140) and (v[Left].bays>0) then",
           "(alw_rnd>=400) and ((d.shpw[Right]>140) or (Addon.NU and (d.shpw[Right]=140))) and (v[Left].bays>0) then {4.1.3}", s)
save(f, s)


# ---- 4.1.4: planets.nu - planetoids (planets in a debris disk) have no warp
# well: none is drawn, a course is not pulled to them, and the warnings that
# look at warp wells leave them out.
f = 'vpa/vpa2.pas'; s = load(f)
s = litw(f, "if (xyplan[i,1]<>-1) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then DrawGravityWellEnv(xx,yy);",
            "if (xyplan[i,1]<>-1) and (not NuPlanetoid(i)) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then {4.1.4}\n            DrawGravityWellEnv(xx,yy);", s)
s = litw(f, "if (xyplan[i,1]<>-1) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then DrawGravityWell(xx,yy);",
            "if (xyplan[i,1]<>-1) and (not NuPlanetoid(i)) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then\n            DrawGravityWell(xx,yy);", s)
s = lit(f, "if (turn<>today) or (distlock=0) or (not Gravity) or (ltype<>LockP) then Exit;",
           "if (turn<>today) or (distlock=0) or (not Gravity) or (ltype<>LockP) then Exit;\n    if NuPlanetoid(lock and LockLo) then Exit; {4.1.4}", s)
save(f, s)

f = 'vpa/vpadata.pas'; s = load(f)
s = litw(f, """gr2:=GravityRange*GravityRange;
          if (RoundWells and (Distance2(x,y,xx,yy)<=gr2)) or
             ((not RoundWells) and (Abs(x-xx)<=GravityRange) and (Abs(y-yy)<=GravityRange)) then""",
"""gr2:=GravityRange*GravityRange;
          if (not NuPlanetoid(k)) and    {4.1.4}
             ((RoundWells and (Distance2(x,y,xx,yy)<=gr2)) or
             ((not RoundWells) and (Abs(x-xx)<=GravityRange) and (Abs(y-yy)<=GravityRange))) then""", s)
s = lit(f, "  InGravityWell:=((RoundWells and", "  InGravityWell:=((x=xx) and (y=yy)) or (not NuPlanetoid(pid)) and ((RoundWells and {4.1.4}", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "(pn<>0) and (warp>1)", "(pn<>0) and (not NuPlanetoid(pn)) and (warp>1)", s)
save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "(pn<>0) and (warp>1)", "(pn<>0) and (not NuPlanetoid(pn)) and (warp>1)", s)
save(f, s)


# ---- 4.1.5: the map scrolls at the right edge only while the pointer is no
# more than 62 map pixels (about 100 on the enlarged window) beyond the border.
# Further right, over the info panel, it stops - the DOS mouse could not leave
# the map at all, on Windows the pointer has to get out without scrolling.
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "((MouseX<8) or (MouseX>471) or (MouseY<14) or (MouseY>465)) then {4.0a7: top/bottom were 8 and 2 pixels}",
           "((MouseX<8) or ((MouseX>471) and (MouseRawX<=541)) or (MouseY<14) or (MouseY>465)) and (MouseRawX<=541) then {4.0a7: top/bottom were 8 and 2 pixels; 4.1.5: not over the info panel}", s)
save(f, s)


# ---- 4.1.6: the circle of a clicked nebula goes away when something else is
# clicked (it stayed until the next zoom)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "    if ltype<>LockS then lship:=nil;\n    if ltype<>LockP then lplan:=nil;\n    CenterMap(lx,ly,No);",
"""    if ltype<>LockS then lship:=nil;
    if ltype<>LockP then lplan:=nil;
    if Addon.NU and NuShowK then        {4.1.6}
    begin
      mx:=0;
      if (ltype=LockX) and (lock and LockLo>=1) and (lock and LockLo<=NuStN) then
        if NuSt[lock and LockLo].kind=stNebula then mx:=lock and LockLo;
      if mx<>NuNebOn then DrawMap(Yes);
    end;
    CenterMap(lx,ly,No);""", s)
save(f, s)


# ---- 4.1.8: planets.nu - what the pointer is over, as the web client shows it
# when hovering: band of a black hole, radiation of a star cluster, asteroid
# field, visibility inside a nebula.  One line in the head box under "turn".
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "procedure WriteCoord;\n  var   sx,sy   : string[4];\n  begin",
"""const NuHoverLast : string[20] = '';

{ 4.1.8 }
function NuHoverText (x,y:int) : string;
  var   i,k,rad,vis : long;
        t           : string[20];
  begin
    NuHoverText:='';
    for i:=1 to NuStN do
      if NuSt[i].kind=stStar then
        if Sqrt(Sqr(1.0*x-NuSt[i].x)+Sqr(1.0*y-NuSt[i].y))<=NuSt[i].r1 then
          begin NuHoverText:='Star core'; Exit end;
    k:=NuBlackHoleBand(x,y);
    if k=0 then begin NuHoverText:='Black hole core'; Exit end;
    if k>0 then begin NuHoverText:='BH band '+NStr0(k)+' warp<='+NStr0(k); Exit end;
    t:='';
    rad:=NuRadiationAt(x,y);
    if rad>0 then t:='Rad '+NStr0(rad);
    if NuDebrisN>0 then
      with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (i<=NuMaxPlan) and (NuDebris[i]>1) then
          if Sqrt(Sqr(1.0*x-xyplan[i,1])+Sqr(1.0*y-xyplan[i,2]))<=NuDebris[i] then
          begin
            Break;                      {4.1.13: no hover text for the debris disk, the circle shows it}
          end;
    k:=NuNebulaIntensity(x,y);
    if k>0 then
    begin
      vis:=NuNebulaVisibility(k);
      if t='' then t:='Nebula vis '+NStr0(vis)+' LY'
      else if Length(t)<=9 then t:=t+' Neb '+NStr0(vis)+'LY';
    end;
    NuHoverText:=t;
  end;

procedure WriteCoord;
  var   sx,sy   : string[4];
        hx,hy   : int;
        ht      : string[20];
  begin
    if Addon.NU and (TTurn<>nil) then    {4.1.8}
    begin
      ht:='';
      if NuShowK and ((NuStN>0) or (NuDebrisN>0)) and (MouseX>=0) and (MouseX<=479) then
      begin
        Scr2Abs(MouseX,MouseY,hx,hy);
        ht:=NuHoverText(hx,hy);
      end;
      if ht<>NuHoverLast then
      begin
        Clear(MX0,49,639,57); {4.1.13: clear of the separator line below}
        SetColor(Yellow);
        OutTextXY(MX0,50,ht);
        NuHoverLast:=ht;
      end;
    end;""", s)
save(f, s)


# ---- 4.1.9: planets.nu formulas from "Taxes, Happiness and Growth - Details"
# (planets.nu/#/howtoplay/taxes-details) and the vgaplanets.ca calculator:
#  - natives: +5 happiness on a planet in a nebula with less than 50 LY visibility
#  - colonists above the maximum: Round(supplies/4) clans are fed, of the rest
#    Ceil(excess/10) die, 1 + excess div 400 supplies are eaten
#  - planetoids: no growth, maximum 0 clans (500 with a mining station)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "                     +IIF(Nrace=4,10,0); (*Dacian*)\n",
"""                     +IIF(Nrace=4,10,0); (*Dacian*)
            if Addon.NU and (NuStN>0) then          {4.1.9: nebula bonus}
              with TTurn^.data^ do
                if (id>=1) and (id<=NUM_PLANETS) and (xyplan[id,1]>=0) then
                  if NuNebulaIntensity(xyplan[id,1],xyplan[id,2])>0 then
                    if NuNebulaVisibility(NuNebulaIntensity(xyplan[id,1],xyplan[id,2]))<50 then Inc(i,5);
""", s)
save(f, s)

f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "      {normal growth and death rate}\n      if (temp>=15) and (temp<=84) then begin\n",
"""      {4.1.9: planets.nu - planetoids and the overpopulation rule of planets.nu}
      if Addon.NU and (num>0) and NuPlanetoid(num) then limit:=NuPlanetoidMaxClans(num);
      if Addon.NU and ((current>limit) or ((num>0) and NuPlanetoid(num))) then
      begin
        if current>limit then
        begin
          suppl:=supplies+SupplyProduction(p);
          tmp:=Round(suppl/4);                    { clans fed by supplies }
          if current>limit+tmp then
          begin
            supplEaten:=1+(current-limit-tmp) div 400;
            if supplEaten>suppl then supplEaten:=suppl;
            current:=current-((current-limit-tmp+9) div 10);
          end;
        end;
      end else
      {normal growth and death rate}
      if (temp>=15) and (temp<=84) then begin
""", s)
save(f, s)


# ---- 4.1.10: Shift+click picks the debris disk whose centre is nearest (it
# wins over the planetoid in its centre); a plain click keeps the planetoid
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "      lck:=LockA;\n",
"""      if Addon.NU and NuShowK and ((KbdFlags and KbdShft)<>0) then   {4.1.10}
        for i:=1 to NuStN do
          if NuSt[i].kind=stDebris then
          begin
            dd:=Distance2(mx,my,NuSt[i].x,NuSt[i].y);
            if dd<=nd then begin nd:=dd; nx:=NuSt[i].x; ny:=NuSt[i].y; n:=i or LockX end;
          end;
      lck:=LockA;
""", s)
save(f, s)


# ---- 4.1.11: planets.nu - the Quantum line (type 11) is shown in the build
# screen and in "buy torpedoes" only where it can be built: Federation with
# the setting quantumtorpedos, or a base that has some in stock
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "function  NuPlanetoid (id:int) : boolean;", "function  NuQuantumShown (b:bptr) : boolean;                 {4.1.11}\nfunction  NuAdvOn (n:int) : boolean;                           {4.1.11: planets.nu advantage active for the player}\nfunction  NuPlanetoid (id:int) : boolean;", s)
s = lit(f, "function NuPlanetoid (id:int) : boolean;\n  begin",
"""function NuAdvOn (n:int) : boolean;
  begin
    NuAdvOn:=Addon.NU and (n>=0) and (n<=255) and NuAdv[n];
  end;

function NuQuantumShown (b:bptr) : boolean;
  begin
    NuQuantumShown:=No;
    if not Addon.NU then Exit;
    if (Race[player]=1) and (NuSetOn('quantumtorpedos') or not NuInfo) then NuQuantumShown:=Yes   { without VPA64NU.INI: assume yes }
    else if b<>nil then NuQuantumShown:=(b^.LL[11]>0) or (b^.TT[11]>0);
  end;

function NuPlanetoid (id:int) : boolean;
  begin""", s)
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = lit(f, "if (n=11) and (not ADDON.NU) then break;", "if (n=11) and (not NuQuantumShown(lbase)) then break; {4.1.11}", s)
s = lit(f, "if (i=11) and (not ADDON.NU) then break;", "if (i=11) and (not NuQuantumShown(lbase)) then break; {4.1.11}", s, 2)
s = lit(f, "IIF(j=bldT,11,10))) {4.1.0: Quantum launchers}", "IIF(j=bldT,IIF(NuQuantumShown(lbase),11,10),10))) {4.1.0: Quantum launchers; 4.1.11}", s)
save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "NewMenu; UnLockReservedMemory(MenuSize(MX0+8,208,631," + NT + "+1,Yes)); {4.1.0}", "NewMenu; UnLockReservedMemory(MenuSize(MX0+8,208,631,IIF(NuQuantumShown(lbase),12,11),Yes)); {4.1.0, 4.1.11}", s)
s = lit(f, "while (i<=" + NT + ") and (Torps[i].tech<=lbase^.Tl) do", "while (i<=IIF(NuQuantumShown(lbase),11,10)) and (Torps[i].tech<=lbase^.Tl) do", s)
s = lit(f, "ChooseMenu(MX0+8,208,MX0+8,631," + NT + "+1,cBInfo,Yellow,1,No,Yes,-1);", "ChooseMenu(MX0+8,208,MX0+8,631,IIF(NuQuantumShown(lbase),12,11),cBInfo,Yellow,1,No,Yes,-1);", s)
save(f, s)


# ---- 4.1.11: planets.nu formulas, second part
#  - amorphous natives eat 100 - new happiness clans, at least 5 (THost: 95 -)
#  - Crystals with the advantage Improved Desert Habitation (47): growth with
#    temp*temp/4000 instead of temp/100
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "        tmp := 95 - (Nstat+NstatCh);", "        tmp := IIF(Addon.NU,100,95) - (Nstat+NstatCh); {4.1.11}", s)
s = lit(f, "            g:=(temp/100) * (current/20) * (5/(Ctax+5));",
"""            g:=(temp/100) * (current/20) * (5/(Ctax+5));
            if NuAdvOn(47) then g:=(temp*(temp/4000)) * (current/20) * (5/(Ctax+5)); {4.1.11}""", s, 2)
save(f, s)


# ---- 4.1.13: build screen - the line below the torpedo column runs to the
# right edge when there is no Quantum line
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "if ADDON.NU then Line(EX*8-9,(PY+12)*16+7,TX*8-9,(PY+12)*16+7)", "if NuQuantumShown(lbase) then Line(EX*8-9,(PY+12)*16+7,TX*8-9,(PY+12)*16+7)", s)
s = lit(f, "if ADDON.NU then Clear(TX*8,(PY+2)*16,(TX+11)*8-1,(PY+13)*16-1)", "if NuQuantumShown(lbase) then Clear(TX*8,(PY+2)*16,(TX+11)*8-1,(PY+13)*16-1)", s)
save(f, s)


# =====================================================================
# 4.1.14: planets.nu - radiation in "common mistakes", radiation shielded
# starbases and mining stations (cost, limits), wormholes from VPA64NU.INI
# (c2nu 0.4.17), mission "Enter Wormhole" checked
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.13';", "Version = '4.1.14';", s)
s = lit(f, "procedure PlanetoidBaseCost (p:pptr; var c:TFullPrice);      {4.1.1: mining station instead of a starbase}\n",
"""procedure PlanetoidBaseCost (p:pptr; var c:TFullPrice);      {4.1.1: mining station instead of a starbase}
function  NuBaseTypeOf (pid:int) : int;                      {4.1.14: 0 normal, 1 radiation shielded, 2 mining station, 3 command center}
function  NuMaxBaseDef (pid,owner:int) : int;                {4.1.14}
function  NuMaxBaseFig (pid,owner:int) : int;
function  BaseIdOf (b:bptr) : int;
""", s)
s = lit(f, """procedure PlanetoidBaseCost (p:pptr; var c:TFullPrice);
  begin
    if (not Addon.NU) or (NuDebrisN=0) then Exit;
    if NuPlanetoid(PlanetIdOf(p)) then
    begin
      c.MC:=480; c.Tri:=242; c.Dur:=70; c.Mol:=160; c.Supplies:=0;
    end;
  end;
""", """{ 4.1.14: the kind of the starbase of a planet. c2nu 0.4.17 tells it for the
  bases that exist; for a base that is not built yet it follows from the place:
  a planetoid gets a mining station, a planet inside the radiation of a star
  cluster a radiation shielded base (not for the Robots, they are immune). }
function NuBaseTypeOf (pid:int) : int;
  begin
    NuBaseTypeOf:=0;
    if (not Addon.NU) or (pid<1) or (pid>NUM_PLANETS) or (pid>NuMaxPlan) then Exit;
    with TTurn^.data^ do
    begin
      if (NuBaseType[pid]>=0) and (base[pid]<>nil) then begin NuBaseTypeOf:=NuBaseType[pid]; Exit end;
      if NuPlanetoid(pid) then begin NuBaseTypeOf:=2; Exit end;
      if (planet[pid]<>nil) and (NuStN>0) then
        if (planet[pid]^.owner>=1) and (planet[pid]^.owner<=NUM_RACES) then
          if (Race[planet[pid]^.owner]<>9) and (NuRadiationAt(xyplan[pid,1],xyplan[pid,2])>0) then NuBaseTypeOf:=1;
    end;
  end;

function NuMaxBaseDef (pid,owner:int) : int;
  begin
    case NuBaseTypeOf(pid) of
      1 : NuMaxBaseDef:=250;
      2 : NuMaxBaseDef:=50;
      3 : NuMaxBaseDef:=300;
      else NuMaxBaseDef:=GetMaxDefenseOnBase(owner);
    end;
  end;

function NuMaxBaseFig (pid,owner:int) : int;
  begin
    case NuBaseTypeOf(pid) of
      1 : NuMaxBaseFig:=80;
      2 : NuMaxBaseFig:=20;
      3 : NuMaxBaseFig:=120;
      else NuMaxBaseFig:=GetMaxFightersOnBase(owner);
    end;
  end;

function BaseIdOf (b:bptr) : int;
  var i : int;
  begin
    BaseIdOf:=0;
    if b=nil then Exit;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if base[i]=b then begin BaseIdOf:=i; Exit end;
  end;

procedure PlanetoidBaseCost (p:pptr; var c:TFullPrice);
  begin
    if not Addon.NU then Exit;
    case NuBaseTypeOf(PlanetIdOf(p)) of
      2 : begin c.MC:=480; c.Tri:=242; c.Dur:=70; c.Mol:=160; c.Supplies:=0 end;
      1 : begin c.MC:=1100; c.Tri:=582; c.Dur:=145; c.Mol:=380; c.Supplies:=0 end;   {4.1.14: radiation shielded}
    end;
  end;
""", s)
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = lit(f, "GetMaxDefenseOnBase(lbase^.owner)", "NuMaxBaseDef(PlanetIdOf(lplan),lbase^.owner)", s)
s = lit(f, "GetMaxFightersOnBase(owner)", "NuMaxBaseFig(PlanetIdOf(lplan),owner)", s, 2)
save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "GetMaxDefenseOnBase(lplan^.owner)", "NuMaxBaseDef(PlanetIdOf(lplan),lplan^.owner)", s, 3)
s = lit(f, "GetMaxFightersOnBase(lbase^.owner)", "NuMaxBaseFig(BaseIdOf(lbase),lbase^.owner)", s)
s = lit(f, "GetMaxFightersOnBase(b^.owner)", "NuMaxBaseFig(pn,b^.owner)", s)
save(f, s)

# ---- radiation, wormholes: vpa2
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "function  StellarFatal (sh:sptr) : boolean;\n",
"""function  StellarFatal (sh:sptr) : boolean;
function  StellarRadiation (sh:sptr) : long;     {4.1.14: crew and clans the radiation of star clusters kills on the course}
function  StellarNoMines (sh:sptr) : boolean;    {4.1.14: lays mines where none can lie}
function  WormCheck (sh:sptr; var k:int) : int;  {4.1.14: 0 no wormhole mission, 1 fine, 2 no entry at the destination, 3 unstable}
""", s)
s = lit(f, "function StellarWarning (sh:sptr; var fatal:boolean) : string;\n  const Shielded",
"""{ 4.1.14: the radiation a ship takes, as getPathRadiation and radiationEffect
  of the planets.nu client: every turn of the course counts, a towed ship goes
  the way of its tug, a ship that stays at an own planet with a radiation
  shielded starbase is safe, a chunnel is safe. }
function StellarRadiation (sh:sptr) : long;
  const Shielded : array [1..29] of int =
          (6,33,34,35,36,37,38,39,40,41,68,93,1068,1093,1033,1006,2006,3033,2033,1041,
           1039,107,120,1034,1038,2038,1058,2048,2034);
  var   mv           : sptr;
        i,id,h,mis   : long;
        rad,x2,y2    : long;
        d,spd        : double;
        code,tgt     : long;
        fcs          : string[3];
  begin
    StellarRadiation:=0;
    if (not Addon.NU) or (sh=nil) or (NuStN=0) then Exit;
    if (sh^.hull<1) or (sh^.x<0) then Exit;
    if (sh^.owner>=1) and (sh^.owner<=NUM_RACES) then if Race[sh^.owner]=9 then Exit;
    h:=NuHullOf(sh^.hull);
    for i:=1 to 29 do if h=Shielded[i] then Exit;
    mis:=sh^.mission; if mis>=900 then Dec(mis,900);
    mv:=sh; id:=0;
    with TTurn^.data^ do
    begin
      for i:=1 to NUM_SHIPS do if ship[i]=sh then begin id:=i; Break end;
      if id>0 then
        for i:=1 to NUM_SHIPS do
          if (ship[i]<>nil) and (i<>id) then
            if (ship[i]^.mission mod 900=7) and (ship[i]^.tow_ship=id) and
               (ship[i]^.x=sh^.x) and (ship[i]^.y=sh^.y) and (ship[i]^.warp>0) then begin mv:=ship[i]; Break end;
    end;
    if (mv=sh) and (sh^.warp=0) and IsShipFunc(sh^,hfChunneling) then
    begin                                       { a chunnel is safe }
      fcs:=sh^.fcode;
      while (Length(fcs)>0) and (fcs[Length(fcs)]=' ') do Delete(fcs,Length(fcs),1);
      Val(fcs,tgt,code);
      if (fcs<>'') and (code=0) and (tgt>=1) and (tgt<=NUM_SHIPS) then
        if TTurn^.data^.ship[tgt]<>nil then Exit;
    end;
    d:=Sqrt(Sqr(1.0*mv^.wx)+Sqr(1.0*mv^.wy));
    if (mv^.warp<=0) or (d=0) then
    begin
      with TTurn^.data^ do
        for i:=1 to NUM_PLANETS do
          if (xyplan[i,1]=sh^.x) and (xyplan[i,2]=sh^.y) then
            if (planet[i]<>nil) and (base[i]<>nil) then
              if (planet[i]^.owner=player) and (NuBaseTypeOf(i)=1) then Exit;
      rad:=NuRadiationPath(sh^.x,sh^.y,sh^.x,sh^.y,0);
    end
    else begin
      x2:=mv^.x+mv^.wx; y2:=mv^.y+mv^.wy;
      spd:=Sqr(1.0*mv^.warp);
      if NuHullGravitonic(mv^.hull) then spd:=2*spd;
      if (mv=sh) and HyperDrive and IsShipFunc(sh^,hfHyperDrive) and (sh^.fcode='HYP') then
      begin
        if (d<340) or (d>360) then
        begin
          x2:=sh^.x+Round(sh^.wx*350.0/d);
          y2:=sh^.y+Round(sh^.wy*350.0/d);
        end;
        spd:=1000;
      end;
      rad:=NuRadiationPath(sh^.x,sh^.y,x2,y2,spd);
    end;
    if rad>0 then
      if (mis=10) or ((mis=9) and (Race[sh^.owner]=3)) then
        if (h=29) or (h=31) then rad:=Round(rad/3) else rad:=Round(rad/2);
    StellarRadiation:=rad;
  end;

{ 4.1.14: mission "Enter Wormhole" (24): the wormhole must have an entry
  where the ship is after its move (its waypoint) }
function WormCheck (sh:sptr; var k:int) : int;
  var mis : long;
  begin
    WormCheck:=0; k:=0;
    if (not Addon.NU) or (sh=nil) or (not NuHasWorm) then Exit;
    if (sh^.hull<1) or (sh^.x<0) then Exit;
    mis:=sh^.mission; if mis>=900 then Dec(mis,900);
    if mis<>24 then Exit;
    if sh^.warp>0 then k:=NuWormEntry(sh^.x+sh^.wx,sh^.y+sh^.wy)
                  else k:=NuWormEntry(sh^.x,sh^.y);
    if k=0 then WormCheck:=2
    else if NuWorm[k].stab<=45 then WormCheck:=3
    else WormCheck:=1;
  end;

const StNoMines : boolean = No;     { set by StellarWarning0 }

function StellarWarning0 (sh:sptr; var fatal:boolean) : string; forward;

function StellarWarning (sh:sptr; var fatal:boolean) : string;
  var t : string;
      k : int;
  begin
    t:=StellarWarning0(sh,fatal);
    if t='' then
      case WormCheck(sh,k) of
        1,3 : if NuWorm[k].stab<100 then t:='Wormhole: '+NStr0(100-NuWorm[k].stab)+'% dmg'
                                    else t:='Wormhole: shield 0';
        2   : t:='NO WORMHOLE ENTRY';
      end;
    StellarWarning:=t;
  end;

function StellarNoMines (sh:sptr) : boolean;
  var f : boolean;
      t : string;
  begin
    t:=StellarWarning0(sh,f);
    StellarNoMines:=StNoMines;
  end;

function StellarWarning0 (sh:sptr; var fatal:boolean) : string;
  const Shielded""", s)
a = s.index("function StellarWarning0 (sh:sptr; var fatal:boolean) : string;\n  const Shielded"); b = s.index("function StellarFatal (sh:sptr) : boolean;\n  var f", a)
body = s[a:b]
assert body.count("StellarWarning:=") >= 10
body = body.replace("StellarWarning:=", "StellarWarning0:=")
body = lit(f, "StellarWarning0:=''; fatal:=No;", "StellarWarning0:=''; fatal:=No; StNoMines:=No;", body)
for old, new in (("'BH near: mines drift'", "'BH: mines drift'"), ("'Star <10LY: no mines'", "'No mines near star'"),
                 ("'In debris: no mines'", "'Debris: no mines'"), ("'Nebula: cloak fails'", "'Nebula: no cloak'"),
                 ("'Nebula: seen <'+NStr0(NuNebulaVisibility(k))+'LY'", "'Nebula: seen '+NStr0(NuNebulaVisibility(k))+'LY'")):
    body = lit(f, old, new, body)      # 4.1.14: the panel shows 18 characters
body = lit(f, """    rad:=NuRadiationSeg(sh^.x,sh^.y,ex,ey);
    if rad>0 then
    begin
      if (sh^.owner>=1) and (sh^.owner<=NUM_RACES) then if Race[sh^.owner]=9 then rad:=0;
      for i:=1 to 29 do if h=Shielded[i] then rad:=0;
      if (mis=10) or ((mis=9) and (Race[sh^.owner]=3)) then
        if (h=29) or (h=31) then rad:=Round(rad/3) else rad:=Round(rad/2);
      if rad>0 then begin StellarWarning0:='Radiation: -'+NStr0(rad); Exit end;
    end;
""", """    if mis=3 then                       {4.1.14: for "common mistakes", whatever else is shown}
    begin
      for i:=1 to NuStN do
        if NuSt[i].kind=stStar then
          if Sqrt(Sqr(1.0*ex-NuSt[i].x)+Sqr(1.0*ey-NuSt[i].y))<=NuSt[i].r1+10 then StNoMines:=Yes;
      if NuDebrisN>0 then
        with TTurn^.data^ do
        for i:=1 to NUM_PLANETS do
          if (i<=NuMaxPlan) and (NuDebris[i]>1) then
            if Sqrt(Sqr(1.0*ex-xyplan[i,1])+Sqr(1.0*ey-xyplan[i,2]))<=NuDebris[i] then StNoMines:=Yes;
    end;
    rad:=StellarRadiation(sh);          {4.1.14}
    if rad>0 then
    begin
      if (sh^.crew>0) and (rad>=sh^.crew) then StellarWarning0:='RADIATION: GHOST'
                                          else StellarWarning0:='Radiation: -'+NStr0(rad);
      Exit;
    end;
""", body)
s = s[:a] + body + s[b:]

# wormholes into the turn data
s = lit(f, "procedure DrawMap0 (clr:boolean); forward;\n",
"""{ 4.1.14: the wormholes planets.nu reports become the wormhole objects of VPA
  (layer "U"): number 2n-2 the entry of the n-th wormhole, 2n-1 its other end
  if that is known and no entry of its own }
procedure NuAddWorms;
  var i : int;
  procedure Put (n,wx,wy,st,tn:int);
    begin
      with TEnd^.data^ do
      begin
        if worm[n]=nil then begin CheckMem(SizeOf(WRec)); New(worm[n]) end;
        worm[n]^.when:=tn; worm[n]^.x:=wx; worm[n]^.y:=wy;
        worm[n]^.mass:=1; worm[n]^.stable:=st;
      end;
    end;
  begin
    if NuWormAdded or (TEnd=nil) or (TEnd^.data=nil) then Exit;
    NuWormAdded:=Yes;
    if not NuHasWorm then Exit;
    with TEnd^.data^ do
      for i:=0 to 199 do
        if worm[i]<>nil then begin Dispose(worm[i]); worm[i]:=nil end;
    for i:=1 to NuWormN do
      with NuWorm[i] do
      begin
        Put(2*i-2,x,y,stab,turn);
        if ((tx<>0) or (ty<>0)) and (NuWormEntry(tx,ty)=0) then Put(2*i-1,tx,ty,stab,turn);
      end;
  end;

procedure DrawMap0 (clr:boolean); forward;
""", s)
s = sub(f, r"(procedure DrawMap0 \(clr:boolean\);\n(?:(?!\nprocedure |\nfunction )[\s\S])*?\n  begin\n)", r"\1    if Addon.NU then NuAddWorms; {4.1.14}\n", s, 1)
s = litw(f, """DrawWCircle(xx,yy,Round(( Exp(Ln(mass)*WormPower/100)/2 )*ratio2/ratio1));
            if (i and 1=1) and (worm[i-1]<>nil) then""",
"""if Addon.NU then DrawWCircle(xx,yy,Max(3,long(4)*ratio2 div ratio1))   {4.1.14}
            else DrawWCircle(xx,yy,Round(( Exp(Ln(mass)*WormPower/100)/2 )*ratio2/ratio1));
            if (not Addon.NU) and (i and 1=1) and (worm[i-1]<>nil) then""", s)
s = litw(f, """        for i:=1 to 100 do
          if ufo[i]<>nil then
          with ufo[i]^ do
          begin
            Abs2Scr(x,y,xx,yy);
            SetColor(IIF(showU,color,Black));""",
"""        if Addon.NU and NuHasWorm then                {4.1.14: track between the two ends}
        begin
          SetLineStyle(DashedLn,0,NormWidth);
          for i:=1 to NuWormN do
            if (NuWorm[i].tx<>0) or (NuWorm[i].ty<>0) then
            begin
              SetColor(IIF(showU,cmWorm xor 8,Black));
              Abs2Scr(NuWorm[i].x,NuWorm[i].y,xx,yy);
              Abs2Scr(NuWorm[i].tx,NuWorm[i].ty,oxx,oyy);
              MoveTo(xx,yy); LineTo(oxx,oyy);
            end;
          SetLineStyle(SolidLn,0,NormWidth);
        end;
        for i:=1 to 100 do
          if ufo[i]<>nil then
          with ufo[i]^ do
          begin
            Abs2Scr(x,y,xx,yy);
            SetColor(IIF(showU,color,Black));""", s)
s = lit(f, "procedure WormInfo;\n  var   w,ww    : wptr;",
"""{ 4.1.14 }
procedure NuWormInfo (number:int; w:wptr);
  var k,y0,d : long;
      exit_  : boolean;
  procedure L (c:byte; const t:string);
    begin
      SetColor(c); OutTextXY(MX0,y0,t); Inc(y0,8);
    end;
  begin
    k:=number div 2+1;
    exit_:=Odd(number);
    if (k<1) or (k>NuWormN) then Exit;
    y0:=72;
    L(White,'Wormhole '+NuWorm[k].name);
    if w^.when>=turn then L(LightGray,'(scanned now)')
                     else L(LightGray,'('+NStr(turn-w^.when)+Proper(turn-w^.when,' turn')+' ago)');
    Inc(y0,8);
    if exit_ then L(Yellow,'Exit only')
    else if NuWormTwoWay(k) then L(cWInfo,'Entry (two-way)')
    else if (NuWorm[k].tx=0) and (NuWorm[k].ty=0) then L(cWInfo,'Entry')
    else L(cWInfo,'Entry (one-way)');
    if exit_ then L(cWInfo,'From: ('+NStr0(NuWorm[k].x)+','+NStr0(NuWorm[k].y)+')')
    else if (NuWorm[k].tx=0) and (NuWorm[k].ty=0) then L(cWInfo,'To: not known')
    else L(cWInfo,'To: ('+NStr0(NuWorm[k].tx)+','+NStr0(NuWorm[k].ty)+')');
    if (NuWorm[k].tx<>0) or (NuWorm[k].ty<>0) then
    begin
      d:=Round(Sqrt(Sqr(1.0*NuWorm[k].tx-NuWorm[k].x)+Sqr(1.0*NuWorm[k].ty-NuWorm[k].y)));
      L(cWInfo,'Length: '+NStr0(d)+' LY');
    end;
    Inc(y0,8);
    L(cWInfo,'Stability: '+NStr0(NuWorm[k].stab));
    if NuWorm[k].stab>=96 then L(LightGray,'Highly stable')
    else if NuWorm[k].stab>=46 then L(LightGray,'Moderately stable')
    else L(LightRed,'Unstable');
    if NuWorm[k].stab<100 then L(IIF(NuWorm[k].stab<=45,LightRed,LightGray),'Damage risk: '+NStr0(100-NuWorm[k].stab)+'%');
    if not exit_ then
    begin
      Inc(y0,8);
      L(LightGray,'Mission 24 at the');
      L(LightGray,'entry; shields are');
      L(LightGray,'down afterwards');
    end;
  end;

procedure WormInfo;
  var   w,ww    : wptr;""", s)
s = litw(f, """w:=TTurn^.data^.worm[number];
    if w<>nil then
    with w^ do
    begin
      SetColor(White);
      OutTextXY(MX0,72,'Wormhole '+NStr0(number));""",
"""w:=TTurn^.data^.worm[number];
    if Addon.NU and NuHasWorm and (w<>nil) then      {4.1.14}
    begin
      NuWormInfo(number,w);
      ObjList;
      Exit;
    end;
    if w<>nil then
    with w^ do
    begin
      SetColor(White);
      OutTextXY(MX0,72,'Wormhole '+NStr0(number));""", s)
save(f, s)

# ---- common mistakes
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "   stellar,planetoid : boolean; {4.1.2}\n", "   stellar,planetoid : boolean; {4.1.2}\n   radiation,wormhole : boolean; {4.1.14}\n", s)
s = lit(f, "    Rt, Rd, Rm, Rcash, cln:integer;\n", "    Rt, Rd, Rm, Rcash, cln:integer;\n    wk : int; {4.1.14}\n", s)
s = lit(f, "   ini_add(ini_file_cmistakes,'Ships','S-Stellar','',ini_size_boolinv,@CMistakes.stellar); {4.1.2}\n",
"""   ini_add(ini_file_cmistakes,'Ships','S-Stellar','',ini_size_boolinv,@CMistakes.stellar); {4.1.2}
   ini_add(ini_file_cmistakes,'Ships','S-Radiation','',ini_size_boolinv,@CMistakes.radiation); {4.1.14}
   ini_add(ini_file_cmistakes,'Ships','S-Wormhole','',ini_size_boolinv,@CMistakes.wormhole); {4.1.14}
""", s)
s = litw(f, """if StellarFatal(s) then begin
                  AddMenuItem('S-Stellar:'+Nstr(i),Red,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;""",
"""if StellarFatal(s) then begin
                  AddMenuItem('S-Stellar:'+Nstr(i),Red,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end
                else if StellarNoMines(s) then begin     {4.1.14: mines laid where none can lie}
                  AddMenuItem('S-NoMines:'+Nstr(i),Yellow,No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              if Addon.NU and (not CMistakes.radiation) and (owner=player) then      {4.1.14: red = the whole crew dies (ghost ship)}
                if (not StellarFatal(s)) and (StellarRadiation(s)>0) then begin
                  AddMenuItem('S-Rad:'+Nstr(i),IIF((crew>0) and (StellarRadiation(s)>=crew),Red,Yellow),No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;
              if Addon.NU and (not CMistakes.wormhole) and (owner=player) then       {4.1.14: Enter Wormhole without an entry, or an unstable one}
                if WormCheck(s,wk)>=2 then begin
                  AddMenuItem('S-Worm:'+Nstr(i),IIF(WormCheck(s,wk)=2,Red,Yellow),No);
                  ids[mline]:=1000+i;
                  inc(mline);
                end;""", s)
save(f, s)

# ---- simulator: "+" on a base makes it a radiation shielded base (+200 kt, 250 defense, 80 fighters)
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "procedure DrawPln;\n", "const NuSimRad : boolean = No;      {4.1.14: the base of the planet is radiation shielded}\n\nprocedure DrawPln;\n", s)
s = lit(f, "OutTextXY(SX[Right],96,'Base        : '+chr(IIF(crew=0,ord('N'),ord('Y'))));",
           "OutTextXY(SX[Right],96,'Base        : '+chr(IIF(crew=0,ord('N'),IIF(Addon.NU and NuSimRad,ord('R'),ord('Y')))));", s)
s = litw(f, """4 : if ((ch=ord('-')) and (v[Right].crew<>0)) or		{ base }
	     ((ch=ord('+')) and (v[Right].crew=0)) then
	  begin""",
"""4 : if Addon.NU and (ch=ord('+')) and (v[Right].crew<>0) then   {4.1.14: Y <-> R}
	  begin
	    NuSimRad:=not NuSimRad;
	    if not NuSimRad then
	    begin
	      v[Right].launs:=Min(v[Right].launs,GetMaxDefenseOnBase(v[Right].owner));
	      v[Right].TFn:=Min(v[Right].TFn,GetMaxFightersOnBase(v[Right].owner));
	    end;
	    Clear(SX[Right]+14*8,96,SX[Right]+15*8-1,103);
	    DrawPln;
	  end
	  else
	  if ((ch=ord('-')) and (v[Right].crew<>0)) or		{ base }
	     ((ch=ord('+')) and (v[Right].crew=0)) then
	  begin
	    NuSimRad:=No;""", s)
s = lit(f, "v[Right].launs:=Min(k,GetMaxDefenseOnBase(v[Right].owner));", "v[Right].launs:=Min(k,IIF(Addon.NU and NuSimRad,250,GetMaxDefenseOnBase(v[Right].owner)));", s)
s = lit(f, "v[Right].TFn:=Min(k,GetMaxFightersOnBase(v[Right].owner));", "v[Right].TFn:=Min(k,IIF(Addon.NU and NuSimRad,80,GetMaxFightersOnBase(v[Right].owner)));", s)
s = lit(f, "d.shpw[Right]:=v[Right].shpw+100+IIF(v[Right].crew=0,0,v[Right].launs); { Pl.def. }",
           "d.shpw[Right]:=v[Right].shpw+100+IIF(v[Right].crew=0,0,v[Right].launs) { Pl.def. }\n                      +IIF(Addon.NU and NuSimRad and (v[Right].crew<>0),200,0);   {4.1.14}", s)
s = litw(f, """if (not pln) and NuSetOn('galacticpower') and""", """if pln and NuSimRad and (v[Right].crew<>0) then Note('radiation base +200 kt');   {4.1.14}
    if (not pln) and NuSetOn('galacticpower') and""", s)
save(f, s)


# =====================================================================
# 4.1.15: planets.nu combat - the values of a side that the host can change
# (beam charge rate, torpedo charge rate, beam kill bonus, crew defense), in
# the simulator from the rules, in the replay from VPA64NU.INI [VCRS]
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.14';", "Version = '4.1.15';", s)
save(f, s)

f = 'vpa/tcombat.pas'; s = load(f)
s = lit(f, "        NuFtrDef   : array [LRtype] of int = (0,0);     { % of the fighter shots at this side that miss }\n",
"""        NuFtrDef   : array [LRtype] of int = (0,0);     { % of the fighter shots at this side that miss }
        NuBeamRate : array [LRtype] of int = (1,1);     { 4.1.15: charge a beam of this side gains per step }
        NuTorpRate : array [LRtype] of int = (1,1);     { charge a tube of this side gains per step }
        NuBeamKill : array [LRtype] of int = (0,0);     { crew kill factor of this side's beams, 0 = by race (Privateer 3) }
        NuCrewDef  : array [LRtype] of int = (0,0);     { % of the crew kill this side does not take }
""", s)
s = lit(f, "    NuFtrDef[Left]:=0;     NuFtrDef[Right]:=0;\n",
"""    NuFtrDef[Left]:=0;     NuFtrDef[Right]:=0;
    NuBeamRate[Left]:=1;   NuBeamRate[Right]:=1;
    NuTorpRate[Left]:=1;   NuTorpRate[Right]:=1;
    NuBeamKill[Left]:=0;   NuBeamKill[Right]:=0;
    NuCrewDef[Left]:=0;    NuCrewDef[Right]:=0;
""", s)
s = lit(f, "    if race[lr]=5 then kill:=kill*3;\n",
           "    if NuBeamKill[lr]>0 then kill:=kill*NuBeamKill[lr]      {4.1.15}\n    else if race[lr]=5 then kill:=kill*3;\n", s)
s = lit(f, """        inc(bb[lr,i],RND(0,1));
        if bb[lr,i]>100 then bb[lr,i]:=100 else Laser(lr,i);""",
"""        if NuBeamRate[lr]<=1 then inc(bb[lr,i],RND(0,1))
        else if bb[lr,i]<100 then inc(bb[lr,i],RND(0,1)*NuBeamRate[lr])    {4.1.15: as the planets.nu player, 101 is possible}
        else if RND(0,1)=0 then ;                                          { the random number is used all the same }
        if (bb[lr,i]>100) and (NuBeamRate[lr]<=1) then bb[lr,i]:=100 else Laser(lr,i);""", s)
s = lit(f, "            inc(cc[lr,i]);          { recharge }", "            inc(cc[lr,i],NuTorpRate[lr]);          { recharge } {4.1.15}", s)
s = lit(f, "      if (lr=Left) or (planet=0) then crew[lr]:=VRound(crew[lr]-(kill/(shpw[lr]+1))*80);",
"""      if (NuCrewDef[lr]>0) and ((lr=Left) or (planet=0)) then       {4.1.15}
        kill:=VRound(kill*(1-Min(NuCrewDef[lr],100)/100));
      if (lr=Left) or (planet=0) then crew[lr]:=VRound(crew[lr]-(kill/(shpw[lr]+1))*80);""", s)
save(f, s)

# ---- simulator: rules that set these values
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "      v[lr].owner:=IIF(Race[owner] in [1,2,3,5],Race[owner],3);",
           "      v[lr].owner:=IIF(Race[owner] in [1,2,3,5],Race[owner],IIF(Addon.NU and (Race[owner]=4),4,3));   {4.1.15: Fascist beams}", s)
s = lit(f, "      owner:=IIF(Race[p^.owner] in [1,2,3,5],Race[p^.owner],3);",
           "      owner:=IIF(Race[p^.owner] in [1,2,3,5],Race[p^.owner],IIF(Addon.NU and (Race[p^.owner]=4),4,3));   {4.1.15}", s)
s = lit(f, "    if pln and NuSimRad and (v[Right].crew<>0) then Note('radiation base +200 kt');   {4.1.14}\n",
"""    if pln and NuSimRad and (v[Right].crew<>0) then Note('radiation base +200 kt');   {4.1.14}
    { 4.1.15: Fascist beams charge twice as fast (own hulls only where the game
      says so - known only for the own race), squadrons lose no crew }
    for lr:=Left to Right do
    begin
      if (v[lr].owner=4) and NuSetOn('fascistdoublebeams') then
        if (pln and (lr=Right)) or (not NuSetOn('racehullsonlyfascistdoublebeams')) or
           (Race[player]<>4) or NuIsRaceHull(NuHullOf(v[lr].hull)) then
        begin
          NuBeamRate[lr]:=2;
          Note(side[lr]+' beams x2');
        end;
      if not (pln and (lr=Right)) then
      begin
        k:=NuHullOf(v[lr].hull);
        if (k=1065) or (k=1071) or (k=2065) or (k=2071) then
        begin
          NuCrewDef[lr]:=100;
          Note(side[lr]+' crew safe');
        end;
      end;
    end;
    if pln and (NuHullOf(v[Left].hull)=2050) and (v[Right].owner<>1) then
    begin
      d.dd[Right].bays:=Max(0,d.dd[Right].bays-2);
      Note('planet bays -2');
    end;
""", s)
save(f, s)

# ---- replay of recorded fights: the values of the host
f = 'vpa/messages.pas'; s = load(f)
s = lit(f, "procedure GetVCRMessage (n:word; var m:Msg);\n",
"""{ 4.1.15: a recorded planets.nu fight runs with the values the host used
  (VPA64NU.INI [VCRS]); without them the torpedo ranges at least }
procedure NuVcrRules (n:word; var vcr:VCRData);
  var lr,nlr : LRType;
      b,cd   : int;
  begin
    NuCombatDefaults;
    if not Addon.NU then Exit;
    for lr:=Left to Right do
    begin
      nlr:=LRType(byte(lr) xor 1);
      if (vcr.dd[lr].launs>0) and (vcr.dd[lr].tl>=1) and (vcr.dd[lr].tl<=11) then
        NuTorpDist[lr]:=NuTorpRange[vcr.dd[lr].tl];
      if (turn=today) and (n>=1) and (n<=NuVcrN) then
      begin
        b:=byte(lr)*5;
        NuBeamKill[lr]:=Max(1,NuVcr[n,b]);
        NuBeamRate[lr]:=Max(1,NuVcr[n,b+1]);
        NuTorpRate[lr]:=Max(1,NuVcr[n,b+2]);
        NuTorpMiss[nlr]:=NuVcr[n,b+3];          { torpedoes fired at this side }
        cd:=NuVcr[n,b+4];
        if cd>100 then begin NuFtrDef[lr]:=cd-100; NuCrewDef[lr]:=100 end
        else if cd<0 then NuFtrDef[lr]:=-cd
        else NuCrewDef[lr]:=cd;
      end;
    end;
  end;

procedure GetVCRMessage (n:word; var m:Msg);
""", s)
s = lit(f, "    Combat(vcr,No,9,Off,Yes);\n", "    NuVcrRules(n,vcr);                  {4.1.15}\n    Combat(vcr,No,9,Off,Yes);\n    NuCombatDefaults;\n", s)
s = lit(f, "      Combat(vcr,Yes,VCSpeed,VCSet and 8<>0,No);\n", "      NuVcrRules(n,vcr);                {4.1.15}\n      Combat(vcr,Yes,VCSpeed,VCSet and 8<>0,No);\n      NuCombatDefaults;\n", s)
s = lit(f, "uses\tStrF,ptcgraph,Screen,Mouse,Keyboard,TCombat,DOS,ConfigIO", "uses\tStrF,ptcgraph,Screen,Mouse,Keyboard,TCombat,DOS,ConfigIO,nugame", s)
save(f, s)

# 4.1.15: the simulator can take the Fascists as owner in planets.nu games (+/- on "Owning race")
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "('Fed','Lizard','Usual','','Privat')", "('Fed','Lizard','Usual','Fasc.','Privat')", s)
s = lit(f, "	    until y<>4;", "	    until (y<>4) or Addon.NU;   {4.1.15}", s, 2)
save(f, s)


# =====================================================================
# 4.1.16: the Randmax line of a planet (randmax.ini, second section) in the
# planet panel; Alt+F edits it and marks it "#keep" (Randgen64 2.1 leaves such
# lines alone), an empty input takes the mark away again
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.15';", "Version = '4.1.18';", s)
s = lit(f, "function  NuBaseTypeOf (pid:int) : int;",
"""function  RmxGet (pid:int; var orders:string; var fest:boolean) : boolean;   {4.1.16: Randmax line of a planet}
procedure RmxPut (pid:int; const orders:string; fest:boolean);
function  NuBaseTypeOf (pid:int) : int;""", s)
s = lit(f, "function NuBaseTypeOf (pid:int) : int;\n  begin",
"""{ 4.1.16: randmax.ini of the game directory.  Three sections, divided by lines
  of stars; the second holds one line per planet: number, orders, remark.
  A remark that begins with "#fest" fixes the line for Randgen64. }
const RmxPid    : int = -1;          { last planet asked for }
      RmxOrd    : string = '';
      RmxFest   : boolean = No;
      RmxFound  : boolean = No;

function RmxLineId (const line:AnsiString) : long;
  var i : int;
      n : long;
  begin
    RmxLineId:=-1;
    i:=1; n:=0;
    while (i<=Length(line)) and (line[i] in ['0'..'9']) do
    begin
      n:=n*10+Ord(line[i])-48; Inc(i);
      if n>99999 then Exit;
    end;
    if (i>1) and ((i>Length(line)) or (line[i] in [' ',#9])) then RmxLineId:=n;
  end;

function RmxStars (const line:AnsiString) : boolean;
  begin
    RmxStars:=Copy(line,1,3)='***';
  end;

procedure RmxSplit (const line:AnsiString; var ord,rem:AnsiString);    { orders without the number / remark without its sign }
  var i,a,b : int;
  begin
    i:=1;
    while (i<=Length(line)) and (line[i] in ['0'..'9']) do Inc(i);
    ord:=Copy(line,i,Length(line)); rem:='';
    a:=Pos('#',ord); b:=Pos(';',ord);
    if (a=0) or ((b>0) and (b<a)) then a:=b;
    if a>0 then begin rem:=Copy(ord,a+1,Length(ord)); ord:=Copy(ord,1,a-1) end;
    while (Length(ord)>0) and (ord[1] in [' ',#9]) do Delete(ord,1,1);
    while (Length(ord)>0) and (ord[Length(ord)] in [' ',#9]) do Delete(ord,Length(ord),1);
    while (Length(rem)>0) and (rem[1] in [' ',#9]) do Delete(rem,1,1);
  end;

function RmxGet (pid:int; var orders:string; var fest:boolean) : boolean;
  var t        : text;
      line,o,r : AnsiString;
      sec      : int;
  begin
    if pid<>RmxPid then
    begin
      RmxPid:=pid; RmxFound:=No; RmxOrd:=''; RmxFest:=No;
      {$I-}
      Assign(t,addir+'randmax.ini'); Reset(t);
      if IOResult=0 then
      begin
        sec:=1;
        while (not Eof(t)) and (sec<=2) do
        begin
          ReadLn(t,line);
          if IOResult<>0 then Break;
          if RmxStars(line) then Inc(sec)
          else if (sec=2) and (pid>0) and (RmxLineId(line)=pid) then
          begin
            RmxSplit(line,o,r);
            RmxOrd:=Copy(o,1,80);
            RmxFest:=(LowerCase(Copy(r,1,4))='keep') or (LowerCase(Copy(r,1,4))='fest');   { "fest": 4.1.16 }
            RmxFound:=Yes;
            Break;
          end;
        end;
        Close(t);
        if IOResult=0 then ;
      end;
      {$I+}
    end;
    orders:=RmxOrd; fest:=RmxFest;
    RmxGet:=RmxFound;
  end;

{ writes the line of the planet; everything else in the file stays as it is.
  The old file is kept as randmax.vpa until the new one is complete. }
procedure RmxPut (pid:int; const orders:string; fest:boolean);
  var t,u      : text;
      line,o,r,nl : AnsiString;
      sec      : int;
      done     : boolean;
      ids      : string[8];
  procedure NewLine;
    begin
      Str(pid,ids);
      while Length(ids)<3 do ids:='0'+ids;
      nl:=ids+' '+orders;
      if (LowerCase(Copy(r,1,4))='keep') or (LowerCase(Copy(r,1,4))='fest') then
      begin
        Delete(r,1,4);
        while (Length(r)>0) and (r[1] in [' ',#9]) do Delete(r,1,1);
      end;
      if fest then begin nl:=nl+' #keep'; if r<>'' then nl:=nl+' '+r end
      else if r<>'' then nl:=nl+' # '+r;
    end;
  begin
    if pid<=0 then Exit;
    RmxPid:=-1;
    {$I-}
    Assign(t,addir+'randmax.ini'); Reset(t);
    if IOResult<>0 then Exit;
    Assign(u,addir+'randmax.new'); Rewrite(u);
    if IOResult<>0 then begin Close(t); if IOResult=0 then ; Exit end;
    sec:=1; done:=No;
    while not Eof(t) do
    begin
      ReadLn(t,line);
      if RmxStars(line) then
      begin
        if (sec=2) and not done then
        begin
          r:=''; NewLine; WriteLn(u,nl); done:=Yes;
        end;
        Inc(sec);
        WriteLn(u,line);
      end
      else if (sec=2) and (not done) and (RmxLineId(line)=pid) then
      begin
        RmxSplit(line,o,r);
        NewLine; WriteLn(u,nl); done:=Yes;
      end
      else WriteLn(u,line);
    end;
    Close(t); Close(u);
    if (IOResult=0) and done then
    begin
      Assign(u,addir+'randmax.vpa'); Erase(u); if IOResult=0 then ;
      Assign(t,addir+'randmax.ini'); Rename(t,addir+'randmax.vpa');
      if IOResult=0 then
      begin
        Assign(u,addir+'randmax.new'); Rename(u,addir+'randmax.ini');
        if IOResult<>0 then
        begin                           { put the old file back }
          Assign(t,addir+'randmax.vpa'); Rename(t,addir+'randmax.ini');
          if IOResult=0 then ;
        end;
      end;
    end
    else begin
      Assign(u,addir+'randmax.new'); Erase(u); if IOResult=0 then ;
    end;
    {$I+}
  end;

function NuBaseTypeOf (pid:int) : int;
  begin""", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = litw(f, """          OutTextXY(MX0,264,'Funds   : '+NStr0(funds));
        end;
        WriteIncome(number);""",
"""          OutTextXY(MX0,264,'Funds   : '+NStr0(funds));
        end;
        WriteIncome(number);
        if (owner=player) and (not ADDON.TELEPORT) and RmxGet(number,rmo,rmf) then       {4.1.16: Randmax line, yellow = fixed}
        begin
          if rmf then begin SetColor(Yellow); OutTextXY(MX0,280,Copy('R  keep '+rmo,1,18)) end
                 else begin SetColor(DarkGray); OutTextXY(MX0,280,Copy('R  auto '+rmo,1,18)) end;
          SetColor(White); OutTextXY(MX0+8,280,'K');     {4.1.18: "RK", the white K is the key}
        end;""", s)
s = lit(f, "procedure PlanetInfo;\n  var   s       : string[18];\n", "procedure PlanetInfo;\n  var   s       : string[18];\n        rmo     : string;       {4.1.16}\n        rmf     : boolean;\n", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "procedure SetMarkRadius;\n  var   number  : word;",
"""{ 4.1.16/4.1.18: K at an own planet - the Randmax line.  Enter keeps what is
  typed, an empty line gives the planet back to Randgen64. }
procedure RmxEdit;
  var pid : int;
      o,s : string;
      f   : boolean;
  begin
    if (ltype<>LockP) or (lplan=nil) then Exit;
    if lplan^.owner<>player then Exit;
    pid:=lock and LockLo;
    if not RmxGet(pid,o,f) then
    begin
      o:=''; f:=No;
      if not RmxGet(0,s,f) then ;      { is there a randmax.ini at all? }
    end;
    MouseDisabled:=True;
    Clear(0,452,479,479);
    SetColor(LightGray);
    OutTextXY(0,456,'Enter = keep   empty + Enter = automatic   Esc = cancel');
    SetColor(Yellow);
    OutTextXY(0,468,'Randmax '+NStr0(pid)+':');
    s:=GetStrMore(13*8,468,40,Copy(o,1,40));
    if GetStrKey=13 then
    begin
      while (Length(s)>0) and (s[1]=' ') do Delete(s,1,1);
      if s='' then RmxPut(pid,o,No) else RmxPut(pid,s,Yes);
    end;
    MouseDisabled:=False;
    DrawMap(Yes);
    PlanetInfo;
    ObjList;
  end;

procedure SetMarkRadius;
  var   number  : word;""", s)
s = lit(f, "{~u}    $1600   :", "{k}     ord('k'): if RWMode and (ltype=LockP) and (lplan<>nil) and (lbase=nil) then RmxEdit;   {4.1.18, was Alt+F in 4.1.16}\n{~u}    $1600   :", s)
save(f, s)


# =====================================================================
# 4.1.19: planets.nu combat - squadrons fight on with one ship (beam) less
# after each loss, Shield Generator support (Saber) in the simulator
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.18';", "Version = '4.1.19';", s)
save(f, s)

f = 'vpa/tcombat.pas'; s = load(f)
s = lit(f, "        NuCrewDef  : array [LRtype] of int = (0,0);     { % of the crew kill this side does not take }\n",
"""        NuCrewDef  : array [LRtype] of int = (0,0);     { % of the crew kill this side does not take }
        NuSquad    : array [LRtype] of boolean = (No,No); {4.1.19: squadron - a lost ship is replaced by the next one}
        NuShMax    : array [LRtype] of int = (100,100);   {4.1.19: highest shield of an undamaged ship (Shield Generator)}
""", s)
s = lit(f, "    NuCrewDef[Left]:=0;    NuCrewDef[Right]:=0;\n",
"""    NuCrewDef[Left]:=0;    NuCrewDef[Right]:=0;
    NuSquad[Left]:=No;     NuSquad[Right]:=No;
    NuShMax[Left]:=100;    NuShMax[Right]:=100;
""", s)
s = lit(f, "    if shld[lr]=100 then        { if full shield then lasers & launs are ready }",
           "    if shld[lr]>=100 then       { if full shield then lasers & launs are ready } {4.1.19: >=}", s)
s = lit(f, "    i:=Max(100-dam[lr],0);\n    if i<shld[lr] then shld[lr]:=i;",
           "    i:=Max(100-dam[lr],0);\n    if (NuShMax[lr]>100) and (dam[lr]<=0) then i:=NuShMax[lr];   {4.1.19}\n    if i<shld[lr] then shld[lr]:=i;", s)
s = lit(f, """        lr              : LRtype;
        ch              : word;
  begin
    if Show then
    begin
      SingleStep:=Off;""", """        lr              : LRtype;
        ch              : word;
        sq,sq2          : LRtype;                       {4.1.19}
        s0i,c0i         : array [LRtype] of int;
        again           : boolean;
  begin
    if Show then
    begin
      SingleStep:=Off;""", s)
s = lit(f, """    { finish the battle if one side is destroyed, killed, or time is out }
    while (dam[Left]<d[Left])""", """    for lr:=Left to Right do begin s0i[lr]:=shld[lr]; c0i[lr]:=crew[lr] end;
    repeat                              {4.1.19: until no squadron can fight on}
    { finish the battle if one side is destroyed, killed, or time is out }
    while (dam[Left]<d[Left])""", s)
s = lit(f, "    end;  { main while }\n", """    end;  { main while }
    { 4.1.19: a squadron that lost a ship goes on with the next one: one beam
      less, no damage, shield and crew as at the start, both sides back at
      their starting distance, the fighters in space return first }
    again:=No;
    if time<2000 then
    for sq:=Left to Right do
      if (not again) and NuSquad[sq] and ((sq=Left) or (planet=0)) and (weaps[sq]>1) and
         ((dam[sq]>=d[sq]) or (crew[sq]<=0)) then
      begin
        again:=Yes;
        for sq2:=Left to Right do
          for i:=1 to 20 do
            if aa[sq2,i]<>0 then
            begin
              Fighter(i,dd[sq2,i],IIF(sq2=Left,aa[sq2,i],aa[sq2,i] xor 3),Black);
              aa[sq2,i]:=0;
              inc(tfn[sq2]);
            end;
        if Show then
        begin
          Gauge(barX[sq],bshY,_Green,shld[sq],s0i[sq]);
          Gauge(barX[sq],bdaY,_Red,dam[sq],0);
          Gauge(barX[sq],bcrY,_Yellow,crew[sq],c0i[sq]);
        end;
        dec(weaps[sq]);
        dam[sq]:=0; shld[sq]:=s0i[sq]; crew[sq]:=c0i[sq];
        for i:=1 to 20 do
        begin
          if i<=weaps[sq] then bb[sq,i]:=100 else bb[sq,i]:=0;
          if i<=launs[sq] then cc[sq,i]:=30 else cc[sq,i]:=0;
        end;
        SX[Left]:=30;
        SX[Right]:=IIF(planet=0,$262,$23A);
        Dist:=SX[Right]-SX[Left];
        if Show then
        begin
          SetFillStyle(1,Black);
          Bar(0,16,639,16*17-1);
          x[Left]:=SX[Left]-szx[Left] div 2;
          x[Right]:=SX[Right]-szx[Right] div 2;
          Str(shld[sq]:3,s); WriteXY(23+byte(sq)*40,19,s);
          Str(dam[sq]:3,s);  WriteXY(23+byte(sq)*40,20,s);
          Str(crew[sq]:4,s); WriteXY(23+byte(sq)*40,21,s);
          SetLineStyle(0,0,2);
          SetColor(Black);
          Line(104+320*byte(sq),LY+(weaps[sq]+1)*3,204+320*byte(sq),LY+(weaps[sq]+1)*3);
          SetLineStyle(0,0,1);
          Clear((13+byte(sq)*40)*8,25*16,(13+byte(sq)*40)*8+26*8-1,25*16+15);
          s:=Beams[wl[sq]].name; Trim(s);
          WriteXY(13+byte(sq)*40,25,Proper(weaps[sq],s)+' ('+NStr0(weaps[sq])+')');
          for i:=1 to weaps[sq] do Laser(sq,i);
          for i:=1 to Min(launs[sq],10) do Launcher(sq,i);
        end;
      end;
    until not again;
""", s)
s = lit(f, "    vcr.dd[lr].tfn:=tfn[lr];\n", "    vcr.dd[lr].tfn:=tfn[lr];\n    if NuSquad[lr] then vcr.dd[lr].weaps:=weaps[lr];      {4.1.19: ships left in the squadron}\n", s)
save(f, s)

f = 'vpa/messages.pas'; s = load(f)
s = lit(f, "        if cd>100 then begin NuFtrDef[lr]:=cd-100; NuCrewDef[lr]:=100 end\n",
"""        if cd>100 then begin NuFtrDef[lr]:=cd-100; NuCrewDef[lr]:=100; NuSquad[lr]:=Yes end   {4.1.19: squadron}
""", s)
s = lit(f, "        NuTorpDist[lr]:=NuTorpRange[vcr.dd[lr].tl];\n      if (turn=today)",
"""        NuTorpDist[lr]:=NuTorpRange[vcr.dd[lr].tl];
      if (vcr.shld[lr]>100) and (vcr.shld[lr]<=150) then NuShMax[lr]:=vcr.shld[lr];   {4.1.19: Shield Generator}
      if (turn=today)""", s)
save(f, s)

f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "const NuSimRad : boolean = No;      {4.1.14: the base of the planet is radiation shielded}\n",
"""const NuSimRad : boolean = No;      {4.1.14: the base of the planet is radiation shielded}
      NuSimSSG : array [LRType] of byte = (0,0);   {4.1.19: Shield Generators (Saber) with this ship, 0..2}

{ 4.1.19: highest shield of the ship: 100 less the damage; an undamaged ship
  with Shield Generator support 25 more for each generator }
function NuShieldMax (lr:LRType) : int;
  var m : int;
  begin
    m:=100-IIF(v[lr].owner=2,Max(v[lr].dam-50,0),v[lr].dam);
    if Addon.NU and (NuSimSSG[lr]>0) and (v[lr].hull<>0) and (v[lr].dam<=0) then m:=100+25*NuSimSSG[lr];
    NuShieldMax:=Max(0,m);
  end;
""", s)
s = lit(f, "	OutTextXY(SX[lr],84 ,'Shield      : '+s+'%');\n      end;\n      Str(dam:3,s);",
"""	OutTextXY(SX[lr],84 ,'Shield      : '+s+'%');
	if Addon.NU and (NuSimSSG[lr]>0) then       {4.1.19}
	begin
	  SetColor(Yellow);
	  OutTextXY(SX[lr]+19*8,84,'+'+chr(48+NuSimSSG[lr])+'G');
	  SetColor(White);
	end;
      end;
      Str(dam:3,s);""", s)
s = lit(f, "      3	: if (v[lr].weaps or v[lr].bays or v[lr].launs)<>0 then	{ shield }\n	  begin\n",
"""      3	: if Addon.NU and ((ch=ord('+')) or (ch=ord('-'))) then   {4.1.19: +/- = Shield Generators with the ship}
	  begin
	    if (v[lr].weaps or v[lr].bays or v[lr].launs)<>0 then
	    begin
	      if ch=ord('+') then NuSimSSG[lr]:=(NuSimSSG[lr]+1) mod 3
	                     else NuSimSSG[lr]:=(NuSimSSG[lr]+2) mod 3;
	      v[lr].shld:=NuShieldMax(lr);
	      Clear(SX[lr]+14*8,84,SX[lr]+22*8-1,91);
	      DrawShip(lr);
	    end;
	  end
	  else
	  if (v[lr].weaps or v[lr].bays or v[lr].launs)<>0 then	{ shield }
	  begin
""", s)
s = lit(f, "v[lr].shld:=Max(0,Min(v[lr].shld,100-IIF(v[lr].owner=2,Max(v[lr].dam-50,0),v[lr].dam)));",
           "v[lr].shld:=Max(0,Min(v[lr].shld,NuShieldMax(lr)));   {4.1.19}", s, 2)
s = lit(f, "      d.shld[lr]:=v[lr].shld;\n      if (lr=Right) and pln then Break;\n",
"""      d.shld[lr]:=v[lr].shld;
      if (lr=Right) and pln then Break;
      if Addon.NU and NuInfo and (NuSimSSG[lr]>0) and (v[lr].El in [1..9]) then   {4.1.19: combat mass of the Shield Generator}
        inc(d.shpw[lr],SsgMass[v[lr].El]*NuSimSSG[lr]);
""", s)
s = lit(f, "procedure NuRules (pln:boolean);\n",
"""const SsgMass : array [1..9] of int = (1,1,2,2,13,27,85,100,150);   {4.1.19: half the price of one engine}

procedure NuRules (pln:boolean);
""", s)
s = lit(f, """          NuCrewDef[lr]:=100;
          Note(side[lr]+' crew safe');
        end;
""", """          NuCrewDef[lr]:=100;
          NuSquad[lr]:=Yes;             {4.1.19}
          Note(side[lr]+' squadron');
        end;
        if (NuSimSSG[lr]>0) and (v[lr].El in [1..9]) then       {4.1.19}
        begin
          NuShMax[lr]:=100+25*NuSimSSG[lr];
          Note(side[lr]+' shield gen +'+NStr0(SsgMass[v[lr].El]*NuSimSSG[lr])+' kt');
        end;
""", s)
s = lit(f, """          d.shld[lr]:=Min(d.shld[lr]+25,100-d.dd[lr].dam);
    if not Show then Clear""", """          d.shld[lr]:=Min(d.shld[lr]+25,100-d.dd[lr].dam);
    if Addon.NU and NuInfo then                 {4.1.19: Shield Generator: +25% for each after the fight}
      for lr:=Left to Right do
        if ((lr=Left) or not pln) and (NuSimSSG[lr]>0) and (d.dd[lr].crew>0) and (d.dd[lr].dam<100) and
           not (d.dd[lr].pic in [ExplPic,SurrPic]) then
          d.shld[lr]:=Min(d.shld[lr]+25*NuSimSSG[lr],
                          IIF(d.dd[lr].dam<=0,100+25*NuSimSSG[lr],Max(0,100-d.dd[lr].dam)));
    if not Show then Clear""", s)
save(f, s)
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "		  if (pp in [0,6,7,8,9,10,12]) and (v[pn].hull<>0) then",
           "		  if ((pp in [0,6,7,8,9,10,12]) or (Addon.NU and (pp=3))) and (v[pn].hull<>0) then   {4.1.19: +/- on Shield}", s)
save(f, s)


# =====================================================================
# 4.1.20: planets.nu - Fight or Fail and win condition on the score
# screen (F10) and in the common mistakes
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.19';", "Version = '4.1.20';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "uses	ptcgraph,StrF,Screen,Mouse,Keyboard;", "uses	ptcgraph,StrF,Screen,Mouse,Keyboard,NuGame;   {4.1.20}", s)
s = lit(f, """      Line(639,24,639,55);
      DrawHistory;
    end;
""", """      Line(639,24,639,55);
      if Addon.NU and NuInfo then               {4.1.20: Fight or Fail, win condition}
      begin
        n1:=NuFofInfo(TTurn^.turn,TTurn^.score[player,1],s);
        if n1>0 then
        begin
          case n1 of
            1 : SetColor(LightGreen);
            2 : SetColor(Yellow);
            3 : SetColor(LightRed);
          end;
          OutTextXY(4,13,s);
        end;
        SetColor(LightGray);
        s:=NuWinInfo(TTurn^.score[player,1]);
        OutTextXY(636-Length(s)*8,13,s);
      end;
      DrawHistory;
    end;
""", s)
s = lit(f, "	s	: string[20];\n	s1,s2,s3,s4,s5,s6	: string[6];\n	t,t0	: tptr;\n	chh	: word;",
           "	s	: string[80];   {4.1.20: was 20}\n	s1,s2,s3,s4,s5,s6	: string[6];\n	t,t0	: tptr;\n	chh	: word;", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "    wk : int; {4.1.14}\n    gr2,lWayX", "    wk : int; {4.1.14}\n    nufof : string; {4.1.20}\n    gr2,lWayX", s)
s = lit(f, """   AddMenuItem('--------------',Green,No);
   ids[mline]:=-1; inc(mline);
   for lo:=1 to 2 do begin""", """   if Addon.NU and NuInfo then                 {4.1.20: Fight or Fail}
   begin
     i:=NuFofInfo(TTurn^.turn,TTurn^.score[player,1],nufof);
     if i>=2 then
     begin
       AddMenuItem(Copy(nufof,1,Pos(':',nufof)-1),IIF(i=3,Red,Yellow),No);
       ids[mline]:=-2; inc(mline);
       if i=3 then AddMenuItem('you '+NStr(TTurn^.score[player,1])+': FAIL',Red,No)
              else AddMenuItem('you '+NStr(TTurn^.score[player,1])+': limit',Yellow,No);
       ids[mline]:=-2; inc(mline);
     end;
   end;
   AddMenuItem('--------------',Green,No);
   ids[mline]:=-1; inc(mline);
   for lo:=1 to 2 do begin""", s)
save(f, s)


# =====================================================================
# 4.1.21: planets.nu - diplomacy screen (Alt-D)
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.20';", "Version = '4.1.21';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "procedure WriteScores;\n\nImplementation", "procedure WriteScores;\nprocedure NuDiplomacy;         {4.1.21}\n\nImplementation", s)
s = lit(f, "\nEnd.", r"""
{ 4.1.21: planets.nu diplomacy. One line for each other player; the level we
  offer is chosen with the cursor keys and waits in VPA64DIP.INI until c2nu
  sends the turn. }
procedure NuDiplomacy;
  const LX   : array [-1..4] of int = (33,39,44,49,54,60);
        LN   : array [-1..4] of string[5] = ('Block','None','Amb.','Safe','Intel','Ally');
        Y0   = 56;
  var   RName  : array [1..11,1..20] of char;
        f      : file;
        row    : array [1..11] of byte;
        rows,cur,i : int;
        chh    : word;
        mx,my  : int;
        msg    : string[80];
        canEdit: boolean;

  function Limit (level:int) : int;
    begin
      case level of
        2 : Limit:=NuSetInt('maxsafepassage');
        3 : Limit:=NuSetInt('maxshareintel');
        4 : Limit:=NuSetInt('maxallies');
        else Limit:=99;
      end;
    end;

  procedure DrawRow (n:int);
    var r,l,y : int;
        s     : string[80];
    begin
      r:=row[n];
      y:=Y0+(n-1)*16;
      Clear(1,y-4,638,y+11);
      with NuRel[r] do
      begin
        s:=RName[r]; Trim(s);
        SetColor(RaceColor[r]);
        OutTextXY(4,y,s);
        SetColor(LightGray);
        OutTextXY(18*8,y,Copy(name,1,14));
        for l:=-1 to 4 do
        begin
          if l=lnew then
          begin
            if lnew<>lto then SetColor(Yellow) else SetColor(White);
            OutTextXY(LX[l]*8,y,'[X]');
          end
          else if l=lto then
          begin
            SetColor(DarkGray);
            OutTextXY(LX[l]*8,y,'(x)');
          end
          else begin
            SetColor(DarkGray);
            OutTextXY(LX[l]*8+8,y,'.');
          end;
        end;
        if (lfrom>=4) and (lnew>=4) then SetColor(LightCyan)
        else if (lfrom>=2) and (lnew>=2) then SetColor(LightGreen)
        else if lfrom<0 then SetColor(LightRed)
        else SetColor(LightGray);
        OutTextXY(66*8,y,NuRelName(lfrom));
      end;
      if n=cur then
      begin
        SetColor(White);
        Rectangle(2,y-4,637,y+11);
      end;
    end;

  procedure DrawFoot;
    var y,l : int;
        s   : string[80];
    begin
      y:=Y0+rows*16+8;
      Clear(0,y,639,y+71);
      SetColor(LightGray);
      s:='Limits:';
      for l:=2 to 4 do
      begin
        s:=s+'  '+NuRelName(l)+' '+NStr0(NuRelUsed(l,0));
        if Limit(l)<rows then s:=s+'/'+NStr(Limit(l));
      end;
      OutTextXY(4,y,s);
      SetColor(DarkGray);
      OutTextXY(4,y+12,'Share Intel also uses a Safe Passage slot, a Full Alliance one at each level.');
      SetColor(LightGreen);  OutTextXY(4,y+28,'green');
      SetColor(LightGray);   OutTextXY(4+6*8,y+28,'= both offer Safe Passage or more (peace)');
      SetColor(LightCyan);   OutTextXY(4+50*8,y+28,'cyan');
      SetColor(LightGray);   OutTextXY(4+55*8,y+28,'= allied');
      SetColor(Yellow);      OutTextXY(4,y+40,'[X]');
      SetColor(LightGray);   OutTextXY(4+4*8,y+40,'= changed here, sent with the turn');
      SetColor(DarkGray);    OutTextXY(4+41*8,y+40,'(x)');
      SetColor(LightGray);   OutTextXY(4+45*8,y+40,'= level the host has now');
      if msg<>'' then begin SetColor(LightRed); OutTextXY(4,y+56,msg) end;
    end;

  procedure DrawAll;
    var n,l : int;
    begin
      ClearDevice;
      SetLineStyle(SolidLn,0,NormWidth);
      SetColor(White);
      OutTextXY(0,0,'Turn '+NStr(TTurn^.turn));
      OutTextXY(640-18*8,0,'D I P L O M A C Y');
      Line(640-18*8,9,637-8,9);
      SetColor(LightGray);
      if canEdit then
      begin
        OutTextXY(0,14,'Up/Down - player   Left/Right - level we offer   Esc - leave');
        SetColor(White);
        OutTextXY(0,14,'Up/Down            Left/Right                    Esc');
      end
      else OutTextXY(0,14,'View only.   Esc - leave');
      SetColor(LightGray);
      OutTextXY(4,36,'Race');
      OutTextXY(18*8,36,'Player');
      for l:=-1 to 4 do OutTextXY(LX[l]*8,36,LN[l]);
      OutTextXY(66*8,36,'they offer');
      Line(0,28,639,28);
      Line(0,48,639,48);
      for n:=1 to rows do DrawRow(n);
      DrawFoot;
    end;

  procedure SetLevel (r,l:int);
    var lv : int;
        k  : word;
    begin
      msg:='';
      if (l<-1) or (l>4) then Exit;
      with NuRel[r] do
      begin
        for lv:=4 downto 2 do              { a higher level needs a free slot at every level below it }
          if (l>=lv) and (lnew<lv) and (NuRelUsed(lv,r)>=Limit(lv)) then
          begin
            if Limit(lv)=0 then msg:='This game allows no '+NuRelName(lv)+' offers.'
            else msg:=NuRelName(lv)+' limit reached ('+NStr(Limit(lv))+'). Lower another offer first.';
            Exit;
          end;
        if (lto>=4) and (lnew>=4) and (l<4) then
        begin
          msg:='Break the alliance? The host announces this to all players.  Y - yes';
          DrawFoot;
          k:=ReadKey;
          msg:='';
          if (k<>ord('y')) and (k<>ord('Y')) then Exit;
        end;
        lnew:=l;
      end;
    end;

  begin
    if not (Addon.NU and NuInfo) then Exit;
    MouseOff;
    MouseDisabled:=True;
    mx:=MouseX; my:=MouseY;
    OpenData(f,'RACE.NM',Yes);
    Seek(f,11*30);
    BlockRead(f,RName,11*20);
    CloseData(f);
    rows:=0;
    for i:=1 to 11 do
      if NuRel[i].known and (i<>player) then begin inc(rows); row[rows]:=i end;
    canEdit:=RWMode and NuHasRel;
    NuRelLoad(addir+'VPA64DIP.INI',TTurn^.turn);
    cur:=1;
    msg:='';
    if not NuHasRel then msg:='No diplomacy data yet: it comes with the next turn fetched by c2nu.pl 0.4.22 or later.';
    DrawAll;
    repeat
      chh:=ReadKey;
      if (rows>0) then
      case chh of
        $4800 : if cur>1 then begin dec(cur); DrawRow(cur+1); DrawRow(cur) end;
        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur) end;
        $4B00 : if canEdit then begin SetLevel(row[cur],NuRel[row[cur]].lnew-1); DrawRow(cur); DrawFoot end;
        $4D00 : if canEdit then begin SetLevel(row[cur],NuRel[row[cur]].lnew+1); DrawRow(cur); DrawFoot end;
      end;
    until chh=27;
    if canEdit then NuRelSave(addir+'VPA64DIP.INI',TTurn^.turn);
    DrawRightScreen;
    MoveMouseTo(mx,my);
    MouseDisabled:=False;
    MouseOn;
    ResetMouse;
    if lock<>0 then begin force:=lock; ForceKey:=13 end;
    ch:=2;		{ redraw map }
  end;

End.""", s)
save(f, s)

f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, "{f10}	$4400	: WriteScores;", "{f10}	$4400	: WriteScores;\n{~d}	$2000	: NuDiplomacy;         {4.1.21}", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "{f10}   $4400   : Exit;", "{f10}   $4400   : Exit;\n{~d}    $2000   : if Addon.NU then Exit;   {4.1.21: diplomacy}", s)
save(f, s)


# =====================================================================
# 4.1.22: planets.nu - score table with ship limit, build points and the
# military score (N in the score screen); messages and a note for each
# player in the diplomacy screen (Enter)
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.21';", "Version = '4.1.22';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "procedure NuDiplomacy;         {4.1.21}\n", "procedure NuDiplomacy;         {4.1.21}\nprocedure NuTable;             {4.1.22}\n", s)
s = lit(f, "	ord('-'),ord('_')\n		: if KbdFlags and KbdShft=0 then", "	ord('n'),ord('N')       {4.1.22}\n		: if Addon.NU and NuInfo then begin NuTable; DrawFirst end;\n	ord('-'),ord('_')\n		: if KbdFlags and KbdShft=0 then", s)

# ---- chat inside the diplomacy screen
s = lit(f, """  procedure SetLevel (r,l:int);
    var lv : int;
        k  : word;""", r"""  { 4.1.22: the messages from and to one player (VPA64CHAT.TXT written by
    c2nu), messages waiting to be sent (VPA64CHAT.OUT) and a note of one's own
    (VPA64NOTE.INI) }
  procedure Chat (r:int);
    const MaxM = 200;
          W    = 52;                        { characters in one line of a message }
    type  TMsg = record
                   dir  : char;             { I in, O out, P public, Q queued }
                   turn : int;
                   date : string[16];
                   txt  : AnsiString;
                 end;
    var   m      : array [1..MaxM] of TMsg;
          n,top  : int;
          note   : string[60];
          k      : word;
          inp    : AnsiString;
          rs     : string[20];

    function Field (var l:AnsiString) : AnsiString;
      var p : int;
      begin
        p:=Pos(#9,l);
        if p=0 then p:=Length(l)+1;
        Field:=Copy(l,1,p-1);
        Delete(l,1,p);
      end;

    procedure Load;
      var t    : text;
          l,a  : AnsiString;
          d    : char;
          tu,ra,code,pass : int;
          fm   : byte;
      begin
        n:=0;
        for pass:=1 to 3 do
        begin
          if IOResult<>0 then ;
          fm:=FileMode; FileMode:=0;
          case pass of
            1 : Assign(t,addir+'VPA64CHAT.TXT');
            2 : Assign(t,addir+'VPA64CHAT.SNT');
            3 : Assign(t,addir+'VPA64CHAT.OUT');
          end;
          {$I-} Reset(t); {$I+}
          FileMode:=fm;
          if IOResult<>0 then Continue;
          while not Eof(t) do
          begin
            {$I-} ReadLn(t,l); {$I+}
            if IOResult<>0 then Break;
            if pass=1 then
            begin
              a:=Field(l);                              { id }
              Val(Field(l),tu,code);
              a:=Field(l);                              { date }
              d:=(Field(l)+' ')[1];
            end
            else begin
              Val(Field(l),tu,code);
              a:='';
              if pass=2 then d:='O' else d:='Q';
              if (pass=2) and (tu<>TTurn^.turn) then Continue;  { older ones come back with the turn }
            end;
            Val(Field(l),ra,code);
            if (ra<>r) or (l='') or (n>=MaxM) then Continue;
            inc(n);
            m[n].dir:=d; m[n].turn:=tu; m[n].date:=Copy(a,1,16); m[n].txt:=l;
          end;
          Close(t);
        end;
      end;

    procedure LoadNote;
      var t : text;
          l : string;
          p,ra,code : int;
          fm : byte;
      begin
        note:='';
        if IOResult<>0 then ;
        fm:=FileMode; FileMode:=0;
        Assign(t,addir+'VPA64NOTE.INI'); {$I-} Reset(t); {$I+}
        FileMode:=fm;
        if IOResult<>0 then Exit;
        while not Eof(t) do
        begin
          {$I-} ReadLn(t,l); {$I+}
          if IOResult<>0 then Break;
          p:=Pos('=',l);
          if p=0 then Continue;
          Val(Copy(l,1,p-1),ra,code);
          if (code=0) and (ra=r) then note:=Copy(l,p+1,60);
        end;
        Close(t);
      end;

    procedure SaveNote;
      var t,o : text;
          l   : string;
          p,ra,code : int;
          have : boolean;
      begin
        if IOResult<>0 then ;
        Assign(o,addir+'VPA64NOTE.NEW'); {$I-} Rewrite(o); {$I+}
        if IOResult<>0 then Exit;
        have:=No;
        Assign(t,addir+'VPA64NOTE.INI'); {$I-} Reset(t); {$I+}
        if IOResult=0 then
        begin
          while not Eof(t) do
          begin
            {$I-} ReadLn(t,l); {$I+}
            if IOResult<>0 then Break;
            p:=Pos('=',l);
            Val(Copy(l,1,p-1),ra,code);
            if (p>0) and (code=0) and (ra=r) then
            begin
              if note<>'' then WriteLn(o,r,'=',note);
              have:=Yes;
            end
            else WriteLn(o,l);
          end;
          Close(t);
          {$I-} Erase(t); {$I+}
          if IOResult<>0 then ;
        end;
        if (not have) and (note<>'') then WriteLn(o,r,'=',note);
        Close(o);
        {$I-} Rename(o,addir+'VPA64NOTE.INI'); {$I+}
        if IOResult<>0 then ;
      end;

    { line number "want" of the text, broken at blanks; the result of the
      function is the number of lines of the text }
    function Wrap (const s:AnsiString; want:int; var res:string) : int;
      var p,e,cnt,b : int;
      begin
        p:=1; cnt:=0; res:='';
        while p<=Length(s) do
        begin
          e:=p+W-1;
          if e>=Length(s) then e:=Length(s)
          else begin
            b:=e;
            while (b>p) and (s[b+1]<>' ') and (s[b]<>' ') do dec(b);
            if b>p then e:=b;
          end;
          inc(cnt);
          if cnt=want then res:=Copy(s,p,e-p+1);
          p:=e+1;
          while (p<=Length(s)) and (s[p]=' ') do inc(p);
        end;
        if cnt=0 then cnt:=1;
        Wrap:=cnt;
      end;

    function Lines (const s:AnsiString) : int;      { lines a message needs }
      var dummy : string;
      begin
        Lines:=Wrap(s,0,dummy);
      end;

    procedure Draw;
      var i,j,y,h,x,cnt,first : int;
          s : string[80];
          wl : string;
      begin
        ClearDevice;
        SetLineStyle(SolidLn,0,NormWidth);
        SetColor(RaceColor[r]);
        OutTextXY(0,0,rs);
        SetColor(LightGray);
        OutTextXY((Length(rs)+2)*8,0,NuRel[r].name);
        SetColor(White);
        OutTextXY(640-16*8,0,'M E S S A G E S');
        Line(640-16*8,9,637-8,9);
        SetColor(LightGray);
        OutTextXY(0,14,'Note: ');
        SetColor(Yellow);
        OutTextXY(6*8,14,note);
        SetColor(DarkGray);
        Line(0,26,639,26);
        Line(0,440,639,440);
        { the newest messages that fit, counted back from "top" }
        y:=436; first:=top+1;
        for i:=top downto 1 do
        begin
          h:=Lines(m[i].txt)*10+14;
          if y-h<30 then Break;
          dec(y,h); first:=i;
        end;
        y:=30;
        for i:=first to top do
        begin
          cnt:=Lines(m[i].txt);
          if m[i].dir in ['O','Q'] then x:=639-(W+2)*8 else x:=0;
          case m[i].dir of
            'O' : SetColor(LightGreen);
            'Q' : SetColor(Yellow);
            'P' : SetColor(DarkGray);
            else  SetColor(LightCyan);
          end;
          Rectangle(x,y,x+(W+2)*8-1,y+cnt*10+11);
          s:='T'+NStr0(m[i].turn);
          if m[i].date<>'' then s:=s+'  '+m[i].date;
          case m[i].dir of
            'Q' : s:=s+'  waiting for the upload';
            'P' : s:=s+'  to all';
          end;
          OutTextXY(x+8,y+2,s);
          if m[i].dir='P' then SetColor(LightGray) else SetColor(White);
          for j:=0 to cnt-1 do
          begin
            Wrap(m[i].txt,j+1,wl);
            OutTextXY(x+8,y+11+j*10,wl);
          end;
          inc(y,cnt*10+14);
        end;
        if n=0 then begin SetColor(LightGray); OutTextXY(8,40,'No messages.') end;
        SetColor(LightGray);
        OutTextXY(0,468,'Enter - write   N - note   PgUp/PgDn - older/newer   Esc - back');
        SetColor(White);
        OutTextXY(0,468,'Enter           N          PgUp/PgDn                 Esc');
        if first>1 then begin SetColor(DarkGray); OutTextXY(640-11*8,14,'more: PgUp') end;
      end;

    procedure Write1;
      var t : text;
          kk : word;
      begin
        inp:='';
        repeat
          Clear(0,444,639,479);
          SetColor(Yellow);
          OutTextXY(0,444,'> '+Copy(inp,1,76));
          OutTextXY(0,454,'  '+Copy(inp,77,76));
          OutTextXY(0,464,'  '+Copy(inp,153,76)+'_');
          SetColor(LightGray);
          OutTextXY(640-30*8,474-8,'Enter - queue   Esc - cancel');
          kk:=ReadKey;
          if (kk>=32) and (kk<=255) and (Length(inp)<228) then inp:=inp+chr(kk)
          else if (kk=8) and (inp<>'') then Delete(inp,Length(inp),1);
        until (kk=13) or (kk=27);
        if (kk=13) and (inp<>'') then
        begin
          if IOResult<>0 then ;
          Assign(t,addir+'VPA64CHAT.OUT');
          {$I-} Append(t); {$I+}
          if IOResult<>0 then begin {$I-} Rewrite(t); {$I+} end;
          if IOResult=0 then
          begin
            WriteLn(t,TTurn^.turn,#9,r,#9,inp);
            Close(t);
          end;
        end;
      end;

    begin
      rs:=RName[r]; Trim(rs);
      Load; LoadNote;
      top:=n;
      Draw;
      repeat
        k:=ReadKey;
        case k of
          $4900 : if top>1 then begin dec(top); Draw end;
          $5100 : if top<n then begin inc(top); Draw end;
          13    : if canEdit then begin Write1; Load; top:=n; Draw end;
          ord('n'),ord('N')
                : begin
                    Clear(0,12,639,24);
                    SetColor(LightGray); OutTextXY(0,14,'Note: ');
                    note:=GetStrMore(6*8,14,40,Copy(note,1,40));
                    SaveNote; Draw;
                  end;
        end;
      until k=27;
    end;

  procedure SetLevel (r,l:int);
    var lv : int;
        k  : word;""", s)
s = lit(f, "        $4D00 : if canEdit then begin SetLevel(row[cur],NuRel[row[cur]].lnew+1); DrawRow(cur); DrawFoot end;\n",
           "        $4D00 : if canEdit then begin SetLevel(row[cur],NuRel[row[cur]].lnew+1); DrawRow(cur); DrawFoot end;\n        13    : begin Chat(row[cur]); DrawAll end;     {4.1.22}\n", s)
s = lit(f, "        OutTextXY(0,14,'Up/Down - player   Left/Right - level we offer   Esc - leave');\n        SetColor(White);\n        OutTextXY(0,14,'Up/Down            Left/Right                    Esc');",
           "        OutTextXY(0,14,'Up/Down - player   Left/Right - level we offer   Enter - messages   Esc - leave');\n        SetColor(White);\n        OutTextXY(0,14,'Up/Down            Left/Right                    Enter              Esc');", s)
s = lit(f, "      else OutTextXY(0,14,'View only.   Esc - leave');", "      else OutTextXY(0,14,'View only.   Enter - messages   Esc - leave');", s)

# ---- the planets.nu score table
s = lit(f, "\nEnd.", r"""
{ 4.1.22: planets.nu score table - ship limit, build queue, priority points and
  the military score with its change for every player (c2nu 0.4.25, [SCORES]) }
procedure NuTable;
  var RName  : array [1..11,1..20] of char;
      f      : file;
      row    : array [1..11] of byte;
      rows,cur,i,j,ships,lim,idle,nb : int;
      chh    : word;
      s      : string[80];

  { the worth of a ship in the military score: megacredits + 5 x minerals }
  function HullWorth (h:int; best:boolean) : long;
    var v : long;
        e,w,t : int;
    begin
      v:=long(Hulls[h].cost)+5*(long(Hulls[h].T)+Hulls[h].D+Hulls[h].M);
      if best then begin e:=9; w:=10; t:=10 end else begin e:=1; w:=1; t:=1 end;
      v:=v+long(Hulls[h].engines)*(long(Engines[e].cost)+5*(long(Engines[e].T)+Engines[e].D+Engines[e].M));
      if best then
      begin
        v:=v+long(Hulls[h].weapons)*(long(Beams[w].cost)+5*(long(Beams[w].T)+Beams[w].D+Beams[w].M));
        v:=v+long(Hulls[h].launchers)*(long(Torps[t].tcost)+5*(long(Torps[t].T)+Torps[t].D+Torps[t].M));
      end;
      HullWorth:=v;
    end;

  procedure Guess (r:int);
    var d,lo,hi,big : long;
        k,h,cnt : int;
        ss : string[80];
        hn : string[20];
    begin
      Clear(0,300,639,360);
      d:=NuScore[r,6];
      SetColor(LightGray);
      if d<=0 then
      begin
        if d<0 then OutTextXY(4,304,'Military score fell by '+NStr0(-d)+': ships or defense lost, or mines swept or decayed.')
        else OutTextXY(4,304,'Military score unchanged.');
        Exit;
      end;
      OutTextXY(4,304,'Military score rose by '+NStr0(d)+'. One new war ship of this size could be:');
      ss:=''; cnt:=0; big:=0;
      for k:=1 to 20 do
      begin
        h:=RaceHull[r,k];
        if (h<1) or (h>NUM_HULLS) then Continue;
        if (Hulls[h].weapons=0) and (Hulls[h].launchers=0) and (Hulls[h].bays=0) then Continue;
        lo:=HullWorth(h,No); hi:=HullWorth(h,Yes);
        if hi>big then big:=hi;
        if (d>=lo) and (d<=hi) and (cnt<4) then
        begin
          hn:=Hulls[h].name; Trim(hn);
          if ss<>'' then ss:=ss+', ';
          ss:=ss+hn;
          inc(cnt);
        end;
      end;
      SetColor(White);
      if ss<>'' then OutTextXY(4,316,Copy(ss,1,78))
      else if d>big then OutTextXY(4,316,'more than one ship (or ships plus defense, fighters, torpedoes, mines)')
      else OutTextXY(4,316,'no hull fits - defense, fighters, torpedoes or mines');
      SetColor(DarkGray);
      OutTextXY(4,330,'Estimate: megacredits + 5 x minerals of hull, engines and weapons. Defense,');
      OutTextXY(4,340,'base fighters and mine fields count half; torpedoes and fighters count too.');
    end;

  procedure DrawRow (n:int);
    var r,y,k : int;
        s1 : string[20];
    begin
      r:=row[n];
      y:=92+(n-1)*16;
      Clear(1,y-4,638,y+11);
      s1:=RName[r]; Trim(s1);
      SetColor(RaceColor[r]);
      OutTextXY(4,y,s1);
      SetColor(IIF(r=player,White,LightGray));
      for k:=1 to 5 do OutTextXY((16+k*8)*8-Length(NStr0(NuScore[r,k]))*8,y,NStr0(NuScore[r,k]));
      if NuScore[r,6]>0 then begin SetColor(LightRed); s1:='+'+NStr0(NuScore[r,6]) end
      else if NuScore[r,6]<0 then begin SetColor(LightGreen); s1:=NStr0(NuScore[r,6]) end
      else begin SetColor(DarkGray); s1:='0' end;
      OutTextXY(66*8-Length(s1)*8,y,s1);
      SetColor(IIF(r=player,White,LightGray));
      OutTextXY(72*8-Length(NStr0(NuScore[r,7]))*8,y,NStr0(NuScore[r,7]));
      if NuScore[r,8]<>0 then
      begin
        s1:=NStr0(NuScore[r,8]); if NuScore[r,8]>0 then s1:='+'+s1;
        SetColor(DarkGray);
        OutTextXY(78*8-Length(s1)*8,y,s1);
      end;
      if n=cur then begin SetColor(White); Rectangle(2,y-4,637,y+11) end;
    end;

  begin
    if not (Addon.NU and NuInfo) then Exit;
    OpenData(f,'RACE.NM',Yes);
    Seek(f,11*30);
    BlockRead(f,RName,11*20);
    CloseData(f);
    rows:=0; ships:=0; cur:=1;
    for i:=1 to 11 do
      if (NuScore[i,1]<>0) or (NuScore[i,2]<>0) or (NuScore[i,3]<>0) or (NuScore[i,4]<>0) then
      begin
        inc(rows); row[rows]:=i;
        if i=player then cur:=rows;
        inc(ships,NuScore[i,3]+NuScore[i,4]);
      end;
    idle:=0; nb:=0;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (base[i]<>nil) and (base[i]^.owner=player) then
        begin
          inc(nb);
          if base[i]^.cHl=0 then inc(idle);
        end;
    ClearDevice;
    SetLineStyle(SolidLn,0,NormWidth);
    SetColor(White);
    OutTextXY(0,0,'Turn '+NStr(TTurn^.turn));
    OutTextXY(640-18*8,0,'N U   T A B L E');
    Line(640-18*8,9,637-8,9);
    if not NuHasScore then
    begin
      SetColor(LightRed);
      OutTextXY(4,40,'No score data yet: it comes with the next turn fetched by c2nu.pl 0.4.25 or later.');
    end
    else begin
      lim:=NuSetInt('shiplimit');
      SetColor(LightGray);
      s:='Ships in the game: '+NStr0(ships);
      if lim>0 then s:=s+' of '+NStr0(lim);
      OutTextXY(4,20,s);
      if lim>0 then
        if ships>=lim then begin SetColor(Yellow); OutTextXY((Length(s)+3)*8,20,'SHIP LIMIT REACHED') end
        else begin SetColor(LightGreen); OutTextXY((Length(s)+3)*8,20,NStr0(lim-ships)+' to go') end;
      SetColor(LightGray);
      if NuSetOn('planetaryproductionqueue') then s:='Queue: planetary production queue (PPQ)'
      else if NuSetOn('productionqueue') then s:='Queue: production queue (PQ)'
      else s:='Queue: classic (priority build points)';
      OutTextXY(4,32,s+'      Your points: '+NStr0(NuMyPP));
      s:='Your starbases: '+NStr0(nb)+', without a build order: '+NStr0(idle);
      if NuSetOn('productionqueue') and (idle>0) and (NuSetInt('productionstarbasereward')>0) then
        s:=s+'  (+'+NStr0(NuSetInt('productionstarbasereward'))+' points each once the limit is reached)';
      OutTextXY(4,44,s);
      if (not NuSetOn('productionqueue')) and (NuMyPP>20) then
      begin
        SetColor(Yellow);
        OutTextXY(4,56,'More than 20 points: give a base a PBx code, or the next base in the queue spends them.');
      end;
      SetColor(LightGray);
      OutTextXY(4,72,'Race                 Planets   Bases   WarSh. Freight Military   change  Points');
      Line(0,66,639,66); Line(0,84,639,84);
      for i:=1 to rows do DrawRow(i);
      if rows>0 then Guess(row[cur]);
      SetColor(LightGray);
      OutTextXY(0,468,'Up/Down - player   Esc - back to the scores');
      SetColor(White);
      OutTextXY(0,468,'Up/Down            Esc');
    end;
    repeat
      chh:=ReadKey;
      if rows>0 then
      case chh of
        $4800 : if cur>1 then begin dec(cur); DrawRow(cur+1); DrawRow(cur); Guess(row[cur]) end;
        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur); Guess(row[cur]) end;
      end;
    until (chh=27) or (chh=ord('n')) or (chh=ord('N'));
  end;

End.""", s)
save(f, s)


# =====================================================================
# 4.1.23: planets.nu - score ("inventory") column, victory bonuses and the
# next goal in the NU table; advantages of every race (A)
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.22';", "Version = '4.1.23';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "procedure NuTable;             {4.1.22}\n", "procedure NuTable;             {4.1.22}\nprocedure NuAdvList (r0:int);  {4.1.23}\n", s)

# the advantages list, placed before NuDiplomacy
s = lit(f, """{ 4.1.21: planets.nu diplomacy. One line for each other player; the level we""", r"""{ 4.1.23: the advantages a race can have (VPA64NU.INI: [RACEADV], [ADVINFO],
  [ADVANTAGES]). For the own race the active ones are marked; of the other
  players only the advantages that are part of the race are certain. }
procedure NuAdvList (r0:int);
  const MaxA = 300;
        PerPage = 24;
  var   RName  : array [1..11,1..20] of char;
        f      : file;
        name   : array [1..MaxA] of string[40];
        val_   : array [1..MaxA] of int;
        flag   : array [1..MaxA] of byte;       { bit 0 active for us, bit 1 part of the race }
        desc   : array [1..MaxA] of AnsiString;
        list   : array [1..MaxA] of int;
        n,cur,top,r,i : int;
        k      : word;

  procedure LoadAll;
    var t   : text;
        l,sec,a : AnsiString;
        p,id,code,i : int;
        fm  : byte;
    begin
      for i:=1 to MaxA do begin name[i]:=''; val_[i]:=0; flag[i]:=0; desc[i]:='' end;
      if IOResult<>0 then ;
      fm:=FileMode; FileMode:=0;
      Assign(t,NuIniName); {$I-} Reset(t); {$I+}
      FileMode:=fm;
      if IOResult<>0 then Exit;
      sec:='';
      while not Eof(t) do
      begin
        {$I-} ReadLn(t,l); {$I+}
        if IOResult<>0 then Break;
        if (l<>'') and (l[1]='[') then begin sec:=UpCase(Copy(l,2,Pos(']',l)-2)); Continue end;
        if (l='') or (l[1]=';') then Continue;
        if (sec<>'ADVANTAGES') and (sec<>'ADVINFO') then Continue;
        p:=Pos('=',l);
        if p=0 then Continue;
        a:=Copy(l,1,p-1);
        while (a<>'') and (a[Length(a)]=' ') do Delete(a,Length(a),1);
        Val(a,id,code);
        if (code<>0) or (id<1) or (id>MaxA) then Continue;
        Delete(l,1,p);
        while (l<>'') and (l[1]=' ') do Delete(l,1,1);
        if sec='ADVANTAGES' then
        begin                                   { Yes / No ; name }
          if UpCase(Copy(l,1,1))='Y' then flag[id]:=flag[id] or 1;
          p:=Pos(';',l);
          if p>0 then
          begin
            Delete(l,1,p);
            while (l<>'') and (l[1]=' ') do Delete(l,1,1);
            name[id]:=Copy(l,1,40);
          end;
        end
        else begin                              { points|B or -|description }
          p:=Pos('|',l);
          Val(Copy(l,1,p-1),val_[id],code);
          Delete(l,1,p);
          if Copy(l,1,1)='B' then flag[id]:=flag[id] or 2;
          p:=Pos('|',l);
          Delete(l,1,p);
          desc[id]:=l;
        end;
      end;
      Close(t);
    end;

  procedure LoadRace;
    var t   : text;
        l,sec : AnsiString;
        p,id,code,pass,i : int;
        fm  : byte;
        tmp : array [1..MaxA] of int;
        m   : int;
    begin
      n:=0; m:=0;
      if IOResult<>0 then ;
      fm:=FileMode; FileMode:=0;
      Assign(t,NuIniName); {$I-} Reset(t); {$I+}
      FileMode:=fm;
      if IOResult<>0 then Exit;
      sec:='';
      while not Eof(t) do
      begin
        {$I-} ReadLn(t,l); {$I+}
        if IOResult<>0 then Break;
        if (l<>'') and (l[1]='[') then begin sec:=UpCase(Copy(l,2,Pos(']',l)-2)); Continue end;
        if (sec<>'RACEADV') or (l='') or (l[1]=';') then Continue;
        p:=Pos('=',l);
        Val(Copy(l,1,p-2),id,code);
        if (code<>0) or (id<>r) then Continue;
        Delete(l,1,p);
        l:=l+',';
        while l<>'' do
        begin
          p:=Pos(',',l);
          while (l<>'') and (l[1]=' ') do begin Delete(l,1,1); dec(p) end;
          Val(Copy(l,1,p-1),id,code);
          if (code=0) and (id>=1) and (id<=MaxA) and (m<MaxA) then begin inc(m); tmp[m]:=id end;
          Delete(l,1,p);
        end;
      end;
      Close(t);
      { active ones first, then those that belong to the race, then the rest }
      for pass:=1 to 3 do
        for i:=1 to m do
        begin
          id:=tmp[i];
          if ((pass=1) and (r=player) and (flag[id] and 1<>0)) or
             ((pass=2) and not ((r=player) and (flag[id] and 1<>0)) and (flag[id] and 2<>0)) or
             ((pass=3) and not ((r=player) and (flag[id] and 1<>0)) and (flag[id] and 2=0)) then
          begin inc(n); list[n]:=id end;
        end;
    end;

  procedure Draw;
    var y,j,id,sum,p,e,b,ln : int;
        s : string[80];
        d : AnsiString;
    begin
      ClearDevice;
      SetLineStyle(SolidLn,0,NormWidth);
      s:=RName[r]; Trim(s);
      SetColor(RaceColor[r]);
      OutTextXY(0,0,s);
      SetColor(White);
      OutTextXY(640-20*8,0,'A D V A N T A G E S');
      Line(640-20*8,9,637-8,9);
      sum:=0;
      for j:=1 to n do if flag[list[j]] and 1<>0 then inc(sum,val_[list[j]]);
      SetColor(LightGray);
      if r=player then OutTextXY(0,14,'Your race. Active advantages: '+NStr0(sum)+' points.   * = active   B = part of the race')
      else OutTextXY(0,14,'B = part of the race. Which of the others this player has is not in the turn data.');
      Line(0,26,639,26);
      if n=0 then OutTextXY(4,40,'No data: it comes with the next turn fetched by c2nu.pl 0.4.26 or later.');
      for j:=top to Min(n,top+PerPage-1) do
      begin
        id:=list[j];
        y:=32+(j-top)*13;
        if (r=player) and (flag[id] and 1<>0) then begin SetColor(LightGreen); OutTextXY(4,y,'*') end
        else if flag[id] and 2<>0 then begin SetColor(LightCyan); OutTextXY(4,y,'B') end;
        if (flag[id] and 3)<>0 then SetColor(White) else SetColor(LightGray);
        if (r=player) and (flag[id] and 1=0) then SetColor(DarkGray);
        OutTextXY(3*8,y,name[id]);
        OutTextXY(50*8-Length(NStr0(val_[id]))*8,y,NStr0(val_[id]));
        if j=cur then begin SetColor(White); Rectangle(2,y-3,400,y+9) end;
      end;
      SetColor(DarkGray);
      Line(0,352,639,352);
      if (cur>=1) and (cur<=n) then
      begin
        d:=desc[list[cur]];
        SetColor(Yellow);
        OutTextXY(4,358,name[list[cur]]);
        SetColor(LightGray);
        p:=1; ln:=0;
        while (p<=Length(d)) and (ln<8) do
        begin
          e:=p+77;
          if e>=Length(d) then e:=Length(d)
          else begin
            b:=e;
            while (b>p) and (d[b+1]<>' ') and (d[b]<>' ') do dec(b);
            if b>p then e:=b;
          end;
          OutTextXY(4,372+ln*10,Copy(d,p,e-p+1));
          inc(ln);
          p:=e+1;
          while (p<=Length(d)) and (d[p]=' ') do inc(p);
        end;
      end;
      SetColor(LightGray);
      OutTextXY(0,468,'Up/Down - advantage   Left/Right - other race   Home - your race   Esc - back');
      SetColor(White);
      OutTextXY(0,468,'Up/Down               Left/Right                Home               Esc');
    end;

  procedure SetRace (nr:int);
    begin
      if nr<1 then nr:=11;
      if nr>11 then nr:=1;
      r:=nr; LoadRace; cur:=1; top:=1; Draw;
    end;

  begin
    if not (Addon.NU and NuInfo) then Exit;
    OpenData(f,'RACE.NM',Yes);
    Seek(f,11*30);
    BlockRead(f,RName,11*20);
    CloseData(f);
    LoadAll;
    if (r0<1) or (r0>11) then r0:=player;
    SetRace(r0);
    repeat
      k:=ReadKey;
      case k of
        $4800 : if cur>1 then begin dec(cur); if cur<top then top:=cur; Draw end;
        $5000 : if cur<n then begin inc(cur); if cur>=top+PerPage then top:=cur-PerPage+1; Draw end;
        $4900 : begin cur:=Max(1,cur-PerPage); top:=Max(1,top-PerPage); Draw end;
        $5100 : if n>0 then begin cur:=Min(n,cur+PerPage); if cur>=top+PerPage then top:=cur-PerPage+1; Draw end;
        $4B00 : SetRace(r-1);
        $4D00 : SetRace(r+1);
        $4700 : SetRace(player);
      end;
    until k=27;
  end;

{ 4.1.21: planets.nu diplomacy. One line for each other player; the level we""", s)

# diplomacy: key A
s = lit(f, "        13    : begin Chat(row[cur]); DrawAll end;     {4.1.22}\n",
           "        13    : begin Chat(row[cur]); DrawAll end;     {4.1.22}\n        ord('a'),ord('A') : begin NuAdvList(row[cur]); DrawAll end;   {4.1.23}\n", s)
s = lit(f, "        OutTextXY(0,14,'Up/Down - player   Left/Right - level we offer   Enter - messages   Esc - leave');\n        SetColor(White);\n        OutTextXY(0,14,'Up/Down            Left/Right                    Enter              Esc');",
           "        OutTextXY(0,14,'Up/Down - player  Left/Right - level  Enter - messages  A - advantages  Esc');\n        SetColor(White);\n        OutTextXY(0,14,'Up/Down           Left/Right          Enter             A               Esc');", s)
s = lit(f, "      else OutTextXY(0,14,'View only.   Enter - messages   Esc - leave');", "      else OutTextXY(0,14,'View only.   Enter - messages   A - advantages   Esc - leave');", s)

# NU table: new columns, bonuses, goal
s = lit(f, """      SetColor(IIF(r=player,White,LightGray));
      for k:=1 to 5 do OutTextXY((16+k*8)*8-Length(NStr0(NuScore[r,k]))*8,y,NStr0(NuScore[r,k]));
      if NuScore[r,6]>0 then begin SetColor(LightRed); s1:='+'+NStr0(NuScore[r,6]) end
      else if NuScore[r,6]<0 then begin SetColor(LightGreen); s1:=NStr0(NuScore[r,6]) end
      else begin SetColor(DarkGray); s1:='0' end;
      OutTextXY(66*8-Length(s1)*8,y,s1);
      SetColor(IIF(r=player,White,LightGray));
      OutTextXY(72*8-Length(NStr0(NuScore[r,7]))*8,y,NStr0(NuScore[r,7]));
      if NuScore[r,8]<>0 then
      begin
        s1:=NStr0(NuScore[r,8]); if NuScore[r,8]>0 then s1:='+'+s1;
        SetColor(DarkGray);
        OutTextXY(78*8-Length(s1)*8,y,s1);
      end;""", """      SetColor(IIF(r=player,White,LightGray));
      for k:=1 to 5 do OutTextXY(RE[k]*8-Length(NStr0(NuScore[r,k]))*8,y,NStr0(NuScore[r,k]));
      if NuScore[r,6]>0 then begin SetColor(LightRed); s1:='+'+NStr0(NuScore[r,6]) end
      else if NuScore[r,6]<0 then begin SetColor(LightGreen); s1:=NStr0(NuScore[r,6]) end
      else begin SetColor(DarkGray); s1:='0' end;
      OutTextXY(RE[6]*8-Length(s1)*8,y,s1);
      SetColor(IIF(r=player,White,LightGray));
      OutTextXY(RE[7]*8-Length(NStr0(NuScore[r,9]))*8,y,NStr0(NuScore[r,9]));      {4.1.23: score}
      OutTextXY(RE[8]*8-Length(NStr0(NuScore[r,7]))*8,y,NStr0(NuScore[r,7]));
      if NuScore[r,8]<>0 then
      begin
        s1:=NStr0(NuScore[r,8]); if NuScore[r,8]>0 then s1:='+'+s1;
        SetColor(DarkGray);
        OutTextXY(RE[9]*8-Length(s1)*8,y,s1);
      end;""", s)
s = lit(f, """procedure NuTable;
  var RName  : array [1..11,1..20] of char;""", """procedure NuTable;
  const RE : array [1..9] of byte = (24,30,37,45,54,62,68,74,79);   {4.1.23: right edge of the columns}
  var RName  : array [1..11,1..20] of char;""", s)
s = lit(f, "      OutTextXY(4,72,'Race                 Planets   Bases   WarSh. Freight Military   change  Points');",
           "      OutTextXY(4,72,'Race            Planets Bases WarSh. Freight Military  change Score Points');", s)
# move the estimate block up and add bonuses and goal
s = lit(f, "      Clear(0,300,639,360);\n      d:=NuScore[r,6];", "      Clear(0,272,639,322);\n      d:=NuScore[r,6];", s)
for a, b in (("OutTextXY(4,304,'Military score fell by '", "OutTextXY(4,276,'Military score fell by '"),
             ("else OutTextXY(4,304,'Military score unchanged.');", "else OutTextXY(4,276,'Military score unchanged.');"),
             ("OutTextXY(4,304,'Military score rose by '", "OutTextXY(4,276,'Military score rose by '"),
             ("if ss<>'' then OutTextXY(4,316,Copy(ss,1,78))", "if ss<>'' then OutTextXY(4,288,Copy(ss,1,78))"),
             ("else if d>big then OutTextXY(4,316,", "else if d>big then OutTextXY(4,288,"),
             ("else OutTextXY(4,316,'no hull fits", "else OutTextXY(4,288,'no hull fits"),
             ("OutTextXY(4,330,'Estimate:", "OutTextXY(4,302,'Estimate:"),
             ("OutTextXY(4,340,'base fighters", "OutTextXY(4,312,'base fighters")):
    s = lit(f, a, b, s)
s = lit(f, """      if rows>0 then Guess(row[cur]);
      SetColor(LightGray);
      OutTextXY(0,468,'Up/Down - player   Esc - back to the scores');
      SetColor(White);
      OutTextXY(0,468,'Up/Down            Esc');""", """      if rows>0 then Guess(row[cur]);
      { 4.1.23: the victory bonuses }
      SetColor(LightGray);
      Line(0,326,639,326);
      OutTextXY(4,332,'Bonus                        Owner                 Owner score    My score');
      for i:=1 to 5 do
      begin
        case i of
          1 : begin s:='Technological Accumulator'; j:=11 end;
          2 : begin s:='Biggest Stockpile';         j:=7  end;
          3 : begin s:='Widest Reach';              j:=12 end;
          4 : begin s:='Greatest Warrior';          j:=13 end;
          5 : begin s:='Happy Beings';              j:=14 end;
        end;
        SetColor(LightGray);
        OutTextXY(4,334+i*10,s);
        if (NuBonus[i]>=1) and (NuBonus[i]<=11) then
        begin
          s:=RName[NuBonus[i]]; Trim(s);
          SetColor(RaceColor[NuBonus[i]]);
          OutTextXY(30*8-4,334+i*10,s);
          SetColor(LightGray);
          OutTextXY(63*8-Length(NStr0(NuScore[NuBonus[i],j]))*8,334+i*10,NStr0(NuScore[NuBonus[i],j]));
        end
        else begin SetColor(DarkGray); OutTextXY(30*8-4,334+i*10,'nobody') end;
        SetColor(White);
        OutTextXY(75*8-Length(NStr0(NuScore[player,j]))*8,334+i*10,NStr0(NuScore[player,j]));
      end;
      SetColor(DarkGray);
      OutTextXY(4,396,'Each bonus is worth '+NStr0(NuBonus[0])+' victory points.');
      { 4.1.23: the next goal }
      if NuGoalName<>'' then
      begin
        SetColor(LightGray);
        Line(0,408,639,408);
        OutTextXY(4,414,'Goal: '+NuGoalName+' (level '+NStr0(NuGoal[1])+', '+NStr0(NuGoal[3])+' achievement) - by turn '+NStr0(NuGoal[2])+':');
        j:=4;
        for i:=4 to 7 do
          if NuGoal[i]>0 then
          begin
            case i of
              4 : begin s:='planets ';   ships:=NuScore[player,1] end;
              5 : begin s:='ships ';     ships:=NuScore[player,3]+NuScore[player,4] end;
              6 : begin s:='starbases '; ships:=NuScore[player,2] end;
              7 : begin s:='military ';  ships:=NuScore[player,5] end;
            end;
            s:=s+NStr0(ships)+'/'+NStr0(NuGoal[i]);
            if ships>=NuGoal[i] then SetColor(LightGreen) else SetColor(Yellow);
            OutTextXY(j,428,s);
            inc(j,(Length(s)+3)*8);
          end;
        if NuGoal[8]>0 then begin SetColor(LightGray); OutTextXY(j,428,'battles won '+NStr0(NuGoal[8])) end;
      end;
      SetColor(LightGray);
      OutTextXY(0,468,'Up/Down - player   A - advantages of this race   Esc - back to the scores');
      SetColor(White);
      OutTextXY(0,468,'Up/Down            A                             Esc');""", s)
s = lit(f, """        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur); Guess(row[cur]) end;
      end;
    until (chh=27) or (chh=ord('n')) or (chh=ord('N'));""", """        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur); Guess(row[cur]) end;
        ord('a'),ord('A') : begin NuAdvList(row[cur]); chh:=0; again:=Yes end;   {4.1.23}
      end;
    until (chh=27) or (chh=ord('n')) or (chh=ord('N')) or again;
    until not again;""", s)
s = lit(f, """    idle:=0; nb:=0;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (base[i]<>nil) and (base[i]^.owner=player) then
        begin
          inc(nb);
          if base[i]^.cHl=0 then inc(idle);
        end;
    ClearDevice;""", """    idle:=0; nb:=0;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (base[i]<>nil) and (base[i]^.owner=player) then
        begin
          inc(nb);
          if base[i]^.cHl=0 then inc(idle);
        end;
    repeat                              {4.1.23: drawn again after the advantages list}
    again:=No;
    ships:=0;
    for i:=1 to rows do inc(ships,NuScore[row[i],3]+NuScore[row[i],4]);
    ClearDevice;""", s)
s = lit(f, "      rows,cur,i,j,ships,lim,idle,nb : int;\n      chh    : word;\n      s      : string[80];",
           "      rows,cur,i,j,ships,lim,idle,nb : int;\n      chh    : word;\n      s      : string[80];\n      again  : boolean;", s)
save(f, s)


# =====================================================================
# 4.1.24: hint "N - planets.nu table" on the score screen; help pages for
# the NU table (16), diplomacy (17), messages (18) and advantages (19)
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.23';", "Version = '4.1.24';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "      if Addon.NU and NuInfo then               {4.1.20: Fight or Fail, win condition}\n      begin\n",
           "      if Addon.NU and NuInfo then               {4.1.20: Fight or Fail, win condition}\n      begin\n        SetColor(LightGray); OutTextXY(34*8,0,'N - planets.nu table');   {4.1.24}\n        SetColor(Yellow);    OutTextXY(34*8,0,'N');\n", s)
# NU table
s = lit(f, "        ord('a'),ord('A') : begin NuAdvList(row[cur]); chh:=0; again:=Yes end;   {4.1.23}\n",
           "        ord('a'),ord('A') : begin NuAdvList(row[cur]); chh:=0; again:=Yes end;   {4.1.23}\n        $3B00 : begin helpscr:=16; ClearDevice; Help; helpscr:=7; chh:=0; again:=Yes end;   {4.1.24}\n", s)
s = lit(f, "      OutTextXY(0,468,'Up/Down - player   A - advantages of this race   Esc - back to the scores');\n      SetColor(White);\n      OutTextXY(0,468,'Up/Down            A                             Esc');",
           "      OutTextXY(0,468,'Up/Down - player   A - advantages of this race   F1 - help   Esc - back');\n      SetColor(White);\n      OutTextXY(0,468,'Up/Down            A                             F1          Esc');", s)
# advantages
s = lit(f, "        $4700 : SetRace(player);\n      end;\n    until k=27;",
           "        $4700 : SetRace(player);\n        $3B00 : begin i:=helpscr; helpscr:=19; ClearDevice; Help; helpscr:=i; Draw end;   {4.1.24}\n      end;\n    until k=27;", s)
s = lit(f, "      OutTextXY(0,468,'Up/Down - advantage   Left/Right - other race   Home - your race   Esc - back');\n      SetColor(White);\n      OutTextXY(0,468,'Up/Down               Left/Right                Home               Esc');",
           "      OutTextXY(0,468,'Up/Down - advantage  Left/Right - other race  Home - your race  F1 - help  Esc');\n      SetColor(White);\n      OutTextXY(0,468,'Up/Down              Left/Right               Home              F1         Esc');", s)
# messages
s = lit(f, "          13    : if canEdit then begin Write1; Load; top:=n; Draw end;\n",
           "          13    : if canEdit then begin Write1; Load; top:=n; Draw end;\n          $3B00 : begin helpscr:=18; ClearDevice; Help; helpscr:=17; Draw end;   {4.1.24}\n", s)
s = lit(f, "        OutTextXY(0,468,'Enter - write   N - note   PgUp/PgDn - older/newer   Esc - back');\n        SetColor(White);\n        OutTextXY(0,468,'Enter           N          PgUp/PgDn                 Esc');",
           "        OutTextXY(0,468,'Enter - write   N - note   PgUp/PgDn - older/newer   F1 - help   Esc - back');\n        SetColor(White);\n        OutTextXY(0,468,'Enter           N          PgUp/PgDn                 F1          Esc');", s)
# diplomacy
s = lit(f, "        ord('a'),ord('A') : begin NuAdvList(row[cur]); DrawAll end;   {4.1.23}\n",
           "        ord('a'),ord('A') : begin NuAdvList(row[cur]); DrawAll end;   {4.1.23}\n        $3B00 : begin ClearDevice; Help; DrawAll end;   {4.1.24}\n", s)
s = lit(f, "    cur:=1;\n    msg:='';\n    if not NuHasRel then msg:=", "    cur:=1;\n    helpscr:=17;                {4.1.24}\n    msg:='';\n    if not NuHasRel then msg:=", s)
s = lit(f, "    if canEdit then NuRelSave(addir+'VPA64DIP.INI',TTurn^.turn);\n", "    if canEdit then NuRelSave(addir+'VPA64DIP.INI',TTurn^.turn);\n    helpscr:=0;\n", s)
s = lit(f, "OutTextXY(0,14,'Up/Down - player  Left/Right - level  Enter - messages  A - advantages  Esc');\n        SetColor(White);\n        OutTextXY(0,14,'Up/Down           Left/Right          Enter             A               Esc');",
           "OutTextXY(0,14,'Up/Down - player  Left/Right - level  Enter - messages  A - advantages  F1  Esc');\n        SetColor(White);\n        OutTextXY(0,14,'Up/Down           Left/Right          Enter             A               F1  Esc');", s)
save(f, s)


# =====================================================================
# 4.1.25: RESOURCE.PLN (and other shared files) are found in deep folders
# too; the error message says where VPA64 looked
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.24';", "Version = '4.1.25';", s)
s = lit(f, "      if mustbe then begin Writeln(#13#10'Can''t read file ',name); Halt end\n                     else Exit;\n    OpenFile:=Yes;",
           "      if mustbe then\n      begin\n        Writeln(#13#10'Can''t read file ',name);\n        if (Pos(':',name)=0) and (Pos('\\',name)=0) then WriteSharedPlaces;   {4.1.25}\n        Halt;\n      end\n      else Exit;\n    OpenFile:=Yes;", s)
save(f, s)


# =====================================================================
# 4.1.26: Alt-F11 (common mistakes, second list) crashed in planets.nu games
# with ion storms: the ion cloud check read storms that do not exist (from
# VPA 3.83a; DOS read garbage there, Windows stops), and compared x with y
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.25';", "Version = '4.1.26';", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, """            for j := 1 to 50 do begin
              if (Distance2(ion[j]^.x, ion[j]^.y, ion[i]^.x, ion[j]^.y) <= (ion[j]^.radius*ion[j]^.radius)) then
                 use := use + ion[j]^.voltage;""", """            for j := 1 to 50 do begin
              if ion[j]<>nil then           {4.1.26: was read when nil; y of storm i}
              if (Distance2(ion[j]^.x, ion[j]^.y, ion[i]^.x, ion[i]^.y) <= (ion[j]^.radius*ion[j]^.radius)) then
                 use := use + ion[j]^.voltage;""", s)
save(f, s)


# =====================================================================
# 4.1.27: ion storm drag (all hosts): ship info line, Alt-I moves the
# waypoint against the drag (again = undo), common mistakes red/yellow,
# forecast circles of the storms and drag vectors of own ships on the map
# =====================================================================
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.26';", "Version = '4.1.27';", s)
s = lit(f, "procedure ChangeData (xt:xtype; n:int);\nfunction  IfChanged (xt:xtype; n:int) : boolean;",
"""procedure ChangeData (xt:xtype; n:int);
{ 4.1.27: ion storm drag.  The storms move first (warp^2 ly along their
  heading), then drag the ships in them by 0.75 x warp^2 in the same
  direction - before the ships move.  moves = 1: next turn, 2: the turn after. }
type  TIonDrag = record
        ion,volt,dist,dx,dy,prob : int;
      end;
function  IonDragAt (sx,sy,moves:int; var d:TIonDrag) : boolean;
function  IonFixed (sh:int; var dx,dy:int) : boolean;
procedure IonFixSet (sh,dx,dy:int; on:boolean);
function  IfChanged (xt:xtype; n:int) : boolean;""", s)
s = lit(f, "\nprocedure ChangeData (xt:xtype; n:int);\n  begin\n    dec(n);", r"""
{ 4.1.27: ion storm drag of a position.  planets.nu cloudy storms add up
  (weighted by the distance from the centre), otherwise the strongest storm
  counts; a growing storm from 143 MeV on is taken as 150.  The direction is
  that of the storm whose centre is nearest (cloudy) or the strongest one.
  prob: chance in % that a ship aimed against the drag ends in the gravity
  well of its target, the heading of the storm changing by up to 10 degrees. }
function IonDragAt (sx,sy,moves:int; var d:TIonDrag) : boolean;
  var i,v,best,c,n : int;
      px,py        : long;
      dd,bd        : long;
      g            : real;
  begin
    FillChar(d,SizeOf(d),0);
    IonDragAt:=No;
    best:=0; bd:=0;
    if (TTurn=nil) or (TTurn^.data=nil) then Exit;
    with TTurn^.data^ do
      for i:=1 to 50 do
        if ion[i]<>nil then
          with ion[i]^ do
          begin
            px:=x+Round(Sin(heading*Pi/180.0)*long(warp)*warp*moves);
            py:=y+Round(Cos(heading*Pi/180.0)*long(warp)*warp*moves);
            dd:=Sqr(px-sx)+Sqr(py-sy);
            if dd>long(radius)*radius then Continue;
            if Addon.NU and Addon.NUION then
            begin
              if radius>0 then v:=Round((1-Sqrt(dd)/radius)*voltage) else v:=voltage;
              inc(d.volt,v);
              if (best=0) or (dd<bd) then begin best:=i; bd:=dd end;
            end
            else begin
              v:=voltage;
              if grow and (v>=143) and (v<150) then v:=150;
              if v>d.volt then begin d.volt:=v; best:=i end;
            end;
          end;
    if best=0 then Exit;
    d.ion:=best;
    with TTurn^.data^.ion[best]^ do
    begin
      d.dist:=Round(long(warp)*warp*0.75);
      d.dx:=Round(Sin(heading*Pi/180.0)*d.dist);
      d.dy:=Round(Cos(heading*Pi/180.0)*d.dist);
    end;
    if Gravity then g:=GravityRange+0.5 else g:=0.5;
    n:=0;
    for c:=-10 to 10 do
      if Abs(Sin(c*Pi/180.0)*d.dist)<=g then inc(n);
    d.prob:=Round(n*100/21);
    IonDragAt:=d.volt>=150;
  end;

{ 4.1.27: waypoints moved against the drag (Alt-I), VPA64ION<n>.INI in the
  game directory: "ship = turn,dx,dy".  Only entries of the current turn count. }
const IonFixMax = 400;
      IonFixT   : int = -1;       { turn the list was read for, -1 = not read }
var   IonFixN   : int;
      IonFixL   : array [1..IonFixMax] of record sh,dx,dy : int; end;

function IonT0 (s:string) : string;
  begin
    while (s<>'') and (s[1]=' ') do Delete(s,1,1);
    while (s<>'') and (s[Length(s)]=' ') do Delete(s,Length(s),1);
    IonT0:=s;
  end;

procedure IonFixLoad;
  var t : text;
      l : string;
      p,a,b,c,e,code : int;
      fm : byte;
  begin
    if IonFixT=today then Exit;
    IonFixT:=today; IonFixN:=0;
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(t,addir+'VPA64ION'+plstr+'.INI'); {$I-} Reset(t); {$I+}
    FileMode:=fm;
    if IOResult<>0 then Exit;
    while not Eof(t) and (IonFixN<IonFixMax) do
    begin
      {$I-} ReadLn(t,l); {$I+}
      if IOResult<>0 then Break;
      p:=Pos('=',l);
      if (p=0) or (l[1]=';') then Continue;
      Val(IonT0(Copy(l,1,p-1)),a,code); if code<>0 then Continue;
      Delete(l,1,p); l:=l+',';
      p:=Pos(',',l); Val(IonT0(Copy(l,1,p-1)),e,code); Delete(l,1,p);
      if (code<>0) or (e<>today) then Continue;
      p:=Pos(',',l); Val(IonT0(Copy(l,1,p-1)),b,code); Delete(l,1,p);
      p:=Pos(',',l); Val(IonT0(Copy(l,1,p-1)),c,code);
      inc(IonFixN);
      IonFixL[IonFixN].sh:=a; IonFixL[IonFixN].dx:=b; IonFixL[IonFixN].dy:=c;
    end;
    Close(t);
  end;

function IonFixed (sh:int; var dx,dy:int) : boolean;
  var i : int;
  begin
    IonFixed:=No; dx:=0; dy:=0;
    IonFixLoad;
    for i:=1 to IonFixN do
      if IonFixL[i].sh=sh then
      begin
        dx:=IonFixL[i].dx; dy:=IonFixL[i].dy;
        IonFixed:=Yes; Exit;
      end;
  end;

procedure IonFixSet (sh,dx,dy:int; on:boolean);
  var i,k : int;
      t   : text;
  begin
    IonFixLoad;
    k:=0;
    for i:=1 to IonFixN do if IonFixL[i].sh=sh then k:=i;
    if on then
    begin
      if k=0 then
      begin
        if IonFixN>=IonFixMax then Exit;
        inc(IonFixN); k:=IonFixN;
      end;
      IonFixL[k].sh:=sh; IonFixL[k].dx:=dx; IonFixL[k].dy:=dy;
    end
    else if k>0 then
    begin
      IonFixL[k]:=IonFixL[IonFixN];
      dec(IonFixN);
    end;
    if IOResult<>0 then ;
    Assign(t,addir+'VPA64ION'+plstr+'.INI');
    if IonFixN=0 then begin {$I-} Erase(t); {$I+} if IOResult<>0 then ; Exit end;
    {$I-} Rewrite(t); {$I+}
    if IOResult<>0 then Exit;
    WriteLn(t,'; waypoints moved against ion storm drag (VPA64, Alt-I): ship = turn,dx,dy');
    for i:=1 to IonFixN do
      WriteLn(t,IonFixL[i].sh,' = ',today,',',IonFixL[i].dx,',',IonFixL[i].dy);
    Close(t);
  end;

procedure ChangeData (xt:xtype; n:int);
  begin
    dec(n);""", s)
save(f, s)

# ship info: one line
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "      if ADDON.NU and (turn=today) then WebSweepLine(number,CY0+96); {4.0.28}\n",
           "      stw:=''; stf:=No;      {4.1.27}\n      if ADDON.NU and (turn=today) then WebSweepLine(number,CY0+96); {4.0.28}\n", s)
s = lit(f, """          SetColor(IIF(stf,LightRed,Yellow));
          OutTextXY(MX0,CY0+96,stw);
        end;
      end;
""", """          SetColor(IIF(stf,LightRed,Yellow));
          OutTextXY(MX0,CY0+96,stw);
        end;
      end;
      if (turn=today) and (owner=player) and not ((stw<>'') and stf) then   {4.1.27: ion storm drag}
      begin
        if IonDragAt(x,y,1,idr) then
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          if IonFixed(number,i,j) then
          begin
            SetColor(Yellow);
            OutTextXY(MX0,CY0+96,'Ion aimed '+NStr0(idr.dist)+'ly '+NStr0(idr.prob)+'%');
          end
          else begin
            SetColor(LightRed);
            if idr.volt>=400 then OutTextXY(MX0,CY0+96,'ION VORTEX '+NStr0(idr.volt))
            else OutTextXY(MX0,CY0+96,'ION DRAG '+NStr0(idr.dist)+'ly '+NStr0(idr.prob)+'%');
          end;
        end
        else if (warp>0) and ((wx<>0) or (wy<>0)) and (Abs(wx)<5000) and (Abs(wy)<5000) and
                IonDragAt(x+wx,y+wy,2,idr) then
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(LightRed);
          OutTextXY(MX0,CY0+96,'INTO ION STORM');
        end;
      end;
""", s)
s = lit(f, "procedure ShipInfo;\n  var   stw     : string[24]; {4.1.1}\n        stf     : boolean;",
           "procedure ShipInfo;\n  var   stw     : string[24]; {4.1.1}\n        stf     : boolean;\n        idr     : TIonDrag;   {4.1.27}", s)

# map: forecast circles and drag vectors
s = lit(f, """          SetColor(IIF(showI,IIF(voltage<50,cmIWeak,IIF(voltage<150,cmIMod,cmIDang)),Black));
          DrawWCircle(xx,yy,long(radius)*ratio2 div ratio1);
        end;
""", """          SetColor(IIF(showI,IIF(voltage<50,cmIWeak,IIF(voltage<150,cmIMod,cmIDang)),Black));
          DrawWCircle(xx,yy,long(radius)*ratio2 div ratio1);
        end;

      if (showI or not clr) and (TTurn^.turn=today) then      {4.1.27: the storms next turn, the drag of own ships}
      begin
        for i:=1 to 50 do
          if ion[i]<>nil then
          with ion[i]^ do
            if warp>0 then
            begin
              Abs2Scr(x+Round(Sin(heading*Pi/180.0)*long(warp)*warp),
                      y+Round(Cos(heading*Pi/180.0)*long(warp)*warp),xx,yy);
              SetColor(IIF(showI,IIF(voltage<50,LightGreen,IIF(voltage<150,White,LightRed)),Black));
              DashDotWCircle(xx,yy,long(radius)*ratio2 div ratio1);
            end;
        SetLineStyle(SolidLn,0,NormWidth);
        for i:=1 to NUM_SHIPS do
          if (ship[i]<>nil) and (ship[i]^.owner=player) and (ship[i]^.when=TTurn^.turn) then
            if IonDragAt(ship[i]^.x,ship[i]^.y,1,idr) then
            begin
              Abs2Scr(ship[i]^.x,ship[i]^.y,xx,yy);
              Abs2Scr(ship[i]^.x+idr.dx,ship[i]^.y+idr.dy,x2,y2);
              if IonFixed(i,oxx,oyy) then c:=Yellow else c:=LightRed;
              SetColor(IIF(showI,c,Black));
              Line(xx,yy,x2,y2);
              Circle(x2,y2,2);
            end;
      end;
""", s)
s = lit(f, "        mexptr  : MineExplosionRecordPtr;\n  begin\n    if Addon.NU then NuAddWorms; {4.1.14}",
           "        mexptr  : MineExplosionRecordPtr;\n        idr     : TIonDrag;   {4.1.27}\n  begin\n    if Addon.NU then NuAddWorms; {4.1.14}", s)
save(f, s)

# Alt-I: outside the distance mode it moves the waypoint of the selected ship
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, """begin
  {if (turn<>today) or (distlock=0) then Exit;}
  if (distlock=0) then Exit;
""", """begin
  {if (turn<>today) or (distlock=0) then Exit;}
  if (distlock=0) then begin IonFixShip; Exit end;     {4.1.27}
""", s)
s = lit(f, "procedure IonStormWayPoint;\nvar\n  ion     : iptr;", r"""{ 4.1.27: Alt-I on a selected own ship: the waypoint is moved against the
  drag of the ion storm the ship will be in next turn, so that the ship ends
  where it was aimed.  Pressed again it is moved back. }
procedure IonFixShip;
  var n,dx,dy : int;
      hs      : sptr;
      d       : TIonDrag;
      m       : string[79];
  begin
    if (ltype<>LockS) or (turn<>today) or not RWMode then Exit;
    n:=lock and LockLo;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    if IonFixed(n,dx,dy) then
    begin
      inc(hs^.wx,dx); inc(hs^.wy,dy);
      IonFixSet(n,0,0,No);
      ChangeData(Sh,n);
      m:='Ion storm: waypoint moved back';
    end
    else if IonDragAt(hs^.x,hs^.y,1,d) then
    begin
      dec(hs^.wx,d.dx); dec(hs^.wy,d.dy);
      IonFixSet(n,d.dx,d.dy,Yes);
      ChangeData(Sh,n);
      m:='Ion storm '+NStr0(d.ion)+': aimed '+NStr0(d.dist)+' ly against the drag, '+NStr0(d.prob)+'% sure';
      if hs^.warp=0 then m:=m+' - set a warp!';
    end
    else m:='Ion storm: this ship is not dragged next turn';
    if showT then DrawMap(Yes);
    Clear(0,0,479,24);
    SetColor(Yellow);
    OutTextXY(0,4,m);
    force:=n or LockS;
    ForceKey:=13;
  end;

procedure IonStormWayPoint;
var
  ion     : iptr;""", s)
save(f, s)

# common mistakes: ion storm drag
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "                use := 0;\n                dist2 := 9999;\n                for j := 1 to 50 do begin\n                  if (TTurn^.data^.ion[j]<>nil) then begin           \n                    {OutTextXY(0,30*8,'SHIP: '+NStr0(i)+' X: '+NStr0(x)+' Y: '+NStr0(y)+' ION: '+NStr0(j));}\n                    if InStorm(TTurn^.data^.ion[j], x, y) then begin\n                      if (ADDON.NUION) then begin\n                        xx := TTurn^.data^.ion[j]^.x + Round(sin(TTurn^.data^.ion[j]^.heading*Pi/180.0)\n                                * long(TTurn^.data^.ion[j]^.warp * TTurn^.data^.ion[j]^.warp));\n                        yy := TTurn^.data^.ion[j]^.y + Round(cos(TTurn^.data^.ion[j]^.heading*Pi/180.0)\n                                * long(TTurn^.data^.ion[j]^.warp * TTurn^.data^.ion[j]^.warp));\n                        {dist := Distance2(x,y,xx,yy );}\n                        dist := Sqrt(Sqr(x - xx) + Sqr(y - yy));\n                        use := use + Round((1 - dist / TTurn^.data^.ion[j]^.radius) * TTurn^.data^.ion[j]^.voltage);\n                        if dist < dist2 then begin \n                          nx := j;\n                          ny := TTurn^.data^.ion[j]^.heading;\n                          dist2 := dist;\n                        end;\n                      end else \n                      if (TTurn^.data^.ion[j]^.voltage > use) then begin\n                        use := TTurn^.data^.ion[j]^.voltage;                      \n                        nx := j;\n                        ny := TTurn^.data^.ion[j]^.heading;\n                      end;\n                    end;\n                  end;\n                end;\n                if (use>0) then begin\n                  if (use>=150) then begin\n                    if (use>=200) then c := Red else c := Yellow;\n                    if (use>=400) then AddMenuItem('S-DANGER :'+Nstr(i),c,No) else\n                                       AddMenuItem('S-Drag   :'+Nstr(i),c,No);                                       \n                    ids[mline]:=1000+i;\n                    inc(mline);\n                    eta := Round( long(TTurn^.data^.ion[nx]^.warp*TTurn^.data^.ion[nx]^.warp) * 0.75 );\n                    xx := Round(sin(ny*Pi/180.0)*eta);\n                    yy := Round(cos(ny*Pi/180.0)*eta);\n                    AddMenuItem('  x:'+Nstr(xx)+'  y:'+Nstr(yy),c,No);\n                    end else begin \n                      c := Green;\n                      AddMenuItem('S-Ionstrm:'+Nstr(i),c,No);\n                    end;\n                    ids[mline]:=1000+i;\n                    inc(mline);\n                    AddMenuItem('  Voltage:'+Nstr(use),c,No);\n                    ids[mline]:=1000+i;\n                    inc(mline);\n                  end;\n", "                { 4.1.27: ion storm drag next turn - red: not aimed against it (Alt-I),\n                  yellow: aimed; red also for ships that fly into a storm }\n                if IonDragAt(x,y,1,idr) then begin\n                  if IonFixed(i,xx,yy) and (idr.volt<400) then begin\n                    AddMenuItem('S-DragFix:'+Nstr(i),Yellow,No);\n                    ids[mline]:=1000+i; inc(mline);\n                    AddMenuItem('  aimed '+Nstr(idr.prob)+'%',Yellow,No);\n                  end else begin\n                    if idr.volt>=400 then AddMenuItem('S-DANGER :'+Nstr(i),Red,No)\n                                     else AddMenuItem('S-Drag   :'+Nstr(i),Red,No);\n                    ids[mline]:=1000+i; inc(mline);\n                    AddMenuItem('  x:'+Nstr(idr.dx)+'  y:'+Nstr(idr.dy),Red,No);\n                  end;\n                  ids[mline]:=1000+i; inc(mline);\n                  AddMenuItem('  Voltage:'+Nstr(idr.volt),IIF(idr.volt>=200,Red,Yellow),No);\n                  ids[mline]:=1000+i; inc(mline);\n                end\n                else if idr.volt>0 then begin\n                  AddMenuItem('S-Ionstrm:'+Nstr(i),Green,No);\n                  ids[mline]:=1000+i; inc(mline);\n                  AddMenuItem('  Voltage:'+Nstr(idr.volt),Green,No);\n                  ids[mline]:=1000+i; inc(mline);\n                end\n                else if (warp>0) and ((wx<>0) or (wy<>0)) and (Abs(wx)<5000) and (Abs(wy)<5000) and\n                        IonDragAt(x+wx,y+wy,2,idr) then begin\n                  AddMenuItem('S-IonIn  :'+Nstr(i),Red,No);\n                  ids[mline]:=1000+i; inc(mline);\n                end;\n", s)
save(f, s)
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "    dist, dist2:real;\n", "    dist, dist2:real;\n    idr : TIonDrag;   {4.1.27}\n", s)
save(f, s)

# ---------------------------------------------------------------- 4.1.28
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.27';", "Version = '4.1.28';", s)
save(f, s)

# screen: WriteMaxPop - the natives line in the cargo screen cleared first (it
# was written over the line of the cargo screen); the Ground-Attack key "C" only
# where it works (planet screen) and with its label
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """		if (lplan^.Nrace>0) and (lplan^.natives>0) and ADDON.NU then 
			OutTextXY(MX0,cline+24,'has '+NStr(lplan^.natives div 1000)+'K of '+NatRace[lplan^.Nrace]);""",
"""		if (lplan^.Nrace>0) and (lplan^.natives>0) and ADDON.NU then begin   {4.1.28: cleared, was written over the line of the cargo screen}
			Clear(MX0,cline+24,639,cline+31);
			SetColor(Green);
			OutTextXY(MX0,cline+24,'has '+NStr(lplan^.natives div 1000)+'K of '+NatRace[lplan^.Nrace]);
		end;""", s)
s = lit(f, """			begin
				SetColor(White);
				OutTextXY(MX0+17*8,cline-4*8,'C');
				if (iRace>0) then begin				{=0 shows nothing but Key}""",
"""			if cpos<=0 then         {4.1.28: only on the planet screen - there C chooses the race for the Ground Attack estimate}
			begin
				if iRace=0 then begin
					SetColor(DarkGray);
					OutTextXY(MX0+14*8,cline-4*8,'GA-');
				end;
				SetColor(White);
				OutTextXY(MX0+17*8,cline-4*8,'C');
				if (iRace>0) then begin				{=0 shows nothing but Key}""", s)
save(f, s)

# building: the forecast of a ship (Pill:, Beam'd, Refit) wiped the last
# equipment line and was cut at the right edge: the label goes to the free
# colonists row of its column now
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """          Clear(MX0, 248, 639, 255); {Show Klingon always}
          SetColor(lightgreen);
          OutTextXY(MX0+100, 248, 'Pill:');""", """          Clear(640-6*8, 248+7*8, 639, 255+7*8); {4.1.28: was the line above Cargo}
          SetColor(lightgreen);
          OutTextXY(640-6*8, 248+7*8, 'Pill:');""", s)
s = lit(f, """          Clear(MX0, 248, 639, 255); {Show Klingon always}
          SetColor(lightgreen);
          OutTextXY(MX0+100, 248, 'Beam'+#39+'d');""", """          Clear(640-6*8, 248+7*8, 639, 255+7*8); {4.1.28}
          SetColor(lightgreen);
          OutTextXY(640-6*8, 248+7*8, 'Beam'+#39+'d');""", s)
s = lit(f, """          Clear(MX0, 248, 639, 255); 
          SetColor(lightgreen);
          OutTextXY(MX0+100, 248, 'Refit');""", """          Clear(640-6*8, 248+7*8, 639, 255+7*8); {4.1.28}
          SetColor(lightgreen);
          OutTextXY(640-6*8, 248+7*8, 'Refit');""", s)
save(f, s)
