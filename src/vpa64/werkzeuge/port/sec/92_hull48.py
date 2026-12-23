# ==== 4.1.74 (b2): build screen "n" (backlog 37) and up to 48 hulls per race for planets.nu ====
# (C) 2026 by Steffen Frey, MPL 2.0
#
# - Backlog 37: the build screen's "n" (PretendHost, player+20 = read only) showed the
#   Alt-B race catalogue, because Alt-B (4.1.33) took player>20 as its marker.  Alt-B has
#   its own flag AltBView now; player>20 means "read only" again.
# - planets.nu: the own race can build up to MAX_RH = 48 hulls (c2nu.pl 0.4.40 writes
#   [TRUEHULL] in VPA64NU.INI and the places 21..48 of the base storage in VPA64BASEn.INI
#   [HULLNOW]/[HULLOLD]).  RaceHull rows and BRec.HH have 48 places in memory; files keep
#   their formats: TRUEHULL.DAT/BDATA/TRN 20 places, the database writes the base records
#   in the 4.1.73 layout (B_TAG) and the places 21..48 in an extra block HULX, the
#   simulation files get SimVer 2 (version 1 files are still read).

# ---------------------------------------------------------------- vpadata.pas
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "{4.0: was 220; planets.nu has 232 hull types}",
"""{4.0: was 220; planets.nu has 232 hull types}
        MAX_RH       = 48;    {4.1.74: hull places of a race (planets.nu); THost/PHost use 1..20}""", s)
s = lit(f, "                    HH          : array [1..20] of int;",
"                    HH          : array [1..MAX_RH] of int; {4.1.74: was 1..20; 21..48 planets.nu only, see BaseToOld}", s)
s = lit(f, "        RaceHull: array [1..NUM_RACES,1..20] of word; {4.0: row 12 stays empty, TRUEHULL.DAT has eleven}",
"        RaceHull: array [1..NUM_RACES,1..MAX_RH] of word; {4.0: row 12 stays empty, TRUEHULL.DAT has eleven; 4.1.74: was 1..20}", s)
s = lit(f, "        RP_TAG  = $52504552;    { REPR  4.1.71: PHost repair reports, N*10 bytes (as in VPA-Linux 56d6239) }",
"""        RP_TAG  = $52504552;    { REPR  4.1.71: PHost repair reports, N*10 bytes (as in VPA-Linux 56d6239) }
        HX_TAG  = $584C5548;    { HULX  4.1.74: base hull places 21..MAX_RH, N * (planet, 28 ints) }""", s)
s = lit(f, "procedure Base11Save;\nfunction  ShipIsHere",
"""procedure Base11Save;
{ 4.1.74: base records of 4.1.73 and older (20 hull places): database (B_TAG), simulation files }
const   OldBRecSize = 158;
type    OldBRec = array [1..OldBRecSize] of byte;
        TH48    = array [21..MAX_RH] of int;
procedure BaseFromOld (var o:OldBRec; var b:BRec);
procedure BaseToOld (var b:BRec; var o:OldBRec);
function  BaseHas48 (var b:BRec) : boolean;          { a hull place 21..MAX_RH is not 0 }
function  Hull48Get (old:boolean; id:int; var b:BRec) : boolean;
procedure ReadTrueHull (var f:file);                 { TRUEHULL.DAT, then [TRUEHULL] of VPA64NU.INI }
var     NuHullSlots : int;      {4.1.74: hull places of the own race (planets.nu up to MAX_RH)}
        NuHullsCut  : int;      {4.1.74: hulls planets.nu lists beyond MAX_RH (not buildable here)}
function  ShipIsHere""", s)

# file layouts without assuming HH is 20 places long
s = lit(f, """procedure BaseFromDat (var d:BDatRec; var b:BRec);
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
  end;""",
"""procedure BaseFromDat (var d:BDatRec; var b:BRec);
  begin
    FillChar(b,SizeOf(b),0);    {4.1.74: hull places 21..MAX_RH, LL[11], TT[11] = 0}
    Move(d[1],b,72);            {4.1.74: owner..HH[20]}
    Move(d[73],b.WW,40);        {        WW, LL[1..10]}
    Move(d[113],b.TT,20);
    Move(d[133],b.fighters,22);
  end;

procedure BaseToDat (var b:BRec; var d:BDatRec);
  begin
    Move(b,d[1],72);            {4.1.74: owner..HH[20]}
    Move(b.WW,d[73],40);
    Move(b.TT,d[113],20);
    Move(b.fighters,d[133],22);
  end;

{ 4.1.74: BRec of 4.1.73 and older: owner..HH[20] (72 bytes), WW..cBn (86 bytes) }
procedure BaseFromOld (var o:OldBRec; var b:BRec);
  begin
    FillChar(b,SizeOf(b),0);
    Move(o[1],b,72);
    Move(o[73],b.WW,OldBRecSize-72);
  end;

procedure BaseToOld (var b:BRec; var o:OldBRec);
  begin
    Move(b,o[1],72);
    Move(b.WW,o[73],OldBRecSize-72);
  end;

function BaseHas48 (var b:BRec) : boolean;
  var i : int;
  begin
    BaseHas48:=Yes;
    for i:=21 to MAX_RH do if b.HH[i]<>0 then Exit;
    BaseHas48:=No;
  end;

{ 4.1.74: VPA64BASEn.INI, c2nu.pl 0.4.40: [HULLNOW]/[HULLOLD] planet=hulls of the places 21,22,...
  in store (as ordered / at the beginning of the turn).  Without a line the places stay 0. }
function Hull48Get (old:boolean; id:int; var b:BRec) : boolean;
  var   tf      : text;
        s,v     : string;
        want,sec: string[12];
        p,q,n   : int;
        k,code  : long;
        fm      : byte;
  begin
    Hull48Get:=No;
    for n:=21 to MAX_RH do b.HH[n]:=0;
    if not Addon.NU then Exit;
    if old then want:='[HULLOLD]' else want:='[HULLNOW]';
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
      if s[1]='[' then sec:=UpperCase(Copy(s,1,12))
      else if sec=want then
      begin
        p:=Pos('=',s);
        if p>1 then
        begin
          Val(Copy(s,1,p-1),k,code);
          if (code=0) and (k=id) then
          begin
            v:=Copy(s,p+1,255)+',';
            n:=21;
            while (n<=MAX_RH) and (v<>'') do
            begin
              q:=Pos(',',v);
              if q=0 then Break;
              Val(Copy(v,1,q-1),k,code);
              if code=0 then b.HH[n]:=k;
              Delete(v,1,q);
              inc(n);
            end;
            Hull48Get:=Yes;
            Break;
          end;
        end;
      end;
    end;
    Close(tf);
    if IOResult<>0 then ;
  end;

{ 4.1.74: TRUEHULL.DAT has eleven rows of 20 places; planets.nu (c2nu.pl 0.4.40) lists the
  hulls of the own race up to MAX_RH in [TRUEHULL] of VPA64NU.INI ("race = place,place,...")
  and in [GAME] HullsCut how many planets.nu lists beyond that }
procedure ReadTrueHull (var f:file);
  var   th      : array [1..11,1..20] of word;
        i,k,r,n : int;
        tf      : text;
        s,sec,key : string;
        p       : int;
        x,code  : long;
        fm      : byte;
        l       : array [1..MAX_RH] of word;
  begin
    FillChar(RaceHull,SizeOf(RaceHull),0);
    FillChar(th,SizeOf(th),0);
    BlockRead(f,th,11*20*2); {4.0: the file has eleven rows}
    for i:=1 to 11 do for k:=1 to 20 do RaceHull[i,k]:=th[i,k];
    NuHullSlots:=0; NuHullsCut:=0;
    if not Addon.NU then Exit;
    r:=Race[player];
    if (r>=1) and (r<=NUM_RACES) then
      while (NuHullSlots<MAX_RH) and (RaceHull[r,NuHullSlots+1]<>0) do inc(NuHullSlots);
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(tf,addir+'VPA64NU.INI'); Reset(tf);
    FileMode:=fm;
    if IOResult<>0 then Exit;
    sec:='';
    while not Eof(tf) do
    begin
      ReadLn(tf,s);
      if IOResult<>0 then Break;
      while (s<>'') and (s[1] in [' ',#9]) do Delete(s,1,1);
      if (s='') or (s[1]=';') then Continue;
      if s[1]='[' then begin sec:=UpperCase(s); Continue end;
      p:=Pos('=',s);
      if p<2 then Continue;
      key:=UpperCase(Copy(s,1,p-1));
      while (key<>'') and (key[Length(key)] in [' ',#9]) do Delete(key,Length(key),1);
      s:=Copy(s,p+1,255);
      if (Copy(sec,1,6)='[GAME]') and (key='HULLSCUT') then
      begin
        while (s<>'') and (s[1]=' ') do Delete(s,1,1);
        Val(s,x,code);
        if (code=0) and (x>NuHullsCut) then NuHullsCut:=x;
      end
      else if Copy(sec,1,10)='[TRUEHULL]' then
      begin
        Val(key,x,code);
        if (code<>0) or (x<1) or (x>NUM_RACES) then Continue;
        r:=x; n:=0; k:=0;
        s:=s+',';
        while s<>'' do
        begin
          p:=Pos(',',s);
          if p=0 then Break;
          key:=Copy(s,1,p-1);
          Delete(s,1,p);
          while (key<>'') and (key[1]=' ') do Delete(key,1,1);
          while (key<>'') and (key[Length(key)]=' ') do Delete(key,Length(key),1);
          if key='' then Continue;
          Val(key,x,code);
          if code<>0 then Continue;
          if n<MAX_RH then begin inc(n); if (x<0) or (x>NUM_HULLS) then x:=0; l[n]:=x end
          else inc(k);                       { more than MAX_RH: cut here }
        end;
        if n>0 then
        begin
          for i:=1 to MAX_RH do if i<=n then RaceHull[r,i]:=l[i] else RaceHull[r,i]:=0;
          if r=Race[player] then
          begin
            NuHullSlots:=n;
            if k>NuHullsCut then NuHullsCut:=k;
          end;
        end;
      end;
    end;
    Close(tf);
    if IOResult<>0 then ;
    if NuHullsCut>0 then
    begin
      Writeln;
      Writeln('WARNING: planets.nu lists ',NuHullSlots+NuHullsCut,' hulls your race can build, VPA64 handles');
      Writeln('         only the first ',MAX_RH,': ',NuHullsCut,' cannot be built here (use the planets.nu client).');
      StartLog('WARNING: '+NStr0(NuHullsCut)+' buildable hulls beyond '+NStr0(MAX_RH)+' cut off');
      GPause:=Yes;
    end;
  end;""", s)

s = lit(f, """    ReadBaseDat(f,b);           {4.1.0}
    CloseData(f);
    Base11Get(Yes,id,b.LL[11],b.TT[11]);""",
"""    ReadBaseDat(f,b);           {4.1.0}
    CloseData(f);
    Base11Get(Yes,id,b.LL[11],b.TT[11]);
    Hull48Get(Yes,id,b);        {4.1.74}""", s)

# Base11Save: also the hull places 21..48
s = lit(f, """        ol,ot   : array [1..2] of ^IntArr;
  begin
    if (not Addon.NU) or (BDis=nil) or (BDisN<=0) then Exit;
    if IOResult<>0 then ;
    GetMem(ol[1],BDisN*2); GetMem(ol[2],BDisN*2);""",
"""        ol,ot   : array [1..2] of ^IntArr;
        oh      : ^TH48;    {4.1.74: [HULLOLD] of every base, BDisN entries}
        bb      : BRec;
        m       : int;
  begin
    if (not Addon.NU) or (BDis=nil) or (BDisN<=0) then Exit;
    if IOResult<>0 then ;
    GetMem(oh,long(BDisN)*SizeOf(TH48));            {4.1.74}
    for i:=1 to BDisN do
    begin
      Hull48Get(Yes,BDis^[i].id,bb);
      Move(bb.HH[21],TH48Ptr(oh,i)^,SizeOf(TH48));
    end;
    GetMem(ol[1],BDisN*2); GetMem(ol[2],BDisN*2);""", s)
s = lit(f, """          Writeln(tf,id,'=',l,',',t);
        end;
      end;
      Close(tf);""",
"""          Writeln(tf,id,'=',l,',',t);
        end;
      end;
      if NuHullSlots>20 then           {4.1.74: hull places 21..NuHullSlots}
      begin
        Writeln(tf,'; planet=hulls of the places 21,22,... in store   [HULLNOW] as ordered, [HULLOLD] at the beginning of the turn');
        for pass:=1 to 2 do
        begin
          if pass=1 then Writeln(tf,'[HULLNOW]') else Writeln(tf,'[HULLOLD]');
          for i:=1 to BDisN do
          begin
            id:=BDis^[i].id;
            Move(TH48Ptr(oh,i)^,bb.HH[21],SizeOf(TH48));
            b:=TEnd^.data^.base[id];
            if (pass=1) and (b<>nil) then Move(b^.HH[21],bb.HH[21],SizeOf(TH48));
            Write(tf,id,'=');
            for m:=21 to Min(NuHullSlots,MAX_RH) do
            begin
              if m>21 then Write(tf,',');
              Write(tf,bb.HH[m]);
            end;
            Writeln(tf);
          end;
        end;
      end;
      Close(tf);""", s)
s = lit(f, "    FreeMem(ol[1],BDisN*2); FreeMem(ol[2],BDisN*2);\n  end;",
"    FreeMem(ol[1],BDisN*2); FreeMem(ol[2],BDisN*2);\n    FreeMem(oh,long(BDisN)*SizeOf(TH48));            {4.1.74}\n  end;", s)
# helper for the pointer arithmetic, placed before Base11Save
s = lit(f, "procedure Base11Save;\n  var   tf      : text;",
"""{4.1.74: entry i (1..) of a block of TH48}
function TH48Ptr (p:pointer; i:int) : pointer;
  begin
    TH48Ptr:=pointer(PtrUInt(p)+PtrUInt(i-1)*SizeOf(TH48));
  end;

procedure Base11Save;
  var   tf      : text;""", s)

# database: base records in the 4.1.73 layout, places 21..48 in HULX
s = lit(f, "        rep     : RepairRec;            {4.1.71}",
"""        rep     : RepairRec;            {4.1.71}
        ob      : OldBRec;              {4.1.74}
        hxpos,hxsize : long;            {4.1.74: block HULX of the turn}
        hxnum,es: long;
        hx      : array [0..MAX_RH-20] of int;""", s)
s = lit(f, "    NewTurnData(t);\n    with t^.data^ do\n    begin\n      repeat",
"    NewTurnData(t);\n    hxpos:=0; hxnum:=0; hxsize:=0;     {4.1.74}\n    with t^.data^ do\n    begin\n      repeat", s)
s = lit(f, """              BaseFromDat(BaseDatBuf,base[k]^);
            end
            else BlockRead(f,base[k]^,SizeOf(BRec));""",
"""              BaseFromDat(BaseDatBuf,base[k]^);
            end
            else if b.size div b.number-2=OldBRecSize then   {4.1.74: the layout of the file (20 hull places)}
            begin
              BlockRead(f,ob,OldBRecSize);
              BaseFromOld(ob,base[k]^);
            end
            else BlockRead(f,base[k]^,SizeOf(BRec));""", s)
s = lit(f, """        if b.tag<>T_TAG then
        begin
          t^.unk:=Yes;
          Seek(f,fp+b.size);
        end;""",
"""        if b.tag=HX_TAG then            {4.1.74: read after all blocks, the bases must be there}
        begin
          hxpos:=fp; hxnum:=b.number; hxsize:=b.size;
          Seek(f,fp+b.size);
        end else
        if b.tag<>T_TAG then
        begin
          t^.unk:=Yes;
          Seek(f,fp+b.size);
        end;""", s)
s = lit(f, """      until Eof(f) or (b.tag=T_TAG);
      if (t<>TEnd) and (xyplan[1,1]=-30000) then""",
"""      until Eof(f) or (b.tag=T_TAG);
      if (hxpos>0) and (hxnum>0) then  {4.1.74: hull places 21..MAX_RH}
      begin
        es:=hxsize div hxnum;
        Seek(f,hxpos);
        if es>=4 then
          for i:=1 to hxnum do
          begin
            FillChar(hx,SizeOf(hx),0);
            BlockRead(f,hx,MinL(es,SizeOf(hx)));
            if es>SizeOf(hx) then Seek(f,FilePos(f)+es-SizeOf(hx));
            if IOResult<>0 then Break;
            k:=hx[0];
            if (k>=1) and (k<=NUM_PLANETS) and (base[k]<>nil) then
              Move(hx[1],base[k]^.HH[21],(MAX_RH-20)*2);
          end;
        if IOResult<>0 then ;
      end;
      if (t<>TEnd) and (xyplan[1,1]=-30000) then""", s)
# own ship designs: all places
s = lit(f, """    for i:=1 to 20 do
      if hull=RaceHull[myrace,i] then begin OwnShipDesign:=Yes; Break end;""",
"""    for i:=1 to MAX_RH do                {4.1.74: was 20}
      if hull=RaceHull[myrace,i] then begin OwnShipDesign:=Yes; Break end;""", s)
save(f, s)

# ---------------------------------------------------------------- vpainit.pas
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, """    FillChar(RaceHull,SizeOf(RaceHull),0);
    BlockRead(f,RaceHull,11*20*2); {4.0: the file has eleven rows}""",
"""    ReadTrueHull(f);           {4.1.74: 20 places per row in the file, up to MAX_RH for planets.nu}""", s)
s = lit(f, "            if racenr=player then Base11Get(No,k,b.LL[11],b.TT[11]);",
"""            if racenr=player then Base11Get(No,k,b.LL[11],b.TT[11]);
            if racenr=player then Hull48Get(No,k,b);   {4.1.74}""", s)
save(f, s)

# ---------------------------------------------------------------- vpaexit.pas
f = 'vpa/vpaexit.pas'; s = load(f)
s = lit(f, "const   KnownTagN	= 24;   {4.1.71: REPR}", "const   KnownTagN	= 25;   {4.1.71: REPR; 4.1.74: HULX}", s)
s = lit(f, "        SEXP_TAG,PEXP_TAG,BQ_TAG,NS_TAG,FL_TAG,RP_TAG );",
"        SEXP_TAG,PEXP_TAG,BQ_TAG,NS_TAG,FL_TAG,RP_TAG,HX_TAG );   {4.1.74: HULX}", s)
s = lit(f, "	a		: array [1..2,1..10] of byte absolute m;\n  begin\n    if ResMem=nil then RunError(251);",
"	a		: array [1..2,1..10] of byte absolute m;\n	ob		: OldBRec;	{4.1.74}\n	hn		: int;\n  begin\n    if ResMem=nil then RunError(251);", s)
s = lit(f, """	b.tag:=B_TAG;
	b.size:=long(bn)*(SizeOf(BRec)+2);
	b.number:=bn;
	BlockWrite(f,b,SizeOf(b));
	for i:=1 to NUM_PLANETS do
	  if base[i]<>nil then
	  begin
	    BlockWrite(f,i,2);
	    BlockWrite(f,base[i]^,SizeOf(BRec));
	  end;
	if IOResult<>0 then RunError(252);
      end;""",
"""	b.tag:=B_TAG;
	b.size:=long(bn)*(OldBRecSize+2);	{4.1.74: the layout of 4.1.73 (20 hull places), readable by older versions}
	b.number:=bn;
	BlockWrite(f,b,SizeOf(b));
	for i:=1 to NUM_PLANETS do
	  if base[i]<>nil then
	  begin
	    BlockWrite(f,i,2);
	    BaseToOld(base[i]^,ob);
	    BlockWrite(f,ob,OldBRecSize);
	  end;
	if IOResult<>0 then RunError(252);
	hn:=0;					{4.1.74: hull places 21..MAX_RH in a block of their own}
	for i:=1 to NUM_PLANETS do
	  if (base[i]<>nil) and BaseHas48(base[i]^) then inc(hn);
	if hn>0 then
	begin
	  b.tag:=HX_TAG;
	  b.size:=long(hn)*(2+(MAX_RH-20)*2);
	  b.number:=hn;
	  BlockWrite(f,b,SizeOf(b));
	  for i:=1 to NUM_PLANETS do
	    if (base[i]<>nil) and BaseHas48(base[i]^) then
	    begin
	      BlockWrite(f,i,2);
	      BlockWrite(f,base[i]^.HH[21],(MAX_RH-20)*2);
	    end;
	  if IOResult<>0 then RunError(252);
	end;
      end;""", s)
save(f, s)

# ---------------------------------------------------------------- simul.pas
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, "      SimVer  = 1;", "      SimVer  = 2;               {4.1.74: base records with MAX_RH hull places (1 is read as well)}", s)
s = lit(f, "{ the rest (messages, marks, ...) is taken from the real turn }\nfunction RdTD (var f:file) : tdptr;",
"""{ 4.1.74: bases of a version 1 file (20 hull places) }
const SimOldB : boolean = No;
function RdBasesOld (var f:file; var arr) : boolean;
  var a : PPtrArr;
      i,n,k : int;
      ob : OldBRec;
  begin
    RdBasesOld:=No;
    a:=@arr;
    for i:=1 to NUM_PLANETS do a^[i-1]:=nil;
    BlockRead(f,n,SizeOf(n));
    if (IOResult<>0) or (n<0) or (n>NUM_PLANETS) then Exit;
    for k:=1 to n do
    begin
      BlockRead(f,i,SizeOf(i));
      if (IOResult<>0) or (i<1) or (i>NUM_PLANETS) then Exit;
      BlockRead(f,ob,OldBRecSize);
      if IOResult<>0 then Exit;
      GetMem(a^[i-1],SizeOf(BRec));
      BaseFromOld(ob,bptr(a^[i-1])^);
    end;
    RdBasesOld:=Yes;
  end;

{ the rest (messages, marks, ...) is taken from the real turn }
function RdTD (var f:file) : tdptr;""", s)
s = lit(f, "          RdPtrs(f,base,1,NUM_PLANETS,SizeOf(BRec)) and",
"          ((SimOldB and RdBasesOld(f,base)) or ((not SimOldB) and RdPtrs(f,base,1,NUM_PLANETS,SizeOf(BRec)))) and   {4.1.74}", s)
s = lit(f, "(s8<>'VPA64SIM') or (v<>SimVer) or (pl<>player)",
"(s8<>'VPA64SIM') or ((v<>SimVer) and (v<>1)) or (pl<>player)", s)
save(f, s)
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """    begin Close(f); if IOResult<>0 then ; Exit end;
    for k:=1 to nn do
    begin
      S:=RdTD(f);""",
"""    begin Close(f); if IOResult<>0 then ; Exit end;
    SimOldB:=(v=1);                    {4.1.74: bases with 20 hull places}
    for k:=1 to nn do
    begin
      S:=RdTD(f);""", s)
s = lit(f, """    Close(f);
    if IOResult<>0 then ;
    if dirty<1 then dirty:=1;
    LoadDB:=Yes;""",
"""    Close(f);
    SimOldB:=No;                       {4.1.74}
    if IOResult<>0 then ;
    if dirty<1 then dirty:=1;
    LoadDB:=Yes;""", s)
# hull places 21..48
s = lit(f, "      if (b=nil) or (b^.owner<>player) or (b^.cHl<1) or (b^.cHl>20) then Continue;",
"      if (b=nil) or (b^.owner<>player) or (b^.cHl<1) or (b^.cHl>MAX_RH) then Continue;   {4.1.74: was 20}", s)
s = lit(f, """        for k:=1 to 20 do
        begin
          delta:=bsB^.HH[k]-bsA^.HH[k];""",
"""        for k:=1 to MAX_RH do            {4.1.74: was 20}
        begin
          delta:=bsB^.HH[k]-bsA^.HH[k];""", s)
s = lit(f, "          if (bsB^.cHl>=1) and (bsB^.cHl<=20) then h:=RaceHull[MyRaceRow,bsB^.cHl];",
"          if (bsB^.cHl>=1) and (bsB^.cHl<=MAX_RH) then h:=RaceHull[MyRaceRow,bsB^.cHl];   {4.1.74: was 20}", s)
save(f, s)

# ---------------------------------------------------------------- other loops over the hull places
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """        for i:=1 to 20 do
        begin
          l:=RaceHull[myrace,i];""",
"""        for i:=1 to MAX_RH do            {4.1.74: was 20}
        begin
          l:=RaceHull[myrace,i];""", s)
save(f, s)
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, """      for i:=1 to 20 do
        for j:=1 to HH[i] do""",
"""      for i:=1 to MAX_RH do              {4.1.74: was 20}
        for j:=1 to HH[i] do""", s)
save(f, s)
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, """    for x:=1 to 20 do
      if lbase^.HH[x]-b.HH[x]>0 then""",
"""    for x:=1 to MAX_RH do                {4.1.74: was 20}
      if lbase^.HH[x]-b.HH[x]>0 then""", s)
save(f, s)
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, """      for k:=1 to 20 do
      begin
        h:=RaceHull[r,k];""",
"""      for k:=1 to MAX_RH do              {4.1.74: was 20}
      begin
        h:=RaceHull[r,k];""", s)
save(f, s)

# ---------------------------------------------------------------- building.pas
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """        RHSave    : array [1..NUM_RACES,1..20] of word;""",
"""        RHSave    : array [1..NUM_RACES,1..MAX_RH] of word;   {4.1.74: was 1..20}
        AltBView  : boolean;  {4.1.74: BaseBuild shows the Alt-B view of a race (was player>20, which "n" sets too)}""", s)
s = lit(f, """    for i:=1 to 20 do
    begin
      k:=off+i;
      if k<=NuRaceHullN[r] then RaceHull[r,i]:=NuRaceHull[r,k] else RaceHull[r,i]:=0;
    end;""",
"""    for i:=1 to MAX_RH do               {4.1.74: the view has 20 places, the rest stays empty}
    begin
      k:=off+i;
      if (i<=20) and (k<=NuRaceHullN[r]) then RaceHull[r,i]:=NuRaceHull[r,k] else RaceHull[r,i]:=0;
    end;""", s)
s = lit(f, "        ha              : array [1..20] of boolean;",
"""        ha              : array [1..MAX_RH] of boolean;   {4.1.74: was 1..20}
        HOff            : int;       {4.1.74: the hull list shows the places HOff+1..HOff+20 (planets.nu: up to MAX_RH)}""", s)
# WriteHull: only the visible rows
s = lit(f, """    k:=lbase^.HH[n];
    if k<>0 then s:='('+NStrMax(lbase^.HH[n],1,'+')+')'
            else s:='   ';
    TextAttr:=IIF(highlight,hlc,IIF(ha[n],White,__Gray));
    WriteXY(HX,PY+1+n,Hulls[RaceHull[myrace,n]].name+' '+s);""",
"""    if (n<=HOff) or (n>HOff+20) then Exit;     {4.1.74: not in the visible part of the list}
    k:=lbase^.HH[n];
    if k<>0 then s:='('+NStrMax(lbase^.HH[n],1,'+')+')'
            else s:='   ';
    TextAttr:=IIF(highlight,hlc,IIF(ha[n],White,__Gray));
    WriteXY(HX,PY+1+n-HOff,Hulls[RaceHull[myrace,n]].name+' '+s);""", s)
s = lit(f, "      if (cHl>=1) and (cHl<=20) and (RaceHull[myrace,cHl]>=1) then\n        case j of",
"      if (cHl>=1) and (cHl<=MAX_RH) and (RaceHull[myrace,cHl]>=1) then   {4.1.74: was 20}\n        case j of", s)
# header: Alt-B only with AltBView; the place range for long lists
s = lit(f, """procedure DrawHdr;                       {4.1.33}
  begin
    if player<=20 then begin TextAttr:=White; WriteXY(HX,PY,'Hulls:'); Exit end;""",
"""procedure DrawHdr;                       {4.1.33}
  begin
    if not AltBView then                 {4.1.74: was player<=20 - "n" (read only) sets player>20 too}
    begin
      Clear(HX*8,PY*16,EX*8-10,PY*16+15);
      TextAttr:=White; WriteXY(HX,PY,'Hulls:');
      if maxH>20 then                    {4.1.74: planets.nu, more than 20 hulls}
      begin
        TextAttr:=Yellow;
        WriteXY(HX+7,PY,NStr0(HOff+1)+'-'+NStr0(Min(HOff+20,maxH))+' of '+NStr0(maxH));
        if (NuHullsCut>0) and (maxH>=MAX_RH) then     { planets.nu lists more: cut off (see the start) }
        begin
          TextAttr:=LightRed;
          WriteXY(HX+7+Length(NStr0(HOff+1)+'-'+NStr0(Min(HOff+20,maxH))+' of '+NStr0(maxH))+1,PY,'+'+NStr0(NuHullsCut));
        end;
        TextAttr:=White;
      end;
      Exit;
    end;""", s)
s = lit(f, """    DrawHdr;                         {4.1.33}
    if player>20 then
    begin
      TextAttr:=Yellow;
      WriteXY(StX,StY,'View only');
      TextAttr:=White;
    end;""",
"""    DrawHdr;                         {4.1.33}
    if AltBView then                 {4.1.74: was player>20}
    begin
      TextAttr:=Yellow;
      WriteXY(StX,StY,'View only');
      TextAttr:=White;
    end
    else if player>20 then           {4.1.74: "n" - the next turn, read only}
    begin
      TextAttr:=Yellow;
      WriteXY(StX,StY,'Next turn: view only');
      TextAttr:=White;
    end;
""", s)
# keep the selected hull in the visible part
s = lit(f, "procedure ShowAllHullfuncs(hull:int);",
"""{4.1.74: the hull list scrolls when the race has more than 20 hulls (planets.nu)}
procedure HSee;
  var o : int;
  begin
    if AltBView then Exit;
    o:=HOff;
    if bldN[bldH]<=o then o:=bldN[bldH]-1;
    if bldN[bldH]>o+20 then o:=bldN[bldH]-20;
    if o>maxH-20 then o:=maxH-20;
    if o<0 then o:=0;
    if o=HOff then Exit;
    HOff:=o;
    Clear(HX*8,(PY+2)*16,EX*8-10,(PY+22)*16-1);
    DrawHdr;
    WriteAll;
  end;

procedure ShowAllHullfuncs(hull:int);""", s)
s = lit(f, "    if (k=$3000) and (player<=20) and not clone then     { Alt-B in the build screen }",
"    if (k=$3000) and (player<=20) and (not AltBView) and not clone then     { Alt-B in the build screen }", s)
s = lit(f, "    if (player<=20) or (j<>bldH) then Exit;\n    if hsel then",
"    if (not AltBView) or (j<>bldH) then Exit;    {4.1.74: was player<=20}\n    if hsel then", s)
s = lit(f, "    for ii := 1 to 20 do b0.HH[ii]:=0; ",
"    for ii := 1 to MAX_RH do b0.HH[ii]:=0;     {4.1.74: was 20}", s)
s = lit(f, """  hsel:=player>20;                                    {4.1.33: Alt-B starts at the race}
  if player>20 then ViewLoad(myrace,ViewOff) else ViewOff:=0;""",
"""  hsel:=AltBView;                                     {4.1.33: Alt-B starts at the race; 4.1.74: was player>20}
  if AltBView then ViewLoad(myrace,ViewOff) else ViewOff:=0;""", s)
s = lit(f, """  maxH:=0;
  while (maxH<20) and (RaceHull[myrace,maxH+1]<>0) do inc(maxH);
  if bldN[bldH]>maxH then bldN[bldH]:=1;""",
"""  maxH:=0;
  while (maxH<IIF(AltBView,20,MAX_RH)) and (RaceHull[myrace,maxH+1]<>0) do inc(maxH);   {4.1.74: up to MAX_RH}
  if bldN[bldH]>maxH then bldN[bldH]:=1;
  HOff:=0;                                            {4.1.74}
  if (not AltBView) and (bldN[bldH]>20) then HOff:=bldN[bldH]-20;""", s)
s = lit(f, "      if player>20 then              {4.1.33: Alt-B - blinking arrows at the top}",
"      if AltBView then               {4.1.33: Alt-B - blinking arrows at the top; 4.1.74: was player>20}", s)
s = lit(f, """                    if (bldN[j]=0) or (bldN[j]>ii) then dec(bldN[j],ii*kk);
                    if j=bldH then GetShip;""",
"""                    if (bldN[j]=0) or (bldN[j]>ii) then dec(bldN[j],ii*kk);
                    if j=bldH then begin HSee; GetShip end;   {4.1.74: HSee}""", s)
s = lit(f, "{n}     ord('n'): if (turn=today) then",
"{n}     ord('n'): if (turn=today) and (not AltBView) then   {4.1.74: not in the Alt-B view}", s)
s = lit(f, "   for i:=1 to 20 do lbase^.HH[i]:=0;",
"   for i:=1 to MAX_RH do lbase^.HH[i]:=0;   {4.1.74: was 20}", s)
# Alt-B and "n" set the flag for their BaseBuild
s = lit(f, """   ForceRace:=HullRace;              {4.1.30: HullRace is a race now}
   if (HullFound) then  BaseBuild;""",
"""   ForceRace:=HullRace;              {4.1.30: HullRace is a race now}
   tempAltB:=AltBView; AltBView:=Yes;   {4.1.74}
   if (HullFound) then  BaseBuild;
   AltBView:=tempAltB;""", s)
s = lit(f, """   HullRace : int;
   i,jj : int;
   tempplayer0 : int;""",
"""   HullRace : int;
   i,jj : int;
   tempplayer0 : int;
   tempAltB : boolean;   {4.1.74}""", s)
s = lit(f, """   number      : word;
   h1           : sptr;

begin
   if (turn<>today) or (ltype<>LockP) or (lplan=nil) or (lbase=nil) then Exit;""",
"""   number      : word;
   h1           : sptr;
   tempAltB    : boolean;   {4.1.74}

begin
   if (turn<>today) or (ltype<>LockP) or (lplan=nil) or (lbase=nil) then Exit;""", s)
s = lit(f, """   SWPlan := No;
   (*************************)
   BaseBuild;
   (*************************)""",
"""   SWPlan := No;
   tempAltB:=AltBView; AltBView:=No;   {4.1.74: "n" shows the own hulls of the next turn, not the Alt-B view}
   (*************************)
   BaseBuild;
   (*************************)
   AltBView:=tempAltB;""", s)
# host simulation (RunHost)
s = lit(f, "        if (cHl>=1) and (cHl<=20) and (RaceHull[owner,cHl]>0) then",
"        if (cHl>=1) and (cHl<=MAX_RH) and (RaceHull[owner,cHl]>0) then   {4.1.74: was 20}", s)
s = lit(f, """       for i:=1 to 20 do
       begin
         if (HH[i]-IIF(cHl=i,1,0)>0) then""",
"""       for i:=1 to MAX_RH do                 {4.1.74: was 20}
       begin
         if (HH[i]-IIF(cHl=i,1,0)>0) then""", s)
save(f, s)
