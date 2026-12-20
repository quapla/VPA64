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

# ---------------------------------------------------------------- 4.1.29
# planets.nu 2026: Aggregator Class Interdictor and Hardened Mines
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.28';", "Version = '4.1.29';", s)
s = lit(f, "function  IonFixed (sh:int; var dx,dy:int) : boolean;\nprocedure IonFixSet (sh,dx,dy:int; on:boolean);\n",
"""function  IonFixed (sh:int; var dx,dy:int) : boolean;
procedure IonFixSet (sh,dx,dy:int; on:boolean);
function  InterdictField (n:int; var range,strength:longint; var sure:boolean) : boolean;
function  InterdictInfo (n:int; var txt:string; var col:int) : boolean;
function  HardenedMines (mineowner:int) : boolean;
""", s, expect=1)
s = lit(f, "procedure ChangeData (xt:xtype; n:int);\n  begin\n    dec(n);", r"""{ 4.1.29: planets.nu, Aggregator Class Interdictor.  With the Interdict
  mission (planets.nu 33, here 34) the ship stays put and holds a field of
  radius warp^2 ly.  Ships with a hull mass below the field strength cannot
  move away from it, and no ship can be towed inside it.  The strength is
  (engine warp)^4 / warp^2: transwarp at warp 9 81 kt over 81 ly, at warp 7
  134 kt over 49 ly.  Foreign ships: their mission and engines are not known -
  a stopped-looking interdictor with a warp set may hold a field, the strength
  then assumed for transwarp (sure = No). }
function InterdictField (n:int; var range,strength:longint; var sure:boolean) : boolean;
  var sh : sptr;
      e,w : longint;
  begin
    InterdictField:=No; range:=0; strength:=0; sure:=No;
    if not ADDON.NU then Exit;
    if (n<1) or (n>NUM_SHIPS) then Exit;
    sh:=TTurn^.data^.ship[n];
    if sh=nil then Exit;
    if not NuHullInterdictor(sh^.hull) then Exit;
    w:=sh^.warp;
    if (w<1) or (w>9) then Exit;
    if (sh^.owner=player) and (sh^.mission<>-1) then
    begin
      if sh^.mission<>34 then Exit;
      if sh^.fuel<=0 then Exit;
      e:=sh^.El; if (e<1) or (e>9) then e:=9;
      if w>e then w:=e;
      sure:=Yes;
    end
    else e:=9;
    range:=w*w;
    strength:=(e*e*e*e+(w*w) div 2) div (w*w);
    InterdictField:=Yes;
  end;

{ 4.1.29: the line for the ship screen.  Red: an own ship is held by a foreign
  field or tows inside a field; yellow: perhaps (foreign interdictor, mission
  unknown); green: the field of an own interdictor. }
function InterdictInfo (n:int; var txt:string; var col:int) : boolean;
  var sh,o : sptr;
      i : int;
      r,st : longint;
      sure : boolean;
      d0,d1,hm : long;
  begin
    InterdictInfo:=No; txt:=''; col:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.owner<>player) or (sh^.mission=-1) then Exit;
    hm:=Hulls[sh^.hull].mass;
    for i:=1 to NUM_SHIPS do
      if (i<>n) and InterdictField(i,r,st,sure) then
      begin
        o:=TTurn^.data^.ship[i];
        d0:=Distance(sh^.x,sh^.y,o^.x,o^.y);
        if d0>r then Continue;
        if sh^.mission=7 then              { tow - blocked by every field }
        begin
          txt:='TOW BLOCKED (field '+NStr0(i)+')'; col:=LightRed;
          InterdictInfo:=Yes; Exit;
        end;
        if (o^.owner<>player) and (hm<st) and (sh^.warp>0) and ((sh^.wx<>0) or (sh^.wy<>0)) and
           (Abs(sh^.wx)<5000) and (Abs(sh^.wy)<5000) then
        begin
          d1:=Distance(sh^.x+sh^.wx,sh^.y+sh^.wy,o^.x,o^.y);
          if d1>d0 then
          begin
            if sure then begin txt:='INTERDICTED by '+NStr0(i); col:=LightRed end
            else begin txt:='Interdict? ship '+NStr0(i)+' '+NStr0(r)+'ly'; col:=Yellow end;
            InterdictInfo:=Yes; Exit;
          end;
        end;
      end;
    if InterdictField(n,r,st,sure) then
    begin
      txt:='Field '+NStr0(r)+'ly <'+NStr0(st)+'kt'; col:=LightGreen;
      InterdictInfo:=Yes;
    end;
  end;

{ 4.1.29: planets.nu "hardenedmines": fighters cannot sweep mines of the Robots }
function HardenedMines (mineowner:int) : boolean;
  begin
    HardenedMines:=ADDON.NU and (mineowner>=1) and (mineowner<=11) and
                   (Race[mineowner]=9) and NuSetOn('hardenedmines');
  end;

procedure ChangeData (xt:xtype; n:int);
  begin
    dec(n);""", s)
save(f, s)

# ship screen: the interdiction line, when there is no ion storm warning
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(LightRed);
          OutTextXY(MX0,CY0+96,'INTO ION STORM');
        end;
      end;
""", """          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(LightRed);
          OutTextXY(MX0,CY0+96,'INTO ION STORM');
        end
        else if InterdictInfo(number,itx,itc) then     {4.1.29: planets.nu interdiction}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(itc);
          OutTextXY(MX0,CY0+96,itx);
        end;
      end;
""", s)
s = lit(f, "        idr     : TIonDrag;   {4.1.27}\n", "        idr     : TIonDrag;   {4.1.27}\n        itx     : string;     {4.1.29}\n        itc     : int;\n", s, expect=None)
# map: the fields
s = lit(f, """              Line(xx,yy,x2,y2);
              Circle(x2,y2,2);
            end;
      end;
""", """              Line(xx,yy,x2,y2);
              Circle(x2,y2,2);
            end;
      end;

      if ADDON.NU and (showS or showE or not clr) then   {4.1.29: interdiction fields}
        for i:=1 to NUM_SHIPS do
          if InterdictField(i,ifr,ifs,ifsure) then
          begin
            Abs2Scr(ship[i]^.x,ship[i]^.y,xx,yy);
            if ship[i]^.owner=player then SetColor(IIF(showS,LightMagenta,Black))
                                     else SetColor(IIF(showE,Magenta,Black));
            if ifsure then DrawWCircle(xx,yy,ifr*ratio2 div ratio1)
                      else DashDotWCircle(xx,yy,ifr*ratio2 div ratio1);
          end;
""", s)
s = lit(f, "        mexptr  : MineExplosionRecordPtr;\n        idr     : TIonDrag;   {4.1.27}\n",
           "        mexptr  : MineExplosionRecordPtr;\n        idr     : TIonDrag;   {4.1.27}\n        ifr,ifs : longint;    {4.1.29}\n        ifsure  : boolean;\n", s)
save(f, s)

# Shift-F11
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, """                  AddMenuItem('S-IonIn  :'+Nstr(i),Red,No);
                  ids[mline]:=1000+i; inc(mline);
                end;
""", """                  AddMenuItem('S-IonIn  :'+Nstr(i),Red,No);
                  ids[mline]:=1000+i; inc(mline);
                end;
                if InterdictInfo(i,itx,itc) and (itc<>LightGreen) then   {4.1.29}
                begin
                  if Copy(itx,1,3)='TOW' then AddMenuItem('S-TowBlk :'+Nstr(i),IIF(itc=Yellow,Yellow,Red),No)
                  else AddMenuItem('S-Interd :'+Nstr(i),IIF(itc=Yellow,Yellow,Red),No);
                  ids[mline]:=1000+i; inc(mline);
                end;
""", s)
s = lit(f, "    idr : TIonDrag;   {4.1.27}\n", "    idr : TIonDrag;   {4.1.27}\n    itx : string;     {4.1.29}\n    itc : int;\n", s)
save(f, s)

# minesweep forecast: fighters do not sweep hardened mines
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "              if (s^.bays>0) and (FighterSweepRate[realshipowner(j)]>0) then begin",
           "              if (s^.bays>0) and (FighterSweepRate[realshipowner(j)]>0) and not HardenedMines(m^.owner) then begin  {4.1.29}", s)
save(f, s)

# 4.1.29: escape points against interception (and tow) - Alt-E
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "function  HardenedMines (mineowner:int) : boolean;\n",
"""function  HardenedMines (mineowner:int) : boolean;
procedure HostMove (dx,dy,travel:int; var ex,ey:int);
function  EscapePoint (n:int; var wx,wy,ex,ey:int) : boolean;
function  EnemyHere (n:int) : int;
""", s)
s = lit(f, "{ 4.1.29: planets.nu \"hardenedmines\"", r"""{ 4.1.29: where a ship with warp w ends for the waypoint dx,dy (THost and
  planets.nu, normal engines): within w^2 ly it gets there, else it moves along
  the major axis round(w^2*major/dist) and along the minor axis
  round(that*minor/major) - so it can end a bit beyond w^2 ly. }
procedure HostMove (dx,dy,travel:int; var ex,ey:int);
  var ax,ay,ma,mi : longint;
      d : double;
      swap : boolean;
  begin
    ex:=dx; ey:=dy;
    if longint(dx)*dx+longint(dy)*dy<=sqr(longint(travel)) then Exit;
    ax:=Abs(dx); ay:=Abs(dy);
    swap:=ay>ax;
    if swap then begin ma:=ay; mi:=ax end else begin ma:=ax; mi:=ay end;
    d:=Sqrt(1.0*ma*ma+1.0*mi*mi);
    ma:=Trunc(1.0*travel*ma/d+0.5);
    if ax+ay=0 then Exit;
    if swap then mi:=Trunc(ma*(1.0*ax/ay)+0.5) else mi:=Trunc(ma*(1.0*ay/ax)+0.5);
    if swap then begin ex:=mi; ey:=ma end else begin ex:=ma; ey:=mi end;
    if dx<0 then ex:=-ex;
    if dy<0 then ey:=-ey;
  end;

{ 4.1.29: escape point.  An enemy at the same place intercepts the ship: it
  flies to where the ship ends.  With a long waypoint the ship can end beyond
  w^2 ly on a point that the enemy, flying there with the same warp, misses by
  1 ly through the rounding of HostMove (the same points as in McNimble's
  Toolkit for planets.nu by Kero van Gelder, evasionDeltas; gravitonic ships
  with twice the reach against gravitonic interceptors).  Such a long waypoint also breaks a
  tow (waypoint longer than w^2, 25 kt fuel, two engines, warp not below the
  tower's).  Chosen: the escape point nearest in direction to the waypoint set
  now, with the shortest long waypoint that leads there. }
function EscapePoint (n:int; var wx,wy,ex,ey:int) : boolean;
  var sh : sptr;
      w,tr,r,x,y,fx,fy,gx,gy : int;
      a0,a,best : double;
      bl,l,lim : longint;
  function AT2 (y,x:double) : double;   { ArcTan2 without the Math unit }
    begin
      if x>0 then AT2:=ArcTan(y/x)
      else if x<0 then begin if y>=0 then AT2:=ArcTan(y/x)+Pi else AT2:=ArcTan(y/x)-Pi end
      else if y>0 then AT2:=Pi/2 else if y<0 then AT2:=-Pi/2 else AT2:=0;
    end;
  begin
    EscapePoint:=No;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.warp<1) or (sh^.warp>9) then Exit;
    if (sh^.wx=0) and (sh^.wy=0) then Exit;
    w:=sh^.warp;
    tr:=w*w;
    if ADDON.NU and NuHullGravitonic(sh^.hull) then tr:=2*tr;   { gravitonic: twice as far, the escape points too }
    a0:=AT2(sh^.wy,sh^.wx);
    lim:=sqr(longint(tr))+tr div 5+1;   { at least 0.1 ly longer than the reach }
    r:=2*tr+3;
    best:=99; bl:=MaxLongint;
    for x:=-r to r do
      for y:=-r to r do
      begin
        l:=longint(x)*x+longint(y)*y;
        if (l<lim) or (l>sqr(longint(r))) then Continue;
        HostMove(x,y,tr,fx,fy);
        HostMove(fx,fy,tr,gx,gy);
        if (gx=fx) and (gy=fy) then Continue;      { the enemy gets there too }
        a:=Abs(AT2(fy,fx)-a0);
        if a>Pi then a:=2*Pi-a;
        if (a<best-1e-9) or ((Abs(a-best)<1e-9) and (l<bl)) then
        begin
          best:=a; bl:=l;
          wx:=x; wy:=y; ex:=fx; ey:=fy;
          EscapePoint:=Yes;
        end;
      end;
  end;

{ 4.1.29: a foreign ship on the same place (it could intercept or tow) }
function EnemyHere (n:int) : int;
  var sh,o : sptr;
      i : int;
  begin
    EnemyHere:=0;
    sh:=TTurn^.data^.ship[n];
    if sh=nil then Exit;
    for i:=1 to NUM_SHIPS do
    begin
      o:=TTurn^.data^.ship[i];
      if (i<>n) and (o<>nil) and (o^.owner<>player) and (o^.owner>0) and
         (o^.x=sh^.x) and (o^.y=sh^.y) and (o^.when=TTurn^.turn) then begin EnemyHere:=i; Exit end;
    end;
  end;

{ 4.1.29: planets.nu "hardenedmines\"""", s)
save(f, s)

# ship screen
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """        else if InterdictInfo(number,itx,itc) then     {4.1.29: planets.nu interdiction}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(itc);
          OutTextXY(MX0,CY0+96,itx);
        end;
""", """        else if InterdictInfo(number,itx,itc) then     {4.1.29: planets.nu interdiction}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(itc);
          OutTextXY(MX0,CY0+96,itx);
        end
        else if EnemyHere(number)>0 then                {4.1.29: escape point, Alt-E}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          if IonFixed(number+10000,i,j) then
          begin
            SetColor(LightGreen);
            OutTextXY(MX0,CY0+96,'Escape point set');
          end
          else begin
            SetColor(Yellow);
            OutTextXY(MX0,CY0+96,'Enemy here: Alt-E');
          end;
        end;
""", s)
save(f, s)

# Alt-E
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "{~i}    $1700   : IonStormWayPoint;\n", "{~i}    $1700   : IonStormWayPoint;\n{~e}    $1200   : EscapeShip;          {4.1.29}\n", s)
s = lit(f, "procedure IonFixShip;\n", r"""{ 4.1.29: Alt-E on a selected own ship: the waypoint goes to a long waypoint
  that ends on an escape point (see EscapePoint) near the direction set now;
  pressed again the old waypoint comes back.  Kept in VPA64ION<n>.INI as
  ship+10000 = turn,old waypoint. }
procedure EscapeShip;
  var n,ox,oy,wx,wy,ex,ey : int;
      hs : sptr;
      m  : string[79];
  begin
    if (ltype<>LockS) or (turn<>today) or not RWMode then Exit;
    n:=lock and LockLo;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    if IonFixed(n+10000,ox,oy) then
    begin
      hs^.wx:=ox; hs^.wy:=oy;
      IonFixSet(n+10000,0,0,No);
      ChangeData(Sh,n);
      m:='Escape: old waypoint back';
    end
    else if PHOST then m:='Escape points: only THost and planets.nu'
    else if (hs^.warp=0) or ((hs^.wx=0) and (hs^.wy=0)) then m:='Escape: set warp and a waypoint in the direction first'
    else if EscapePoint(n,wx,wy,ex,ey) then
    begin
      IonFixSet(n+10000,hs^.wx,hs^.wy,Yes);
      hs^.wx:=wx; hs^.wy:=wy;
      ChangeData(Sh,n);
      m:='Escape: waypoint '+NStr0(wx)+','+NStr0(wy)+' ends at '+NStr0(ex)+','+NStr0(ey)+' ('+
         NStr0(Round(Sqrt(1.0*ex*ex+1.0*ey*ey)))+' ly)';
      if (hs^.fuel<25) or (Hulls[hs^.hull].engines<2) then m:=m+' - no tow break';
    end
    else m:='Escape: no escape point at this warp';
    if showT then DrawMap(Yes);
    Clear(0,0,479,24);
    SetColor(Yellow);
    OutTextXY(0,4,m);
    force:=n or LockS;
    ForceKey:=13;
  end;

procedure IonFixShip;
""", s)
save(f, s)

# ---------------------------------------------------------------- 4.1.30
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.29';", "Version = '4.1.30';", s)
save(f, s)

# help: hotkeys above $7FFF (Shift-F11 = $8700) never matched - word against int
f = 'vhlp/vhlp.pas'; s = load(f)
s = lit(f, "\tif ch=keys[k,1] then begin pageid:=keys[k,2]; Break end;",
           "\tif ch=word(keys[k,1]) then begin pageid:=keys[k,2]; Break end;   {4.1.30: Shift-F11 is $8700}", s)
save(f, s)

# messages: planets.nu names are longer than the 20 characters of PLANET.NM
f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, """        s1:=PlanName^[pn];
        Trim(s1);
        if s=s1 then Break;""", """        s1:=PlanName^[pn];
        Trim(s1);
        if s=s1 then Break;
        if (Length(s1)>=19) and (Copy(s,1,Length(s1))=s1) then Break;   {4.1.30: name cut to 20 characters}""", s)
save(f, s)

# Ctrl-O, Ctrl-U, Ctrl-W: the INI files are edited from the VPA64 Suite now
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """{^o}    15      : if RWMode then begin
                     ini_showmenu(ini_file_vpa,true);
                     CenterMap(mmx,mmy,Yes);
                  end;
{^u}    21       : if RWMode then begin
                     ini_showmenu(ini_file_addon,true);
                     {CenterMap(mmx,mmy,Yes);}
                     DrawRightScreen; DrawMap(yes);
                  end;
""", """{^o,^u: 4.1.30 - VPA64.INI and VPA64ADDON.INI are edited from the VPA64 Suite}
""", s)
s = lit(f, """{^w}    23       : if RWMode then begin
                     ini_showmenu(ini_file_cmistakes,true);
                     CenterMap(mmx,mmy,Yes);
                  end;
""", """{^w: 4.1.30 - the Common Mistakes INI is edited from the VPA64 Suite}
""", s)
save(f, s)

# combat: sound off and speed 7 at every start of VPA64; changes hold until the end
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, """	if not (VCSpeed in [1..9]) then VCSpeed:=5;
	CloseData(f);
      end;
    end;
    for i:=1 to 10 do""", """	if not (VCSpeed in [1..9]) then VCSpeed:=5;
	CloseData(f);
      end;
    end;
    VCSpeed:=7;                       {4.1.30: start with speed 7 and without sound}
    VCSet:=VCSet and not 8;
    for i:=1 to 10 do""", s)
s = lit(f, """      BlockRead(f,VCSpeed,1);
      if not (VCSpeed in [1..9]) then VCSpeed:=5;
      BlockRead(f,halpha,2);""", """      BlockRead(f,sp0,1);              {4.1.30: speed and sound stay as set in this run}
      BlockRead(f,halpha,2);""", s)
s = lit(f, """      BlockRead(f,VCSet,1);
      VCSet:=(VCSet and $FE) or (byte(not FedCrew) and 1);""", """      BlockRead(f,VCSet,1);
      VCSet:=(VCSet and not 8) or snd0;
      VCSet:=(VCSet and $FE) or (byte(not FedCrew) and 1);""", s)
s = lit(f, """procedure InitVCS;
  var	f	: file;
  begin""", """procedure InitVCS;
  var	f	: file;
        sp0,snd0 : byte;
  begin
    snd0:=VCSet and 8;""", s)
save(f, s)

# build screen: the abilities of a planets.nu hull as planets.nu names them
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """    {$ENDIF}
    Clear(ShX+28*8,ShY+9*10+4,ShX+65*8,ShY+10*10+2);""", """    {$ENDIF}
    if ADDON.NU and (NuHullSpecial(currhull)<>'') then s:=NuHullSpecial(currhull);   {4.1.30}
    Clear(ShX+28*8,ShY+9*10+4,ShX+65*8,ShY+10*10+2);""", s)
save(f, s)

# planet screen: the income hits the most a planet can pay (MaxIncome, 5000):
# yellow, so that it is clear why more tax brings nothing
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, """      SetColor(IIF((lplan^.when=turn) and (lplan^.when=lplan^.when0),cPInfo,cOPInfo));
      OutTextXY(MX0,272,'Income  : '+NStr0(l));""", """      SetColor(IIF((lplan^.when=turn) and (lplan^.when=lplan^.when0),cPInfo,cOPInfo));
      if l-IIF(ADDON.NUNS,lplan^.factories,0)>=MaxIncome then SetColor(Yellow);   {4.1.30}
      OutTextXY(MX0,272,'Income  : '+NStr0(l));""", s)
save(f, s)

# build screen: r/R shows the hulls of the other races - only to look at,
# with all costs, not buildable
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "        myrace          : byte;\n", "        myrace          : byte;\n        ownrace,ownH    : byte;      {4.1.30: r/R - hulls of other races}\n        RWM0            : boolean;\n", s)
s = lit(f, """    WriteXY(HX,PY,'Hulls:');""", """    if myrace<>ownrace then          {4.1.30}
    begin
      TextAttr:=Yellow;
      WriteXY(HX,PY,'Hulls: '+RaceShortById(myrace));
      WriteXY(StX,StY,'View only - r/R: race');
      TextAttr:=White;
    end
    else WriteXY(HX,PY,'Hulls:');""", s)
s = lit(f, """    else begin
      WriteAll;
      build:=lbase^.cHl<>0;
      if build then WriteBuild else WriteCalculation(last);
    end;""", """    else begin
      WriteAll;
      build:=(lbase^.cHl<>0) and (myrace=ownrace);
      if build then WriteBuild else WriteCalculation(last);
    end;""", s)
s = lit(f, """  RWM:=RWMode and (lbase^.owner=player);
  baseid:=lock and LockLo;""", """  RWM:=RWMode and (lbase^.owner=player);
  RWM0:=RWM; ownrace:=myrace; ownH:=1;
  baseid:=lock and LockLo;""", s)
s = lit(f, """{_q}    ord('Q'),
{_f}    ord('F'): ShowAllHullfuncs(RaceHull[myrace,bldN[bldH]]);""", """{_q}    ord('Q'),
{_f}    ord('F'): ShowAllHullfuncs(RaceHull[myrace,bldN[bldH]]);
{r,_r}  ord('r'),ord('R'):                    {4.1.30: the hulls of the other races, only to look at}
                  begin
                    if myrace=ownrace then ownH:=bldN[bldH];
                    ii:=0;
                    repeat
                      if chh=ord('r') then begin if myrace>=12 then myrace:=1 else inc(myrace) end
                                      else begin if myrace<=1 then myrace:=12 else dec(myrace) end;
                      inc(ii);
                    until (RaceHull[myrace,1]<>0) or (ii>12);
                    maxH:=0;
                    while (maxH<20) and (RaceHull[myrace,maxH+1]<>0) do inc(maxH);
                    if myrace=ownrace then bldN[bldH]:=ownH else bldN[bldH]:=1;
                    if bldN[bldH]>maxH then bldN[bldH]:=1;
                    RWM:=RWM0 and (myrace=ownrace);
                    j:=bldH;
                    DrawFirst;
                  end;""", s)

save(f, s)


f = 'vpa/building.pas'; s = load(f)
s = lit(f, "PROCEDURE BaseBuild;\n", """var     ForceRace : byte;     {4.1.30: Shift-B - this race, not the one of lbase^.owner}

function RaceShortById (r:int) : string;   {4.1.30: the race, not the player slot}
  const n : array [1..12] of string[10] = ('Feds','Lizards','Bird Men','Fascists','Privateers',
              'Cyborg','Crystals','Empire','Robots','Rebels','Colonies','Horwasp');
  begin
    if (r>=1) and (r<=12) then RaceShortById:=n[r] else RaceShortById:='Race '+NStr0(r);
  end;

PROCEDURE BaseBuild;
""", s)
save(f, s)

# Shift-B (look at the ships of other races): by race, not by player slot
# (planets.nu), and the race list also when a planet is selected
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "        ownrace,ownH    : byte;      {4.1.30: r/R - hulls of other races}\n",
           "        ownrace,ownH    : byte;      {4.1.30: r/R - hulls of other races}\n", s)
s = lit(f, """  if TrueHullByRace then myrace:=Race[lbase^.owner]
                    else myrace:=lbase^.owner;
  RWM:=RWMode and (lbase^.owner=player);""", """  if TrueHullByRace then myrace:=Race[lbase^.owner]
                    else myrace:=lbase^.owner;
  if ForceRace in [1..12] then myrace:=ForceRace;     {4.1.30}
  RWM:=RWMode and (lbase^.owner=player);""", s)
# the race list: races, with the players who play them
s = lit(f, """    im:=11;
    for i:=1 to 11 do
    begin
      TextAttr:=IIF(No,Yellow,DarkGray);
      WriteXY(MsgX+6,MsgY+1+i,MsgRaceFull[i]);
    end;
    i:=1;
    ChooseOneRace:=i;
    repeat
      TextAttr:=IIF(Yes,Yellow,DarkGray);
      WriteXY(MsgX+6,MsgY+1+i,MsgRaceFull[i]);
      ch:=ReadKey;
      TextAttr:=IIF(No,Yellow,DarkGray);
      WriteXY(MsgX+6,MsgY+1+i,MsgRaceFull[i]);""", """    im:=11;
    if RaceHull[12,1]<>0 then im:=12;          {4.1.30: races, not player slots}
    for i:=1 to im do
    begin
      TextAttr:=IIF(No,Yellow,DarkGray);
      WriteXY(MsgX+6,MsgY+1+i,RaceLine(i));
    end;
    i:=1;
    ChooseOneRace:=i;
    repeat
      TextAttr:=IIF(Yes,Yellow,DarkGray);
      WriteXY(MsgX+6,MsgY+1+i,RaceLine(i));
      ch:=ReadKey;
      TextAttr:=IIF(No,Yellow,DarkGray);
      WriteXY(MsgX+6,MsgY+1+i,RaceLine(i));""", s)
s = lit(f, "function ChooseOneRace : int;\n", """function RaceLine (r:int) : string;    {4.1.30: "Lizards  - player 3, 7"}
  var p : int;
      t : string;
  begin
    t:='';
    for p:=1 to 11 do
      if Race[p]=r then begin if t<>'' then t:=t+', '; t:=t+NStr0(p) end;
    t:=RaceShortById(r)+'            ';
    t:=Copy(t,1,12);
    for p:=1 to 11 do
      if Race[p]=r then
      begin
        if Pos('pl.',t)=0 then t:=t+'- pl. ' else t:=t+', ';
        t:=t+NStr0(p);
      end;
    RaceLine:=Copy(t+'                              ',1,30);
  end;

function ChooseOneRace : int;
""", s)
# ship: its race; planet or nothing selected: the race list
s = lit(f, """              while (maxH<20) and (RaceHull[lship^.owner,maxH+1]<>0) do inc(maxH);
              for i:= 1 to maxH do
                if (RaceHull[lship^.owner,i]=lship^.hull) then
                 begin
                   HullFound := True;
                   HullRace  := lship^.owner;""", """              jj:=IIF(TrueHullByRace and (lship^.owner in [1..11]),Race[lship^.owner],lship^.owner);   {4.1.30}
              while (maxH<20) and (RaceHull[jj,maxH+1]<>0) do inc(maxH);
              for i:= 1 to maxH do
                if (RaceHull[jj,i]=lship^.hull) then
                 begin
                   HullFound := True;
                   HullRace  := jj;""", s)
s = lit(f, """              for jj:= 1 to 11 do
              if (jj <> lship^.owner)and not HullFound then""", """              for jj:= 1 to 12 do
              if not HullFound then""", s)
s = lit(f, """   if (lock = 0) then
   begin
     HullRace := ChooseOneRace;""", """   if (lock = 0) or (ltype<>LockS) or not HullFound then      {4.1.30: also with a planet}
   begin
     HullRace := ChooseOneRace;""", s)
s = lit(f, """   if (HullFound) then  BaseBuild;""", """   ForceRace:=HullRace;              {4.1.30: HullRace is a race now}
   if (HullFound) then  BaseBuild;
   ForceRace:=0;""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.31 .. 4.1.33
# Alt-B (also from the build screen): the ships of all races, only to look at.
# It starts at the race at the top (Left/Right, arrows blink), Down goes into
# the hull list, which scrolls through all hulls of a race (planets.nu: c2nu
# [RACEHULLS]) sorted by hull tech and stops at the ends; Up on the first hull
# goes back to the race.  The normal build screen is as before.  Esc no longer
# opens the Borgculator; the blue note keeps the frame lines.
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.30';", "Version = '4.1.33';", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "{_b}    ord('B'): begin PretendBuild; DrawMap(Yes); end;",
           "{~b}    $3000   : begin PretendBuild; DrawMap(Yes); end;     {4.1.33: Alt-B, Shift toggles the layers}", s)
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = lit(f, "var     ForceRace : byte;     {4.1.30: Shift-B - this race, not the one of lbase^.owner}\n",
"""var     ForceRace : byte;     {4.1.30: Alt-B - this race, not the one of lbase^.owner}
        ViewOff   : int;      {4.1.33: the hull list shows the hulls ViewOff+1..ViewOff+20}
        RHSave    : array [1..NUM_RACES,1..20] of word;
        RHSaved   : boolean;
        BBDepth   : int;      {4.1.33: Alt-B from the build screen - BaseBuild in BaseBuild}
        ud0       : long;
        udt,udc   : byte;

{4.1.33: planets.nu - all hulls a race may build (c2nu 0.4.30), shown 20 at a
 time in the rows of RaceHull while Alt-B shows them}
function ViewFull (r:int) : boolean;
  begin
    ViewFull:=ADDON.NU and (r>=1) and (r<=12) and (NuRaceHullN[r]>0);
  end;

procedure ViewSort (r:int);     { by hull tech, as the build screen of planets.nu }
  var i,k : int;
      h   : word;
  begin
    if not ViewFull(r) then Exit;
    for i:=2 to NuRaceHullN[r] do
    begin
      h:=NuRaceHull[r,i]; k:=i-1;
      while (k>=1) and (Hulls[NuRaceHull[r,k]].tech>Hulls[h].tech) do
      begin
        NuRaceHull[r,k+1]:=NuRaceHull[r,k]; dec(k);
      end;
      NuRaceHull[r,k+1]:=h;
    end;
  end;

procedure ViewLoad (r,off:int);
  var i,k : int;
  begin
    if not ViewFull(r) then Exit;
    ViewSort(r);
    if not RHSaved then begin Move(RaceHull,RHSave,SizeOf(RHSave)); RHSaved:=True end;
    for i:=1 to 20 do
    begin
      k:=off+i;
      if k<=NuRaceHullN[r] then RaceHull[r,i]:=NuRaceHull[r,k] else RaceHull[r,i]:=0;
    end;
  end;

procedure ViewRestore;
  begin
    if RHSaved then begin Move(RHSave,RaceHull,SizeOf(RHSave)); RHSaved:=False end;
  end;

{place of a hull in the list of a race (1..), 0 = not there}
function ViewFind (r,h:int) : int;
  var i : int;
  begin
    ViewFind:=0;
    if (r<1) or (r>12) or (h<=0) then Exit;
    if ViewFull(r) then
    begin
      ViewSort(r);
      for i:=1 to NuRaceHullN[r] do
        if NuRaceHull[r,i]=h then begin ViewFind:=i; Exit end;
    end
    else
      for i:=1 to 20 do
        if RaceHull[r,i]=h then begin ViewFind:=i; Exit end;
  end;

{blinking arrows up and down, as ArrowBlink does left and right}
procedure UpDownBlink (x,y:int);
  begin
    if Timer<>ud0 then
    begin
      if udt>0 then dec(udt);
      if udt=0 then
      begin
        udt:=7;
        if udc=0 then udc:=Yellow else udc:=0;
        SetColor(udc);
        OutTextXY(x,y,#24);
        OutTextXY(x+8,y,#25);
      end;
      ud0:=Timer;
    end;
  end;
""", s)
s = lit(f, "    if (r>=1) and (r<=12) then RaceShortById:=n[r] else RaceShortById:='Race '+NStr0(r);",
           "    if (r>=1) and (r<=12) then RaceShortById:=n[r] else RaceShortById:='Race '+NStr0(r);\n    if ADDON.NU and (r=4) then RaceShortById:='Fury';      {4.1.31}", s)
s = lit(f, "        RWM0            : boolean;\n", "        RWM0,hsel       : boolean;   {4.1.33: hsel - Alt-B, the race at the top is selected}\n", s)
s = lit(f, "  if ForceRace in [1..12] then myrace:=ForceRace;     {4.1.30}\n",
"""  if ForceRace in [1..12] then myrace:=ForceRace;     {4.1.30}
  hsel:=player>20;                                    {4.1.33: Alt-B starts at the race}
  if player>20 then ViewLoad(myrace,ViewOff) else ViewOff:=0;
""", s)
s = lit(f, "procedure DrawFirst;\n", """procedure DrawHdr;                       {4.1.33}
  begin
    if player<=20 then begin TextAttr:=White; WriteXY(HX,PY,'Hulls:'); Exit end;
    TextAttr:=IIF(hsel,LightGreen,Yellow);
    WriteXY(HX,PY,Copy(RaceShortById(myrace)+'                    ',1,20));
    TextAttr:=White;
    udt:=1; udc:=Yellow;
  end;

procedure DrawFirst;
""", s)
s = lit(f, """    if myrace<>ownrace then          {4.1.30}
    begin
      TextAttr:=Yellow;
      WriteXY(HX,PY,'Hulls: '+RaceShortById(myrace));
      WriteXY(StX,StY,'View only - r/R: race');
      TextAttr:=White;
    end
    else WriteXY(HX,PY,'Hulls:');""", """    DrawHdr;                         {4.1.33}
    if player>20 then
    begin
      TextAttr:=Yellow;
      WriteXY(StX,StY,'View only');
      TextAttr:=White;
    end;""", s)
# no r/R any more
i0 = s.index("{r,_r}  ord('r'),ord('R'):                    {4.1.30")
i1 = s.index("                    DrawFirst;\n                  end;\n", i0) + len("                    DrawFirst;\n                  end;\n")
s = s[:i0] + s[i1:]
s = lit(f, """BEGIN
  if (turn<today) or (ltype<>LockP) or (lplan=nil) {or (lbase=nil)} then Exit;""", """{4.1.33: Alt-B - one step through the hulls, stops at the ends}
procedure ViewMove (d:int);
  var n,p,o : int;
  begin
    if ViewFull(myrace) then n:=NuRaceHullN[myrace] else n:=maxH;
    p:=ViewOff+bldN[bldH]+d;
    if p>n then p:=n;
    if p<1 then p:=1;
    o:=ViewOff;
    if p<=o then o:=p-1;
    if p>o+20 then o:=p-20;
    if o<>ViewOff then
    begin
      ViewOff:=o; ViewLoad(myrace,o);
      bldN[bldH]:=p-o; GetShip; WriteAll;
    end
    else begin bldN[bldH]:=p-o; GetShip end;
  end;

{4.1.33: keys of Alt-B (race at the top, scrolling) and Alt-B itself}
function HdrKey (k:word) : boolean;
  var ii : int;
  begin
    HdrKey:=False;
    if (k=$3000) and (player<=20) and not clone then     { Alt-B in the build screen }
    begin
      HdrKey:=True;
      PretendBuild;
      DrawFirst;
      keyOK:=No;                 { DrawFirst shows the construction or the calculation }
      Exit;
    end;
    if (player<=20) or (j<>bldH) then Exit;
    if hsel then
    begin
      HdrKey:=True;
      case k of
        $4B00,$4D00 :
          begin
            ii:=0;
            repeat
              if k=$4D00 then begin if myrace>=12 then myrace:=1 else inc(myrace) end
                         else begin if myrace<=1 then myrace:=12 else dec(myrace) end;
              inc(ii);
            until (RaceHull[myrace,1]<>0) or ViewFull(myrace) or (ii>12);
            ViewOff:=0;
            ViewLoad(myrace,0);
            maxH:=0;
            while (maxH<20) and (RaceHull[myrace,maxH+1]<>0) do inc(maxH);
            bldN[bldH]:=1;
            DrawFirst;
          end;
        $5000,13 : begin hsel:=No; DrawHdr end;
        $4800    : ;
        else HdrKey:=False;
      end;
      Exit;
    end;
    case k of
      $4800 : begin
                HdrKey:=True;
                if ViewOff+bldN[bldH]<=1 then begin hsel:=Yes; DrawHdr end
                else ViewMove(-1);
              end;
      $5000 : begin HdrKey:=True; ViewMove(1) end;
      $4900 : begin HdrKey:=True; ViewMove(-5) end;
      $5100 : begin HdrKey:=True; ViewMove(5) end;
    end;
  end;

BEGIN
  if (turn<today) or (ltype<>LockP) or (lplan=nil) {or (lbase=nil)} then Exit;""", s)
s = lit(f, "        WriteCur(j,Yes,LightGreen,Yes);\n", "        WriteCur(j,Yes,IIF(hsel and (j=bldH),White,LightGreen),Yes);   {4.1.33}\n", s)
s = lit(f, """        keyOK:=Yes;
        case chh of
{up,dn} $4800,$5000,$4900,$5100 :""", """        keyOK:=Yes;
        if HdrKey(chh) then           {4.1.33}
        else
        case chh of
{up,dn} $4800,$5000,$4900,$5100 :""", s)
# blinking arrows while Alt-B waits for a key
s = lit(f, "      chh:=ReadKey;\n      if not clone then\n", """      if player>20 then              {4.1.33: Alt-B - blinking arrows at the top}
        repeat
          if hsel then ArrowBlink(HX*8+(Length(RaceShortById(myrace))+1)*8,PY*16+4)
                  else UpDownBlink(HX*8+17*8,PY*16+4);
        until KeyPressed;
      chh:=ReadKey;
      if not clone then
""", s)
# BaseBuild in BaseBuild: the screen and the memory only once
s = lit(f, """  if bldN[bldH]>maxH then bldN[bldH]:=1;
  if (turn<=today) then
  begin
    UnlockReservedMemory(ReservedMemory);""", """  if bldN[bldH]>maxH then bldN[bldH]:=1;
  inc(BBDepth);                                       {4.1.33}
  if (turn<=today) and (BBDepth=1) then
  begin
    UnlockReservedMemory(ReservedMemory);""", s)
s = lit(f, """  {valid for Build and Pretend Build}
  if (turn<=today) then""", """  ViewRestore;                               {4.1.31}
  dec(BBDepth);                              {4.1.33}
  {valid for Build and Pretend Build}
  if (turn<=today) and (BBDepth=0) then""", s)
# the blue note: the frame lines are drawn again also with the small font
s = lit(f, """    if ls>27 then SetTextStyle(SmallFont,HorizDir,4) else 
      begin
        SetLineStyle(SolidLn,0,NormWidth);
        SetColor(LightGray);
        Line(RX*8-9,PY*16-19,RX*8-9,PY*16-8);
        Line(LX*8-8,PY*16-19,LX*8-8,PY*16-8);      { -8! for DrawTorps }
      end;""", """    SetLineStyle(SolidLn,0,NormWidth);          {4.1.32: the lines always}
    SetColor(LightGray);
    Line(RX*8-9,PY*16-19,RX*8-9,PY*16-8);
    Line(LX*8-8,PY*16-19,LX*8-8,PY*16-8);      { -8! for DrawTorps }
    if ls>27 then SetTextStyle(SmallFont,HorizDir,4);""", s)
# Alt-B: the race of the ship, else the own race - no race list
s = lit(f, """              jj:=IIF(TrueHullByRace and (lship^.owner in [1..11]),Race[lship^.owner],lship^.owner);   {4.1.30}
              while (maxH<20) and (RaceHull[jj,maxH+1]<>0) do inc(maxH);
              for i:= 1 to maxH do
                if (RaceHull[jj,i]=lship^.hull) then
                 begin""", """              jj:=IIF(TrueHullByRace and (lship^.owner in [1..11]),Race[lship^.owner],lship^.owner);   {4.1.30}
              i:=ViewFind(jj,lship^.hull);                      {4.1.33: all hulls of the race}
              if i>0 then
                 begin
                   ViewOff:=0;
                   if ViewFull(jj) and (i>20) then ViewOff:=i-20;
                   i:=i-ViewOff;""", s)
s = lit(f, """                maxH :=0;
                while (maxH<20) and (RaceHull[jj,maxH+1]<>0) do inc(maxH);
                for i:= 1 to maxH do
                   if (RaceHull[jj,i]=lship^.hull) then
                    begin""", """                i:=ViewFind(jj,lship^.hull);                    {4.1.33}
                if i>0 then
                    begin
                      ViewOff:=0;
                      if ViewFull(jj) and (i>20) then ViewOff:=i-20;
                      i:=i-ViewOff;""", s)
s = lit(f, """   if (lock = 0) or (ltype<>LockS) or not HullFound then      {4.1.30: also with a planet}
   begin
     HullRace := ChooseOneRace;
     if (HullRace <> 0) then HullFound := True;""", """   if not HullFound then              {4.1.33: no race list - the own race, changed at the top}
   begin
     HullRace := IIF(TrueHullByRace and (tempplayer0 in [1..11]),Race[tempplayer0],tempplayer0);
     ViewOff := 0;
     HullFound := True;""", s)
s = lit(f, """   {find owner}
   HullFound := False;""", """   tempplayer0 := IIF(player>20,player-20,player);    {4.1.33}
   {find owner}
   HullFound := False;""", s)
s = lit(f, "   HullRace : int;\n   i,jj : int;\n", "   HullRace : int;\n   i,jj : int;\n   tempplayer0 : int;\n", s)
s = lit(f, """   if (HullFound) then  BaseBuild;
   ForceRace:=0;""", """   if (HullFound) then  BaseBuild;
   ForceRace:=0;
   ch:=0;                            {4.1.31: BaseBuild leaves 2 (redraw) - that is Ctrl-B, the Borgculator}""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.34
# planets.nu player profiles (VPA64PLAYERS.INI, c2nu.pl 0.4.32 players): stars in
# the diplomacy screen (Alt-D), P shows the profile page of the player
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.33';", "Version = '4.1.34';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """procedure NuDiplomacy;
  const LX   : array [-1..4] of int = (33,39,44,49,54,60);""", """{ 4.1.34: planets.nu player profiles - VPA64PLAYERS.INI, written by
  c2nu.pl 0.4.32 "players" (the VPA64 Suite fetches them) }
type  TPProf = record
                 ok        : boolean;
                 name      : string[30];
                 country,tz: string[30];
                 joined,seen : string[10];
                 title     : string[30];
                 verdict   : string[80];
                 err       : string[60];
                 race,turns,missed,games,fin,drop,run,wins,podium,avgp,
                 rgames,rfin,rbest,rwins,stars : longint;
                 ng        : int;
                 g         : array [1..12] of string[90];
               end;
var   PProf    : array [1..11] of TPProf;
      PProfOK  : boolean;
      PProfDate: string[10];

const NuRaceShort : array [1..12] of string[10] =
        ('Feds','Lizards','Bird Men','Fury','Privateers','Cyborg',
         'Crystals','Empire','Robots','Rebels','Colonies','Horwasp');

function PTrim (s:string) : string;
  begin
    while (s<>'') and (s[1] in [' ',#9]) do Delete(s,1,1);
    while (s<>'') and (s[Length(s)] in [' ',#9,#13]) do Delete(s,Length(s),1);
    PTrim:=s;
  end;

function PVal (s:string) : longint;
  var v : longint;
      c : integer;
  begin
    Val(PTrim(s),v,c);
    if c<>0 then v:=0;
    PVal:=v;
  end;

{ days since 1.1.2000 of 'YYYY-MM-DD', -1 = no date }
function PDay (s:string) : longint;
  var y,m,d,r : longint;
  const cum : array [1..12] of int = (0,31,59,90,120,151,181,212,243,273,304,334);
  begin
    PDay:=-1;
    if (Length(s)<10) or (s[5]<>'-') then Exit;
    y:=PVal(Copy(s,1,4)); m:=PVal(Copy(s,6,2)); d:=PVal(Copy(s,9,2));
    if (y<2000) or (m<1) or (m>12) then Exit;
    r:=(y-2000)*365+(y-2000+3) div 4+cum[m]+d;
    if (m>2) and (y mod 4=0) then inc(r);
    PDay:=r;
  end;

procedure PProfLoad;
  var t     : text;
      l,k,v : string;
      sec,p : int;
      fm    : byte;
  begin
    FillChar(PProf,SizeOf(PProf),0);
    PProfOK:=False; PProfDate:='';
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(t,addir+'VPA64PLAYERS.INI');
    {$I-} Reset(t); {$I+}
    FileMode:=fm;
    if IOResult<>0 then Exit;
    PProfOK:=True;
    sec:=-1;
    while not Eof(t) do
    begin
      ReadLn(t,l);
      p:=Pos(';',l);
      if (p>0) and (Pos('=',l)=0) then l:=Copy(l,1,p-1);
      l:=PTrim(l);
      if l='' then Continue;
      if l[1]='[' then
      begin
        k:=UpCase(Copy(l,2,Pos(']',l)-2));
        if k='INFO' then sec:=0
        else begin sec:=PVal(k); if (sec<1) or (sec>11) then sec:=-1 end;
        Continue;
      end;
      p:=Pos('=',l);
      if (p=0) or (sec<0) then Continue;
      k:=UpCase(PTrim(Copy(l,1,p-1)));
      v:=PTrim(Copy(l,p+1,255));
      if (k<>'G1') and (k[1]<>'G') or (k='GAMES') or (k='GAME') then   { a comment after a value }
      begin
        p:=Pos(' ;',v);
        if p>0 then v:=PTrim(Copy(v,1,p-1));
      end;
      if sec=0 then
      begin
        if k='DATE' then PProfDate:=Copy(v,1,10);
        Continue;
      end;
      with PProf[sec] do
      begin
        ok:=True;
        if k='NAME' then name:=v
        else if k='RACE' then race:=PVal(v)
        else if k='COUNTRY' then country:=v
        else if k='TZ' then tz:=v
        else if k='JOINED' then joined:=Copy(v,1,10)
        else if k='LASTSEEN' then seen:=Copy(v,1,10)
        else if k='TURNS' then turns:=PVal(v)
        else if k='MISSED' then missed:=PVal(v)
        else if k='TITLE' then title:=v
        else if k='GAMES' then games:=PVal(v)
        else if k='FINISHED' then fin:=PVal(v)
        else if k='DROPPED' then drop:=PVal(v)
        else if k='RUNNING' then run:=PVal(v)
        else if k='WINS' then wins:=PVal(v)
        else if k='PODIUM' then podium:=PVal(v)
        else if k='AVGPLACE' then avgp:=PVal(v)
        else if k='RACEGAMES' then rgames:=PVal(v)
        else if k='RACEFINISHED' then rfin:=PVal(v)
        else if k='RACEBEST' then rbest:=PVal(v)
        else if k='RACEWINS' then rwins:=PVal(v)
        else if k='STARS' then stars:=PVal(v)
        else if k='VERDICT' then verdict:=v
        else if k='ERROR' then err:=v
        else if (Length(k)>=2) and (k[1]='G') and (k[2] in ['0'..'9']) and (ng<12) then
        begin
          inc(ng); g[ng]:=v;
        end;
      end;
    end;
    Close(t);
  end;

function PStarColor (n:int) : byte;
  begin
    case n of
      0..2 : PStarColor:=LightGray;
      3    : PStarColor:=White;
      4    : PStarColor:=Yellow;
      else   PStarColor:=LightRed;
    end;
  end;

{ the stars: big as '*' 10 pixels apart, small as dots 6 pixels apart }
procedure PStars (x,y,n:int; big:boolean);
  var i,c : int;
  begin
    for i:=1 to 5 do
    begin
      if i<=n then c:=PStarColor(n) else c:=DarkGray;
      SetColor(c);
      if big then
      begin
        if i<=n then OutTextXY(x+(i-1)*10,y,'*') else OutTextXY(x+(i-1)*10,y,'.');
      end
      else
      if i<=n then
      begin
        SetFillStyle(SolidFill,c);
        Bar(x+(i-1)*6,y+2,x+(i-1)*6+3,y+5);
      end
      else PutPixel(x+(i-1)*6+1,y+4,c);
    end;
  end;

{ the profile page of one player; PgUp/PgDn change the player in list }
procedure PProfPage (var list:array of byte; cnt:int; var cur:int);
  var k      : word;
      r      : int;

  function Days (d:string) : string;
    var n : longint;
    begin
      Days:='';
      n:=PDay(d);
      if (n<0) or (PDay(PProfDate)<0) then Exit;
      n:=PDay(PProfDate)-n;
      if n<=0 then Days:='today'
      else if n=1 then Days:='yesterday'
      else if n<730 then Days:=NStr0(n)+' days ago'
      else Days:=NStr0(n div 365)+' years ago';
    end;

  procedure Draw;
    var y,i,p,n : int;
        s,a,gs  : string;
        fld     : array [1..7] of string[60];
    begin
      ClearDevice;
      SetLineStyle(SolidLn,0,NormWidth);
      SetColor(White);
      OutTextXY(0,0,'Turn '+NStr(TTurn^.turn));
      OutTextXY(640-12*8,0,'P L A Y E R');
      Line(640-12*8,9,637-16,9);
      SetColor(LightGray);
      OutTextXY(0,14,'PgUp/PgDn - other player   F1 - help   Esc - back');
      SetColor(White);
      OutTextXY(0,14,'PgUp/PgDn                  F1          Esc');
      SetColor(LightGray);
      Line(0,28,639,28);
      r:=list[cur-1];
      if not PProfOK then
      begin
        SetColor(LightRed);
        OutTextXY(4,44,'No player profiles yet - the VPA64 Suite [I] fetches them');
        SetColor(LightGray);
        OutTextXY(4,58,'from planets.nu (or: perl c2nu.pl players in the game folder).');
        Exit;
      end;
      with PProf[r] do
      begin
        y:=40;
        SetColor(White);
        if name<>'' then s:=name else s:=NuRel[r].name;
        OutTextXY(4,y,s);
        SetColor(RaceColor[r]);
        if (race>=1) and (race<=12) then a:=NuRaceShort[race] else a:='';
        OutTextXY(4+(Length(s)+2)*8,y,'- '+a+'  (player '+NStr0(r)+')');
        if not ok then
        begin
          SetColor(LightRed); OutTextXY(4,y+16,'No profile of this player in VPA64PLAYERS.INI.');
          Exit;
        end;
        if err<>'' then
        begin
          SetColor(LightRed); OutTextXY(4,y+16,'planets.nu: '+Copy(err,1,64));
          Exit;
        end;
        y:=y+18;
        SetColor(LightGray);
        if country<>'' then s:=country else s:='unknown';
        if tz<>'' then s:=s+' ('+tz+')';
        OutTextXY(4,y,'Country:      '+s);
        SetColor(DarkGray); OutTextXY(4+(14+Length(s)+2)*8,y,'flag in the profile');
        SetColor(LightGray);
        y:=y+12; OutTextXY(4,y,'Member since: '+joined+'  ('+Days(joined)+')');
        y:=y+12; OutTextXY(4,y,'Last seen:    '+seen+'  ('+Days(seen)+')');
        y:=y+12; s:='Turns:        '+NStr0(turns)+' played, '+NStr0(missed)+' missed';
        if turns>0 then
        begin
          n:=(missed*1000+turns div 2) div turns;
          s:=s+' ('+NStr0(n div 10)+'.'+NStr0(n mod 10)+'%)';
        end;
        OutTextXY(4,y,s);
        y:=y+12; OutTextXY(4,y,'Rank:         '+title);
        y:=y+18;
        SetColor(White); OutTextXY(4,y,'Games');
        SetColor(LightGray);
        y:=y+12;
        OutTextXY(4,y,NStr0(games)+' in all: '+NStr0(fin)+' finished, '+NStr0(wins)+' won, '+NStr0(podium)+
                      ' on the podium, '+NStr0(drop)+' dropped, '+NStr0(run)+' running');
        y:=y+12;
        if fin>0 then OutTextXY(4,y,'Average place: '+NStr0(avgp)+'%  (100% = always first, 0% = always last)')
        else OutTextXY(4,y,'No finished games yet.');
        y:=y+12;
        SetColor(RaceColor[r]);
        s:='With the '+a+': '+NStr0(rgames)+' games, '+NStr0(rfin)+' finished';
        if rbest>0 then s:=s+', best place '+NStr0(rbest);
        if rwins>0 then s:=s+', '+NStr0(rwins)+' won';
        OutTextXY(4,y,s);
        y:=y+18;
        SetColor(White); OutTextXY(4,y,'Last games');
        SetColor(DarkGray);
        OutTextXY(4,y+12,'Game                           Race        State     Place  Turn');
        SetColor(LightGray);
        Line(0,y+22,639,y+22);
        y:=y+26;
        for i:=1 to ng do
        begin
          gs:=g[i];
          for n:=1 to 6 do
          begin
            p:=Pos(',',gs);
            if p=0 then p:=Length(gs)+1;
            fld[n]:=Copy(gs,1,p-1);
            Delete(gs,1,p);
          end;
          fld[7]:=gs;
          n:=PVal(fld[2]);
          if (n>=1) and (n<=12) then a:=NuRaceShort[n] else a:='';
          if fld[3]='running' then SetColor(LightCyan)
          else if fld[3]='dropped' then SetColor(LightRed)
          else if (PVal(fld[4])=1) then SetColor(Yellow)
          else SetColor(LightGray);
          s:=Copy(fld[7]+'                              ',1,30)+' '+Copy(a+'            ',1,12)+
             Copy(fld[3]+'          ',1,10);
          if PVal(fld[4])>0 then s:=s+Copy(NStr0(PVal(fld[4]))+'/'+fld[5]+'       ',1,7)
          else s:=s+'-      ';
          s:=s+fld[6];
          OutTextXY(4,y,s);
          y:=y+11;
        end;
        y:=402;
        SetColor(LightGray);
        Line(0,y-6,639,y-6);
        PStars(4,y+2,stars,Yes);
        SetColor(PStarColor(stars));
        OutTextXY(4,y+14,Copy(verdict,1,79));
        SetColor(DarkGray);
        OutTextXY(4,y+30,'Stars: experience (turns), success (podium, wins), reliability.');
        OutTextXY(4,y+42,'A guess from the public profile only.');
        OutTextXY(4,468,'Fetched '+PProfDate+' from planets.nu - update: VPA64 Suite [I]');
      end;
    end;

  begin
    if cnt<=0 then Exit;
    Draw;
    repeat
      k:=ReadKey;
      case k of
        $4900 : begin if cur>1 then dec(cur) else cur:=cnt; Draw end;
        $5100 : begin if cur<cnt then inc(cur) else cur:=1; Draw end;
        $3B00 : begin helpscr:=21; ClearDevice; Help; helpscr:=17; Draw end;
      end;
    until k=27;
  end;

procedure NuDiplomacy;
  const LX   : array [-1..4] of int = (33,39,44,49,54,60);""", s)
# the stars after the name
s = lit(f, """        SetColor(LightGray);
        OutTextXY(18*8,y,Copy(name,1,14));""", """        SetColor(LightGray);
        if PProfOK then                         {4.1.34: stars of the profile}
        begin
          OutTextXY(18*8,y,Copy(name,1,10));
          if PProf[r].ok and (PProf[r].err='') then PStars(29*8-4,y,PProf[r].stars,No);
        end
        else OutTextXY(18*8,y,Copy(name,1,14));""", s)
s = lit(f, """        OutTextXY(0,14,'Up/Down - player  Left/Right - level  Enter - messages  A - advantages  F1  Esc');
        SetColor(White);
        OutTextXY(0,14,'Up/Down           Left/Right          Enter             A               F1  Esc');
      end
      else OutTextXY(0,14,'View only.   Enter - messages   A - advantages   Esc - leave');""", """        OutTextXY(0,14,'Up/Dn player  Left/Right level  Enter messages  A advantages  P profile  F1 Esc');
        SetColor(White);
        OutTextXY(0,14,'Up/Dn         Left/Right        Enter           A             P          F1 Esc');
      end
      else OutTextXY(0,14,'View only.   Enter - messages   A - advantages   P - profile   Esc - leave');   {4.1.34}""", s)
s = lit(f, """      OutTextXY(18*8,36,'Player');""", """      OutTextXY(18*8,36,'Player');
      if PProfOK then OutTextXY(29*8-4,36,'Exp');   {4.1.34}""", s)
s = lit(f, """        ord('a'),ord('A') : begin NuAdvList(row[cur]); DrawAll end;   {4.1.23}""",
"""        ord('a'),ord('A') : begin NuAdvList(row[cur]); DrawAll end;   {4.1.23}
        ord('p'),ord('P') : begin PProfPage(row,rows,cur); helpscr:=17; DrawAll end;   {4.1.34}""", s)
s = lit(f, """    NuRelLoad(addir+'VPA64DIP.INI',TTurn^.turn);
    cur:=1;""", """    NuRelLoad(addir+'VPA64DIP.INI',TTurn^.turn);
    PProfLoad;                  {4.1.34}
    cur:=1;""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.35
# Diplomacy: the own player has a row too (no relation with oneself, all else
# works; its messages: the public ones and all one has sent).  Messages: one
# copy of each (board and turn message, sent and come back), in the order of
# time, one's own on the right.
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.34';", "Version = '4.1.35';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """    for i:=1 to 11 do
      if NuRel[i].known and (i<>player) then begin inc(rows); row[rows]:=i end;""",
"""    for i:=1 to 11 do
      if NuRel[i].known or (i=player) then begin inc(rows); row[rows]:=i end;   {4.1.35: own row too}""", s)
s = lit(f, """  procedure DrawRow (n:int);
    var r,l,y : int;""", """  function PlName (r:int) : string;      {4.1.35: the own one is not in RELATIONS}
    begin
      if NuRel[r].name<>'' then PlName:=NuRel[r].name else PlName:=NuPlName[r];
    end;

  procedure DrawRow (n:int);
    var r,l,y : int;""", s)
s = lit(f, "          OutTextXY(18*8,y,Copy(name,1,10));", "          OutTextXY(18*8,y,Copy(PlName(r),1,10));", s)
s = lit(f, "        else OutTextXY(18*8,y,Copy(name,1,14));", "        else OutTextXY(18*8,y,Copy(PlName(r),1,14));", s)
s = lit(f, """        for l:=-1 to 4 do
        begin
          if l=lnew then""", """        if r=player then                 {4.1.35: own row - nothing to offer to oneself}
        else
        for l:=-1 to 4 do
        begin
          if l=lnew then""", s)
s = lit(f, """        if (lfrom>=4) and (lnew>=4) then SetColor(LightCyan)
        else if (lfrom>=2) and (lnew>=2) then SetColor(LightGreen)
        else if lfrom<0 then SetColor(LightRed)
        else SetColor(LightGray);
        OutTextXY(66*8,y,NuRelName(lfrom));""", """        if r<>player then
        begin
          if (lfrom>=4) and (lnew>=4) then SetColor(LightCyan)
          else if (lfrom>=2) and (lnew>=2) then SetColor(LightGreen)
          else if lfrom<0 then SetColor(LightRed)
          else SetColor(LightGray);
          OutTextXY(66*8,y,NuRelName(lfrom));
        end;""", s)
s = lit(f, "        $4B00 : if canEdit then begin", "        $4B00 : if canEdit and (row[cur]<>player) then begin", s)
s = lit(f, "        $4D00 : if canEdit then begin", "        $4D00 : if canEdit and (row[cur]<>player) then begin", s)
# messages
s = lit(f, """                   dir  : char;             { I in, O out, P public, Q queued }
                   turn : int;""", """                   dir  : char;             { I in, O out, P public, Q queued }
                   turn : int;
                   ra   : int;              { 4.1.35: the other player (-1: several) }""", s)
s = lit(f, """            if (ra<>r) or (l='') or (n>=MaxM) then Continue;
            inc(n);
            m[n].dir:=d; m[n].turn:=tu; m[n].date:=Copy(a,1,16); m[n].txt:=l;
          end;
          Close(t);
        end;
      end;""", """            if (l='') or (n>=MaxM) then Continue;
            if r=player then                    {4.1.35: own row - public ones and all one has sent}
            begin
              if not (d in ['P','O','Q']) then Continue;
            end
            else if ra<>r then Continue;
            inc(n);
            m[n].dir:=d; m[n].turn:=tu; m[n].ra:=ra; m[n].date:=Copy(a,1,16); m[n].txt:=l;
          end;
          Close(t);
        end;
        Tidy;
      end;""", s)
s = lit(f, """    procedure Load;
      var t    : text;""", """    { 4.1.35: letters and digits only, small - to find the same text twice }
    function MKey (const s:AnsiString) : AnsiString;
      var i : int;
          c : char;
          k : AnsiString;
      begin
        k:='';
        for i:=1 to Length(s) do
        begin
          c:=LowerCase(s[i]);
          if c in ['a'..'z','0'..'9'] then k:=k+c;
        end;
        MKey:=k;
      end;

    function Side (d:char) : char;
      begin
        if d in ['O','Q'] then Side:='O' else Side:=d;
      end;

    function Mine (const x:TMsg) : boolean;
      begin
        Mine:=(x.dir in ['O','Q']) or ((x.dir='P') and (x.ra=player));
      end;

    function Before (const a,b:TMsg) : boolean;     { a comes before b }
      begin
        if (a.dir='Q')<>(b.dir='Q') then Before:=b.dir='Q'
        else if a.turn<>b.turn then Before:=a.turn<b.turn
        else if (a.date<>'') and (b.date<>'') then Before:=a.date<b.date
        else Before:=No;
      end;

    { one copy of each message (the board and the turn message of planets.nu,
      a sent one and its copy that comes back), then in the order of time }
    procedure Tidy;
      var i,j   : int;
          ki,kj : AnsiString;
          drop  : array [1..MaxM] of boolean;
          same  : boolean;
          x     : TMsg;
      begin
        for i:=1 to n do drop[i]:=No;
        for i:=1 to n do
        begin
          if drop[i] then Continue;
          ki:=MKey(m[i].txt);
          for j:=i+1 to n do
          begin
            if drop[j] or (Side(m[j].dir)<>Side(m[i].dir)) or (m[j].dir='Q') or (m[i].dir='Q') then Continue;
            kj:=MKey(m[j].txt);
            if (Length(ki)<12) or (Length(kj)<12) then same:=(ki=kj) and (m[i].turn=m[j].turn)
            else if Length(ki)<=Length(kj) then same:=Pos(ki,kj)>0
            else same:=Pos(kj,ki)>0;
            if not same then Continue;
            if m[j].ra<>m[i].ra then m[i].ra:=-1;      { one message to several players }
            if ((m[i].date='') and (m[j].date<>'')) or (Length(kj)<Length(ki)) then
            begin                                        { keep the one with date / without the headline }
              m[j].ra:=m[i].ra; m[i]:=m[j]; ki:=kj;
            end;
            drop[j]:=Yes;
          end;
        end;
        j:=0;
        for i:=1 to n do
          if not drop[i] then begin inc(j); if j<>i then m[j]:=m[i] end;
        n:=j;
        for i:=2 to n do                                 { stable insertion sort }
        begin
          x:=m[i]; j:=i-1;
          while (j>=1) and Before(x,m[j]) do begin m[j+1]:=m[j]; dec(j) end;
          m[j+1]:=x;
        end;
      end;

    procedure Load;
      var t    : text;""", s)
s = lit(f, "          if m[i].dir in ['O','Q'] then x:=639-(W+2)*8 else x:=0;", "          if Mine(m[i]) then x:=639-(W+2)*8 else x:=0;      {4.1.35: own ones on the right}", s)
s = lit(f, """          case m[i].dir of
            'Q' : s:=s+'  waiting for the upload';
            'P' : s:=s+'  to all';
          end;""", """          case m[i].dir of
            'Q' : s:=s+'  waiting for the upload';
            'P' : if (r=player) and (m[i].ra<>player) then s:=s+'  from '+RN(m[i].ra)+' to all'
                  else s:=s+'  to all';
          end;
          if (r=player) and (m[i].dir in ['O','Q']) then      {4.1.35: own row - to whom}
          begin
            if m[i].ra=player then s:=s+'  to all'
            else if m[i].ra<0 then s:=s+'  to several'
            else s:=s+'  to '+RN(m[i].ra);
          end;
          s:=Copy(s,1,W);""", s)
s = lit(f, """    procedure Draw;
      var i,j,y,h,x,cnt,first : int;""", """    function RN (x:int) : string;
      var q : string;
      begin
        if (x>=1) and (x<=11) then begin q:=RName[x]; Trim(q); RN:=q end else RN:='?';
      end;

    procedure Draw;
      var i,j,y,h,x,cnt,first : int;""", s)
s = lit(f, "        OutTextXY((Length(rs)+2)*8,0,NuRel[r].name);",
           "        if r=player then OutTextXY((Length(rs)+2)*8,0,'(you) - public and sent messages')     {4.1.35}\n        else OutTextXY((Length(rs)+2)*8,0,NuRel[r].name);", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.36
# Score screen: the victory countdown of planets.nu (c2nu 0.4.33)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.35';", "Version = '4.1.36';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """        SetColor(LightGray);
        s:=NuWinInfo(TTurn^.score[player,1]);
        OutTextXY(636-Length(s)*8,13,s);""", """        s:=NuWinInfo(TTurn^.score[player,1]);
        SetColor(NuWinColor);                  {4.1.36: green - we hold, red - an enemy holds}
        OutTextXY(636-Length(s)*8,13,s);""", s)
save(f, s)

# the countdown comes from the message reader: the host message of planets.nu
# "You currently control enough of the planets to win this sector. You must
# continue to hold for 2 more turns ..." - kept in VPA64WIN<n>.INI (turn, turns, mine)
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, """  ExtFeatReadMessagesHook:=false;
  {writeln('-->'+m.text[5]);}""", """  ExtFeatReadMessagesHook:=false;
  VictoryFromMessage(m);                     {4.1.36}
  {writeln('-->'+m.text[5]);}""", s)
s = lit(f, """function ExtFeatReadMessagesHook(sender:byte; m:Msg): boolean;
var
  i       : int;""", """{4.1.36: planets.nu - the victory countdown from the host message}
procedure VictoryFromMessage (const m:Msg);
  var all : string;
      l,p,n,code : int;
      t : text;
      mine : boolean;
  begin
    if not ADDON.NU then Exit;
    all:='';
    for l:=1 to m.lines do
      if Length(all)<200 then all:=all+' '+m.text[l];
    p:=Pos(' more turn',all);
    if (p=0) or ((Pos('win',all)=0) and (Pos('victor',all)=0)) then Exit;
    l:=p-1;
    while (l>0) and (all[l] in ['0'..'9']) do dec(l);
    Val(Copy(all,l+1,p-l-1),n,code);
    if (code<>0) or (n<1) then Exit;
    mine:=Pos('You currently control',all)>0;
    if IOResult<>0 then ;
    Assign(t,addir+'VPA64WIN'+NStr(player)+'.INI');
    {$I-} Rewrite(t); {$I+}
    if IOResult<>0 then Exit;
    WriteLn(t,'; planets.nu victory countdown, from the host message - written by VPA64');
    WriteLn(t,'Turn=',today);
    WriteLn(t,'Turns=',n);
    WriteLn(t,'Mine=',IIF(mine,1,0));
    Close(t);
  end;

function ExtFeatReadMessagesHook(sender:byte; m:Msg): boolean;
var
  i       : int;""", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """        s:=NuWinInfo(TTurn^.score[player,1]);
        SetColor(NuWinColor);""", """        NuWinLoad;
        s:=NuWinInfo(TTurn^.score[player,1]);
        SetColor(NuWinColor);""", s)
s = lit(f, """function CalcScore (sc:Score4) : int;""", """{4.1.36: the countdown the message reader found for this turn (VPA64WIN<n>.INI)}
procedure NuWinLoad;
  var t : text;
      l : string;
      tu,n,mi,code : int;
  begin
    NuVicTurns:=0; NuVicMine:=False;
    tu:=-1; n:=0; mi:=0;
    if IOResult<>0 then ;
    Assign(t,addir+'VPA64WIN'+NStr(player)+'.INI');
    {$I-} Reset(t); {$I+}
    if IOResult<>0 then Exit;
    while not Eof(t) do
    begin
      ReadLn(t,l);
      if Copy(l,1,5)='Turn=' then Val(Copy(l,6,9),tu,code)
      else if Copy(l,1,6)='Turns=' then Val(Copy(l,7,9),n,code)
      else if Copy(l,1,5)='Mine=' then Val(Copy(l,6,9),mi,code);
    end;
    Close(t);
    if tu<>TTurn^.turn then Exit;
    NuVicTurns:=n; NuVicMine:=mi=1;
  end;

function CalcScore (sc:Score4) : int;""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.37
# Messages: the sent ones (VPA64CHAT.SNT) of all turns - planets.nu does not
# always send them back; a copy that does come back is dropped by Tidy
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.36';", "Version = '4.1.38';", s)
save(f, s)
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "              if (pass=2) and (tu<>TTurn^.turn) then Continue;  { older ones come back with the turn }\n",
           "              {4.1.37: sent ones of all turns - they do not always come back with the turn}\n", s)
save(f, s)



# ---------------------------------------------------------------- 4.1.39
# F10 (scores) <-> Alt-D (diplomacy): each screen goes straight to the other
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.38';", "Version = '4.1.39';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "procedure NuAdvList (r0:int);  {4.1.23}\n",
           "procedure NuAdvList (r0:int);  {4.1.23}\nprocedure ScoreScreens (k:word);   {4.1.39: F10 / Alt-D and from one to the other}\n", s)
s = lit(f, """const	RaceColor	: array [1..11] of byte =""", """var	ScoreJump	: word;     {4.1.39: the screen to go to after this one}

const	RaceColor	: array [1..11] of byte =""", s)
s = lit(f, """	ord('n'),ord('N')       {4.1.22}
		: if Addon.NU and NuInfo then begin NuTable; DrawFirst end;""", """	ord('n'),ord('N')       {4.1.22}
		: if Addon.NU and NuInfo then begin NuTable; DrawFirst end;
	$2000	: if Addon.NU and NuInfo then begin ScoreJump:=$2000; chh:=27 end;   {4.1.39: Alt-D}""", s)
s = lit(f, """    repeat
      chh:=ReadKey;
      if (rows>0) then
      case chh of""", """    repeat
      chh:=ReadKey;
      if chh=$4400 then begin ScoreJump:=$4400; chh:=27 end;   {4.1.39: F10 - the scores}
      if (rows>0) then
      case chh of""", s)
s = lit(f, """{ 4.1.23: the advantages a race can have (VPA64NU.INI: [RACEADV], [ADVINFO],""", """{ 4.1.39: F10 and Alt-D; from one straight to the other }
procedure ScoreScreens (k:word);
  begin
    repeat
      ScoreJump:=0;
      if k=$2000 then NuDiplomacy else WriteScores;
      k:=ScoreJump;
    until k=0;
  end;

{ 4.1.23: the advantages a race can have (VPA64NU.INI: [RACEADV], [ADVINFO],""", s)
save(f, s)

f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, "{f10}	$4400	: WriteScores;", "{f10}	$4400	: ScoreScreens($4400);   {4.1.39}", s)
s = lit(f, "{~d}	$2000	: NuDiplomacy;         {4.1.21}", "{~d}	$2000	: ScoreScreens($2000);   {4.1.21, 4.1.39}", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.40
# Shift-B (planets.nu): homeworld sectors.  With "homeworlds in a circle" the
# homeworlds stand on a ring around the centre at equal angles; the planets
# around a homeworld follow the game settings verycloseplanets (within 81 ly),
# closeplanets (81..162 ly) and otherplanetsminhomeworlddist.  The layer finds
# the planets with that pattern, puts the own homeworld on the ring, divides
# the map into one slice per player and marks where the other homeworlds are
# likely to be.
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.39';", "Version = '4.1.40';", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "procedure DrawStellar (erase:boolean);   {4.1.2: erase = paint everything black}\n  var   i,k,xx,yy,r,st : int;",
"""var   SecDone  : boolean;                          {4.1.40: homeworld sectors, computed once}
      SecOK    : boolean;
      SecN     : int;
      SecCX,SecCY,SecR0,SecA0,SecRMax : double;
      SecHW    : array [0..30] of int;
      SecWhy   : string[60];

function SecAT2 (y,x:double) : double;   { ArcTan2 }
  begin
    if x>0 then SecAT2:=ArcTan(y/x)
    else if x<0 then begin if y>=0 then SecAT2:=ArcTan(y/x)+Pi else SecAT2:=ArcTan(y/x)-Pi end
    else if y>0 then SecAT2:=Pi/2
    else if y<0 then SecAT2:=-Pi/2
    else SecAT2:=0;
  end;

function MaxR (a,b:double) : double;
  begin
    if a>b then MaxR:=a else MaxR:=b;
  end;

{4.1.41: a race named in a text (a map marker): its short name, '' = none}
function SecRaceText (s:string) : string;
  const K : array [1..15] of string[6] = ('fed','liz','bird','fury','fasc','priv','cyb','borg','crys',
                                          'emp','rob','reb','col','horw','klin');
        N : array [1..15] of string[10] = ('Feds','Lizards','Bird Men','Fury','Fury','Privateers','Cyborg','Cyborg',
                                           'Crystals','Empire','Robots','Rebels','Colonies','Horwasp','Fury');
  var i : int;
  begin
    SecRaceText:='';
    for i:=1 to Length(s) do s[i]:=LowerCase(s[i]);
    for i:=1 to 15 do
      if Pos(K[i],s)>0 then begin SecRaceText:=N[i]; Exit end;
  end;

{4.1.40: the pattern of the planets around a homeworld}
procedure SecCompute;
  var i,j,k,vc,cl,od,c81,c162,cother,own,best,minx,maxx,miny,maxy,np : int;
      d,dx,dy,a,ak,da,db,r,step : double;
      cand : array [1..NUM_PLANETS] of boolean;
      ok   : array [1..NUM_PLANETS] of boolean;
      bl,vl : longint;
  begin
    SecDone:=Yes; SecOK:=No; SecWhy:='';
    FillChar(SecHW,SizeOf(SecHW),0);
    vc:=NuSetInt('verycloseplanets'); cl:=NuSetInt('closeplanets');
    od:=NuSetInt('otherplanetsminhomeworlddist');
    if vc+cl=0 then begin SecWhy:='no homeworld pattern in the game settings'; Exit end;
    minx:=32000; maxx:=-32000; miny:=32000; maxy:=-32000; np:=0;
    for i:=1 to NUM_PLANETS do
    begin
      ok[i]:=(TTurn^.data^.xyplan[i,1]>0) and (TTurn^.data^.xyplan[i,1]<>-1) and not NuPlanetoid(i);
      if ok[i] then
      begin
        inc(np);
        if TTurn^.data^.xyplan[i,1]<minx then minx:=TTurn^.data^.xyplan[i,1];
        if TTurn^.data^.xyplan[i,1]>maxx then maxx:=TTurn^.data^.xyplan[i,1];
        if TTurn^.data^.xyplan[i,2]<miny then miny:=TTurn^.data^.xyplan[i,2];
        if TTurn^.data^.xyplan[i,2]>maxy then maxy:=TTurn^.data^.xyplan[i,2];
      end;
    end;
    if np<10 then begin SecWhy:='too few planets'; Exit end;
    SecCX:=(minx+maxx)/2; SecCY:=(miny+maxy)/2;
    for i:=1 to NUM_PLANETS do
    begin
      cand[i]:=No;
      if not ok[i] then Continue;
      c81:=0; c162:=0; cother:=0;
      for j:=1 to NUM_PLANETS do
        if ok[j] and (j<>i) then
        begin
          dx:=TTurn^.data^.xyplan[j,1]-TTurn^.data^.xyplan[i,1]; dy:=TTurn^.data^.xyplan[j,2]-TTurn^.data^.xyplan[i,2];
          d:=Sqrt(dx*dx+dy*dy);
          if d<=81 then inc(c81);
          if d<=162 then inc(c162)
          else if d<od then inc(cother);
        end;
      cand[i]:=(c81>=vc) and (c162=vc+cl) and (cother=0);
    end;
        { 4.1.41: a homeworld has always 50 degrees - known planets with another
      climate are none; ours is the one with the most colonists (at 50 degrees) }
    for i:=1 to NUM_PLANETS do
      if cand[i] and (TTurn^.data^.planet[i]<>nil) and (TTurn^.data^.planet[i]^.climate>=0) and
         (TTurn^.data^.planet[i]^.climate<>50) then cand[i]:=No;
    own:=0; bl:=-1;
    for i:=1 to NUM_PLANETS do
      if ok[i] and (TTurn^.data^.planet[i]<>nil) and (TTurn^.data^.planet[i]^.owner=player) then
      begin
        vl:=TTurn^.data^.planet[i]^.colonists;
        if TTurn^.data^.planet[i]^.climate=50 then vl:=vl+1000000000;
        if vl>bl then begin bl:=vl; own:=i end;
      end;
    if own=0 then begin SecWhy:='own homeworld not found'; Exit end;
    SecN:=0;
    for i:=1 to 30 do if NuPlName[i]<>'' then inc(SecN);
    if SecN<2 then SecN:=11;
    if SecN>30 then SecN:=30;
    dx:=TTurn^.data^.xyplan[own,1]-SecCX; dy:=TTurn^.data^.xyplan[own,2]-SecCY;
    SecR0:=Sqrt(dx*dx+dy*dy); SecA0:=SecAT2(dy,dx);
    SecRMax:=0;
    for i:=1 to NUM_PLANETS do
      if ok[i] then
      begin
        dx:=TTurn^.data^.xyplan[i,1]-SecCX; dy:=TTurn^.data^.xyplan[i,2]-SecCY;
        d:=Sqrt(dx*dx+dy*dy);
        if d>SecRMax then SecRMax:=d;
      end;
    SecRMax:=SecRMax+40;
    step:=2*Pi/SecN;
    SecHW[0]:=own;
    for k:=1 to SecN-1 do
    begin
      ak:=SecA0+k*step;
      best:=0; db:=1e9;
      for i:=1 to NUM_PLANETS do
        if cand[i] and (i<>own) then
        begin
          dx:=TTurn^.data^.xyplan[i,1]-SecCX; dy:=TTurn^.data^.xyplan[i,2]-SecCY;
          r:=Sqrt(dx*dx+dy*dy);
          a:=SecAT2(dy,dx)-ak;
          while a>Pi do a:=a-2*Pi;
          while a<-Pi do a:=a+2*Pi;
          { 4.1.41: the ring is not exact - planets.nu puts homeworlds some
            hundred ly nearer or farther; the angle counts most }
          if (Abs(r-SecR0)<=MaxR(SecR0*0.4,180)) and (Abs(a)<=step*0.45) then
          begin
            da:=Abs(a)/step*2+Abs(r-SecR0)/MaxR(SecR0*0.4,180);
            if da<db then begin db:=da; best:=i end;
          end;
        end;
      SecHW[k]:=best;
    end;
    SecOK:=Yes;
  end;

{4.1.41: the race seen most in each slice (planets with a known owner) }
procedure SecOwners (var who:array of int);
  var i,k,o,best : int;
      a,step,dx,dy,hx,hy : double;
      cnt : array [0..30,0..11] of int;
  begin
    FillChar(cnt,SizeOf(cnt),0);
    step:=2*Pi/SecN;
    for i:=1 to NUM_PLANETS do
    with TTurn^.data^ do
    begin
      o:=0;
      if planet[i]<>nil then o:=planet[i]^.owner;
      if (o<=0) and (eplan[i].owner>0) then o:=eplan[i].owner;
      if (o<1) or (o>11) or (o=player) or (xyplan[i,1]<=0) then Continue;
      dx:=xyplan[i,1]-SecCX; dy:=xyplan[i,2]-SecCY;
      if Sqrt(dx*dx+dy*dy)<SecR0*0.4 then Continue;      { the middle belongs to nobody }
      a:=SecAT2(dy,dx)-SecA0;
      while a<-step/2 do a:=a+2*Pi;
      while a>=2*Pi-step/2 do a:=a-2*Pi;
      k:=Round(a/step);
      if (k<0) or (k>=SecN) then Continue;
      { near the homeworld of the slice (162 ly - its own cluster) counts 10 times }
      if SecHW[k]>0 then begin hx:=xyplan[SecHW[k],1]; hy:=xyplan[SecHW[k],2] end
      else begin hx:=SecCX+SecR0*Cos(SecA0+k*step); hy:=SecCY+SecR0*Sin(SecA0+k*step) end;
      dx:=xyplan[i,1]-hx; dy:=xyplan[i,2]-hy;
      if Sqrt(dx*dx+dy*dy)<=162 then inc(cnt[k,o],10) else inc(cnt[k,o]);
    end;
    for k:=0 to SecN-1 do
    begin
      who[k]:=0; best:=0;
      for o:=1 to 11 do
        if cnt[k,o]>best then begin best:=cnt[k,o]; who[k]:=o end;
      { the homeworld found there decides, when we know its owner }
      if (SecHW[k]>0) and (TTurn^.data^.planet[SecHW[k]]<>nil) and
         (TTurn^.data^.planet[SecHW[k]]^.owner in [1..11]) and (TTurn^.data^.planet[SecHW[k]]^.owner<>player) then
        who[k]:=TTurn^.data^.planet[SecHW[k]]^.owner;
    end;
  end;

{4.1.41: a map marker with a race name near the homeworld of slice k}
function SecMarkRace (k:int) : string;
  var i : int;
      hx,hy,dx,dy,step : double;
      rn : string;
  begin
    SecMarkRace:='';
    step:=2*Pi/SecN;
    with TTurn^.data^ do
    begin
      if SecHW[k]>0 then begin hx:=xyplan[SecHW[k],1]; hy:=xyplan[SecHW[k],2] end
      else begin hx:=SecCX+SecR0*Cos(SecA0+k*step); hy:=SecCY+SecR0*Sin(SecA0+k*step) end;
      if mark=nil then Exit;
      for i:=1 to nmark do
        if mark^[i].mtype<>mrkNone then
        begin
          dx:=mark^[i].x-hx; dy:=mark^[i].y-hy;
          if Sqrt(dx*dx+dy*dy)>200 then Continue;
          rn:=SecRaceText(GetMarkText(i));
          if rn<>'' then begin SecMarkRace:=rn; Exit end;
        end;
    end;
  end;

procedure DrawSectors (erase:boolean);   {4.1.40: Shift-B}
  var k,xx,yy,x2,y2,r : int;
      ak,step : double;
      t : string[30];
      rn : string;
      who : array [0..30] of int;
  procedure SC (c:byte);
    begin
      if erase then SetColor(Black) else SetColor(c);
    end;
  begin
    if not SecDone then SecCompute;
    if not SecOK then
    begin
      SC(LightRed);
      OutTextXY(4,466,'Shift-B: '+SecWhy);
      Exit;
    end;
    SetViewPort(0,0,479,479,ClipOn);
    step:=2*Pi/SecN;
    SecOwners(who);                                {4.1.41}
    for k:=0 to SecN-1 do
    begin
      { border between slice k and k+1 }
      ak:=SecA0+(k+0.5)*step;
      Abs2Scr(Round(SecCX),Round(SecCY),xx,yy);
      Abs2Scr(Round(SecCX+SecRMax*Cos(ak)),Round(SecCY+SecRMax*Sin(ak)),x2,y2);
      SetLineStyle(DashedLn,0,NormWidth);
      SC(DarkGray);
      Line(xx,yy,x2,y2);
      SetLineStyle(SolidLn,0,NormWidth);
      { the homeworld of slice k: found (circle of warp 9 = 81 ly) or expected (cross) }
      ak:=SecA0+k*step;
      r:=81*ratio2 div ratio1;
      if SecHW[k]>0 then
      begin
        Abs2Scr(TTurn^.data^.xyplan[SecHW[k],1],TTurn^.data^.xyplan[SecHW[k],2],xx,yy);
        if k=0 then SC(LightGreen) else SC(LightRed);
        if k=0 then DrawWCircle(xx,yy,r) else DashDotWCircle(xx,yy,r);
      end
      else begin
        Abs2Scr(Round(SecCX+SecR0*Cos(ak)),Round(SecCY+SecR0*Sin(ak)),xx,yy);
        SC(Brown);
        Line(xx-4,yy-4,xx+4,yy+4); Line(xx-4,yy+4,xx+4,yy-4);
      end;
      { slice number seen from us, outside on the rim }
      if k=0 then t:='you'
      else if k<=SecN div 2 then t:='+'+NStr0(k)
      else t:='-'+NStr0(SecN-k);
      rn:='';
      if k>0 then rn:=SecMarkRace(k);              {4.1.41: your map marker decides}
      if rn<>'' then t:=t+' '+rn
      else if (k>0) and (who[k]>0) then            {4.1.41: else the race seen most there}
      begin
        rn:=RaceName[who[k]]; Trim(rn);
        t:=t+' '+rn+'?';
      end;
      Abs2Scr(Round(SecCX+(SecR0+130)*Cos(ak)),Round(SecCY+(SecR0+130)*Sin(ak)),xx,yy);
      SC(IIF(k=0,LightGreen,Brown));
      OutTextXY(xx-Length(t)*4,yy-4,t);
    end;
    SetViewPort(0,0,639,479,ClipOn);
  end;

procedure DrawStellar (erase:boolean);   {4.1.2: erase = paint everything black}
  var   i,k,xx,yy,r,st : int;""", s)
s = lit(f, "      if Addon.NU and NuShowK then DrawStellar(No); {4.1.1}\n",
           "      if Addon.NU and NuShowK then DrawStellar(No); {4.1.1}\n      if Addon.NU and NuShowB then DrawSectors(No); {4.1.40}\n", s)
s = lit(f, "{_m}    ord('M'): begin showM:=not showM; WriteShows; MouseMove; DrawMap(No) end;",
"""{_b}    ord('B'): if Addon.NU then     {4.1.40: homeworld sectors}
                  begin
                    NuShowB:=not NuShowB;
                    if not NuShowB then begin DrawSectors(Yes); Clear(0,0,479,479) end;   {4.1.41: all of it}
                    WriteShows; MouseMove; DrawMap(Yes);
                  end;
{_m}    ord('M'): begin showM:=not showM; WriteShows; MouseMove; DrawMap(No) end;""", s)
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """      SetColor(IIF(NuShowK,White,DarkGray));
      OutTextXY(576,8,'K');""", """      SetColor(IIF(NuShowK,White,DarkGray));
      OutTextXY(576,8,'K');
      SetColor(IIF(NuShowB,White,DarkGray));      {4.1.40}
      OutTextXY(568,8,'B');""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.41
# Alt-D: the games one has played together with each player (c2nu 0.4.33
# players: Together, T1..) - white name in the list, block on the profile page
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.40';", "Version = '4.1.41';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """                 ng        : int;
                 g         : array [1..12] of string[90];
               end;""", """                 ng        : int;
                 g         : array [1..12] of string[90];
                 nt        : int;                       {4.1.41: games played together}
                 tg        : array [1..8] of string[90];
               end;""", s)
s = lit(f, """        else if (Length(k)>=2) and (k[1]='G') and (k[2] in ['0'..'9']) and (ng<12) then""",
"""        else if (Length(k)>=2) and (k[1]='T') and (k[2] in ['0'..'9']) then   {4.1.41}
        begin
          if nt<8 then begin inc(nt); tg[nt]:=v end;
        end
        else if (Length(k)>=2) and (k[1]='G') and (k[2] in ['0'..'9']) and (ng<12) then""", s)
# profile page: the block "Played with you" above the last games
s = lit(f, """        y:=y+18;
        SetColor(White); OutTextXY(4,y,'Last games');""", """        y:=y+18;
        if nt>0 then                                   {4.1.41}
        begin
          SetColor(White); OutTextXY(4,y,'Played with you');
          for i:=1 to nt do
          begin
            gs:=tg[i];
            for n:=1 to 7 do
            begin
              p:=Pos(',',gs);
              if p=0 then p:=Length(gs)+1;
              fld[n mod 7+1]:=Copy(gs,1,p-1);     { 2..7 = id,year,state,myrace,myrank,hisrace; 1 = hisrank }
              Delete(gs,1,p);
            end;
            { fields: 2 id, 3 year, 4 state, 5 my race, 6 my rank, 7 his race, 1 his rank; slots and name in gs }
            p:=Pos(',',gs); a:=Copy(gs,1,p-1); Delete(gs,1,p);
            s:=fld[3]+' '+Copy(gs+'                          ',1,26)+' ('+a+')';
            n:=PVal(fld[5]);
            if (n>=1) and (n<=12) then s:=s+'  you '+NuRaceShort[n] else s:=s+'  you ?';
            if PVal(fld[6])>0 then s:=s+' '+fld[6]+'.';
            n:=PVal(fld[7]);
            if (n>=1) and (n<=12) then s:=s+', '+NuRaceShort[n] else s:=s+', ?';
            if PVal(fld[1])>0 then s:=s+' '+fld[1]+'.';
            if fld[4]='running' then begin SetColor(LightCyan); s:=s+'  running' end
            else if (PVal(fld[6])>0) and (PVal(fld[1])>0) and (PVal(fld[6])<PVal(fld[1])) then SetColor(LightGreen)
            else if (PVal(fld[6])>0) and (PVal(fld[1])>0) and (PVal(fld[6])>PVal(fld[1])) then SetColor(LightRed)
            else SetColor(LightGray);
            if fld[4]='idropped' then s:=s+'  you left'
            else if fld[4]='hedropped' then s:=s+'  he left';
            OutTextXY(4,y+12*i,Copy(s,1,79));
          end;
          y:=y+12*nt+18;
          if ng>10-nt then ng:=10-nt;                  { the last games below get less room }
        end;
        SetColor(White); OutTextXY(4,y,'Last games');""", s)
# list: white name = played together before
s = lit(f, """          OutTextXY(18*8,y,Copy(PlName(r),1,10));
          if PProf[r].ok and (PProf[r].err='') then PStars(29*8-4,y,PProf[r].stars,No);""",
"""          if PProf[r].nt>0 then SetColor(White);       {4.1.41: played together before}
          OutTextXY(18*8,y,Copy(PlName(r),1,10));
          SetColor(LightGray);
          if PProf[r].ok and (PProf[r].err='') then PStars(29*8-4,y,PProf[r].stars,No);""", s)
s = lit(f, """      SetColor(LightGray);   OutTextXY(4+45*8,y+40,'= level the host has now');""",
"""      SetColor(LightGray);   OutTextXY(4+45*8,y+40,'= level the host has now');
      if PProfOK and (msg='') then                     {4.1.41}
      begin
        SetColor(White);     OutTextXY(4,y+52,'white name');
        SetColor(LightGray); OutTextXY(4+11*8,y+52,'= you have played with him before (P: the games)');
      end;""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.42
# Shift-B also shows what the enemy sees: circles of the ship scan range around
# enemy ships of this turn (planets.nu shipscanrange, default 300 ly).  Shift-F11:
# S-Seen - an own ship inside such a circle (or of an enemy planet), P-Sweep -
# an own planet with less than 16 defense posts within 200 ly of an enemy ship
# (sensor sweep).  The letters B and K no longer leave fragments.
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.41';", "Version = '4.1.42';", s)
s = lit(f, "function  InterdictInfo (n:int; var txt:string; var col:int) : boolean;\n",
"""function  InterdictInfo (n:int; var txt:string; var col:int) : boolean;
function  NuShipScan : int;                                      {4.1.42}
function  EnemySees (x,y,range:int) : int;                       {4.1.42}
""", s)
s = lit(f, """{ 4.1.29: the line for the ship screen.  Red: an own ship is held by a foreign""",
"""{ 4.1.42: planets.nu - the range in which ships are seen (shipscanrange) }
function NuShipScan : int;
  begin
    NuShipScan:=300;
    if ADDON.NU and (NuSetInt('shipscanrange')>0) then NuShipScan:=NuSetInt('shipscanrange');
  end;

{ 4.1.42: an enemy ship of this turn (number > 0) or an enemy planet (- number)
  within range of x,y; 0 = none }
function EnemySees (x,y,range:int) : int;
  var i : int;
  begin
    EnemySees:=0;
    with TTurn^.data^ do
    begin
      for i:=1 to NUM_SHIPS do
        if (ship[i]<>nil) and (ship[i]^.owner>0) and (ship[i]^.owner<>player) and
           (ship[i]^.when=TTurn^.turn) and (Distance(x,y,ship[i]^.x,ship[i]^.y)<=range) then
        begin EnemySees:=i; Exit end;
      if range>=NuShipScan then
        for i:=1 to NUM_PLANETS do
          if (planet[i]<>nil) and (planet[i]^.owner>0) and (planet[i]^.owner<=11) and (planet[i]^.owner<>player) and
             (xyplan[i,1]>0) and (Distance(x,y,xyplan[i,1],xyplan[i,2])<=range) then
          begin EnemySees:=-i; Exit end;
    end;
  end;

{ 4.1.29: the line for the ship screen.  Red: an own ship is held by a foreign""", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, """                if InterdictInfo(i,itx,itc) and (itc<>LightGreen) then   {4.1.29}""",
"""                if ADDON.NU and (EnemySees(x,y,NuShipScan)<>0) then        {4.1.42: the enemy sees it}
                begin
                  AddMenuItem('S-Seen   :'+Nstr(i),Yellow,No);
                  ids[mline]:=1000+i; inc(mline);
                end;
                if InterdictInfo(i,itx,itc) and (itc<>LightGreen) then   {4.1.29}""", s)
s = lit(f, """                  if ((not CMistakes.detect) and (defense<15) and (colonists>=15) and
                      ((mines>=20) or (factories>=15))) then begin""",
"""                  if ADDON.NU and (defense<16) and (colonists>0) and       {4.1.42: sensor sweep of a near enemy ship}
                     ((factories>15) or (mines>20)) and                       {   - only with industry: NU rule}
                     (EnemySees(TTurn^.data^.xyplan[i,1],TTurn^.data^.xyplan[i,2],200)>0) then begin
                         AddMenuItem('P-Sweep:  '+Nstr(i),Red,No);
                         ids[mline]:=i;
                         inc(mline);
                      end
                  else
                  if ((not CMistakes.detect) and (defense<15) and (colonists>=15) and
                      ((mines>=20) or (factories>=15))) then begin""", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "  var k,xx,yy,x2,y2,r : int;\n      ak,step : double;", "  const SXMax = 1500;\n  var k,xx,yy,x2,y2,r : int;\n      ne,nos,np,lo,hi,pass,a,j : int;              {4.1.42}\n      sx,sy : array [1..SXMax] of int;\n      inside : boolean;\n      ak,step : double;", s)
s = lit(f, """    SetViewPort(0,0,479,479,ClipOn);
    step:=2*Pi/SecN;
    SecOwners(who);                                {4.1.41}""",
"""    SetViewPort(0,0,479,479,ClipOn);
    step:=2*Pi/SecN;
    SecOwners(who);                                {4.1.41}
    { 4.1.42: who sees what - scan range dotted, sensor sweep 200 ly dashed; of several
      objects only the outline. Enemy ships of this turn: red / orange. Ours: ships
      green, planets light green (scan), our ships green dashed (sweep) }
    ne:=0;
    for k:=1 to NUM_SHIPS do
      with TTurn^.data^ do
        if (ne<SXMax) and (ship[k]<>nil) and (ship[k]^.owner>0) and (ship[k]^.owner<>player)
           and (ship[k]^.when=TTurn^.turn) then
        begin
          inc(ne);
          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[ne],sy[ne]);
        end;
    nos:=ne;
    for k:=1 to NUM_SHIPS do
      with TTurn^.data^ do
        if (nos<SXMax) and (ship[k]<>nil) and (ship[k]^.owner=player) and (ship[k]^.when=TTurn^.turn) then
        begin
          inc(nos);
          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[nos],sy[nos]);
        end;
    np:=nos;
    for k:=1 to NuMaxPlan do
      with TTurn^.data^ do
        if (np<SXMax) and (planet[k]<>nil) and (planet[k]^.owner=player) and (xyplan[k,1]>=0) then
        begin
          inc(np);
          Abs2Scr(xyplan[k,1],xyplan[k,2],sx[np],sy[np]);
        end;
    for pass:=1 to 4 do
    begin
      case pass of
        1 : begin lo:=1;    hi:=ne; r:=long(NuShipScan)*ratio2 div ratio1 end;
        2 : begin lo:=1;    hi:=ne; r:=long(200)*ratio2 div ratio1 end;
        3 : begin lo:=ne+1; hi:=np; r:=long(NuShipScan)*ratio2 div ratio1 end;
        4 : begin lo:=ne+1; hi:=nos; r:=long(200)*ratio2 div ratio1 end;
      end;
      if r<2 then Continue;
      for k:=lo to hi do
      begin
        case pass of
          1 : SC(Red);
          2 : SC(Brown);
          3 : if k<=nos then SC(Green) else SC(LightGreen);
          4 : SC(Green);
        end;
        if (sx[k]+r<0) or (sx[k]-r>479) or (sy[k]+r<0) or (sy[k]-r>479) then Continue;
        for a:=0 to 179 do
        begin
          ak:=a*Pi/90;
          xx:=sx[k]+Round(r*Cos(ak)); yy:=sy[k]+Round(r*Sin(ak));
          inside:=No;
          for j:=lo to hi do
            if (j<>k) and (Sqr(long(xx-sx[j]))+Sqr(long(yy-sy[j]))<Sqr(long(r)-1)) then
            begin inside:=Yes; Break end;
          if inside then Continue;
          if odd(pass) then
          begin
            if (a mod 2=0) and (xx>=0) and (xx<=479) and (yy>=0) and (yy<=479) then PutPixel(xx,yy,GetColor);
          end
          else if (a div 3) mod 2=0 then
          begin
            ak:=(a+1)*Pi/90;
            Line(xx,yy,sx[k]+Round(r*Cos(ak)),sy[k]+Round(r*Sin(ak)));
          end;
        end;
      end;
    end;""", s)
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """procedure WriteShows;
  begin
""", """procedure WriteShows;
  begin
    SetTextJustify(LeftText,TopText);       {4.1.42: else B and K leave pieces}
    Clear(568,0,639,15);
""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.42b
# Alt-D chat writes normal VPA outbox messages (MESSn.DAT) - edit and delete them
# in the message editor; the chat shows the waiting ones from the outbox (c2nu 0.4.34)
f = 'vpa/messages.pas'; s = load(f)
s = lit(f, """procedure AddMessage (race:byte; var m:Msg);
procedure CloseMessageFile;""", """procedure AddMessage (race:byte; var m:Msg);
procedure CloseMessageFile;
procedure ChatAddOut (race:byte; var m:Msg);                          {4.1.42}
function  ChatOutCount : int;                                          {4.1.42}
function  ChatOutRead (i:int; var txt:AnsiString) : byte;              {4.1.42}""", s)
s = lit(f, """procedure CloseMessageFile;
  begin
    CloseData(f);
  end;""", """procedure CloseMessageFile;
  begin
    CloseData(f);
  end;

{ 4.1.42: the chat of the diplomacy screen (Alt-D) - a message into the outbox of this turn }
procedure ChatAddOut (race:byte; var m:Msg);
  var n  : int;
      mt : MsgType;
  begin
    n:=turn; turn:=today; mt:=msgt;
    msgt:=m_Out;
    Find1stOMsg;
    AddMessage(race,m);
    CloseMessageFile;
    turn:=n; msgt:=mt;
  end;

function ChatOutCount : int;
  var g : file;
      n : word;
  begin
    ChatOutCount:=0;
    if not OpenRW(g,'MESS'+plstr+'.DAT',No) then Exit;
    n:=0;
    if FileSize(g)>=2 then BlockRead(g,n,2);
    if IOResult<>0 then n:=0;
    CloseData(g);
    ChatOutCount:=n;
  end;

function Trim2 (const a:string) : string;
  var s : string;
  begin
    s:=a;
    while (s<>'') and (s[1]=' ') do Delete(s,1,1);
    while (s<>'') and (s[Length(s)]=' ') do Delete(s,Length(s),1);
    Trim2:=s;
  end;

{ outbox message i as one text: the header lines dropped; a full line goes on with
  the next one, a short line ends a paragraph (" / "); returns the race it goes to }
function ChatOutRead (i:int; var txt:AnsiString) : byte;
  var g   : file;
      m   : Msg;
      k,a,w : int;
      hard  : boolean;
  begin
    ChatOutRead:=0; txt:='';
    if not OpenRW(g,'MESS'+plstr+'.DAT',No) then Exit;
    ChatOutRead:=ReadMessage(g,i,m,0,No);
    CloseData(g);
    a:=1;
    while (a<=m.lines) and ((Trim2(m.text[a])='') or (Copy(Trim2(m.text[a]),1,2)='<<')
          or (UpCase(Copy(Trim2(m.text[a]),1,5))='FROM:') or (UpCase(Copy(Trim2(m.text[a]),1,3))='TO:')) do inc(a);
    hard:=No;
    for k:=a to m.lines do
    begin
      if m.text[k]='' then begin hard:=Yes; Continue end;
      if txt='' then txt:=m.text[k]
      else begin
        w:=Pos(' ',m.text[k]+' ')-1;
        if (not hard) and (Length(m.text[k-1])+1+w>40) then txt:=txt+' '+m.text[k]
        else txt:=txt+' / '+m.text[k];
      end;
      hard:=No;
    end;
  end;""", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "uses	ptcgraph,StrF,Screen,Mouse,Keyboard,NuGame;   {4.1.20}",
           "uses	ptcgraph,StrF,Screen,Mouse,Keyboard,NuGame,Messages;   {4.1.20; 4.1.42 Messages: the outbox}", s)
s = lit(f, "          tu,ra,code,pass : int;", "          tu,ra,code,pass,i : int;\n          oc   : AnsiString;", s)
s = lit(f, """          Close(t);
        end;
        Tidy;
      end;""", """          Close(t);
        end;
        { 4.1.42: the outbox of this turn (written here or in the message editor) }
        for i:=1 to ChatOutCount do
        begin
          if n>=MaxM then Break;
          ra:=ChatOutRead(i,oc);
          if (oc='') or (ra<1) or (ra>11) then Continue;
          if r=player then
          begin
            if (n>0) and (m[n].dir='Q') and (m[n].txt=oc) then begin m[n].ra:=-1; Continue end;
          end
          else if ra<>r then Continue;
          inc(n);
          m[n].dir:='Q'; m[n].turn:=today; m[n].ra:=ra; m[n].date:=''; m[n].txt:=oc;
        end;
        Tidy;
      end;""", s)
s = lit(f, """        if (kk=13) and (inp<>'') then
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
        end;""", """        if (kk=13) and (inp<>'') then           { 4.1.42: as a normal outbox message }
        begin
          mm.lines:=0; rest:=inp;
          while (rest<>'') and (mm.lines<20) do
          begin
            while (rest<>'') and (rest[1]=' ') do Delete(rest,1,1);
            if rest='' then Break;
            if Length(rest)<=40 then q:=Length(rest)+1
            else begin
              q:=41;
              while (q>1) and (rest[q]<>' ') do dec(q);
              if q<=1 then q:=41;
            end;
            inc(mm.lines);
            mm.text[mm.lines]:=Copy(rest,1,q-1);
            Delete(rest,1,q-1);
          end;
          if mm.lines>0 then
            if r<>player then ChatAddOut(r,mm)
            else for q:=1 to 11 do                    { own row: to every other player }
              if (q<>player) and NuRel[q].known then ChatAddOut(q,mm);
        end;""", s)
s = lit(f, """    procedure Write1;
      var t : text;
          kk : word;""", """    procedure Write1;
      var kk   : word;
          mm   : Messages.Msg;
          rest : AnsiString;
          q    : int;""", s)
save(f, s)

# ---------------------------------------------------------------- 4.1.42c
# profile page "Played with you": clear columns - year, game, players, your race + place, his race + place
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "procedure PProfPage (var list:array of byte; cnt:int; var cur:int);",
"""{4.1.42: 1st 2nd 3rd 4th ..}
function Place (n:int) : string;
  var a : string;
  begin
    Str(n,a);
    if (n mod 100>=11) and (n mod 100<=13) then Place:=a+'th'
    else case n mod 10 of
      1 : Place:=a+'st';
      2 : Place:=a+'nd';
      3 : Place:=a+'rd';
      else Place:=a+'th';
    end;
  end;

function PadR (const a:string; w:int) : string;
  begin
    PadR:=Copy(a+'                              ',1,w);
  end;

procedure PProfPage (var list:array of byte; cnt:int; var cur:int);""", s)
s = lit(f, """          SetColor(White); OutTextXY(4,y,'Played with you');""",
"""          SetColor(White); OutTextXY(4,y,'Played with you');
          SetColor(LightGray); OutTextXY(4+16*8,y,'(green: you ended better, red: he did, cyan: running)');""", s)
s = lit(f, """            s:=fld[3]+' '+Copy(gs+'                          ',1,26)+' ('+a+')';
            n:=PVal(fld[5]);
            if (n>=1) and (n<=12) then s:=s+'  you '+NuRaceShort[n] else s:=s+'  you ?';
            if PVal(fld[6])>0 then s:=s+' '+fld[6]+'.';
            n:=PVal(fld[7]);
            if (n>=1) and (n<=12) then s:=s+', '+NuRaceShort[n] else s:=s+', ?';
            if PVal(fld[1])>0 then s:=s+' '+fld[1]+'.';""",
"""            s:=fld[3]+' '+PadR(gs,19)+' '+PadR(a+' pl',6);
            n:=PVal(fld[5]);
            if (n>=1) and (n<=12) then s:=s+'you: '+PadR(NuRaceShort[n],10) else s:=s+'you: ?         ';
            if PVal(fld[6])>0 then s:=s+' '+PadR(Place(PVal(fld[6])),5) else s:=s+'      ';
            n:=PVal(fld[7]);
            if (n>=1) and (n<=12) then s:=s+'he: '+PadR(NuRaceShort[n],10) else s:=s+'he: ?         ';
            if PVal(fld[1])>0 then s:=s+' '+Place(PVal(fld[1]));""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.42d
# Shift-B: the player names a slice himself (Ctrl-K at the cursor); the frame
# corner of the coordinates no longer touches the letters B / K
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """      SecHW    : array [0..30] of int;
      SecWhy   : string[60];""", """      SecHW    : array [0..30] of int;
      SecWhy   : string[60];
      SecLab   : array [0..30] of string[20];         {4.1.42: names the player gave}

{4.1.42: VPA64SECT<n>.INI - "slice=name", slice 1..30 counted from our own}
procedure SecLabLoad;
  var t : text;
      l : string;
      p,k,code : int;
  begin
    for k:=0 to 30 do SecLab[k]:='';
    if IOResult<>0 then ;
    Assign(t,addir+'VPA64SECT'+plstr+'.INI');
    {$I-} Reset(t); {$I+}
    if IOResult<>0 then Exit;
    while not Eof(t) do
    begin
      {$I-} ReadLn(t,l); {$I+}
      if IOResult<>0 then Break;
      p:=Pos('=',l);
      if (p<2) or (l[1]=';') then Continue;
      Val(Copy(l,1,p-1),k,code);
      if (code=0) and (k>=1) and (k<=30) then SecLab[k]:=Copy(l,p+1,20);
    end;
    Close(t);
  end;

procedure SecLabSave;
  var t : text;
      k : int;
  begin
    if IOResult<>0 then ;
    Assign(t,addir+'VPA64SECT'+plstr+'.INI');
    {$I-} Rewrite(t); {$I+}
    if IOResult<>0 then Exit;
    WriteLn(t,'; VPA64 Shift-B: the names you gave the slices (Ctrl-K), slice=name;');
    WriteLn(t,'; slice 1 is +1 on the map, the last one is -1; yours is not named');
    for k:=1 to 30 do
      if SecLab[k]<>'' then WriteLn(t,k,'=',SecLab[k]);
    Close(t);
  end;""", s)
s = lit(f, """    SecDone:=Yes; SecOK:=No; SecWhy:='';
    FillChar(SecHW,SizeOf(SecHW),0);""", """    SecDone:=Yes; SecOK:=No; SecWhy:='';
    FillChar(SecHW,SizeOf(SecHW),0);
    SecLabLoad;                                    {4.1.42}""", s)
s = lit(f, """      rn:='';
      if k>0 then rn:=SecMarkRace(k);              {4.1.41: your map marker decides}
      if rn<>'' then t:=t+' '+rn""", """      rn:='';
      if (k>0) and (SecLab[k]<>'') then t:=t+' '+SecLab[k]     {4.1.42: your own name for it first}
      else begin
      if k>0 then rn:=SecMarkRace(k);              {4.1.41: your map marker decides}
      if rn<>'' then t:=t+' '+rn""", s)
s = lit(f, """        rn:=RaceName[who[k]]; Trim(rn);
        t:=t+' '+rn+'?';
      end;
      Abs2Scr(Round(SecCX+(SecR0+130)*Cos(ak)),Round(SecCY+(SecR0+130)*Sin(ak)),xx,yy);
      SC(IIF(k=0,LightGreen,Brown));""", """        rn:=RaceName[who[k]]; Trim(rn);
        t:=t+' '+rn+'?';
      end;
      end;
      Abs2Scr(Round(SecCX+(SecR0+130)*Cos(ak)),Round(SecCY+(SecR0+130)*Sin(ak)),xx,yy);
      if (k>0) and (SecLab[k]<>'') then SC(White) else SC(IIF(k=0,LightGreen,Brown));
      xx:=xx-Length(t)*4;                          {4.1.42: the whole name inside the map}
      if xx+Length(t)*8>477 then xx:=477-Length(t)*8;
      if xx<2 then xx:=2;
      if yy<6 then yy:=6;
      if yy>470 then yy:=470;
      OutTextXY(xx,yy-4,t);
      t:='';""", s)
s = lit(f, """procedure DrawStellar (erase:boolean);   {4.1.2: erase = paint everything black}""",
"""{4.1.42: Ctrl-K - the player names the slice under the cursor}
procedure SecLabel;
  var ax,ay,k : int;
      a,step  : double;
      s       : string[40];
  begin
    if not SecDone then SecCompute;
    if not SecOK then Exit;
    Scr2Abs(MouseX,MouseY,ax,ay);
    step:=2*Pi/SecN;
    a:=SecAT2(ay-SecCY,ax-SecCX)-SecA0;
    while a<-step/2 do a:=a+2*Pi;
    while a>=2*Pi-step/2 do a:=a-2*Pi;
    k:=Round(a/step);
    if (k<0) or (k>=SecN) then Exit;
    Clear(0,464,479,479);
    SetColor(Yellow);
    if k=0 then
    begin
      OutTextXY(4,466,'Ctrl-K: this is your own slice - put the cursor into another');
      Exit;
    end;
    if k<=SecN div 2 then s:='+'+NStr0(k) else s:='-'+NStr0(SecN-k);
    OutTextXY(4,466,'Slice '+s+' - name (empty: automatic):');
    s:=GetStrMore(4+38*8,466,16,SecLab[k]);
    if GetStrKey=27 then begin Clear(0,464,479,479); Exit end;
    Trim(s);
    DrawSectors(Yes);
    SecLab[k]:=s;
    SecLabSave;
    Clear(0,0,479,479);
  end;

procedure DrawStellar (erase:boolean);   {4.1.2: erase = paint everything black}""", s)
s = lit(f, """{^v}    22       : ShowTeleport; """, """{^v}    22       : ShowTeleport; 
{^k}    11      : if Addon.NU and NuShowB then begin SecLabel; MouseMove; DrawMap(Yes) end;   {4.1.42}""", s)
save(f, s)

# 4.1.42d: the frame of the coordinates stays as it was (only the bits next to B go, in WriteShows)
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """    Line(MX0-13+10*8+1,0,MX0-13+10*8+1,10);""", """    Line(MX0-13+10*8+1,0,MX0-13+10*8+1,10);
    if Addon.NU then Clear(566,9,567,13);     {4.1.42: the line ends before the B}""", s)
s = lit(f, """    Clear(568,0,639,15);""", """    Clear(568,0,639,15);
    if Addon.NU then Clear(566,9,567,13);     {4.1.42: the line ends before the B}""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.43
# Who sees whom (planets.nu): ships and planets see ships within shipscanrange;
# a ship inside a nebula is seen only within the visibility there (4000/(density+1));
# a cloaked own ship (cloak mission, fuel; in a nebula only advanced cloak) is not
# seen.  Sensor sweep does not work on planets inside a nebula.  Shift-B: known
# enemy planets also get the (light red) scan outline.
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.42';", "Version = '4.1.43';", s)
s = lit(f, "function  EnemySees (x,y,range:int) : int;                       {4.1.42}\n",
"""function  EnemySees (x,y,range:int) : int;                       {4.1.42}
function  EnemySeesShip (n:int) : int;                           {4.1.43}
""", s)
s = lit(f, """{ 4.1.29: the line for the ship screen.  Red: an own ship is held by a foreign""",
"""{ 4.1.43: who of the enemy sees own ship n (as EnemySees; 0 = nobody): ships and
  planets see ships within shipscanrange; inside a nebula only within the
  visibility there; a cloaking ship is not seen (in a nebula only advanced cloak) }
function EnemySeesShip (n:int) : int;
  var vr,nk,i : int;
      cl : boolean;
  begin
    EnemySeesShip:=0;
    if TTurn^.data^.ship[n]=nil then Exit;
    with TTurn^.data^.ship[n]^ do
    begin
      vr:=NuShipScan;
      nk:=NuNebulaIntensity(x,y);
      if nk>0 then vr:=Min(vr,NuNebulaVisibility(nk));
      cl:=IsShipFunc3(TTurn^.data^.ship[n]^,SPC_Cloak,SPC_HardenedCloak,SPC_AdvancedCloak) and
          ShipIsCloaking(owner,mission) and (fuel>0) and
          ((nk=0) or ShipOrHullDoes(ship_id,int(SPC_AdvancedCloak),-1,-1));
      if cl then Exit;
      EnemySeesShip:=EnemySees(x,y,vr);
      { EnemySees takes the planets only at the full scan range }
      if (vr<NuShipScan) then
        with TTurn^.data^ do
          for i:=1 to NUM_PLANETS do
            if (planet[i]<>nil) and (planet[i]^.owner>0) and (planet[i]^.owner<=11) and (planet[i]^.owner<>player) and
               (xyplan[i,1]>0) and (Distance(x,y,xyplan[i,1],xyplan[i,2])<=vr) then
            begin EnemySeesShip:=-i; Exit end;
    end;
  end;

{ 4.1.29: the line for the ship screen.  Red: an own ship is held by a foreign""", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "                if ADDON.NU and (EnemySees(x,y,NuShipScan)<>0) then        {4.1.42: the enemy sees it}",
           "                if ADDON.NU and (EnemySeesShip(i)<>0) then        {4.1.42: the enemy sees it; 4.1.43 cloak, nebula}", s)
s = lit(f, "                     ((factories>15) or (mines>20)) and                       {   - only with industry: NU rule}",
           """                     ((factories>15) or (mines>20)) and                       {   - only with industry: NU rule}
                     (NuNebulaIntensity(TTurn^.data^.xyplan[i,1],TTurn^.data^.xyplan[i,2])=0) and  {4.1.43: no sweep in a nebula}""", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "      ne,nos,np,lo,hi,pass,a,j : int;              {4.1.42}", "      ne,nep,nos,np,lo,hi,pass,a,j : int;              {4.1.42}", s)
s = lit(f, """          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[ne],sy[ne]);
        end;
    nos:=ne;""", """          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[ne],sy[ne]);
        end;
    nep:=ne;                                       {4.1.43: known enemy planets}
    for k:=1 to NuMaxPlan do
      with TTurn^.data^ do
        if (nep<SXMax) and (planet[k]<>nil) and (planet[k]^.owner>0) and (planet[k]^.owner<=11)
           and (planet[k]^.owner<>player) and (xyplan[k,1]>=0) then
        begin
          inc(nep);
          Abs2Scr(xyplan[k,1],xyplan[k,2],sx[nep],sy[nep]);
        end;
    nos:=nep;""", s)
s = lit(f, """        1 : begin lo:=1;    hi:=ne; r:=long(NuShipScan)*ratio2 div ratio1 end;
        2 : begin lo:=1;    hi:=ne; r:=long(200)*ratio2 div ratio1 end;
        3 : begin lo:=ne+1; hi:=np; r:=long(NuShipScan)*ratio2 div ratio1 end;
        4 : begin lo:=ne+1; hi:=nos; r:=long(200)*ratio2 div ratio1 end;""",
"""        1 : begin lo:=1;     hi:=nep; r:=long(NuShipScan)*ratio2 div ratio1 end;
        2 : begin lo:=1;     hi:=ne;  r:=long(200)*ratio2 div ratio1 end;
        3 : begin lo:=nep+1; hi:=np;  r:=long(NuShipScan)*ratio2 div ratio1 end;
        4 : begin lo:=nep+1; hi:=nos; r:=long(200)*ratio2 div ratio1 end;""", s)
s = lit(f, """          1 : SC(Red);
          2 : SC(Brown);""", """          1 : if k<=ne then SC(Red) else SC(LightRed);
          2 : SC(Brown);""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.44
# Shift-B: sensor sweep (who can find out the owner of a planet) light red instead
# of orange; enemy planets' scan red like the ships (only light red = sweep); our
# own sweep circle only for ships with the mission Sensor Sweep (planets.nu: a
# ship must have that mission)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.43';", "Version = '4.1.44';", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """        if (nos<SXMax) and (ship[k]<>nil) and (ship[k]^.owner=player) and (ship[k]^.when=TTurn^.turn) then
        begin
          inc(nos);
          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[nos],sy[nos]);
        end;
    np:=nos;""", """        if (nos<SXMax) and (ship[k]<>nil) and (ship[k]^.owner=player) and (ship[k]^.when=TTurn^.turn)
           and (ship[k]^.mission=5) then           {4.1.44: first the sweeping ones}
        begin
          inc(nos);
          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[nos],sy[nos]);
        end;
    nsw:=nos;
    for k:=1 to NUM_SHIPS do
      with TTurn^.data^ do
        if (nos<SXMax) and (ship[k]<>nil) and (ship[k]^.owner=player) and (ship[k]^.when=TTurn^.turn)
           and (ship[k]^.mission<>5) then
        begin
          inc(nos);
          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[nos],sy[nos]);
        end;
    np:=nos;""", s)
s = lit(f, "        4 : begin lo:=nep+1; hi:=nos; r:=long(200)*ratio2 div ratio1 end;",
           "        4 : begin lo:=nep+1; hi:=nsw; r:=long(200)*ratio2 div ratio1 end;   {4.1.44: on Sensor Sweep}", s)
s = lit(f, """          1 : if k<=ne then SC(Red) else SC(LightRed);
          2 : SC(Brown);""", """          1 : SC(Red);                              {4.1.44}
          2 : SC(LightRed);""", s)
s = lit(f, "      ne,nep,nos,np,lo,hi,pass,a,j : int;              {4.1.42}", "      ne,nep,nos,nsw,np,lo,hi,pass,a,j : int;              {4.1.42}", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.45
# Shift-B, own ships: two sweep outlines - actual (mission Sensor Sweep, light
# green dashed) and possible (every own ship that could sweep, i.e. without
# bioscanner; green, long gaps)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.44';", "Version = '4.1.45';", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """    nsw:=nos;
    for k:=1 to NUM_SHIPS do
      with TTurn^.data^ do
        if (nos<SXMax) and (ship[k]<>nil) and (ship[k]^.owner=player) and (ship[k]^.when=TTurn^.turn)
           and (ship[k]^.mission<>5) then
        begin
          inc(nos);
          Abs2Scr(ship[k]^.x,ship[k]^.y,sx[nos],sy[nos]);
        end;""", """    nsw:=nos;
    for pass:=1 to 2 do                            {4.1.45: then those that could sweep, then the rest}
      for k:=1 to NUM_SHIPS do
        with TTurn^.data^ do
          if (nos<SXMax) and (ship[k]<>nil) and (ship[k]^.owner=player) and (ship[k]^.when=TTurn^.turn)
             and (ship[k]^.mission<>5) and
             ((pass=1)<>IsShipFunc3(ship[k]^,SPC_Bioscan,SPC_FullBioscan,-1)) then
          begin
            inc(nos);
            Abs2Scr(ship[k]^.x,ship[k]^.y,sx[nos],sy[nos]);
            if pass=1 then ncap:=nos;
          end;""", s)
s = lit(f, "    nsw:=nos;\n    for pass:=1 to 2 do", "    nsw:=nos; ncap:=nos;\n    for pass:=1 to 2 do", s)
s = lit(f, "    for pass:=1 to 4 do\n    begin\n      case pass of", "    for pass:=1 to 5 do\n    begin\n      case pass of", s)
s = lit(f, "        4 : begin lo:=nep+1; hi:=nsw; r:=long(200)*ratio2 div ratio1 end;   {4.1.44: on Sensor Sweep}",
           """        4 : begin lo:=nep+1; hi:=nsw; r:=long(200)*ratio2 div ratio1 end;   {4.1.44: on Sensor Sweep}
        5 : begin lo:=nep+1; hi:=ncap; r:=long(200)*ratio2 div ratio1 end;  {4.1.45: could sweep}""", s)
s = lit(f, """          4 : SC(Green);
        end;""", """          4 : SC(LightGreen);
          5 : SC(Green);
        end;""", s)
s = lit(f, """          if odd(pass) then
          begin""", """          if pass=5 then
          begin
            if (a mod 6=0) then
            begin
              ak:=(a+2)*Pi/90;
              Line(xx,yy,sx[k]+Round(r*Cos(ak)),sy[k]+Round(r*Sin(ak)));
            end;
          end
          else if odd(pass) then
          begin""", s)
s = lit(f, "      ne,nep,nos,nsw,np,lo,hi,pass,a,j : int;              {4.1.42}", "      ne,nep,nos,nsw,ncap,np,lo,hi,pass,a,j : int;              {4.1.42}", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.46
# Alt-E: all escape points around the ship (for its warp) on the map, choose one
# with the arrow keys, Enter sets the waypoint; no more yellow line at the top
# (the forecast wrote over it)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.45';", "Version = '4.1.46';", s)
s = lit(f, "function  EnemySeesShip (n:int) : int;                           {4.1.43}\n",
"""function  EnemySeesShip (n:int) : int;                           {4.1.43}
const     EscMax = 400;                                          {4.1.46}
var       EscN : int;
          EscX,EscY,EscWX,EscWY : array [1..EscMax] of int;
procedure EscCompute (n,w:int);                                  {4.1.46}
function  EscAngle (x,y:int) : double;                           {4.1.46}
""", s)
s = lit(f, """{ 4.1.29: a foreign ship on the same place (it could intercept or tow) }""",
"""{ 4.1.46: angle of x,y (-Pi..Pi) }
function EscAngle (x,y:int) : double;
  begin
    if x>0 then EscAngle:=ArcTan(y/x)
    else if x<0 then begin if y>=0 then EscAngle:=ArcTan(y/x)+Pi else EscAngle:=ArcTan(y/x)-Pi end
    else if y>0 then EscAngle:=Pi/2 else if y<0 then EscAngle:=-Pi/2 else EscAngle:=0;
  end;

{ 4.1.46: all escape points of ship n at warp w (see EscapePoint): EscX/EscY
  where the ship ends, EscWX/EscWY the shortest waypoint that leads there;
  sorted by the angle }
procedure EscCompute (n,w:int);
  var sh : sptr;
      tr,r,x,y,fx,fy,gx,gy,i,j : int;
      l,lim : longint;
      ang : array [1..EscMax] of double;
      bl  : array [1..EscMax] of longint;
      t : int;
      td : double;
      tl : longint;
  begin
    EscN:=0;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (w<1) or (w>9) then Exit;
    tr:=w*w;
    if ADDON.NU and NuHullGravitonic(sh^.hull) then tr:=2*tr;
    lim:=sqr(longint(tr))+tr div 5+1;
    r:=2*tr+3;
    for x:=-r to r do
      for y:=-r to r do
      begin
        l:=longint(x)*x+longint(y)*y;
        if (l<lim) or (l>sqr(longint(r))) then Continue;
        HostMove(x,y,tr,fx,fy);
        HostMove(fx,fy,tr,gx,gy);
        if (gx=fx) and (gy=fy) then Continue;
        j:=0;
        for i:=1 to EscN do if (EscX[i]=fx) and (EscY[i]=fy) then begin j:=i; Break end;
        if j=0 then
        begin
          if EscN>=EscMax then Continue;
          inc(EscN); j:=EscN;
          EscX[j]:=fx; EscY[j]:=fy; bl[j]:=MaxLongint;
          ang[j]:=EscAngle(fx,fy);
        end;
        if l<bl[j] then begin bl[j]:=l; EscWX[j]:=x; EscWY[j]:=y end;
      end;
    for i:=2 to EscN do                    { by the angle }
    begin
      j:=i;
      while (j>1) and (ang[j-1]>ang[j]) do
      begin
        td:=ang[j]; ang[j]:=ang[j-1]; ang[j-1]:=td;
        tl:=bl[j]; bl[j]:=bl[j-1]; bl[j-1]:=tl;
        t:=EscX[j]; EscX[j]:=EscX[j-1]; EscX[j-1]:=t;
        t:=EscY[j]; EscY[j]:=EscY[j-1]; EscY[j-1]:=t;
        t:=EscWX[j]; EscWX[j]:=EscWX[j-1]; EscWX[j-1]:=t;
        t:=EscWY[j]; EscWY[j]:=EscWY[j-1]; EscWY[j-1]:=t;
        dec(j);
      end;
    end;
  end;

{ 4.1.29: a foreign ship on the same place (it could intercept or tow) }""", s)
save(f, s)

f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "procedure EscapeShip;\n  var n,ox,oy,wx,wy,ex,ey : int;\n      hs : sptr;\n      m  : string[79];\n  begin\n    if (ltype<>LockS) or (turn<>today) or not RWMode then Exit;\n    n:=lock and LockLo;\n    hs:=TTurn^.data^.ship[n];\n    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;\n    if IonFixed(n+10000,ox,oy) then\n    begin\n      hs^.wx:=ox; hs^.wy:=oy;\n      IonFixSet(n+10000,0,0,No);\n      ChangeData(Sh,n);\n      m:='Escape: old waypoint back';\n    end\n    else if PHOST then m:='Escape points: only THost and planets.nu'\n    else if (hs^.warp=0) or ((hs^.wx=0) and (hs^.wy=0)) then m:='Escape: set warp and a waypoint in the direction first'\n    else if EscapePoint(n,wx,wy,ex,ey) then\n    begin\n      IonFixSet(n+10000,hs^.wx,hs^.wy,Yes);\n      hs^.wx:=wx; hs^.wy:=wy;\n      ChangeData(Sh,n);\n      m:='Escape: waypoint '+NStr0(wx)+','+NStr0(wy)+' ends at '+NStr0(ex)+','+NStr0(ey)+' ('+\n         NStr0(Round(Sqrt(1.0*ex*ex+1.0*ey*ey)))+' ly)';\n      if (hs^.fuel<25) or (Hulls[hs^.hull].engines<2) then m:=m+' - no tow break';\n    end\n    else m:='Escape: no escape point at this warp';\n    if showT then DrawMap(Yes);\n    Clear(0,0,479,24);\n    SetColor(Yellow);\n    OutTextXY(0,4,m);\n    force:=n or LockS;\n    ForceKey:=13;\n  end;\n\n", "procedure EscapeShip;\n  var n,ox,oy,w,k,i,sx,sy,x2,y2 : int;\n      hs : sptr;\n      m  : string[79];\n      kk : word;\n      a0,a,best : double;\n  procedure Say (const s1,s2:string);\n    begin\n      Clear(0,454,479,479);\n      SetColor(Yellow);   OutTextXY(2,458,s1);\n      SetColor(LightGray); OutTextXY(2,469,s2);\n    end;\n  begin\n    if (ltype<>LockS) or (turn<>today) or not RWMode then Exit;\n    n:=lock and LockLo;\n    hs:=TTurn^.data^.ship[n];\n    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;\n    if IonFixed(n+10000,ox,oy) then                    { set before: the old waypoint comes back }\n    begin\n      hs^.wx:=ox; hs^.wy:=oy;\n      IonFixSet(n+10000,0,0,No);\n      ChangeData(Sh,n);\n      if showT then DrawMap(Yes);\n      Say('Escape: old waypoint back','Alt-E again shows the escape points');\n      force:=n or LockS;\n      ForceKey:=13;\n      Exit;\n    end;\n    if PHOST then begin Say('Escape points: only THost and planets.nu',''); Exit end;\n    { 4.1.46: all escape points around the ship for its warp (warp 0: 9) }\n    w:=hs^.warp; if (w<1) or (w>9) then w:=9;\n    EscCompute(n,w);\n    if EscN=0 then begin Say('Escape: no escape point at warp '+NStr0(w),''); Exit end;\n    k:=1;\n    if (hs^.wx<>0) or (hs^.wy<>0) then                 { start: the one in the direction set now }\n    begin\n      a0:=EscAngle(hs^.wx,hs^.wy); best:=99;\n      for i:=1 to EscN do\n      begin\n        a:=Abs(EscAngle(EscX[i],EscY[i])-a0);\n        if a>Pi then a:=2*Pi-a;\n        if a<best then begin best:=a; k:=i end;\n      end;\n    end;\n    repeat\n      DrawMap(Yes);\n      SetViewPort(0,0,479,479,ClipOn);\n      Abs2Scr(hs^.x,hs^.y,sx,sy);\n      SetColor(Yellow);\n      for i:=1 to EscN do\n        if Abs2Scr(hs^.x+EscX[i],hs^.y+EscY[i],x2,y2) then\n        begin\n          Line(x2-2,y2,x2+2,y2); Line(x2,y2-2,x2,y2+2);\n        end;\n      Abs2Scr(hs^.x+EscX[k],hs^.y+EscY[k],x2,y2);\n      SetColor(White);\n      SetLineStyle(DottedLn,0,NormWidth);\n      Line(sx,sy,x2,y2);\n      SetLineStyle(SolidLn,0,NormWidth);\n      Circle(x2,y2,4);\n      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);\n      m:='Escape '+NStr0(k)+'/'+NStr0(EscN)+' warp '+NStr0(w)+': ends '+NStr0(hs^.x+EscX[k])+','+\n         NStr0(hs^.y+EscY[k])+' ('+NStr0(Round(Sqrt(1.0*EscX[k]*EscX[k]+1.0*EscY[k]*EscY[k])))+' ly)';\n      if (hs^.fuel<25) or (Hulls[hs^.hull].engines<2) then m:=m+' no tow break';\n      Say(m,'<- -> choose   Enter set   Esc cancel');\n      kk:=ReadKey;\n      case kk of\n        $4B00,$4800 : if k>1 then dec(k) else k:=EscN;\n        $4D00,$5000 : if k<EscN then inc(k) else k:=1;\n      end;\n    until (kk=13) or (kk=27);\n    if kk=13 then\n    begin\n      IonFixSet(n+10000,hs^.wx,hs^.wy,Yes);           { the old waypoint is kept for Alt-E }\n      hs^.wx:=EscWX[k]; hs^.wy:=EscWY[k];\n      if hs^.warp=0 then hs^.warp:=w;\n      ChangeData(Sh,n);\n    end;\n    DrawMap(Yes);\n    Clear(0,454,479,479);\n    force:=n or LockS;\n    ForceKey:=13;\n  end;\n\n", s)
save(f, s)

# 4.1.46: planets.nu - a hyperjump that ends exactly 3 ly left/right/above/below
# a planet is not pulled into the warp well (nu.js: hypToSmugglersPoint /
# hypThreeAway); everywhere else within 3 ly it is.  Warning at the ship and in
# Shift-F11 (S-HypWell).
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "function  EscAngle (x,y:int) : double;                           {4.1.46}\n",
"""function  EscAngle (x,y:int) : double;                           {4.1.46}
function  NuHypWellMiss (n:int) : int;                           {4.1.46}
""", s)
s = lit(f, """{ 4.1.46: angle of x,y (-Pi..Pi) }""",
"""{ 4.1.46: planets.nu - own ship n jumps (HYP) to a point exactly 3 ly beside a
  planet on a straight line (dx or dy = 3): the warp well does not pull it in,
  the ship stays 3 ly away.  Result: that planet, 0 = no such case }
function NuHypWellMiss (n:int) : int;
  var sh : sptr;
      tx,ty,i,dx,dy : int;
  begin
    NuHypWellMiss:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.owner<>player) or (sh^.warp=0) or (sh^.fcode<>'HYP') then Exit;
    if not (HyperDrive and IsShipFunc(sh^,hfHyperDrive)) then Exit;
    if (sh^.wx=0) and (sh^.wy=0) then Exit;
    tx:=sh^.x+sh^.wx; ty:=sh^.y+sh^.wy;
    with TTurn^.data^ do
    begin
      for i:=1 to NUM_PLANETS do
        if (xyplan[i,1]=tx) and (xyplan[i,2]=ty) then Exit;      { right on a planet }
      for i:=1 to NUM_PLANETS do
        if (xyplan[i,1]>0) and ((i>NuMaxPlan) or (NuDebris[i]=0)) then
        begin
          dx:=Abs(xyplan[i,1]-tx); dy:=Abs(xyplan[i,2]-ty);
          if ((dx=3) and (dy=0)) or ((dx=0) and (dy=3)) then begin NuHypWellMiss:=i; Exit end;
        end;
    end;
  end;

{ 4.1.46: angle of x,y (-Pi..Pi) }""", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """        else if InterdictInfo(number,itx,itc) then     {4.1.29: planets.nu interdiction}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(itc);
          OutTextXY(MX0,CY0+96,itx);
        end
        else if EnemyHere(number)>0 then                {4.1.29: escape point, Alt-E}""",
"""        else if InterdictInfo(number,itx,itc) then     {4.1.29: planets.nu interdiction}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(itc);
          OutTextXY(MX0,CY0+96,itx);
        end
        else if NuHypWellMiss(number)>0 then            {4.1.46: HYP not pulled to the planet}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(LightRed);
          OutTextXY(MX0,CY0+96,'HYP: 3ly off #'+NStr0(NuHypWellMiss(number)));
        end
        else if EnemyHere(number)>0 then                {4.1.29: escape point, Alt-E}""", s)
save(f, s)

f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "                if ADDON.NU and (EnemySeesShip(i)<>0) then        {4.1.42: the enemy sees it; 4.1.43 cloak, nebula}",
"""                if NuHypWellMiss(i)>0 then                         {4.1.46: HYP 3 ly beside a planet}
                begin
                  AddMenuItem('S-HypWell:'+Nstr(i),Red,No);
                  ids[mline]:=1000+i; inc(mline);
                end;
                if ADDON.NU and (EnemySeesShip(i)<>0) then        {4.1.42: the enemy sees it; 4.1.43 cloak, nebula}""", s)
save(f, s)

# 4.1.46: cargo screen - the growth of the colonists for the amount being unloaded
# is back (4.1.28 had put it under "only on the planet screen" together with the
# Ground-Attack key); "Unload to <planet>" is gone, the natives line takes its place
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """			if cpos<=0 then         {4.1.28: only on the planet screen - there C chooses the race for the Ground Attack estimate}
			begin
				if iRace=0 then begin""", """			begin
			if cpos<=0 then begin   {4.1.28: only on the planet screen - there C chooses the race for the Ground Attack estimate; 4.1.46: the growth below on every screen again}
				if iRace=0 then begin""", s)
s = lit(f, """				SetColor(Lightgreen);
				if (colo=-3) {and (lplan^.owner=6)} then begin""", """			end;
				SetColor(Lightgreen);
				if (colo=-3) {and (lplan^.owner=6)} then begin""", s)
s = lit(f, """			Clear(MX0,cline+24,639,cline+31);
			SetColor(Green);
			OutTextXY(MX0,cline+24,'has '+NStr(lplan^.natives div 1000)+'K of '+NatRace[lplan^.Nrace]);""",
"""			Clear(MX0,cline+16,639,cline+23);     {4.1.46: where "Unload to" was}
			SetColor(Green);
			OutTextXY(MX0,cline+16,'has '+NStr(lplan^.natives div 1000)+'K of '+NatRace[lplan^.Nrace]);""", s)
save(f, s)
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, """          OutTextXY(MX0,CY0+88,'Unload to '+NStr0(pn));
		  if (lplan<>nil) and (lplan^.Nrace>0) and (lplan^.natives>0) then {4.0a6: was p^ after p:=nil}
            begin {4.0.26: own, cleared line; was CY0+94}
              Clear(MX0,CY0+96,639,CY0+96+7);
              OutTextXY(MX0,CY0+96,NStr(lplan^.natives)+' of '+NatRace[lplan^.Nrace]);
            end;""", """          Clear(MX0,CY0+88,639,CY0+103);        {4.1.46: no "Unload to <planet>" - the line shows the natives}
		  if (lplan<>nil) and (lplan^.Nrace>0) and (lplan^.natives>0) then {4.0a6: was p^ after p:=nil}
            begin {4.0.26: own, cleared line; was CY0+94}
              OutTextXY(MX0,CY0+88,NStr(lplan^.natives)+' of '+NatRace[lplan^.Nrace]);
            end;""", s)
save(f, s)


# ---------------------------------------------------------------- 4.1.47
# message font (F3 ...): the West-European letters of code page 437 (umlauts);
# the former Cyrillic upper half as VPA64RUS.FNT (Font = VPA64RUS.FNT).  Alt-D:
# a bigger editor with paragraphs.  Hyperjump ships: the warp well points that
# pull a jumping ship are light blue.
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.46';", "Version = '4.1.47';", s)
save(f, s)
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """procedure LoadAlternateFont;
  var f:file;
      r:word;
  begin
    if FontName='' then Exit;""", '{ VPA64 4.1.47: West-European letters of code page 437 for the message font,\n  made from its own letters plus accents (font/mkglyphs.py) }\nconst Cp437N = 32;\n      Cp437Code : array [1..Cp437N] of byte = ($80,$81,$82,$83,$84,$85,$86,$87,$88,$89,$8A,$8B,$8C,$8D,$8E,$8F,$90,$93,$94,$95,$96,$97,$98,$99,$9A,$A0,$A1,$A2,$A3,$A4,$A5,$E1);\n      Cp437Glyph : array [1..Cp437N, 0..15] of byte = (\n        ($00,$00,$7C,$C6,$C6,$C6,$C0,$C0,$C0,$C6,$C6,$C6,$7C,$18,$30,$00),\n        ($00,$00,$6C,$6C,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($00,$00,$0C,$18,$00,$7C,$C6,$C6,$C6,$FE,$C0,$C0,$7C,$00,$00,$00),\n        ($00,$00,$18,$66,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),\n        ($00,$00,$6C,$6C,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),\n        ($00,$00,$30,$18,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),\n        ($00,$38,$28,$38,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),\n        ($00,$00,$00,$00,$00,$7C,$C6,$C6,$C0,$C0,$C6,$C6,$7C,$18,$30,$00),\n        ($00,$00,$18,$66,$00,$7C,$C6,$C6,$C6,$FE,$C0,$C0,$7C,$00,$00,$00),\n        ($00,$00,$6C,$6C,$00,$7C,$C6,$C6,$C6,$FE,$C0,$C0,$7C,$00,$00,$00),\n        ($00,$00,$30,$18,$00,$7C,$C6,$C6,$C6,$FE,$C0,$C0,$7C,$00,$00,$00),\n        ($00,$00,$6C,$6C,$00,$38,$18,$18,$18,$18,$18,$18,$3C,$00,$00,$00),\n        ($00,$00,$18,$66,$00,$38,$18,$18,$18,$18,$18,$18,$3C,$00,$00,$00),\n        ($00,$00,$30,$18,$00,$38,$18,$18,$18,$18,$18,$18,$3C,$00,$00,$00),\n        ($6C,$00,$3E,$66,$C6,$C6,$C6,$C6,$C6,$C6,$FE,$C6,$C6,$00,$00,$00),\n        ($38,$28,$3E,$66,$C6,$C6,$C6,$C6,$C6,$C6,$FE,$C6,$C6,$00,$00,$00),\n        ($0C,$18,$FE,$C0,$C0,$C0,$F8,$C0,$C0,$C0,$C0,$C0,$FE,$00,$00,$00),\n        ($00,$00,$18,$66,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($00,$00,$6C,$6C,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($00,$00,$30,$18,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($00,$00,$18,$66,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($00,$00,$30,$18,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($00,$00,$6C,$6C,$00,$C6,$C6,$C6,$C6,$C6,$C6,$7E,$06,$06,$7C,$00),\n        ($6C,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($6C,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($00,$00,$0C,$18,$00,$7C,$06,$06,$7E,$C6,$C6,$C6,$7B,$00,$00,$00),\n        ($00,$00,$0C,$18,$00,$38,$18,$18,$18,$18,$18,$18,$3C,$00,$00,$00),\n        ($00,$00,$0C,$18,$00,$7C,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($00,$00,$0C,$18,$00,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$7C,$00,$00,$00),\n        ($00,$00,$76,$DC,$00,$FC,$C6,$C6,$C6,$C6,$C6,$C6,$C6,$00,$00,$00),\n        ($76,$DC,$C6,$C6,$E6,$E6,$F6,$D6,$DE,$CE,$CE,$C6,$C6,$00,$00,$00),\n        ($00,$00,$3C,$66,$66,$6C,$78,$6C,$66,$66,$66,$6C,$60,$60,$00,$00)\n      );\n' + """
procedure LoadAlternateFont;
  var f:file;
      r:word;
      i:int;
  begin
    for i:=1 to Cp437N do Move(Cp437Glyph[i],StandardFont[Cp437Code[i]*16],16);   {4.1.47}
    if FontName='' then Exit;""", s)
save(f, s)
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "    procedure Write1;\n      var kk   : word;\n          mm   : Messages.Msg;\n          rest : AnsiString;\n          q    : int;\n      begin\n        inp:='';\n        repeat\n          Clear(0,444,639,479);\n          SetColor(Yellow);\n          OutTextXY(0,444,'> '+Copy(inp,1,76));\n          OutTextXY(0,454,'  '+Copy(inp,77,76));\n          OutTextXY(0,464,'  '+Copy(inp,153,76)+'_');\n          SetColor(LightGray);\n          OutTextXY(640-30*8,474-8,'Enter - queue   Esc - cancel');\n          kk:=ReadKey;\n          if (kk>=32) and (kk<=255) and (Length(inp)<228) then inp:=inp+chr(kk)\n          else if (kk=8) and (inp<>'') then Delete(inp,Length(inp),1);\n        until (kk=13) or (kk=27);\n        if (kk=13) and (inp<>'') then           { 4.1.42: as a normal outbox message }\n        begin\n          mm.lines:=0; rest:=inp;\n          while (rest<>'') and (mm.lines<20) do\n          begin\n            while (rest<>'') and (rest[1]=' ') do Delete(rest,1,1);\n            if rest='' then Break;\n            if Length(rest)<=40 then q:=Length(rest)+1\n            else begin\n              q:=41;\n              while (q>1) and (rest[q]<>' ') do dec(q);\n              if q<=1 then q:=41;\n            end;\n            inc(mm.lines);\n            mm.text[mm.lines]:=Copy(rest,1,q-1);\n            Delete(rest,1,q-1);\n          end;\n          if mm.lines>0 then\n            if r<>player then ChatAddOut(r,mm)\n            else for q:=1 to 11 do                    { own row: to every other player }\n              if (q<>player) and NuRel[q].known then ChatAddOut(q,mm);\n        end;\n      end;\n\n", "    { 4.1.47: a message of up to 20 lines of 40 characters, written as it will be\n      sent (VGAP message lines): Enter starts a new line (paragraph), Ctrl-Enter\n      puts it into the outbox, Esc cancels.  #13 in inp = paragraph end }\n    procedure Write1;\n      const EY = 262;                      { first line of the editor }\n      var kk   : word;\n          mm   : Messages.Msg;\n          ls   : array [1..21] of longint; { start of each line in inp }\n          ll   : array [1..21] of longint; { its length }\n          nl,cp,i,q,col,ln : longint;\n          ok   : boolean;\n          t    : AnsiString;\n      function Wrap (const s:AnsiString) : boolean;   { fills ls/ll/nl; No when over 20 lines }\n        var p,e,k,lim : longint;\n        begin\n          Wrap:=Yes; nl:=0; p:=1;\n          repeat\n            e:=p; while (e<=Length(s)) and (s[e]<>#13) do inc(e);      { paragraph p..e-1 }\n            repeat\n              if nl>=20 then begin Wrap:=No; Exit end;\n              inc(nl); ls[nl]:=p;\n              if e-p<=40 then begin ll[nl]:=e-p; p:=e end\n              else begin\n                lim:=p+40; k:=lim;\n                while (k>p) and (s[k]<>' ') do dec(k);\n                if k>p then begin ll[nl]:=k-p; p:=k+1 end\n                else begin ll[nl]:=40; p:=p+40 end;\n              end;\n            until p>=e;\n            if e>Length(s) then Break;\n            p:=e+1;\n            if p>Length(s) then\n            begin                                   { ends with a new line: an empty last line }\n              if nl>=20 then begin Wrap:=No; Exit end;\n              inc(nl); ls[nl]:=p; ll[nl]:=0;\n              Break;\n            end;\n          until No;\n        end;\n      procedure Where;                     { line and column of the cursor cp }\n        var k : longint;\n        begin\n          ln:=1;\n          for k:=1 to nl do if ls[k]<=cp+1 then ln:=k;\n          col:=cp+1-ls[ln];\n          if col>ll[ln] then col:=ll[ln];\n        end;\n      begin\n        inp:=''; cp:=0;\n        repeat\n          Wrap(inp); Where;\n          Clear(0,EY-10,639,479);\n          SetColor(DarkGray); Rectangle(0,EY-6,41*8+4,EY+20*10+1);\n          for i:=1 to nl do\n          begin\n            SetColor(Yellow);\n            OutTextXY(4,EY+(i-1)*10,Copy(inp,ls[i],ll[i]));\n          end;\n          SetColor(White);\n          OutTextXY(4+col*8,EY+(ln-1)*10+2,'_');\n          SetColor(LightGray);\n          OutTextXY(44*8,EY,      'To: ');\n          SetColor(White);\n          if r=player then OutTextXY(48*8,EY,'everybody') else OutTextXY(48*8,EY,Copy(rs,1,20));\n          SetColor(LightGray);\n          OutTextXY(44*8,EY+20,   'Enter      new line');\n          OutTextXY(44*8,EY+32,   'Ctrl-Enter into the outbox');\n          OutTextXY(44*8,EY+44,   'Esc        cancel');\n          OutTextXY(44*8,EY+68,   'It is a normal outgoing');\n          OutTextXY(44*8,EY+80,   'message (F3): edit or');\n          OutTextXY(44*8,EY+92,   'delete it there.');\n          SetColor(IIF(nl>=20,LightRed,DarkGray));\n          OutTextXY(44*8,EY+116,  NStr0(nl)+' of 20 lines');\n          kk:=ReadKey;\n          case kk of\n            $4B00 : if cp>0 then dec(cp);\n            $4D00 : if cp<Length(inp) then inc(cp);\n            $4700 : cp:=ls[ln]-1;\n            $4F00 : cp:=ls[ln]-1+ll[ln];\n            $4800 : if ln>1 then cp:=ls[ln-1]-1+Min(col,ll[ln-1]);\n            $5000 : if ln<nl then cp:=ls[ln+1]-1+Min(col,ll[ln+1]);\n            $5300 : if cp<Length(inp) then Delete(inp,cp+1,1);\n            8     : if cp>0 then begin Delete(inp,cp,1); dec(cp) end;\n            13    : begin\n                      t:=inp; Insert(#13,t,cp+1);\n                      if Wrap(t) then begin inp:=t; inc(cp) end;\n                    end;\n            27    : if inp<>'' then\n                    begin\n                      Clear(44*8,EY+140,639,EY+150);\n                      SetColor(Yellow);\n                      OutTextXY(44*8,EY+140,'Throw it away? (Y/N)');\n                      q:=ReadKey;\n                      if not ((q=ord('y')) or (q=ord('Y')) or (q=ord('j')) or (q=ord('J'))) then kk:=0;\n                    end;\n            else if (kk>=32) and (kk<=255) and (kk<>127) then\n                 begin\n                   t:=inp; Insert(chr(kk),t,cp+1);\n                   if Wrap(t) then begin inp:=t; inc(cp) end;\n                 end;\n          end;\n        until (kk=10) or (kk=27);\n        if (kk=10) and (inp<>'') then           { 4.1.42: as a normal outbox message }\n        begin\n          Wrap(inp);\n          mm.lines:=0;\n          for i:=1 to nl do\n          begin\n            inc(mm.lines);\n            mm.text[mm.lines]:=Copy(inp,ls[i],ll[i]);\n            while (mm.text[mm.lines]<>'') and (mm.text[mm.lines][Length(mm.text[mm.lines])]=' ') do\n              Delete(mm.text[mm.lines],Length(mm.text[mm.lines]),1);\n          end;\n          while (mm.lines>0) and (mm.text[mm.lines]='') do dec(mm.lines);\n          ok:=No;\n          for i:=1 to mm.lines do if mm.text[i]<>'' then ok:=Yes;\n          if ok then\n            if r<>player then ChatAddOut(r,mm)\n            else for q:=1 to 11 do                    { own row: to every other player }\n              if (q<>player) and NuRel[q].known then ChatAddOut(q,mm);\n        end;\n      end;\n\n", s)
save(f, s)
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """procedure DrawGravityWell (x,y:int);
  var   i,j,gr1 : int;
        gr2     : long;
  begin
    gr1 := GravityRange+1;
    gr2 := GravityRange*GravityRange;
    for i := -gr1 to gr1 do
     for j := -gr1 to gr1 do
       if (RoundWells and (Distance2(x,y,x+i,y+j)<=gr2)) or
          ((not RoundWells) and (Abs(i)<gr1) and (Abs(j)<gr1)) then
         putpixel(x+i*ratio2,y+j*ratio2,Blue)
  end;""", """procedure DrawGravityWell (x,y:int);
  var   i,j,gr1 : int;
        gr2     : long;
        hyp     : boolean;
        sh      : sptr;
  begin
    gr1 := GravityRange+1;
    gr2 := GravityRange*GravityRange;
    { 4.1.47: planets.nu - with an own hyperjump ship chosen, the points that pull
      a jumping ship to the planet light blue (all but those 3 ly away in line) }
    hyp:=No;
    if ADDON.NU and HyperDrive and (ltype=LockS) then
    begin
      sh:=TTurn^.data^.ship[lock and LockLo];
      hyp:=(sh<>nil) and (sh^.owner=player) and IsShipFunc(sh^,hfHyperDrive);
    end;
    for i := -gr1 to gr1 do
     for j := -gr1 to gr1 do
       if (RoundWells and (Distance2(x,y,x+i,y+j)<=gr2)) or
          ((not RoundWells) and (Abs(i)<gr1) and (Abs(j)<gr1)) then
         if hyp and (Abs(i)<>3) and (Abs(j)<>3) then putpixel(x+i*ratio2,y+j*ratio2,LightBlue)
         else putpixel(x+i*ratio2,y+j*ratio2,Blue)
  end;""", s)
save(f, s)

# 4.1.47: chat text with readable capital umlauts in the 8x8 font
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """  procedure Chat (r:int);
    const MaxM = 200;""", """  { 4.1.47: OutTextXY with readable capital Oe/Ue (CP437 $99/$9A) }
  procedure ChatOut (x,y:int; const t:string);
    const GO : array[0..7] of byte = ($C6,$7C,$C6,$C6,$C6,$C6,$7C,0);
          GU : array[0..7] of byte = ($28,$C6,$C6,$C6,$C6,$C6,$7C,0);
    var i,a,b,c : int;
        g : byte;
  begin
    OutTextXY(x,y,t);
    c:=GetColor;
    for i:=1 to Length(t) do
      if (t[i]=#$99) or (t[i]=#$9A) then
      begin
        SetFillStyle(SolidFill,Black); Bar(x+(i-1)*8,y,x+i*8-1,y+7);
        for a:=0 to 7 do
        begin
          if t[i]=#$99 then g:=GO[a] else g:=GU[a];
          for b:=0 to 7 do
            if (g shr (7-b)) and 1<>0 then PutPixel(x+(i-1)*8+b,y+a,c);
        end;
      end;
  end;

  procedure Chat (r:int);
    const MaxM = 200;""", s)
for a in ["OutTextXY(x+8,y+2,s);", "OutTextXY(x+8,y+11+j*10,wl);", "OutTextXY(6*8,14,note);",
          "OutTextXY(4,EY+(i-1)*10,Copy(inp,ls[i],ll[i]));"]:
    s = lit(f, a, "Chat" + a[3:].replace("TextXY", "Out", 1) if False else a.replace("OutTextXY", "ChatOut"), s)
save(f, s)

# ======================================================================
# 4.1.48: the future simulation (unit Simul, port/files/simul.pas)
import shutil
shutil.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'files', 'simul.pas'),
            os.path.join(T, 'vpa', 'simul.pas'))

def guard(f, s, header, g, which=-1):
    """put g right after the 'begin' of the routine whose header line is given"""
    pos = [m.start() for m in re.finditer(re.escape(header), s)]
    assert pos, (f, header)
    p = pos[which]
    ind = len(s[s.rfind('\n', 0, p)+1:p])
    m = re.compile(r'\n(' + ' '*ind + r'|' + ' '*(ind+2) + r')begin[^\n]*\n').search(s, p)
    assert m, (f, header)
    report.setdefault(f, 0); report[f] += 1
    return s[:m.end()] + g + '\n' + s[m.end():]

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.47';", "Version = '4.1.48';", s)
s = lit(f, """function Unity_Disassemble(Unity_Planet : pptr) : int;
procedure CutShipNames(var s : string);
""", """function Unity_Disassemble(Unity_Planet : pptr) : int;
procedure CutShipNames(var s : string);

{ 4.1.48: the future simulation (unit Simul). While a simulated turn is on
  screen, TEnd^.data holds it and today is its turn; SimBlock stops what
  would write anything but the simulation file. }
type  SimRiskArr = array [1..NUM_SHIPS] of shortint;     { % lost in a fight, -1 none }
      TSimProc   = procedure;
      TSimBDis   = function (id:int; var b:BRec) : boolean;
var   SimActive  : boolean;
      SimK       : int;                  { T+k shown }
      SimRisk    : ^SimRiskArr;
      SimLeaveHook,SimSaveHook,SimDrawHook : TSimProc;
      SimBDisHook : TSimBDis;
function  SimBlock : boolean;            { in a simulated turn: a note and Yes }
function  SimRiskOf (id:int) : int;
""", s)
s = lit(f, """procedure ChangeData (xt:xtype; n:int);
  begin
    dec(n);
    Changed[xt,n div 8]:=Changed[xt,n div 8] or (1 shl (n and 7));
    DataChg:=Yes;
    ExtFeatChangeDataHook(xt, n+1);
  end;""", """procedure ChangeData (xt:xtype; n:int);
  begin
    dec(n);
    Changed[xt,n div 8]:=Changed[xt,n div 8] or (1 shl (n and 7));
    DataChg:=Yes;
    if not SimActive then ExtFeatChangeDataHook(xt, n+1);   {4.1.48}
  end;

{ 4.1.48 }
function SimBlock : boolean;
  begin
    SimBlock:=SimActive;
    if not SimActive then Exit;
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,468,479,479);
    SetColor(LightRed);
    OutTextXY(0,468,'Simulation: not here - = goes back. (key)');
    ReadKey;
    Clear(0,468,479,479);
  end;

function SimRiskOf (id:int) : int;
  begin
    SimRiskOf:=-1;
    if SimActive and (SimRisk<>nil) and (id>=1) and (id<=NUM_SHIPS) then SimRiskOf:=SimRisk^[id];
  end;""", s)
s = lit(f, """procedure LoadBDis (id:int; var b:BRec);
  var   i       : int;
        f       : file;
  begin
""", """procedure LoadBDis (id:int; var b:BRec);
  var   i       : int;
        f       : file;
  begin
    if SimActive and Assigned(SimBDisHook) then     {4.1.48: the start of the simulated turn}
      if SimBDisHook(id,b) then Exit;
""", s)
s = lit(f, "procedure SetTurn (t:int);\nfunction  CreateMark", "procedure SetTurn (t:int);\nprocedure SetSPlan;                    {4.1.48: for the simulation}\nfunction  CreateMark", s)
s = guard(f, s, "procedure IonFixSet (sh,dx,dy:int; on:boolean);", "    if SimActive then Exit;     {4.1.48: not in a simulated turn}")
s = guard(f, s, "procedure RmxPut (pid:int; const orders:string; fest:boolean);", "    if SimBlock then Exit;      {4.1.48}")
s = lit(f, """uses    NuGame, {4.1.1}
        Screen,ExtFeat,VPA3,Building""", """uses    NuGame, {4.1.1}
        Screen,ExtFeat,VPA3,Building,Keyboard""", s)
save(f, s)

f = 'vpa/vpaexit.pas'; s = load(f)
s = lit(f, """procedure SaveAll;
  begin
    if RWMode then begin""", """procedure SaveAll;
  begin
    if SimActive and Assigned(SimLeaveHook) then SimLeaveHook;    {4.1.48: a crash in a simulated turn}
    if SimActive then Exit;
    if RWMode then begin""", s)
s = lit(f, """      if HConfChg then WriteHConfig;
      SaveActList;
    end;
  end;""", """      if HConfChg then WriteHConfig;
      SaveActList;
      if Assigned(SimSaveHook) then SimSaveHook;    {4.1.48: the simulation follows the final orders}
    end;
  end;""", s)
s = lit(f, """procedure SaveChanges;
  begin
    Clear(0,0,479,479);""", """procedure SaveChanges;
  begin
    if SimBlock then begin ch:=2; Exit end;    {4.1.48}
    Clear(0,0,479,479);""", s)
save(f, s)

f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, "uses TPCompat,\tAuxF,Screen,VPA2,VPAInit,VPAExit,Building,Messages,Report,VCS,",
           "uses TPCompat,\tAuxF,Screen,VPA2,VPAInit,VPAExit,Building,Messages,Report,VCS,Simul,VPAData,", s)
s = lit(f, "    InitVCR;\n    DrawMap(Yes);", "    InitVCR;\n    DrawMap(Yes);\n    if SimStart then DrawMap(Yes);     {4.1.48: the check of the plan}", s)
s = lit(f, "{~d}\t$2000\t: ScoreScreens($2000);   {4.1.21, 4.1.39}",
           "{~d}\t$2000\t: if not SimBlock then ScoreScreens($2000);   {4.1.21, 4.1.39; 4.1.48 not in the simulation}\n{~s}\t$1F00\t: SimComparePage(No);     {4.1.48}", s)
s = lit(f, "{~x}\t$2D00\t: Break;", "{~x}\t$2D00\t: if not SimBlock then Break;    {4.1.48}", s)
s = lit(f, "{~f4}\t$6B00\t: Break;", "{~f4}\t$6B00\t: if not SimBlock then Break;", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "uses    NuGame, {4.0.29}", "uses    NuGame, {4.0.29}\n        Simul,  {4.1.48}", s)
s = lit(f, """{-}     ord('-'): TimeShift(-1);
{+}     ord('+'): TimeShift(1);
{^-}    $8E00   : if turn<>TRoot^.turn then begin SetTurn(TRoot^.turn); TimeShift(0) end;
{^+}    $9000   : if turn<>today then begin SetTurn(today); TimeShift(0) end;""",
"""{-}     ord('-'): if SimActive then SimKey(-1) else TimeShift(-1);        {4.1.48: the simulation}
{+}     ord('+'): if SimActive or ((turn=today) and (TTurn^.next=nil)) then SimKey(1) else TimeShift(1);
{=}     ord('='): if SimActive then SimKey(0)
                  else if turn<>today then begin SetTurn(today); TimeShift(0) end;
{^-}    $8E00   : begin
                    if SimActive then SimKey(0);
                    if turn<>TRoot^.turn then begin SetTurn(TRoot^.turn); TimeShift(0) end;
                  end;
{^+}    $9000   : if SimActive then SimKey(0)
                  else if turn<>today then begin SetTurn(today); TimeShift(0) end;
{~s}    $1F00   : Exit;""", s)
s = lit(f, """procedure DrawMap (clr:boolean);        {4.0a14: draw with the window locked}
  begin
    LockScreen;
    DrawMap0(clr);
    UnlockScreen;""", """procedure DrawMap (clr:boolean);        {4.0a14: draw with the window locked}
  begin
    LockScreen;
    DrawMap0(clr);
    if SimActive and Assigned(SimDrawHook) then SimDrawHook;     {4.1.48}
    UnlockScreen;""", s)
s = lit(f, """      if (turn=today) and (owner=player) and not ((stw<>'') and stf) then   {4.1.27: ion storm drag}
      begin
        if IonDragAt(x,y,1,idr) then""", """      if (turn=today) and (owner=player) and not ((stw<>'') and stf) then   {4.1.27: ion storm drag}
      begin
        if SimRiskOf(number)>0 then                     {4.1.48: a fight in the simulated turn}
        begin
          Clear(MX0,CY0+96,639,CY0+103);
          SetColor(LightRed);
          OutTextXY(MX0,CY0+96,'FIGHT: dead '+NStr0(SimRiskOf(number))+'%');
        end
        else if IonDragAt(x,y,1,idr) then""", s)
s = lit(f, """    {Find ObjL0}
    for i := 1 to ShipSortTableIndex do""", """    if SimActive then                                   {4.1.48: lost in a simulated fight}
      for i := 1 to ShipSortTableIndex do
        if SimRiskOf(ShipSortTablePtr^[i].id)>0 then
        begin
          ShipSortTablePtr^[i].icon:=mrkSkull;
          ShipSortTablePtr^[i].color:=LightRed;
        end;

    {Find ObjL0}
    for i := 1 to ShipSortTableIndex do""", s)
s = guard(f, s, "procedure SecLabSave;", "    if SimBlock then Exit;      {4.1.48}")
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """    Clear(MX0+40,40,MX0+63,47);
    SetColor(LightGray);
    Str(turn,s);
    OutTextXY(MX0,40,'turn '+s);""", """    Clear(MX0+40,40,MX0+63,47);
    SetColor(LightGray);
    Str(turn,s);
    OutTextXY(MX0,40,'turn '+s);
    Clear(MX0,50,639,57);               {4.1.48}
    if SimActive then
    begin
      SetColor(LightRed);
      OutTextXY(MX0,50,'SIMULATION T+'+NStr0(SimK));
    end;""", s)
save(f, s)

f = 'vpa/messages.pas'; s = load(f)
s = guard(f, s, "procedure AddMessage (race:byte; var m:Msg);", "    if SimBlock then Exit;      {4.1.48: not in a simulated turn}")
s = guard(f, s, "procedure SaveMessage (n:int; var m:Msg);", "    if SimBlock then Exit;      {4.1.48}")
s = guard(f, s, "procedure DeleteMessage (n:int);", "    if SimBlock then Exit;      {4.1.48}")
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = guard(f, s, "    procedure SaveNote;", "        if SimBlock then Exit;  {4.1.48}")
save(f, s)

f = 'vpa/extfeat.pas'; s = load(f)
s = guard(f, s, "function EditNote (note:NotePtr) : boolean;", "  if SimBlock then begin EditNote:=No; Exit end;     {4.1.48}")
s = guard(f, s, "procedure SaveStatData;", "  if SimActive then Exit;     {4.1.48}")
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = lit(f, "function ShowMinesim (ship:int) : int;\n",
           "function ShowMinesim (ship:int) : int;\nprocedure RunHost(number :word; TempShipsPtr: stptr);   {4.1.48: for the simulation}\n", s)
s = lit(f, """      inc(N,Min(Nc,MiningRate(lplan,Nc,Nm,nil)));
      inc(T,Min(Tc,MiningRate(lplan,Tc,Tm,nil)));
      inc(D,Min(Dc,MiningRate(lplan,Dc,Dm,nil)));
      inc(M,Min(Mc,MiningRate(lplan,Mc,Mm,nil)));""", """      {4.1.48: what is mined leaves the core}
      if Nc>0 then begin Rt:=MinL(Nc,MiningRate(lplan,Nc,Nm,nil)); inc(N,Rt); dec(Nc,Rt) end;
      if Tc>0 then begin Rt:=MinL(Tc,MiningRate(lplan,Tc,Tm,nil)); inc(T,Rt); dec(Tc,Rt) end;
      if Dc>0 then begin Rt:=MinL(Dc,MiningRate(lplan,Dc,Dm,nil)); inc(D,Rt); dec(Dc,Rt) end;
      if Mc>0 then begin Rt:=MinL(Mc,MiningRate(lplan,Mc,Mm,nil)); inc(M,Rt); dec(Mc,Rt) end;""", s)
save(f, s)

f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "procedure CombatSimulation;\n\nImplementation", "procedure CombatSimulation;\nfunction SimLossPct (a,b,pl,bs:pointer; n:smallint) : smallint;   {4.1.48}\n\nImplementation", s)
s = lit(f, "PROCEDURE CombatSimulation;\n\nvar\tv\t:", """{ 4.1.48: CombatSimulation with SimFOn set fights the simulation's fights
  without a screen (SimLossPct) }
var\tSimFOn\t: boolean;
\tSimFA,SimFB,SimFPl,SimFBs : pointer;
\tSimFN,SimFRes : smallint;

PROCEDURE CombatSimulation;

var\tv\t:""", s)
i0 = s.index("    pln:=(v[Right].hull=0);")
i1 = s.index("    if not Show then\n    begin\n      Clear(StartX-3*8,StartY", i0)
setup = s[i0:i1]
fn = """{ 4.1.48: the future simulation - in how many of SimFN fights (in %) the
  own ship SimFA is lost against the ship SimFB, or against the planet
  SimFPl with its base SimFBs (SimFB=nil). Nothing is drawn. }
function DoSimFights : int;
  var\tpln\t: boolean;
\ti,k,lost: int;
\tmw,mb,ml: byte;
\tlr\t: LRType;
\tRND\t: byte;
\ta,b\t: sptr;
  procedure FromShip (lr:LRType; s:sptr);
    begin
      FillChar(v[lr],VRSize,0);
      with Hulls[s^.hull] do
      begin
\tv[lr].hull:=s^.hull;
\tv[lr].shpw:=mass;
\tFillChar(v[lr].name,20,' ');
\tMove(name[1],v[lr].name,18);
\tv[lr].crew:=crew;
\tv[lr].pic:=pic;
\tv[lr].weaps:=weapons;
\tif weapons>0 then v[lr].Wl:=10;
\tv[lr].bays:=bays;
\tv[lr].launs:=launchers;
\tif launchers>0 then v[lr].Tl:=10;
\tif (bays or launchers)<>0 then v[lr].TFn:=cargo;
\tif (weapons or bays or launchers)<>0 then v[lr].shld:=100;
\tv[lr].El:=9;
      end;
      with s^ do
      begin
\tif damage>0 then v[lr].dam:=damage;
\tif crew>0 then v[lr].crew:=crew;
\tv[lr].owner:=IIF(Race[owner] in [1,2,3,5],Race[owner],IIF(Addon.NU and (Race[owner]=4),4,3));
\tif (Wl>0) and (weapons>=0) then begin v[lr].weaps:=weapons; v[lr].Wl:=Wl end;
\tif (Tl>0) and (launchers>=0) then begin v[lr].Tl:=Tl; v[lr].launs:=launchers end;
\tif TFnum>=0 then v[lr].TFn:=TFnum
\telse if mass>0 then v[lr].TFn:=Max(0,Min(mass-Hulls[hull].mass,v[lr].TFn));
\tif (damage>=0) and ((v[lr].weaps>0) or (v[lr].bays>0) or (v[lr].launs>0)) then
\t  v[lr].shld:=100-IIF(Race[owner]=2,Max(damage-50,0),damage);
\tif (El>=1) and (El<=9) then v[lr].El:=El;
      end;
    end;
  procedure FromPlanet (p:pptr; bb:bptr);
    begin
      FillChar(v[Right],VRSize,0);
      with v[Right] do
      begin
\thull:=0;
\tif bb<>nil then name:=PBName1 else name:=PBName2;
\towner:=IIF(Race[p^.owner] in [1,2,3,5],Race[p^.owner],IIF(Addon.NU and (Race[p^.owner]=4),4,3));
\tif p^.defense>=0 then shpw:=p^.defense
\telse if p^.colonists>50 then shpw:=50+Round(Sqrt(p^.colonists-50))
\telse if p^.colonists>0 then shpw:=p^.colonists
\telse shpw:=0;
\tshld:=100;
\tif bb=nil then begin crew:=0; launs:=0; Tl:=0; TFn:=0; Wl:=1 end
\telse begin
\t  crew:=100;
\t  launs:=Max(0,bb^.defense);
\t  Tl:=Max(0,bb^.damage);
\t  TFn:=Max(0,bb^.fighters);
\t  Wl:=Max(1,bb^.Wl);
\tend;
      end;
    end;
  begin
    DoSimFights:=0;
    a:=sptr(SimFA); b:=sptr(SimFB);
    if (a=nil) or ((b=nil) and (SimFPl=nil)) or (SimFN<1) then Exit;
    if (a^.hull<1) or (a^.hull>NUM_HULLS) then Exit;
    if (b<>nil) and ((b^.hull<1) or (b^.hull>NUM_HULLS)) then Exit;
    alw_rnd:=0;
    VCSet:=(VCSet and $F6) or (byte(not FedCrew) and 1);
    if PHOST then VCSet:=VCSet or 4;
    lost:=0;
    for i:=1 to SimFN do
    begin
      FromShip(Left,a);
      if b<>nil then FromShip(Right,b) else FromPlanet(pptr(SimFPl),bptr(SimFBs));
      RND:=1+((i-1)*119) div SimFN;
""" + setup + """      NuCombatDefaults;
      nunote:='';
      if Addon.NU and NuInfo then NuRules(pln);
      Combat(d,No,0,No,No);
      NuCombatDefaults;
      if d.dd[Left].pic in [ExplPic,SurrPic] then inc(lost);
    end;
    DoSimFights:=Round(lost*100.0/SimFN);
  end;

"""
s = lit(f, "procedure FindWorstCase(lr:LRType);\nvar", fn + "procedure FindWorstCase(lr:LRType);\nvar", s)
s = lit(f, """  var\tmx,my\t: int;
  BEGIN
    MouseOff;""", """  var\tmx,my\t: int;
  BEGIN
    if SimFOn then begin SimFRes:=DoSimFights; Exit end;    {4.1.48}
    MouseOff;""", s)
s = lit(f, "    ch:=2;\t\t{ redraw map }\n  END;\n\nEnd.", """    ch:=2;\t\t{ redraw map }
  END;

{ 4.1.48: the future simulation: % of fights the own ship a loses against
  the ship b or the planet pl with its base bs (b=nil) }
function SimLossPct (a,b,pl,bs:pointer; n:smallint) : smallint;
  begin
    SimFA:=a; SimFB:=b; SimFPl:=pl; SimFBs:=bs; SimFN:=n; SimFRes:=0;
    SimFOn:=True;
    CombatSimulation;
    SimFOn:=False;
    SimLossPct:=SimFRes;
  end;

End.""", s)
save(f, s)

# ======================================================================
# 4.1.49: Alt-D diplomacy - an envelope at a player with new messages
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.48';", "Version = '4.1.49';", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "        rows,cur,i : int;\n", "        rows,cur,i : int;\n        ChSeen : array [1..11] of AnsiString;     {4.1.49: ids of the messages read}\n        NewCnt : array [1..11] of int;\n        SeenNew: boolean;\n", s)
s = lit(f, """  function PlName (r:int) : string;      {4.1.35: the own one is not in RELATIONS}""",
"""  { 4.1.49: new messages. The ids of the messages already read (Enter) are
    kept in VPA64CHAT.SEE, one "race<tab>id" a line. Without the file, the
    messages of earlier turns count as read. }
  function ChLine (l:AnsiString; var id:AnsiString; var tu,ra:int) : boolean;
    var code : int;
        d    : AnsiString;
    function Fld : AnsiString;
      var p : int;
      begin
        p:=Pos(#9,l);
        if p=0 then begin Fld:=l; l:='' end
        else begin Fld:=Copy(l,1,p-1); Delete(l,1,p) end;
      end;
    begin
      id:=Fld;
      Val(Fld,tu,code);
      d:=Fld;                   { date }
      d:=Fld+' ';
      Val(Fld,ra,code);
      ChLine:=(id<>'') and (ra>=1) and (ra<=11) and (ra<>player) and (d[1] in ['I','P']);
    end;

  procedure ChSeenSave;
    var t : text;
        r,p : int;
        s : AnsiString;
    begin
      if IOResult<>0 then ;
      Assign(t,addir+'VPA64CHAT.SEE');
      {$I-} Rewrite(t); {$I+}
      if IOResult<>0 then Exit;
      for r:=1 to 11 do
      begin
        s:=Copy(ChSeen[r],2,Length(ChSeen[r]));
        while s<>'' do
        begin
          p:=Pos('|',s);
          if p=0 then p:=Length(s)+1;
          if p>1 then WriteLn(t,r,#9,Copy(s,1,p-1));
          Delete(s,1,p);
        end;
      end;
      Close(t);
      if IOResult<>0 then ;
    end;

  { only: 0 = count the new ones of all players, r = mark those of r as read }
  procedure ChScan (only:int);
    var t : text;
        l,id : AnsiString;
        tu,ra,r,code,p : int;
        fm : byte;
        chg : boolean;
    begin
      chg:=No;
      if only=0 then
      begin
        for r:=1 to 11 do begin ChSeen[r]:='|'; NewCnt[r]:=0 end;
        SeenNew:=No;
        if IOResult<>0 then ;
        fm:=FileMode; FileMode:=0;
        Assign(t,addir+'VPA64CHAT.SEE');
        {$I-} Reset(t); {$I+}
        FileMode:=fm;
        if IOResult<>0 then SeenNew:=Yes
        else begin
          while not Eof(t) do
          begin
            {$I-} ReadLn(t,l); {$I+}
            if IOResult<>0 then Break;
            p:=Pos(#9,l);
            if p=0 then Continue;
            Val(Copy(l,1,p-1),r,code);
            if (code=0) and (r>=1) and (r<=11) then ChSeen[r]:=ChSeen[r]+Copy(l,p+1,40)+'|';
          end;
          Close(t);
        end;
      end
      else NewCnt[only]:=0;
      if IOResult<>0 then ;
      fm:=FileMode; FileMode:=0;
      Assign(t,addir+'VPA64CHAT.TXT');
      {$I-} Reset(t); {$I+}
      FileMode:=fm;
      if IOResult<>0 then Exit;
      while not Eof(t) do
      begin
        {$I-} ReadLn(t,l); {$I+}
        if IOResult<>0 then Break;
        if not ChLine(l,id,tu,ra) then Continue;
        if (only<>0) and (ra<>only) then Continue;
        if Pos('|'+id+'|',ChSeen[ra])>0 then Continue;
        if (only<>0) or (SeenNew and (tu<today)) then
        begin
          ChSeen[ra]:=ChSeen[ra]+id+'|';
          chg:=Yes;
        end
        else inc(NewCnt[ra]);
      end;
      Close(t);
      if IOResult<>0 then ;
      if chg and RWMode then ChSeenSave;
    end;

  procedure Envelope (x,y:int);
    begin
      SetLineStyle(SolidLn,0,NormWidth);
      Rectangle(x,y,x+14,y+8);
      Line(x,y,x+7,y+5);
      Line(x+7,y+5,x+14,y);
    end;

  function PlName (r:int) : string;      {4.1.35: the own one is not in RELATIONS}""", s)
s = lit(f, """          OutTextXY(66*8,y,NuRelName(lfrom));
        end;""", """          OutTextXY(66*8,y,NuRelName(lfrom));
        end;
        if NewCnt[r]>0 then                     {4.1.49: new messages from him}
        begin
          SetColor(Yellow);
          Envelope(618,y-1);
        end;""", s)
s = lit(f, """      if PProfOK and (msg='') then                     {4.1.41}
      begin
        SetColor(White);     OutTextXY(4,y+52,'white name');
        SetColor(LightGray); OutTextXY(4+11*8,y+52,'= you have played with him before (P: the games)');
      end;""", """      if PProfOK and (msg='') then                     {4.1.41}
      begin
        SetColor(White);     OutTextXY(4,y+52,'white name');
        SetColor(LightGray); OutTextXY(4+11*8,y+52,'= you have played with him before (P: the games)');
      end;
      if msg='' then                                   {4.1.49}
      begin
        SetColor(Yellow);    Envelope(4,y+63);
        SetColor(LightGray); OutTextXY(4+3*8,y+64,'= new messages from this player (Enter reads them)');
      end;""", s)
s = lit(f, "    PProfLoad;                  {4.1.34}\n", "    PProfLoad;                  {4.1.34}\n    ChScan(0);                  {4.1.49}\n", s)
s = lit(f, "        13    : begin Chat(row[cur]); DrawAll end;     {4.1.22}",
           "        13    : begin Chat(row[cur]); ChScan(row[cur]); DrawAll end;     {4.1.22; 4.1.49 read}", s)
save(f, s)

# ======================================================================
# 4.1.50: starbase orders - "?" in the order menu describes them
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.49';", "Version = '4.1.50';", s)
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "procedure ChooseMenu (x,y,x1,x2:word; h,c,c1,v0:byte; AskVal,SaveScr:boolean; hlp:int);\nprocedure ArrowBlink",
           "procedure ChooseMenu (x,y,x1,x2:word; h,c,c1,v0:byte; AskVal,SaveScr:boolean; hlp:int);\n"
           "type  TMenuQProc = procedure;\nvar   MenuQHook : TMenuQProc;          {4.1.50: \"?\" in a menu, drawn over the map}\n"
           "procedure ArrowBlink", s)
s = lit(f, "{f1}    $3B00   : begin   \n", "{?}     ord('?'): if Assigned(MenuQHook) then          {4.1.50}\n"
           "                  begin\n                    ch_:=ch;\n                    MenuQHook;\n                    ch:=ch_;\n                    drawmap(yes);\n                  end;\n"
           "{f1}    $3B00   : begin   \n", s)
save(f, s)

f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "procedure SetBaseOrder;\n  var   i       : byte;", r"""{ 4.1.50: what the starbase orders do, for "?" in the order menu }
var   BOrd    : array [1..30] of int;
      BOrdN   : int;

function BaseOrdText (o:int) : string;
  const Res : array [0..3] of string[10] = ('duranium','tritanium','molybdenum','supplies');
  begin
    case o of
      1 : BaseOrdText:='Fills the fuel tanks of your ships here - and of ships with the '+
                       'planet''s friendly code - with neutronium from the planet.';
      2 : BaseOrdText:='Builds the starbase defence up to the maximum, paid with the '+
                       'planet''s money and duranium.';
      3 : BaseOrdText:='Loads torpedoes of the right type from the base onto your ships here '+
                       'that have launchers (also ships with the planet''s friendly code).';
      4 : BaseOrdText:='Your ships here - and ships with the planet''s friendly code - unload '+
                       'all cargo and money onto the planet.';
      5 : BaseOrdText:='The base repairs the damage that enemy ships did to it.';
      6 : BaseOrdText:='Enemy ships here with the planet''s friendly code surrender to the base. '+
                       'Ships without fuel surrender whatever their code.';
      7 : BaseOrdText:='Sends all money of the planet to the bases with Receive Megacredits, '+
                       'shared evenly. Needs Starbase Money Transfer or your Trade Station near.';
      8 : BaseOrdText:='Receives the money that bases with Send Megacredits send.';
      9 : BaseOrdText:='The base lays a minefield around the planet (advantage Starbase Mine Laying).';
      10: BaseOrdText:='The base lays a web minefield around the planet (Crystals, advantage '+
                       'Starbase Mine Laying).';
      11: BaseOrdText:='The beams of the base sweep enemy mines; with Starbase Fighter Sweeping '+
                       'its fighters also sweep up to 100 ly (no web mines).';
      12: BaseOrdText:='Sends all fighters of the base to bases or Gorbies within 200 ly with '+
                       'Receive Fighters, or to the target set.';
      13: BaseOrdText:='Receives the fighters that bases and Gorbies with Send Fighters send.';
      14,15 : BaseOrdText:='A planets.nu order that is set by number; see the planets.nu help.';
      16,18,20,22 : BaseOrdText:='Only with your Trade Station near (warp 0, undamaged, within 100 ly): '+
                       'sends all '+Res[(o-16) div 2]+' of the planet to the bases of the same trade '+
                       'network that receive it.';
      17,19,21,23 : BaseOrdText:='Only with your Trade Station near: receives the '+Res[(o-17) div 2]+
                       ' that bases of the same trade network send.';
      else BaseOrdText:='';
    end;
  end;

procedure BaseOrdHelp;
  var   i,y,p  : int;
        s      : string;
  begin
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,0,479,479);
    SetColor(White);
    OutTextXY(0,0,'STARBASE ORDERS');
    SetLineStyle(SolidLn,0,NormWidth);
    Line(0,9,15*8-2,9);
    y:=20;
    for i:=1 to BOrdN do
    begin
      if y>430 then
      begin
        SetColor(DarkGray);
        OutTextXY(0,470,'More - any key ...');
        ReadKey;
        Clear(0,20,479,479);
        y:=20;
      end;
      SetColor(cBInfo);
      OutTextXY(0,y,BaseOrdName(BOrd[i]));
      inc(y,10);
      s:=BaseOrdText(BOrd[i]);
      SetColor(LightGray);
      while s<>'' do
      begin
        p:=Length(s);
        if p>57 then
        begin
          p:=57;
          while (p>1) and (s[p+1]<>' ') do dec(p);
        end;
        OutTextXY(16,y,Copy(s,1,p));
        Delete(s,1,p);
        while (s<>'') and (s[1]=' ') do Delete(s,1,1);
        inc(y,9);
      end;
      inc(y,5);
    end;
    SetColor(DarkGray);
    OutTextXY(0,470,'Any key ...');
    ReadKey;
  end;

procedure SetBaseOrder;
  var   i       : byte;""", s)
s = lit(f, """    sel:=0;
    for i:=1 to nn do if ords[i]=lbase^.order then sel:=i;
    if (sel=0) and (lbase^.order<>0) and (nrItem<>0) then sel:=nrItem;
    ChooseMenu(MX0,136,MX0,631,nn,cBInfo,Yellow,sel,No,Yes,-1);""", """    sel:=0;
    for i:=1 to nn do if ords[i]=lbase^.order then sel:=i;
    if (sel=0) and (lbase^.order<>0) and (nrItem<>0) then sel:=nrItem;
    BOrdN:=0;                           {4.1.50: "?" describes the orders}
    for i:=1 to nn do if ords[i]>0 then begin inc(BOrdN); BOrd[BOrdN]:=ords[i] end;
    MenuQHook:=BaseOrdHelp;
    Clear(MX0,472,639,479);
    SetColor(Yellow);
    OutTextXY(MX0,472,'?');
    SetColor(LightGray);
    OutTextXY(MX0+2*8,472,'- what they do');
    ChooseMenu(MX0,136,MX0,631,nn,cBInfo,Yellow,sel,No,Yes,-1);
    MenuQHook:=nil;
    Clear(MX0,472,639,479);
    DrawHelpPrompt;""", s)
save(f, s)

# 4.1.50: RunHost as the host of the simulation (SimRun) - fixes from the review
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "procedure RunHost(number :word; TempShipsPtr: stptr);   {4.1.48: for the simulation}\n",
           "procedure RunHost(number :word; TempShipsPtr: stptr);   {4.1.48: for the simulation}\n"
           "var   SimRun : boolean;          {4.1.50: RunHost works for the simulation (Simul.HostStep)}\n", s)
# colonists dropped on the own planet: just more clans
s = lit(f, """              if (CC>0) and (CPl = number) then begin
                 if (lplan^.owner=0) then begin """, """              if (CC>0) and (CPl = number) then begin
                 if (lplan^.owner=0) or (lplan^.owner=owner) then begin     {4.1.50: own planet - no ground combat}""", s)
s = lit(f, "        if GoodShips^[i] and (TempShips[Tsh]<>nil) {and GoodShips^[Tsh]} then ",
           "        if GoodShips^[i] and (Tsh>=1) and (Tsh<=NUM_SHIPS) and (TempShips[Tsh]<>nil) {and GoodShips^[Tsh]} then ", s)
s = lit(f, "    Minesim(-1,@TempShipsPtr^);         {-1 -> alle schiffe}",
           "    if not SimRun then Minesim(-1,@TempShipsPtr^);         {-1 -> alle schiffe; 4.1.50 the simulation lays its own}", s)
s = lit(f, "   {7. ship cloning}\n   if (lplan <> nil)and(lbase <> nil) then begin",
           "   {7. ship cloning}\n   if (lplan <> nil)and(lbase <> nil) and not SimRun then begin     {4.1.50: no clone in the simulation}", s)
s = lit(f, "                 inc(TFnum,min(lbase^.TT[k],(Hulls[Hull].cargo-T-D-M-Sup-TFnum-colonists)));",
           "                 Rt:=min(lbase^.TT[k],(Hulls[Hull].cargo-T-D-M-Sup-TFnum-colonists));   {4.1.50: taken from the base}\n"
           "                 if Rt>0 then begin inc(TFnum,Rt); dec(lbase^.TT[k],Rt) end;", s)
s = s.replace("name[20]:='!';", "if not SimRun then name[20]:='!';")
s = lit(f, """      if (mkt>0) then
      begin
        dec(D,mkt);
        dec(funds, mkt *10);
      end;""", """      if (mkt>0) then
      begin
        dec(D,mkt);
        dec(funds, mkt *10);
        inc(lbase^.defense,mkt);          {4.1.50}
      end;""", s)
s = lit(f, """               ( (lplan^.owner = TempShips[i]^.owner) or
                 ((lbase<>nil)and (lbase^.order = 4)) ) {Unload freighters}
                then
           begin
             with lplan^ do
             begin
             {unload ships ?? }
             inc(N       ,TempShips[i]^.fuel);""", """               ( (lplan^.owner = TempShips[i]^.owner) or
                 ((lbase<>nil)and (lbase^.order = 4)) ) {Unload freighters}
               and ((not SimRun) or               {4.1.50: the simulation - only base order 4, own unarmed ships}
                    ((lbase<>nil) and (lbase^.order=4) and (lplan^.owner=TempShips[i]^.owner) and
                     (TempShips[i]^.weapons+TempShips[i]^.launchers+TempShips[i]^.bays=0)))
                then
           begin
             with lplan^ do
             begin
             {unload ships ?? }
             if not SimRun then inc(N       ,TempShips[i]^.fuel);""", s)
s = lit(f, """             inc(funds   ,TempShips[i]^.credits);
             inc(supplies,TempShips[i]^.Sup);
             end;
           end;""", """             inc(funds   ,TempShips[i]^.credits);
             inc(supplies,TempShips[i]^.Sup);
             end;
             if SimRun then with TempShips[i]^ do      {4.1.50: unloaded}
             begin T:=0; D:=0; M:=0; credits:=0; Sup:=0 end;
           end;""", s)
s = lit(f, "                                  ((owner=TempShips[k]^.owner) or (fcode=TempShips[k]^.fcode) or HullFound_)  then",
           "                                  ((owner=TempShips[i]^.owner) or (fcode=TempShips[i]^.fcode) or HullFound_)  then   {4.1.50: with the chunneling ship}", s)
s = lit(f, "       dec(funds, cost.MC*targetfighters);\n       if funds<0 then Inc(supplies, funds);",
           "       dec(funds, cost.MC*targetfighters);\n       if funds<0 then begin Inc(supplies, funds); funds:=0 end;    {4.1.50}", s)
s = lit(f, """        if (TempShips[i]^.mission=6) then {colonize mission ship will colonize on planet}
        begin
             with lplan^ do
             begin""", """        if (TempShips[i]^.mission=6) and
           not (SimRun and (lplan^.owner<>0) and (lplan^.owner<>TempShips[i]^.owner)) then {colonize mission ship will colonize on planet}
        begin
             with lplan^ do
             begin
            if SimRun and (owner=0) and (TempShips[i]^.colonists>0) then owner:=TempShips[i]^.owner;   {4.1.50}""", s)
s = lit(f, "    {13a. Pillage}\n    if (lplan <> nil) then begin", "    {13a. Pillage}\n    if (lplan <> nil) and not SimRun then begin      {4.1.50: not in the simulation}", s)
save(f, s)

# 4.1.50: simulation - tow index, mass correction already done by RunHost
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "             if (GoodShips^[tow_ship])and(warp>0) then",
           "             if (tow_ship>=1) and (tow_ship<=NUM_SHIPS) and (GoodShips^[tow_ship])and(warp>0) then   {4.1.50}", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """    begin
      with p^ do
      begin
      {Ship cannot Alchemy and Rafinery at once}""", """    begin
      if Building.SimRun then Exit;     {4.1.50: the simulation's RunHost did all this before the move}
      with p^ do
      begin
      {Ship cannot Alchemy and Rafinery at once}""", s)
save(f, s)

# 4.1.51: version (simulation: base orders, towing, mass)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.50';", "Version = '4.1.51';", s)
save(f, s)

# ======================================================================
# 4.1.52: build screen - one white letter in each blue hull ability opens a short help
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.51';", "Version = '4.1.52';", s)
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = lit(f, "        ptcgraph,Screen,StrF,TCombat,Keyboard,Mouse,ExtFeat,vpa4,vpa2",
           "        ptcgraph,Screen,StrF,TCombat,Keyboard,Mouse,ExtFeat,vpa4,vpa2,HullHelp", s)
s = lit(f, "procedure DrawShip;\n  var   s,s1    : string[115];", """{ 4.1.52: the abilities of the hull in the blue line - each gets one green
  letter (the first free one: the build screen's keys and the letters of the
  abilities before it are taken); the letter opens a short help }
const FnMax  = 16;
var   FnN    : int;
      FnName : array [1..FnMax] of string[60];
      FnKey  : array [1..FnMax] of char;
      FnHull : int;

procedure FnMarks (x,y:int; const s:string; hull:int);
  var st,p,k,q : int;
      part     : string;
      taken    : set of char;
      c        : char;
      x0       : int;
  begin
    FnN:=0; FnHull:=hull;
    taken:=['b','t','n','s','u','q','f'];     { keys of the build screen }
    st:=1;
    while st<=Length(s) do
    begin
      p:=st;
      while (p<=Length(s)) and (s[p]<>',') do inc(p);
      part:=Copy(s,st,p-st);
      k:=1;
      while (k<=Length(part)) and (part[k]=' ') do inc(k);
      if (k<=Length(part)) and (FnN<FnMax) then
      begin
        inc(FnN);
        FnName[FnN]:=Copy(part,k,60);
        FnKey[FnN]:=#0;
        for q:=k to Length(part) do
        begin
          c:=part[q];
          if c in ['A'..'Z'] then c:=chr(ord(c)+32);
          if (c in ['a'..'z']) and not (c in taken) then
          begin
            FnKey[FnN]:=c;
            taken:=taken+[c];
            x0:=x+TextWidth(Copy(s,1,st+q-2));
            SetColor(LightGreen);           {4.1.53: like the other keys of the build screen}
            OutTextXY(x0,y,part[q]);
            Break;
          end;
        end;
      end;
      st:=p+1;
    end;
  end;

{ a key of the build screen: the help of one ability; Yes if shown }
function FnHelpKey (k:word) : boolean;
  var i,y,p : int;
      s     : string;
      c     : char;
  procedure Wrapped (col:byte; t:string);
    begin
      SetColor(col);
      while t<>'' do
      begin
        p:=Length(t);
        if p>76 then
        begin
          p:=76;
          while (p>1) and (t[p+1]<>' ') do dec(p);
        end;
        OutTextXY(12,y,Copy(t,1,p));
        Delete(t,1,p);
        while (t<>'') and (t[1]=' ') do Delete(t,1,1);
        inc(y,10);
      end;
    end;
  begin
    FnHelpKey:=No;
    if (k>255) then Exit;
    c:=chr(k);
    if c in ['A'..'Z'] then c:=chr(ord(c)+32);
    for i:=1 to FnN do
      if FnKey[i]=c then
      begin
        FnHelpKey:=Yes;
        SetTextStyle(DefaultFont,HorizDir,1);
        SetViewPort(0,0,639,479,ClipOn);
        SetFillStyle(SolidFill,Black);
        Bar(0,330,639,479);
        SetColor(LightBlue);
        SetLineStyle(SolidLn,0,NormWidth);
        Rectangle(2,332,637,477);
        SetColor(Yellow);
        OutTextXY(12,340,FnName[i]);
        y:=356;
        s:=HullFnText(FnName[i]);
        if s='' then s:='No description known here.';
        Wrapped(LightGray,s);
        if ADDON.NU and (NuHullText(FnHull)<>'') then
        begin
          inc(y,4);
          SetColor(DarkGray);
          OutTextXY(12,y,'planets.nu about this hull:');
          inc(y,10);
          Wrapped(LightCyan,NuHullText(FnHull));
        end;
        SetColor(DarkGray);
        OutTextXY(12,466,'Any key ...');
        ReadKey;
        Exit;
      end;
  end;

procedure DrawShip;
  var   s,s1    : string[115];""", s)
s = lit(f, """    SetColor(LightBlue);
    OutTextXY(ShX,ShY+9*10+2,s);
    SetTextStyle(DefaultFont,HorizDir,1);""", """    SetColor(LightBlue);
    OutTextXY(ShX,ShY+9*10+2,s);
    FnMarks(ShX,ShY+9*10+2,s,currhull);     {4.1.52}
    SetTextStyle(DefaultFont,HorizDir,1);""", s)
s = lit(f, "        else    keyOK:=No;\n", """        else
          begin
            keyOK:=No;
            if FnHelpKey(chh) then DrawFirst;      {4.1.52: help of an ability}
          end;
""", s)
save(f, s)
shutil.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'files', 'hullhelp.pas'),
            os.path.join(T, 'unit', 'hullhelp.pas'))      # 4.1.52

# 4.1.53: version (green letters of the abilities)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.52';", "Version = '4.1.53';", s)
save(f, s)

# 4.1.54: the mouse wheel zooms the map (like Tab / Shift-Tab), slowly
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """  repeat
    if (ForceKey<>0) or KeyPressed then
    begin
      if ForceKey<>0 then begin ch:=ForceKey; ForceKey:=0 end
                     else ch:=ReadKey;""", """  repeat
    WheelZoom:=Yes;                     {4.1.54: the wheel may zoom while the map waits}
    if (ForceKey<>0) or KeyPressed then
    begin
      if ForceKey<>0 then begin ch:=ForceKey; ForceKey:=0 end
                     else ch:=ReadKey;
      WheelZoom:=No;""", s)
s = lit(f, """{tab}   9       : Zoom(1);""", """{tab}   9       : Zoom(1);
{wheel} $FB00   : if ratioN<NRatios then Zoom(1);     {4.1.54: wheel forward = closer, stops at the closest}
        $FC00   : if ratioN>1 then Zoom(255);         {4.1.54: wheel back = farther, stops at the whole map}""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.53';", "Version = '4.1.54';", s)
save(f, s)

# 4.1.55: web sweep points that the ship really reaches (chooser like the
# escape points); the simulation starts only with Alt-S
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """{ 4.0.28: the map points around a web mine field (centre x,y in map
  coordinates) on which a ship sweeps the web but stands outside the circle }""", """{ 4.1.55: web sweep points the ship really reaches.  The ring of sweep points
  (DrawWebSweetSpots) belongs to the web as it is now.  A ship that arrives
  in k turns finds it after k more host runs, each one decaying the web
  (DecayMineUnits): the ring is then smaller, and a point of the ring of
  today lies outside - the ship is not in the web and sweeps nothing (the
  miss Lukas saw in NU-FED-L9).  So every point is checked against the web
  of its own arrival turn: there the ship must stand outside the circle
  (no hit after the movement) and still in the web (it sweeps at the start
  of the next host run). }
var   WebPX, WebPY : array [1..4000] of int;
      WebPA        : array [1..4000] of single;
      WebPN        : int;

function WebUsable (i:int) : boolean;
  begin
    WebUsable:=No;
    if (i<1) or (i>NUM_MINES) then Exit;
    with TTurn^.data^ do
      if mines[i]<>nil then
        WebUsable:=(mines[i]^.web and 1=1) and (mines[i]^.when=turn) and (mines[i]^.owner<>player) and
                   (mines[i]^.units>0) and not NuWebImmune(mines[i]^.owner);
  end;

{ host runs until a ship at warp w covers dx,dy (at least 1) }
function WebTurns (h:sptr; w,dx,dy:int) : int;
  var tr : long;
      d  : double;
      k  : long;
  begin
    if (w<1) or (w>9) then w:=9;
    tr:=long(w)*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    d:=Sqrt(1.0*dx*dx+1.0*dy*dy);
    k:=Trunc((d+tr-0.001)/tr);
    if k<1 then k:=1;
    if k>60 then k:=60;
    WebTurns:=k;
  end;

function WebUnitsAfter (u:long; k:int) : long;
  begin
    while (k>0) and (u>0) do begin u:=DecayMineUnits(u,Yes); dec(k) end;
    WebUnitsAfter:=u;
  end;

function OnWebRing (cx,cy,px,py:int; u:long) : boolean;
  var d2,r1 : long;
  begin
    OnWebRing:=No;
    if u<=0 then Exit;
    d2:=long(px-cx)*(px-cx)+long(py-cy)*(py-cy);
    r1:=Trunc(Sqrt(u))+1;
    OnWebRing:=(d2>u) and (d2<r1*r1);
  end;

{ the web whose ring (of the arrival turn) passes nearest to tx,ty, at most
  rad ly from it; 0 = none }
function WebNear (h:sptr; w,tx,ty,rad:int) : int;
  var i,k,best : int;
      d,bd,ra  : double;
      u        : long;
  begin
    WebNear:=0;
    if not ADDON.NU then Exit;
    bd:=1e9; best:=0;
    for i:=1 to NUM_MINES do
      if WebUsable(i) then
        with TTurn^.data^.mines[i]^ do
        begin
          k:=WebTurns(h,w,tx-h^.x,ty-h^.y);
          u:=WebUnitsAfter(units,k);
          if u<=0 then Continue;
          ra:=Sqrt(1.0*u)+0.5;
          d:=Abs(Sqrt(1.0*Sqr(1.0*tx-x)+Sqr(1.0*ty-y))-ra);
          if (d<=rad) and (d<bd) then begin bd:=d; best:=i end;
        end;
    WebNear:=best;
  end;

{ all sweep points of web i for ship h at warp w, each checked against the
  web of its own arrival turn; sorted by the angle around the web }
procedure WebPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b : int;
      u0,u : long;
      t : single;
  begin
    WebPN:=0;
    cx:=TTurn^.data^.mines[i]^.x;
    cy:=TTurn^.data^.mines[i]^.y;
    u0:=TTurn^.data^.mines[i]^.units;
    r:=Trunc(Sqrt(u0))+2;
    for px:=cx-r to cx+r do
      for py:=cy-r to cy+r do
      begin
        if WebPN>=4000 then Break;
        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        u:=WebUnitsAfter(u0,k);
        if not OnWebRing(cx,cy,px,py,u) then Continue;
        inc(WebPN);
        WebPX[WebPN]:=px; WebPY[WebPN]:=py;
        WebPA[WebPN]:=EscAngle(px-cx,py-cy);
      end;
    for a:=2 to WebPN do                      { by the angle }
    begin
      b:=a;
      while (b>1) and (WebPA[b-1]>WebPA[b]) do
      begin
        t:=WebPA[b]; WebPA[b]:=WebPA[b-1]; WebPA[b-1]:=t;
        k:=WebPX[b]; WebPX[b]:=WebPX[b-1]; WebPX[b-1]:=k;
        k:=WebPY[b]; WebPY[b]:=WebPY[b-1]; WebPY[b-1]:=k;
        dec(b);
      end;
    end;
  end;

{ the chooser, like the escape points (Alt-E): all sweep points of the web
  near tx,ty yellow, the chosen one white with the course; arrows choose,
  PgUp/PgDn ten at a time, Enter takes it (tx,ty = that point), Esc keeps
  tx,ty as it was.  Result Yes = a point was taken }
function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var k,j,sx,sy,x2,y2,cx,cy,nt,rr : int;
      d,bd : long;
      kk : word;
      m  : string[79];
  begin
    WebChoose:=No;
    if (i=0) or not WebUsable(i) then Exit;
    if (w<1) or (w>9) then w:=9;
    WebPoints(h,w,i);
    if WebPN=0 then Exit;
    cx:=TTurn^.data^.mines[i]^.x; cy:=TTurn^.data^.mines[i]^.y;
    k:=1; bd:=MaxLongint;
    for j:=1 to WebPN do
    begin
      d:=long(WebPX[j]-tx)*(WebPX[j]-tx)+long(WebPY[j]-ty)*(WebPY[j]-ty);
      if d<bd then begin bd:=d; k:=j end;
    end;
    repeat
      DrawMap(Yes);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(h^.x,h^.y,sx,sy);
      SetColor(Yellow);
      for j:=1 to WebPN do
        if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then PutPixel(x2,y2,Yellow);
      Abs2Scr(WebPX[k],WebPY[k],x2,y2);
      SetColor(White);
      SetLineStyle(DottedLn,0,NormWidth);
      Line(sx,sy,x2,y2);
      SetLineStyle(SolidLn,0,NormWidth);
      Circle(x2,y2,4);
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      nt:=WebTurns(h,w,WebPX[k]-h^.x,WebPY[k]-h^.y);
      rr:=Trunc(Sqrt(1.0*WebUnitsAfter(TTurn^.data^.mines[i]^.units,nt)));
      m:='Web W'+NStr0(i)+' sweep point '+NStr0(k)+'/'+NStr0(WebPN)+': '+NStr0(WebPX[k])+','+
         NStr0(WebPY[k])+'  arrives T+'+NStr0(nt)+' (web R'+NStr0(rr)+' then)';
      Clear(0,454,479,479);
      SetColor(Yellow);    OutTextXY(2,458,m);
      SetColor(LightGray); OutTextXY(2,469,'<- -> choose  PgUp/PgDn 10  Enter take  Esc as before');
      kk:=ReadKey;
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=WebPN;
        $4D00,$5000 : if k<WebPN then inc(k) else k:=1;
        $4900       : begin dec(k,10); while k<1 do inc(k,WebPN) end;
        $5100       : begin inc(k,10); while k>WebPN do dec(k,WebPN) end;
      end;
    until (kk=13) or (kk=27);
    Clear(0,454,479,479);
    if kk=13 then
    begin
      tx:=WebPX[k]; ty:=WebPY[k];
      WebChoose:=Yes;
    end;
  end;

{ Alt-W on an own ship: choose a sweep point of the web near its waypoint }
procedure WebSweepKey;
  var n,w,tx,ty,i : int;
      hs : sptr;
  begin
    if (ltype<>LockS) or (turn<>today) or not RWMode or not ADDON.NU then Exit;
    n:=lock and LockLo;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    tx:=hs^.x+hs^.wx; ty:=hs^.y+hs^.wy;
    i:=WebNear(hs,w,tx,ty,400);
    if i=0 then
    begin
      Clear(0,454,479,479);
      SetColor(Yellow); OutTextXY(2,458,'Web sweep: no foreign web seen this turn');
      Exit;
    end;
    if WebChoose(hs,w,tx,ty,i) then
    begin
      hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
      if hs^.warp=0 then hs^.warp:=w;
      ChangeData(Sh,n);
    end;
    DrawMap(Yes);
    force:=n or LockS;
    ForceKey:=13;
  end;

{ 4.0.28: the map points around a web mine field (centre x,y in map
  coordinates) on which a ship sweeps the web but stands outside the circle }""", s)
# setting a waypoint near a web ring: the chooser comes
s = lit(f, """    if lock or glx or gly=0 then begin MouseMove; mx:=mmx; my:=mmy end
    else if lock<>0 then begin mx:=lx; my:=ly; MouseMove end""", """    if lock or glx or gly=0 then
    begin
      MouseMove; mx:=mmx; my:=mmy;
      { 4.1.55: a free point next to a web's sweep points (a ship with beams):
        choose the exact point like the escape points }
      if ADDON.NU and (h^.weapons>0) and (h^.Wl>0) then
      begin
        wi:=WebNear(h,dlship.warp,mx,my,Max(3,3*ratio1 div ratio2));
        if wi>0 then if WebChoose(h,dlship.warp,mx,my,wi) then;
      end;
    end
    else if lock<>0 then begin mx:=lx; my:=ly; MouseMove end""", s)
s = lit(f, """procedure SetWayPoint;
  var   h       : sptr;
        dl      : single;""", """procedure SetWayPoint;
  var   h       : sptr;
        wi      : int;          {4.1.55}
        dl      : single;""", s)
# Alt-W, and + only once the simulation was used
s = lit(f, """{+}     ord('+'): if SimActive or ((turn=today) and (TTurn^.next=nil)) then SimKey(1) else TimeShift(1);""",
"""{+}     ord('+'): if SimActive or (SimWas and (turn=today) and (TTurn^.next=nil)) then SimKey(1)   {4.1.55: starts only with Alt-S}
                  else if (turn=today) and (TTurn^.next=nil) then SimHint
                  else TimeShift(1);
{~w}    $1100   : WebSweepKey;                                                {4.1.55}""", s)
s = lit(f, """{~s}    $1F00   : Exit;""", """{~s}    $1F00   : if SimActive then Exit                                     {4.1.55: the compare page}
                  else if (turn=today) and (TTurn^.next=nil) then SimKey(1)       {4.1.55: Alt-S starts the simulation}
                  else Exit;""", s)
s = lit(f, """procedure Zoom (k:byte); {0 - ZoomOut, 1 or 255 - enlarge/sqeeze }""", """{ 4.1.55: + on the real turn without a simulation so far }
procedure SimHint;
  begin
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,468,479,479);
    SetColor(Yellow);
    OutTextXY(0,468,'Simulation: start it with Alt-S, then + - = (key)');
    ReadKey;
    Clear(0,468,479,479);
  end;

procedure Zoom (k:byte); {0 - ZoomOut, 1 or 255 - enlarge/sqeeze }""", s)
save(f, s)

f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """procedure SimKey (dir:int);            { +1 one turn on, -1 one back, 0 = back to the real turn }""",
"""procedure SimKey (dir:int);            { +1 one turn on, -1 one back, 0 = back to the real turn }

var   SimWas : boolean;                { 4.1.55: starts False;: the simulation was used in this session (then + goes on) }""", s)
s = lit(f, """    if not SimActive then
    begin
      if dir<>1 then Exit;
      if turn<>today then Exit;
      RealData:=TEnd^.data;""", """    if not SimActive then
    begin
      if dir<>1 then Exit;
      if turn<>today then Exit;
      SimWas:=True;                       {4.1.55}
      RealData:=TEnd^.data;""", s)
save(f, s)

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.54';", "Version = '4.1.55';", s)
save(f, s)

# 4.1.56: super refit leaves the parts of the ship being built alone;
# the combat simulator starts without animation
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """   supprod,HissHChange,alch,alch_rest: long;
   h            : sptr;""", """   supprod,HissHChange,alch,alch_rest: long;
   rE,rW,rL     : int;      {4.1.56: parts the new ship takes before the super refit}
   h            : sptr;""", s)
s = lit(f, """  {7aaa. Super Refit}
   if (lplan <> nil)and(lbase <> nil) then begin
      for i:=1 to NUM_SHIPS do""", """  {7aaa. Super Refit}
   if (lplan <> nil)and(lbase <> nil) then begin
      { 4.1.56: a ship built at the same base takes its engines, beams and
        tubes from the storage first; the super refit gets only the rest.
        Given back after the refit, so that the building of the ship (and
        the simulation's) still finds them. }
      rE:=0; rW:=0; rL:=0;
      with lbase^ do
        if (cHl>=1) and (cHl<=20) and (RaceHull[owner,cHl]>0) then
        begin
          if (cEl>=1) and (cEl<=9) then begin rE:=Min(EE[cEl],Hulls[RaceHull[owner,cHl]].engines); dec(EE[cEl],rE) end;
          if (cWl>=1) and (cWl<=10) and (cWn>0) then begin rW:=Min(WW[cWl],cWn); dec(WW[cWl],rW) end;
          if (cTl>=1) and (cTl<=11) and (cTn>0) then begin rL:=Min(LL[cTl],cTn); dec(LL[cTl],rL) end;
        end;
      for i:=1 to NUM_SHIPS do""", s)
s = lit(f, """                 if Rt>0 then begin inc(TFnum,Rt); dec(lbase^.TT[k],Rt) end;
                 break;
              end;
         end; {Conditions}
      end;
   end;""", """                 if Rt>0 then begin inc(TFnum,Rt); dec(lbase^.TT[k],Rt) end;
                 break;
              end;
         end; {Conditions}
      end;
      with lbase^ do                       {4.1.56: the new ship's parts back}
      begin
        if rE>0 then inc(EE[cEl],rE);
        if rW>0 then inc(WW[cWl],rW);
        if rL>0 then inc(LL[cTl],rL);
      end;
   end;""", s)
save(f, s)

f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, """    VCSpeed:=7;                       {4.1.30: start with speed 7 and without sound}
    VCSet:=VCSet and not 8;""", """    VCSpeed:=7;                       {4.1.30: start with speed 7 and without sound}
    VCSet:=VCSet and not 8;
    VCSet:=VCSet or 2;                {4.1.56: and without animation - the result at once (V shows the fight)}""", s)
s = lit(f, """    snd0:=VCSet and 8;
    FillChar(v,VRSize*2,0);""", """    snd0:=VCSet and 8;
    anim0:=VCSet and 2;                {4.1.56: animation stays as set in this run}
    FillChar(v,VRSize*2,0);""", s)
s = lit(f, """      VCSet:=(VCSet and not 8) or snd0;""", """      VCSet:=(VCSet and not 8) or snd0;
      VCSet:=(VCSet and not 2) or anim0;     {4.1.56}""", s)
s = lit(f, """  var	f	: file;
        sp0,snd0 : byte;""", """  var	f	: file;
        sp0,snd0 : byte;
        anim0   : byte;""", s)
save(f, s)

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.55';", "Version = '4.1.56';", s)
save(f, s)

# 4.1.57: Alt-E decides by the pointer: in a foreign web the sweep point
# chooser (no longer by itself when a waypoint is set, Alt-W gone), in a
# foreign mine field the safe sweep ring in colour, elsewhere the escape
# points.  The chooser zooms (Tab, wheel) and shows the distance; the green
# sweep points of today's web are hidden while it runs.
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """procedure MouseMove;
procedure DrawWLine""", """procedure MouseMove;
function  WebAltE : boolean;    {4.1.57: Alt-E in a web or a mine field; No = escape points}
procedure DrawWLine""", s)
s = lit(f, """      WebPN        : int;
""", """      WebPN        : int;
      WebChoosing  : boolean;   { 4.1.57: the chooser runs - DrawMap leaves out the green points }
""", s)
s = lit(f, """          if ADDON.NU and (web and 1=1) and (when=turn) and (owner<>player) and (ratio2>=2*ratio1) and not NuWebImmune(owner) then""",
"""          if ADDON.NU and (web and 1=1) and (when=turn) and (owner<>player) and (ratio2>=2*ratio1) and not NuWebImmune(owner)
             and not WebChoosing then                                   {4.1.57}""", s)
# the chooser: zoom, distance, no green points
s = lit(f, """    repeat
      DrawMap(Yes);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(h^.x,h^.y,sx,sy);
      SetColor(Yellow);
      for j:=1 to WebPN do
        if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then PutPixel(x2,y2,Yellow);""", """    WebChoosing:=Yes;
    repeat
      DrawMap(Yes);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(h^.x,h^.y,sx,sy);
      SetColor(Yellow);
      for j:=1 to WebPN do
        if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then PutPixel(x2,y2,Yellow);""", s)
s = lit(f, """      m:='Web W'+NStr0(i)+' sweep point '+NStr0(k)+'/'+NStr0(WebPN)+': '+NStr0(WebPX[k])+','+
         NStr0(WebPY[k])+'  arrives T+'+NStr0(nt)+' (web R'+NStr0(rr)+' then)';
      Clear(0,454,479,479);
      SetColor(Yellow);    OutTextXY(2,458,m);
      SetColor(LightGray); OutTextXY(2,469,'<- -> choose  PgUp/PgDn 10  Enter take  Esc as before');
      kk:=ReadKey;
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=WebPN;
        $4D00,$5000 : if k<WebPN then inc(k) else k:=1;
        $4900       : begin dec(k,10); while k<1 do inc(k,WebPN) end;
        $5100       : begin inc(k,10); while k>WebPN do dec(k,WebPN) end;
      end;
    until (kk=13) or (kk=27);
    Clear(0,454,479,479);""", """      m:='Web W'+NStr0(i)+' '+NStr0(k)+'/'+NStr0(WebPN)+': '+NStr0(WebPX[k])+','+NStr0(WebPY[k])+
         '  '+NStr0(Round(Sqrt(Sqr(1.0*WebPX[k]-h^.x)+Sqr(1.0*WebPY[k]-h^.y))))+' ly  T+'+NStr0(nt)+'  web R'+NStr0(rr);
      Clear(0,454,479,479);
      SetColor(Yellow);    OutTextXY(2,458,m);
      SetColor(LightGray); OutTextXY(2,469,'<- -> PgUp/Dn choose  Tab/wheel zoom  Enter take  Esc');
      WheelZoom:=Yes;                   { the wheel zooms here too }
      kk:=ReadKey;
      WheelZoom:=No;
      if (kk=9) or (kk=$0F00) or (kk=$9400) or (kk=$FB00) or (kk=$FC00) then
        if Abs2Scr(WebPX[k],WebPY[k],x2,y2) then begin MouseX:=x2; MouseY:=y2 end;   { zoom around the chosen point }
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=WebPN;
        $4D00,$5000 : if k<WebPN then inc(k) else k:=1;
        $4900       : begin dec(k,10); while k<1 do inc(k,WebPN) end;
        $5100       : begin inc(k,10); while k>WebPN do dec(k,WebPN) end;
        9,$FB00     : if ratioN<NRatios then Zoom(1);
        $0F00,$FC00 : if ratioN>1 then Zoom(255);
        $9400       : Zoom(0);
      end;
    until (kk=13) or (kk=27);
    WebChoosing:=No;
    Clear(0,454,479,479);""", s)
# Alt-W goes, Alt-E decides
s = lit(f, """{ Alt-W on an own ship: choose a sweep point of the web near its waypoint }
procedure WebSweepKey;
  var n,w,tx,ty,i : int;
      hs : sptr;
  begin
    if (ltype<>LockS) or (turn<>today) or not RWMode or not ADDON.NU then Exit;
    n:=lock and LockLo;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    tx:=hs^.x+hs^.wx; ty:=hs^.y+hs^.wy;
    i:=WebNear(hs,w,tx,ty,400);
    if i=0 then
    begin
      Clear(0,454,479,479);
      SetColor(Yellow); OutTextXY(2,458,'Web sweep: no foreign web seen this turn');
      Exit;
    end;
    if WebChoose(hs,w,tx,ty,i) then
    begin
      hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
      if hs^.warp=0 then hs^.warp:=w;
      ChangeData(Sh,n);
    end;
    DrawMap(Yes);
    force:=n or LockS;
    ForceKey:=13;
  end;
""", """{ 4.1.57: the foreign mine field seen this
  turn whose circle holds px,py (webs=Yes: a web, No: normal mines), the one
  with the nearest centre; 0 = none }
function FieldAt (px,py:int; webs:boolean) : int;
  var i,best : int;
      d,bd   : double;
  begin
    best:=0; bd:=1e18;
    for i:=1 to NUM_MINES do
      with TTurn^.data^ do
        if mines[i]<>nil then
          with mines[i]^ do
            if (when=turn) and (owner<>player) and (units>0) and ((web and 1=1)=webs) then
            begin
              d:=Sqr(1.0*px-x)+Sqr(1.0*py-y);
              if (d<=units) and (d<bd) then begin bd:=d; best:=i end;
            end;
    FieldAt:=best;
  end;

{ 4.1.57: the ring around the mine field i on which ship h at warp w sweeps
  it without a hit: outside the circle, at most SweepRange ly from its edge -
  each point against the field of its own arrival turn, light cyan }
procedure MineSafeRing (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,x2,y2,n : int;
      u0,u : long;
      d2   : double;
  begin
    cx:=TTurn^.data^.mines[i]^.x; cy:=TTurn^.data^.mines[i]^.y;
    u0:=TTurn^.data^.mines[i]^.units;
    r:=Trunc(Sqrt(u0))+SweepRange+2;
    n:=0;
    SetViewPort(0,0,479,479,ClipOn);
    for px:=cx-r to cx+r do
      for py:=cy-r to cy+r do
      begin
        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        u:=u0; while (k>0) and (u>0) do begin u:=DecayMineUnits(u,No); dec(k) end;
        if u<=0 then Continue;
        d2:=Sqr(1.0*px-cx)+Sqr(1.0*py-cy);
        if (d2>u) and (Trunc(Sqrt(d2)-Sqrt(1.0*u))<=SweepRange) then
        begin
          inc(n);
          if Abs2Scr(px,py,x2,y2) then PutPixel(x2,y2,LightCyan);
        end;
      end;
    SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
    Clear(0,454,479,479);
    SetColor(LightCyan);
    OutTextXY(2,458,'Mines M'+NStr0(i)+': safe sweep ring (light blue), '+NStr0(SweepRange)+' ly');
    SetColor(LightGray);
    if (h^.weapons>0) and (h^.Wl>0) then OutTextXY(2,469,'outside the field, no hit; set the waypoint there')
    else OutTextXY(2,469,'this ship has no beams - it sweeps nothing');
  end;

{ 4.1.57: Alt-E on an own ship (selected, or measured from with Space while
  the pointer moves), by the pointer: in a foreign web the sweep point chooser, in foreign mines the safe sweep ring.  No = neither (or the
  escape point is set: Alt-E takes it back) - then the escape points come }
function WebAltE : boolean;
  var n,w,tx,ty,i,ox,oy : int;
      hs : sptr;
  procedure Say (const s1:string);
    begin
      Clear(0,454,479,479);
      SetColor(Yellow); OutTextXY(2,458,s1);
    end;
  begin
    WebAltE:=No;
    if (turn<>today) or not RWMode or not ADDON.NU then Exit;
    if ltype=LockS then n:=lock and LockLo                        { the ship selected }
    else if (distlock>0) and (distlock and LockHi=LockS) then n:=distlock and LockLo   { the ship of the distance line (Space) }
    else Exit;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    if IonFixed(n+10000,ox,oy) then Exit;
    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);
    if i>0 then
    begin
      WebAltE:=Yes;
      if not WebUsable(i) then begin Say('Web W'+NStr0(i)+': your race is not caught in it'); Exit end;
      if (hs^.weapons=0) or (hs^.Wl=0) then begin Say('Web sweep: this ship has no beams'); Exit end;
      if WebChoose(hs,w,tx,ty,i) then
      begin
        hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
        if hs^.warp=0 then hs^.warp:=w;
        ChangeData(Sh,n);
      end
      else if WebPN=0 then Say('Web W'+NStr0(i)+': no sweep point reachable at warp '+NStr0(w));
      DrawMap(Yes);
      force:=n or LockS;
      ForceKey:=13;
      Exit;
    end;
    i:=FieldAt(tx,ty,No);
    if i>0 then
    begin
      WebAltE:=Yes;
      MineSafeRing(hs,w,i);
    end;
  end;
""", s)
# setting a waypoint: no chooser by itself any more
s = lit(f, """    if lock or glx or gly=0 then
    begin
      MouseMove; mx:=mmx; my:=mmy;
      { 4.1.55: a free point next to a web's sweep points (a ship with beams):
        choose the exact point like the escape points }
      if ADDON.NU and (h^.weapons>0) and (h^.Wl>0) then
      begin
        wi:=WebNear(h,dlship.warp,mx,my,Max(3,3*ratio1 div ratio2));
        if wi>0 then if WebChoose(h,dlship.warp,mx,my,wi) then;
      end;
    end
    else if lock<>0 then begin mx:=lx; my:=ly; MouseMove end""", """    if lock or glx or gly=0 then begin MouseMove; mx:=mmx; my:=mmy end
    else if lock<>0 then begin mx:=lx; my:=ly; MouseMove end""", s)
s = lit(f, """procedure SetWayPoint;
  var   h       : sptr;
        wi      : int;          {4.1.55}
        dl      : single;""", """procedure SetWayPoint;
  var   h       : sptr;
        dl      : single;""", s)
s = lit(f, """
{~w}    $1100   : WebSweepKey;                                                {4.1.55}""", "", s)
save(f, s)

f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, """{~e}    $1200   : EscapeShip;          {4.1.29}""", """{~e}    $1200   : if not WebAltE then EscapeShip;   {4.1.29; 4.1.57: in a web/mine field by the pointer}""", s)
save(f, s)

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.56';", "Version = '4.1.57';", s)
save(f, s)

# 4.1.58: sweep points by the planets.nu host order (help.planets.nu,
# minefields-examples and host-order-commentary): sweep (22) before decay
# (23), movement (35) after; sweeping and mine hits refer to the pre-decay
# circle of their host run.  A ship arriving in host run k therefore must
# stay outside the circle of units(k-1) (else it hits on arrival) and stand
# less than 1 ly outside the circle of units(k) (it sweeps in run k+1).
# The course must not cross a foreign web either (ship 26 in NU-FED-L9
# turn 22 crossed W11 and was stopped).  Normal mines: the same, with the
# sweep range instead of 1 ly.
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """{ all sweep points of web i for ship h at warp w, each checked against the
  web of its own arrival turn; sorted by the angle around the web }
procedure WebPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b : int;
      u0,u : long;
      t : single;
  begin""", """{ 4.1.58: radius of a field of u0 units after j host runs (j decays) }
function FieldR (u0:long; j:int; web:boolean) : double;
  begin
    while (j>0) and (u0>0) do begin u0:=DecayMineUnits(u0,web); dec(j) end;
    if u0<0 then u0:=0;
    FieldR:=Sqrt(1.0*u0);
  end;

{ 4.1.58: point px,py where a ship arriving in host run k sweeps the field
  (units u0 now, centre cx,cy) without a hit: outside the circle of run k
  (pre-decay = units after k-1 decays), less than range ly outside the
  circle of run k+1 (units after k decays) }
function SweepSpot (cx,cy,px,py:int; u0:long; k:int; web:boolean; range:double) : boolean;
  var d,rk : double;
  begin
    d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
    rk:=FieldR(u0,k,web);
    SweepSpot:=(rk>0) and (d>FieldR(u0,k-1,web)) and (d-rk<range);
  end;

{ 4.1.58: the straight course of ship h at warp w to px,py touches a foreign
  web (each host run's stretch against that run's pre-decay circle) - the
  ship would be caught there; 0 = free, else the web }
function CourseWeb (h:sptr; w,px,py:int) : int;
  var i,j,k : int;
      tr,len,ux,uy,s0,s1,t,dx,dy,r : double;
  begin
    CourseWeb:=0;
    if (w<1) or (w>9) then w:=9;
    tr:=1.0*w*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    len:=Sqrt(Sqr(1.0*px-h^.x)+Sqr(1.0*py-h^.y));
    if len<0.001 then Exit;
    ux:=(px-h^.x)/len; uy:=(py-h^.y)/len;
    k:=WebTurns(h,w,px-h^.x,py-h^.y);
    for i:=1 to NUM_MINES do
      if WebUsable(i) then
        with TTurn^.data^.mines[i]^ do
          for j:=1 to k do
          begin
            s0:=(j-1)*tr; s1:=j*tr; if s1>len then s1:=len;
            t:=(x-h^.x)*ux+(y-h^.y)*uy;            { nearest point of the stretch }
            if t<s0 then t:=s0; if t>s1 then t:=s1;
            dx:=h^.x+t*ux-x; dy:=h^.y+t*uy-y;
            r:=FieldR(units,j-1,Yes);
            if (r>0) and (dx*dx+dy*dy<=r*r) then begin CourseWeb:=i; Exit end;
          end;
  end;

{ 4.1.58: the foreign web the ship stands in now (pre-decay circle), 0 = none }
function CourseWebStart (h:sptr) : int;
  var i : int;
  begin
    CourseWebStart:=0;
    for i:=1 to NUM_MINES do
      if WebUsable(i) then
        with TTurn^.data^.mines[i]^ do
          if Sqr(1.0*h^.x-x)+Sqr(1.0*h^.y-y)<=units then begin CourseWebStart:=i; Exit end;
  end;

{ all sweep points of web i for ship h at warp w, each checked against the
  web of its own arrival turn (4.1.58: by the host order, and only with a
  free course); sorted by the angle around the web }
var   WebPBlocked : int;     { 4.1.58: points left out for the course }

procedure WebPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b : int;
      u0,u : long;
      t : single;
  begin
    WebPBlocked:=0;""", s)
s = lit(f, """        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        u:=WebUnitsAfter(u0,k);
        if not OnWebRing(cx,cy,px,py,u) then Continue;
        inc(WebPN);""", """        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        if not SweepSpot(cx,cy,px,py,u0,k,Yes,1.0) then Continue;      {4.1.58}
        if CourseWeb(h,w,px,py)<>0 then begin inc(WebPBlocked); Continue end;
        inc(WebPN);""", s)
# message when nothing is left - shown after the map is drawn again
s = lit(f, """      if WebChoose(hs,w,tx,ty,i) then
      begin
        hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
        if hs^.warp=0 then hs^.warp:=w;
        ChangeData(Sh,n);
      end
      else if WebPN=0 then Say('Web W'+NStr0(i)+': no sweep point reachable at warp '+NStr0(w));
      DrawMap(Yes);
      force:=n or LockS;
      ForceKey:=13;
      Exit;""", """      if WebChoose(hs,w,tx,ty,i) then
      begin
        hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
        if hs^.warp=0 then hs^.warp:=w;
        ChangeData(Sh,n);
        DrawMap(Yes);
        force:=n or LockS;
        ForceKey:=13;
      end
      else begin
        DrawMap(Yes);
        if WebPN=0 then                                                 {4.1.58}
          if CourseWebStart(hs)>0 then Say('Ship in web W'+NStr0(CourseWebStart(hs))+': sweeps it here; moving hits')
          else if WebPBlocked>0 then Say('Web W'+NStr0(i)+': each course crosses a web (warp '+NStr0(w)+')')
          else Say('Web W'+NStr0(i)+': no sweep point at warp '+NStr0(w));
      end;
      Exit;""", s)
# the chooser line: both radii
s = lit(f, """      rr:=Trunc(Sqrt(1.0*WebUnitsAfter(TTurn^.data^.mines[i]^.units,nt)));""",
"""      rr:=Round(FieldR(TTurn^.data^.mines[i]^.units,nt,Yes));""", s)
# normal mines: the same rule
s = lit(f, """        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        u:=u0; while (k>0) and (u>0) do begin u:=DecayMineUnits(u,No); dec(k) end;
        if u<=0 then Continue;
        d2:=Sqr(1.0*px-cx)+Sqr(1.0*py-cy);
        if (d2>u) and (Trunc(Sqrt(d2)-Sqrt(1.0*u))<=SweepRange) then""", """        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        if SweepSpot(cx,cy,px,py,u0,k,No,SweepRange) then           {4.1.58: host order}""", s)
save(f, s)

# 4.1.58 (cont.): the chooser text in the info field, coordinates and the
# distance box follow the chosen point; the sweep rule and the course check
# for normal mines too; light cyan where two fields are swept at once; in
# the distance mode a hint "Alt-E: sweep" when the pointer is in a field.
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, r"""{ 4.1.58: radius of a field of u0 units after j host runs (j decays) }
function FieldR (u0:long; j:int; web:boolean) : double;
  begin
    while (j>0) and (u0>0) do begin u0:=DecayMineUnits(u0,web); dec(j) end;
    if u0<0 then u0:=0;
    FieldR:=Sqrt(1.0*u0);
  end;

{ 4.1.58: point px,py where a ship arriving in host run k sweeps the field
  (units u0 now, centre cx,cy) without a hit: outside the circle of run k
  (pre-decay = units after k-1 decays), less than range ly outside the
  circle of run k+1 (units after k decays) }
function SweepSpot (cx,cy,px,py:int; u0:long; k:int; web:boolean; range:double) : boolean;
  var d,rk : double;
  begin
    d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
    rk:=FieldR(u0,k,web);
    SweepSpot:=(rk>0) and (d>FieldR(u0,k-1,web)) and (d-rk<range);
  end;

{ 4.1.58: the straight course of ship h at warp w to px,py touches a foreign
  web (each host run's stretch against that run's pre-decay circle) - the
  ship would be caught there; 0 = free, else the web }
function CourseWeb (h:sptr; w,px,py:int) : int;
  var i,j,k : int;
      tr,len,ux,uy,s0,s1,t,dx,dy,r : double;
  begin
    CourseWeb:=0;
    if (w<1) or (w>9) then w:=9;
    tr:=1.0*w*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    len:=Sqrt(Sqr(1.0*px-h^.x)+Sqr(1.0*py-h^.y));
    if len<0.001 then Exit;
    ux:=(px-h^.x)/len; uy:=(py-h^.y)/len;
    k:=WebTurns(h,w,px-h^.x,py-h^.y);
    for i:=1 to NUM_MINES do
      if WebUsable(i) then
        with TTurn^.data^.mines[i]^ do
          for j:=1 to k do
          begin
            s0:=(j-1)*tr; s1:=j*tr; if s1>len then s1:=len;
            t:=(x-h^.x)*ux+(y-h^.y)*uy;            { nearest point of the stretch }
            if t<s0 then t:=s0; if t>s1 then t:=s1;
            dx:=h^.x+t*ux-x; dy:=h^.y+t*uy-y;
            r:=FieldR(units,j-1,Yes);
            if (r>0) and (dx*dx+dy*dy<=r*r) then begin CourseWeb:=i; Exit end;
          end;
  end;

{ 4.1.58: the foreign web the ship stands in now (pre-decay circle), 0 = none }
function CourseWebStart (h:sptr) : int;
  var i : int;
  begin
    CourseWebStart:=0;
    for i:=1 to NUM_MINES do
      if WebUsable(i) then
        with TTurn^.data^.mines[i]^ do
          if Sqr(1.0*h^.x-x)+Sqr(1.0*h^.y-y)<=units then begin CourseWebStart:=i; Exit end;
  end;

{ all sweep points of web i for ship h at warp w, each checked against the
  web of its own arrival turn (4.1.58: by the host order, and only with a
  free course); sorted by the angle around the web }
var   WebPBlocked : int;     { 4.1.58: points left out for the course }

procedure WebPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b : int;
      u0,u : long;
      t : single;
  begin
    WebPBlocked:=0;
    WebPN:=0;
    cx:=TTurn^.data^.mines[i]^.x;
    cy:=TTurn^.data^.mines[i]^.y;
    u0:=TTurn^.data^.mines[i]^.units;
    r:=Trunc(Sqrt(u0))+2;
    for px:=cx-r to cx+r do
      for py:=cy-r to cy+r do
      begin
        if WebPN>=4000 then Break;
        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        if not SweepSpot(cx,cy,px,py,u0,k,Yes,1.0) then Continue;      {4.1.58}
        if CourseWeb(h,w,px,py)<>0 then begin inc(WebPBlocked); Continue end;
        inc(WebPN);
        WebPX[WebPN]:=px; WebPY[WebPN]:=py;
        WebPA[WebPN]:=EscAngle(px-cx,py-cy);
      end;
    for a:=2 to WebPN do                      { by the angle }
    begin
      b:=a;
      while (b>1) and (WebPA[b-1]>WebPA[b]) do
      begin
        t:=WebPA[b]; WebPA[b]:=WebPA[b-1]; WebPA[b-1]:=t;
        k:=WebPX[b]; WebPX[b]:=WebPX[b-1]; WebPX[b-1]:=k;
        k:=WebPY[b]; WebPY[b]:=WebPY[b-1]; WebPY[b-1]:=k;
        dec(b);
      end;
    end;
  end;

{ the chooser, like the escape points (Alt-E): all sweep points of the web
  near tx,ty yellow, the chosen one white with the course; arrows choose,
  PgUp/PgDn ten at a time, Enter takes it (tx,ty = that point), Esc keeps
  tx,ty as it was.  Result Yes = a point was taken }
function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var k,j,sx,sy,x2,y2,cx,cy,nt,rr : int;
      d,bd : long;
      kk : word;
      m  : string[79];
  begin
    WebChoose:=No;
    if (i=0) or not WebUsable(i) then Exit;
    if (w<1) or (w>9) then w:=9;
    WebPoints(h,w,i);
    if WebPN=0 then Exit;
    cx:=TTurn^.data^.mines[i]^.x; cy:=TTurn^.data^.mines[i]^.y;
    k:=1; bd:=MaxLongint;
    for j:=1 to WebPN do
    begin
      d:=long(WebPX[j]-tx)*(WebPX[j]-tx)+long(WebPY[j]-ty)*(WebPY[j]-ty);
      if d<bd then begin bd:=d; k:=j end;
    end;
    WebChoosing:=Yes;
    repeat
      DrawMap(Yes);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(h^.x,h^.y,sx,sy);
      SetColor(Yellow);
      for j:=1 to WebPN do
        if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then PutPixel(x2,y2,Yellow);
      Abs2Scr(WebPX[k],WebPY[k],x2,y2);
      SetColor(White);
      SetLineStyle(DottedLn,0,NormWidth);
      Line(sx,sy,x2,y2);
      SetLineStyle(SolidLn,0,NormWidth);
      Circle(x2,y2,4);
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      nt:=WebTurns(h,w,WebPX[k]-h^.x,WebPY[k]-h^.y);
      rr:=Round(FieldR(TTurn^.data^.mines[i]^.units,nt,Yes));
      m:='Web W'+NStr0(i)+' '+NStr0(k)+'/'+NStr0(WebPN)+': '+NStr0(WebPX[k])+','+NStr0(WebPY[k])+
         '  '+NStr0(Round(Sqrt(Sqr(1.0*WebPX[k]-h^.x)+Sqr(1.0*WebPY[k]-h^.y))))+' ly  T+'+NStr0(nt)+'  web R'+NStr0(rr);
      Clear(0,454,479,479);
      SetColor(Yellow);    OutTextXY(2,458,m);
      SetColor(LightGray); OutTextXY(2,469,'<- -> PgUp/Dn choose  Tab/wheel zoom  Enter take  Esc');
      WheelZoom:=Yes;                   { the wheel zooms here too }
      kk:=ReadKey;
      WheelZoom:=No;
      if (kk=9) or (kk=$0F00) or (kk=$9400) or (kk=$FB00) or (kk=$FC00) then
        if Abs2Scr(WebPX[k],WebPY[k],x2,y2) then begin MouseX:=x2; MouseY:=y2 end;   { zoom around the chosen point }
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=WebPN;
        $4D00,$5000 : if k<WebPN then inc(k) else k:=1;
        $4900       : begin dec(k,10); while k<1 do inc(k,WebPN) end;
        $5100       : begin inc(k,10); while k>WebPN do dec(k,WebPN) end;
        9,$FB00     : if ratioN<NRatios then Zoom(1);
        $0F00,$FC00 : if ratioN>1 then Zoom(255);
        $9400       : Zoom(0);
      end;
    until (kk=13) or (kk=27);
    WebChoosing:=No;
    Clear(0,454,479,479);
    if kk=13 then
    begin
      tx:=WebPX[k]; ty:=WebPY[k];
      WebChoose:=Yes;
    end;
  end;

{ 4.1.57: the foreign mine field seen this
  turn whose circle holds px,py (webs=Yes: a web, No: normal mines), the one
  with the nearest centre; 0 = none }
function FieldAt (px,py:int; webs:boolean) : int;
  var i,best : int;
      d,bd   : double;
  begin
    best:=0; bd:=1e18;
    for i:=1 to NUM_MINES do
      with TTurn^.data^ do
        if mines[i]<>nil then
          with mines[i]^ do
            if (when=turn) and (owner<>player) and (units>0) and ((web and 1=1)=webs) then
            begin
              d:=Sqr(1.0*px-x)+Sqr(1.0*py-y);
              if (d<=units) and (d<bd) then begin bd:=d; best:=i end;
            end;
    FieldAt:=best;
  end;

{ 4.1.57: the ring around the mine field i on which ship h at warp w sweeps
  it without a hit: outside the circle, at most SweepRange ly from its edge -
  each point against the field of its own arrival turn, light cyan }
procedure MineSafeRing (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,x2,y2,n : int;
      u0,u : long;
      d2   : double;
  begin
    cx:=TTurn^.data^.mines[i]^.x; cy:=TTurn^.data^.mines[i]^.y;
    u0:=TTurn^.data^.mines[i]^.units;
    r:=Trunc(Sqrt(u0))+SweepRange+2;
    n:=0;
    SetViewPort(0,0,479,479,ClipOn);
    for px:=cx-r to cx+r do
      for py:=cy-r to cy+r do
      begin
        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        if SweepSpot(cx,cy,px,py,u0,k,No,SweepRange) then           {4.1.58: host order}
        begin
          inc(n);
          if Abs2Scr(px,py,x2,y2) then PutPixel(x2,y2,LightCyan);
        end;
      end;
    SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
    Clear(0,454,479,479);
    SetColor(LightCyan);
    OutTextXY(2,458,'Mines M'+NStr0(i)+': safe sweep ring (light blue), '+NStr0(SweepRange)+' ly');
    SetColor(LightGray);
    if (h^.weapons>0) and (h^.Wl>0) then OutTextXY(2,469,'outside the field, no hit; set the waypoint there')
    else OutTextXY(2,469,'this ship has no beams - it sweeps nothing');
  end;

{ 4.1.57: Alt-E on an own ship (selected, or measured from with Space while
  the pointer moves), by the pointer: in a foreign web the sweep point chooser, in foreign mines the safe sweep ring.  No = neither (or the
  escape point is set: Alt-E takes it back) - then the escape points come }
function WebAltE : boolean;
  var n,w,tx,ty,i,ox,oy : int;
      hs : sptr;
  procedure Say (const s1:string);
    begin
      Clear(0,454,479,479);
      SetColor(Yellow); OutTextXY(2,458,s1);
    end;
  begin
    WebAltE:=No;
    if (turn<>today) or not RWMode or not ADDON.NU then Exit;
    if ltype=LockS then n:=lock and LockLo                        { the ship selected }
    else if (distlock>0) and (distlock and LockHi=LockS) then n:=distlock and LockLo   { the ship of the distance line (Space) }
    else Exit;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    if IonFixed(n+10000,ox,oy) then Exit;
    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);
    if i>0 then
    begin
      WebAltE:=Yes;
      if not WebUsable(i) then begin Say('Web W'+NStr0(i)+': your race is not caught in it'); Exit end;
      if (hs^.weapons=0) or (hs^.Wl=0) then begin Say('Web sweep: this ship has no beams'); Exit end;
      if WebChoose(hs,w,tx,ty,i) then
      begin
        hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
        if hs^.warp=0 then hs^.warp:=w;
        ChangeData(Sh,n);
        DrawMap(Yes);
        force:=n or LockS;
        ForceKey:=13;
      end
      else begin
        DrawMap(Yes);
        if WebPN=0 then                                                 {4.1.58}
          if CourseWebStart(hs)>0 then Say('Ship in web W'+NStr0(CourseWebStart(hs))+': sweeps it here; moving hits')
          else if WebPBlocked>0 then Say('Web W'+NStr0(i)+': each course crosses a web (warp '+NStr0(w)+')')
          else Say('Web W'+NStr0(i)+': no sweep point at warp '+NStr0(w));
      end;
      Exit;
    end;
    i:=FieldAt(tx,ty,No);
    if i>0 then
    begin
      WebAltE:=Yes;
      MineSafeRing(hs,w,i);
    end;
  end;

""", r"""{ 4.1.58: radius of a field of u0 units after j host runs (j decays) }
function FieldR (u0:long; j:int; web:boolean) : double;
  begin
    while (j>0) and (u0>0) do begin u0:=DecayMineUnits(u0,web); dec(j) end;
    if u0<0 then u0:=0;
    FieldR:=Sqrt(1.0*u0);
  end;

{ 4.1.58: point px,py where a ship arriving in host run k sweeps the field
  (units u0 now, centre cx,cy) without a hit: outside the circle of run k
  (pre-decay = units after k-1 decays), less than range ly outside the
  circle of run k+1 (units after k decays) }
function SweepSpot (cx,cy,px,py:int; u0:long; k:int; web:boolean; range:double) : boolean;
  var d,rk : double;
  begin
    d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
    rk:=FieldR(u0,k,web);
    SweepSpot:=(rk>0) and (d>FieldR(u0,k-1,web)) and (d-rk<range);
  end;

{ 4.1.58: a foreign mine field seen this turn (a web only where the race is
  caught in webs) }
function FieldFoe (i:int) : boolean;
  begin
    FieldFoe:=No;
    if (i<1) or (i>NUM_MINES) then Exit;
    with TTurn^.data^ do
      if mines[i]<>nil then
        with mines[i]^ do
          if (when=turn) and (owner<>player) and (units>0) then
            if web and 1=1 then FieldFoe:=not NuWebImmune(owner)
            else FieldFoe:=Yes;
  end;

function FieldIsWeb (i:int) : boolean;
  begin
    FieldIsWeb:=(TTurn^.data^.mines[i]^.web and 1=1);
  end;

{ the distance outside the field from which it is swept: web 1 ly (the
  square of the ship touches the circle), mines the sweep range }
function FieldRange (i:int) : double;
  begin
    if FieldIsWeb(i) then FieldRange:=1.0 else FieldRange:=SweepRange;
  end;

function FieldName (i:int) : string;
  begin
    if FieldIsWeb(i) then FieldName:='W'+NStr0(i) else FieldName:='M'+NStr0(i);
  end;

{ 4.1.58: the straight course of ship h at warp w to px,py touches a foreign
  mine field (each host run's stretch against that run's pre-decay circle):
  a web would stop the ship, mines may hit it; 0 = free, else the field }
function CourseField (h:sptr; w,px,py:int) : int;
  var i,j,k : int;
      tr,len,ux,uy,s0,s1,t,dx,dy,r : double;
  begin
    CourseField:=0;
    if (w<1) or (w>9) then w:=9;
    tr:=1.0*w*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    len:=Sqrt(Sqr(1.0*px-h^.x)+Sqr(1.0*py-h^.y));
    if len<0.001 then Exit;
    ux:=(px-h^.x)/len; uy:=(py-h^.y)/len;
    k:=WebTurns(h,w,px-h^.x,py-h^.y);
    for i:=1 to NUM_MINES do
      if FieldFoe(i) then
        with TTurn^.data^.mines[i]^ do
          for j:=1 to k do
          begin
            s0:=(j-1)*tr; s1:=j*tr; if s1>len then s1:=len;
            t:=(x-h^.x)*ux+(y-h^.y)*uy;            { nearest point of the stretch }
            if t<s0 then t:=s0; if t>s1 then t:=s1;
            dx:=h^.x+t*ux-x; dy:=h^.y+t*uy-y;
            r:=FieldR(units,j-1,web and 1=1);
            if (r>0) and (dx*dx+dy*dy<=r*r) then begin CourseField:=i; Exit end;
          end;
  end;

{ 4.1.58: the foreign field the ship stands in now, 0 = none }
function StartField (h:sptr) : int;
  var i : int;
  begin
    StartField:=0;
    for i:=1 to NUM_MINES do
      if FieldFoe(i) then
        with TTurn^.data^.mines[i]^ do
          if Sqr(1.0*h^.x-x)+Sqr(1.0*h^.y-y)<=units then begin StartField:=i; Exit end;
  end;

{ 4.1.58: another foreign field swept from px,py at the same time (arrival
  in host run k), 0 = none }
function AlsoSwept (i,px,py,k:int) : int;
  var j : int;
  begin
    AlsoSwept:=0;
    for j:=1 to NUM_MINES do
      if (j<>i) and FieldFoe(j) then
        with TTurn^.data^.mines[j]^ do
          if SweepSpot(x,y,px,py,units,k,web and 1=1,FieldRange(j)) then begin AlsoSwept:=j; Exit end;
  end;

{ all sweep points of field i (web or mines) for ship h at warp w, each
  checked against the field of its own arrival turn (by the host order) and
  only with a course outside every foreign field; sorted by the angle }
var   WebPBlocked : int;                        { points left out for the course }
      WebPO       : array [1..4000] of int;     { the second field swept there }

procedure FieldPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b : int;
      u0 : long;
      rg : double;
      wb : boolean;
      t : single;
  begin
    WebPBlocked:=0;
    WebPN:=0;
    cx:=TTurn^.data^.mines[i]^.x;
    cy:=TTurn^.data^.mines[i]^.y;
    u0:=TTurn^.data^.mines[i]^.units;
    wb:=FieldIsWeb(i); rg:=FieldRange(i);
    r:=Trunc(Sqrt(u0))+Trunc(rg)+2;
    for px:=cx-r to cx+r do
      for py:=cy-r to cy+r do
      begin
        if WebPN>=4000 then Break;
        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        if not SweepSpot(cx,cy,px,py,u0,k,wb,rg) then Continue;
        if CourseField(h,w,px,py)<>0 then begin inc(WebPBlocked); Continue end;
        inc(WebPN);
        WebPX[WebPN]:=px; WebPY[WebPN]:=py;
        WebPA[WebPN]:=EscAngle(px-cx,py-cy);
        WebPO[WebPN]:=AlsoSwept(i,px,py,k);
      end;
    for a:=2 to WebPN do                      { by the angle }
    begin
      b:=a;
      while (b>1) and (WebPA[b-1]>WebPA[b]) do
      begin
        t:=WebPA[b]; WebPA[b]:=WebPA[b-1]; WebPA[b-1]:=t;
        k:=WebPX[b]; WebPX[b]:=WebPX[b-1]; WebPX[b-1]:=k;
        k:=WebPY[b]; WebPY[b]:=WebPY[b-1]; WebPY[b-1]:=k;
        k:=WebPO[b]; WebPO[b]:=WebPO[b-1]; WebPO[b-1]:=k;
        dec(b);
      end;
    end;
  end;

{ 4.1.58: text in the info field on the right (where the ship data stand),
  one line after the other from the top; words wrap at its width }
var   PanY : int;

procedure PanClear;
  begin
    Clear(MX0-8,72,639,dll-3);
    PanY:=76;
  end;

procedure PanLine (c:byte; const s:string);
  var t,w : string;
      p   : int;
  begin
    t:=s;
    repeat
      if Length(t)<=19 then begin w:=t; t:='' end
      else begin
        p:=20; while (p>1) and (t[p]<>' ') do dec(p);
        if p<=1 then p:=20;
        w:=Copy(t,1,p-1); t:=Copy(t,p+1,255);
      end;
      if PanY+8<dll-3 then begin SetColor(c); OutTextXY(MX0-8,PanY,w) end;
      inc(PanY,10);
    until t='';
  end;

{ the coordinates at the top right, as for the pointer }
procedure PanCoord (x,y:int);
  var sx,sy : string[4];
  begin
    Str(x:4,sx); Str(y:4,sy);
    SetColor(LightGray);
    Clear(MX0-13,0,MX0-13+10*8-1,7);
    OutTextXY(MX0-8,0,sx+','+sy);
  end;

{ the chooser, like the escape points (Alt-E): all sweep points of the web
  near tx,ty yellow (light cyan: a second field is swept there too), the
  chosen one white with the course; arrows choose, PgUp/PgDn ten at a time,
  Tab/wheel zoom, Enter takes it (tx,ty = that point), Esc keeps tx,ty as it
  was.  Result Yes = a point was taken }
function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var k,j,sx,sy,x2,y2,nt,rr,n2 : int;
      d,bd : long;
      kk : word;
  begin
    WebChoose:=No;
    if (i=0) or not FieldFoe(i) then Exit;
    if (w<1) or (w>9) then w:=9;
    FieldPoints(h,w,i);
    if WebPN=0 then Exit;
    k:=1; bd:=MaxLongint; n2:=0;
    for j:=1 to WebPN do
    begin
      d:=long(WebPX[j]-tx)*(WebPX[j]-tx)+long(WebPY[j]-ty)*(WebPY[j]-ty);
      if d<bd then begin bd:=d; k:=j end;
      if WebPO[j]>0 then inc(n2);
    end;
    WebChoosing:=Yes;
    repeat
      DrawMap(Yes);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(h^.x,h^.y,sx,sy);
      for j:=1 to WebPN do
        if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then PutPixel(x2,y2,IIF(WebPO[j]>0,LightCyan,Yellow));
      Abs2Scr(WebPX[k],WebPY[k],x2,y2);
      SetColor(White);
      if distlock=0 then                    { else the distance line shows the course }
      begin
        SetLineStyle(DottedLn,0,NormWidth);
        Line(sx,sy,x2,y2);
        SetLineStyle(SolidLn,0,NormWidth);
      end;
      Circle(x2,y2,4);
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      if distlock<>0 then LockDistTarget(WebPX[k],WebPY[k]);   { distance, time and fuel }
      PanCoord(WebPX[k],WebPY[k]);
      nt:=WebTurns(h,w,WebPX[k]-h^.x,WebPY[k]-h^.y);
      rr:=Round(FieldR(TTurn^.data^.mines[i]^.units,nt,Yes));
      PanClear;
      PanLine(Yellow,'Sweep web '+FieldName(i));
      PanLine(LightGray,'point '+NStr0(k)+' of '+NStr0(WebPN));
      PanLine(White,NStr0(WebPX[k])+','+NStr0(WebPY[k]));
      PanLine(LightGray,NStr0(Round(Sqrt(Sqr(1.0*WebPX[k]-h^.x)+Sqr(1.0*WebPY[k]-h^.y))))+' ly, arrives T+'+NStr0(nt));
      PanLine(LightGray,'web radius then '+NStr0(rr));
      if WebPO[k]>0 then PanLine(LightCyan,'also sweeps '+FieldName(WebPO[k]));
      inc(PanY,6);
      PanLine(Yellow,'yellow: '+FieldName(i)+' only');
      if n2>0 then PanLine(LightCyan,'cyan: 2 fields ('+NStr0(n2)+')');
      if WebPBlocked>0 then PanLine(DarkGray,NStr0(WebPBlocked)+' left out: course through a field');
      inc(PanY,6);
      PanLine(LightGray,'<- -> choose');
      PanLine(LightGray,'PgUp/PgDn: 10');
      PanLine(LightGray,'Tab, wheel: zoom');
      PanLine(LightGray,'Enter: take');
      PanLine(LightGray,'Esc: back');
      WheelZoom:=Yes;                   { the wheel zooms here too }
      kk:=ReadKey;
      WheelZoom:=No;
      if (kk=9) or (kk=$0F00) or (kk=$9400) or (kk=$FB00) or (kk=$FC00) then
        if Abs2Scr(WebPX[k],WebPY[k],x2,y2) then begin MouseX:=x2; MouseY:=y2 end;   { zoom around the chosen point }
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=WebPN;
        $4D00,$5000 : if k<WebPN then inc(k) else k:=1;
        $4900       : begin dec(k,10); while k<1 do inc(k,WebPN) end;
        $5100       : begin inc(k,10); while k>WebPN do dec(k,WebPN) end;
        9,$FB00     : if ratioN<NRatios then Zoom(1);
        $0F00,$FC00 : if ratioN>1 then Zoom(255);
        $9400       : Zoom(0);
      end;
    until (kk=13) or (kk=27);
    WebChoosing:=No;
    PanClear;
    if kk=13 then
    begin
      tx:=WebPX[k]; ty:=WebPY[k];
      WebChoose:=Yes;
    end;
  end;

{ 4.1.57: the foreign mine field seen this
  turn whose circle holds px,py (webs=Yes: a web, No: normal mines), the one
  with the nearest centre; 0 = none }
function FieldAt (px,py:int; webs:boolean) : int;
  var i,best : int;
      d,bd   : double;
  begin
    best:=0; bd:=1e18;
    for i:=1 to NUM_MINES do
      with TTurn^.data^ do
        if mines[i]<>nil then
          with mines[i]^ do
            if (when=turn) and (owner<>player) and (units>0) and ((web and 1=1)=webs) then
            begin
              d:=Sqr(1.0*px-x)+Sqr(1.0*py-y);
              if (d<=units) and (d<bd) then begin bd:=d; best:=i end;
            end;
    FieldAt:=best;
  end;

{ 4.1.57: the ring around the mine field i on which ship h at warp w sweeps
  it without a hit (4.1.58: by the host order, course outside every foreign
  field): light blue, light cyan where a second field is swept too }
procedure MineSafeRing (h:sptr; w,i:int);
  var j,x2,y2,n2 : int;
  begin
    FieldPoints(h,w,i);
    n2:=0;
    SetViewPort(0,0,479,479,ClipOn);
    for j:=1 to WebPN do
    begin
      if WebPO[j]>0 then inc(n2);
      if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then PutPixel(x2,y2,IIF(WebPO[j]>0,LightCyan,LightBlue));
    end;
    SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
    PanClear;
    PanLine(LightBlue,'Mines '+FieldName(i)+': safe sweep ring');
    PanLine(LightGray,NStr0(WebPN)+' points, outside the field, up to '+NStr0(SweepRange)+' ly from its edge on arrival');
    if n2>0 then PanLine(LightCyan,'light cyan: sweeps a 2nd field too ('+NStr0(n2)+')');
    if WebPBlocked>0 then PanLine(DarkGray,NStr0(WebPBlocked)+' left out: course through a field');
    if StartField(h)>0 then PanLine(LightRed,'the ship stands in '+FieldName(StartField(h)));
    if (h^.weapons=0) or (h^.Wl=0) then PanLine(LightRed,'this ship has no beams - it sweeps nothing')
    else PanLine(LightGray,'set the waypoint on a point');
  end;

{ 4.1.57: Alt-E on an own ship (selected, or measured from with Space while
  the pointer moves), by the pointer: in a foreign web the sweep point chooser,
  in foreign mines the safe sweep ring.  No = neither (or the escape point is
  set: Alt-E takes it back) - then the escape points come }
function WebAltE : boolean;
  var n,w,tx,ty,i,ox,oy : int;
      hs : sptr;
  procedure Say (c:byte; const s1:string);
    begin
      PanClear;
      PanLine(c,s1);
    end;
  begin
    WebAltE:=No;
    if (turn<>today) or not RWMode or not ADDON.NU then Exit;
    if ltype=LockS then n:=lock and LockLo                        { the ship selected }
    else if (distlock>0) and (distlock and LockHi=LockS) then n:=distlock and LockLo   { the ship of the distance line (Space) }
    else Exit;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    if IonFixed(n+10000,ox,oy) then Exit;
    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);
    if i>0 then
    begin
      WebAltE:=Yes;
      if not FieldFoe(i) then begin Say(Yellow,'Web '+FieldName(i)+': your race is not caught in it'); Exit end;
      if (hs^.weapons=0) or (hs^.Wl=0) then begin Say(LightRed,'Web sweep: this ship has no beams'); Exit end;
      if WebChoose(hs,w,tx,ty,i) then
      begin
        hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
        if hs^.warp=0 then hs^.warp:=w;
        ChangeData(Sh,n);
        DrawMap(Yes);
        force:=n or LockS;
        ForceKey:=13;
      end
      else begin
        DrawMap(Yes);
        if WebPN=0 then
          if StartField(hs)>0 then Say(Yellow,'The ship stands in '+FieldName(StartField(hs))+' (it sweeps it from there); every course out may hit')
          else if WebPBlocked>0 then Say(Yellow,'Web '+FieldName(i)+': every sweep point needs a course through a mine field (warp '+NStr0(w)+')')
          else Say(Yellow,'Web '+FieldName(i)+': no sweep point at warp '+NStr0(w)+' - it shrinks too fast');
      end;
      Exit;
    end;
    i:=FieldAt(tx,ty,No);
    if i>0 then
    begin
      WebAltE:=Yes;
      MineSafeRing(hs,w,i);
    end;
  end;

""", s)
s = lit(f, """      OutTextXY(MX0,370,'Distance = '+s);
      OutTextXY(MX0,380,'Warp  Time  Fuel');
      SetLineStyle(SolidLn,0,NormWidth);
      Line(MX0,388,623,388);
      with dlship do
""", """      OutTextXY(MX0,370,'Distance = '+s);
      OutTextXY(MX0,380,'Warp  Time  Fuel');
      SetLineStyle(SolidLn,0,NormWidth);
      Line(MX0,388,623,388);
      if ADDON.NU and (turn=today) and RWMode and (distlock>0) and (distlock and LockHi=LockS) and not WebChoosing then
        if TTurn^.data^.ship[distlock and LockLo]<>nil then
          if TTurn^.data^.ship[distlock and LockLo]^.owner=player then
          begin                                                     {4.1.58: the sweep hint}
            i:=FieldAt(xx,yy,Yes); if i=0 then i:=FieldAt(xx,yy,No);
            if i>0 then begin SetColor(Yellow); OutTextXY(MX0,362,'Alt-E: sweep '+FieldName(i)); SetColor(LightGray) end;
          end;
      with dlship do
""", s)
save(f, s)

# 4.1.58 (cont. 2): red points 1 ly inside a web when there is none outside;
# only say what goes wrong (no sweeping, units left); normal mines get the
# chooser too (points dark gray, kept while zooming)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, r"""{ 4.1.58: radius of a field of u0 units after j host runs (j decays) }
function FieldR (u0:long; j:int; web:boolean) : double;
  begin
    while (j>0) and (u0>0) do begin u0:=DecayMineUnits(u0,web); dec(j) end;
    if u0<0 then u0:=0;
    FieldR:=Sqrt(1.0*u0);
  end;

{ 4.1.58: point px,py where a ship arriving in host run k sweeps the field
  (units u0 now, centre cx,cy) without a hit: outside the circle of run k
  (pre-decay = units after k-1 decays), less than range ly outside the
  circle of run k+1 (units after k decays) }
function SweepSpot (cx,cy,px,py:int; u0:long; k:int; web:boolean; range:double) : boolean;
  var d,rk : double;
  begin
    d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
    rk:=FieldR(u0,k,web);
    SweepSpot:=(rk>0) and (d>FieldR(u0,k-1,web)) and (d-rk<range);
  end;

{ 4.1.58: a foreign mine field seen this turn (a web only where the race is
  caught in webs) }
function FieldFoe (i:int) : boolean;
  begin
    FieldFoe:=No;
    if (i<1) or (i>NUM_MINES) then Exit;
    with TTurn^.data^ do
      if mines[i]<>nil then
        with mines[i]^ do
          if (when=turn) and (owner<>player) and (units>0) then
            if web and 1=1 then FieldFoe:=not NuWebImmune(owner)
            else FieldFoe:=Yes;
  end;

function FieldIsWeb (i:int) : boolean;
  begin
    FieldIsWeb:=(TTurn^.data^.mines[i]^.web and 1=1);
  end;

{ the distance outside the field from which it is swept: web 1 ly (the
  square of the ship touches the circle), mines the sweep range }
function FieldRange (i:int) : double;
  begin
    if FieldIsWeb(i) then FieldRange:=1.0 else FieldRange:=SweepRange;
  end;

function FieldName (i:int) : string;
  begin
    if FieldIsWeb(i) then FieldName:='W'+NStr0(i) else FieldName:='M'+NStr0(i);
  end;

{ 4.1.58: the straight course of ship h at warp w to px,py touches a foreign
  mine field (each host run's stretch against that run's pre-decay circle):
  a web would stop the ship, mines may hit it; 0 = free, else the field }
function CourseField (h:sptr; w,px,py:int) : int;
  var i,j,k : int;
      tr,len,ux,uy,s0,s1,t,dx,dy,r : double;
  begin
    CourseField:=0;
    if (w<1) or (w>9) then w:=9;
    tr:=1.0*w*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    len:=Sqrt(Sqr(1.0*px-h^.x)+Sqr(1.0*py-h^.y));
    if len<0.001 then Exit;
    ux:=(px-h^.x)/len; uy:=(py-h^.y)/len;
    k:=WebTurns(h,w,px-h^.x,py-h^.y);
    for i:=1 to NUM_MINES do
      if FieldFoe(i) then
        with TTurn^.data^.mines[i]^ do
          for j:=1 to k do
          begin
            s0:=(j-1)*tr; s1:=j*tr; if s1>len then s1:=len;
            t:=(x-h^.x)*ux+(y-h^.y)*uy;            { nearest point of the stretch }
            if t<s0 then t:=s0; if t>s1 then t:=s1;
            dx:=h^.x+t*ux-x; dy:=h^.y+t*uy-y;
            r:=FieldR(units,j-1,web and 1=1);
            if (r>0) and (dx*dx+dy*dy<=r*r) then begin CourseField:=i; Exit end;
          end;
  end;

{ 4.1.58: the foreign field the ship stands in now, 0 = none }
function StartField (h:sptr) : int;
  var i : int;
  begin
    StartField:=0;
    for i:=1 to NUM_MINES do
      if FieldFoe(i) then
        with TTurn^.data^.mines[i]^ do
          if Sqr(1.0*h^.x-x)+Sqr(1.0*h^.y-y)<=units then begin StartField:=i; Exit end;
  end;

{ 4.1.58: another foreign field swept from px,py at the same time (arrival
  in host run k), 0 = none }
function AlsoSwept (i,px,py,k:int) : int;
  var j : int;
  begin
    AlsoSwept:=0;
    for j:=1 to NUM_MINES do
      if (j<>i) and FieldFoe(j) then
        with TTurn^.data^.mines[j]^ do
          if SweepSpot(x,y,px,py,units,k,web and 1=1,FieldRange(j)) then begin AlsoSwept:=j; Exit end;
  end;

{ all sweep points of field i (web or mines) for ship h at warp w, each
  checked against the field of its own arrival turn (by the host order) and
  only with a course outside every foreign field; sorted by the angle }
var   WebPBlocked : int;                        { points left out for the course }
      WebPO       : array [1..4000] of int;     { the second field swept there }

procedure FieldPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b : int;
      u0 : long;
      rg : double;
      wb : boolean;
      t : single;
  begin
    WebPBlocked:=0;
    WebPN:=0;
    cx:=TTurn^.data^.mines[i]^.x;
    cy:=TTurn^.data^.mines[i]^.y;
    u0:=TTurn^.data^.mines[i]^.units;
    wb:=FieldIsWeb(i); rg:=FieldRange(i);
    r:=Trunc(Sqrt(u0))+Trunc(rg)+2;
    for px:=cx-r to cx+r do
      for py:=cy-r to cy+r do
      begin
        if WebPN>=4000 then Break;
        k:=WebTurns(h,w,px-h^.x,py-h^.y);
        if not SweepSpot(cx,cy,px,py,u0,k,wb,rg) then Continue;
        if CourseField(h,w,px,py)<>0 then begin inc(WebPBlocked); Continue end;
        inc(WebPN);
        WebPX[WebPN]:=px; WebPY[WebPN]:=py;
        WebPA[WebPN]:=EscAngle(px-cx,py-cy);
        WebPO[WebPN]:=AlsoSwept(i,px,py,k);
      end;
    for a:=2 to WebPN do                      { by the angle }
    begin
      b:=a;
      while (b>1) and (WebPA[b-1]>WebPA[b]) do
      begin
        t:=WebPA[b]; WebPA[b]:=WebPA[b-1]; WebPA[b-1]:=t;
        k:=WebPX[b]; WebPX[b]:=WebPX[b-1]; WebPX[b-1]:=k;
        k:=WebPY[b]; WebPY[b]:=WebPY[b-1]; WebPY[b-1]:=k;
        k:=WebPO[b]; WebPO[b]:=WebPO[b-1]; WebPO[b-1]:=k;
        dec(b);
      end;
    end;
  end;

{ 4.1.58: text in the info field on the right (where the ship data stand),
  one line after the other from the top; words wrap at its width }
var   PanY : int;

procedure PanClear;
  begin
    Clear(MX0-8,72,639,dll-3);
    PanY:=76;
  end;

procedure PanLine (c:byte; const s:string);
  var t,w : string;
      p   : int;
  begin
    t:=s;
    repeat
      if Length(t)<=19 then begin w:=t; t:='' end
      else begin
        p:=20; while (p>1) and (t[p]<>' ') do dec(p);
        if p<=1 then p:=20;
        w:=Copy(t,1,p-1); t:=Copy(t,p+1,255);
      end;
      if PanY+8<dll-3 then begin SetColor(c); OutTextXY(MX0-8,PanY,w) end;
      inc(PanY,10);
    until t='';
  end;

{ the coordinates at the top right, as for the pointer }
procedure PanCoord (x,y:int);
  var sx,sy : string[4];
  begin
    Str(x:4,sx); Str(y:4,sy);
    SetColor(LightGray);
    Clear(MX0-13,0,MX0-13+10*8-1,7);
    OutTextXY(MX0-8,0,sx+','+sy);
  end;

{ the chooser, like the escape points (Alt-E): all sweep points of the web
  near tx,ty yellow (light cyan: a second field is swept there too), the
  chosen one white with the course; arrows choose, PgUp/PgDn ten at a time,
  Tab/wheel zoom, Enter takes it (tx,ty = that point), Esc keeps tx,ty as it
  was.  Result Yes = a point was taken }
function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var k,j,sx,sy,x2,y2,nt,rr,n2 : int;
      d,bd : long;
      kk : word;
  begin
    WebChoose:=No;
    if (i=0) or not FieldFoe(i) then Exit;
    if (w<1) or (w>9) then w:=9;
    FieldPoints(h,w,i);
    if WebPN=0 then Exit;
    k:=1; bd:=MaxLongint; n2:=0;
    for j:=1 to WebPN do
    begin
      d:=long(WebPX[j]-tx)*(WebPX[j]-tx)+long(WebPY[j]-ty)*(WebPY[j]-ty);
      if d<bd then begin bd:=d; k:=j end;
      if WebPO[j]>0 then inc(n2);
    end;
    WebChoosing:=Yes;
    repeat
      DrawMap(Yes);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(h^.x,h^.y,sx,sy);
      for j:=1 to WebPN do
        if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then PutPixel(x2,y2,IIF(WebPO[j]>0,LightCyan,Yellow));
      Abs2Scr(WebPX[k],WebPY[k],x2,y2);
      SetColor(White);
      if distlock=0 then                    { else the distance line shows the course }
      begin
        SetLineStyle(DottedLn,0,NormWidth);
        Line(sx,sy,x2,y2);
        SetLineStyle(SolidLn,0,NormWidth);
      end;
      Circle(x2,y2,4);
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      if distlock<>0 then LockDistTarget(WebPX[k],WebPY[k]);   { distance, time and fuel }
      PanCoord(WebPX[k],WebPY[k]);
      nt:=WebTurns(h,w,WebPX[k]-h^.x,WebPY[k]-h^.y);
      rr:=Round(FieldR(TTurn^.data^.mines[i]^.units,nt,Yes));
      PanClear;
      PanLine(Yellow,'Sweep web '+FieldName(i));
      PanLine(LightGray,'point '+NStr0(k)+' of '+NStr0(WebPN));
      PanLine(White,NStr0(WebPX[k])+','+NStr0(WebPY[k]));
      PanLine(LightGray,NStr0(Round(Sqrt(Sqr(1.0*WebPX[k]-h^.x)+Sqr(1.0*WebPY[k]-h^.y))))+' ly, arrives T+'+NStr0(nt));
      PanLine(LightGray,'web radius then '+NStr0(rr));
      if WebPO[k]>0 then PanLine(LightCyan,'also sweeps '+FieldName(WebPO[k]));
      inc(PanY,6);
      PanLine(Yellow,'yellow: '+FieldName(i)+' only');
      if n2>0 then PanLine(LightCyan,'cyan: 2 fields ('+NStr0(n2)+')');
      if WebPBlocked>0 then PanLine(DarkGray,NStr0(WebPBlocked)+' left out: course through a field');
      inc(PanY,6);
      PanLine(LightGray,'<- -> choose');
      PanLine(LightGray,'PgUp/PgDn: 10');
      PanLine(LightGray,'Tab, wheel: zoom');
      PanLine(LightGray,'Enter: take');
      PanLine(LightGray,'Esc: back');
      WheelZoom:=Yes;                   { the wheel zooms here too }
      kk:=ReadKey;
      WheelZoom:=No;
      if (kk=9) or (kk=$0F00) or (kk=$9400) or (kk=$FB00) or (kk=$FC00) then
        if Abs2Scr(WebPX[k],WebPY[k],x2,y2) then begin MouseX:=x2; MouseY:=y2 end;   { zoom around the chosen point }
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=WebPN;
        $4D00,$5000 : if k<WebPN then inc(k) else k:=1;
        $4900       : begin dec(k,10); while k<1 do inc(k,WebPN) end;
        $5100       : begin inc(k,10); while k>WebPN do dec(k,WebPN) end;
        9,$FB00     : if ratioN<NRatios then Zoom(1);
        $0F00,$FC00 : if ratioN>1 then Zoom(255);
        $9400       : Zoom(0);
      end;
    until (kk=13) or (kk=27);
    WebChoosing:=No;
    PanClear;
    if kk=13 then
    begin
      tx:=WebPX[k]; ty:=WebPY[k];
      WebChoose:=Yes;
    end;
  end;

{ 4.1.57: the foreign mine field seen this
  turn whose circle holds px,py (webs=Yes: a web, No: normal mines), the one
  with the nearest centre; 0 = none }
function FieldAt (px,py:int; webs:boolean) : int;
  var i,best : int;
      d,bd   : double;
  begin
    best:=0; bd:=1e18;
    for i:=1 to NUM_MINES do
      with TTurn^.data^ do
        if mines[i]<>nil then
          with mines[i]^ do
            if (when=turn) and (owner<>player) and (units>0) and ((web and 1=1)=webs) then
            begin
              d:=Sqr(1.0*px-x)+Sqr(1.0*py-y);
              if (d<=units) and (d<bd) then begin bd:=d; best:=i end;
            end;
    FieldAt:=best;
  end;

{ 4.1.57: the ring around the mine field i on which ship h at warp w sweeps
  it without a hit (4.1.58: by the host order, course outside every foreign
  field): light blue, light cyan where a second field is swept too }
procedure MineSafeRing (h:sptr; w,i:int);
  var j,x2,y2,n2 : int;
  begin
    FieldPoints(h,w,i);
    n2:=0;
    SetViewPort(0,0,479,479,ClipOn);
    for j:=1 to WebPN do
    begin
      if WebPO[j]>0 then inc(n2);
      if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then PutPixel(x2,y2,IIF(WebPO[j]>0,LightCyan,LightBlue));
    end;
    SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
    PanClear;
    PanLine(LightBlue,'Mines '+FieldName(i)+': safe sweep ring');
    PanLine(LightGray,NStr0(WebPN)+' points, outside the field, up to '+NStr0(SweepRange)+' ly from its edge on arrival');
    if n2>0 then PanLine(LightCyan,'light cyan: sweeps a 2nd field too ('+NStr0(n2)+')');
    if WebPBlocked>0 then PanLine(DarkGray,NStr0(WebPBlocked)+' left out: course through a field');
    if StartField(h)>0 then PanLine(LightRed,'the ship stands in '+FieldName(StartField(h)));
    if (h^.weapons=0) or (h^.Wl=0) then PanLine(LightRed,'this ship has no beams - it sweeps nothing')
    else PanLine(LightGray,'set the waypoint on a point');
  end;

{ 4.1.57: Alt-E on an own ship (selected, or measured from with Space while
  the pointer moves), by the pointer: in a foreign web the sweep point chooser,
  in foreign mines the safe sweep ring.  No = neither (or the escape point is
  set: Alt-E takes it back) - then the escape points come }
function WebAltE : boolean;
  var n,w,tx,ty,i,ox,oy : int;
      hs : sptr;
  procedure Say (c:byte; const s1:string);
    begin
      PanClear;
      PanLine(c,s1);
    end;
  begin
    WebAltE:=No;
    if (turn<>today) or not RWMode or not ADDON.NU then Exit;
    if ltype=LockS then n:=lock and LockLo                        { the ship selected }
    else if (distlock>0) and (distlock and LockHi=LockS) then n:=distlock and LockLo   { the ship of the distance line (Space) }
    else Exit;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    if IonFixed(n+10000,ox,oy) then Exit;
    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);
    if i>0 then
    begin
      WebAltE:=Yes;
      if not FieldFoe(i) then begin Say(Yellow,'Web '+FieldName(i)+': your race is not caught in it'); Exit end;
      if (hs^.weapons=0) or (hs^.Wl=0) then begin Say(LightRed,'Web sweep: this ship has no beams'); Exit end;
      if WebChoose(hs,w,tx,ty,i) then
      begin
        hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
        if hs^.warp=0 then hs^.warp:=w;
        ChangeData(Sh,n);
        DrawMap(Yes);
        force:=n or LockS;
        ForceKey:=13;
      end
      else begin
        DrawMap(Yes);
        if WebPN=0 then
          if StartField(hs)>0 then Say(Yellow,'The ship stands in '+FieldName(StartField(hs))+' (it sweeps it from there); every course out may hit')
          else if WebPBlocked>0 then Say(Yellow,'Web '+FieldName(i)+': every sweep point needs a course through a mine field (warp '+NStr0(w)+')')
          else Say(Yellow,'Web '+FieldName(i)+': no sweep point at warp '+NStr0(w)+' - it shrinks too fast');
      end;
      Exit;
    end;
    i:=FieldAt(tx,ty,No);
    if i>0 then
    begin
      WebAltE:=Yes;
      MineSafeRing(hs,w,i);
    end;
  end;

""", r"""{ 4.1.58: radius of a field of u0 units after j host runs (j decays) }
function FieldR (u0:long; j:int; web:boolean) : double;
  begin
    while (j>0) and (u0>0) do begin u0:=DecayMineUnits(u0,web); dec(j) end;
    if u0<0 then u0:=0;
    FieldR:=Sqrt(1.0*u0);
  end;

{ 4.1.58: point px,py where a ship arriving in host run k sweeps the field
  (units u0 now, centre cx,cy) without a hit: outside the circle of run k
  (pre-decay = units after k-1 decays), less than range ly outside the
  circle of run k+1 (units after k decays) }
function SweepSpot (cx,cy,px,py:int; u0:long; k:int; web:boolean; range:double) : boolean;
  var d,rk : double;
  begin
    d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
    rk:=FieldR(u0,k,web);
    SweepSpot:=(rk>0) and (d>FieldR(u0,k-1,web)) and (d-rk<range);
  end;

{ 4.1.58: a foreign mine field seen this turn (a web only where the race is
  caught in webs) }
function FieldFoe (i:int) : boolean;
  begin
    FieldFoe:=No;
    if (i<1) or (i>NUM_MINES) then Exit;
    with TTurn^.data^ do
      if mines[i]<>nil then
        with mines[i]^ do
          if (when=turn) and (owner<>player) and (units>0) then
            if web and 1=1 then FieldFoe:=not NuWebImmune(owner)
            else FieldFoe:=Yes;
  end;

function FieldIsWeb (i:int) : boolean;
  begin
    FieldIsWeb:=(TTurn^.data^.mines[i]^.web and 1=1);
  end;

{ the distance outside the field from which it is swept: web 1 ly (the
  square of the ship touches the circle), mines the sweep range }
function FieldRange (i:int) : double;
  begin
    if FieldIsWeb(i) then FieldRange:=1.0 else FieldRange:=SweepRange;
  end;

function FieldName (i:int) : string;
  begin
    if FieldIsWeb(i) then FieldName:='W'+NStr0(i) else FieldName:='M'+NStr0(i);
  end;

{ 4.1.58: the straight course of ship h at warp w to px,py touches a foreign
  mine field (each host run's stretch against that run's pre-decay circle):
  a web would stop the ship, mines may hit it; 0 = free, else the field }
function CourseFieldX (h:sptr; w,px,py,skip:int) : int;
  var i,j,k : int;
      tr,len,ux,uy,s0,s1,t,dx,dy,r : double;
  begin
    CourseFieldX:=0;
    if (w<1) or (w>9) then w:=9;
    tr:=1.0*w*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    len:=Sqrt(Sqr(1.0*px-h^.x)+Sqr(1.0*py-h^.y));
    if len<0.001 then Exit;
    ux:=(px-h^.x)/len; uy:=(py-h^.y)/len;
    k:=WebTurns(h,w,px-h^.x,py-h^.y);
    for i:=1 to NUM_MINES do
      if (i<>skip) and FieldFoe(i) then
        with TTurn^.data^.mines[i]^ do
          for j:=1 to k do
          begin
            s0:=(j-1)*tr; s1:=j*tr; if s1>len then s1:=len;
            t:=(x-h^.x)*ux+(y-h^.y)*uy;            { nearest point of the stretch }
            if t<s0 then t:=s0; if t>s1 then t:=s1;
            dx:=h^.x+t*ux-x; dy:=h^.y+t*uy-y;
            r:=FieldR(units,j-1,web and 1=1);
            if (r>0) and (dx*dx+dy*dy<=r*r) then begin CourseFieldX:=i; Exit end;
          end;
  end;

function CourseField (h:sptr; w,px,py:int) : int;
  begin
    CourseField:=CourseFieldX(h,w,px,py,0);
  end;

{ 4.1.58: a point inside field i: the course to it stays outside i until
  the last host run and runs at most 1 ly more inside i than needed
  (straight in from the edge) }
function ShortInside (h:sptr; w,px,py,i:int) : boolean;
  var k : int;
      tr,len,ux,uy,t,dx,dy,r,c2,q,din : double;
  begin
    ShortInside:=No;
    if (w<1) or (w>9) then w:=9;
    tr:=1.0*w*w;
    if ADDON.NU and NuHullGravitonic(h^.hull) then tr:=2*tr;
    len:=Sqrt(Sqr(1.0*px-h^.x)+Sqr(1.0*py-h^.y));
    if len<0.001 then Exit;
    ux:=(px-h^.x)/len; uy:=(py-h^.y)/len;
    k:=WebTurns(h,w,px-h^.x,py-h^.y);
    with TTurn^.data^.mines[i]^ do
    begin
      if k>1 then                         { earlier runs: outside their circles }
      begin
        t:=(x-h^.x)*ux+(y-h^.y)*uy;
        if t>(k-1)*tr then t:=(k-1)*tr; if t<0 then t:=0;
        dx:=h^.x+t*ux-x; dy:=h^.y+t*uy-y;
        r:=FieldR(units,k-2,web and 1=1);
        if dx*dx+dy*dy<=r*r then Exit;
      end;
      r:=FieldR(units,k-1,web and 1=1);       { the circle the ship meets on arrival }
      t:=(x-h^.x)*ux+(y-h^.y)*uy;              { entry: first crossing of that circle }
      c2:=Sqr(1.0*h^.x-x)+Sqr(1.0*h^.y-y)-r*r;
      q:=t*t-c2;
      if q<0 then Exit;
      din:=len-(t-Sqrt(q));                    { way inside the circle }
      ShortInside:=din<=r-Sqrt(Sqr(1.0*px-x)+Sqr(1.0*py-y))+1.0;
    end;
  end;

{ 4.1.58: the foreign field the ship stands in now, 0 = none }
function StartField (h:sptr) : int;
  var i : int;
  begin
    StartField:=0;
    for i:=1 to NUM_MINES do
      if FieldFoe(i) then
        with TTurn^.data^.mines[i]^ do
          if Sqr(1.0*h^.x-x)+Sqr(1.0*h^.y-y)<=units then begin StartField:=i; Exit end;
  end;

{ 4.1.58: another foreign field swept from px,py at the same time (arrival
  in host run k), 0 = none }
function AlsoSwept (i,px,py,k:int) : int;
  var j : int;
  begin
    AlsoSwept:=0;
    for j:=1 to NUM_MINES do
      if (j<>i) and FieldFoe(j) then
        with TTurn^.data^.mines[j]^ do
          if SweepSpot(x,y,px,py,units,k,web and 1=1,FieldRange(j)) then begin AlsoSwept:=j; Exit end;
  end;

{ all sweep points of field i (web or mines) for ship h at warp w, each
  checked against the field of its own arrival turn (by the host order) and
  only with a course outside every foreign field; sorted by the angle.
  A web without such a point: the points up to 1 ly inside it where the
  ship sweeps it (WebPI: red - the ship enters the web) }
var   WebPBlocked : int;                        { points left out for the course }
      WebPO       : array [1..4000] of int;     { the second field swept there }
      WebPI       : array [1..4000] of boolean; { inside the web }

procedure FieldPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b,pass : int;
      u0 : long;
      rg,d,rk : double;
      wb,bo : boolean;
      t : single;
  begin
    WebPBlocked:=0;
    WebPN:=0;
    cx:=TTurn^.data^.mines[i]^.x;
    cy:=TTurn^.data^.mines[i]^.y;
    u0:=TTurn^.data^.mines[i]^.units;
    wb:=FieldIsWeb(i); rg:=FieldRange(i);
    r:=Trunc(Sqrt(u0))+Trunc(rg)+2;
    for pass:=1 to 2 do
    begin
      if (pass=2) and ((WebPN>0) or not wb) then Break;
      for px:=cx-r to cx+r do
        for py:=cy-r to cy+r do
        begin
          if WebPN>=4000 then Break;
          k:=WebTurns(h,w,px-h^.x,py-h^.y);
          if pass=1 then
          begin
            if not SweepSpot(cx,cy,px,py,u0,k,wb,rg) then Continue;
            if CourseField(h,w,px,py)<>0 then begin inc(WebPBlocked); Continue end;
          end
          else begin
            d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
            rk:=FieldR(u0,k,wb);                   { the web when it is swept }
            if (rk<=0) or (d>rk) or (d<=rk-1) then Continue;
            if CourseFieldX(h,w,px,py,i)<>0 then Continue;
            if not ShortInside(h,w,px,py,i) then Continue;
          end;
          inc(WebPN);
          WebPX[WebPN]:=px; WebPY[WebPN]:=py;
          WebPA[WebPN]:=EscAngle(px-cx,py-cy);
          WebPO[WebPN]:=AlsoSwept(i,px,py,k);
          WebPI[WebPN]:=(pass=2);
        end;
    end;
    for a:=2 to WebPN do                      { by the angle }
    begin
      b:=a;
      while (b>1) and (WebPA[b-1]>WebPA[b]) do
      begin
        t:=WebPA[b]; WebPA[b]:=WebPA[b-1]; WebPA[b-1]:=t;
        k:=WebPX[b]; WebPX[b]:=WebPX[b-1]; WebPX[b-1]:=k;
        k:=WebPY[b]; WebPY[b]:=WebPY[b-1]; WebPY[b-1]:=k;
        k:=WebPO[b]; WebPO[b]:=WebPO[b-1]; WebPO[b-1]:=k;
        bo:=WebPI[b]; WebPI[b]:=WebPI[b-1]; WebPI[b-1]:=bo;
        dec(b);
      end;
    end;
  end;

{ 4.1.58: text in the info field on the right (where the ship data stand),
  one line after the other from the top; words wrap at its width }
var   PanY : int;

procedure PanClear;
  begin
    Clear(MX0-8,72,639,dll-3);
    PanY:=76;
  end;

procedure PanLine (c:byte; const s:string);
  var t,w : string;
      p   : int;
  begin
    t:=s;
    repeat
      if Length(t)<=19 then begin w:=t; t:='' end
      else begin
        p:=20; while (p>1) and (t[p]<>' ') do dec(p);
        if p<=1 then p:=20;
        w:=Copy(t,1,p-1); t:=Copy(t,p+1,255);
      end;
      if PanY+8<dll-3 then begin SetColor(c); OutTextXY(MX0-8,PanY,w) end;
      inc(PanY,10);
    until t='';
  end;

{ the coordinates at the top right, as for the pointer }
procedure PanCoord (x,y:int);
  var sx,sy : string[4];
  begin
    Str(x:4,sx); Str(y:4,sy);
    SetColor(LightGray);
    Clear(MX0-13,0,MX0-13+10*8-1,7);
    OutTextXY(MX0-8,0,sx+','+sy);
  end;

{ 4.1.58: what ship h sweeps of field i per host run (mission Mine Sweep,
  fuel, beams); 0 = nothing }
function SweepUnits (h:sptr; i:int) : long;
  var m : int;
  begin
    SweepUnits:=0;
    m:=h^.mission; if m>=900 then dec(m,900);
    if (m<>2) or (h^.fuel<=0) or (h^.weapons<=0) or (h^.Wl<=0) then Exit;
    if FieldIsWeb(i) then SweepUnits:=long(h^.weapons)*h^.Wl*h^.Wl*WebSweepRate
    else SweepUnits:=long(h^.weapons)*h^.Wl*h^.Wl*SweepRate;
  end;

{ the chooser, like the escape points (Alt-E), for a web or normal mines:
  the points yellow (mines: dark gray), light cyan where a second field is
  swept too, red up to 1 ly inside a web when there is none outside; the
  chosen one white; arrows choose, PgUp/PgDn ten at a time, Tab/wheel zoom,
  Enter takes it (tx,ty = that point), Esc keeps tx,ty as it was.  Only
  what goes wrong is said: no sweeping, or the field is not swept away.
  Result Yes = a point was taken }
function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var k,j,sx,sy,x2,y2,nt,n2 : int;
      d,bd,su,ul : long;
      kk : word;
      c  : byte;
  begin
    WebChoose:=No;
    if (i=0) or not FieldFoe(i) then Exit;
    if (w<1) or (w>9) then w:=9;
    FieldPoints(h,w,i);
    if WebPN=0 then Exit;
    k:=1; bd:=MaxLongint; n2:=0;
    for j:=1 to WebPN do
    begin
      d:=long(WebPX[j]-tx)*(WebPX[j]-tx)+long(WebPY[j]-ty)*(WebPY[j]-ty);
      if d<bd then begin bd:=d; k:=j end;
      if WebPO[j]>0 then inc(n2);
    end;
    su:=SweepUnits(h,i);
    WebChoosing:=Yes;
    repeat
      DrawMap(Yes);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(h^.x,h^.y,sx,sy);
      for j:=1 to WebPN do
        if Abs2Scr(WebPX[j],WebPY[j],x2,y2) then
        begin
          if WebPI[j] then c:=LightRed
          else if WebPO[j]>0 then c:=LightCyan
          else if FieldIsWeb(i) then c:=Yellow
          else c:=DarkGray;
          PutPixel(x2,y2,c);
        end;
      Abs2Scr(WebPX[k],WebPY[k],x2,y2);
      SetColor(White);
      if distlock=0 then                    { else the distance line shows the course }
      begin
        SetLineStyle(DottedLn,0,NormWidth);
        Line(sx,sy,x2,y2);
        SetLineStyle(SolidLn,0,NormWidth);
      end;
      Circle(x2,y2,4);
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      if distlock<>0 then LockDistTarget(WebPX[k],WebPY[k]);   { distance, time and fuel }
      PanCoord(WebPX[k],WebPY[k]);
      nt:=WebTurns(h,w,WebPX[k]-h^.x,WebPY[k]-h^.y);
      PanClear;
      if FieldIsWeb(i) then PanLine(Yellow,'Sweep web '+FieldName(i))
                       else PanLine(Yellow,'Sweep mines '+FieldName(i));
      PanLine(LightGray,'point '+NStr0(k)+' of '+NStr0(WebPN));
      PanLine(White,NStr0(WebPX[k])+','+NStr0(WebPY[k]));
      PanLine(LightGray,NStr0(Round(Sqrt(Sqr(1.0*WebPX[k]-h^.x)+Sqr(1.0*WebPY[k]-h^.y))))+' ly, arrives T+'+NStr0(nt));
      if WebPO[k]>0 then PanLine(LightCyan,'also sweeps '+FieldName(WebPO[k]));
      if su=0 then PanLine(LightRed,'no sweeping: mission is not Mine Sweep (or no fuel)')
      else begin
        ul:=WebUnitsAfter(TTurn^.data^.mines[i]^.units,nt);       { the field when it is swept }
        if not FieldIsWeb(i) then
        begin
          ul:=TTurn^.data^.mines[i]^.units; j:=nt;
          while (j>0) and (ul>0) do begin ul:=DecayMineUnits(ul,No); dec(j) end;
        end;
        if ul>su then PanLine(Yellow,FieldName(i)+': '+NStr0(ul-su)+' units left after the first sweep');
      end;
      inc(PanY,6);
      if WebPI[k] then PanLine(LightRed,'red: inside the web');
      if n2>0 then PanLine(LightCyan,'cyan: 2 fields');
      inc(PanY,6);
      PanLine(LightGray,'<- -> choose');
      PanLine(LightGray,'PgUp/PgDn: 10');
      PanLine(LightGray,'Tab, wheel: zoom');
      PanLine(LightGray,'Enter: take');
      PanLine(LightGray,'Esc: back');
      WheelZoom:=Yes;                   { the wheel zooms here too }
      kk:=ReadKey;
      WheelZoom:=No;
      if (kk=9) or (kk=$0F00) or (kk=$9400) or (kk=$FB00) or (kk=$FC00) then
        if Abs2Scr(WebPX[k],WebPY[k],x2,y2) then begin MouseX:=x2; MouseY:=y2 end;   { zoom around the chosen point }
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=WebPN;
        $4D00,$5000 : if k<WebPN then inc(k) else k:=1;
        $4900       : begin dec(k,10); while k<1 do inc(k,WebPN) end;
        $5100       : begin inc(k,10); while k>WebPN do dec(k,WebPN) end;
        9,$FB00     : if ratioN<NRatios then Zoom(1);
        $0F00,$FC00 : if ratioN>1 then Zoom(255);
        $9400       : Zoom(0);
      end;
    until (kk=13) or (kk=27);
    WebChoosing:=No;
    PanClear;
    if kk=13 then
    begin
      tx:=WebPX[k]; ty:=WebPY[k];
      WebChoose:=Yes;
    end;
  end;

{ 4.1.57: the foreign mine field seen this
  turn whose circle holds px,py (webs=Yes: a web, No: normal mines), the one
  with the nearest centre; 0 = none }
function FieldAt (px,py:int; webs:boolean) : int;
  var i,best : int;
      d,bd   : double;
  begin
    best:=0; bd:=1e18;
    for i:=1 to NUM_MINES do
      with TTurn^.data^ do
        if mines[i]<>nil then
          with mines[i]^ do
            if (when=turn) and (owner<>player) and (units>0) and ((web and 1=1)=webs) then
            begin
              d:=Sqr(1.0*px-x)+Sqr(1.0*py-y);
              if (d<=units) and (d<bd) then begin bd:=d; best:=i end;
            end;
    FieldAt:=best;
  end;

{ 4.1.57: Alt-E on an own ship (selected, or measured from with Space while
  the pointer moves), by the pointer: in a foreign web or mine field the
  sweep point chooser (4.1.58: for normal mines too).  No = neither (or the
  escape point is set: Alt-E takes it back) - then the escape points come }
function WebAltE : boolean;
  var n,w,tx,ty,i,ox,oy : int;
      hs : sptr;
  procedure Say (c:byte; const s1:string);
    begin
      PanClear;
      PanLine(c,s1);
    end;
  begin
    WebAltE:=No;
    if (turn<>today) or not RWMode or not ADDON.NU then Exit;
    if ltype=LockS then n:=lock and LockLo                        { the ship selected }
    else if (distlock>0) and (distlock and LockHi=LockS) then n:=distlock and LockLo   { the ship of the distance line (Space) }
    else Exit;
    hs:=TTurn^.data^.ship[n];
    if (hs=nil) or (hs^.owner<>player) or (hs^.when<>turn) then Exit;
    if IonFixed(n+10000,ox,oy) then Exit;
    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);
    if i=0 then i:=FieldAt(tx,ty,No);
    if i=0 then Exit;
    WebAltE:=Yes;
    if not FieldFoe(i) then begin Say(Yellow,'Web '+FieldName(i)+': your race is not caught in it'); Exit end;
    if (hs^.weapons=0) or (hs^.Wl=0) then begin Say(LightRed,'This ship has no beams: it sweeps nothing'); Exit end;
    if WebChoose(hs,w,tx,ty,i) then
    begin
      hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
      if hs^.warp=0 then hs^.warp:=w;
      ChangeData(Sh,n);
      DrawMap(Yes);
      force:=n or LockS;
      ForceKey:=13;
    end
    else begin
      DrawMap(Yes);
      if WebPN=0 then
        if StartField(hs)>0 then Say(Yellow,'The ship stands in '+FieldName(StartField(hs))+' (it sweeps it from there); every course out may hit')
        else Say(Yellow,FieldName(i)+': no sweep point at warp '+NStr0(w)+' with a course outside the fields');
    end;
  end;

""", s)
save(f, s)

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.57';", "Version = '4.1.58';", s)
save(f, s)

# 4.1.59: the sweep chooser of 4.1.58 (cont. 2) delivered as 4.1.59
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.58';", "Version = '4.1.59';", s)
save(f, s)

# 4.1.60: the warp well points of a hyperjump ship light blue at once: the
# map is drawn again when the chosen ship (or the ship of the distance line)
# changes between a HYP ship and none; before, only the next full redraw
# showed them
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """procedure DrawGravityWell(x,y:int);
procedure DrawGravityWellEnv(x,y:int);""", """procedure DrawGravityWell(x,y:int);
procedure DrawGravityWellEnv(x,y:int);
function  WellHypShip : boolean;        {4.1.60: an own hyperjump ship chosen or measured from}
var       WellHypDrawn : boolean;       {4.1.60: the wells were drawn for one}""", s)
s = lit(f, """procedure DrawGravityWell (x,y:int);
  var   i,j,gr1 : int;
        gr2     : long;
        hyp     : boolean;
        sh      : sptr;
  begin
    gr1 := GravityRange+1;
    gr2 := GravityRange*GravityRange;
    { 4.1.47: planets.nu - with an own hyperjump ship chosen, the points that pull
      a jumping ship to the planet light blue (all but those 3 ly away in line) }
    hyp:=No;
    if ADDON.NU and HyperDrive and (ltype=LockS) then
    begin
      sh:=TTurn^.data^.ship[lock and LockLo];
      hyp:=(sh<>nil) and (sh^.owner=player) and IsShipFunc(sh^,hfHyperDrive);
    end;""", """function WellHypShip : boolean;
  var sh : sptr;
      n  : int;
  begin
    WellHypShip:=No;
    if not (ADDON.NU and HyperDrive) or (TTurn=nil) then Exit;
    if ltype=LockS then n:=lock and LockLo
    else if (distlock>0) and (distlock and LockHi=LockS) then n:=distlock and LockLo
    else Exit;
    if (n<1) or (n>NUM_SHIPS) then Exit;
    sh:=TTurn^.data^.ship[n];
    WellHypShip:=(sh<>nil) and (sh^.owner=player) and IsShipFunc(sh^,hfHyperDrive);
  end;

procedure DrawGravityWell (x,y:int);
  var   i,j,gr1 : int;
        gr2     : long;
        hyp     : boolean;
  begin
    gr1 := GravityRange+1;
    gr2 := GravityRange*GravityRange;
    { 4.1.47: planets.nu - with an own hyperjump ship chosen, the points that pull
      a jumping ship to the planet light blue (all but those 3 ly away in line);
      4.1.60: also for the ship of the distance line }
    hyp:=WellHypShip;""", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """      if showG and (ratioN>=GWRatio) then
      begin
        for i:=1 to NUM_PLANETS do
          if (xyplan[i,1]<>-1) and (not NuPlanetoid(i)) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then {4.1.4}
            DrawGravityWellEnv(xx,yy);""", """      if showG and (ratioN>=GWRatio) then
      begin
        WellHypDrawn:=WellHypShip;                                     {4.1.60}
        for i:=1 to NUM_PLANETS do
          if (xyplan[i,1]<>-1) and (not NuPlanetoid(i)) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then {4.1.4}
            DrawGravityWellEnv(xx,yy);""", s)
s = lit(f, """  repeat
    WheelZoom:=Yes;                     {4.1.54: the wheel may zoom while the map waits}""", """  repeat
    if showG and (ratioN>=GWRatio) and (ForceKey=0) and (TTurn<>nil) then           {4.1.60: HYP wells}
      if WellHypShip<>WellHypDrawn then DrawMap(Yes);
    WheelZoom:=Yes;                     {4.1.54: the wheel may zoom while the map waits}""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.59';", "Version = '4.1.60';", s)
save(f, s)

# 4.1.61: a course through another foreign field no longer removes the sweep
# point; it is a warning: the point stays (dark yellow when the field is
# still in the way), the info field says which field, and what is expected
# of it by then (own ships on Mine Sweep near it sweep it, it decays)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """function CourseFieldX (h:sptr; w,px,py,skip:int) : int;
  var i,j,k : int;
      tr,len,ux,uy,s0,s1,t,dx,dy,r : double;
  begin
    CourseFieldX:=0;""", """{ 4.1.61: what the own ships on Mine Sweep near field i (in its sweep range
  now) take from it per host run; set by CalcOwnSweep }
var   OwnSw     : array [1..NUM_MINES] of long;
      CourseRun : int;                  { host run in which CourseFieldX met the field }

procedure CalcOwnSweep;
  var i,j,mi : int;     {4.1.63: no "with ship^" here - a local m was the ship's M (molybdenum)!}
      dm    : double;
      sh    : sptr;
  begin
    for i:=1 to NUM_MINES do
    begin
      OwnSw[i]:=0;
      if FieldFoe(i) then
        for j:=1 to NUM_SHIPS do
        begin
          sh:=TTurn^.data^.ship[j];
          if sh=nil then Continue;
          mi:=sh^.mission; if mi>=900 then dec(mi,900);
          if (sh^.owner<>player) or (sh^.when<>turn) or (mi<>2) or (sh^.fuel<=0) or (sh^.weapons<=0) or (sh^.Wl<=0) then Continue;
          with TTurn^.data^.mines[i]^ do
            dm:=Sqrt(Sqr(1.0*sh^.x-x)+Sqr(1.0*sh^.y-y))-Sqrt(1.0*units);
          if TTurn^.data^.mines[i]^.web and 1=1 then
          begin
            if dm<1 then inc(OwnSw[i],long(sh^.weapons)*sh^.Wl*sh^.Wl*WebSweepRate);
          end
          else if dm<SweepRange then inc(OwnSw[i],long(sh^.weapons)*sh^.Wl*sh^.Wl*SweepRate);
        end;
    end;
  end;

{ 4.1.61: radius of field i a ship meets while moving in host run j: before
  that run's decay; with sweep also minus the own sweeping of runs 1..j }
function FieldRunR (i,j:int; sweep:boolean) : double;
  var u : long;
      r : int;
      wb : boolean;
  begin
    u:=TTurn^.data^.mines[i]^.units; wb:=(TTurn^.data^.mines[i]^.web and 1=1);
    FieldRunR:=0;
    for r:=1 to j do
    begin
      if sweep then dec(u,OwnSw[i]);
      if u<=0 then Exit;
      if r<j then u:=DecayMineUnits(u,wb);
      if u<=0 then Exit;
    end;
    FieldRunR:=Sqrt(1.0*u);
  end;

function CourseFieldX (h:sptr; w,px,py,skip:int; sweep:boolean) : int;
  var i,j,k : int;
      tr,len,ux,uy,s0,s1,t,dx,dy,r : double;
  begin
    CourseFieldX:=0; CourseRun:=0;""", s)
s = lit(f, """            r:=FieldR(units,j-1,web and 1=1);
            if (r>0) and (dx*dx+dy*dy<=r*r) then begin CourseFieldX:=i; Exit end;
          end;
  end;

function CourseField (h:sptr; w,px,py:int) : int;
  begin
    CourseField:=CourseFieldX(h,w,px,py,0);
  end;""", """            r:=FieldRunR(i,j,sweep);
            if (r>0) and (dx*dx+dy*dy<=r*r) then begin CourseFieldX:=i; CourseRun:=j; Exit end;
          end;
  end;

function CourseField (h:sptr; w,px,py:int) : int;
  begin
    CourseField:=CourseFieldX(h,w,px,py,0,No);
  end;""", s)
s = lit(f, """var   WebPBlocked : int;                        { points left out for the course }
      WebPO       : array [1..4000] of int;     { the second field swept there }
      WebPI       : array [1..4000] of boolean; { inside the web }""", """var   WebPBlocked : int;                        { points whose course crosses a field (4.1.61: kept) }
      WebPO       : array [1..4000] of int;     { the second field swept there }
      WebPI       : array [1..4000] of boolean; { inside the web }
      WebPC       : array [1..4000] of int;     { 4.1.61: field in the course, 0 = none }
      WebPR       : array [1..4000] of int;     { 4.1.61: host run in which it is met }
      WebPS       : array [1..4000] of boolean; { 4.1.61: still in the way after own sweeping }""", s)
s = lit(f, """  var cx,cy,r,px,py,k,a,b,pass : int;
      u0 : long;
      rg,d,rk : double;
      wb,bo : boolean;
      t : single;
  begin
    WebPBlocked:=0;
    WebPN:=0;""", """  var cx,cy,r,px,py,k,a,b,pass,bl,br : int;
      u0 : long;
      rg,d,rk : double;
      wb,bo,st : boolean;
      t : single;
  begin
    WebPBlocked:=0;
    WebPN:=0;
    CalcOwnSweep;""", s)
s = lit(f, """            if not SweepSpot(cx,cy,px,py,u0,k,wb,rg) then Continue;
            if CourseField(h,w,px,py)<>0 then begin inc(WebPBlocked); Continue end;
          end
          else begin
            d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
            rk:=FieldR(u0,k,wb);                   { the web when it is swept }
            if (rk<=0) or (d>rk) or (d<=rk-1) then Continue;
            if CourseFieldX(h,w,px,py,i)<>0 then Continue;
            if not ShortInside(h,w,px,py,i) then Continue;
          end;""", """            if not SweepSpot(cx,cy,px,py,u0,k,wb,rg) then Continue;
            bl:=CourseFieldX(h,w,px,py,0,No); br:=CourseRun; st:=No;      {4.1.61: a warning only}
            if bl<>0 then begin inc(WebPBlocked); st:=CourseFieldX(h,w,px,py,0,Yes)<>0 end;
          end
          else begin
            d:=Sqrt(Sqr(1.0*px-cx)+Sqr(1.0*py-cy));
            rk:=FieldR(u0,k,wb);                   { the web when it is swept }
            if (rk<=0) or (d>rk) or (d<=rk-1) then Continue;
            if CourseFieldX(h,w,px,py,i,No)<>0 then Continue;
            if not ShortInside(h,w,px,py,i) then Continue;
            bl:=0; br:=0; st:=No;
          end;""", s)
s = lit(f, """          WebPI[WebPN]:=(pass=2);
        end;""", """          WebPI[WebPN]:=(pass=2);
          WebPC[WebPN]:=bl; WebPR[WebPN]:=br; WebPS[WebPN]:=st;
        end;""", s)
s = lit(f, """        bo:=WebPI[b]; WebPI[b]:=WebPI[b-1]; WebPI[b-1]:=bo;
        dec(b);""", """        bo:=WebPI[b]; WebPI[b]:=WebPI[b-1]; WebPI[b-1]:=bo;
        k:=WebPC[b]; WebPC[b]:=WebPC[b-1]; WebPC[b-1]:=k;
        k:=WebPR[b]; WebPR[b]:=WebPR[b-1]; WebPR[b-1]:=k;
        bo:=WebPS[b]; WebPS[b]:=WebPS[b-1]; WebPS[b-1]:=bo;
        dec(b);""", s)
s = lit(f, """          if WebPI[j] then c:=LightRed
          else if WebPO[j]>0 then c:=LightCyan""", """          if WebPI[j] then c:=LightRed
          else if WebPS[j] then c:=Brown                   {4.1.61: course still through a field}
          else if WebPO[j]>0 then c:=LightCyan""", s)
s = lit(f, """      if WebPO[k]>0 then PanLine(LightCyan,'also sweeps '+FieldName(WebPO[k]));
      if su=0 then""", """      if WebPO[k]>0 then PanLine(LightCyan,'also sweeps '+FieldName(WebPO[k]));
      if WebPC[k]>0 then                                                        {4.1.61}
      begin
        rk:=FieldRunR(WebPC[k],WebPR[k],Yes);
        if WebPS[k] then PanLine(LightRed,'course through '+FieldName(WebPC[k])+' (T+'+NStr0(WebPR[k])+', R'+NStr0(Round(rk))+' then)')
        else if rk<=0 then PanLine(Yellow,'course through '+FieldName(WebPC[k])+': swept away by your sweepers by then')
        else PanLine(Yellow,'course through '+FieldName(WebPC[k])+': shrinks to R'+NStr0(Round(rk))+', course free');
      end;
      if su=0 then""", s)
s = lit(f, """      if n2>0 then PanLine(LightCyan,'cyan: 2 fields');
      inc(PanY,6);""", """      if n2>0 then PanLine(LightCyan,'cyan: 2 fields');
      if WebPBlocked>0 then PanLine(Brown,'dark: course through a field');
      inc(PanY,6);""", s)
s = lit(f, """function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var k,j,sx,sy,x2,y2,nt,n2 : int;""", """function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var rk : double;
      k,j,sx,sy,x2,y2,nt,n2 : int;""", s)
save(f, s)
# 4.1.61 (cont.): Alt-S is again the compare page of the last simulation
# (as before 4.1.55); + on the real turn asks before it starts one
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """procedure SimHint;
  begin
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,468,479,479);
    SetColor(Yellow);
    OutTextXY(0,468,'Simulation: start it with Alt-S, then + - = (key)');
    ReadKey;
    Clear(0,468,479,479);
  end;""", """procedure SimHint;              {4.1.61: a question, Y starts the simulation}
  var yes : boolean;
  begin
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,468,479,479);
    SetColor(Yellow);
    OutTextXY(0,468,'Simulate the next turn(s)? (Y/N)  then + - =');
    yes:=YesNo;
    Clear(0,468,479,479);
    if yes then SimKey(1);
  end;""", s)
s = lit(f, """{~s}    $1F00   : if SimActive then Exit                                     {4.1.55: the compare page}
                  else if (turn=today) and (TTurn^.next=nil) then SimKey(1)       {4.1.55: Alt-S starts the simulation}
                  else Exit;""", """{~s}    $1F00   : Exit;                                                       {4.1.61: the compare page again}""", s)
s = lit(f, """{+}     ord('+'): if SimActive or (SimWas and (turn=today) and (TTurn^.next=nil)) then SimKey(1)   {4.1.55: starts only with Alt-S}""",
"""{+}     ord('+'): if SimActive or (SimWas and (turn=today) and (TTurn^.next=nil)) then SimKey(1)   {4.1.61: else asks first}""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.60';", "Version = '4.1.61';", s)
save(f, s)

# 4.1.62: start log.  VPA64START.LOG (current folder) gets the time of each
# start phase, to find what keeps the screen black for long on some PCs;
# the suite says what is happening meanwhile
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """
Implementation""", """
procedure StartLog (const what:string);   {4.1.62: VPA64START.LOG, time of each start phase}

Implementation""", s)
k = s.rindex('end.')
s = s[:k] + """{ 4.1.62: one line per start phase with the seconds since the first one }
const StartT0 : double = 0;
procedure StartLog (const what:string);
  var f : text;
      t : double;
      s : string[12];
  begin
    t:=SysUtils.Now*86400.0;
    Assign(f,'VPA64START.LOG');
    {$I-}
    if StartT0=0 then begin StartT0:=t; Rewrite(f) end
    else begin Append(f); if IOResult<>0 then Rewrite(f) end;
    if IOResult<>0 then Exit;
    Str(t-StartT0:7:2,s);
    Writeln(f,s,' s  ',what);
    Close(f);
    {$I+}
    if IOResult<>0 then;
  end;

end.""" + s[k+4:]
s = lit(f, "uses    NuGame, {4.1.1}", "uses    SysUtils, NuGame, {4.1.1}", s)
s = lit(f, "Version = '4.1.61';", "Version = '4.1.62';", s)
save(f, s)
f = 'vpa/vpainit.pas'; s = load(f)
for a, b in [("""function StartVPA : boolean;
  begin
  ini_initialize;""", """function StartVPA : boolean;
  begin
  StartLog('VPA64 '+Version+' started');
  ini_initialize;"""),
 ("""  LoadPlanetsData;""", """  StartLog('reading the INI files done');
  LoadPlanetsData;"""),
 ("""    ReadData; { includes""", """    StartLog('planet data read');
    ReadData; { includes"""),
 ("""    Config.InitHullFunc;
    ReadKillfile;""", """    StartLog('game data read (ReadData)');
    Config.InitHullFunc;
    ReadKillfile;"""),
 ("""      InitHelp;
      {PORT: DOS version switched CapsLock off here}
      OpenGraph;
      InitMouse;
      if NewTurn then CheckOutMap;""", """      StartLog('before the graphics window');
      InitHelp;
      {PORT: DOS version switched CapsLock off here}
      OpenGraph;
      StartLog('graphics window open');
      InitMouse;
      if NewTurn then CheckOutMap;""")]:
    s = lit(f, a, b, s)
save(f, s)
f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, """    InitVCR;
    DrawMap(Yes);
    if SimStart then DrawMap(Yes);     {4.1.48: the check of the plan}""", """    InitVCR;
    DrawMap(Yes);
    StartLog('map drawn');
    if SimStart then DrawMap(Yes);     {4.1.48: the check of the plan}
    StartLog('ready (simulation check done)');""", s)
save(f, s)

# 4.1.62 (cont.): the start phases are also written into the graphics window
# (no black screen while VPA64 computes), and the question of + takes only Y:
# any other key, a mouse move or a click cancels it, and the key does its own
# job (+ again does nothing)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """procedure StartLog (const what:string);   {4.1.62: VPA64START.LOG, time of each start phase}""",
"""procedure StartLog (const what:string);   {4.1.62: VPA64START.LOG, time of each start phase}
const     StartShow : boolean = False;      {4.1.62: also show the phase in the graphics window}""", s)
s = lit(f, """    Str(t-StartT0:7:2,s);
    Writeln(f,s,' s  ',what);
    Close(f);
    {$I+}
    if IOResult<>0 then;
  end;""", """    Str(t-StartT0:7:2,s);
    Writeln(f,s,' s  ',what);
    Close(f);
    {$I+}
    if IOResult<>0 then;
    if StartShow then
    begin
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      SetFillStyle(SolidFill,Black); Bar(0,460,479,479);
      SetColor(LightGray); OutTextXY(4,466,'VPA64 starting: '+what+' ...');
    end;
  end;""", s)
save(f, s)
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, """      StartLog('graphics window open');""", """      StartShow:=Yes;
      StartLog('graphics window open');""", s)
save(f, s)
f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, """    StartLog('map drawn');
    if SimStart then DrawMap(Yes);     {4.1.48: the check of the plan}
    StartLog('ready (simulation check done)');""", """    StartLog('checking the simulation');
    StartShow:=No;
    if SimStart then DrawMap(Yes);     {4.1.48: the check of the plan}
    StartLog('ready (simulation check done)');""", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """procedure SimHint;              {4.1.61: a question, Y starts the simulation}
  var yes : boolean;
  begin
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,468,479,479);
    SetColor(Yellow);
    OutTextXY(0,468,'Simulate the next turn(s)? (Y/N)  then + - =');
    yes:=YesNo;
    Clear(0,468,479,479);
    if yes then SimKey(1);
  end;""", """procedure SimHint;              {4.1.61: a question; 4.1.62: only Y starts the simulation}
  var k : word;
      mx0,my0 : int;
  begin
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,468,479,479);
    SetColor(Yellow);
    OutTextXY(0,468,'Simulate the next turn(s)? Y = yes (then + - =)');
    mx0:=MouseX; my0:=MouseY; k:=0;
    repeat
      if KeyPressed then begin k:=ReadKey; Break end;
      if (Abs(MouseX-mx0)>2) or (Abs(MouseY-my0)>2) or (MouseButtons<>0) then Break;   { the mouse: no }
    until False;
    Clear(0,468,479,479);
    if (k=ord('y')) or (k=ord('Y')) then SimKey(1)
    else if (k<>0) and (k<>ord('+')) then ForceKey:=k;    { any other key does its own job }
  end;""", s)
save(f, s)

# 4.1.62 (cont. 2): Aggregator Class Interdictor, all six points:
# 1 hyperjump and chunnel leave a field; 2 the simulation holds ships in a
# field and no tow works there; 3 Alt-E on an own interdictor: table of
# warp - radius - mass limit - foreign ships caught, Enter sets the warp;
# 4 foreign ships caught by an own field: red ring on the map, line in their
# ship screen; 5 Alt-E of an own ship held by a foreign field says so;
# 6 a cloaked own ship is held too (just not seen)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """function  InterdictInfo (n:int; var txt:string; var col:int) : boolean;""",
"""function  InterdictInfo (n:int; var txt:string; var col:int) : boolean;
function  SubspaceMove (n:int) : boolean;                              {4.1.62: HYP or chunnel}
function  HeldBy (n:int; var by:int) : boolean;                        {4.1.62: held by a field of another owner}
function  TowBlockedBy (n:int) : int;                                  {4.1.62: the field that stops this tow}
function  InterdictCatch (i,warp:int; var range,strength:longint) : int;   {4.1.62: foreign ships caught}""", s)
s = lit(f, """function InterdictInfo (n:int; var txt:string; var col:int) : boolean;
  var sh,o : sptr;
      i : int;
      r,st : longint;
      sure : boolean;
      d0,d1,hm : long;
  begin
    InterdictInfo:=No; txt:=''; col:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.owner<>player) or (sh^.mission=-1) then Exit;""", """{ 4.1.62: ship n leaves by hyperjump (friendly code HYP, warp set) or through
  a chunnel (warp 0, friendly code = number of the target ship): both pass
  any interdiction field }
function SubspaceMove (n:int) : boolean;
  var sh : sptr;
      fcs : string[3];
      tgt,code : long;
  begin
    SubspaceMove:=No;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.owner<>player) then Exit;
    if HyperDrive and IsShipFunc(sh^,hfHyperDrive) and (sh^.fcode='HYP') and (sh^.warp>0) then
    begin SubspaceMove:=Yes; Exit end;
    if Chunnel and (sh^.warp=0) and IsShipFunc(sh^,hfChunneling) then
    begin
      fcs:=sh^.fcode;
      while (Length(fcs)>0) and (fcs[Length(fcs)]=' ') do Delete(fcs,Length(fcs),1);
      Val(fcs,tgt,code);
      if (fcs<>'') and (code=0) and (tgt>=1) and (tgt<=NUM_SHIPS) then
        if TTurn^.data^.ship[tgt]<>nil then SubspaceMove:=Yes;
    end;
  end;

{ 4.1.62: ship n (any owner) wants to move away from a field of another owner
  and is lighter than its strength: held.  Own ships: their waypoint; foreign
  ships: their heading as seen.  by = the interdictor }
function HeldBy (n:int; var by:int) : boolean;
  var sh,o : sptr;
      i : int;
      r,st : longint;
      sure : boolean;
      d0,d1,hm : long;
      tx,ty : int;
  begin
    HeldBy:=No; by:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.hull<1) or (sh^.hull>NUM_HULLS) then Exit;
    if SubspaceMove(n) then Exit;
    if sh^.warp<=0 then Exit;
    if sh^.owner=player then
    begin
      if (sh^.mission=-1) or ((sh^.wx=0) and (sh^.wy=0)) or (Abs(sh^.wx)>=5000) or (Abs(sh^.wy)>=5000) then Exit;
      tx:=sh^.x+sh^.wx; ty:=sh^.y+sh^.wy;
    end
    else begin
      if (sh^.mission<>-1) or (sh^.when<>TTurn^.turn) then Exit;     { heading not seen }
      tx:=sh^.x+Round(sh^.warp*sh^.warp*Sin(sh^.enemy*Pi/180));
      ty:=sh^.y+Round(sh^.warp*sh^.warp*Cos(sh^.enemy*Pi/180));
    end;
    hm:=Hulls[sh^.hull].mass;
    for i:=1 to NUM_SHIPS do
      if (i<>n) and InterdictField(i,r,st,sure) then
      begin
        o:=TTurn^.data^.ship[i];
        if o^.owner=sh^.owner then Continue;
        d0:=Distance(sh^.x,sh^.y,o^.x,o^.y);
        if (d0>r) or (hm>=st) then Continue;
        d1:=Distance(tx,ty,o^.x,o^.y);
        if d1>d0 then begin HeldBy:=Yes; by:=i; Exit end;
      end;
  end;

{ 4.1.62: an own tow inside any interdiction field does not work; the field }
function TowBlockedBy (n:int) : int;
  var sh,o : sptr;
      i : int;
      r,st : longint;
      sure : boolean;
  begin
    TowBlockedBy:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.owner<>player) or (sh^.mission<>7) then Exit;
    for i:=1 to NUM_SHIPS do
      if (i<>n) and InterdictField(i,r,st,sure) then
      begin
        o:=TTurn^.data^.ship[i];
        if Distance(sh^.x,sh^.y,o^.x,o^.y)<=r then begin TowBlockedBy:=i; Exit end;
      end;
  end;

{ 4.1.62: own interdictor i at warp w: radius, strength and how many foreign
  ships seen this turn lie in the field and are lighter (they can only stay
  or come closer) }
function InterdictCatch (i,warp:int; var range,strength:longint) : int;
  var sh : sptr;
      j,n,e : int;
  begin
    InterdictCatch:=0; range:=0; strength:=0;
    sh:=TTurn^.data^.ship[i];
    if (sh=nil) or (warp<1) or (warp>9) then Exit;
    e:=sh^.El; if (e<1) or (e>9) then e:=9;
    if warp>e then warp:=e;
    range:=warp*warp;
    strength:=(long(e)*e*e*e+(warp*warp) div 2) div (warp*warp);
    n:=0;
    with TTurn^.data^ do
      for j:=1 to NUM_SHIPS do
        if (ship[j]<>nil) and (j<>i) and (ship[j]^.owner<>player) and (ship[j]^.owner>0) and
           (ship[j]^.when=TTurn^.turn) and (ship[j]^.hull>=1) and (ship[j]^.hull<=NUM_HULLS) then
          if (Distance(ship[j]^.x,ship[j]^.y,sh^.x,sh^.y)<=range) and (Hulls[ship[j]^.hull].mass<strength) then inc(n);
    InterdictCatch:=n;
  end;

function InterdictInfo (n:int; var txt:string; var col:int) : boolean;
  var sh,o : sptr;
      i,by : int;
      r,st : longint;
      sure : boolean;
      d0,d1,hm : long;
  begin
    InterdictInfo:=No; txt:=''; col:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if sh=nil then Exit;
    if sh^.owner<>player then
    begin               { 4.1.62: a foreign ship in an own field }
      if (sh^.when<>TTurn^.turn) or (sh^.hull<1) or (sh^.hull>NUM_HULLS) then Exit;
      for i:=1 to NUM_SHIPS do
        if (i<>n) and InterdictField(i,r,st,sure) and sure then
        begin
          o:=TTurn^.data^.ship[i];
          if Distance(sh^.x,sh^.y,o^.x,o^.y)>r then Continue;
          if Hulls[sh^.hull].mass<st then
          begin txt:='held by '+NStr0(i)+' (W'+NStr0(o^.warp)+', <'+NStr0(st)+'kt)'; col:=LightRed end
          else begin txt:='in field '+NStr0(i)+', too heavy'; col:=LightGray end;
          InterdictInfo:=Yes; Exit;
        end;
      Exit;
    end;
    if sh^.mission=-1 then Exit;
    if SubspaceMove(n) then Exit;           { 4.1.62: HYP / chunnel pass the field }""", s)
s = lit(f, """          if d1>d0 then
          begin
            if sure then begin txt:='INTERDICTED by '+NStr0(i); col:=LightRed end
            else begin txt:='Interdict? ship '+NStr0(i)+' '+NStr0(r)+'ly'; col:=Yellow end;
            InterdictInfo:=Yes; Exit;
          end;""", """          if d1>d0 then
          begin
            if sure then begin txt:='INTERDICTED by '+NStr0(i); col:=LightRed end
            else begin txt:='Interdict? ship '+NStr0(i)+' '+NStr0(r)+'ly'; col:=Yellow end;
            if IsShipFunc3(sh^,SPC_Cloak,SPC_HardenedCloak,SPC_AdvancedCloak) and ShipIsCloaking(sh^.owner,sh^.mission) then
              txt:=txt+' (cloaked)';           { 4.1.62: held all the same, only not seen }
            InterdictInfo:=Yes; Exit;
          end;""", s)
save(f, s)
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """function HostStep (src:tdptr; tno:int; risk:PRisk) : tdptr;
  var g     : TGlob;""", """{ 4.1.62: a foreign ship (current data) in the field of an own interdictor,
  lighter than its strength, whose move (heading, warp) leads away: held }
function ForeignHeld (i:int) : boolean;
  var s,o : sptr;
      k,tx,ty : int;
      r,st : longint;
      sure : boolean;
      d0 : long;
  begin
    ForeignHeld:=No;
    s:=TTurn^.data^.ship[i];
    if (s=nil) or (s^.hull<1) or (s^.hull>NUM_HULLS) or (s^.warp<=0) then Exit;
    for k:=1 to NUM_SHIPS do
      if (k<>i) and InterdictField(k,r,st,sure) and sure then
      begin
        o:=TTurn^.data^.ship[k];
        d0:=Distance(s^.x,s^.y,o^.x,o^.y);
        if (d0>r) or (Hulls[s^.hull].mass>=st) then Continue;
        tx:=s^.x; ty:=s^.y;
        MoveBy(tx,ty,s^.enemy,s^.warp);
        if Distance(tx,ty,o^.x,o^.y)>d0 then begin ForeignHeld:=Yes; Exit end;
      end;
  end;

function HostStep (src:tdptr; tno:int; risk:PRisk) : tdptr;
  var g     : TGlob;
      towoff : array [1..NUM_SHIPS] of boolean;      {4.1.62: tow stopped by an interdiction field}""", s)
s = lit(f, """      s^.wx:=tx-s^.x; s^.wy:=ty-s^.y;
    end;
    { mines are laid before the ships move }""", """      s^.wx:=tx-s^.x; s^.wy:=ty-s^.y;
    end;
    { 4.1.62: planets.nu interdiction fields - a held own ship stays where it
      is, a tow inside a field does not work (the towed ship stays too) }
    FillChar(towoff,SizeOf(towoff),0);
    for i:=1 to NUM_SHIPS do
    begin
      s:=pre^[i];
      if (s=nil) or (s^.owner<>player) then Continue;
      if HeldBy(i,j) then
      begin
        s^.wx:=0; s^.wy:=0;
        Log('Ship '+NStr0(i)+' held by the interdictor '+NStr0(j));
      end;
      if TowBlockedBy(i)>0 then
      begin
        towoff[i]:=Yes; s^.mission:=0;
        Log('Ship '+NStr0(i)+': tow blocked by the field of '+NStr0(TowBlockedBy(i)));
      end;
    end;
    { mines are laid before the ships move }""", s)
s = lit(f, """    { towing: the tow order stays; the towed ship keeps its own waypoint and warp }
    for i:=1 to NUM_SHIPS do""", """    { 4.1.62: a tow that failed in a field stays ordered for the next turn }
    for i:=1 to NUM_SHIPS do
      if towoff[i] and (pre^[i]<>nil) then
      begin
        pre^[i]^.mission:=7;
        if w^.ship[i]<>nil then w^.ship[i]^.mission:=7;
      end;
    { towing: the tow order stays; the towed ship keeps its own waypoint and warp }
    for i:=1 to NUM_SHIPS do""", s)
s = lit(f, """        if (mission=-1) then
        begin
          MoveBy(x,y,enemy,warp);""", """        if (mission=-1) then
        begin
          if not ForeignHeld(i) then MoveBy(x,y,enemy,warp);    {4.1.62: held by an own field}""", s)
s = lit(f, """    { foreign ships go on along their course }
    for i:=1 to NUM_SHIPS do""", """    { foreign ships go on along their course }
    UseData(w,tno);                     {4.1.62: ForeignHeld reads the current data}
    for i:=1 to NUM_SHIPS do""", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """function WebAltE : boolean;
  var n,w,tx,ty,i,ox,oy : int;
      hs : sptr;
  procedure Say (c:byte; const s1:string);
    begin
      PanClear;
      PanLine(c,s1);
    end;
  begin""", """{ 4.1.62: Alt-E on an own Aggregator Class Interdictor: per warp the radius,
  the mass limit and the foreign ships (seen this turn) the field would hold;
  arrows choose, Enter sets the warp, Esc leaves }
procedure InterdictTable (n:int);
  var hs : sptr;
      k,j,e,xx,yy,nh : int;
      r,st : longint;
      kk : word;
      ln : string;
      s1,s2,s3 : string[6];
  begin
    hs:=TTurn^.data^.ship[n];
    e:=hs^.El; if (e<1) or (e>9) then e:=9;
    k:=hs^.warp; if (k<1) or (k>e) then k:=e;
    repeat
      DrawMap(Yes);
      InterdictCatch(n,k,r,st);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(hs^.x,hs^.y,xx,yy);
      SetColor(White);
      DrawWCircle(xx,yy,r*ratio2 div ratio1);
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      PanClear;
      PanLine(Yellow,'Interdict field');
      PanLine(LightGray,'W   ly    kt held');
      for j:=1 to e do
      begin
        nh:=InterdictCatch(n,j,r,st);
        Str(r:3,s1); Str(st:5,s2); Str(nh:3,s3);
        ln:=NStr0(j)+' '+s1+' '+s2+'  '+s3;
        PanLine(IIF(j=k,White,DarkGray),ln);
      end;
      if hs^.mission<>34 then PanLine(LightRed,'mission is not Interdict');
      if hs^.fuel<=0 then PanLine(LightRed,'no fuel');
      PanLine(LightGray,'Up/Down: warp');
      PanLine(LightGray,'Enter: set, Esc');
      kk:=ReadKey;
      case kk of
        $4800,$4B00 : if k>1 then dec(k);
        $5000,$4D00 : if k<e then inc(k);
      end;
    until (kk=13) or (kk=27);
    PanClear;
    if kk=13 then
    begin
      hs^.warp:=k;
      ChangeData(Sh,n);
    end;
    DrawMap(Yes);
    force:=n or LockS;
    ForceKey:=13;
  end;

function WebAltE : boolean;
  var n,w,tx,ty,i,ox,oy : int;
      hs : sptr;
      r,st : longint;
      sure : boolean;
  procedure Say (c:byte; const s1:string);
    begin
      PanClear;
      PanLine(c,s1);
    end;
  begin""", s)
s = lit(f, """    if IonFixed(n+10000,ox,oy) then Exit;
    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);""", """    if IonFixed(n+10000,ox,oy) then Exit;
    if NuHullInterdictor(hs^.hull) then                          {4.1.62: the field table}
    begin
      WebAltE:=Yes;
      InterdictTable(n);
      Exit;
    end;
    for i:=1 to NUM_SHIPS do                                     {4.1.62: held by a foreign field}
      if (i<>n) and InterdictField(i,r,st,sure) then
        if (TTurn^.data^.ship[i]^.owner<>player) and
           (Distance(hs^.x,hs^.y,TTurn^.data^.ship[i]^.x,TTurn^.data^.ship[i]^.y)<=r) and
           (Hulls[hs^.hull].mass<st) then
        begin
          WebAltE:=Yes;
          Say(LightRed,'In the field of ship '+NStr0(i)+' ('+NStr0(r)+' ly, <'+NStr0(st)+' kt'+Copy(', assumed',1,10*Ord(not sure))+
              '): the ship can only stay or come closer - escape points do not help. Out: hyperjump (HYP) or a chunnel.');
          Exit;
        end;
    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);""", s)
s = lit(f, """            if ifsure then DrawWCircle(xx,yy,ifr*ratio2 div ratio1)
                      else DashDotWCircle(xx,yy,ifr*ratio2 div ratio1);
          end;""", """            if ifsure then DrawWCircle(xx,yy,ifr*ratio2 div ratio1)
                      else DashDotWCircle(xx,yy,ifr*ratio2 div ratio1);
            if (ship[i]^.owner=player) and ifsure and showS then        {4.1.62: the foreign ships it holds}
              for l0:=1 to NUM_SHIPS do
                if (ship[l0]<>nil) and (ship[l0]^.owner<>player) and (ship[l0]^.owner>0) and (ship[l0]^.when=turn) and
                   (ship[l0]^.hull>=1) and (ship[l0]^.hull<=NUM_HULLS) then
                  if (Distance(ship[l0]^.x,ship[l0]^.y,ship[i]^.x,ship[i]^.y)<=ifr) and (Hulls[ship[l0]^.hull].mass<ifs) then
                  begin
                    Abs2Scr(ship[l0]^.x,ship[l0]^.y,xx,yy);
                    SetColor(LightRed);
                    Circle(xx,yy,5);
                  end;
          end;""", s)
save(f, s)
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """    if GrMode then
    begin
          CloseGraph;""", """    if GrMode then
    begin
          PortBeforeCloseGraph;        {4.1.62: the refresh thread stops first}
          CloseGraph;""", s)
s = lit(f, "uses    NuGame, {4.1.1}", "uses    PortWin, NuGame, {4.1.1}", s)
save(f, s)

# ---- 4.1.63: sweep chooser: warnings instead of refusals, all fields at the
#      pointer, Ctrl-Enter / double click, distance mode ends; panel text one
#      character further right
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """      if Length(t)<=19 then begin w:=t; t:='' end
      else begin
        p:=20; while (p>1) and (t[p]<>' ') do dec(p);
        if p<=1 then p:=20;""", """      if Length(t)<=18 then begin w:=t; t:='' end       {4.1.63: from MX0, 18 characters}
      else begin
        p:=19; while (p>1) and (t[p]<>' ') do dec(p);
        if p<=1 then p:=19;""", s)
s = lit(f, "      if PanY+8<dll-3 then begin SetColor(c); OutTextXY(MX0-8,PanY,w) end;",
           "      if PanY+8<dll-3 then begin SetColor(c); OutTextXY(MX0,PanY,w) end;", s)
s = lit(f, """      WebPS       : array [1..4000] of boolean; { 4.1.61: still in the way after own sweeping }
""", """      WebPS       : array [1..4000] of boolean; { 4.1.61: still in the way after own sweeping }
      WebPF       : array [1..4000] of int;     { 4.1.63: the field of the point }
      FPAppend    : boolean;                    { 4.1.63: FieldPoints adds to the points there are (globals start False) }
""", s)
s = lit(f, """procedure FieldPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b,pass,bl,br : int;
      u0 : long;
      rg,d,rk : double;
      wb,bo,st : boolean;
      t : single;
  begin
    WebPBlocked:=0;
    WebPN:=0;
""", """procedure FieldPoints (h:sptr; w,i:int);
  var cx,cy,r,px,py,k,a,b,pass,bl,br,n0 : int;
      u0 : long;
      rg,d,rk : double;
      wb,bo,st,inI : boolean;
      t : single;
  begin
    if not FPAppend then
    begin
      WebPBlocked:=0;
      WebPN:=0;
    end;
    n0:=WebPN;
""", s)
s = lit(f, """    r:=Trunc(Sqrt(u0))+Trunc(rg)+2;
    for pass:=1 to 2 do
    begin
      if (pass=2) and ((WebPN>0) or not wb) then Break;""", """    r:=Trunc(Sqrt(u0))+Trunc(rg)+2;
    inI:=Sqr(1.0*h^.x-cx)+Sqr(1.0*h^.y-cy)<=u0;       {4.1.63: the ship stands in this field}
    for pass:=1 to 2 do
    begin
      if (pass=2) and ((WebPN>n0) or not wb) then Break;""", s)
s = lit(f, """            if CourseFieldX(h,w,px,py,i,No)<>0 then Continue;
            if not ShortInside(h,w,px,py,i) then Continue;
            bl:=0; br:=0; st:=No;""", """            if not inI and not ShortInside(h,w,px,py,i) then Continue;
            bl:=CourseFieldX(h,w,px,py,i,No); br:=CourseRun; st:=No;      {4.1.63: a warning only}
            if bl<>0 then begin inc(WebPBlocked); st:=CourseFieldX(h,w,px,py,i,Yes)<>0 end;""", s)
s = lit(f, """          WebPC[WebPN]:=bl; WebPR[WebPN]:=br; WebPS[WebPN]:=st;
        end;
    end;
    for a:=2 to WebPN do                      { by the angle }
    begin
      b:=a;
      while (b>1) and (WebPA[b-1]>WebPA[b]) do""", """          WebPC[WebPN]:=bl; WebPR[WebPN]:=br; WebPS[WebPN]:=st;
          WebPF[WebPN]:=i;
        end;
    end;
    for a:=n0+2 to WebPN do                   { by the angle, within this field }
    begin
      b:=a;
      while (b>n0+1) and (WebPA[b-1]>WebPA[b]) do""", s)

# WebChoose: all fields of the list, Ctrl-Enter and double click
s = lit(f, """function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var rk : double;
      k,j,sx,sy,x2,y2,nt,n2 : int;
      d,bd,su,ul : long;
      kk : word;
      c  : byte;
  begin
    WebChoose:=No;
    if (i=0) or not FieldFoe(i) then Exit;
    if (w<1) or (w>9) then w:=9;
    FieldPoints(h,w,i);
    if WebPN=0 then Exit;""", """var   FldN : int;                              { 4.1.63: the fields at the pointer }
      Fld  : array [1..16] of int;

function WebChoose (h:sptr; w:int; var tx,ty:int; i:int) : boolean;
  var rk : double;
      k,j,sx,sy,x2,y2,nt,n2,fi,ax,ay,lk : int;
      d,bd,su,ul : long;
      kk : word;
      c  : byte;
      take : boolean;
      lt : longint;
      fs : string;
  begin
    WebChoose:=No;
    if FldN=0 then begin FldN:=1; Fld[1]:=i end;
    if (w<1) or (w>9) then w:=9;
    WebPBlocked:=0; WebPN:=0;
    FPAppend:=Yes;
    for j:=1 to FldN do
      if FieldFoe(Fld[j]) then FieldPoints(h,w,Fld[j]);
    FPAppend:=No;
    if WebPN=0 then Exit;
    fs:='';
    for j:=1 to FldN do fs:=fs+' '+FieldName(Fld[j]);
    lk:=0; lt:=0; take:=No;""", s)
s = lit(f, """    su:=SweepUnits(h,i);
    WebChoosing:=Yes;
    repeat""", """    WebChoosing:=Yes;
    ClickKeys:=Yes;
    repeat
      fi:=WebPF[k];
      su:=SweepUnits(h,fi);""", s)
s = lit(f, """          else if WebPO[j]>0 then c:=LightCyan
          else if FieldIsWeb(i) then c:=Yellow""", """          else if WebPO[j]>0 then c:=LightCyan
          else if FieldIsWeb(WebPF[j]) then c:=Yellow""", s)
s = lit(f, """      if FieldIsWeb(i) then PanLine(Yellow,'Sweep web '+FieldName(i))
                       else PanLine(Yellow,'Sweep mines '+FieldName(i));
      PanLine(LightGray,'point '+NStr0(k)+' of '+NStr0(WebPN));""", """      if FieldIsWeb(fi) then PanLine(Yellow,'Sweep web '+FieldName(fi))
                        else PanLine(Yellow,'Sweep mines '+FieldName(fi));
      if FldN>1 then PanLine(LightGray,'fields:'+fs);
      PanLine(LightGray,'point '+NStr0(k)+' of '+NStr0(WebPN));""", s)
s = lit(f, """        ul:=WebUnitsAfter(TTurn^.data^.mines[i]^.units,nt);       { the field when it is swept }
        if not FieldIsWeb(i) then
        begin
          ul:=TTurn^.data^.mines[i]^.units; j:=nt;
          while (j>0) and (ul>0) do begin ul:=DecayMineUnits(ul,No); dec(j) end;
        end;
        if ul>su then PanLine(Yellow,FieldName(i)+': '+NStr0(ul-su)+' units left after the first sweep');
      end;""", """        ul:=WebUnitsAfter(TTurn^.data^.mines[fi]^.units,nt);      { the field when it is swept }
        if not FieldIsWeb(fi) then
        begin
          ul:=TTurn^.data^.mines[fi]^.units; j:=nt;
          while (j>0) and (ul>0) do begin ul:=DecayMineUnits(ul,No); dec(j) end;
        end;
        if ul>su then PanLine(Yellow,FieldName(fi)+': '+NStr0(ul-su)+' units left after the first sweep');
      end;
      if StartField(h)>0 then                                                   {4.1.63: a warning}
        PanLine(LightRed,'the ship stands in '+FieldName(StartField(h))+': the way out may hit');""", s)
s = lit(f, """      PanLine(LightGray,'Enter: take');
      PanLine(LightGray,'Esc: back');
      WheelZoom:=Yes;                   { the wheel zooms here too }
      kk:=ReadKey;
      WheelZoom:=No;""", """      PanLine(LightGray,'Click: choose');
      PanLine(LightGray,'Ctrl-Enter, double click: take');
      PanLine(LightGray,'Esc: back');
      WheelZoom:=Yes;                   { the wheel zooms here too }
      kk:=ReadKey;
      WheelZoom:=No;
      if (kk=13) or (kk=10) then take:=Yes;
      if kk=$FD00 then                  {4.1.63: a click chooses the nearest point; again, or with Ctrl: take}
      begin
        Scr2Abs(MouseX,MouseY,ax,ay);
        j:=k; bd:=MaxLongint;
        for nt:=1 to WebPN do
        begin
          d:=long(WebPX[nt]-ax)*(WebPX[nt]-ax)+long(WebPY[nt]-ay)*(WebPY[nt]-ay);
          if d<bd then begin bd:=d; j:=nt end;
        end;
        if (KbdFlags and KbdCtrl<>0) or ((j=lk) and (MsTimer-lt>=0) and (MsTimer-lt<500)) then take:=Yes;
        k:=j; lk:=j; lt:=MsTimer;
      end;""", s)
s = lit(f, """    until (kk=13) or (kk=27);
    WebChoosing:=No;
    PanClear;
    if kk=13 then
    begin
      tx:=WebPX[k]; ty:=WebPY[k];
      WebChoose:=Yes;
    end;""", """    until take or (kk=27);
    ClickKeys:=No;
    WebChoosing:=No;
    PanClear;
    if take then
    begin
      tx:=WebPX[k]; ty:=WebPY[k];
      WebChoose:=Yes;
    end;""", s)

# WebAltE: all fields at the pointer; distance mode ends after taking
s = lit(f, """    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);
    if i=0 then i:=FieldAt(tx,ty,No);
    if i=0 then Exit;
    WebAltE:=Yes;
    if not FieldFoe(i) then begin Say(Yellow,'Web '+FieldName(i)+': your race is not caught in it'); Exit end;""", """    Scr2Abs(MouseX,MouseY,tx,ty);
    w:=hs^.warp; if (w<1) or (w>9) then w:=9;
    i:=FieldAt(tx,ty,Yes);
    if i=0 then i:=FieldAt(tx,ty,No);
    if i=0 then Exit;
    WebAltE:=Yes;
    if not FieldFoe(i) then begin Say(Yellow,'Web '+FieldName(i)+': your race is not caught in it'); Exit end;
    FldN:=1; Fld[1]:=i;                                          {4.1.63: every foreign field at the pointer}
    for ox:=1 to NUM_MINES do
      if (ox<>i) and FieldFoe(ox) and (FldN<16) then
        with TTurn^.data^.mines[ox]^ do
          if Sqr(1.0*tx-x)+Sqr(1.0*ty-y)<=units then begin inc(FldN); Fld[FldN]:=ox end;""", s)
s = lit(f, """    if WebChoose(hs,w,tx,ty,i) then
    begin
      hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
      if hs^.warp=0 then hs^.warp:=w;
      ChangeData(Sh,n);
      DrawMap(Yes);""", """    if WebChoose(hs,w,tx,ty,i) then
    begin
      FldN:=0;
      hs^.wx:=tx-hs^.x; hs^.wy:=ty-hs^.y;
      if hs^.warp=0 then hs^.warp:=w;
      ChangeData(Sh,n);
      if distlock<>0 then begin distlock:=0; Clear(483,dll-1,639,479) end;   {4.1.63: the distance mode ends}
      DrawMap(Yes);""", s)
s = lit(f, """    else begin
      DrawMap(Yes);
      if WebPN=0 then""", """    else begin
      FldN:=0;
      DrawMap(Yes);
      if WebPN=0 then""", s)
save(f, s)

f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, """      Say(m,'<- -> choose   Enter set   Esc cancel');
      kk:=ReadKey;
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=EscN;
        $4D00,$5000 : if k<EscN then inc(k) else k:=1;
      end;
    until (kk=13) or (kk=27);
    if kk=13 then
    begin""", """      Say(m,'<- -> choose   Ctrl-Enter set   Esc cancel');
      kk:=ReadKey;
      case kk of
        $4B00,$4800 : if k>1 then dec(k) else k:=EscN;
        $4D00,$5000 : if k<EscN then inc(k) else k:=1;
      end;
    until (kk=13) or (kk=10) or (kk=27);
    if (kk=13) or (kk=10) then
    begin
      if distlock<>0 then distlock:=0;                {4.1.63: the distance mode ends}""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.62';", "Version = '4.1.63';", s)
save(f, s)
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "      if distlock<>0 then distlock:=0;                {4.1.63: the distance mode ends}",
           "      if distlock<>0 then begin distlock:=0; Clear(483,dll-1,639,479) end;   {4.1.63: the distance mode ends}", s)
save(f, s)

# ---- 4.1.63: VPA64SCRn.INI field by field (reading it into the typed
#      constants from ratioN on wrote over helpscr, so F1 opened a wrong page)
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """procedure Help;
procedure WriteFCode""", """procedure Help;
var       ScrBuf : VPAScr;                {4.1.63}
procedure ScrToBuf;
procedure ScrFromBuf;
procedure WriteFCode""", s)
s = lit(f, """procedure Help;
  var   mx,my   : int;""", """procedure ScrToBuf;               {4.1.63}
  begin
    FillChar(ScrBuf,SizeOf(ScrBuf),0);
    ScrBuf.ratioN:=ratioN; ScrBuf.x0:=x0; ScrBuf.y0:=y0;
    ScrBuf.showS:=ord(showS); ScrBuf.showE:=ord(showE); ScrBuf.showM:=ord(showM); ScrBuf.showI:=ord(showI);
    ScrBuf.showU:=ord(showU); ScrBuf.showA:=ord(showA); ScrBuf.showT:=ord(showT); ScrBuf.showP:=ord(showP);
    ScrBuf.showG:=ord(showG); ScrBuf.showL:=ord(showL); ScrBuf.showX:=ord(showX); ScrBuf.showC:=ord(showC);
    ScrBuf.showF:=ord(showF); ScrBuf.showY:=showY; ScrBuf.showW:=showW; ScrBuf.showN:=ord(showN);
    ScrBuf.showV:=ord(showV); ScrBuf.res3:=showR3; ScrBuf.res4:=showR4; ScrBuf.res5:=showR5;
  end;

procedure ScrFromBuf;             {4.1.63}
  begin
    ratioN:=ScrBuf.ratioN; x0:=ScrBuf.x0; y0:=ScrBuf.y0;
    showS:=ScrBuf.showS<>0; showE:=ScrBuf.showE<>0; showM:=ScrBuf.showM<>0; showI:=ScrBuf.showI<>0;
    showU:=ScrBuf.showU<>0; showA:=ScrBuf.showA<>0; showT:=ScrBuf.showT<>0; showP:=ScrBuf.showP<>0;
    showG:=ScrBuf.showG<>0; showL:=ScrBuf.showL<>0; showX:=ScrBuf.showX<>0; showC:=ScrBuf.showC<>0;
    showF:=ScrBuf.showF<>0; showY:=ScrBuf.showY; showW:=ScrBuf.showW; showN:=ScrBuf.showN<>0;
    showV:=ScrBuf.showV<>0; showR3:=ScrBuf.res3; showR4:=ScrBuf.res4; showR5:=ScrBuf.res5;
  end;

procedure Help;
  var   mx,my   : int;""", s)
save(f, s)
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "  BlockRead(f,ratioN,SizeOf(VPAScr)-2);", "  BlockRead(f,ScrBuf,SizeOf(VPAScr)-2); if (ScrBuf.ratioN>=1) and (ScrBuf.ratioN<=NRatios) then ScrFromBuf; helpscr:=0;   {4.1.63}", s)
save(f, s)
f = 'vpa/vpaexit.pas'; s = load(f)
s = lit(f, "    BlockWrite(f,ratioN,SizeOf(VPAScr)-2);", "    ScrToBuf; BlockWrite(f,ScrBuf,SizeOf(VPAScr)-2);   {4.1.63}", s)
save(f, s)
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, "        $3B00 : begin helpscr:=HelpSimPage; Help; end;",
           "        $3B00 : begin i:=helpscr; helpscr:=HelpSimPage; ClearDevice; Help; helpscr:=i; ClearDevice; Draw end;   {4.1.63}", s)
save(f, s)
f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, """    if SimStart then DrawMap(Yes);     {4.1.48: the check of the plan}""",
           """    if SimStart then DrawMap(Yes)      {4.1.48: the check of the plan}
    else DrawMap(Yes);                 {4.1.63: the start line goes}""", s)
save(f, s)

# ---- 4.1.64: the compare page also without a simulation: the changes since
#      the turn before; the plan rows first, a line, then the changes; Enter
#      goes to the object, T takes over the selected
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """type  TRow = record
               kind  : byte;       { 1 ship, 2 planet }""", """type  TRow = record
               kind  : byte;       { 1 ship, 2 planet, 3 mine field (4.1.64), 0 a line (4.1.64) }""", s)
s = lit(f, """procedure DoTakeover (all:boolean);""", """{ 4.1.64: the changes of the real turn against the turn before }
procedure BuildChanges (now,old:tdptr; first:int);
  var i,p,j : int;
      a,r : sptr;
      pa,pr : pptr;
      ma,mr : mptr;
      d,score : long;
      s : string;
      tmp : TRow;
  procedure Add (var s:string; const what:string; v:long);
    begin
      if v<>0 then s:=s+what+' '+Sgn(v)+' ';
    end;
  begin
    for i:=1 to NUM_SHIPS do
    begin
      a:=old^.ship[i]; r:=now^.ship[i];
      if (a<>nil) and ((a^.owner<>player) or (a^.when<>today-1)) then a:=nil;
      if (r<>nil) and ((r^.owner<>player) or (r^.when<>today)) then r:=nil;
      if (a=nil) and (r=nil) then Continue;
      if a=nil then begin AddRow(1,i,800,No,'new ship'); Continue end;
      if r=nil then begin AddRow(1,i,1000,No,'gone'); Continue end;
      s:='';
      d:=Round(Sqrt(Sqr(1.0*(r^.x-a^.x))+Sqr(1.0*(r^.y-a^.y))));
      if d<>0 then s:=s+'moved '+NStr0(d)+'ly ';
      score:=d;
      Add(s,'fuel',long(r^.fuel)-a^.fuel);        inc(score,Abs(long(r^.fuel)-a^.fuel));
      Add(s,'Tr',long(r^.T)-a^.T);                inc(score,Abs(long(r^.T)-a^.T));
      Add(s,'Du',long(r^.D)-a^.D);                inc(score,Abs(long(r^.D)-a^.D));
      Add(s,'Mo',long(r^.M)-a^.M);                inc(score,Abs(long(r^.M)-a^.M));
      Add(s,'sup',long(r^.Sup)-a^.Sup);           inc(score,Abs(long(r^.Sup)-a^.Sup));
      Add(s,'clans',long(r^.colonists)-a^.colonists); inc(score,Abs(long(r^.colonists)-a^.colonists));
      Add(s,'MC',long(r^.credits)-a^.credits);    inc(score,Abs(long(r^.credits)-a^.credits) div 10);
      if (r^.TFnum>=0) and (a^.TFnum>=0) then
      begin Add(s,IIFS(r^.bays>0,'ftr','torps'),long(r^.TFnum)-a^.TFnum); inc(score,Abs(long(r^.TFnum)-a^.TFnum)) end;
      Add(s,'damage',long(r^.damage)-a^.damage);  inc(score,Abs(long(r^.damage)-a^.damage)*5);
      Add(s,'crew',long(r^.crew)-a^.crew);        inc(score,Abs(long(r^.crew)-a^.crew) div 10);
      if s='' then Continue;
      AddRow(1,i,score,No,s);
    end;
    for p:=1 to NUM_PLANETS do
    begin
      pa:=old^.planet[p]; pr:=now^.planet[p];
      if (pa<>nil) and ((pa^.owner<>player) or (pa^.when<>today-1)) then pa:=nil;
      if (pr<>nil) and ((pr^.owner<>player) or (pr^.when<>today)) then pr:=nil;
      if (pa=nil) and (pr=nil) then Continue;
      if pa=nil then begin AddRow(2,p,800,No,'new planet'); Continue end;
      if pr=nil then begin AddRow(2,p,1000,No,'lost'); Continue end;
      s:='';
      Add(s,'clans',long(pr^.colonists)-pa^.colonists); score:=Abs(long(pr^.colonists)-pa^.colonists) div 10;
      Add(s,'MC',long(pr^.funds)-pa^.funds);      inc(score,Abs(long(pr^.funds)-pa^.funds) div 10);
      Add(s,'sup',long(pr^.supplies)-pa^.supplies); inc(score,Abs(long(pr^.supplies)-pa^.supplies) div 10);
      Add(s,'N',long(pr^.N)-pa^.N);               inc(score,Abs(long(pr^.N)-pa^.N) div 10);
      Add(s,'T',long(pr^.T)-pa^.T);               inc(score,Abs(long(pr^.T)-pa^.T) div 10);
      Add(s,'D',long(pr^.D)-pa^.D);               inc(score,Abs(long(pr^.D)-pa^.D) div 10);
      Add(s,'M',long(pr^.M)-pa^.M);               inc(score,Abs(long(pr^.M)-pa^.M) div 10);
      d:=long(pr^.mines)+pr^.factories+pr^.defense-(long(pa^.mines)+pa^.factories+pa^.defense);
      Add(s,'struct.',d);                         inc(score,Abs(d));
      Add(s,'happy',long(pr^.Cstat)-pa^.Cstat);   inc(score,Abs(long(pr^.Cstat)-pa^.Cstat)*2);
      if (pr^.natives>=0) and (pa^.natives>=0) then
      begin Add(s,'natives',long(pr^.natives)-pa^.natives); inc(score,Abs(long(pr^.natives)-pa^.natives) div 10) end;
      if s='' then Continue;
      AddRow(2,p,score,No,s);
    end;
    for i:=1 to NUM_MINES do
    begin
      ma:=old^.mines[i]; mr:=now^.mines[i];
      if (ma<>nil) and (ma^.when<>today-1) then ma:=nil;
      if (mr<>nil) and (mr^.when<>today) then mr:=nil;
      if (ma=nil) and (mr=nil) then Continue;
      if (ma<>nil) and (mr<>nil) and (ma^.owner<>mr^.owner) then ma:=nil;
      if ma=nil then
      begin
        if mr^.owner=player then AddRow(3,i,300,No,'new, '+NStr0(mr^.units)+' units')
        else AddRow(3,i,600,No,'new, '+NStr0(mr^.units)+' units ('+IIFS(mr^.web and 1=1,'web','mines')+')');
        Continue;
      end;
      if mr=nil then
      begin
        if old^.mines[i]^.owner=player then AddRow(3,i,300,No,'gone') else AddRow(3,i,100,No,'not seen any more');
        Continue;
      end;
      d:=mr^.units-ma^.units;
      if d=0 then Continue;
      AddRow(3,i,Abs(d) div 20,No,'units '+Sgn(d)+' ('+NStr0(mr^.units)+', r '+NStr0(Trunc(Sqrt(1.0*mr^.units)))+')');
    end;
    for i:=first to NRows-1 do
      for j:=i+1 to NRows do
        if Rows^[j].score>Rows^[i].score then
        begin tmp:=Rows^[i]; Rows^[i]:=Rows^[j]; Rows^[j]:=tmp end;
  end;

procedure DoTakeover (all:boolean);""", s)
s = lit(f, """    for i:=1 to NRows do
      if all or Rows^[i].sel then
        if Rows^[i].kind=1 then SelS^[Rows^[i].id]:=Yes else SelP^[Rows^[i].id]:=Yes;""",
"""    for i:=1 to NRows do
      if (all or Rows^[i].sel) and Rows^[i].orders then                {4.1.64: only plan rows}
        if Rows^[i].kind=1 then SelS^[Rows^[i].id]:=Yes else if Rows^[i].kind=2 then SelP^[Rows^[i].id]:=Yes;""", s)
s = lit(f, """procedure SimComparePage (auto:boolean);
  const Y0 = 40; LH = 10; NV = 40;
  var top,cur,i,n : int;
      k : word;
      done,took : boolean;
      s : string;""", """procedure SimComparePage (auto:boolean);
  const Y0 = 40; LH = 10; NV = 40;
  var top,cur,i,n : int;
      k : word;
      done,took : boolean;
      s : string;
      nowD,oldD : tdptr;              {4.1.64: the changes since the turn before}
      tp : tptr;
      plan : boolean;
      nplan : int;""", s)
s = lit(f, """      SetColor(White);
      OutTextXY(0,0,'S I M U L A T I O N   turn '+NStr0(today)+' - the plan of turn '+NStr0(today-1));
      SetColor(LightGray);
      OutTextXY(0,14,'The differences, the largest first. [x] = take over the planned orders.');
      SetColor(DarkGray);
      OutTextXY(0,26,'    object                             difference to the plan');""",
"""      SetColor(White);
      if plan then
      begin
        OutTextXY(0,0,'S I M U L A T I O N   turn '+NStr0(today)+' - the plan of turn '+NStr0(today-1));
        SetColor(LightGray);
        OutTextXY(0,14,'Plan against the real turn, then the changes since turn '+NStr0(today-1)+'. [x] = take over.');
        SetColor(DarkGray);
        OutTextXY(0,26,'    object                             difference to the plan');
      end
      else begin
        OutTextXY(0,0,'C H A N G E S   turn '+NStr0(today)+' against turn '+NStr0(today-1));
        SetColor(LightGray);
        OutTextXY(0,14,'No plan of the turn before - the changes, the largest first.');
        SetColor(DarkGray);
        OutTextXY(0,26,'    object                             change since the turn before');
      end;""", s)
s = lit(f, """        with Rows^[top+i] do
        begin
          if top+i=cur then
          begin
            SetFillStyle(SolidFill,Blue);
            Bar(0,y-1,639,y+8);
          end;""", """        with Rows^[top+i] do
        if kind=0 then
        begin                                     {4.1.64: the line between plan and changes}
          if top+i=cur then begin SetFillStyle(SolidFill,Blue); Bar(0,y-1,639,y+8) end;
          SetColor(DarkGray);
          Line(0,y+4,30,y+4); Line(40+Length(txt)*8,y+4,639,y+4);
          SetColor(LightGray);
          OutTextXY(36,y,txt);
        end
        else
        begin
          if top+i=cur then
          begin
            SetFillStyle(SolidFill,Blue);
            Bar(0,y-1,639,y+8);
          end;""", s)
s = lit(f, """          SetColor(IIF(kind=1,LightCyan,LightGreen));
          if kind=1 then s:='Ship '+NStr0(id)+' '+ShipName(RealStart^.ship[id])
          else s:='Planet '+NStr0(id)+' '+PlName(id);
          if (kind=1) and (s='Ship '+NStr0(id)+' ') and (PV.S^.ship[id]<>nil) then
            s:=s+ShipName(PV.S^.ship[id]);""", """          SetColor(IIF(kind=1,LightCyan,IIF(kind=2,LightGreen,LightMagenta)));
          if kind=1 then s:='Ship '+NStr0(id)+' '+ShipName(nowD^.ship[id])
          else if kind=2 then s:='Planet '+NStr0(id)+' '+PlName(id)
          else s:='Mines '+NStr0(id);
          if (kind=1) and (s='Ship '+NStr0(id)+' ') and plan and (PV.S^.ship[id]<>nil) then
            s:=s+ShipName(PV.S^.ship[id]);
          if (kind=1) and (s='Ship '+NStr0(id)+' ') and (oldD<>nil) then
            s:=s+ShipName(oldD^.ship[id]);""", s)
s = lit(f, """      if NRows=0 then
      begin
        SetColor(LightGreen);
        OutTextXY(4*8,Y0,'Everything as planned, no orders to take over.');
      end;
      KeyHelp(0,456,'Space','select');
      KeyHelp(16*8,456,'A','take all');
      KeyHelp(30*8,456,'Enter','take the selected');
      KeyHelp(56*8,456,'N/Esc','take nothing');
      KeyHelp(0,468,'Up/Down PgUp/PgDn','move');
      KeyHelp(30*8,468,'F1','help');""", """      if NRows=0 then
      begin
        SetColor(LightGreen);
        if plan then OutTextXY(4*8,Y0,'Everything as planned, no orders to take over.')
        else OutTextXY(4*8,Y0,'No changes.');
      end;
      if plan then
      begin
        KeyHelp(0,456,'Space','select');
        KeyHelp(16*8,456,'A','take all');
        KeyHelp(30*8,456,'T','take the selected');
        KeyHelp(56*8,456,'N/Esc','nothing');
      end
      else KeyHelp(0,456,'Esc','back');
      KeyHelp(0,468,'Up/Down PgUp/PgDn','move');
      KeyHelp(30*8,468,'Enter','go to it');
      KeyHelp(52*8,468,'F1','help');""", s)
s = lit(f, """    if SimActive then begin SimKey(0) end;
    if (not PVHave) or (PV.S=nil) or (PV.E=nil) or (RealStart=nil) then
    begin
      if not auto then
      begin
        Clear(0,468,479,479);
        SetColor(LightRed);
        OutTextXY(0,468,'No simulation of the turn before.');
        ReadKey;
        Clear(0,468,479,479);
      end;
      Exit;
    end;
    MouseOff;
    SetViewPort(0,0,639,479,ClipOn);
    New(Rows);
    BuildRows;
    top:=1; cur:=1; done:=No; took:=No;""", """    if SimActive then begin SimKey(0) end;
    plan:=PVHave and (PV.S<>nil) and (PV.E<>nil) and (RealStart<>nil);
    if plan then nowD:=RealStart else nowD:=TEnd^.data;
    oldD:=nil;
    tp:=TSearch(today-1);
    if (tp<>nil) and ((tp^.data<>nil) or LoadTurnData(tp)) then oldD:=tp^.data;
    if (not plan) and (oldD=nil) then
    begin
      if not auto then
      begin
        Clear(0,468,479,479);
        SetColor(LightRed);
        OutTextXY(0,468,'No turn before to compare with.');
        ReadKey;
        Clear(0,468,479,479);
      end;
      Exit;
    end;
    MouseOff;
    SetViewPort(0,0,639,479,ClipOn);
    New(Rows);
    NRows:=0;
    if plan then BuildRows;
    nplan:=NRows;
    if oldD<>nil then
    begin
      if plan then AddRow(0,0,0,No,'changes since turn '+NStr0(today-1));
      BuildChanges(nowD,oldD,NRows+1);
    end;
    top:=1; cur:=1; done:=No; took:=No;""", s)
s = lit(f, """        ord(' '): if (NRows>0) and Rows^[cur].orders then
                  begin
                    Rows^[cur].sel:=not Rows^[cur].sel;
                    if cur<NRows then inc(cur);
                  end;
        ord('a'),ord('A') : begin DoTakeover(Yes); took:=Yes; done:=Yes end;
        13 : begin
               n:=0;
               for i:=1 to NRows do if Rows^[i].sel then inc(n);
               if n>0 then begin DoTakeover(No); took:=Yes end;
               done:=Yes;
             end;""", """        ord(' '): if (NRows>0) and Rows^[cur].orders then
                  begin
                    Rows^[cur].sel:=not Rows^[cur].sel;
                    if cur<NRows then inc(cur);
                  end;
        ord('a'),ord('A') : if plan then begin DoTakeover(Yes); took:=Yes; done:=Yes end;
        ord('t'),ord('T') : if plan then
             begin
               n:=0;
               for i:=1 to NRows do if Rows^[i].sel and Rows^[i].orders then inc(n);
               if n>0 then begin DoTakeover(No); took:=Yes end;
               done:=Yes;
             end;
        13 : if NRows>0 then                      {4.1.64: to the object}
             with Rows^[cur] do
               if (kind=1) and (TEnd^.data^.ship[id]<>nil) then begin force:=id or LockS; ForceKey:=13; done:=Yes end
               else if (kind=2) and (TEnd^.data^.planet[id]<>nil) then begin force:=id or LockP; ForceKey:=13; done:=Yes end
               else if (kind=3) and (TEnd^.data^.mines[id]<>nil) then begin force:=id or LockM; ForceKey:=13; done:=Yes end;""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.63';", "Version = '4.1.64';", s)
save(f, s)
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """    if not FileThere(SimFileName(SimT0-1)) then Exit;
    FillChar(arr,SizeOf(arr),0);
    if not LoadDB(SimT0-1,arr,SimMax,n,dirty) then Exit;
    if n<1 then Exit;""", """    if havecur then
    begin
      if not FileThere(SimFileName(SimT0-1)) then Exit;
    end
    else if not FileThere(SimFileName(SimT0-1)) then
    begin                                       {4.1.64: a new turn without a plan: the changes}
      if NewTurn then SimComparePage(Yes);
      Exit;
    end;
    FillChar(arr,SizeOf(arr),0);
    if not LoadDB(SimT0-1,arr,SimMax,n,dirty) then begin if NewTurn and not havecur then SimComparePage(Yes); Exit end;
    if n<1 then begin if NewTurn and not havecur then SimComparePage(Yes); Exit end;""", s)
save(f, s)
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """          SetColor(IIF(score>=100,LightRed,IIF(score>=20,Yellow,LightGray)));
          OutTextXY(35*8,y,Copy(txt,1,45));""", """          if top+i>nplan then SetColor(IIF(score>=600,LightRed,IIF(score>=100,Yellow,LightGray)))   {4.1.64: changes}
          else SetColor(IIF(score>=100,LightRed,IIF(score>=20,Yellow,LightGray)));
          OutTextXY(35*8,y,Copy(txt,1,45));""", s)
save(f, s)

# ---- 4.1.64: combat simulator without animation: N fights (1..10000), the averages
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, """var	SimFOn	: boolean;""", """const	VCNum	: byte = 2;             {4.1.64: fights per S without animation: 1,10,100,1000,10000 (index 0..4)}
	VCQuiet	: boolean = False;      {4.1.64: StartCombat draws nothing}
var	SimFOn	: boolean;""", s)
s = lit(f, """    OutTextXY(SettX+8*8,SettY+6*12,'1 9');""", """    OutTextXY(SettX+8*8,SettY+6*12,'1 9');
    OutTextXY(SettX+8,SettY+7*12,'N');                 {4.1.64}""", s)
s = lit(f, """    OutTextXY(SettX+8,SettY+6*12,'Speed ( - )  '+chr(VCSpeed+ord('0')));""",
"""    OutTextXY(SettX+8,SettY+6*12,'Speed ( - )  '+chr(VCSpeed+ord('0')));
    Clear(SettX+14*8,SettY+7*12,639,SettY+7*12+7);
    case VCNum of 0 : s:='1'; 1 : s:='10'; 2 : s:='100'; 3 : s:='1000'; else s:='10000' end;
    OutTextXY(SettX+2*8,SettY+7*12,'o. fights   '+s);   {4.1.64: without animation}""", s)
s = lit(f, """    if not Show then
    begin
      Clear(StartX-3*8,StartY,StartX+11*8-1,StartY+7);
      SetColor(White);
      OutTextXY(StartX-3*8,StartY,'SIMULATING....');
    end;""", """    if not Show and not VCQuiet then
    begin
      Clear(StartX-3*8,StartY,StartX+11*8-1,StartY+7);
      SetColor(White);
      OutTextXY(StartX-3*8,StartY,'SIMULATING....');
    end;""", s)
s = lit(f, """    if not Show then Clear(StartX-3*8,StartY,StartX+11*8-1,StartY+7);
    WriteAtt;
    WriteResult;
    WriteNuNote;                        {4.0.29}""", """    if VCQuiet then Exit;               {4.1.64: many fights, the averages afterwards}
    if not Show then Clear(StartX-3*8,StartY,StartX+11*8-1,StartY+7);
    WriteAtt;
    WriteResult;
    WriteNuNote;                        {4.0.29}""", s)
s = lit(f, """procedure CombatSimulator;
  var	f	: file;""", """{ 4.1.64: without animation S fights N times (each with the next of the
  119 random seeds of the host, and a new Anti-LeftWin draw) and shows
  the averages (sign: a diameter) and how often each side was destroyed
  or captured }
procedure ManyFights (step:int);
  const AVG = #237;                      { the average sign of the font }
  var	n,k,rnd0 : longint;
	lr	: LRType;
	sh,dm,cr,tf : array [LRType] of double;
	des,cap : array [LRType] of longint;
	s,t	: string;
  function F1 (v:double) : string;
    var r : string;
    begin
      Str(v:0:1,r);
      F1:=r;
    end;
  begin
    case VCNum of 0 : n:=1; 1 : n:=10; 2 : n:=100; 3 : n:=1000; else n:=10000 end;
    if (v[Left].name[1]=#0) or (v[Right].name[1]=#0) then Exit;
    if n=1 then begin alw_rnd:=Random(1000); StartCombat(RR+step,No); Exit end;
    for lr:=Left to Right do begin sh[lr]:=0; dm[lr]:=0; cr[lr]:=0; tf[lr]:=0; des[lr]:=0; cap[lr]:=0 end;
    Clear(StartX-3*8,StartY,StartX+11*8-1,StartY+7);
    SetColor(White);
    OutTextXY(StartX-3*8,StartY,'SIMULATING....');
    rnd0:=RR;
    VCQuiet:=True;
    for k:=0 to n-1 do
    begin
      alw_rnd:=Random(1000);
      StartCombat(((rnd0+step*(k+1)-1) mod 119 + 119) mod 119 + 1,No);
      for lr:=Left to Right do
      with d.dd[lr] do
      begin
        sh[lr]:=sh[lr]+d.shld[lr];
        dm[lr]:=dm[lr]+dam;
        cr[lr]:=cr[lr]+crew;
        tf[lr]:=tf[lr]+tfn;
        if pic=ExplPic then inc(des[lr])
        else if pic=SurrPic then inc(cap[lr]);
      end;
      if k and 255=255 then if KeyPressed and (ReadKey=27) then begin n:=k+1; Break end;
    end;
    VCQuiet:=False;
    Clear(StartX-3*8,StartY,StartX+11*8-1,StartY+7);
    WriteAtt;
    ClearResult;
    ClearStats;
    SetColor(_Yellow);
    OutTextXY(ResultX-8,ResultY,AVG+' of '+NStr0(n));
    for lr:=Left to Right do
    begin
      SetColor(White);
      OutTextXY(SX[lr],ResY,'Shield    '+AVG+' : '+F1(sh[lr]/n)+'%');
      OutTextXY(SX[lr],ResY+12,'Damage    '+AVG+' : '+F1(dm[lr]/n)+'%');
      if (lr=Left) or (d.planet=0) then
      begin
        OutTextXY(SX[lr],ResY+2*12,'Crew      '+AVG+' : '+F1(cr[lr]/n));
        if v[lr].bays>0 then OutTextXY(SX[lr],ResY+3*12,'Fighters  '+AVG+' : '+F1(tf[lr]/n))
        else if v[lr].launs>0 then OutTextXY(SX[lr],ResY+3*12,'Torpedoes '+AVG+' : '+F1(tf[lr]/n));
      end;
      SetColor(LightGray);
      Str(100.0*des[lr]/n:5:1,s);
      Str(100.0*cap[lr]/n:5:1,t);
      if (lr=Right) and (d.planet<>0) then
        OutTextXY(SX[lr],ResY+6*12,'Captured    : '+NStr0(des[lr]+cap[lr])+' ('+s+'%)')
      else begin
        OutTextXY(SX[lr],ResY+5*12,'Destroyed   : '+NStr0(des[lr])+' ('+s+'%)');
        OutTextXY(SX[lr],ResY+6*12,'Captured    : '+NStr0(cap[lr])+' ('+t+'%)');
      end;
    end;
    result:=On;
  end;

procedure CombatSimulator;
  var	f	: file;""", s)
s = lit(f, """	ord('s'): begin
		    alw_rnd:=Random(1000);
		    StartCombat(RR+1,VCSet and 2=0);
		  end;
	ord('S'): begin
		    alw_rnd:=Random(1000);
		    StartCombat(RR-1,VCSet and 2=0);
		  end;""", """	ord('s'): if VCSet and 2<>0 then ManyFights(1)        {4.1.64: without animation N fights}
		  else begin
		    alw_rnd:=Random(1000);
		    StartCombat(RR+1,VCSet and 2=0);
		  end;
	ord('S'): if VCSet and 2<>0 then ManyFights(-1)
		  else begin
		    alw_rnd:=Random(1000);
		    StartCombat(RR-1,VCSet and 2=0);
		  end;
	ord('n'),ord('N'): begin VCNum:=(VCNum+1) mod 5; WriteAtt end;   {4.1.64}""", s)
save(f, s)

# ---- 4.1.64: build screen: the ship limit of planets.nu (Planets Limit Ships)
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """    last:=l;

    ExtFeatBuildingWriteCalcHook(Hn,En,blW,Wn,blT,Tn);
""", """    last:=l;
    if Addon.NU then PlsLimitNote;        {4.1.64}

    ExtFeatBuildingWriteCalcHook(Hn,En,blW,Wn,blT,Tn);
""", s)
i = s.index("    last:=l;\n    if Addon.NU then PlsLimitNote;")
j = s.rindex("\nprocedure ", 0, i)
s = s[:j] + """
{ 4.1.64: planets.nu with a ship limit per player (shiplimittype<>0):
  limit = max(plsminships, own planets*plsshipsperplanet + plsextraships);
  the host builds nothing while the own ships reach it }
procedure PlsLimitNote;
  var i,ns,np,lim : longint;
  begin
    if NuSetInt('shiplimittype')=0 then Exit;
    ns:=0; np:=0;
    with TTurn^.data^ do
    begin
      for i:=1 to NUM_SHIPS do
        if (ship[i]<>nil) and (ship[i]^.owner=player) and (ship[i]^.when=turn) then inc(ns);
      for i:=1 to NUM_PLANETS do
        if (planet[i]<>nil) and (planet[i]^.owner=player) and (planet[i]^.when=turn) then inc(np);
    end;
    lim:=np*NuSetInt('plsshipsperplanet')+NuSetInt('plsextraships');
    if lim<NuSetInt('plsminships') then lim:=NuSetInt('plsminships');
    if ns<lim then Exit;
    TextAttr:=LightRed;
    WriteXY(24,StY,'Ships '+NStr0(ns)+', limit '+NStr0(lim)+': no build');
  end;
""" + s[j:]
save(f, s)

# ---- 4.1.65: build yard: "-" never sells what the build order of the base needs
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """function BuildPart (n:int) : boolean;
  var   k       : byte;
  begin
    BuildPart:=No;
    k:=bldN[j];
    with lbase^ do
    case j of
      bldH      : begin
                    n:=Max(n,b0.HH[k]-HH[k]);""", """function BuildPart (n:int) : boolean;
  var   k       : byte;
        need    : int;          {4.1.65: parts the build order of the base needs}
  begin
    BuildPart:=No;
    k:=bldN[j];
    need:=0;
    with lbase^ do
      if (cHl>=1) and (cHl<=20) and (RaceHull[myrace,cHl]>=1) then
        case j of
          bldH : if k=cHl then need:=1;
          bldE : if k=cEl then need:=Hulls[RaceHull[myrace,cHl]].engines;
          bldW : if k=cWl then need:=cWn;
          bldT : if k=cTl then need:=cTn;
        end;
    with lbase^ do
    case j of
      bldH      : begin
                    n:=Max(n,b0.HH[k]-HH[k]);
                    if n<0 then n:=Min(0,Max(n,need-HH[k]));""", s)
s = lit(f, """                    n:=Max(n,b0.EE[k]-EE[k]);""", """                    n:=Max(n,b0.EE[k]-EE[k]);
                    if n<0 then n:=Min(0,Max(n,need-EE[k]));""", s)
s = lit(f, """                    n:=Max(n,b0.WW[k]-WW[k]);""", """                    n:=Max(n,b0.WW[k]-WW[k]);
                    if n<0 then n:=Min(0,Max(n,need-WW[k]));""", s)
s = lit(f, """                    n:=Max(n,b0.LL[k]-LL[k]);""", """                    n:=Max(n,b0.LL[k]-LL[k]);
                    if n<0 then n:=Min(0,Max(n,need-LL[k]));""", s)
save(f, s)

# ---- 4.1.65: the place of a VCR from the VCR itself (the object table of
#      the messages counts messages, not VCRs: planet 24 became ship 24)
f = 'vpa/messages.pas'; s = load(f)
s = lit(f, """    msgvcr:=n;
    Seek(g,objoffs);
    for i:=1 to nm[m_In] do
    begin
      BlockRead(g,oo,4);
      if oo[2]=n then begin msgobj:=oo[1]; Break end;
    end;
    if msgobj=0 then
    with vcr do""", """    msgvcr:=n;
    msgobj:=0;
    with vcr do""", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """             and not WebChoosing then                                   {4.1.57}""",
           """             and not WebChoosing and False then                         {4.1.57; 4.1.65: only in the Alt-E chooser}""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.64';", "Version = '4.1.65';", s)
save(f, s)

# ==== 4.1.66: the collected points (BACKLOG 1-11) ====
# -- 4: the line under the titles on the right goes to the right edge
for f in ['vpa/scores.pas', 'vpa/extfeat.pas']:
    s = load(f)
    n0 = s.count("637-8,9);") + s.count("637-16,9);")
    s = s.replace("Line(640-22*8,9,637-8,9);", "Line(640-22*8,9,639,9);")
    s = s.replace("Line(640-20*8,9,637-8,9);", "Line(640-20*8,9,639,9);")
    s = s.replace("Line(640-12*8,9,637-16,9);", "Line(640-12*8,9,639,9);")
    s = s.replace("Line(640-18*8,9,637-8,9);", "Line(640-18*8,9,639,9);")
    s = s.replace("Line(640-16*8,9,637-8,9);", "Line(640-16*8,9,639,9);")
    assert s.count("637-8,9);") + s.count("637-16,9);") == 0, f
    save(f, s)

# -- 5: player page: no "[I]", the date under the line
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "        OutTextXY(4,468,'Fetched '+PProfDate+' from planets.nu - update: VPA64 Suite [I]');",
           "        OutTextXY(639-Length('Fetched '+PProfDate)*8,31,'Fetched '+PProfDate);   {4.1.66}", s)
s = lit(f, "        OutTextXY(4,44,'No player profiles yet - the VPA64 Suite [I] fetches them');",
           "        OutTextXY(4,44,'No player profiles yet - the VPA64 Suite fetches them');", s)
save(f, s)

# -- 10: no compare page at the start; a line in the start screen
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """function  SimStart : boolean;          { at the start; Yes if the compare page was shown }""",
"""function  SimStart : boolean;          { at the start; 4.1.66: never shows the page, sets StartHint }
var   StartHint : byte;                { 4.1.66: 1 = a plan of the turn before (Alt-S), 2 = changes (Alt-S) }
procedure DrawStartHint;""", s)
s = lit(f, """function SimStart : boolean;
  var n,dirty,k : int;""", """procedure DrawStartHint;               {4.1.66}
  begin
    if StartHint=0 then Exit;
    SetViewPort(0,0,639,479,ClipOn);
    SetColor(Yellow);
    if StartHint=1 then OutTextXY(MX0,32*8+42,' Sim plan: Alt-S')
    else OutTextXY(MX0,32*8+42,' Changes:  Alt-S');
  end;

function SimStart : boolean;
  var n,dirty,k : int;""", s)
s = lit(f, """    else if not FileThere(SimFileName(SimT0-1)) then
    begin                                       {4.1.64: a new turn without a plan: the changes}
      if NewTurn then SimComparePage(Yes);
      Exit;
    end;
    FillChar(arr,SizeOf(arr),0);
    if not LoadDB(SimT0-1,arr,SimMax,n,dirty) then begin if NewTurn and not havecur then SimComparePage(Yes); Exit end;
    if n<1 then begin if NewTurn and not havecur then SimComparePage(Yes); Exit end;
    PV:=arr[1];
    PVHave:=Yes;
    RealStart:=CopyTD(TEnd^.data);""", """    else if not FileThere(SimFileName(SimT0-1)) then
    begin                                       {4.1.66: only the hint in the start screen}
      if TSearch(today-1)<>nil then StartHint:=2;
      Exit;
    end;
    if TSearch(today-1)<>nil then StartHint:=2;
    FillChar(arr,SizeOf(arr),0);
    if not LoadDB(SimT0-1,arr,SimMax,n,dirty) then Exit;
    if n<1 then Exit;
    PV:=arr[1];
    PVHave:=Yes;
    if not havecur then StartHint:=1;
    RealStart:=CopyTD(TEnd^.data);""", s)
s = lit(f, """    SimN:=n-1;
    SimDirty:=1;
    SimComparePage(Yes);
    SimStart:=Yes;""", """    SimN:=n-1;
    SimDirty:=1;
    SimStart:=Yes;                             {4.1.66: the page waits for Alt-S}""", s)
save(f, s)
f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, """    if SimStart then DrawMap(Yes)      {4.1.48: the check of the plan}
    else DrawMap(Yes);                 {4.1.63: the start line goes}""", """    if SimStart then DrawMap(Yes)      {4.1.48: the check of the plan}
    else DrawMap(Yes);                 {4.1.63: the start line goes}
    DrawStartHint;                     {4.1.66: in the start screen, not the page}""", s)
save(f, s)

# -- 6: F10 / NU table and Alt-D hand in hand
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """var	ScoreJump	: word;     {4.1.39: the screen to go to after this one}""",
"""var	ScoreJump	: word;     {4.1.39: the screen to go to after this one}
	ScoreOpenNu	: boolean;  {4.1.66: F10 opens the NU table straight away}
	NuChatJump	: int;      {4.1.66: Alt-D opens the mail page of this race}""", s)
s = lit(f, """	{Total:  PPP(+19)BBB(+11) CCC(+19) FFF(+19)  Total ships: AAA(+12)}
      end;
      chh:=ReadKey;
      case chh of
	ord('n'),ord('N')       {4.1.22}
		: if Addon.NU and NuInfo then begin NuTable; DrawFirst end;""", """	{Total:  PPP(+19)BBB(+11) CCC(+19) FFF(+19)  Total ships: AAA(+12)}
      end;
      if ScoreOpenNu then begin ScoreOpenNu:=No; chh:=ord('n') end   {4.1.66: back from Alt-D}
      else chh:=ReadKey;
      case chh of
	ord('n'),ord('N')       {4.1.22}
		: if Addon.NU and NuInfo then
		  begin
		    NuTable;
		    if ScoreJump<>0 then chh:=27 else DrawFirst;      {4.1.66: Enter - to Alt-D}
		  end;""", s)
s = lit(f, """      if k=$2000 then NuDiplomacy else WriteScores;""",
"""      if k=$2000 then NuDiplomacy
      else begin
        ScoreOpenNu:=(k=ord('N'));          {4.1.66: N/F10 in Alt-D - back to the NU table}
        WriteScores;
      end;""", s)
s = lit(f, """    DrawAll;
    repeat
      chh:=ReadKey;
      if chh=$4400 then begin ScoreJump:=$4400; chh:=27 end;   {4.1.39: F10 - the scores}""",
"""    DrawAll;
    if NuChatJump>0 then                        {4.1.66: from the NU table: straight to the mail page}
    begin
      for i:=1 to rows do if row[i]=NuChatJump then cur:=i;
      NuChatJump:=0;
      DrawAll;
      if row[cur]<>player then begin Chat(row[cur]); if ScoreJump=0 then begin ChScan(row[cur]); DrawAll end end;
    end;
    if ScoreJump<>0 then chh:=27 else
    repeat
      chh:=ReadKey;
      if (chh=$4400) or (chh=ord('n')) or (chh=ord('N')) then begin ScoreJump:=ord('N'); chh:=27 end;   {4.1.39: F10; 4.1.66: F10/N - the NU table}""", s)
s = lit(f, """        13    : begin Chat(row[cur]); ChScan(row[cur]); DrawAll end;     {4.1.22; 4.1.49 read}""",
"""        13    : begin Chat(row[cur]); if ScoreJump<>0 then chh:=27 else begin ChScan(row[cur]); DrawAll end end;     {4.1.22; 4.1.49 read; 4.1.66 F10}""", s)
s = lit(f, """          $3B00 : begin helpscr:=18; ClearDevice; Help; helpscr:=17; Draw end;   {4.1.24}
          ord('n'),ord('N')""", """          $3B00 : begin helpscr:=18; ClearDevice; Help; helpscr:=17; Draw end;   {4.1.24}
          $4400 : begin ScoreJump:=ord('N'); k:=27 end;                         {4.1.66: F10 - back to the NU table}
          ord('n'),ord('N')""", s)
s = lit(f, """        ord('a'),ord('A') : begin NuAdvList(row[cur]); chh:=0; again:=Yes end;   {4.1.23}
        $3B00 : begin helpscr:=16; ClearDevice; Help; helpscr:=7; chh:=0; again:=Yes end;   {4.1.24}
      end;""", """        ord('a'),ord('A') : begin NuAdvList(row[cur]); chh:=0; again:=Yes end;   {4.1.23}
        $3B00 : begin helpscr:=16; ClearDevice; Help; helpscr:=7; chh:=0; again:=Yes end;   {4.1.24}
        13    : if row[cur]<>player then begin ScoreJump:=$2000; NuChatJump:=row[cur]; chh:=27 end;   {4.1.66: the mail page (Alt-D)}
        ord('p'),ord('P') : begin PProfLoad; PProfPage(row,rows,cur); helpscr:=7; chh:=0; again:=Yes end;   {4.1.66: the player page}
      end;""", s)
s = lit(f, """      OutTextXY(0,468,'Up/Down - player   A - advantages of this race   F1 - help   Esc - back');
      SetColor(White);
      OutTextXY(0,468,'Up/Down            A                             F1          Esc');""",
"""      OutTextXY(0,468,'Up/Down - player  Enter - mail  P - player  A - advantages  F1 - help  Esc');
      SetColor(White);
      OutTextXY(0,468,'Up/Down           Enter         P           A               F1         Esc');""", s)
save(f, s)

# -- 3/2: history in the database: the NU scores of every turn and the
#    working files (messages of the players, sectors, diplomacy, notes)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """        BQ_TAG  = $51444c42;    { BLDQ } """, """        BQ_TAG  = $51444c42;    { BLDQ } 
        NS_TAG  = $4353554E;    { NUSC  4.1.66: NuScore and NuBonus of the turn }
        FL_TAG  = $454C4946;    { FILE  4.1.66: a working file of the turn - name, then the bytes }
        DBFileN = 6;            { 4.1.66: the working files kept with every turn }""", s)
s = lit(f, """procedure ReadTurnList;
function  LoadTurnData (t:tptr) : boolean;""", """procedure ReadTurnList;
function  LoadTurnData (t:tptr) : boolean;
function  DBFileName (k:int) : string;            {4.1.66}
function  DBFileThere (const fn:string) : boolean;  {4.1.66}
function  DBGetBlock (t:tptr; tag:long; const name:string; var p:pointer; var size:long) : boolean;   {4.1.66}
procedure DBRestoreFiles;                         {4.1.66: files the folder lacks come from the DB}""", s)
s = lit(f, """function LoadTurnData (t:tptr) : boolean;""", """function DBFileThere (const fn:string) : boolean;   {4.1.66}
  var f : file;
  begin
    if IOResult<>0 then ;
    Assign(f,fn);
    {$I-} Reset(f,1); {$I+}
    DBFileThere:=(IOResult=0);
    {$I-} Close(f); {$I+}
    if IOResult<>0 then ;
  end;

{ 4.1.66: the working files that belong to the history of the game }
function DBFileName (k:int) : string;
  begin
    case k of
      1 : DBFileName:='VPA64CHAT.TXT';
      2 : DBFileName:='VPA64CHAT.SNT';
      3 : DBFileName:='VPA64CHAT.SEE';
      4 : DBFileName:='VPA64SECT'+plstr+'.INI';
      5 : DBFileName:='VPA64DIP.INI';
      6 : DBFileName:='VPA64NOTE.INI';
      else DBFileName:='';
    end;
  end;

{ 4.1.66: a block of a turn in the database (FILE blocks: the one with this
  name); p is new memory of size bytes (the caller frees it with FreeMem) }
function DBGetBlock (t:tptr; tag:long; const name:string; var p:pointer; var size:long) : boolean;
  var f : file;
      tb : TBlock;
      b : DBlock;
      fend : long;
      nm : string;
      l : byte;
  begin
    DBGetBlock:=No; p:=nil; size:=0;
    if (t=nil) or (t^.fpos<=0) then Exit;
    if IOResult<>0 then ;
    Assign(f,addir+dbname);
    {$I-} Reset(f,1); {$I+}
    if IOResult<>0 then Exit;
    Seek(f,t^.fpos);
    BlockRead(f,tb,SizeOf(tb));
    if (IOResult<>0) or (tb.tag<>T_TAG) then begin Close(f); if IOResult<>0 then ; Exit end;
    fend:=t^.fpos+SizeOf(tb)+tb.size;
    while FilePos(f)+SizeOf(b)<=fend do
    begin
      BlockRead(f,b,SizeOf(b));
      if (IOResult<>0) or (b.size<0) then Break;
      if b.tag=tag then
      begin
        if tag=FL_TAG then
        begin
          BlockRead(f,l,1); nm[0]:=chr(l);
          if l>0 then BlockRead(f,nm[1],l);
          if UpperCase(nm)<>UpperCase(name) then begin Seek(f,FilePos(f)+b.size-1-l); Continue end;
          size:=b.size-1-l;
        end
        else size:=b.size;
        if size>0 then begin GetMem(p,size); BlockRead(f,p^,size) end;
        DBGetBlock:=(IOResult=0);
        Break;
      end;
      Seek(f,FilePos(f)+b.size);
    end;
    Close(f);
    if IOResult<>0 then ;
  end;

{ 4.1.66: given only the database (a friend, a new folder) - the working files
  come back from the last turn that has them }
procedure DBRestoreFiles;
  var k : int;
      t : tptr;
      p : pointer;
      size : long;
      g : file;
  begin
    for k:=1 to DBFileN do
    begin
      if DBFileThere(addir+DBFileName(k)) then Continue;
      t:=TEnd;
      while t<>nil do
      begin
        if DBGetBlock(t,FL_TAG,DBFileName(k),p,size) then
        begin
          Assign(g,addir+DBFileName(k));
          {$I-} Rewrite(g,1); {$I+}
          if IOResult=0 then
          begin
            if size>0 then BlockWrite(g,p^,size);
            Close(g);
            if IOResult<>0 then ;
            Writeln('Restored ',DBFileName(k),' from the database (turn ',t^.turn,')');
          end;
          if p<>nil then FreeMem(p,size);
          Break;
        end;
        t:=t^.prev;
      end;
    end;
  end;

function LoadTurnData (t:tptr) : boolean;""", s)
save(f, s)

f = 'vpa/vpaexit.pas'; s = load(f)
s = lit(f, """const   KnownTagN	= 21;""", """const   KnownTagN	= 23;""", s)
s = lit(f, """	m		: Msg;""", """	m		: Msg;
	fnm		: string;       {4.1.66}""", s)
s = lit(f, """uses TPCompat,	AuxF,StrF,Mouse,Keyboard,ptcgraph,Screen,VPAData,""", """uses TPCompat,	NuGame,AuxF,StrF,Mouse,Keyboard,ptcgraph,Screen,VPAData,""", s)
s = lit(f, """        SEXP_TAG,PEXP_TAG,BQ_TAG );""", """        SEXP_TAG,PEXP_TAG,BQ_TAG,NS_TAG,FL_TAG );   {4.1.66: NUSC, FILE}""", s)
s = lit(f, """    b.tag:=VE_TAG;
    b.size:=0;
    b.number:=VerNum;""", """    if NuHasScore then                  {4.1.66: the NU table of this turn, for the history}
    begin
      b.tag:=NS_TAG;
      b.size:=SizeOf(NuScore)+SizeOf(NuBonus);
      b.number:=1;
      BlockWrite(f,b,SizeOf(b));
      BlockWrite(f,NuScore,SizeOf(NuScore));
      BlockWrite(f,NuBonus,SizeOf(NuBonus));
      if IOResult<>0 then RunError(252);
    end;
    for i:=1 to DBFileN do              {4.1.66: the working files of this turn}
      if DBFileThere(addir+DBFileName(i)) then
      begin
        Assign(g,addir+DBFileName(i));
        {$I-} Reset(g,1); {$I+}
        if IOResult=0 then
        begin
          l:=FileSize(g);
          b.tag:=FL_TAG;
          b.size:=1+Length(DBFileName(i))+l;
          b.number:=i;
          BlockWrite(f,b,SizeOf(b));
          fnm:=DBFileName(i);
          BlockWrite(f,fnm,1+Length(fnm));
          while l>0 do
          begin
            fp2:=MinL(l,ReservedMemory);
            BlockRead(g,ResMem^,fp2);
            BlockWrite(f,ResMem^,fp2);
            dec(l,fp2);
          end;
          Close(g);
          if IOResult<>0 then RunError(252);
        end;
      end;

    b.tag:=VE_TAG;
    b.size:=0;
    b.number:=VerNum;""", s)
save(f, s)
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, """    Write('Reading VPA64 database file ',addir,dbname,'...');
    ReadTurnList;""", """    Write('Reading VPA64 database file ',addir,dbname,'...');
    ReadTurnList;
    DBRestoreFiles;                     {4.1.66: only the database given - the files come back}""", s)
save(f, s)

# -- 2: NU table: + / - through the turns (the NUSC blocks of the database)
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """      s      : string[80];
      again  : boolean;

  { the worth of a ship in the military score: megacredits + 5 x minerals }""", """      s      : string[80];
      again  : boolean;
      ht     : int;                     {4.1.66: the turn shown (history)}
      svS    : array [1..12,1..15] of longint;
      svB    : array [0..5] of longint;

  procedure MakeRows;                   {4.1.66}
    var i : int;
    begin
      rows:=0;
      for i:=1 to 11 do
        if (NuScore[i,1]<>0) or (NuScore[i,2]<>0) or (NuScore[i,3]<>0) or (NuScore[i,4]<>0) then
        begin
          inc(rows); row[rows]:=i;
          if i=player then cur:=rows;
        end;
      if cur>rows then cur:=rows;
      if cur<1 then cur:=1;
    end;

  { 4.1.66: the scores of turn t (the current one from memory, older ones
    from the database); No if the database has none for it }
  function LoadTurn (t:int) : boolean;
    var p : pointer;
        size : long;
    begin
      LoadTurn:=No;
      if t=TTurn^.turn then
      begin
        Move(svS,NuScore,SizeOf(svS)); Move(svB,NuBonus,SizeOf(svB));
        LoadTurn:=Yes;
        Exit;
      end;
      if not DBGetBlock(TSearch(t),NS_TAG,'',p,size) then Exit;
      if size=SizeOf(NuScore)+SizeOf(NuBonus) then
      begin
        Move(p^,NuScore,SizeOf(NuScore));
        Move((PChar(p)+SizeOf(NuScore))^,NuBonus,SizeOf(NuBonus));
        LoadTurn:=Yes;
      end;
      if p<>nil then FreeMem(p,size);
    end;

  { the worth of a ship in the military score: megacredits + 5 x minerals }""", s)
s = lit(f, """    rows:=0; ships:=0; cur:=1;""", """    Move(NuScore,svS,SizeOf(svS)); Move(NuBonus,svB,SizeOf(svB));   {4.1.66}
    ht:=TTurn^.turn;
    rows:=0; ships:=0; cur:=1;""", s)
s = lit(f, """    OutTextXY(0,0,'Turn '+NStr(TTurn^.turn));
    OutTextXY(640-18*8,0,'N U   T A B L E');""", """    if ht=TTurn^.turn then OutTextXY(0,0,'Turn '+NStr(ht)+'   +/- other turns')
    else begin SetColor(Yellow); OutTextXY(0,0,'Turn '+NStr(ht)+' (history, + newer, - older)'); SetColor(White) end;
    OutTextXY(640-18*8,0,'N U   T A B L E');""", s)
s = lit(f, """      s:='Your starbases: '+NStr0(nb)+', without a build order: '+NStr0(idle);""",
"""      if ht<>TTurn^.turn then s:='' else      {4.1.66: only the current turn}
      s:='Your starbases: '+NStr0(nb)+', without a build order: '+NStr0(idle);""", s)
s = lit(f, """        13    : if row[cur]<>player then begin ScoreJump:=$2000; NuChatJump:=row[cur]; chh:=27 end;   {4.1.66: the mail page (Alt-D)}""",
"""        13    : if row[cur]<>player then begin ScoreJump:=$2000; NuChatJump:=row[cur]; chh:=27 end;   {4.1.66: the mail page (Alt-D)}
        ord('-'),ord('_') : begin                                {4.1.66: an older turn}
                              i:=ht-1;
                              while (i>0) and (TSearch(i)<>nil) and not LoadTurn(i) do dec(i);
                              if (i>0) and (TSearch(i)<>nil) then begin ht:=i; MakeRows end;
                              chh:=0; again:=Yes;
                            end;
        ord('+'),ord('=') : begin                                {4.1.66: a newer turn}
                              i:=ht+1;
                              while (i<TTurn^.turn) and not LoadTurn(i) do inc(i);
                              if i<=TTurn^.turn then begin if i=TTurn^.turn then LoadTurn(i); ht:=i; MakeRows end;
                              chh:=0; again:=Yes;
                            end;""", s)
s = lit(f, """    until (chh=27) or (chh=ord('n')) or (chh=ord('N')) or again;
    until not again;
  end;""", """    until (chh=27) or (chh=ord('n')) or (chh=ord('N')) or again;
    until not again;
    Move(svS,NuScore,SizeOf(svS)); Move(svB,NuBonus,SizeOf(svB));   {4.1.66: back to the current turn}
  end;""", s)
save(f, s)
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """      if NuSetOn('productionqueue') and (idle>0) and (NuSetInt('productionstarbasereward')>0) then""",
           """      if (s<>'') and NuSetOn('productionqueue') and (idle>0) and (NuSetInt('productionstarbasereward')>0) then""", s)
save(f, s)

# -- 1: own messages with date and time (VPA64CHAT.SNT "D<date>\t" from c2nu 0.4.38)
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """            else begin
              Val(Field(l),tu,code);
              a:='';
              if pass=2 then d:='O' else d:='Q';""", """            else begin
              a:='';
              if (pass=2) and (Copy(l,1,1)='D') then begin a:=Field(l); Delete(a,1,1) end;   {4.1.66: sent at}
              Val(Field(l),tu,code);
              if pass=2 then d:='O' else d:='Q';""", s)
s = lit(f, """            if ((m[i].date='') and (m[j].date<>'')) or (Length(kj)<Length(ki)) then
            begin                                        { keep the one with date / without the headline }
              m[j].ra:=m[i].ra; m[i]:=m[j]; ki:=kj;
            end;""", """            if ((m[i].date='') and (m[j].date<>'')) or (Length(kj)<Length(ki)) then
            begin                                        { keep the one with date / without the headline }
              if m[j].date='' then m[j].date:=m[i].date;  {4.1.66: the date stays}
              m[j].ra:=m[i].ra; m[i]:=m[j]; ki:=kj;
            end
            else if m[i].date='' then m[i].date:=m[j].date;""", s)
save(f, s)

# -- 7: homeworld slices: info in the panel, name typed there (Ctrl-K), the
#    homeworld chosen by hand (Ctrl-L: the planets by their distance)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """      SecLab   : array [0..30] of string[20];         {4.1.42: names the player gave}""",
"""      SecLab   : array [0..30] of string[20];         {4.1.42: names the player gave}
      SecSet   : array [0..30] of int;                {4.1.66: homeworld set by hand (Ctrl-L), 0 = the guess}
      SecPanK  : int;                                 {4.1.66: the slice shown in the panel + 1, 0 none}""", s)
s = lit(f, """    for k:=0 to 30 do SecLab[k]:='';""", """    for k:=0 to 30 do begin SecLab[k]:=''; SecSet[k]:=0 end;""", s)
s = lit(f, """      Val(Copy(l,1,p-1),k,code);
      if (code=0) and (k>=1) and (k<=30) then SecLab[k]:=Copy(l,p+1,20);""", """      if (Length(l)>2) and (UpCase(l[1])='H') and (UpCase(l[2])='W') then                {4.1.66: hw<slice>=planet}
      begin
        Val(Copy(l,3,p-3),k,code);
        if (code=0) and (k>=1) and (k<=30) then begin Val(Copy(l,p+1,6),SecSet[k],code); if code<>0 then SecSet[k]:=0 end;
        Continue;
      end;
      Val(Copy(l,1,p-1),k,code);
      if (code=0) and (k>=1) and (k<=30) then SecLab[k]:=Copy(l,p+1,20);""", s)
s = lit(f, """    for k:=1 to 30 do
      if SecLab[k]<>'' then WriteLn(t,k,'=',SecLab[k]);""", """    for k:=1 to 30 do
      if SecLab[k]<>'' then WriteLn(t,k,'=',SecLab[k]);
    for k:=1 to 30 do                                  {4.1.66: homeworlds set by hand}
      if SecSet[k]>0 then WriteLn(t,'hw',k,'=',SecSet[k]);""", s)
s = lit(f, """      SecHW[k]:=best;
    end;
    SecOK:=Yes;""", """      SecHW[k]:=best;
      if (SecSet[k]>0) and (SecSet[k]<=NUM_PLANETS) then SecHW[k]:=SecSet[k];   {4.1.66: set by hand}
    end;
    SecOK:=Yes;""", s)
s = lit(f, """        if k=0 then SC(LightGreen) else SC(LightRed);
        if k=0 then DrawWCircle(xx,yy,r) else DashDotWCircle(xx,yy,r);""", """        if k=0 then SC(LightGreen) else SC(LightRed);
        if (k=0) or (SecSet[k]>0) then DrawWCircle(xx,yy,r) else DashDotWCircle(xx,yy,r);   {4.1.66: set by hand - solid}""", s)

# the slice at a point (in its 81 ly circle), its texts, the panel
s = lit(f, """{4.1.42: Ctrl-K - the player names the slice under the cursor}
procedure SecLabel;""", """{4.1.66: the slice whose homeworld circle (81 ly) holds the point, -1 none }
function SecAtPoint (ax,ay:int) : int;
  var k : int;
      hx,hy,step : double;
  begin
    SecAtPoint:=-1;
    if not SecDone then SecCompute;
    if not SecOK then Exit;
    step:=2*Pi/SecN;
    for k:=0 to SecN-1 do
    begin
      if SecHW[k]>0 then begin hx:=TTurn^.data^.xyplan[SecHW[k],1]; hy:=TTurn^.data^.xyplan[SecHW[k],2] end
      else begin hx:=SecCX+SecR0*Cos(SecA0+k*step); hy:=SecCY+SecR0*Sin(SecA0+k*step) end;
      if Sqr(ax-hx)+Sqr(ay-hy)<=81.0*81 then begin SecAtPoint:=k; Exit end;
    end;
  end;

function SecName (k:int) : string;          {4.1.66: "+2", "-1", "you"}
  begin
    if k=0 then SecName:='you'
    else if k<=SecN div 2 then SecName:='+'+NStr0(k)
    else SecName:='-'+NStr0(SecN-k);
  end;

{4.1.66: the panel on the right for slice k }
procedure SecPanel (k:int);
  var rn,src : string;
      who : array [0..30] of int;
      p : int;
  begin
    PanClear;
    PanLine(Yellow,'Slice '+SecName(k));
    if k>0 then
    begin
      rn:=''; src:='';
      if SecLab[k]<>'' then begin rn:=SecLab[k]; src:='your name' end
      else begin
        rn:=SecMarkRace(k);
        if rn<>'' then src:='map marker'
        else begin
          SecOwners(who);
          if who[k]>0 then begin rn:=RaceName[who[k]]; Trim(rn); rn:=rn+'?'; src:='seen most' end;
        end;
      end;
      if rn<>'' then PanLine(White,rn) else PanLine(DarkGray,'race unknown');
      if src<>'' then PanLine(DarkGray,'('+src+')');
    end;
    p:=SecHW[k];
    if p>0 then
    begin
      PanLine(LightGray,'HW: planet '+NStr0(p));
      if k=0 then PanLine(DarkGray,'(your homeworld)')
      else if SecSet[k]>0 then PanLine(LightGreen,'(set by hand)')
      else PanLine(DarkGray,'(a guess)');
    end
    else PanLine(DarkGray,'HW: not found');
    if k>0 then
    begin
      PanLine(LightGray,'Ctrl-K: name');
      PanLine(LightGray,'Ctrl-L: homeworld');
    end;
  end;

{4.1.66: from MouseMove - the panel follows the pointer on layer B }
procedure SecHover;
  var ax,ay,k : int;
  begin
    if not (Addon.NU and NuShowB) or (lock<>0) or WebChoosing then
    begin
      if SecPanK>0 then begin PanClear; SecPanK:=0 end;
      Exit;
    end;
    Scr2Abs(MouseX,MouseY,ax,ay);
    k:=SecAtPoint(ax,ay);
    if k+1=SecPanK then Exit;
    SecPanK:=k+1;
    if k<0 then PanClear else SecPanel(k);
  end;

{4.1.66: Ctrl-L - the homeworld of the slice under the pointer by hand: the
  planets by their distance from the centre, arrows choose, Enter sets, Del
  back to the guess, Esc }
procedure SecChooseHW;
  const NMax = 60;
  var ax,ay,k,i,j,n,cur,top,xx,yy : int;
      cx,cy,step,d : double;
      pl : array [1..NMax] of int;
      dd : array [1..NMax] of double;
      kk : word;
      ti : int; td : double;
  begin
    Scr2Abs(MouseX,MouseY,ax,ay);
    k:=SecAtPoint(ax,ay);
    if k<=0 then Exit;
    step:=2*Pi/SecN;
    if SecHW[k]>0 then begin cx:=TTurn^.data^.xyplan[SecHW[k],1]; cy:=TTurn^.data^.xyplan[SecHW[k],2] end
    else begin cx:=SecCX+SecR0*Cos(SecA0+k*step); cy:=SecCY+SecR0*Sin(SecA0+k*step) end;
    n:=0;
    for i:=1 to NUM_PLANETS do
      with TTurn^.data^ do
        if (xyplan[i,1]>=0) and not NuPlanetoid(i) then
        begin
          d:=Sqrt(Sqr(xyplan[i,1]-cx)+Sqr(xyplan[i,2]-cy));
          if d>200 then Continue;
          if n<NMax then inc(n) else if d>=dd[n] then Continue;
          pl[n]:=i; dd[n]:=d;
          j:=n;
          while (j>1) and (dd[j-1]>dd[j]) do
          begin ti:=pl[j]; pl[j]:=pl[j-1]; pl[j-1]:=ti; td:=dd[j]; dd[j]:=dd[j-1]; dd[j-1]:=td; dec(j) end;
        end;
    if n=0 then Exit;
    cur:=1; top:=1;
    repeat
      DrawMap(Yes);
      SetViewPort(0,0,479,479,ClipOn);
      Abs2Scr(TTurn^.data^.xyplan[pl[cur],1],TTurn^.data^.xyplan[pl[cur],2],xx,yy);
      SetColor(White);
      Circle(xx,yy,7);
      DrawWCircle(xx,yy,81*ratio2 div ratio1);
      SetViewPort(0,0,639,479,ClipOn);
      PanClear;
      PanLine(Yellow,'Slice '+SecName(k)+': homeworld');
      if cur<top then top:=cur;
      if cur>top+9 then top:=cur-9;
      for i:=top to Min(n,top+9) do
        PanLine(IIF(i=cur,White,DarkGray),NStr0(pl[i])+'  '+NStr0(Round(dd[i]))+' ly'+Copy(' *',1,2*Ord(pl[i]=SecSet[k])));
      PanLine(LightGray,'Up/Down: planet');
      PanLine(LightGray,'Enter: homeworld');
      PanLine(LightGray,'Del: the guess');
      PanLine(LightGray,'Esc: back');
      kk:=ReadKey;
      case kk of
        $4800 : if cur>1 then dec(cur);
        $5000 : if cur<n then inc(cur);
        $4900 : cur:=Max(1,cur-10);
        $5100 : cur:=Min(n,cur+10);
      end;
    until (kk=13) or (kk=27) or (kk=$5300);
    if kk<>27 then
    begin
      if kk=13 then SecSet[k]:=pl[cur] else SecSet[k]:=0;
      SecLabSave;
      SecDone:=No;
    end;
    SecPanK:=0;
    PanClear;
  end;

{4.1.42: Ctrl-K - the player names the slice under the cursor}
procedure SecLabel;""", s)
# Ctrl-K: the name typed in the panel
s = lit(f, """    if k<=SecN div 2 then s:='+'+NStr0(k) else s:='-'+NStr0(SecN-k);
    OutTextXY(4,466,'Slice '+s+' - name (empty: automatic):');
    s:=GetStrMore(4+38*8,466,16,SecLab[k]);
    if GetStrKey=27 then begin Clear(0,464,479,479); Exit end;""", """    Clear(0,464,479,479);
    SecPanel(k);                                   {4.1.66: typed in the panel on the right}
    PanLine(Yellow,'Name (empty: auto):');
    s:=GetStrMore(MX0,PanY,16,SecLab[k]);
    SecPanK:=0;
    if GetStrKey=27 then begin PanClear; Exit end;""", s)
s = lit(f, """    glx:=0; gly:=0;
    WriteCoord;
    if dline then DrawDistLine;""", """    glx:=0; gly:=0;
    WriteCoord;
    SecHover;                           {4.1.66: layer B - the slice in the panel}
    if dline then DrawDistLine;""", s)
s = lit(f, """{^k}    11      : if Addon.NU and NuShowB then begin SecLabel; MouseMove; DrawMap(Yes) end;   {4.1.42}""",
"""{^k}    11      : if Addon.NU and NuShowB then begin SecLabel; MouseMove; DrawMap(Yes) end;   {4.1.42}
{^l}    12      : if Addon.NU and NuShowB then begin SecChooseHW; DrawMap(Yes); MouseMove end;   {4.1.66}""", s)
save(f, s)

# -- 8: the race of a slice from the foreign ships seen (all turns of the
#    database, each ship the first time it was seen)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """      SecPanK  : int;                                 {4.1.66: the slice shown in the panel + 1, 0 none}""",
"""      SecPanK  : int;                                 {4.1.66: the slice shown in the panel + 1, 0 none}
      SecEvOK  : boolean;                             {4.1.66: the evidence of the ships seen is computed}
      SecNoAuto: boolean;                             {4.1.66: VPA64SECTn.INI auto=0 - no guess from ships}
      SecEv    : array [0..30,1..11] of double;       {4.1.66: weight of each race in each slice}
      SecEvT   : array [0..30,1..11] of int;          {4.1.66: first turn a ship of it was seen there}
      SecEvH   : array [0..30,1..11] of int;          {4.1.66: its hull}""", s)
s = lit(f, """    for k:=0 to 30 do begin SecLab[k]:=''; SecSet[k]:=0 end;""",
"""    for k:=0 to 30 do begin SecLab[k]:=''; SecSet[k]:=0 end;
    SecNoAuto:=No;""", s)
s = lit(f, """      if (Length(l)>2) and (UpCase(l[1])='H') and (UpCase(l[2])='W') then""",
"""      if (Copy(l,1,5)='auto=') or (Copy(l,1,5)='AUTO=') then begin SecNoAuto:=(Copy(l,6,1)='0'); Continue end;   {4.1.66}
      if (Length(l)>2) and (UpCase(l[1])='H') and (UpCase(l[2])='W') then""", s)
s = lit(f, """    for k:=1 to 30 do                                  {4.1.66: homeworlds set by hand}
      if SecSet[k]>0 then WriteLn(t,'hw',k,'=',SecSet[k]);""", """    for k:=1 to 30 do                                  {4.1.66: homeworlds set by hand}
      if SecSet[k]>0 then WriteLn(t,'hw',k,'=',SecSet[k]);
    if SecNoAuto then WriteLn(t,'auto=0');""", s)
s = lit(f, """procedure DrawSectors (erase:boolean);   {4.1.40: Shift-B}""",
"""{4.1.66: the initials of a hull: Lizard Class Cruiser - LCC }
function HullShort (h:int) : string;
  var s,r : string;
      i : int;
  begin
    r:='';
    if (h<1) or (h>NUM_HULLS) then begin HullShort:='?'; Exit end;
    s:=' '+Hulls[h].name;
    for i:=2 to Length(s) do
      if (s[i-1]=' ') and (s[i]<>' ') and (Length(r)<4) then r:=r+UpCase(s[i]);
    HullShort:=r;
  end;

{4.1.66: which race came from which slice - every foreign ship the first time
  it was seen (all turns in the database). A ship seen in turn t can be at
  most 81 ly x t from its homeworld; the nearer and the earlier, the more it
  counts. }
procedure SecEvidence;
  var t : tptr;
      i,k,r,h,tu : int;
      seen : array [1..NUM_SHIPS] of byte;
      hx,hy,d,lim,w,step : double;
      loaded : boolean;
  begin
    SecEvOK:=Yes;
    FillChar(SecEv,SizeOf(SecEv),0);
    FillChar(SecEvT,SizeOf(SecEvT),0);
    FillChar(SecEvH,SizeOf(SecEvH),0);
    if SecNoAuto or not SecOK then Exit;
    FillChar(seen,SizeOf(seen),0);
    step:=2*Pi/SecN;
    t:=TRoot;
    while t<>nil do
    begin
      loaded:=No;
      if t^.data=nil then loaded:=LoadTurnData(t);
      if t^.data<>nil then
        for i:=1 to NUM_SHIPS do
          with t^.data^ do
            if (ship[i]<>nil) and (ship[i]^.owner>=1) and (ship[i]^.owner<=11) and (ship[i]^.owner<>player)
               and (ship[i]^.when=t^.turn) and (seen[i]<>ship[i]^.owner) then
            begin
              seen[i]:=ship[i]^.owner;
              r:=ship[i]^.owner; h:=ship[i]^.hull; tu:=t^.turn; if tu<1 then tu:=1;
              lim:=81.0*tu+81;
              for k:=1 to SecN-1 do
              begin
                if SecHW[k]>0 then begin hx:=xyplan[SecHW[k],1]; hy:=xyplan[SecHW[k],2] end
                else begin hx:=SecCX+SecR0*Cos(SecA0+k*step); hy:=SecCY+SecR0*Sin(SecA0+k*step) end;
                d:=Sqrt(Sqr(ship[i]^.x-hx)+Sqr(ship[i]^.y-hy));
                if d>=lim then Continue;
                w:=(1-d/lim)/tu;
                SecEv[k,r]:=SecEv[k,r]+w;
                if (SecEvT[k,r]=0) or (tu<SecEvT[k,r]) then begin SecEvT[k,r]:=tu; SecEvH[k,r]:=h end;
              end;
            end;
      if loaded and (t<>TEnd) and (t<>TTurn) then DisposeTurnData(t);
      t:=t^.next;
    end;
  end;

{4.1.66: the race the ships point to for slice k: "Lizards? T7 LCC", '' none }
function SecEvText (k:int; var rn:string) : boolean;
  var r,best : int;
      tot : double;
      s : string;
  begin
    SecEvText:=No; rn:='';
    if not SecEvOK then SecEvidence;
    if (k<1) or (k>30) then Exit;
    best:=0; tot:=0;
    for r:=1 to 11 do
    begin
      tot:=tot+SecEv[k,r];
      if (SecEv[k,r]>0) and ((best=0) or (SecEv[k,r]>SecEv[k,best])) then best:=r;
    end;
    if best=0 then Exit;
    s:=RaceName[best]; Trim(s);
    rn:=s+'? T'+NStr0(SecEvT[k,best])+' '+HullShort(SecEvH[k,best]);
    SecEvText:=Yes;
  end;

procedure DrawSectors (erase:boolean);   {4.1.40: Shift-B}""", s)
# the label on the map: own name > marker > the ships seen > the race seen most
s = lit(f, """      if k>0 then rn:=SecMarkRace(k);              {4.1.41: your map marker decides}
      if rn<>'' then t:=t+' '+rn
      else if (k>0) and (who[k]>0) then            {4.1.41: else the race seen most there}""",
"""      if k>0 then rn:=SecMarkRace(k);              {4.1.41: your map marker decides}
      if rn<>'' then t:=t+' '+rn
      else if (k>0) and SecEvText(k,rn) then t:=t+' '+rn     {4.1.66: the ships seen}
      else if (k>0) and (who[k]>0) then            {4.1.41: else the race seen most there}""", s)
s = lit(f, """        rn:=SecMarkRace(k);
        if rn<>'' then src:='map marker'
        else begin""", """        rn:=SecMarkRace(k);
        if rn<>'' then src:='map marker'
        else if SecEvText(k,rn) then src:='first ship seen'
        else begin""", s)
s = lit(f, """      if (SecSet[k]>0) and (SecSet[k]<=NUM_PLANETS) then SecHW[k]:=SecSet[k];   {4.1.66: set by hand}
    end;
    SecOK:=Yes;""", """      if (SecSet[k]>0) and (SecSet[k]<=NUM_PLANETS) then SecHW[k]:=SecSet[k];   {4.1.66: set by hand}
    end;
    SecOK:=Yes;
    SecEvOK:=No;                                 {4.1.66: computed again when needed}""", s)
save(f, s)

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """procedure NewTurnData (t:tptr);
procedure SetTurn (t:int);""", """procedure NewTurnData (t:tptr);
procedure DisposeTurnData (t:tptr);    {4.1.66: in the interface}
procedure SetTurn (t:int);""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.65';", "Version = '4.1.66';", s)
save(f, s)

# ==== 4.1.67: DBGetBlock crashed at a new turn (fpos = end of the file) ====
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """    Assign(f,addir+dbname);
    {$I-} Reset(f,1); {$I+}
    if IOResult<>0 then Exit;
    Seek(f,t^.fpos);
    BlockRead(f,tb,SizeOf(tb));
    if (IOResult<>0) or (tb.tag<>T_TAG) then begin Close(f); if IOResult<>0 then ; Exit end;
    fend:=t^.fpos+SizeOf(tb)+tb.size;
    while FilePos(f)+SizeOf(b)<=fend do
    begin
      BlockRead(f,b,SizeOf(b));
      if (IOResult<>0) or (b.size<0) then Break;""",
"""    Assign(f,addir+dbname);
    {$I-} Reset(f,1); {$I+}
    if IOResult<>0 then Exit;
    {$I-}
    if t^.fpos+SizeOf(tb)>FileSize(f) then begin Close(f); if IOResult<>0 then ; Exit end;   {4.1.67: turn not saved yet}
    Seek(f,t^.fpos);
    BlockRead(f,tb,SizeOf(tb));
    if (IOResult<>0) or (tb.tag<>T_TAG) or (tb.size<0) then begin Close(f); if IOResult<>0 then ; Exit end;
    fend:=t^.fpos+SizeOf(tb)+tb.size;
    if fend>FileSize(f) then fend:=FileSize(f);
    while FilePos(f)+SizeOf(b)<=fend do
    begin
      BlockRead(f,b,SizeOf(b));
      if (IOResult<>0) or (b.size<0) or (FilePos(f)+b.size>fend) then Break;""", s)
s = lit(f, """        if size>0 then begin GetMem(p,size); BlockRead(f,p^,size) end;
        DBGetBlock:=(IOResult=0);
        Break;
      end;
      Seek(f,FilePos(f)+b.size);
    end;
    Close(f);
    if IOResult<>0 then ;""",
"""        if size<0 then Break;
        if size>0 then begin GetMem(p,size); BlockRead(f,p^,size) end;
        DBGetBlock:=(IOResult=0);
        Break;
      end;
      Seek(f,FilePos(f)+b.size);
    end;
    Close(f);
    {$I+}
    if IOResult<>0 then ;""", s)
s = lit(f, "Version = '4.1.66';", "Version = '4.1.67';", s)
save(f, s)

# ==== 4.1.67: game without supplies - the simulation keeps them as MC ====
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """    { the own ships after the turn }
    for i:=1 to NUM_SHIPS do""", """    if ADDON.NUNS then          {4.1.67: no supplies in this game - NU pays MC}
    begin
      for p:=1 to NUM_PLANETS do
        if (w^.planet[p]<>nil) and (w^.planet[p]^.owner=player) then
          with w^.planet[p]^ do
            if supplies>0 then begin inc(funds,supplies); supplies:=0 end;
      for i:=1 to NUM_SHIPS do
        if (w^.ship[i]<>nil) and (w^.ship[i]^.owner=player) then
          with w^.ship[i]^ do
            if Sup>0 then begin inc(credits,Sup); Sup:=0 end;
    end;

    { the own ships after the turn }
    for i:=1 to NUM_SHIPS do""", s)
save(f, s)

# ==== 4.1.67: every own Common Mistakes check can be switched off ====
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "   radiation,wormhole : boolean; {4.1.14}\n",
           "   radiation,wormhole : boolean; {4.1.14}\n   seen,psweep,hypwell,interd : boolean; {4.1.67}\n", s)
s = lit(f, "   ini_add(ini_file_cmistakes,'Ships','S-Glorytrg','',ini_size_boolinv,@CMistakes.trg);   \n",
           "   ini_add(ini_file_cmistakes,'Ships','S-Glorytrg','',ini_size_boolinv,@CMistakes.trg);   \n"
           "   ini_add(ini_file_cmistakes,'Ships','S-IonStorm','',ini_size_boolinv,@CMistakes.ion);   {4.1.67: was Setup and never asked}\n"
           "   ini_add(ini_file_cmistakes,'Ships','S-Seen','',ini_size_boolinv,@CMistakes.seen);      {4.1.67}\n"
           "   ini_add(ini_file_cmistakes,'Ships','S-HypWell','',ini_size_boolinv,@CMistakes.hypwell); {4.1.67}\n"
           "   ini_add(ini_file_cmistakes,'Ships','S-Interd','',ini_size_boolinv,@CMistakes.interd);   {4.1.67}\n"
           "", s)
s = lit(f, "@CMistakes.planetoid); {4.1.2}\n", "@CMistakes.planetoid); {4.1.2}\n   ini_add(ini_file_cmistakes,'Planets','P-Sweep','',ini_size_boolinv,@CMistakes.psweep);  {4.1.67}\n", s)
s = lit(f, "   ini_add(ini_file_cmistakes,'Setup','S-IonStorm','',ini_size_bool,@CMistakes.ion);   \n", "", s)
s = lit(f, "                  if ADDON.NU and (defense<16) and (colonists>0) and       {4.1.42: sensor sweep of a near enemy ship}",
           "                  if ADDON.NU and (not CMistakes.psweep) and (defense<16) and (colonists>0) and       {4.1.42: sensor sweep of a near enemy ship}", s)
s = lit(f, "                if IonDragAt(x,y,1,idr) then begin\n                  if IonFixed",
           "                if CMistakes.ion then idr.volt:=0 else                 {4.1.67: switch S-IonStorm}\n                if IonDragAt(x,y,1,idr) then begin\n                  if IonFixed", s)
s = lit(f, "                else if (warp>0) and ((wx<>0) or (wy<>0)) and (Abs(wx)<5000)",
           "                else if (not CMistakes.ion) and (warp>0) and ((wx<>0) or (wy<>0)) and (Abs(wx)<5000)", s)
s = lit(f, "                if NuHypWellMiss(i)>0 then ", "                if (not CMistakes.hypwell) and (NuHypWellMiss(i)>0) then ", s)
s = lit(f, "                if ADDON.NU and (EnemySeesShip(i)<>0) then ", "                if ADDON.NU and (not CMistakes.seen) and (EnemySeesShip(i)<>0) then ", s)
s = lit(f, "                if InterdictInfo(i,itx,itc) and (itc<>LightGreen) then ", "                if (not CMistakes.interd) and InterdictInfo(i,itx,itc) and (itc<>LightGreen) then ", s)
save(f, s)

# ==== 4.1.67: start screen - all texts centred, version underlined, 64-bit credit ====
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, """    SetColor(LightMagenta);
    OutTextXY(MX0+3*8+4,20*8,'VGA PLANETS');
    OutTextXY(MX0+2*8,22*8,'ASSISTANT '+Version);
    SetLineStyle(SolidLn,0,NormWidth);
    Line(MX0+3*8+4,21*8,MX0+3*8+4+11*8-2,21*8);
    Line(MX0+2*8,23*8,MX0+2*8+14*8-2,23*8);
    SetColor(Cyan);
    OutTextXY(MX0,26*8,   'Copyright (c) 1998');
    OutTextXY(MX0,26*8+12,' by Alex V. Ivlev');
    OutTextXY(MX0,26*8+30, '  (c) 2002-2023');
    OutTextXY(MX0,26*8+42, '    VPA Group');
    if (PHOST) then s:='P' else s:='T';
    if (Addon.NU) then s:='NU';
    OutTextXY(MX0,29*8+42, '  Playing '+s+'-Host');
    {$IFDEF VPA510} OutTextXY(MX0,30*8+42, 'using '+NStr0(NUM_PLANETS)+' planets'); {$ENDIF}
    SetColor(Blue);
    OutTextXY(MX0,46*8,'  VGA Planets game');
    OutTextXY(MX0,47*8,'       was created');
    OutTextXY(MX0,48*8,'   by Tim Wisseman');
    OutTextXY(MX0,49*8,'     (c) 1991-1998');""",
"""    SetColor(LightMagenta);                      {4.1.67: all centred}
    StartC(20*8,'VGA PLANETS');
    StartC(22*8,'ASSISTANT '+Version);
    SetLineStyle(SolidLn,0,NormWidth);
    StartL(21*8,'VGA PLANETS');
    StartL(23*8,'ASSISTANT '+Version);
    SetColor(Cyan);
    StartC(26*8,   'Copyright (c) 1998');
    StartC(26*8+12,'by Alex V. Ivlev');
    StartC(26*8+30,'(c) 2002-2023');
    StartC(26*8+42,'VPA Group');
    StartC(26*8+60,'64-bit rewrite');
    StartC(26*8+72,'2026');
    StartC(26*8+84,'by Steffen Frey');
    if (PHOST) then s:='P' else s:='T';
    if (Addon.NU) then s:='NU';
    StartC(26*8+108,'Playing '+s+'-Host');
    {$IFDEF VPA510} StartC(26*8+120,'using '+NStr0(NUM_PLANETS)+' planets'); {$ENDIF}
    SetColor(Blue);
    StartC(46*8,'VGA Planets game');
    StartC(47*8,'was created');
    StartC(48*8,'by Tim Wisseman');
    StartC(49*8,'(c) 1991-1998');""", s)
s = lit(f, "procedure OpenGraph;\n", """{ 4.1.67: start screen texts centred in the right panel }
procedure StartC (y:int; const t:string);
  begin
    OutTextXY(MX0+(640-MX0-Length(t)*8) div 2,y,t);
  end;

procedure StartL (y:int; const t:string);
  var x : int;
  begin
    x:=MX0+(640-MX0-Length(t)*8) div 2;
    Line(x,y,x+Length(t)*8-2,y);
  end;

procedure OpenGraph;
""", s)
save(f, s)
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """    SetColor(Yellow);
    if StartHint=1 then OutTextXY(MX0,32*8+42,' Sim plan: Alt-S')
    else OutTextXY(MX0,32*8+42,' Changes:  Alt-S');""", """    SetColor(Yellow);                      {4.1.67: centred, below the credits}
    if StartHint=1 then OutTextXY(MX0+(640-MX0-15*8) div 2,26*8+138,'Sim plan: Alt-S')
    else OutTextXY(MX0+(640-MX0-14*8) div 2,26*8+138,'Changes: Alt-S');""", s)
save(f, s)

# ==== 4.1.68: super refit knows torpedo 11 (Quantum, planets.nu) ====
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """              for k:=10 downto 1 do 
              if (lbase^.LL[k] >= Hulls[Hull].launchers) then begin""", """              for k:=11 downto 1 do              {4.1.68: 11 = Quantum (planets.nu)}
              if (lbase^.LL[k] >= Hulls[Hull].launchers) then begin""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.67';", "Version = '4.1.68';", s)
save(f, s)

# ==== 4.1.68: the game is over - final standings, a cup when you won ====
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, "procedure DrawStartHint;\nprocedure SimComparePage", "procedure DrawStartHint;\nfunction  GameOverScreen : boolean;   { 4.1.68: Yes = it was shown }\nprocedure SimComparePage", s)
s = lit(f, "uses StrF, ptcgraph, Screen, Keyboard, Mouse, Building, ExtFeat, VCS, VPA2, VPA3;",
           "uses StrF, ptcgraph, Screen, Keyboard, Mouse, Building, ExtFeat, VCS, VPA2, VPA3, NuGame;", s)
s = lit(f, "function SimStart : boolean;\n  var n,dirty,k : int;", r"""{ 4.1.68: planets.nu says the game is finished, the win condition "all
  planets" is reached, or (every host) all the others have neither planets
  nor ships left while they had some at the start: the final standings,
  with a cup for the winner }
function GameOverScreen : boolean;
  var r,i,j,n,np,cx,cy,y : int;
      pl,sh,ml : array [1..11] of longint;
      ord_ : array [1..11] of int;
      alive : array [1..11] of boolean;
      won,over,others : boolean;
      s,t : string;
      kk : word;
  function Pad (const a:string; w:int) : string;
    var b : string;
    begin b:=a; while Length(b)<w do b:=b+' '; Pad:=b end;
  function Win (r:int) : int;            { the winners of planets.nu first }
    begin
      Win:=0;
      if Addon.NU and (NuWinners<>'') and (Pos(','+NStr0(r)+',',NuWinners)>0) then Win:=1;
    end;
  function LPad (const a:string; w:int) : string;
    var b : string;
    begin b:=a; while Length(b)<w do b:=' '+b; LPad:=b end;
  begin
    GameOverScreen:=No;
    if (TTurn=nil) or (TRoot=nil) or (player<1) or (player>11) then Exit;
    for r:=1 to 11 do
    begin
      if Addon.NU and NuHasScore then
      begin
        pl[r]:=NuScore[r,1]; sh[r]:=NuScore[r,3]+NuScore[r,4]; ml[r]:=NuScore[r,5];
      end
      else begin
        pl[r]:=TTurn^.score[r][1]; sh[r]:=TTurn^.score[r][2]+TTurn^.score[r][3]; ml[r]:=0;
      end;
      alive[r]:=(TRoot^.score[r][1]>0) or (pl[r]>0) or (sh[r]>0);
    end;
    over:=No;
    if Addon.NU and NuInfo then
    begin
      if NuStatus=3 then over:=Yes;
      np:=NuSetInt('numplanets');
      if (NuWinCond=5) and (np>0) and (pl[player]>=np) then over:=Yes;
    end;
    others:=No;
    for r:=1 to 11 do
      if (r<>player) and (TRoot^.score[r][1]>0) then others:=Yes;
    if others and ((pl[player]>0) or (sh[player]>0)) then
    begin
      j:=0;
      for r:=1 to 11 do
        if (r<>player) and ((pl[r]>0) or (sh[r]>0)) then inc(j);
      if j=0 then over:=Yes;
    end;
    if not over then Exit;
    n:=0;
    for r:=1 to 11 do
      if alive[r] then begin inc(n); ord_[n]:=r end;
    for i:=1 to n-1 do
      for j:=i+1 to n do
        if (Win(ord_[j])>Win(ord_[i])) or ((Win(ord_[j])=Win(ord_[i])) and
           ((pl[ord_[j]]>pl[ord_[i]]) or ((pl[ord_[j]]=pl[ord_[i]]) and
           (ml[ord_[j]]+sh[ord_[j]]>ml[ord_[i]]+sh[ord_[i]])))) then
        begin r:=ord_[i]; ord_[i]:=ord_[j]; ord_[j]:=r end;
    if Addon.NU and (NuWinners<>'') then won:=Pos(','+NStr0(player)+',',NuWinners)>0
    else won:=(n>0) and (ord_[1]=player);
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,0,639,479);
    cx:=320; cy:=24;
    if won then
    begin                                   { the cup: bowl, handles, stem, foot, laurel }
      SetColor(Yellow);
      Ellipse(cx,cy+6,0,360,44,7);
      Line(cx-44,cy+6,cx-36,cy+50); Line(cx+44,cy+6,cx+36,cy+50);
      Ellipse(cx,cy+50,180,360,36,26);
      Ellipse(cx-44,cy+26,90,270,14,16);
      Ellipse(cx+44,cy+26,270,360,14,16); Ellipse(cx+44,cy+26,0,90,14,16);
      Line(cx-6,cy+76,cx-6,cy+96); Line(cx+6,cy+76,cx+6,cy+96);
      Line(cx-26,cy+96,cx+26,cy+96); Line(cx-30,cy+108,cx+30,cy+108);
      Line(cx-26,cy+96,cx-30,cy+108); Line(cx+26,cy+96,cx+30,cy+108);
      SetFillStyle(SolidFill,Yellow);
      FloodFill(cx,cy+40,Yellow);
      SetColor(Green);
      for i:=0 to 5 do
      begin
        Ellipse(cx-74-i*3,cy+90-i*16,0,360,7,4);
        Ellipse(cx+74+i*3,cy+90-i*16,0,360,7,4);
      end;
      SetColor(LightGreen);
      Arc(cx-20,cy+60,110,230,80);
      Arc(cx+20,cy+60,310,360,80); Arc(cx+20,cy+60,0,70,80);
    end;
    SetTextStyle(DefaultFont,HorizDir,3);
    if won then begin SetColor(Yellow); t:='VICTORY IS YOURS!' end
    else begin SetColor(LightRed); t:='GAME OVER' end;
    OutTextXY(cx-Length(t)*12,150,t);
    SetTextStyle(DefaultFont,HorizDir,1);
    SetColor(White);
    if won then t:='Congratulations - you have won this game!'
    else begin
      s:=RaceName[ord_[1]]; Trim(s);
      t:='The winner: '+s;
    end;
    OutTextXY(cx-Length(t)*4,188,t);
    SetColor(LightGray);
    t:='Turn '+NStr0(TTurn^.turn)+' - final standings';
    OutTextXY(cx-Length(t)*4,202,t);
    y:=230;
    SetColor(Cyan);
    if Addon.NU and NuHasScore then t:=Pad('Rank',6)+Pad('Race',22)+LPad('Planets',8)+LPad('Military',12)
    else t:=Pad('Rank',6)+Pad('Race',22)+LPad('Planets',8)+LPad('Ships',12);
    OutTextXY(cx-24*8,y,t);
    Line(cx-24*8,y+10,cx+24*8,y+10);
    for i:=1 to n do
    begin
      r:=ord_[i];
      y:=y+16;
      if y>440 then Break;
      if r=player then SetColor(White) else SetColor(LightGray);
      s:=RaceName[r]; Trim(s);
      if Addon.NU and NuHasScore then t:=Pad(NStr0(i),6)+Pad(Copy(s,1,21),22)+LPad(NStr0(pl[r]),8)+LPad(NStr0(ml[r]),12)
      else t:=Pad(NStr0(i),6)+Pad(Copy(s,1,21),22)+LPad(NStr0(pl[r]),8)+LPad(NStr0(sh[r]),12);
      OutTextXY(cx-24*8,y,t);
    end;
    SetColor(DarkGray);
    t:='Press any key';
    OutTextXY(cx-Length(t)*4,462,t);
    kk:=ReadKey;
    Clear(0,0,639,479);
    DrawRightScreen;
    DrawMap(Yes);
    GameOverScreen:=Yes;
  end;

function SimStart : boolean;
  var n,dirty,k : int;""", s)
save(f, s)
f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, "    DrawStartHint;                     {4.1.66: in the start screen, not the page}",
           "    if not GameOverScreen then         {4.1.68: the final standings}\n    DrawStartHint;                     {4.1.66: in the start screen, not the page}", s)
save(f, s)

# ==== 4.1.68: slices (BACKLOG 14-18), VCR jump (20) ====
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "      SecEvH   : array [0..30,1..11] of int;          {4.1.66: its hull}\n",
           "      SecEvH   : array [0..30,1..11] of int;          {4.1.66: its hull}\n"
           "      SecBest  : array [0..30] of int;                {4.1.68: the race of the slice - each race in one slice}\n"
           "      SecTaken : array [1..11] of boolean;            {4.1.68: race given (by hand or the evidence)}\n"
           "      SecLX,SecLY,SecLW : array [0..30] of int;       {4.1.68: where the slice names are on the screen}\n", s)
s = lit(f, "{4.1.40: the pattern of the planets around a homeworld}\nprocedure SecCompute;",
"""{4.1.68: the race a text names (slice name, map marker), 0 none }
function SecRaceId (s:string) : int;
  const K : array [1..15] of string[6] = ('fed','liz','bird','fury','fasc','priv','cyb','borg','crys',
                                          'emp','rob','reb','col','horw','klin');
        R : array [1..15] of int = (1,2,3,4,4,5,6,6,7,8,9,10,11,0,4);
  var i : int;
  begin
    SecRaceId:=0;
    for i:=1 to Length(s) do s[i]:=LowerCase(s[i]);
    for i:=1 to 15 do
      if Pos(K[i],s)>0 then begin SecRaceId:=R[i]; Exit end;
  end;

{4.1.40: the pattern of the planets around a homeworld}
procedure SecCompute;""", s)
s = lit(f, """      hx,hy,d,lim,w,step : double;
      loaded : boolean;
  begin
    SecEvOK:=Yes;
    FillChar(SecEv,SizeOf(SecEv),0);""", """      hx,hy,d,lim,w,step : double;
      loaded : boolean;
      fixed : array [0..30] of boolean;
      bw : double;
      bk,br : int;
  begin
    SecEvOK:=Yes;
    FillChar(SecBest,SizeOf(SecBest),0);
    FillChar(SecTaken,SizeOf(SecTaken),0);
    FillChar(SecEv,SizeOf(SecEv),0);""", s)
s = lit(f, "                w:=(1-d/lim)/tu;\n",
           "                w:=(1-d/lim)/tu;\n"
           "                if (h>=1) and (h<=NUM_HULLS) and (Hulls[h].weapons=0) and (Hulls[h].launchers=0) and\n"
           "                   (Hulls[h].bays=0) then w:=w*0.2;      {4.1.68: freighters - every race has them}\n", s)
s = lit(f, """      if loaded and (t<>TEnd) and (t<>TTurn) then DisposeTurnData(t);
      t:=t^.next;
    end;
  end;
""", """      if loaded and (t<>TEnd) and (t<>TTurn) then DisposeTurnData(t);
      t:=t^.next;
    end;
    { 4.1.68: each race in one slice only - the races you gave a slice (name,
      map marker) and your own first, then the strongest evidence }
    FillChar(fixed,SizeOf(fixed),0);
    if (player>=1) and (player<=11) then SecTaken[player]:=Yes;
    for k:=1 to SecN-1 do
    begin
      if SecLab[k]<>'' then begin fixed[k]:=Yes; r:=SecRaceId(SecLab[k]) end
      else r:=SecRaceId(SecMarkRace(k));
      if (r>=1) and (r<=11) then begin SecTaken[r]:=Yes; fixed[k]:=Yes end;
    end;
    repeat
      bw:=0; bk:=0; br:=0;
      for k:=1 to SecN-1 do
        if (not fixed[k]) and (SecBest[k]=0) then
          for r:=1 to 11 do
            if (not SecTaken[r]) and (SecEv[k,r]>bw) then begin bw:=SecEv[k,r]; bk:=k; br:=r end;
      if bk>0 then begin SecBest[bk]:=br; SecTaken[br]:=Yes end;
    until bk=0;
  end;
""", s)
s = lit(f, """    best:=0; tot:=0;
    for r:=1 to 11 do
    begin
      tot:=tot+SecEv[k,r];
      if (SecEv[k,r]>0) and ((best=0) or (SecEv[k,r]>SecEv[k,best])) then best:=r;
    end;
    if best=0 then Exit;""", """    best:=SecBest[k];                    {4.1.68: each race in one slice}
    tot:=0;
    if (best<1) or (best>11) then Exit;""", s)
s = lit(f, "      else if (k>0) and (who[k]>0) then            {4.1.41: else the race seen most there}",
           "      else if (k>0) and (who[k]>0) and ((who[k]>11) or not SecTaken[who[k]]) then   {4.1.41: else the race seen most there; 4.1.68 not given elsewhere}", s)
s = lit(f, "          if who[k]>0 then begin rn:=RaceName[who[k]]; Trim(rn); rn:=rn+'?'; src:='seen most' end;",
           "          if (who[k]>0) and ((who[k]>11) or not SecTaken[who[k]]) then begin rn:=RaceName[who[k]]; Trim(rn); rn:=rn+'?'; src:='seen most' end;", s)
s = lit(f, "      if src<>'' then PanLine(DarkGray,'('+src+')');\n",
           "      if src<>'' then PanLine(DarkGray,'('+src+')');\n"
           "      if (src='first ship seen') and (SecBest[k]>=1) and (SecEvH[k,SecBest[k]]>=1) and (SecEvH[k,SecBest[k]]<=NUM_HULLS) then\n"
           "      begin                                        {4.1.68: the whole hull name}\n"
           "        rn:=Hulls[SecEvH[k,SecBest[k]]].name; Trim(rn);\n"
           "        PanLine(DarkGray,'T'+NStr0(SecEvT[k,SecBest[k]])+' '+Copy(rn,1,15));\n"
           "      end;\n", s)
s = lit(f, "      Abs2Scr(Round(SecCX+(SecR0+130)*Cos(ak)),Round(SecCY+(SecR0+130)*Sin(ak)),xx,yy);\n",
"""      if SecHW[k]>0 then                           {4.1.68: the name at its own circle}
      begin
        Abs2Scr(TTurn^.data^.xyplan[SecHW[k],1],TTurn^.data^.xyplan[SecHW[k],2],xx,yy);
        yy:=yy-r-8;
      end
      else begin
        Abs2Scr(Round(SecCX+SecR0*Cos(ak)),Round(SecCY+SecR0*Sin(ak)),xx,yy);
        yy:=yy-12;
      end;
""", s)
s = lit(f, "      if yy>470 then yy:=470;\n      OutTextXY(xx,yy-4,t);\n",
           "      if yy>470 then yy:=470;\n      SecLX[k]:=xx; SecLY[k]:=yy-4; SecLW[k]:=Length(t)*8;   {4.1.68}\n      OutTextXY(xx,yy-4,t);\n", s)
s = lit(f, "function SecName (k:int) : string;", """{4.1.68: the slice whose name is under the pointer, -1 none }
function SecAtLabel : int;
  var k : int;
  begin
    SecAtLabel:=-1;
    if not SecOK then Exit;
    for k:=0 to SecN-1 do
      if (SecLW[k]>0) and (MouseX>=SecLX[k]) and (MouseX<SecLX[k]+SecLW[k]) and
         (MouseY>=SecLY[k]-2) and (MouseY<=SecLY[k]+9) then begin SecAtLabel:=k; Exit end;
  end;

function SecName (k:int) : string;""", s)
s = lit(f, "    k:=SecAtPoint(ax,ay);\n    if k+1=SecPanK then Exit;",
           "    k:=SecAtLabel;                                 {4.1.68: the name counts too}\n    if k<0 then k:=SecAtPoint(ax,ay);\n    if k+1=SecPanK then Exit;", s)
# the chooser: all planets around, a click on the map
s = lit(f, """procedure SecChooseHW;
  const NMax = 60;""", """procedure SecChooseHW;
  const NMax = 250;                    {4.1.68: all planets around (400 ly), a click on the map}""", s)
s = lit(f, """      kk : word;
      ti : int; td : double;
  begin
    Scr2Abs(MouseX,MouseY,ax,ay);
    k:=SecAtPoint(ax,ay);
    if k<=0 then Exit;""", """      kk : word;
      ti : int; td : double;
      lt : longint;
  begin
    Scr2Abs(MouseX,MouseY,ax,ay);
    k:=SecAtLabel;
    if k<0 then k:=SecAtPoint(ax,ay);
    if k<=0 then Exit;
    lt:=0;""", s)
s = lit(f, "          if d>200 then Continue;\n          if n<NMax then inc(n)", "          if d>400 then Continue;\n          if n<NMax then inc(n)", s)
s = lit(f, """    cur:=1; top:=1;
    repeat
      DrawMap(Yes);""", """    cur:=1; top:=1;
    for i:=1 to n do if pl[i]=SecHW[k] then cur:=i;
    ClickKeys:=Yes;
    repeat
      DrawMap(Yes);""", s)
s = lit(f, """      PanLine(LightGray,'Up/Down: planet');
      PanLine(LightGray,'Enter: homeworld');
      PanLine(LightGray,'Del: the guess');
      PanLine(LightGray,'Esc: back');
      kk:=ReadKey;
      case kk of""", """      PanLine(LightGray,'Up/Down, click:');
      PanLine(LightGray,'  planet');
      PanLine(LightGray,'Enter, Ctrl-Enter,');
      PanLine(LightGray,'double click: set');
      PanLine(LightGray,'Del: the guess');
      PanLine(LightGray,'Esc: back');
      kk:=ReadKey;
      if kk=10 then kk:=13;
      if kk=$FD00 then                   {4.1.68: a click picks the nearest planet; again or with Ctrl: set}
      begin
        Scr2Abs(MouseX,MouseY,ax,ay);
        j:=cur; d:=1E12;
        for i:=1 to n do
        begin
          td:=Sqr(1.0*TTurn^.data^.xyplan[pl[i],1]-ax)+Sqr(1.0*TTurn^.data^.xyplan[pl[i],2]-ay);
          if td<d then begin d:=td; j:=i end;
        end;
        if (j=cur) and ((KbdFlags and KbdCtrl<>0) or ((MsTimer-lt>=0) and (MsTimer-lt<500))) then kk:=13;
        cur:=j; lt:=MsTimer;
      end;
      case kk of""", s)
s = lit(f, """    until (kk=13) or (kk=27) or (kk=$5300);
    if kk<>27 then
    begin
      if kk=13 then SecSet[k]:=pl[cur] else SecSet[k]:=0;""", """    until (kk=13) or (kk=27) or (kk=$5300);
    ClickKeys:=No;
    if kk<>27 then
    begin
      if kk=13 then SecSet[k]:=pl[cur] else SecSet[k]:=0;""", s)
s = lit(f, """    k:=Round(a/step);
    if (k<0) or (k>=SecN) then Exit;
    Clear(0,464,479,479);""", """    k:=Round(a/step);
    if SecAtLabel>=0 then k:=SecAtLabel                 {4.1.68: the name or the circle under the pointer first}
    else if SecAtPoint(ax,ay)>=0 then k:=SecAtPoint(ax,ay);
    if (k<0) or (k>=SecN) then Exit;
    Clear(0,464,479,479);""", s)
s = lit(f, "{^l}    12      : if Addon.NU and NuShowB then begin SecChooseHW; DrawMap(Yes); MouseMove end;   {4.1.66}",
           "{^l}    12      : if Addon.NU and NuShowB then begin SecChooseHW; DrawMap(Yes); MouseMove; ch:=0 end;   {4.1.66; 4.1.68 the key is used}", s)
save(f, s)
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "uses    VPA2,VPA3,MsgRead,VPA4;", "uses    VPA2,VPA3,MsgRead,VPA4,NuGame;", s)
s = lit(f, "{^l}    12      : ShowConnections;", "{^l}    12      : if not (Addon.NU and NuShowB) then ShowConnections;   {4.1.68: on layer B Ctrl-L is the homeworld}", s)
save(f, s)
f = 'vpa/messages.pas'; s = load(f)
s = lit(f, """      if planet<>0 then msgobj:=dd[Right].id or LockP else
      for lr:=Left to Right do
\tif TTurn^.data^.ship[dd[lr].id]<>nil then msgobj:=dd[lr].id or LockS;""", """      if planet<>0 then msgobj:=dd[Right].id or LockP else
      begin                               {4.1.68: our ship first, then one seen this turn, then any}
        for lr:=Right downto Left do
          if TTurn^.data^.ship[dd[lr].id]<>nil then msgobj:=dd[lr].id or LockS;
        for lr:=Right downto Left do
          if (TTurn^.data^.ship[dd[lr].id]<>nil) and (TTurn^.data^.ship[dd[lr].id]^.when=TTurn^.turn) then msgobj:=dd[lr].id or LockS;
        for lr:=Right downto Left do
          if (TTurn^.data^.ship[dd[lr].id]<>nil) and (TTurn^.data^.ship[dd[lr].id]^.owner=player) then msgobj:=dd[lr].id or LockS;
      end;""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.68';", "Version = '4.1.69';", s)
save(f, s)

# ==== 4.1.70: the homeworld circle of each slice can be set (default 81 ly) ====
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "      SecSet   : array [0..30] of int;                {4.1.66: homeworld set by hand (Ctrl-L), 0 = the guess}\n",
           "      SecSet   : array [0..30] of int;                {4.1.66: homeworld set by hand (Ctrl-L), 0 = the guess}\n"
           "      SecRad   : array [0..30] of int;                {4.1.70: radius of the homeworld circle, ly (81)}\n", s)
s = lit(f, "    for k:=0 to 30 do begin SecLab[k]:=''; SecSet[k]:=0 end;",
           "    for k:=0 to 30 do begin SecLab[k]:=''; SecSet[k]:=0; SecRad[k]:=81 end;", s)
s = lit(f, "      Val(Copy(l,1,p-1),k,code);\n      if (code=0) and (k>=1) and (k<=30) then SecLab[k]:=Copy(l,p+1,20);",
           """      if (Length(l)>1) and (UpCase(l[1])='R') and (l[2] in ['0'..'9']) then             {4.1.70: r<slice>=radius}
      begin
        Val(Copy(l,2,p-2),k,code);
        if (code=0) and (k>=0) and (k<=30) then
        begin
          Val(Copy(l,p+1,4),SecRad[k],code);
          if (code<>0) or (SecRad[k]<10) or (SecRad[k]>999) then SecRad[k]:=81;
        end;
        Continue;
      end;
      Val(Copy(l,1,p-1),k,code);
      if (code=0) and (k>=1) and (k<=30) then SecLab[k]:=Copy(l,p+1,20);""", s)
s = lit(f, "    if SecNoAuto then WriteLn(t,'auto=0');\n",
           "    for k:=0 to 30 do                                  {4.1.70: circles not 81 ly}\n"
           "      if SecRad[k]<>81 then WriteLn(t,'r',k,'=',SecRad[k]);\n"
           "    if SecNoAuto then WriteLn(t,'auto=0');\n", s)
s = lit(f, "      r:=81*ratio2 div ratio1;\n", "      r:=SecRad[k]*ratio2 div ratio1;            {4.1.70}\n", s)
s = lit(f, "      if Sqr(ax-hx)+Sqr(ay-hy)<=81.0*81 then begin SecAtPoint:=k; Exit end;",
           "      if Sqr(ax-hx)+Sqr(ay-hy)<=1.0*SecRad[k]*SecRad[k] then begin SecAtPoint:=k; Exit end;   {4.1.70}", s)
s = lit(f, "      DrawWCircle(xx,yy,81*ratio2 div ratio1);", "      DrawWCircle(xx,yy,SecRad[k]*ratio2 div ratio1);", s)
s = lit(f, """procedure SecChooseHW;
  const NMax = 250;                    {4.1.68: all planets around (400 ly), a click on the map}""",
"""procedure SecChooseHW;
  const NMax = 250;                    {4.1.68: a click on the map; 4.1.70: the planets in the circle of the slice}""", s)
s = lit(f, """      lt : longint;
  begin
    Scr2Abs(MouseX,MouseY,ax,ay);
    k:=SecAtLabel;""", """      lt : longint;
      ss : string;
      v,code : int;
  procedure Build;                     {4.1.70: the planets within the circle, else the nearest}
    var near,q,jj,tq : int;
        nd : double;
    begin
      n:=0; near:=0; nd:=1E12;
      for q:=1 to NUM_PLANETS do
        with TTurn^.data^ do
          if (xyplan[q,1]>=0) and not NuPlanetoid(q) then
          begin
            d:=Sqrt(Sqr(xyplan[q,1]-cx)+Sqr(xyplan[q,2]-cy));
            if d<nd then begin nd:=d; near:=q end;
            if d>SecRad[k] then Continue;
            if n<NMax then inc(n) else if d>=dd[n] then Continue;
            pl[n]:=q; dd[n]:=d;
            jj:=n;
            while (jj>1) and (dd[jj-1]>dd[jj]) do
            begin tq:=pl[jj]; pl[jj]:=pl[jj-1]; pl[jj-1]:=tq; td:=dd[jj]; dd[jj]:=dd[jj-1]; dd[jj-1]:=td; dec(jj) end;
          end;
      if (n=0) and (near>0) then begin n:=1; pl[1]:=near; dd[1]:=nd end;
      cur:=1; top:=1;
      for q:=1 to n do if pl[q]=SecHW[k] then cur:=q;
    end;
  begin
    Scr2Abs(MouseX,MouseY,ax,ay);
    k:=SecAtLabel;""", s)
s = lit(f, """    n:=0;
    for i:=1 to NUM_PLANETS do
      with TTurn^.data^ do
        if (xyplan[i,1]>=0) and not NuPlanetoid(i) then
        begin
          d:=Sqrt(Sqr(xyplan[i,1]-cx)+Sqr(xyplan[i,2]-cy));
          if d>400 then Continue;
          if n<NMax then inc(n) else if d>=dd[n] then Continue;
          pl[n]:=i; dd[n]:=d;
          j:=n;
          while (j>1) and (dd[j-1]>dd[j]) do
          begin ti:=pl[j]; pl[j]:=pl[j-1]; pl[j-1]:=ti; td:=dd[j]; dd[j]:=dd[j-1]; dd[j-1]:=td; dec(j) end;
        end;
    if n=0 then Exit;
    cur:=1; top:=1;
    for i:=1 to n do if pl[i]=SecHW[k] then cur:=i;
    ClickKeys:=Yes;""", """    Build;
    if n=0 then Exit;
    ClickKeys:=Yes;""", s)
s = lit(f, """      PanLine(Yellow,'Slice '+SecName(k)+': homeworld');
""", """      PanLine(Yellow,'Slice '+SecName(k)+': homeworld');
      PanLine(LightGray,'HW Circle: '+NStr0(SecRad[k])+' ly');      {4.1.70: C changes it}
      SetColor(White); OutTextXY(MX0+3*8,PanY-10,'C');
""", s)
s = lit(f, """      kk:=ReadKey;
      if kk=10 then kk:=13;
      if kk=$FD00 then                   {4.1.68""", """      kk:=ReadKey;
      if kk=10 then kk:=13;
      if (kk=ord('c')) or (kk=ord('C')) then      {4.1.70: the circle of this slice, as Ctrl-L elsewhere asks}
      begin
        PanLine(Yellow,'Max. Distance :');
        PanLine(Yellow,' [lys]');
        ClickKeys:=No;
        ss:=GetStrMore(MX0,PanY,4,NStr0(SecRad[k]));
        ClickKeys:=Yes;
        if GetStrKey<>27 then
        begin
          Val(ss,v,code);
          if (code=0) and (v>=10) and (v<=999) then
          begin
            SecRad[k]:=v;
            SecLabSave;
            Build;
          end;
        end;
        kk:=0;
      end;
      if kk=$FD00 then                   {4.1.68""", s)
save(f, s)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "Version = '4.1.69';", "Version = '4.1.70';", s)
save(f, s)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "    else PanLine(DarkGray,'HW: not found');\n",
           "    else PanLine(DarkGray,'HW: not found');\n    PanLine(DarkGray,'HW circle: '+NStr0(SecRad[k])+' ly');   {4.1.70}\n", s)
save(f, s)

# ==== 4.1.71: further sections live in port/sec/NN_name.py (run in order, same helpers) ====
import glob as _glob
for _fn in sorted(_glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'sec', '*.py'))):
    exec(compile(open(_fn, encoding='utf-8').read(), _fn, 'exec'))
