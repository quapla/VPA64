{ VPA64 Suite (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}{$H+}
unit SuiteView;
{ 0.31: the suite shows its own README (LIESMICH.md in German, README.md in
  English) on a screen of its own, readable for people who never used a
  console program.

  A small Markdown renderer: headings, paragraphs, **bold**, `code`,
  [links](...), lists, quotes, code blocks, tables with frames.  Lines are
  wrapped to the width of the window and laid out again when the window
  changes its size.

  Keys: arrows, PgUp/PgDn, Space, Home/End, mouse wheel; Tab / Shift+Tab =
  next / previous heading; C = contents; F or / = find, N = find next;
  L = other language; Esc or Q = back. }

interface

{ shows the file; Title goes into the top line.  OtherFile is the same text
  in the other language (key L), '' if there is none.  Returns False when
  there is no console screen (the caller then prints a hint). }
function ViewMarkdown (const FileName, OtherFile, Title:string) : boolean;

implementation

uses SysUtils, Classes, SuiteCon, SuiteLang;

type
  TLine = record
    s : UnicodeString;
    a : array of word;
    head : integer;             { 1..6 = heading of that level, 0 = text }
    htext : UnicodeString;      { text of the heading, for the contents }
  end;

const
  atText  = cLightGray;
  atBold  = cWhite;
  atCode  = cLightGreen;
  atLink  = cLightCyan;
  atH1    = cYellow + 16*cBlue;
  atH2    = cYellow;
  atH3    = cLightCyan;
  atFrame = cDarkGray;
  atQuote = cLightBlue;
  atBar   = cBlack + 16*cLightGray;
  atFound = cBlack + 16*cYellow;

var
  Lines : array of TLine;
  NL    : integer;

procedure AddLine (const s:UnicodeString; const a:array of word; head:integer; const ht:UnicodeString);
  var i : integer;
  begin
    if NL>=Length(Lines) then SetLength(Lines,NL*2+64);
    Lines[NL].s:=s;
    SetLength(Lines[NL].a,Length(s));
    for i:=0 to Length(s)-1 do
      if i<=High(a) then Lines[NL].a[i]:=a[i] else Lines[NL].a[i]:=atText;
    Lines[NL].head:=head;
    Lines[NL].htext:=ht;
    inc(NL);
  end;

procedure AddPlain (const s:UnicodeString; at:word);
  var a : array of word;
      i : integer;
  begin
    SetLength(a,Length(s));
    for i:=0 to High(a) do a[i]:=at;
    AddLine(s,a,0,'');
  end;

procedure AddBlank;
  begin
    if (NL>0) and (Lines[NL-1].s='') then Exit;     { never two empty lines }
    AddPlain('',atText);
  end;

{ ---------------------------------------------------------------- inline }

type
  TSpan = record
    s : UnicodeString;
    a : array of word;
  end;

procedure SpanAdd (var sp:TSpan; const s:UnicodeString; at:word);
  var i, n : integer;
  begin
    n:=Length(sp.s);
    sp.s:=sp.s+s;
    SetLength(sp.a,Length(sp.s));
    for i:=1 to Length(s) do sp.a[n+i-1]:=at;
  end;

{ **bold**, `code`, [text](link), *italic* (shown bright), \x }
function Inline (const t:UnicodeString; base:word) : TSpan;
  var i, j, k : integer;
      sp : TSpan;
      bold : boolean;
      at : word;
  begin
    sp.s:=''; SetLength(sp.a,0);
    bold:=False;
    i:=1;
    while i<=Length(t) do
    begin
      if bold then at:=atBold else at:=base;
      if (t[i]='\') and (i<Length(t)) then
      begin
        SpanAdd(sp,t[i+1],at); inc(i,2);
      end
      else if (t[i]='`') then
      begin
        j:=i+1;
        while (j<=Length(t)) and (t[j]<>'`') do inc(j);
        if j<=Length(t) then begin SpanAdd(sp,Copy(t,i+1,j-i-1),atCode); i:=j+1 end
        else begin SpanAdd(sp,'`',at); inc(i) end;
      end
      else if (t[i]='*') and (i<Length(t)) and (t[i+1]='*') then
      begin
        bold:=not bold; inc(i,2);
      end
      else if (t[i]='[') then
      begin
        j:=i+1;
        while (j<=Length(t)) and (t[j]<>']') do inc(j);
        if (j<Length(t)) and (t[j+1]='(') then
        begin
          k:=j+2;
          while (k<=Length(t)) and (t[k]<>')') do inc(k);
          SpanAdd(sp,Copy(t,i+1,j-i-1),atLink);
          i:=k+1;
        end
        else begin SpanAdd(sp,'[',at); inc(i) end;
      end
      else if (t[i]='*') and (i<Length(t)) and (t[i+1]<>' ') and
              ((i=1) or (t[i-1]=' ')) and (Pos(WideChar('*'),Copy(t,i+1,MaxInt))>0) then
      begin
        { *italic*: bright, without the stars }
        j:=i+1;
        while (j<=Length(t)) and (t[j]<>'*') do inc(j);
        SpanAdd(sp,Copy(t,i+1,j-i-1),atBold);
        i:=j+1;
      end
      else begin SpanAdd(sp,t[i],at); inc(i) end;
    end;
    Inline:=sp;
  end;

{ wraps a span to width w; first line starts with first, the others with
  rest (both strings of spaces or a bullet) }
procedure WrapSpan (const sp:TSpan; w:integer; const first, rest:UnicodeString; restAt:word);
  var i, start, lastSp, lineStart : integer;
      pre : UnicodeString;
      prea : array of word;
      s : UnicodeString;
      a : array of word;
      k, avail : integer;

  procedure Emit (fromI, toI:integer);
    var n, j : integer;
    begin
      { drop spaces at the end }
      while (toI>=fromI) and (sp.s[toI]=' ') do dec(toI);
      n:=toI-fromI+1;
      if n<0 then n:=0;
      s:=pre+Copy(sp.s,fromI,n);
      SetLength(a,Length(s));
      for j:=0 to Length(pre)-1 do a[j]:=prea[j];
      for j:=0 to n-1 do a[Length(pre)+j]:=sp.a[fromI-1+j];
      AddLine(s,a,0,'');
      pre:=rest;
      SetLength(prea,Length(rest));
      for j:=0 to High(prea) do prea[j]:=restAt;
    end;

  begin
    pre:=first;
    SetLength(prea,Length(first));
    for k:=0 to High(prea) do prea[k]:=restAt;
    if sp.s='' then begin Emit(1,0); Exit end;
    lineStart:=1;
    i:=1;
    while lineStart<=Length(sp.s) do
    begin
      avail:=w-Length(pre);
      if avail<10 then avail:=10;
      if Length(sp.s)-lineStart+1<=avail then begin Emit(lineStart,Length(sp.s)); Break end;
      { last space within the width }
      lastSp:=0;
      for i:=lineStart to lineStart+avail do
        if (i<=Length(sp.s)) and (sp.s[i]=' ') then lastSp:=i;
      if lastSp<=lineStart then lastSp:=lineStart+avail-1;       { one long word: cut it }
      Emit(lineStart,lastSp);
      start:=lastSp+1;
      while (start<=Length(sp.s)) and (sp.s[start]=' ') do inc(start);
      lineStart:=start;
    end;
  end;

{ ---------------------------------------------------------------- tables }

procedure SplitRow (const t:UnicodeString; L:TStringList);
  var s : UnicodeString;
      i : integer;
      cell : UnicodeString;
  begin
    L.Clear;
    s:=Trim(t);
    if (s<>'') and (s[1]='|') then Delete(s,1,1);
    if (s<>'') and (s[Length(s)]='|') then Delete(s,Length(s),1);
    cell:='';
    i:=1;
    while i<=Length(s) do
    begin
      if (s[i]='\') and (i<Length(s)) and (s[i+1]='|') then begin cell:=cell+'|'; inc(i,2); Continue end;
      if s[i]='|' then begin L.Add(UTF8Encode(Trim(cell))); cell:='' end
      else cell:=cell+s[i];
      inc(i);
    end;
    L.Add(UTF8Encode(Trim(cell)));
  end;

procedure RenderTable (rows:TList; w:integer);
  { rows: list of TStringList (UTF-8 cells); row 0 = head }
  var nc, i, j, k, total, maxl, wi : integer;
      cw : array of integer;
      sp : TSpan;
      cellLines : array of array of TSpan;
      h, r : integer;
      L : TStringList;
      s : UnicodeString;
      a : array of word;

  procedure Frame (const l, m, rr:UnicodeString);
    var t : UnicodeString;
        c : integer;
    begin
      t:='  '+l;
      for c:=0 to nc-1 do
      begin
        t:=t+RepW(WideChar($2500),cw[c]+2);
        if c<nc-1 then t:=t+m else t:=t+rr;
      end;
      AddPlain(t,atFrame);
    end;

  var cells : array of array of array of TSpan;     { row, col, line }
      lineCount : integer;
      words : TSpan;
      cur : TSpan;
      p, q, lastSp : integer;
      base : word;
  begin
    nc:=0;
    for i:=0 to rows.Count-1 do
      if TStringList(rows[i]).Count>nc then nc:=TStringList(rows[i]).Count;
    if nc=0 then Exit;
    SetLength(cw,nc);
    for j:=0 to nc-1 do cw[j]:=1;
    for i:=0 to rows.Count-1 do
    begin
      L:=TStringList(rows[i]);
      for j:=0 to L.Count-1 do
      begin
        sp:=Inline(UTF8Decode(L[j]),atText);
        if Length(sp.s)>cw[j] then cw[j]:=Length(sp.s);
      end;
    end;
    { too wide: take from the widest column until it fits }
    total:=2+1;
    for j:=0 to nc-1 do inc(total,cw[j]+3);
    while total>w do
    begin
      maxl:=0;
      for j:=1 to nc-1 do if cw[j]>cw[maxl] then maxl:=j;
      if cw[maxl]<=8 then Break;
      dec(cw[maxl]); dec(total);
    end;
    { wrap every cell }
    SetLength(cells,rows.Count,nc);
    for i:=0 to rows.Count-1 do
    begin
      L:=TStringList(rows[i]);
      if i=0 then base:=atBold else base:=atText;
      for j:=0 to nc-1 do
      begin
        if j<L.Count then sp:=Inline(UTF8Decode(L[j]),base) else begin sp.s:=''; SetLength(sp.a,0) end;
        SetLength(cells[i][j],0);
        p:=1;
        repeat
          if Length(sp.s)-p+1<=cw[j] then q:=Length(sp.s)
          else begin
            lastSp:=0;
            for k:=p to p+cw[j] do if (k<=Length(sp.s)) and (sp.s[k]=' ') then lastSp:=k;
            if lastSp<=p then q:=p+cw[j]-1 else q:=lastSp-1;
          end;
          cur.s:=Copy(sp.s,p,q-p+1);
          SetLength(cur.a,Length(cur.s));
          for k:=0 to Length(cur.s)-1 do cur.a[k]:=sp.a[p-1+k];
          SetLength(cells[i][j],Length(cells[i][j])+1);
          cells[i][j][High(cells[i][j])]:=cur;
          p:=q+1;
          while (p<=Length(sp.s)) and (sp.s[p]=' ') do inc(p);
        until p>Length(sp.s);
      end;
    end;
    Frame(WideChar($250C),WideChar($252C),WideChar($2510));
    for i:=0 to rows.Count-1 do
    begin
      h:=1;
      for j:=0 to nc-1 do if Length(cells[i][j])>h then h:=Length(cells[i][j]);
      for r:=0 to h-1 do
      begin
        s:='  '+WideChar($2502);
        SetLength(a,Length(s));
        for k:=0 to High(a) do a[k]:=atFrame;
        for j:=0 to nc-1 do
        begin
          if r<Length(cells[i][j]) then cur:=cells[i][j][r] else begin cur.s:=''; SetLength(cur.a,0) end;
          wi:=Length(s);
          s:=s+' '+PadW(cur.s,cw[j])+' '+WideChar($2502);
          SetLength(a,Length(s));
          a[wi]:=atText;
          for k:=0 to cw[j]-1 do
            if k<Length(cur.a) then a[wi+1+k]:=cur.a[k] else a[wi+1+k]:=atText;
          a[wi+1+cw[j]]:=atText;
          a[wi+2+cw[j]]:=atFrame;
        end;
        AddLine(s,a,0,'');
      end;
      if (i=0) and (rows.Count>1) then Frame(WideChar($251C),WideChar($253C),WideChar($2524));
    end;
    Frame(WideChar($2514),WideChar($2534),WideChar($2518));
  end;

{ ---------------------------------------------------------------- layout }

procedure Layout (Src:TStringList; w:integer);
  var i, lvl, ind, j : integer;
      t, tr, para : UnicodeString;
      sp : TSpan;
      rows : TList;
      L : TStringList;
      inCode : boolean;
      bullet, rest : UnicodeString;
      a : array of word;

  procedure FlushPara;
    begin
      if para<>'' then
      begin
        sp:=Inline(para,atText);
        WrapSpan(sp,w-2,'  ','  ',atText);
        AddBlank;
        para:='';
      end;
    end;

  function IsTableSep (const s:UnicodeString) : boolean;
    var k : integer;
    begin
      IsTableSep:=False;
      if (s='') or (s[1]<>'|') then Exit;
      for k:=1 to Length(s) do if not (Char(s[k]) in ['|','-',':',' ']) then Exit;
      IsTableSep:=True;
    end;

  begin
    NL:=0;
    para:='';
    inCode:=False;
    i:=0;
    while i<Src.Count do
    begin
      t:=UTF8Decode(Src[i]);
      { tabs as spaces }
      t:=UnicodeStringReplace(t,#9,'    ',[rfReplaceAll]);
      tr:=Trim(t);
      if Copy(tr,1,3)='```' then
      begin
        FlushPara;
        inCode:=not inCode;
        if not inCode then AddBlank;
        inc(i); Continue;
      end;
      if inCode then
      begin
        AddPlain('    '+CutW(t,w-5),atCode);
        inc(i); Continue;
      end;
      if tr='' then begin FlushPara; AddBlank; inc(i); Continue end;
      { heading }
      if tr[1]='#' then
      begin
        lvl:=0;
        while (lvl<Length(tr)) and (tr[lvl+1]='#') do inc(lvl);
        if (lvl<=6) and (lvl<Length(tr)) and (tr[lvl+1]=' ') then
        begin
          FlushPara;
          tr:=Trim(Copy(tr,lvl+1,MaxInt));
          sp:=Inline(tr,atText);
          AddBlank;
          if lvl=1 then
          begin
            t:=' '+CutW(sp.s,w-2);
            AddPlain(PadW(t,w),atH1);
            Lines[NL-1].head:=1; Lines[NL-1].htext:=sp.s;
          end
          else begin
            if lvl=2 then j:=atH2 else j:=atH3;
            t:=' '+CutW(sp.s,w-2);
            AddPlain(t,j);
            Lines[NL-1].head:=lvl; Lines[NL-1].htext:=sp.s;
            if lvl=2 then AddPlain(' '+RepW(WideChar($2500),Length(sp.s)),cBrown);
          end;
          AddBlank;
          inc(i); Continue;
        end;
      end;
      { horizontal rule }
      if (tr='---') or (tr='***') or (tr='___') then
      begin
        FlushPara;
        AddPlain('  '+RepW(WideChar($2500),w-4),atFrame);
        AddBlank;
        inc(i); Continue;
      end;
      { table }
      if (tr[1]='|') and (i+1<Src.Count) and IsTableSep(Trim(UTF8Decode(Src[i+1]))) then
      begin
        FlushPara;
        rows:=TList.Create;
        L:=TStringList.Create; SplitRow(tr,L); rows.Add(L);
        inc(i,2);
        while (i<Src.Count) and (Copy(Trim(UTF8Decode(Src[i])),1,1)='|') do
        begin
          L:=TStringList.Create; SplitRow(UTF8Decode(Src[i]),L); rows.Add(L);
          inc(i);
        end;
        RenderTable(rows,w);
        for j:=0 to rows.Count-1 do TStringList(rows[j]).Free;
        rows.Free;
        AddBlank;
        Continue;
      end;
      { quote }
      if tr[1]='>' then
      begin
        FlushPara;
        para:='';
        while (i<Src.Count) and (Copy(Trim(UTF8Decode(Src[i])),1,1)='>') do
        begin
          tr:=Trim(Copy(Trim(UTF8Decode(Src[i])),2,MaxInt));
          if tr='' then
          begin
            if para<>'' then begin WrapSpan(Inline(para,atQuote),w-2,'  '+WideChar($2503)+' ','  '+WideChar($2503)+' ',atQuote); para:='' end;
            AddPlain('  '+WideChar($2503),atQuote);
          end
          else if para='' then para:=tr else para:=para+' '+tr;
          inc(i);
        end;
        if para<>'' then WrapSpan(Inline(para,atQuote),w-2,'  '+WideChar($2503)+' ','  '+WideChar($2503)+' ',atQuote);
        para:='';
        AddBlank;
        Continue;
      end;
      { list item: "- ", "* ", "+ ", "1. " }
      ind:=Length(t)-Length(TrimLeft(t));
      j:=0;
      if (Length(tr)>1) and (Char(tr[1]) in ['-','*','+']) and (tr[2]=' ') then j:=2
      else begin
        while (j<Length(tr)) and (Char(tr[j+1]) in ['0'..'9']) do inc(j);
        if (j>0) and (j<Length(tr)-1) and ((tr[j+1]='.') or (tr[j+1]=')')) and (tr[j+2]=' ') then inc(j,2)
        else j:=0;
      end;
      if j>0 then
      begin
        FlushPara;
        if Char(tr[1]) in ['-','*','+'] then
        begin
          if ind>=2 then bullet:=WideChar($25E6) else bullet:=WideChar($2022);
        end
        else bullet:=Copy(tr,1,j-1);
        para:=Trim(Copy(tr,j+1,MaxInt));
        inc(i);
        { continuation lines: indented, not a new item }
        while (i<Src.Count) do
        begin
          t:=UTF8Decode(Src[i]);
          tr:=Trim(t);
          if tr='' then Break;
          if (Length(t)-Length(TrimLeft(t))<=ind) then Break;
          if ((Length(tr)>1) and (Char(tr[1]) in ['-','*','+']) and (tr[2]=' ')) then Break;
          if (Length(tr)>2) and (Char(tr[1]) in ['0'..'9']) and (Pos(WideChar('.'),Copy(tr,1,4))>0) then Break;
          if Copy(tr,1,3)='```' then Break;
          para:=para+' '+tr;
          inc(i);
        end;
        rest:=StringOfChar(WideChar(' '),2+(ind div 2)*3+Length(bullet)+1);
        sp:=Inline(para,atText);
        WrapSpan(sp,w-2,StringOfChar(WideChar(' '),2+(ind div 2)*3)+bullet+' ',rest,cYellow);
        para:='';
        { a blank line after the list comes from the blank line in the file }
        Continue;
      end;
      { normal text: part of a paragraph }
      if para='' then para:=tr else para:=para+' '+tr;
      inc(i);
    end;
    FlushPara;
  end;

{ ---------------------------------------------------------------- viewer }

function ViewMarkdown (const FileName, OtherFile, Title:string) : boolean;
  var Src : TStringList;
      top, i, y, w, curFile, p, found : integer;
      k : TKey;
      files : array [0..1] of string;
      raw : RawByteString;
      fs : TFileStream;
      search : UnicodeString;
      msg : UnicodeString;
      bar : UnicodeString;

  procedure Load (const fn:string);
    var txt : RawByteString;
    begin
      Src.Clear;
      try
        fs:=TFileStream.Create(fn,fmOpenRead or fmShareDenyNone);
        try
          SetLength(txt,fs.Size);
          if fs.Size>0 then fs.ReadBuffer(txt[1],fs.Size);
        finally
          fs.Free;
        end;
      except
        txt:='# '+UTF8Encode(T('Datei fehlt','File missing'))+#10#10+fn;
      end;
      if not IsUtf8(txt) then txt:=UTF8Encode(U(txt));
      { a BOM at the start }
      if Copy(txt,1,3)=#$EF#$BB#$BF then Delete(txt,1,3);
      Src.Text:=txt;
    end;

  function H : integer;          { lines for the text }
    begin
      H:=ScrH-2;
    end;

  procedure Fit;
    begin
      if top>NL-H then top:=NL-H;
      if top<0 then top:=0;
    end;

  procedure Draw;
    var j, q, pct : integer;
        s : UnicodeString;
        su : UnicodeString;
    begin
      ConClear(atText);
      { top line }
      ConFill(0,0,ScrW,' ',atBar);
      ConPut(1,0,CutW(UTF8Decode(Title),ScrW-30),atBar);
      if NL<=H then pct:=100 else pct:=(top+H)*100 div NL;
      if pct>100 then pct:=100;
      s:=UTF8Decode(Format(T('Zeile %d von %d  (%d %%)','line %d of %d  (%d %%)'),[top+1,NL,pct]));
      ConPut(ScrW-Length(s)-1,0,s,atBar);
      { text }
      su:=UpperW(search);
      for j:=0 to H-1 do
      begin
        if top+j>=NL then Break;
        ConPutA(0,1+j,Lines[top+j].s,Lines[top+j].a);
        if Lines[top+j].head=1 then ConAttr(0,1+j,ScrW,atH1);
        if su<>'' then
        begin
          s:=UpperW(Lines[top+j].s);
          q:=Pos(su,s);
          while q>0 do
          begin
            ConAttr(q-1,1+j,Length(su),atFound);
            q:=Pos(su,Copy(s,q+Length(su),MaxInt)) + q+Length(su)-1;
            if q<=0 then Break;
            if q+Length(su)-1>Length(s) then Break;
            if Copy(s,q,Length(su))<>su then Break;
          end;
        end;
      end;
      { bottom line }
      ConFill(0,ScrH-1,ScrW,' ',atBar);
      if msg<>'' then bar:=msg
      else begin
        if ConIsWT then             { 0.34: the terminal does full screen and text size itself }
          bar:=UTF8Decode(T(' F11 Vollbild  Strg+/- Schrift  ↑↓ Bild↑↓ blättern  Tab Abschnitt  C Inhalt  F Suchen',
                            ' F11 full screen  Ctrl+/- text size  ↑↓ PgUp/PgDn scroll  Tab section  C contents  F find'))
        else
          bar:=UTF8Decode(T(' ↑↓ Bild↑↓ blättern  +/- Schrift  Tab Abschnitt  C Inhalt  F Suchen',
                            ' ↑↓ PgUp/PgDn scroll  +/- text size  Tab section  C contents  F find'));
        if files[1]<>'' then bar:=bar+UTF8Decode(T('  L English','  L Deutsch'));
        bar:=bar+UTF8Decode(T('  Esc zurück','  Esc back'));
      end;
      ConPut(0,ScrH-1,CutW(bar,ScrW),atBar);
      ConFlush;
    end;

  { contents: a list of the headings; Enter jumps there }
  procedure Contents;
    var idx : array of integer;
        n, sel, first, j, hh, yy : integer;
        kk : TKey;
        s : UnicodeString;
        at : word;
    begin
      n:=0;
      SetLength(idx,0);
      for j:=0 to NL-1 do
        if (Lines[j].head>=1) and (Lines[j].head<=3) then
        begin
          SetLength(idx,n+1); idx[n]:=j; inc(n);
        end;
      if n=0 then Exit;
      sel:=0;
      for j:=0 to n-1 do if idx[j]<=top+1 then sel:=j;
      first:=0;
      repeat
        hh:=ScrH-4;
        if sel<first then first:=sel;
        if sel>=first+hh then first:=sel-hh+1;
        ConClear(atText);
        ConFill(0,0,ScrW,' ',atBar);
        ConPut(1,0,UTF8Decode(T('Inhalt','Contents')),atBar);
        for j:=0 to hh-1 do
        begin
          if first+j>=n then Break;
          yy:=2+j;
          s:=StringOfChar(WideChar(' '),2+(Lines[idx[first+j]].head-1)*3)+Lines[idx[first+j]].htext;
          case Lines[idx[first+j]].head of
            1: at:=cYellow;
            2: at:=cWhite;
          else at:=cLightGray;
          end;
          if first+j=sel then at:=cBlack+16*cLightCyan;
          ConFill(0,yy,ScrW,' ',at);
          ConPut(0,yy,CutW(s,ScrW),at);
        end;
        ConFill(0,ScrH-1,ScrW,' ',atBar);
        ConPut(0,ScrH-1,UTF8Decode(T(' ↑↓ wählen   Enter springen   Esc zurück',
                                     ' ↑↓ choose   Enter go there   Esc back')),atBar);
        ConFlush;
        kk:=ConKey;
        if kk.resized then Continue;
        if kk.wheel<0 then kk.vk:=vkUp else if kk.wheel>0 then kk.vk:=vkDown;
        case kk.vk of
          vkUp:   if sel>0 then dec(sel);
          vkDown: if sel<n-1 then inc(sel);
          vkPgUp: begin dec(sel,hh); if sel<0 then sel:=0 end;
          vkPgDn: begin inc(sel,hh); if sel>n-1 then sel:=n-1 end;
          vkHome: sel:=0;
          vkEnd:  sel:=n-1;
          vkEnter: begin top:=idx[sel]-1; Fit; Exit end;
          vkEsc:  Exit;
        end;
        if (kk.ch='q') or (kk.ch='Q') or (kk.ch='c') or (kk.ch='C') then Exit;
      until False;
    end;

  { a line of input at the bottom; '' when Esc }
  function InputLine (const prompt:UnicodeString; const init:UnicodeString) : UnicodeString;
    var s : UnicodeString;
        kk : TKey;
    begin
      s:=init;
      repeat
        Draw;
        ConFill(0,ScrH-1,ScrW,' ',cWhite+16*cBlue);
        ConPut(0,ScrH-1,prompt+s,cWhite+16*cBlue);
        ConFlush;
        ConCursor(Length(prompt)+Length(s),ScrH-1,True);
        kk:=ConKey;
        if kk.resized then begin Layout(Src,ScrW); Fit; Continue end;
        if kk.vk=vkEsc then begin s:=''; Break end;
        if kk.vk=vkEnter then Break;
        if kk.vk=vkBack then begin if s<>'' then Delete(s,Length(s),1) end
        else if kk.ch>=' ' then s:=s+kk.ch;
      until False;
      ConCursor(0,0,False);
      InputLine:=s;
    end;

  function Find (from:integer) : integer;
    var j : integer;
        su : UnicodeString;
    begin
      Find:=-1;
      su:=UpperW(search);
      if su='' then Exit;
      for j:=from to NL-1 do
        if Pos(su,UpperW(Lines[j].s))>0 then begin Find:=j; Exit end;
      for j:=0 to from-1 do
        if Pos(su,UpperW(Lines[j].s))>0 then begin Find:=j; Exit end;
    end;

  begin
    ViewMarkdown:=False;
    if not ConOpen then Exit;
    ViewMarkdown:=True;
    Src:=TStringList.Create;
    try
      files[0]:=FileName; files[1]:=OtherFile;
      if (files[1]<>'') and not FileExists(files[1]) then files[1]:='';
      curFile:=0;
      Load(files[0]);
      Layout(Src,ScrW);
      top:=0;
      search:=''; msg:='';
      repeat
        Fit;
        Draw;
        msg:='';
        k:=ConKey;
        { 0.32: + and - make the text bigger or smaller }
        if (not k.ctrl and ((k.ch='+') or (k.ch='-'))) then
          if ConZoom(Ord(k.ch='+')*2-1) then k.resized:=True;
        if k.resized then
        begin
          { keep the same place in the text: the heading above the top }
          p:=0;
          for i:=0 to top do if (i<NL) and (Lines[i].head>0) then p:=i;
          y:=0;
          for i:=0 to p-1 do if Lines[i].head>0 then inc(y);
          Layout(Src,ScrW);
          top:=0;
          for i:=0 to NL-1 do if Lines[i].head>0 then
          begin
            if y=0 then begin top:=i-1; Break end;
            dec(y);
          end;
          Continue;
        end;
        if k.wheel<>0 then begin inc(top,3*k.wheel); Continue end;
        w:=H;
        case k.vk of
          vkUp:   dec(top);
          vkDown: inc(top);
          vkPgUp: dec(top,w-1);
          vkPgDn, vkSpace: inc(top,w-1);
          vkHome: top:=0;
          vkEnd:  top:=NL;
          vkTab:
            if k.shift then
            begin
              for i:=top-1 downto 0 do
                if (Lines[i].head>=1) and (Lines[i].head<=2) and (i<top) then begin top:=i-1; Break end;
            end
            else begin
              for i:=top+2 to NL-1 do
                if (Lines[i].head>=1) and (Lines[i].head<=2) then begin top:=i-1; Break end;
            end;
          vkEsc: Break;
          vkF3: if search<>'' then
                begin
                  found:=Find(top+2);
                  if found>=0 then top:=found-2 else msg:=UTF8Decode(T(' nicht gefunden',' not found'));
                end;
        else
          case k.ch of
            'q','Q': Break;
            'c','C','i','I': Contents;
            'f','F','/':
              begin
                search:=InputLine(UTF8Decode(T(' Suchen nach: ',' Find: ')),'');
                if search<>'' then
                begin
                  found:=Find(top+1);
                  if found>=0 then top:=found-2 else msg:=UTF8Decode(T(' nicht gefunden',' not found'));
                end;
              end;
            'n','N':
              if search<>'' then
              begin
                found:=Find(top+3);
                if found>=0 then top:=found-2 else msg:=UTF8Decode(T(' nicht gefunden',' not found'));
              end;
            'l','L':
              if files[1]<>'' then
              begin
                curFile:=1-curFile;
                Load(files[curFile]);
                Layout(Src,ScrW);
                top:=0;
                if Lang='EN' then Lang:='DE' else Lang:='EN';   { the keys of the viewer follow }
              end;
          end;
        end;
      until False;
      { the language of the menus stays what it was }
      if curFile=1 then if Lang='EN' then Lang:='DE' else Lang:='EN';
    finally
      Src.Free;
      ConClose;
    end;
  end;

end.
