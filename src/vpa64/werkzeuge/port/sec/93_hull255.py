# ==== 4.1.75 (c1): 255 hull types, 255 hull places per race (planets.nu) ====
# (C) 2026 by Steffen Frey, MPL 2.0
#
# - NUM_HULLS 232 -> 255 (room for new planets.nu hull types; HULLSPEC.DAT is read up to
#   its size, at most 255 records; c2nu.pl 0.4.41 writes 255).
# - MAX_RH 48 -> NUM_HULLS: the list of hulls the own race can build is never cut
#   (THost/PHost keep 20 places, TRUEHULL.DAT/BDATA/TRN stay as they are).
# - VPA64NU.INI [TRUEHULL] and VPA64BASEn.INI [HULLNOW]/[HULLOLD] lines can be longer than
#   255 characters now: read as AnsiString.
# - database: block HULX holds the places 21..hm, hm = highest place in use (4.1.74 reads
#   the places 21..48 of it, 4.1.73 skips the block); B_TAG stays in the 4.1.73 layout.
# - simulation files: SimVer 3 (all places); versions 1 (20 places) and 2 (48) are read.
# - nugame: [RACEHULLS] (Alt-B) and [GAME] RaceHulls up to 255 entries, values longer than
#   255 characters are no longer cut.

# ---------------------------------------------------------------- vpadata.pas
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "        NUM_HULLS\t = 232;   {4.0: was 220; planets.nu has 232 hull types}\n"
           "        MAX_RH       = 48;    {4.1.74: hull places of a race (planets.nu); THost/PHost use 1..20}",
"        NUM_HULLS\t = 255;   {4.0: was 220; planets.nu has 232 hull types; 4.1.75: 255 (room for new planets.nu hulls, a hull id fits a byte)}\n"
"        MAX_RH       = NUM_HULLS;   {4.1.74: hull places of a race (planets.nu); THost/PHost use 1..20; 4.1.75: was 48 - a race list is never cut}", s)
s = lit(f, "HH          : array [1..MAX_RH] of int; {4.1.74: was 1..20; 21..48 planets.nu only, see BaseToOld}",
           "HH          : array [1..MAX_RH] of int; {4.1.74: was 1..20; 21..MAX_RH planets.nu only, see BaseToOld; 4.1.75: MAX_RH = 255}", s)
s = lit(f, "{ HULX  4.1.74: base hull places 21..MAX_RH, N * (planet, 28 ints) }",
           "{ HULX  4.1.74: base hull places 21..MAX_RH, N * (planet, 28 ints); 4.1.75: N * (planet, places 21..hm) }", s)
s = lit(f, "procedure BaseToOld (var b:BRec; var o:OldBRec);\nfunction  BaseHas48",
"""procedure BaseToOld (var b:BRec; var o:OldBRec);
procedure BaseFromN (var o; places:int; var b:BRec);  {4.1.75: a file record with 20..n hull places}
function  BaseHas48""", s)
s = lit(f, """procedure BaseToOld (var b:BRec; var o:OldBRec);
  begin
    Move(b,o[1],72);
    Move(b.WW,o[73],OldBRecSize-72);
  end;""",
"""procedure BaseToOld (var b:BRec; var o:OldBRec);
  begin
    Move(b,o[1],72);
    Move(b.WW,o[73],OldBRecSize-72);
  end;

{ 4.1.75: base record of a file with "places" hull places (>=20): owner..HH[20] (72 bytes),
  HH[21..places], WW..cBn (86 bytes) - OldBRecSize+(places-20)*2 bytes.  Places beyond
  MAX_RH are dropped. }
procedure BaseFromN (var o; places:int; var b:BRec);
  var n : int;
  begin
    FillChar(b,SizeOf(b),0);
    if places<20 then Exit;
    n:=places; if n>MAX_RH then n:=MAX_RH;
    Move(o,b,72);
    if n>20 then Move(pointer(PtrUInt(@o)+72)^,b.HH[21],(n-20)*2);
    Move(pointer(PtrUInt(@o)+72+PtrUInt(places-20)*2)^,b.WW,OldBRecSize-72);
  end;""", s)

# Hull48Get / ReadTrueHull: lines longer than 255 characters (255 places)
s = lit(f, """        s,v     : string;
        want,sec: string[12];
        p,q,n   : int;""",
"""        s,v     : AnsiString;   {4.1.75: was string - with 255 places a line is longer than 255 characters}
        want,sec: string[12];
        p,q,n   : int;""", s)
s = lit(f, "            v:=Copy(s,p+1,255)+',';\n            n:=21;",
           "            v:=Copy(s,p+1,Length(s))+',';   {4.1.75: was 255}\n            n:=21;", s)
s = lit(f, """        tf      : text;
        s,sec,key : string;
        p       : int;""",
"""        tf      : text;
        s       : AnsiString;   {4.1.75: was string - up to 255 hulls in one line}
        sec,key : string;
        p       : int;""", s)
s = lit(f, """      while (key<>'') and (key[Length(key)] in [' ',#9]) do Delete(key,Length(key),1);
      s:=Copy(s,p+1,255);""",
"""      while (key<>'') and (key[Length(key)] in [' ',#9]) do Delete(key,Length(key),1);
      s:=Copy(s,p+1,Length(s));        {4.1.75: was 255}""", s)

# database: B_TAG records of another size (places 21..n inline), HULX with up to 255 places
s = lit(f, """        hxnum,es: long;
        hx      : array [0..MAX_RH-20] of int;""",
"""        hxnum,es: long;
        hx      : array [0..MAX_RH-20] of int;   {4.1.75: MAX_RH = 255}
        bx      : array [1..1024] of byte;      {4.1.75: base record of another size}
        bs      : long;""", s)
s = lit(f, """            else if b.size div b.number-2=OldBRecSize then   {4.1.74: the layout of the file (20 hull places)}
            begin
              BlockRead(f,ob,OldBRecSize);
              BaseFromOld(ob,base[k]^);
            end
            else BlockRead(f,base[k]^,SizeOf(BRec));""",
"""            else if b.size div b.number-2=OldBRecSize then   {4.1.74: the layout of the file (20 hull places)}
            begin
              BlockRead(f,ob,OldBRecSize);
              BaseFromOld(ob,base[k]^);
            end
            else                                     {4.1.75: 20+n hull places inline (not written so far)}
            begin
              bs:=b.size div b.number-2;
              FillChar(base[k]^,SizeOf(BRec),0);
              if (bs>OldBRecSize) and (bs<=SizeOf(bx)) and ((bs-OldBRecSize) mod 2=0) then
              begin
                BlockRead(f,bx,bs);
                BaseFromN(bx,20+(bs-OldBRecSize) div 2,base[k]^);
              end
              else if bs>0 then Seek(f,FilePos(f)+bs);
            end;""", s)
save(f, s)

# ---------------------------------------------------------------- vpaexit.pas
f = 'vpa/vpaexit.pas'; s = load(f)
s = lit(f, "\tob\t\t: OldBRec;\t{4.1.74}\n\thn\t\t: int;",
           "\tob\t\t: OldBRec;\t{4.1.74}\n\thn\t\t: int;\n\thm,hk\t\t: int;\t\t{4.1.75: highest hull place in use}", s)
s = lit(f, """	hn:=0;					{4.1.74: hull places 21..MAX_RH in a block of their own}
	for i:=1 to NUM_PLANETS do
	  if (base[i]<>nil) and BaseHas48(base[i]^) then inc(hn);
	if hn>0 then
	begin
	  b.tag:=HX_TAG;
	  b.size:=long(hn)*(2+(MAX_RH-20)*2);""",
"""	hn:=0; hm:=20;				{4.1.74: hull places 21..MAX_RH in a block of their own}
	for i:=1 to NUM_PLANETS do
	  if (base[i]<>nil) and BaseHas48(base[i]^) then
	  begin
	    inc(hn);
	    for hk:=MAX_RH downto 21 do		{4.1.75: only the places 21..hm, hm = highest place in use}
	      if base[i]^.HH[hk]<>0 then begin if hk>hm then hm:=hk; Break end;
	  end;
	if hn>0 then
	begin
	  b.tag:=HX_TAG;
	  b.size:=long(hn)*(2+(hm-20)*2);	{4.1.75: was MAX_RH-20 (28) places; 4.1.74 reads 21..48 of any size}""", s)
s = lit(f, "\t      BlockWrite(f,base[i]^.HH[21],(MAX_RH-20)*2);",
           "\t      BlockWrite(f,base[i]^.HH[21],(hm-20)*2);\t{4.1.75}", s)
save(f, s)

# ---------------------------------------------------------------- simul.pas
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, "      SimVer  = 2;               {4.1.74: base records with MAX_RH hull places (1 is read as well)}",
           "      SimVer  = 3;               {4.1.74: base records with MAX_RH hull places (1 is read as well); 4.1.75: 3 = 255 places (1 and 2 = 20 and 48 are read)}", s)
s = lit(f, """{ 4.1.74: bases of a version 1 file (20 hull places) }
const SimOldB : boolean = No;
function RdBasesOld (var f:file; var arr) : boolean;
  var a : PPtrArr;
      i,n,k : int;
      ob : OldBRec;""",
"""{ 4.1.74: bases of a version 1 file (20 hull places); 4.1.75: version 2 (48 places) too }
const SimBPl : int = 0;              {4.1.75: hull places of the base records in the file, 0 = SizeOf(BRec) (was SimOldB)}
function RdBasesOld (var f:file; var arr) : boolean;
  var a : PPtrArr;
      i,n,k : int;
      ob : array [1..SizeOf(BRec)] of byte;   {4.1.75: was OldBRec}""", s)
s = lit(f, """      BlockRead(f,ob,OldBRecSize);
      if IOResult<>0 then Exit;
      GetMem(a^[i-1],SizeOf(BRec));
      BaseFromOld(ob,bptr(a^[i-1])^);""",
"""      BlockRead(f,ob,OldBRecSize+(SimBPl-20)*2);   {4.1.75}
      if IOResult<>0 then Exit;
      GetMem(a^[i-1],SizeOf(BRec));
      BaseFromN(ob,SimBPl,bptr(a^[i-1])^);         {4.1.75: was BaseFromOld}""", s)
s = lit(f, "((SimOldB and RdBasesOld(f,base)) or ((not SimOldB) and RdPtrs(f,base,1,NUM_PLANETS,SizeOf(BRec))))",
           "(((SimBPl>0) and RdBasesOld(f,base)) or ((SimBPl=0) and RdPtrs(f,base,1,NUM_PLANETS,SizeOf(BRec))))", s)
s = lit(f, "(s8<>'VPA64SIM') or ((v<>SimVer) and (v<>1)) or (pl<>player)",
           "(s8<>'VPA64SIM') or ((v<>SimVer) and (v<>1) and (v<>2)) or (pl<>player)", s)
s = lit(f, "    SimOldB:=(v=1);                    {4.1.74: bases with 20 hull places}",
           "    if v=1 then SimBPl:=20 else if v=2 then SimBPl:=48 else SimBPl:=0;   {4.1.74: bases with 20 hull places; 4.1.75: 48 (4.1.74)}", s)
s = lit(f, "    SimOldB:=No;                       {4.1.74}",
           "    SimBPl:=0;                         {4.1.74; 4.1.75}", s)
save(f, s)

# ---------------------------------------------------------------- building.pas
f = 'vpa/building.pas'; s = load(f)
# bldN is a byte: with up to 255 hulls the step must not wrap around
s = lit(f, """                    inc(bldN[j],jj);
                    if (bldN[j]=0) or (bldN[j]>ii) then dec(bldN[j],ii*kk);""",
"""                    nn:=bldN[j]+jj;               {4.1.75: in int, bldN is a byte (up to 255 hulls)}
                    if (nn<=0) or (nn>ii) then dec(nn,ii*kk);
                    if (nn<1) or (nn>ii) then nn:=IIF(kk<0,ii,1);
                    bldN[j]:=nn;""", s)
s = lit(f, "        HOff            : int;       {4.1.74: the hull list shows the places HOff+1..HOff+20 (planets.nu: up to MAX_RH)}",
           "        HOff            : int;       {4.1.74: the hull list shows the places HOff+1..HOff+20 (planets.nu: up to MAX_RH)}\n"
           "        nn              : int;       {4.1.75: up/down in the lists}", s)
save(f, s)

# ---------------------------------------------------------------- vpa2.pas
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """        for i:=1 to MAX_RH do            {4.1.74: was 20}
        begin
          l:=RaceHull[myrace,i];
          if HullFit(l,mass1,mass2) then
          begin""",
"""        for i:=1 to MAX_RH do            {4.1.74: was 20}
        begin
          l:=RaceHull[myrace,i];
          if j>=HY1 then Break;          {4.1.75: the list ends at the bottom of the panel}
          if HullFit(l,mass1,mass2) then
          begin""", s)
save(f, s)

# ---------------------------------------------------------------- nugame.pas
f = 'unit/nugame.pas'; s = load(f)
s = lit(f, "const NuMaxHull = 232;",
           "const NuMaxHull = 255;   {4.1.75: was 232 - as VPAData.NUM_HULLS}", s)
s = lit(f, "      NuRaceHull  : array [1..12,1..64] of word;          {         as places in HULLSPEC.DAT }",
           "      NuRaceHull  : array [1..12,1..NuMaxHull] of word;   {         as places in HULLSPEC.DAT; 4.1.75: was 1..64 }", s)
s = lit(f, "          while (Trim(v)<>'') and (NuRaceHullN[n]<64) do",
           "          while (Trim(v)<>'') and (NuRaceHullN[n]<NuMaxHull) do   { 4.1.75: was 64 }", s)
s = lit(f, "      MaxRH  = 100;", "      MaxRH  = NuMaxHull;   { 4.1.75: was 100 }", s)
s = lit(f, """      k:=Trim(Copy(line,1,p-1));
      v:=Copy(line,p+1,255);
      if sec<>'SETTINGS' then""",
"""      k:=Trim(Copy(line,1,p-1));
      v:=Copy(line,p+1,Length(line));     { 4.1.75: was 255 - [RACEHULLS] and RaceHulls can be longer }
      if sec<>'SETTINGS' then""", s)
save(f, s)
