# ==== 4.1.80 (h2): bugs of the original found while porting (backlog 56, B/G/U/C numbers of ORIGINAL_BUGS.md) ====
# (C) 2026 by Steffen Frey, MPL 2.0.  Runs after all 97* sections.

# ---------------------------------------------------------------- unit/tpcompat, unit/auxf (C9)
f = 'unit/tpcompat.pas'; s = load(f)
s = lit(f, "function BiosTicks : longint;\nprocedure SleepMs (ms:longint);",
"""function BiosTicks : longint;
{ 4.1.80: the same unit, but running on over midnight (starts with the value of BiosTicks) }
function RunTicks : longint;
procedure SleepMs (ms:longint);""", s)
s = lit(f, "procedure SleepMs (ms:longint);\n  begin",
"""var   RunT0   : QWord = 0;       {4.1.80: C9}
      RunBase : longint = 0;

function RunTicks : longint;
  var t : QWord;
  begin
    t:=GetTickCount64;
    if RunT0=0 then begin RunT0:=t; RunBase:=BiosTicks end;
    RunTicks:=RunBase+Trunc((t-RunT0)*1193182.0/65536000.0);
  end;

procedure SleepMs (ms:longint);
  begin""", s)
save(f, s)
f = 'unit/auxf.pas'; s = load(f)
s = lit(f, "    Timer:=BiosTicks;",
           "    Timer:=RunTicks;    {4.1.80: was BiosTicks - jumped back at midnight, cursor and screen saver stood still}", s)
save(f, s)

# ---------------------------------------------------------------- vpa/plansim (B1, G2)
f = 'vpa/plansim.pas'; s = load(f)
s = lit(f, "ord('1')..ord('1')+MaxShow : begin", "ord('1')..ord('1')+MaxShow-1 : begin  {4.1.80: key 9 wrote behind the table}", s)
s = lit(f, "    FillChar(r,11,No);", "    FillChar(r,SizeOf(r),No);     {4.1.80: was 11, r has MaxShow places}", s)
save(f, s)

# ---------------------------------------------------------------- vpa/vpa4: calculator (B2, B3)
f = 'vpa/vpa4.pas'; s = load(f)
_a = s.index("function MyGetNum(xa,ya:int):string;")
_b = s.index(" MyGetNum:=mych;\nend;", _a)
assert s.count("function MyGetNum(xa,ya:int):string;") == 1 and 2000 < _b - _a < 5000
s = s[:_a] + r'''{4.1.80: rewritten - 64 bit numbers with sign (was 16 bit: 300*300=24464), a division by zero is
 a message (was a run-time error), only Del clears (was every extended key), backspace on the empty
 field does nothing.  The number typed is always read from the text on the screen. }
function MyGetNum(xa,ya:int):string;
 const MaxLen    = 17;                   { characters that fit in the panel }
       MaxNum    = 999999999999.0;       { 12 digits }
 var mych        : str40;
     num1,num2,r : int64;
     op          : char;                 { #0 none yet }
     opp         : int;                  { place of op in mych }
     dy,dx       : integer;
     err         : string[16];
     sq          : boolean;

 function N2S (n:int64) : str40;
  var t : str40;
  begin
    System.Str(n,t); N2S:=t;
  end;

 procedure GetNums;                      { mych -> num1, num2; empty or '-' = 0 }
  var c : integer;
  begin
    num1:=0; num2:=0;
    if op=#0 then
    begin
      System.Val(mych,num2,c); if c<>0 then num2:=0;
    end
    else begin
      System.Val(Copy(mych,1,opp-1),num1,c); if c<>0 then num1:=0;
      System.Val(Copy(mych,opp+1,40),num2,c); if c<>0 then num2:=0;
    end;
  end;

 procedure ShowLine;
  begin
    bar(xa,ya,xa+dx,ya+dy);
    outtextxy(xa,ya,mych);
    ls:=Length(mych);
  end;

 procedure ClearAll;
  begin
    mych:=''; op:=#0; opp:=0;
  end;

 BEGIN
 dy:=40;
 dx:=639-xa;
 ls:=0;
 ClearAll;
 repeat
  cur:=Off; t0:=Timer;
  while not KeyPressed do
   if Timer>t0+1 then begin DrawCursor(xa+ls*8,ya); t0:=Timer end;
   if cur then DrawCursor(xa+ls*8,ya);

    ch:=readkey;
    case ch of
        ord('0')..ord('9')      :
                    if Length(mych)<MaxLen then
                    begin
                      mych:=mych+chr(ch);
                      ShowLine;
                    end;
{backspace} 8       :if mych<>'' then
                    begin
                      if (op<>#0) and (opp=Length(mych)) then begin op:=#0; opp:=0 end;
                      Delete(mych,Length(mych),1);
                      ShowLine;
                    end;
        ord('+'),ord('-'),ord('*'),ord('/')     :
                    if Length(mych)<MaxLen then
                    if (op=#0) and (mych<>'-') then
                    begin
                      if (mych='') and (ch<>ord('-')) then mych:='0';
                      if mych<>'' then begin op:=chr(ch); opp:=Length(mych)+1 end;     { else the sign of the first number }
                      mych:=mych+chr(ch);
                      ShowLine;
                    end
                    else if (ch=ord('-')) and (opp=Length(mych)) and (op<>#0) then     { sign of the second number }
                    begin
                      mych:=mych+'-';
                      ShowLine;
                    end;
        13,ord('='),ord('s')    :
                    begin
                      sq:=(ch=ord('s'));
                      if sq or (op<>#0) then
                      begin
                        GetNums;
                        err:=''; r:=0;
                        if sq then
                          if num2<0 then err:='no square root' else r:=round(sqrt(num2))
                        else
                        case op of
                          '+' : r:=num1+num2;
                          '-' : r:=num1-num2;
                          '*' : if Abs(1.0*num1*num2)>MaxNum then err:='too large' else r:=num1*num2;
                          '/' : if num2=0 then err:='division by 0' else r:=num1 div num2;
                        end;
                        if Abs(1.0*r)>MaxNum then err:='too large';
                        ShowLine;
                        if err<>'' then OutTextXY(xa,ya+16,err)     { the line stays, to be corrected }
                        else begin
                          if sq then OutTextXY(xa,ya+16,'sqrt '+N2S(num2))
                          else begin
                            OutTextXY(xa+16,ya+16,N2S(num1));
                            OutTextXY(xa,ya+24,op+' '+N2S(num2));
                          end;
                          OutTextXY(xa,ya+32,'= '+N2S(r));
                          ClearAll;
                          mych:=N2S(r);
                          bar(xa,ya,xa+dx,ya+8);
                          outtextxy(xa,ya,mych);
                          ls:=Length(mych);
                        end;
                      end;
                    end;
{DEL}  $5300 :      begin
                      ClearAll;
                      ShowLine;
                    end;
    end;

 until ch=27;  {enter}

''' + s[_b:]
s = lit(f, "  OutTextXY(MX0,72+7*8,'s - Square Root');\n", "  OutTextXY(MX0,72+7*8,'s - Square Root');\n  OutTextXY(MX0,72+8*8,'Del - Clear');      {4.1.80}\n", s)
save(f, s)

# ---------------------------------------------------------------- vpa/building (B4, G11, G14)
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "    force:=mylock and LockP; ForceKey:=13; lock:=0;",
           "    force:=mylock or LockP; ForceKey:=13; lock:=0;   {4.1.80: was 'and' - the planet was lost}", s)
s = lit(f, "   for i:=0 to 11 do tr[i]:=0;", "   for i:=0 to 12 do tr[i]:=0;    {4.1.80: was 11 - 12 = fighters}", s)
s = lit(f, "        if (s^.Wl<0) then sweep1:=hulls", "        if s^.hull<1 then sweep1:=0          {4.1.80: hull not known}\n        else if (s^.Wl<0) then sweep1:=hulls", s)
s = lit(f, "          if HullFound_ then begin\n{            inc(k,1);",
"""          if HullFound_ and (TempShips[Tsh]^.hull<1) then       {4.1.80: hull not known - no limits, no cargo to add to}
          begin
            TN:=0;TT:=0;TD:=0;TM:=0;TS:=0;TC:=0;
            HullFound_:=false;
          end;
          if HullFound_ then begin
{            inc(k,1);""", s)
save(f, s)

# ---------------------------------------------------------------- vpa/vpainit (B5, B11, B12)
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "begin Writeln('Race = 1..11'); Halt end;", "begin Writeln('Race = 1..12'); Halt end;   {4.1.80: was 11}", s)
s = lit(f, "        #13#10'         /F            to  run VPA without Forecast'+\n", "", s)
s = lit(f, "  kore_r  : array [1..11] of boolean;", "  kore_r  : array [1..12] of boolean;   {4.1.80: race 12, owner 12 = not known}", s)
s = lit(f, "          if n<>today then Continue;\n          kore_r[k]:=Yes;",
           "          if n<>today then begin CloseData(f); Continue end;   {4.1.80: stayed open}\n          kore_r[k]:=Yes;", s)
save(f, s)

# ---------------------------------------------------------------- vpa/vpadata (B6, B13, G12)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, """        tb      : TBlock;
        b       : DBlock;
        t       : tptr;
        fp      : long;
        f       : file;
  procedure AddTurn;""", """        tb      : TBlock;
        b       : DBlock;
        t       : tptr;
        fp      : long;
        p,pe    : long;         {4.1.80}
        f       : file;
  procedure AddTurn;""", s)
s = lit(f, """        if tb.size>=SizeOf(b) then
        begin
          BlockRead(f,b,SizeOf(b));
          if b.tag=PP_TAG then
          begin
            t^.IsPBP:=Yes;
            BlockRead(f,t^.PBP,SizeOf(PBPList));
          end;
        end;
""", """        {4.1.80: the build points are not always the first block of the turn (saved a second time:
         behind the blocks that were kept), so all blocks are looked at}
        p:=fp+SizeOf(tb); pe:=p+tb.size;
        while (pe-p>=SizeOf(b)) and not t^.IsPBP do
        begin
          Seek(f,p);
          BlockRead(f,b,SizeOf(b));
          inc(p,SizeOf(b));
          if (IOResult<>0) or (b.size<0) or (b.size>pe-p) then Break;
          if (b.tag=PP_TAG) and (b.size>=SizeOf(PBPList)) then
          begin
            BlockRead(f,t^.PBP,SizeOf(PBPList));
            t^.IsPBP:=(IOResult=0);
          end;
          inc(p,b.size);
        end;
""", s)
s = lit(f, """  function NoMem (m:word) : boolean;
    begin
      NoMem:=No;""", """  function BadNum (bad:boolean) : boolean;      {4.1.80: a wrong object number is a read error like the others}
    begin
      BadNum:=bad;
      if bad then begin Close(f); if IOResult=0 then ; RunError(253) end;
    end;
  procedure CheckIonTrail (var r:IRec);         {4.1.80: storms of UTIL.DAT were stored with a random trail}
    function Far (a,b:long) : boolean;
      begin
        a:=Abs(a-b);
        if MapWrap and (2*a>MapSize) then a:=Abs(MapSize-a);
        Far:=(a>250);
      end;
    begin
      with r do
      begin
        if (px1=-1) or Far(x,px1) or Far(y,py1) then FillChar(px1,8,$FF)
        else if (px2=-1) or Far(px1,px2) or Far(py1,py2) then begin px2:=-1; py2:=-1 end;
      end;
    end;
  function NoMem (m:word) : boolean;
    begin
      NoMem:=No;""", s)
for _l, _n, _r in (('1', 'NUM_PLANETS', 'PRec'), ('1', 'NUM_PLANETS', 'BRec'), ('1', 'NUM_SHIPS', 'SRec'), ('1', 'NUM_MINES', 'MRec'),
                   ('1', '50', 'IRec'), ('1', '100', 'URec'), ('0', '199', 'WRec')):
    s = lit(f, "if (k<%s) or (k>%s) or NoMem(SizeOf(%s)) then Exit;" % (_l, _n, _r),
               "if BadNum((k<%s) or (k>%s)) or NoMem(SizeOf(%s)) then Exit;   {4.1.80}" % (_l, _n, _r), s)
s = lit(f, "            BlockRead(f,ion[k]^,SizeOf(IRec));", "            BlockRead(f,ion[k]^,SizeOf(IRec));\n            CheckIonTrail(ion[k]^);             {4.1.80}", s)
save(f, s)

# ---------------------------------------------------------------- vpa/msgread (G12)
f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, "                    id := util_ion.stormid;\n", """                    id := util_ion.stormid;
                    {4.1.80: InitRec knows storms of messages only - the record (with the last positions) from the turn}
                    FillChar(is,SizeOf(is),#$FF);
                    if (id>=1) and (id<=50) then
                      if TEnd^.data^.ion[id]<>nil then is:=TEnd^.data^.ion[id]^;
""", s)
save(f, s)

# ---------------------------------------------------------------- vpa/screen (B8)
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "MenuValue:=Min(Menu^.n,top+10)", "MenuValue:=Min(Menu^.n,top+9)   {4.1.80: 0 = the tenth line, was the eleventh}", s)
save(f, s)

# ---------------------------------------------------------------- vpa/vpa2 (B9, G4, G13, G14, U5)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "else if RWMode and (lplan^.build=1) then CancelBase",
           "else if RWMode and (lplan<>nil) and (lplan^.build=1) then CancelBase   {4.1.80: nil = no data}", s)
s = lit(f, "else if RWMode and (ltype=LockP) and (lplan^.build=1) then      PretendBase;",
           "else if RWMode and (ltype=LockP) and (lplan<>nil) and (lplan^.build=1) then      PretendBase;   {4.1.80: nil}", s)
s = lit(f, "(lock and LockLo>0) and (lock and LockLo<500) { and ",
           "(lock and LockLo>0) and (lock and LockLo<=NUM_PLANETS) and (TTurn^.data^.planet[PlanN]<>nil) {4.1.80: was <500; nil} { and ", s)
s = lit(f, "((lship^.damage>0) or (lship^.crew<>Hulls[lship^.hull].crew)) then",
           "(lship<>nil) and\n                     ((lship^.damage>0) or ((lship^.hull<>-1) and (lship^.crew<>Hulls[lship^.hull].crew))) then   {4.1.80: hull not known}", s)
s = lit(f, "            if (damage>0) or (crew<>Hulls[hull].crew) then",
           "            if (damage>0) or ((hull<>-1) and (crew<>Hulls[hull].crew)) then   {4.1.80}", s)
s = lit(f, "and (Race[owner]<>player) and (Hulls[hull].weapons > 0) then begin",
           "and (Race[owner]<>player) and (hull<>-1) and (Hulls[hull].weapons > 0) then begin   {4.1.80: hull not known = crash}", s)
s = lit(f, "          if (mission=7) and (not OneEngineTow) and\n             (Hulls[hull].engines<2)",
           "          if (mission=7) and (not OneEngineTow) and (hull<>-1) and   {4.1.80}\n             (Hulls[hull].engines<2)", s)
s = lit(f, "        towed   : int;\n        s       : string[2];\n",
           "        towed   : int;\n        w0,w1   : int;          {4.1.80: warp of the record, warp shown}\n        s       : string[2];\n", s)
s = lit(f, "        OutTextXY(MX0,136,'Warp:');\n", "        w1:=warp;               {4.1.80}\n        OutTextXY(MX0,136,'Warp:');\n", s)
s = lit(f, "            warp := El;  \n            CalcMovement(lship,StdTowPtr(lship^),f,e); \n",
"""            w1 := El;           {4.1.80: only shown - the order in the record must not change}
            w0 := warp; warp := El;
            CalcMovement(lship,StdTowPtr(lship^),f,e); 
            warp := w0;
""", s)
s = lit(f, "        OutTextXY(MX0+6*8,136,NStr0(warp));\n        if RWMode and (turn=today) and (distlock=0) and (owner=player) then",
           "        OutTextXY(MX0+6*8,136,NStr0(w1));\n        if RWMode and (turn=today) and (distlock=0) and (owner=player) then", s)
save(f, s)

# ---------------------------------------------------------------- vpa/vpa3 (G13)
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, "   n:=lock and LockLo;\n   if (lock and LockS)=LockS then begin\n",
"""   n:=lock and LockLo;
   if ((lock and LockHi)=LockS) and (lship=nil) then Exit;   {4.1.80: no data of the object}
   if ((lock and LockHi)=LockP) and (lplan=nil) then Exit;
   if (lock and LockS)=LockS then begin
""", s)
save(f, s)

# ---------------------------------------------------------------- vpa/scores (G1)
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "      if t0<>nil then\n      begin\n        sc0.sc:=t0^.score;",
           "      FillChar(sc0,SizeOf(sc0),0);      {4.1.80: the first turn has none before it}\n      if t0<>nil then\n      begin\n        sc0.sc:=t0^.score;", s)
save(f, s)

# ---------------------------------------------------------------- vpa/messages (G10)
f = 'vpa/messages.pas'; s = load(f)
s = lit(f, "	CRStr	: array [1..2] of str8 = ('write','forward');",
           "	CRStr	: array [1..4] of str8 = ('write','forward','reply','load');	{4.1.80: 'l' (load) read behind the table}", s)
save(f, s)

# ---------------------------------------------------------------- vpa/rst_trn (G5)
f = 'vpa/rst_trn.pas'; s = load(f)
s = lit(f, "	turnN		: int;\n", "	turnN		: int;\n	zpad		: array [1..16] of byte;	{4.1.80: unused bytes of KOREx.DAT}\n", s)
s = lit(f, "      BlockWrite(dat,turnN,9);		{ skip +7 bytes }",
           "      FillChar(zpad,SizeOf(zpad),0);	{4.1.80: was random memory}\n      BlockWrite(dat,turnN,2);\n      BlockWrite(dat,zpad,7);		{ skip +7 bytes }", s)
s = lit(f, "      BlockWrite(dat,nn,20);	{ skip +16 bytes }", "      BlockWrite(dat,nn,4);\n      BlockWrite(dat,zpad,16);	{ skip +16 bytes }", s)
save(f, s)

# ---------------------------------------------------------------- vpa/extfeat (G3, B16)
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "  CGExtKeyNames: array [1..168] of char =", "  CGExtKeyNames: array [1..169] of char =", s)
s = lit(f, "'KMARK SHOWSCOREVALUE CONFIRMNOTES STICKYMOUSERANGE NUCLOAKFUELMODEL ';",
           "'KMARK SHOWSCOREVALUE CONFIRMNOTES STICKYMOUSERANGE NUCLOAKFUELMODEL  ';   {4.1.80: two spaces at the end}", s)
s = lit(f, "procedure SelectStatData(race: int);\nvar\n  f       : file;\n  rec     : ResStatPtr;\nbegin\n", r'''{ 4.1.80 (B16): VPA64NOTn.DAT and VPA64STAn.DAT are images of the records in memory, with
  their pointers: 8 bytes each here, 4 bytes in the files of the DOS versions of VPA.  The
  width is found by going through the file: with the right one every count and length makes
  sense and the last record ends exactly with the file.  Pointers are never used from the
  file and written as 0.
    notes      : group = 2 pointers, turn, pointer, count (16 / 28 bytes with the count),
                 then count notes = pointer, item, lines, 20*17 (347 / 351 bytes)
    statistics : 2 pointers and the record (108 / 116 bytes), turns ascending }
const
  NoteBody   = SizeOf(Note)-SizeOf(pointer);
  StatBody   = SizeOf(ResStatRec)-2*SizeOf(pointer);
type
  NoteImage  = Note;
  GroupImage = ItemNotes;

function NotesFit(var g: file; w: long): boolean;
var
  fs,p     : int64;
  t,c,i,j  : int;
  buf      : Note;
begin
  NotesFit:=No;
  fs:=FileSize(g);
  p:=0;
  while (p<fs) do begin
    if (p+3*w+4>fs) then Exit;
    Seek(g, p+2*w);
    BlockRead(g, t, 2);
    Seek(g, p+3*w+2);
    BlockRead(g, c, 2);
    if (IOResult<>0) or (t<0) or (c<1) then Exit;
    p:=p+3*w+4;
    if (p+int64(c)*(w+NoteBody)>fs) then Exit;
    for i:=1 to c do begin
      Seek(g, p+w);
      BlockRead(g, buf.item, NoteBody);
      if (IOResult<>0) or (buf.lines>20) then Exit;
      for j:=1 to 20 do
        if (Length(buf.text[j])>16) then Exit;
      p:=p+w+NoteBody;
    end;
  end;
  NotesFit:=Yes;
end;

function StatsFit(var g: file; w: long): boolean;
var
  fs,p     : int64;
  last     : int;
  buf      : ResStatRec;
begin
  StatsFit:=No;
  fs:=FileSize(g);
  if (fs mod (2*w+StatBody)<>0) then Exit;
  p:=0;
  last:=0;
  while (p<fs) do begin
    Seek(g, p+2*w);
    BlockRead(g, buf.race, StatBody);
    if (IOResult<>0) or (buf.turn<=last) then Exit;
    last:=buf.turn;
    p:=p+2*w+StatBody;
  end;
  StatsFit:=Yes;
end;

{ width of the pointers in an open file: 8, 4 or 0 = damaged; file position 0 }
function PtrWidth(var g: file; notes: boolean): long;
var w : long;
begin
  if notes then begin
    if NotesFit(g,8) then w:=8 else if NotesFit(g,4) then w:=4 else w:=0;
  end else begin
    if StatsFit(g,8) then w:=8 else if StatsFit(g,4) then w:=4 else w:=0;
  end;
  if (IOResult<>0) then ;
  Seek(g,0);
  PtrWidth:=w;
end;

{ is there such a file in the game directory, and is it damaged? }
function PtrFileDamaged(name: string; notes: boolean): boolean;
var g : file;
begin
  PtrFileDamaged:=No;
  if (IOResult<>0) then ;
  FileMode:=0 or $40;
  Assign(g, addir+V64(addir,name));
  Reset(g,1);
  if (IOResult<>0) then Exit;
  if (FileSize(g)>0) then PtrFileDamaged:=(PtrWidth(g,notes)=0);
  CloseData(g);
end;

{ a damaged file is never written over: it is renamed to .BAD (.BA2 .. .BA9); No if that fails }
function KeepDamaged(name: string; notes: boolean): boolean;
var
  g   : file;
  s   : string;
  i   : int;
begin
  KeepDamaged:=Yes;
  if not PtrFileDamaged(name,notes) then Exit;
  KeepDamaged:=No;
  name:=V64(addir,name);
  for i:=1 to 9 do begin
    s:=Copy(name,1,Length(name)-3)+'BA'+Chr(IIF(i=1,ord('D'),ord('0')+i));
    if not FileExistsDos(addir+s) then begin
      Assign(g, addir+name);
      Rename(g, addir+s);
      if (IOResult=0) then begin
        Writeln('The damaged file ',name,' is kept as ',s);
        KeepDamaged:=Yes;
        Exit;
      end;
    end;
  end;
  InitWarning('The damaged file '+name+' could not be renamed, the new data are NOT saved');
end;

procedure SelectStatData(race: int);
var
  f       : file;
  rec     : ResStatPtr;
  w       : long;
begin
''', s)
s = lit(f, """  if OpenData(f,'VPA64STA'+NStr0(race)+'.DAT',No) then begin
    while not eof(f) do begin
      rec := New( ResStatPtr );
      BlockRead(f, rec^, sizeof(rec^));
      AddStat(rec);
    end;
    CloseData(f);
""", """  if OpenData(f,'VPA64STA'+NStr0(race)+'.DAT',No) then begin
    w:=PtrWidth(f,No);                      {4.1.80: also files of the DOS versions, no endless loop}
    while (w<>0) and not eof(f) do begin
      rec := New( ResStatPtr );
      Seek(f, FilePos(f)+2*w);
      BlockRead(f, rec^.race, StatBody);
      if (IOResult<>0) then begin Dispose(rec); Break end;
      AddStat(rec);
    end;
    CloseData(f);
""", s)
s = lit(f, """procedure SaveStatData;
var
  f       : file;
  rec     : ResStatPtr;
begin""", """procedure SaveStatData;
var
  f       : file;
  rec     : ResStatPtr;
  buf     : ResStatRec;
begin""", s)
s = lit(f, "  OpenW(f,'VPA64STA'+NStr0(currentStatRace)+'.DAT',Yes);",
           "  if not KeepDamaged('VPA64STA'+NStr0(currentStatRace)+'.DAT',No) then Exit;   {4.1.80}\n"
           "  OpenW(f,'VPA64STA'+NStr0(currentStatRace)+'.DAT',Yes);", s)
s = lit(f, "    BlockWrite( f, rec^, sizeof(rec^) );",
           "    buf:=rec^; buf.prev:=nil; buf.next:=nil;     {4.1.80: no pointers in the file}\n    BlockWrite( f, buf, sizeof(buf) );", s)
s = lit(f, """  itemNotes  : ItemNotesPtr;
  c          : int;
begin
  itemNotes := GetItemNotesRoot;
  if (itemNotes=nil) then Exit;  
""", """  itemNotes  : ItemNotesPtr;
  c          : int;
  nbuf       : NoteImage;          {4.1.80}
  ibuf       : GroupImage;
begin
  itemNotes := GetItemNotesRoot;
  if (itemNotes=nil) then Exit;  
  if PtrFileDamaged('VPA64NOT'+plstr+'.DAT',Yes) then begin   {4.1.80: never write over it silently}
    while (itemNotes<>nil) and (itemNotes^.root=nil) do itemNotes:=itemNotes^.next;
    if (itemNotes=nil) then Exit;                             { nothing to save }
    if not KeepDamaged('VPA64NOT'+plstr+'.DAT',Yes) then Exit;
    itemNotes := GetItemNotesRoot;
  end;
""", s)
s = lit(f, "      BlockWrite( g, itemNotes^, sizeof(itemNotes^) );",
           "      ibuf:=itemNotes^; ibuf.prev:=nil; ibuf.next:=nil; ibuf.root:=nil;   {4.1.80: no pointers in the file}\n"
           "      BlockWrite( g, ibuf, sizeof(ibuf) );", s)
s = lit(f, "        BlockWrite( g, note^, sizeof(note^) );",
           "        nbuf:=note^; nbuf.next:=nil;                                      {4.1.80}\n"
           "        BlockWrite( g, nbuf, sizeof(nbuf) );", s)
s = lit(f, """  itemNotes,lastItemNotes  : ItemNotesPtr;
  c,i                      : int;
begin
  lastItemNotes := nil;
""", """  itemNotes,lastItemNotes  : ItemNotesPtr;
  c,i                      : int;
  w                        : long;     {4.1.80: width of the pointers in the file}
begin
  lastItemNotes := nil;
""", s)
s = lit(f, """  if OpenData(g,'VPA64NOT'+plstr+'.DAT',No) then begin
    DisposeNotes;
""", """  if OpenData(g,'VPA64NOT'+plstr+'.DAT',No) then begin
    w:=PtrWidth(g,Yes);
    if (w=0) then begin                {4.1.80: was an endless loop}
      CloseData(g);
      InitWarning('Notes file VPA64NOT'+plstr+'.DAT is damaged: not read, left as it is');
      Exit;
    end;
    DisposeNotes;
""", s)
s = lit(f, """      BlockRead( g, itemNotes^, sizeof(itemNotes^) );
      itemNotes^.prev := nil;
      itemNotes^.next := nil;
      BlockRead( g, c, sizeof(c) );
""", """      Seek( g, FilePos(g)+2*w );       {4.1.80: the pointers are skipped}
      BlockRead( g, itemNotes^.turn, sizeof(itemNotes^.turn) );
      Seek( g, FilePos(g)+w );
      itemNotes^.prev := nil;
      itemNotes^.next := nil;
      itemNotes^.root := nil;
      BlockRead( g, c, sizeof(c) );
""", s)
s = lit(f, "        BlockRead( g, note^, sizeof(note^) );\n",
           "        Seek( g, FilePos(g)+w );\n        BlockRead( g, note^.item, NoteBody );   {4.1.80}\n", s)
s = lit(f, "procedure ExtFeatReadDataHook;\nbegin\n  LoadNotes;\n",
"""procedure ExtFeatReadDataHook;
var r : int;                           {4.1.80}
begin
  LoadNotes;
  for r:=1 to 11 do
    if PtrFileDamaged('VPA64STA'+NStr0(r)+'.DAT',No) then
      InitWarning('Statistics file VPA64STA'+NStr0(r)+'.DAT is damaged: not read, left as it is');
""", s)
save(f, s)
