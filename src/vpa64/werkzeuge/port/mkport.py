#!/usr/bin/env python3
"""Builds the Windows port source tree from the untouched VPA 3.83a sources.
usage: mkport.py <orig-dir> <port-dir> <out-dir>
Every change to the original files is listed here, so the port can be
re-applied to a newer source drop."""
import re, sys, os, shutil
ORIG, PORT, OUT = sys.argv[1:4]
ENC = 'latin-1'

def rd(p): return open(os.path.join(ORIG, p), encoding=ENC).read().replace('\r', '').split('\n')

# (file, first line, last line, expected text in first line, replacement)
R = []
def rep(f, a, b, expect, new): R.append((f, a, b, expect, new))

# ---------------------------------------------------------------- unit/strf
rep('unit/strf.pas', 332, 364, 'begin', r'''  var p     : PChar;
      n,i,l : word;
  begin
    p:=PChar(@s); n:=0; l:=Length(s1);
    repeat
      i:=0;
      while (i<l) and (p^<>' ') and (p^=s1[i+1]) do begin Inc(p); Inc(i) end;
      if (i=l) and (p^=' ') then begin ItemPos:=n; Exit end;
      while p^<>' ' do Inc(p);
      Inc(p);
      Inc(n);
    until p^=' ';
    ItemPos:=n;
  end;''')
rep('unit/strf.pas', 370, 402, 'begin', r'''  var p : PChar;
      l : byte;
  begin
    p:=PChar(@s);
    while n<>0 do
    begin
      while p^<>' ' do Inc(p);
      Inc(p);
      Dec(n);
    end;
    l:=0;
    while p^<>' ' do begin Inc(l); s1[l]:=p^; Inc(p) end;
    s1[0]:=char(l);
  end;''')

# ------------------------------------------------------------- vpa/rst_trn
rep('vpa/rst_trn.pas', 42, 42, 'was', "\twas\t: boolean;\n\tbi\t: int;")
rep('vpa/rst_trn.pas', 101, 146, 'asm', r'''      for bi:=1 to n do Dec(ByteArr(buf^)[bi],13);
      { look for the alias marker 'Serial #' and put the real name back }
      was:=No;
      bi:=1;
      while bi<=n-20 do
      begin
        if (ByteArr(buf^)[bi]=byte(ScrambledName[1])) and
           (CompareByte(ByteArr(buf^)[bi+1],ScrambledName[2],ScrambledNameLen-1)=0) then
          was:=ProcessName(pnarr(@ByteArr(buf^)[bi]));  { as in the DOS code: last hit decides }
        Inc(bi);
      end;''')
rep('vpa/rst_trn.pas', 149, 160, 'asm', "\tfor bi:=1 to n do Inc(ByteArr(buf^)[bi],13);")
rep('vpa/rst_trn.pas', 249, 262, 'asm', r'''      i:=1;
      while i<DOSPReadSize do
      begin
        if (buf^[i]=ord('5')) and (buf^[i+1]=ord('7')) then begin bpos:=i; Break end;
        Inc(i);
      end;''')

# ------------------------------------------------------------- vpa/vpadata
rep('vpa/vpadata.pas', 2950, 2971, 'function IsHullFunc', r'''function IsHullFunc (h:byte; f:HullFuncs) : int;
  var i : int;        { returns # of (h,f) pair in HullFunc }
  begin
    IsHullFunc:=0;
    for i:=1 to HullFN do
      if word(HullFunc^[i])=word(h)+(word(ord(f)) shl 8) then
      begin IsHullFunc:=i; Exit end;
  end;''')

# ------------------------------------------------------------- vpa/vpainit
rep('vpa/vpainit.pas', 1268, 1268, 'GrMode0:=mem', "    GrMode0:=3; {PORT: was the BIOS video mode byte}")
rep('vpa/vpainit.pas', 1731, 1740, 'asm', "  {PORT: removed a block of dead assembler (jumped over itself)}")
rep('vpa/vpainit.pas', 1761, 1764, 'asm', "      {PORT: DOS version switched CapsLock off here}")

# ------------------------------------------------------------- vpa/vpaexit
rep('vpa/vpaexit.pas', 470, 481, 'asm', "    really:=AnyNonZero(Changed,sChanged-1); {PORT: as the DOS code, the last byte is not looked at}")
rep('vpa/vpaexit.pas', 553, 559, 'asm', "    Exit; {PORT: the greetings table (greets.asm) is not ported yet}")
rep('vpa/vpaexit.pas', 636, 641, 'asm', "    {PORT: BIOS cursor home removed}")

# -------------------------------------------------------------- vpa/screen
rep('vpa/screen.pas', 281, 286, 'if mem', "      {PORT: restoring the BIOS text mode is not needed}")
rep('vpa/screen.pas', 291, 301, 'procedure WaitRetrace', "procedure WaitRetrace;\n  begin\n  end;")
rep('vpa/screen.pas', 303, 468, 'procedure WriteChar', r'''{PORT: the DOS version let the BIOS draw text into the graphics screen
 (80x30 cells of 8x16 pixels). Here the same cells are drawn with VPA's
 own 8x16 font, which the DOS version already used for its SVGA mode.}
procedure WriteChar (x,y:byte; attr:integer; c:char);
var
        vp      : ViewPortType;
        fs      : FillSettingsType;
        sx,sy   : int;
        r,b     : int;
        row     : byte;
begin
  if not GrMode then Exit;
  GetViewSettings(vp);
  GetFillSettings(fs);
  SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
  sx:=x*8; sy:=y*16;
  SetFillStyle(SolidFill,Black);
  Bar(sx,sy,sx+7,sy+15);
  if c>' ' then
    for r:=0 to 15 do
    begin
      row:=ourFont^[c][r];
      if row<>0 then
        for b:=0 to 7 do
          if row and ($80 shr b)<>0 then PutPixel(sx+b,sy+r,attr and 15);
    end;
  SetFillStyle(fs.Pattern,fs.Color);
  SetViewPort(vp.x1,vp.y1,vp.x2,vp.y2,vp.Clip);
end;

procedure WriteXY (x,y:byte; s:string);
var
        curchar : byte;
begin
  for curchar:=1 to Length(s) do begin
    WriteChar(x,y,TextAttr,s[curchar]);
    Inc(x);
  end;
end;

procedure WriteXYAttr (x,y:byte; var s:string);
          { s: char,attr,char,attr,... }
var
        curchar : int;
begin
  curchar:=1;
  while curchar<Length(s) do begin
    WriteChar(x,y,ord(s[curchar+1]),s[curchar]);
    Inc(x);
    Inc(curchar,2);
  end;
end;''')
rep('vpa/screen.pas', 477, 481, 'procedure MouseHandler', "procedure MouseHandler;\n  begin\n    mEvent:=MouseEvent;\n  end;")

# ------------------------------------------------------------- vpa/msgread
rep('vpa/msgread.pas', 140, 158, 'procedure DecodeObject', r'''procedure DecodeObject (var buf; var obj; len:word);
  var i : word;
  begin
    for i:=1 to len do
      ByteArr(obj)[i]:=byte(ByteArr(buf)[2*i-1]-ord('a')) or
                       byte(byte(ByteArr(buf)[2*i]-ord('a')) shl 4);
  end;''')
rep('vpa/msgread.pas', 643, 647, 'asm', "          crc:=int(word((word(crc) shl 1) or (word(crc) shr 15)));")
rep('vpa/msgread.pas', 658, 671, 'asm', "      crc:=int(RolSum16(vcr,VCRSize));")

# ------------------------------------------------------------ vpa/messages
rep('vpa/messages.pas', 1624, 1625, '$4B00', "\t$4B00\t: NextMsg(KbdFlags and 3<>0);\n\t$4D00\t: NextMsg(KbdFlags and 3<>0);")
rep('vpa/messages.pas', 1893, 1915, 'procedure EncodeObject', r'''procedure EncodeObject (var obj; var buf; len:word);
  var i : word;
  begin
    for i:=1 to len do
    begin
      ByteArr(buf)[2*i-1]:=(ByteArr(obj)[i] and 15)+ord('a');
      ByteArr(buf)[2*i]:=(ByteArr(obj)[i] shr 4)+ord('a');
    end;
  end;''')

# ---------------------------------------------------------------- vpa/vpa2
rep('vpa/vpa2.pas', 143, 179, 'asm', "      outta:=No; {PORT: the clipping test here was computed but never used}")
rep('vpa/vpa2.pas', 3814, 3819, 'asm', "        begin end; {PORT: BIOS video mode reset removed}")

# ------------------------------------------------------------- vpa/scrsaver
rep('vpa/scrsaver.pas', 223, 225, 'asm', "        {PORT: DOS idle call removed}")

# ---------------------------------------------------------------------- cc
rep('cc/ccfileut.pas', 171, 174, 'ASM', "    {PORT: D is advanced by n below instead of patching the parameter}")
rep('cc/ccfileut.pas', 177, 177, 'Inc(read, H^.PRead(D, count))', "    Inc(read, H^.PRead((PChar(@D)+read)^, count));")
rep('cc/ccfileut.pas', 209, 226, 'BEGIN', "BEGIN\n  GetFAttr := DosGetAttr(Name, FileError);\nEND;")
rep('cc/ccfileut.pas', 233, 248, 'BEGIN', "BEGIN\n  FileError := DosErase(Name);\n  EraseFile := FileError;\nEND;")
rep('cc/ccfileut.pas', 255, 273, 'BEGIN', "BEGIN\n  FileError := DosRename(old, new);\n  RenameFile := FileError;\nEND;")
rep('cc/msgwin.pas', 74, 84, 'FUNCTION ReadkeyUC', "FUNCTION ReadkeyUC : CHAR;\nBEGIN\n  ReadkeyUC := UpCase(Char(Lo(Keyboard.ReadKey)));\nEND;")
rep('cc/vpacc.pas', 177, 241, 'CONSTRUCTOR TDosStream.Init', r'''CONSTRUCTOR TDosStream.Init(CONST fn : STRING; mode : WORD);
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
END;''')
rep('cc/vpacc.pas', 243, 262, 'FUNCTION TDosStream.PWrite', r'''FUNCTION TDosStream.PWrite(VAR buf; size : WORD):WORD;
VAR err : INTEGER;
    n   : WORD;
BEGIN
  PWrite := 0;
  IF Status <> 0 THEN Exit;          { go on holiday after error }
  n := DosWrite(Handle, buf, size, err);
  IF err <> 0 THEN BEGIN Status := err; n := 0 END;
  PWrite := n;
END;''')
rep('cc/vpacc.pas', 299, 312, 'FUNCTION TDosStream.LSeek', "FUNCTION TDosStream.LSeek(pos:LONGINT; whence:INTEGER):LONGINT;\nBEGIN\n  LSeek := DosSeek(Handle, pos, whence);\nEND;")

# Free Pascal skips every file call while an earlier I/O error is still pending;
# Turbo Pascal's Assign/Reset did not. The central open helpers clear it first.
rep('vpa/vpadata.pas', 1225, 1225, 'OpenData:=No;', "    OpenData:=No;\n    if IOResult<>0 then {PORT: drop stale I/O error};")
rep('vpa/vpadata.pas', 1243, 1243, 'Exists:=No;', "    Exists:=No;\n    if IOResult<>0 then {PORT};")
rep('vpa/vpadata.pas', 1255, 1255, 'OpenRW:=Yes;', "    OpenRW:=Yes;\n    if IOResult<>0 then {PORT};")
rep('vpa/vpadata.pas', 1267, 1267, 'Assign(f,addir+name);', "    if IOResult<>0 then {PORT};\n    Assign(f,addir+name);")

rep('vpa/vpadata.pas', 1211, 1211, 'OpenFile:=No;', "    OpenFile:=No;\n    if IOResult<>0 then {PORT};")
rep('vpa/vpainit.pas', 1270, 1293, 'if useSVGA then', r'''    {PORT: one fixed mode, 640x480 with 16 colours, in a window.
     The SVGA and custom BGI driver modes of the DOS version are not available.}
    useSVGA:=No;
    CustomBGI:=No;
    bgiDir:='';
    gd:=VGA;
    gm:=VGAHi;
    if UseSmallFont then GrErr(RegisterBGIFont(@LittVpaFont));''')
rep('vpa/vpainit.pas', 1236, 1236, 'procedure OpenGraph;', "{$I litt_vpa.inc}   {PORT: LITT_VPA.CHR as a byte table, was linked as litt_vpa.obj}\nprocedure OpenGraph;")

rep('vpa/screen.pas', 176, 176, 'procedure CloseGraphics;', "procedure CloseGraphics;\nprocedure PortSetGraphMode (mode:int);   {PORT: replaces SetGraphMode}\nprocedure PortRestoreCrtMode;            {PORT: replaces RestoreCrtMode}\nprocedure PortPutPic (x,y:int; var bitmap; mode:word); {PORT: ship pictures}\nprocedure PortSavePalette;\nprocedure PortRestorePalette;")
rep('vpa/screen.pas', 272, 272, 'procedure CloseGraphics;', '''{PORT: the DOS version switched the video mode to get a clean screen with
 default settings. In the window the same is done without a mode switch.}
procedure PortSetGraphMode (mode:int);
  begin
    if not GrMode then Exit;
    GraphDefaults;
    PortRestorePalette;
    ClearDevice;
  end;

procedure PortRestoreCrtMode;
  begin
  end;

{PORT: draws a picture that is stored in the Turbo Pascal 16 colour bitmap
 layout (ship pictures built by LoadPic, the small figures of the combat
 screen): word width-1, word height-1, then per line 4 bit planes, plane 3
 first.  It is converted to the layout of Free Pascal's PutImage.}
procedure PortPutPic (x,y:int; var bitmap; mode:word);
  var src     : PByte;
      w,h,bpl : longint;
      xx,yy,pl: longint;
      o       : longint;
      c       : word;
      p       : pointer;
      pw      : PWord;
      size    : longint;
  begin
    if not GrMode then Exit;
    src:=PByte(@bitmap);
    w:=PWord(src)^+1;
    h:=PWord(src+2)^+1;
    if (w<1) or (h<1) or (w>640) or (h>480) then Exit;
    bpl:=(w+7) div 8;
    size:=3*SizeOf(longint)+w*h*SizeOf(word);
    GetMem(p,size);
    PLongint(p)^:=w;                     { Free Pascal stores width and height, not width-1 }
    PLongint(p+SizeOf(longint))^:=h;
    PLongint(p+2*SizeOf(longint))^:=0;
    pw:=PWord(p+3*SizeOf(longint));
    o:=4;
    for yy:=0 to h-1 do
    begin
      for xx:=0 to w-1 do
      begin
        c:=0;
        for pl:=0 to 3 do
          if src[o+pl*bpl+(xx shr 3)] and ($80 shr (xx and 7))<>0 then c:=c or (8 shr pl);
        pw^:=c; Inc(pw);
      end;
      Inc(o,4*bpl);
    end;
    PutImage(x,y,p^,mode);
    FreeMem(p,size);
  end;

{PORT: colours of the window as they were when it was opened; the DOS version
 got them back by switching the video mode.}
var   PortPal0     : array [0..15,1..3] of smallint;
const PortPal0Set  : boolean = False;

procedure PortSavePalette;
  var i : integer;
  begin
    for i:=0 to 15 do GetRGBPalette(i,PortPal0[i,1],PortPal0[i,2],PortPal0[i,3]);
    PortPal0Set:=True;
  end;

procedure PortRestorePalette;
  var i : integer;
  begin
    if not PortPal0Set then Exit;
    for i:=0 to 15 do SetRGBPalette(i,PortPal0[i,1],PortPal0[i,2],PortPal0[i,3]);
  end;

procedure CloseGraphics;''')

# ------------------------------------------------------------- ship pictures
# LoadPic: RESOURCE.PLN record -> work buffer -> picture in the Turbo Pascal
# 16 colour bitmap layout (as PutImage of the BGI expected it).  The assembler
# is translated step by step; PortPutPic (screen.pas) draws that layout.
rep('vpa/tcombat.pas', 1204, 1204, 'buf_ofs', """        buf_ofs         : word;
        rb,fb,ob,tmp    : PByte;        {PORT}
        si,di,li,base,o : longint;
        m,bt            : byte;
        c1,c2,ya,yb,bpl,nl,xx,yy,kk : longint;
  function FB0 (idx:longint) : byte;    { work buffer, 0 outside }
    begin
      if (idx<0) or (idx>=104*104) then FB0:=0 else FB0:=fb[idx];
    end;""")
rep('vpa/tcombat.pas', 1214, 1553, 'asm', r"""    {PORT: translated from assembler}
    rb:=PByte(rbuf);
    { palette: 5 colours of the picture -> colours 1..5 (left) or 6..10 (right) }
    kk:=3; if lr<>Left then kk:=3+3*5;
    for i:=0 to 3*5-1 do PByte(@pal)[kk+i]:=rb[POffs+2*i];
    ob:=PByte(img[lr]);
    if process then
    begin
      fb:=PByte(buf);
      FillChar(fb^,104*104,0);
      { 93 lines, 4 bit planes of 13 bytes (+1 unused) each, plane 0 first }
      si:=4;
      for yy:=0 to 92 do
      begin
        m:=1;
        while m<16 do
        begin
          di:=yy*104;
          for i:=0 to 12 do
          begin
            bt:=rb[si]; Inc(si);
            for kk:=7 downto 0 do
            begin
              if bt and (1 shl kk)<>0 then fb[di]:=fb[di] or m;
              Inc(di);
            end;
          end;
          Inc(si);
          m:=m shl 1;
        end;
      end;
      if truncpal then                  { colours 6..10 -> black; right ship: 1..5 -> 6..10 }
        for li:=0 to 104*104-1 do
        begin
          bt:=fb[li];
          if (bt>=6) and (bt<=10) then fb[li]:=0
          else if (lr<>Left) and (bt>=1) and (bt<=5) then fb[li]:=bt+5;
        end;
      if rot then                       { quarter turn clockwise }
      begin
        GetMem(tmp,104*104);
        Move(fb^,tmp^,104*104);
        for yy:=0 to 103 do
          for xx:=0 to 103 do fb[xx*104+(103-yy)]:=tmp[yy*104+xx];
        FreeMem(tmp,104*104);
      end;
      if fli then                       { mirror left-right }
        for yy:=0 to 103 do
          for xx:=0 to 51 do
          begin
            bt:=fb[yy*104+xx];
            fb[yy*104+xx]:=fb[yy*104+103-xx];
            fb[yy*104+103-xx]:=bt;
          end;
      if lr=Left then kk:=0 else kk:=103;       { black out the outer column }
      for yy:=0 to 103 do fb[yy*104+kk]:=0;
      { real picture edges }
      li:=0;
      while (li<104*104) and (fb[li]=0) do Inc(li);
      if li>=104*104 then li:=104*104-1;
      ya:=li div 104;
      li:=104*104-1;
      while (li>=0) and (fb[li]=0) do Dec(li);
      if li<0 then li:=0;
      yb:=li div 104;
      if ya>yb then begin kk:=ya; ya:=yb; yb:=kk end;
      c1:=104;
      for xx:=103 downto 0 do
        for yy:=0 to 103 do if fb[yy*104+xx]<>0 then c1:=xx;
      if lr=Left then Dec(c1);
      c2:=0;
      for xx:=0 to 103 do
        for yy:=0 to 103 do if fb[yy*104+xx]<>0 then c2:=xx+1;
      if lr<>Left then Inc(c2);
      c1:=c1 and 255; c2:=c2 and 255;
      if c1>c2 then begin kk:=c1; c1:=c2; c2:=kk end;
      x1:=c1; x2:=c2; y1:=ya; y2:=yb;
      { work buffer -> bitmap: per line 4 planes, plane 3 first }
      o:=4;
      base:=longint(y1)*104+x1;
      nl:=(y2-y1+1) and 255;
      bpl:=(x2-x1) shr 3+1;
      if bpl>14 then bpl:=14;
      for yy:=1 to nl do
      begin
        m:=8;
        while m>0 do
        begin
          li:=base;
          for i:=1 to bpl do
          begin
            bt:=0;
            for kk:=1 to 8 do
            begin
              bt:=bt shl 1;
              if FB0(li) and m<>0 then bt:=bt or 1;
              Inc(li);
            end;
            ob[o]:=bt; Inc(o);
          end;
          m:=m shr 1;
        end;
        Inc(base,104);
      end;
      PWord(ob)^:=x2-x1;
      PWord(ob+2)^:=y2-y1;
    end
    else begin                          { whole picture 104x93, unchanged }
      x1:=0; y1:=0; x2:=103; y2:=92;
      PWord(ob)^:=103;
      PWord(ob+2)^:=92;
      o:=4; si:=4;
      for yy:=0 to 92 do
      begin
        for kk:=3 downto 0 do
        begin
          Move(rb[si+kk*14],ob[o],13);
          Inc(o,13);
        end;
        Inc(si,4*14);
      end;
    end;""")
rep('vpa/tcombat.pas', 1627, 1669, 'asm', """    {PORT: the DOS code wrote the 16 colours into the VGA colour registers.
     pal holds red, blue, green with 6 bits each.}
    for i:=0 to 15 do SetRGBPalette(i, 4*pal[i,1], 4*pal[i,3], 4*pal[i,2]);""")

# image buffers: a saved screen area needs 2 bytes per pixel now (DOS: 4 bits),
# so sizes no longer fit into 16 bits and the 30000 byte reserve is meaningless
rep('vpa/screen.pas', 193, 193, 'function  MenuSize', "function  MenuSize (x,y,x2:word; h:byte; SaveScr:boolean) : long;")
rep('vpa/screen.pas', 578, 578, 'function MenuSize', "function MenuSize (x,y,x2:word; h:byte; SaveScr:boolean) : long;")
rep('vpa/screen.pas', 580, 580, 'ms', "  var   ms      : long;")
rep('vpa/screen.pas', 647, 647, 'is', "  var   is      : long;")
rep('vpa/tasks.pas', 609, 609, 'is', "\tis\t: long;")
rep('vpa/vpa3.pas', 91, 91, 'is', "        is      : long;")
rep('vpa/vpadata.pas', 1040, 1040, 'if m>ReservedMemory', "    {PORT: size check against the DOS memory reserve removed}")

# ship ids above 999 (planets.nu games): the tables only hold 999 ships. The DOS
# version wrote such a ship over the minefield table; here that corrupts the heap.
rep('vpa/vpainit.pas', 365, 365, 'if HaveShip[id] then Exit;', "    if (id<1) or (id>NUM_SHIPS) then Exit; {PORT: ship id outside the tables, was written over other data}\n    if HaveShip[id] then Exit;")
rep('vpa/vpainit.pas', 775, 775, 'BlockRead(f,h.owner,SRecordSize-2);', "            BlockRead(f,h.owner,SRecordSize-2);\n            if (k<1) or (k>NUM_SHIPS) then Continue; {PORT: ship id outside the tables}")

# plain text substitutions: (file, old, new, count)
S = [
 ('cc/hullfunc.inc', 'OF WORD = (', 'OF POINTER = (', 1),
 ('cc/hullfunc.pas', 'STRING(Ptr(DSeg, HullfuncNames[f+1])^)', 'STRING(HullfuncNames[f+1]^)', 1),
 ('vpa/screen.pas', 'procedure EGAVGADriverProc; external;', 'procedure EGAVGADriverProc; begin end; {PORT: BGI driver not linked}', 1),
 ('vpa/screen.pas', '{$L egavga.obj}', '', 1),
 ('vpa/screen.pas', 'procedure SmallFontProc; external;', 'procedure SmallFontProc; begin end; {PORT: font is loaded from LITT_VPA.CHR}', 1),
 ('vpa/screen.pas', '{$L litt_vpa.obj}', '', 1),
 ('vpa/vpaexit.pas', 'procedure Greets; external;', 'procedure Greets; begin end; {PORT}', 1),
 ('vpa/vpaexit.pas', '{$L greets.obj}', '', 1),
 ('vpa/svga.pas', '{$L svga}', '', 1),
 ('vpa/vpa4.pas', '      i:=BuildQ(0);', '      i:=BuildQ(0);\n      if (i<1) or (i>NUM_PLANETS) then i:=0; {PORT: stored value can be no planet id; DOS then scanned unrelated memory}', 1),
 ('cc/vpacc.pas', 'DESTRUCTOR  Done;', 'DESTRUCTOR  Done; VIRTUAL;   {PORT: Free Pascal constructors need an object with a method table}', 1),
 ('vpa/vpa4.pas', 'chr($5300)', 'chr(0) {PORT: was chr($5300); Turbo Pascal cut that down to 0}', 1),
 ('vpa/vpainit.pas', "else FillChar(StormName,SizeOf(StormName),' ');", "else FillChar(StormName^,SizeOf(StormName^),' '); {PORT: the DOS code overwrote the pointer itself}", 1),
 ('cc/msgwin.pas', 'USES VPACC, Graph, StrF, Screen;', 'USES VPACC, Graph, StrF, Screen, Keyboard;', 1),
 ('vpa/svga.pas', 'Procedure SVGAProc; External;', 'Procedure SVGAProc; begin end; {PORT}', 1),
 ('vpa/tcombat.pas', 'ImgSize = 104*104 div 2+6;', 'ImgSize = 14*4*104+16; {PORT: was 104*104 div 2+6; a picture 105 wide did not fit}', 1),
]

# CODEALIGN: VPA reads and writes whole runs of neighbouring global variables
# (screen settings, colours, ...), so they must lie back to back as in Turbo Pascal.
PREFIX = '{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}'   # TP7 settings from bpc.cfg; TP7 never pads records

def asmstub(src):
    """replace remaining inline assembler by empty blocks (only tcombat picture code)"""
    out=[];i=0;n=len(src);low=src.lower();cnt=0
    while i<n:
        c=src[i]
        if c=='{':
            j=src.find('}',i);j=n if j<0 else j+1;out.append(src[i:j]);i=j;continue
        if src.startswith('(*',i):
            j=src.find('*)',i);j=n if j<0 else j+2;out.append(src[i:j]);i=j;continue
        if c=="'":
            j=i+1
            while j<n and src[j]!="'" and src[j]!='\n': j+=1
            out.append(src[i:j+1]);i=j+1;continue
        if low.startswith('asm',i) and (i==0 or not(low[i-1].isalnum() or low[i-1]=='_')) and not (low[i+3:i+4].isalnum() or low[i+3:i+4]=='_'):
            j=i+3
            while j<n:
                if src[j]=='{':
                    k=src.find('}',j);j=n if k<0 else k+1;continue
                if low.startswith('end',j) and not(low[j-1].isalnum() or low[j-1] in '_@') and not low[j+3:j+4].isalnum(): break
                j+=1
            blk=src[i:j+3];cnt+=1
            out.append('begin {PORT-TODO: assembler not ported}'+'\n'*blk.count('\n')+'end');i=j+3;continue
        out.append(c);i+=1
    res=''.join(out)
    return re.sub(r'(?i);\s*assembler\s*;',';',res),cnt

if os.path.exists(OUT): shutil.rmtree(OUT)
os.makedirs(OUT)
stubs={}
for d in ('vpa','unit','cc','vhlp'):
    os.makedirs(os.path.join(OUT,d))
    for fn in sorted(os.listdir(os.path.join(ORIG,d))):
        rel=d+'/'+fn
        if not fn.endswith(('.pas','.inc')):
            shutil.copy(os.path.join(ORIG,rel),os.path.join(OUT,rel)); continue
        L=rd(rel)
        for (f,a,b,expect,new) in sorted([r for r in R if r[0]==rel], key=lambda r:-r[1]):
            assert expect.lower() in L[a-1].lower(), (rel,a,L[a-1])
            L[a-1:b]=new.split('\n')
        s='\n'.join(L)
        for (f,old,new,cnt) in S:
            if f==rel:
                assert s.count(old)>=cnt,(rel,old)
                s=s.replace(old,new)
        if fn.endswith('.pas'):
            # Graph unit -> Free Pascal's window based ptcgraph
            s='\n'.join(re.sub(r'\b[Gg]raph\b(\s*[,;])',r'ptcgraph\1',l) if "'" not in l else l for l in s.split('\n'))
            # DOS let a file be opened twice; Windows needs the "share" bit for that
            s=re.sub(r'(?i)\bFileMode\s*:=\s*(0|2|mode)\s*;',r'FileMode:=\1 or $40; {PORT: allow shared open}',s)
            # video mode switches: there is only the one window now
            s=re.sub(r'(?i)\bSetGraphMode\s*\(',r'PortSetGraphMode(',s)
            s=re.sub(r'(?i)\bRestoreCrtMode\b',r'PortRestoreCrtMode',s)
            s=re.sub(r'(?i)\bPutImage\s*\((?=[^;\n]*(img|Lemming))',r'PortPutPic(',s)
            s,c=asmstub(s)
            if c and d!='unit': stubs[rel]=c
            m=re.search(r'(?im)^\s*uses\b',s)
            if m and not re.search(r'(?i)\btpcompat\b',s): s=s[:m.end()]+' TPCompat,'+s[m.end():]
            s=PREFIX+s
        open(os.path.join(OUT,rel),'w',encoding=ENC).write(s)
# replaced units
for fn in ('auxf.pas','keyboard.pas','mouse.pas'):
    shutil.copy(os.path.join(PORT,fn),os.path.join(OUT,'unit',fn))
shutil.copy(os.path.join(PORT,'tpcompat.pas'),os.path.join(OUT,'unit','tpcompat.pas'))
shutil.copy(os.path.join(PORT,'portwin.pas'),os.path.join(OUT,'unit','portwin.pas'))
shutil.copy(os.path.join(PORT,'nugame.pas'),os.path.join(OUT,'unit','nugame.pas'))
shutil.copy(os.path.join(PORT,'pcspk.pas'),os.path.join(OUT,'unit','pcspk.pas'))
shutil.copy(os.path.join(PORT,'ptccrt.pas'),os.path.join(OUT,'unit','ptccrt.pas'))  # 4.0a24: umlauts, AltGr
# the BGI stroke font as an include file
fd=open(os.path.join(ORIG,'vpa','litt_vpa.chr'),'rb').read()
with open(os.path.join(OUT,'vpa','litt_vpa.inc'),'w') as f:
    f.write('const LittVpaFont : array [0..%d] of byte = (\n'%(len(fd)-1))
    for i in range(0,len(fd),16):
        f.write(','.join('$%02X'%b for b in fd[i:i+16])+(',\n' if i+16<len(fd) else ');\n'))
print('assembler blocks left as stubs:',stubs)
