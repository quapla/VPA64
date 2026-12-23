{ VPA64 Suite (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}{$H+}
unit SuiteEdit;
{ 0.31: the settings editor of the suite.

  Shows the settings of one file (VPA64SUITE.INI, VPA64.INI, VPA64ADDON.INI,
  VPA64CM<n>.INI, randmax.ini) as a list with the help of the selected
  setting next to it, in German or English.  What each setting means comes
  from a catalogue help\<file>.cat (format: help\FORMAT.txt); a later
  Windows application is meant to read the same catalogues.

  The file is never rewritten as a whole: a changed value replaces the value
  part of its own line, remarks, blank lines, spacing and order stay.  A
  copy of the file as it was is kept as <file>.suite-bak before the first
  save.

  EditSettings returns  0 = closed,  1 = the user wants the external editor
  (key X), -1 = there is no console screen (the caller opens the external
  editor instead). }

interface

function EditSettings (const FileName, CatFile, SectionFilter, Title:string) : integer;
{ 0.42: the lines a new VPA64CM<n>.INI / VPA64ADDON.INI gets (VPA64's own
  layout, defaults from the catalogue); '' for other files.  For tests. }
function NewFileTemplate (const FileName, CatFile:string) : string;

implementation

uses SysUtils, Classes, SuiteCon, SuiteLang;

{ ================================================================ catalogue }

type
  TEntry = record
    sect, key : string;            { ini: section pattern and key; randmax: code }
    typ : string;                  { onoff, yesno, int, text, path, choice, color, days7, time,
                                     flag, flagint, flagtext, lines, secret, readonly }
    imin, imax : integer;
    choices : TStringArray;
    def : UnicodeString;
    shortDe, shortEn : UnicodeString;
    helpDe, helpEn, effDe, effEn, example : UnicodeString;   { paragraphs separated by #10 }
    groupDe, groupEn : UnicodeString;
  end;

var
  Cat : array of TEntry;
  CatTitleDe, CatTitleEn, IntroDe, IntroEn : UnicodeString;
  CatFormat : string;

function L2 (const de, en:UnicodeString) : UnicodeString;
  begin
    if IsEN then L2:=en else L2:=de;
  end;

{ 0.34: in Windows Terminal the terminal itself does full screen (F11) and
  the text size (Ctrl+Plus/Minus) }
function FontKeysDe : string;
  begin
    if ConIsWT then FontKeysDe:='  F11 Vollbild  Strg+/- Schrift  ' else FontKeysDe:='  +/- Schrift  ';
  end;

function FontKeysEn : string;
  begin
    if ConIsWT then FontKeysEn:='  F11 full screen  Ctrl+/- text size  ' else FontKeysEn:='  +/- text size  ';
  end;

function TU (const de, en:string) : UnicodeString;      { text of the editor, written in UTF-8 }
  begin
    TU:=UTF8Decode(T(de,en));
  end;

procedure AddPara (var s:UnicodeString; const p:UnicodeString);
  begin
    if s='' then s:=p else s:=s+#10+p;
  end;

procedure LoadCatalogue (const fn:string);
  var F : TStringList;
      i, n, p : integer;
      line, f1, v : string;
      gDe, gEn : UnicodeString;
      parts : TStringArray;
  begin
    SetLength(Cat,0);
    CatTitleDe:=''; CatTitleEn:=''; IntroDe:=''; IntroEn:=''; CatFormat:='ini';
    gDe:=''; gEn:='';
    if not FileExists(fn) then Exit;
    F:=TStringList.Create;
    try
      F.LoadFromFile(fn);
      n:=-1;
      for i:=0 to F.Count-1 do
      begin
        line:=F[i];
        if (Length(line)>=3) and (Copy(line,1,3)=#$EF#$BB#$BF) then Delete(line,1,3);
        if (Trim(line)='') or (Trim(line)[1]='#') then Continue;
        if Copy(line,1,1)='@' then
        begin
          p:=Pos(' ',line);
          if p=0 then Continue;
          f1:=LowerCase(Copy(line,1,p-1));
          v:=Trim(Copy(line,p+1,MaxInt));
          if f1='@format' then CatFormat:=LowerCase(v)
          else if f1='@title.de' then CatTitleDe:=UTF8Decode(v)
          else if f1='@title.en' then CatTitleEn:=UTF8Decode(v)
          else if f1='@intro.de' then AddPara(IntroDe,UTF8Decode(v))
          else if f1='@intro.en' then AddPara(IntroEn,UTF8Decode(v))
          else if f1='@group' then
          begin
            p:=Pos('|',v);
            if p>0 then begin gDe:=UTF8Decode(Trim(Copy(v,1,p-1))); gEn:=UTF8Decode(Trim(Copy(v,p+1,MaxInt))) end
            else begin gDe:=UTF8Decode(v); gEn:=gDe end;
          end;
          Continue;
        end;
        if Copy(line,1,3)='== ' then
        begin
          inc(n);
          SetLength(Cat,n+1);
          FillChar(Cat[n],SizeOf(TEntry),0);
          v:=Trim(Copy(line,4,MaxInt));
          p:=Pos('/',v);
          if p>0 then begin Cat[n].sect:=Copy(v,1,p-1); Cat[n].key:=Copy(v,p+1,MaxInt) end
          else begin Cat[n].sect:=''; Cat[n].key:=v end;
          Cat[n].typ:='text';
          Cat[n].imin:=-MaxInt; Cat[n].imax:=MaxInt;
          Cat[n].groupDe:=gDe; Cat[n].groupEn:=gEn;
          Continue;
        end;
        if n<0 then Continue;
        p:=Pos(':',line);
        if p=0 then Continue;
        f1:=LowerCase(Trim(Copy(line,1,p-1)));
        v:=Trim(Copy(line,p+1,MaxInt));
        if f1='type' then
        begin
          parts:=v.Split([' '],TStringSplitOptions.ExcludeEmpty);
          if Length(parts)=0 then Continue;
          Cat[n].typ:=LowerCase(parts[0]);
          if (Cat[n].typ='int') or (Cat[n].typ='flagint') then
          begin
            if Length(parts)>1 then Cat[n].imin:=StrToIntDef(parts[1],-MaxInt);
            if Length(parts)>2 then Cat[n].imax:=StrToIntDef(parts[2],MaxInt);
          end
          else if Cat[n].typ='choice' then
            Cat[n].choices:=Trim(Copy(v,7,MaxInt)).Split(['|']);
        end
        else if f1='default' then Cat[n].def:=UTF8Decode(v)
        else if f1='short.de' then Cat[n].shortDe:=UTF8Decode(v)
        else if f1='short.en' then Cat[n].shortEn:=UTF8Decode(v)
        else if f1='de' then AddPara(Cat[n].helpDe,UTF8Decode(v))
        else if f1='en' then AddPara(Cat[n].helpEn,UTF8Decode(v))
        else if f1='effect.de' then AddPara(Cat[n].effDe,UTF8Decode(v))
        else if f1='effect.en' then AddPara(Cat[n].effEn,UTF8Decode(v))
        else if f1='example' then AddPara(Cat[n].example,UTF8Decode(v));
      end;
      for i:=0 to High(Cat) do
        for p:=0 to High(Cat[i].choices) do Cat[i].choices[p]:=Trim(Cat[i].choices[p]);
    finally
      F.Free;
    end;
  end;

{ does a section / key of the file match the pattern of an entry? }
function Match (const pat, s:string) : boolean;
  begin
    { an exact name first: VPA64.INI has a real key "HighLight*" }
    if SameText(pat,s) then Match:=True
    else if (pat<>'') and (pat[Length(pat)]='*') then
      Match:=SameText(Copy(pat,1,Length(pat)-1),Copy(s,1,Length(pat)-1))
    else Match:=False;
  end;

function FindEntry (const sect, key:string) : integer;
  var i : integer;
  begin
    FindEntry:=-1;
    for i:=0 to High(Cat) do
      if Match(Cat[i].sect,sect) and Match(Cat[i].key,key) then begin FindEntry:=i; Exit end;
  end;

{ ================================================================ the file }

var
  FL : TStringList;        { the lines of the file, as bytes }
  FileUtf8, FileCrLf : boolean;
  Dirty : boolean;
  FName : string;

function Enc (const s:UnicodeString) : RawByteString;
  var i : integer;
      r : RawByteString;
      c : word;
  begin
    if FileUtf8 then begin Enc:=UTF8Encode(s); Exit end;
    SetLength(r,Length(s));
    for i:=1 to Length(s) do
    begin
      c:=Ord(s[i]);
      case c of
        $20AC: c:=$80; $201E: c:=$84; $2026: c:=$85; $201C: c:=$93; $201D: c:=$94;
        $2013: c:=$96; $2014: c:=$97;
      end;
      if c>255 then c:=Ord('?');
      r[i]:=Char(c);
    end;
    Enc:=r;
  end;

procedure LoadFile (const fn:string);
  var fs : TFileStream;
      raw : RawByteString;
      i, hi : integer;
  begin
    FL.Clear;
    raw:='';
    if FileExists(fn) then
    begin
      fs:=TFileStream.Create(fn,fmOpenRead or fmShareDenyNone);
      try
        SetLength(raw,fs.Size);
        if fs.Size>0 then fs.ReadBuffer(raw[1],fs.Size);
      finally
        fs.Free;
      end;
    end;
    FileCrLf:=(Pos(#13#10,raw)>0) or (raw='');
    hi:=0;
    for i:=1 to Length(raw) do if Ord(raw[i])>127 then begin hi:=1; Break end;
    FileUtf8:=(hi=1) and IsUtf8(raw);
    { a file with only ASCII: VPA and the suite read it as ANSI; keep that }
    FL.Text:=raw;
    Dirty:=False;
  end;

procedure CopyRaw (const a, b:string);
  var src, dst : TFileStream;
  begin
    src:=TFileStream.Create(a,fmOpenRead or fmShareDenyNone);
    try
      dst:=TFileStream.Create(b,fmCreate);
      try
        dst.CopyFrom(src,0);
      finally
        dst.Free;
      end;
    finally
      src.Free;
    end;
  end;

{ 0.42: a VPA64CM<n>.INI or VPA64ADDON.INI that does not exist yet starts
  with the lines VPA64 itself writes when it saves the file (vpa/ini.pas
  ini_save: "[SECTION]" in capitals, "Key = Value" in the order of
  vpa/vpa4.pas Ini_Init_CMistakes / Ini_Init_Addon); the values are the
  defaults of the catalogue (On -> Yes, Off -> No, 0 -> "0000" like VPA's
  NStr00).  VPA64 never writes these files on its own: VPA64CM<n>.INI only
  when saved in Shift-F11 / Configure, VPA64ADDON.INI only from the add-on
  lines there (and c2nu.pl for planets.nu games). }
const
  CmSpec = 'PLANETS|P-Bovis|P-Detect|P-Unhappy70|P-LowNTax|P-NoNTax|P-DA_Max|P-BldBase|P-OneClan|P-Planetoid|P-Sweep'#10+
           'BASE|B-RMT_TMx|B-No_Bld|B-Teleport'#10+
           'SHIPS|S-btm0mc|S-Stellar|S-Radiation|S-Wormhole|S-TowWarn|S-InWarp|S-TooSlow|S-HypWarn|S-AHPWarn|'+
             'S-LowFuel|S-ChkChun|S-ChkMines|S-Clone|S-Glorypop|S-Glorytrg|S-IonStorm|S-Seen|S-HypWell|S-Interd'#10+
           'SETUP|Accurate Pill/RGA';
  AddonSpec = 'ADDON|Unity|Starbase+|Teleport|Orbiter'#10+
              'STARBASE+|MaxMoney'#10+
              'HOST|NU|NU-UnlimitedFuel|NU-UnlimitedAmmo|NU-NoSupplies|NU-DirectTransferAmmo|NU-DirectTransferMC|NU-NuIonStorms';

function VpaTemplate (const fname:string) : string;
  var u, spec, d, ld : string;
      secs, parts : TStringArray;
      i, j, e : integer;
  begin
    VpaTemplate:='';
    u:=UpperCase(fname);
    if (Copy(u,1,7)='VPA64CM') and (ExtractFileExt(u)='.INI') then spec:=CmSpec
    else if u='VPA64ADDON.INI' then spec:=AddonSpec
    else Exit;
    secs:=spec.Split([#10]);
    for i:=0 to High(secs) do
    begin
      parts:=secs[i].Split(['|']);
      VpaTemplate:=VpaTemplate+'['+parts[0]+']'#13#10;
      for j:=1 to High(parts) do
      begin
        d:='';
        e:=FindEntry(parts[0],parts[j]);
        if e>=0 then d:=Trim(UTF8Encode(Cat[e].def));
        ld:=LowerCase(d);
        if (ld='on') or (ld='yes') or (ld='true') then d:='Yes'
        else if (ld='off') or (ld='no') or (ld='false') or (d='') then d:='No'
        else if StrToIntDef(d,-1)=0 then d:='0000';
        VpaTemplate:=VpaTemplate+parts[j]+' = '+d+#13#10;
      end;
    end;
  end;

function NewFileTemplate (const FileName, CatFile:string) : string;
  begin
    LoadCatalogue(CatFile);
    NewFileTemplate:=VpaTemplate(ExtractFileName(FileName));
  end;

{ 0.42: what the editor says about a file that does not exist yet }
function NewFileNote (const fname:string) : UnicodeString;
  var u : string;
  begin
    u:=UpperCase(fname);
    if (Copy(u,1,7)='VPA64CM') and (ExtractFileExt(u)='.INI') then
      NewFileNote:=TU('Neue Datei (VPA64 schreibt sie nur beim Speichern in Umschalt-F11). Vorgaben von VPA64 – S legt sie an.',
                      'New file (VPA64 only writes it when saved in Shift-F11). VPA64''s defaults – S creates it.')
    else if u='VPA64ADDON.INI' then
      NewFileNote:=TU('Neue Datei (VPA64 schreibt sie nur beim Speichern der Zusätze in Umschalt-F11). Vorgaben – S legt sie an.',
                      'New file (VPA64 only writes it when the add-ons are saved in Shift-F11). Defaults – S creates it.')
    else if u='VPA64.INI' then
      NewFileNote:=TU('Neue Datei – VPA64 legt sie nicht selbst an, es gelten die Vorgaben. S legt sie mit den Änderungen an.',
                      'New file – VPA64 does not create it itself, the defaults apply. S creates it with the changes.')
    else
      NewFileNote:=TU('Neue Datei – S legt sie an.','New file – S creates it.');
  end;

function SaveFile : boolean;
  var fs : TFileStream;
      i : integer;
      s, nl : RawByteString;
  begin
    SaveFile:=False;
    if FileCrLf then nl:=#13#10 else nl:=#10;
    s:='';
    for i:=0 to FL.Count-1 do s:=s+FL[i]+nl;
    try
      if FileExists(FName) and not FileExists(FName+'.suite-bak') then
        CopyRaw(FName,FName+'.suite-bak');
      fs:=TFileStream.Create(FName,fmCreate);
      try
        if s<>'' then fs.WriteBuffer(s[1],Length(s));
      finally
        fs.Free;
      end;
      Dirty:=False;
      SaveFile:=True;
    except
    end;
  end;

{ ---- ini lines }

function IniSectOf (li:integer) : string;
  var i : integer;
      t : string;
  begin
    IniSectOf:='';
    for i:=li downto 0 do
    begin
      t:=Trim(FL[i]);
      if (t<>'') and (t[1]='[') and (Pos(']',t)>0) then begin IniSectOf:=Copy(t,2,Pos(']',t)-2); Exit end;
    end;
  end;

function IniIsKey (li:integer; out key:string; out val:string) : boolean;
  var t : string;
      p : integer;
  begin
    IniIsKey:=False; key:=''; val:='';
    t:=Trim(FL[li]);
    if (t='') or (t[1] in [';','#','[']) then Exit;
    p:=Pos('=',t);
    if p<=1 then Exit;
    key:=Trim(Copy(t,1,p-1));
    val:=Trim(Copy(t,p+1,MaxInt));
    IniIsKey:=True;
  end;

procedure IniSetLine (li:integer; const v:UnicodeString);
  var s : string;
      p : integer;
  begin
    s:=FL[li];
    p:=Pos('=',s);
    inc(p);
    while (p<=Length(s)) and (s[p] in [' ',#9]) do inc(p);
    FL[li]:=Copy(s,1,p-1)+Enc(v);
    Dirty:=True;
  end;

{ a new key at the end of its section (a new section at the end) }
function IniAdd (const sect, key:string; const v:UnicodeString) : integer;
  var i, sec, last : integer;
      t, k, vv, sep : string;
  begin
    sec:=-1; last:=-1;
    sep:='=';
    for i:=0 to FL.Count-1 do
    begin
      t:=Trim(FL[i]);
      if (t<>'') and (t[1]='[') then
      begin
        if sec>=0 then Break;
        if SameText(t,'['+sect+']') then begin sec:=i; last:=i end;
      end
      else if (sec>=0) and IniIsKey(i,k,vv) then
      begin
        last:=i;
        if Pos(' = ',FL[i])>0 then sep:=' = ';
      end;
    end;
    if sec<0 then
    begin
      if (FL.Count>0) and (Trim(FL[FL.Count-1])<>'') then FL.Add('');
      FL.Add('['+sect+']');
      FL.Add(key+sep+Enc(v));
      IniAdd:=FL.Count-1;
    end
    else begin
      FL.Insert(last+1,key+sep+Enc(v));
      IniAdd:=last+1;
    end;
    Dirty:=True;
  end;

{ ---- randmax lines }

function RmPart (li:integer) : integer;        { 1, 2 or 3 }
  var i, n : integer;
  begin
    n:=1;
    for i:=0 to li-1 do if Copy(Trim(FL[i]),1,3)='***' then inc(n);
    RmPart:=n;
  end;

{ code and value of a part-3 line; commented = "# code ..." }
function RmParse (li:integer; out code, val:string; out commented:boolean) : boolean;
  var t : string;
      p : integer;
  begin
    RmParse:=False; code:=''; val:=''; commented:=False;
    t:=Trim(FL[li]);
    if t='' then Exit;
    if t[1]='#' then
    begin
      commented:=True;
      t:=Trim(Copy(t,2,MaxInt));
      if t='' then Exit;
    end;
    p:=Pos('#',t);
    if p>0 then t:=Trim(Copy(t,1,p-1));
    p:=Pos(' ',t);
    if p=0 then begin code:=t; val:='' end
    else begin code:=Copy(t,1,p-1); val:=Trim(Copy(t,p+1,MaxInt)) end;
    if (Length(code)<>3) then Exit;
    RmParse:=True;
  end;

{ replaces code and value of a line, keeps its remark in the same column }
procedure RmSetLine (li:integer; const code, val:string);
  var s, rem, left : string;
      p, col, i : integer;
  begin
    s:=FL[li];
    i:=1;
    while (i<=Length(s)) and (s[i] in [' ',#9]) do inc(i);
    if (i<=Length(s)) and (s[i]='#') then             { was commented: take the "#" away }
    begin
      Delete(s,i,1);
      while (i<=Length(s)) and (s[i]=' ') do Delete(s,i,1);
    end;
    p:=Pos('#',s);
    if p>0 then begin rem:=Copy(s,p,MaxInt); col:=p end else begin rem:=''; col:=0 end;
    left:=code;
    if val<>'' then left:=left+' '+val;
    if rem<>'' then
    begin
      if Length(left)+1<col then left:=left+StringOfChar(' ',col-1-Length(left)) else left:=left+'   ';
      left:=left+rem;
    end;
    FL[li]:=left;
    Dirty:=True;
  end;

procedure RmComment (li:integer);
  begin
    if Copy(TrimLeft(FL[li]),1,1)<>'#' then begin FL[li]:='# '+FL[li]; Dirty:=True end;
  end;

{ end of part n: index of its "***" line, or FL.Count }
function RmPartEnd (n:integer) : integer;
  var i, k : integer;
  begin
    k:=1;
    for i:=0 to FL.Count-1 do
      if Copy(Trim(FL[i]),1,3)='***' then
      begin
        if k=n then begin RmPartEnd:=i; Exit end;
        inc(k);
      end;
    RmPartEnd:=FL.Count;
  end;

procedure RmEnsureParts;
  var i, n : integer;
  begin
    n:=0;
    for i:=0 to FL.Count-1 do if Copy(Trim(FL[i]),1,3)='***' then inc(n);
    while n<2 do begin FL.Add('***'); inc(n); Dirty:=True end;
  end;

{ ================================================================ the list }

type
  TItem = record
    kind : integer;          { 0 = heading, 1 = setting, 2 = line of part 1/2 (randmax) }
    e : integer;             { catalogue entry, -1 = none }
    li : integer;            { line in the file, -1 = not there }
    sect, key : string;
    head : UnicodeString;
    part : integer;          { randmax part 1/2 for kind 2 }
  end;

var
  Items : array of TItem;
  NI : integer;
  SecFilter : string;

procedure AddItem (kind, e, li:integer; const sect, key:string; const head:UnicodeString; part:integer);
  begin
    if NI>=Length(Items) then SetLength(Items,NI*2+32);
    Items[NI].kind:=kind; Items[NI].e:=e; Items[NI].li:=li;
    Items[NI].sect:=sect; Items[NI].key:=key; Items[NI].head:=head; Items[NI].part:=part;
    inc(NI);
  end;

function SectTitle (const sect:string) : UnicodeString;
  var i : integer;
      k, v : string;
  begin
    SectTitle:='['+UTF8Decode(sect)+']';
    for i:=0 to FL.Count-1 do
      if SameText(IniSectOf(i),sect) and IniIsKey(i,k,v) and SameText(k,'Title') then
      begin
        SectTitle:='['+UTF8Decode(sect)+']  '+U(v);
        Exit;
      end;
  end;

procedure BuildIni;
  var i, j, li : integer;
      k, v, s : string;
      used : array of boolean;
      lastG : UnicodeString;
      sects : TStringList;
      any : boolean;
  begin
    SetLength(used,FL.Count);
    for i:=0 to FL.Count-1 do used[i]:=False;
    lastG:=#0;
    { 1. entries with a fixed section, in the order of the catalogue }
    for j:=0 to High(Cat) do
    begin
      if Pos('*',Cat[j].sect)>0 then Continue;
      if (SecFilter<>'') and not SameText(Cat[j].sect,SecFilter) then Continue;
      if L2(Cat[j].groupDe,Cat[j].groupEn)<>lastG then
      begin
        lastG:=L2(Cat[j].groupDe,Cat[j].groupEn);
        if lastG='' then AddItem(0,-1,-1,'','','['+UTF8Decode(Cat[j].sect)+']',0)
        else AddItem(0,-1,-1,'','',lastG,0);
      end;
      any:=False;
      for i:=0 to FL.Count-1 do
        if IniIsKey(i,k,v) and Match(Cat[j].key,k) and SameText(IniSectOf(i),Cat[j].sect) and not used[i] then
        begin
          used[i]:=True; any:=True;
          AddItem(1,j,i,Cat[j].sect,k,'',0);
        end;
      if not any and (Pos('*',Cat[j].key)=0) then AddItem(1,j,-1,Cat[j].sect,Cat[j].key,'',0);
    end;
    { 2. sections like [Game1], [Game2]: each with its own heading }
    sects:=TStringList.Create;
    try
      for i:=0 to FL.Count-1 do
      begin
        s:=Trim(FL[i]);
        if (s<>'') and (s[1]='[') and (Pos(']',s)>0) then
        begin
          s:=Copy(s,2,Pos(']',s)-2);
          if (SecFilter<>'') and not SameText(s,SecFilter) then Continue;
          for j:=0 to High(Cat) do
            if (Pos('*',Cat[j].sect)>0) and Match(Cat[j].sect,s) then begin sects.Add(s); Break end;
        end;
      end;
      for li:=0 to sects.Count-1 do
      begin
        AddItem(0,-1,-1,'','',SectTitle(sects[li]),0);
        for j:=0 to High(Cat) do
        begin
          if (Pos('*',Cat[j].sect)=0) or not Match(Cat[j].sect,sects[li]) then Continue;
          any:=False;
          for i:=0 to FL.Count-1 do
            if IniIsKey(i,k,v) and Match(Cat[j].key,k) and SameText(IniSectOf(i),sects[li]) and not used[i] then
            begin
              used[i]:=True; any:=True;
              AddItem(1,j,i,sects[li],k,'',0);
            end;
          if not any and (Pos('*',Cat[j].key)=0) then AddItem(1,j,-1,sects[li],Cat[j].key,'',0);
        end;
      end;
    finally
      sects.Free;
    end;
    { 3. what the catalogue does not know }
    any:=False;
    for i:=0 to FL.Count-1 do
      if not used[i] and IniIsKey(i,k,v) and ((SecFilter='') or SameText(IniSectOf(i),SecFilter)) then
      begin
        if not any then AddItem(0,-1,-1,'','',TU('Weitere Einträge (ohne Beschreibung)','Other entries (no description)'),0);
        any:=True;
        AddItem(1,FindEntry(IniSectOf(i),k),i,IniSectOf(i),k,'',0);
      end;
  end;

procedure BuildRandmax;
  var i, j, p, last, ep1, ep2 : integer;
      code, val : string;
      com : boolean;
      lastG : UnicodeString;
      used : array of boolean;
      any : boolean;
  begin
    SetLength(used,FL.Count);
    for i:=0 to FL.Count-1 do used[i]:=False;
    lastG:=#0;
    ep1:=-1; ep2:=-1;
    for j:=0 to High(Cat) do
      if SameText(Cat[j].key,'part1') then ep1:=j
      else if SameText(Cat[j].key,'part2') then ep2:=j;
    for j:=0 to High(Cat) do
    begin
      if L2(Cat[j].groupDe,Cat[j].groupEn)<>lastG then
      begin
        lastG:=L2(Cat[j].groupDe,Cat[j].groupEn);
        AddItem(0,-1,-1,'','',lastG,0);
      end;
      if (j=ep1) or (j=ep2) then
      begin
        if j=ep1 then p:=1 else p:=2;
        { a line with the description, then each line of the part }
        AddItem(1,j,-1,'',Cat[j].key,'',p);
        for i:=0 to FL.Count-1 do
          if (RmPart(i)=p) and (Trim(FL[i])<>'') and (Trim(FL[i])[1]<>'#') and (Copy(Trim(FL[i]),1,3)<>'***') then
            AddItem(2,j,i,'','','',p);
        Continue;
      end;
      { part 3: the last active line counts }
      last:=-1;
      for i:=0 to FL.Count-1 do
        if (RmPart(i)=3) and RmParse(i,code,val,com) and not com and SameText(code,Cat[j].key) then
        begin
          if last>=0 then used[last]:=True;
          last:=i;
        end;
      if last>=0 then used[last]:=True;
      AddItem(1,j,last,'',Cat[j].key,'',3);
    end;
    any:=False;
    for i:=0 to FL.Count-1 do
      if (RmPart(i)=3) and not used[i] and RmParse(i,code,val,com) and not com then
      begin
        if not any then AddItem(0,-1,-1,'','',TU('Weitere Einträge (ohne Beschreibung)','Other entries (no description)'),0);
        any:=True;
        AddItem(1,-1,i,'',code,'',3);
      end;
  end;

procedure BuildItems;
  begin
    NI:=0;
    if CatFormat='randmax' then BuildRandmax else BuildIni;
  end;

{ ================================================================ values }

const
  ColorDe : array [0..15] of string = ('Schwarz','Blau','Grün','Türkis','Rot','Violett','Braun','Hellgrau',
    'Dunkelgrau','Hellblau','Hellgrün','Helltürkis','Hellrot','Hellviolett','Gelb','Weiß');
  ColorEn : array [0..15] of string = ('Black','Blue','Green','Cyan','Red','Magenta','Brown','LightGray',
    'DarkGray','LightBlue','LightGreen','LightCyan','LightRed','LightMagenta','Yellow','White');

function ColorName (n:integer) : UnicodeString;
  begin
    if (n<0) or (n>15) then ColorName:='?'
    else ColorName:=TU(ColorDe[n],ColorEn[n]);
  end;

{ the value as it stands in the file ('' if the line is not there) }
function RawValue (const it:TItem) : UnicodeString;
  var k, v, code : string;
      com : boolean;
  begin
    RawValue:='';
    if it.li<0 then Exit;
    if it.kind=2 then begin RawValue:=U(FL[it.li]); Exit end;
    if CatFormat='randmax' then
    begin
      if RmParse(it.li,code,v,com) then RawValue:=U(v);
    end
    else if IniIsKey(it.li,k,v) then RawValue:=U(v);
  end;

function TypOf (const it:TItem) : string;
  begin
    if it.e<0 then TypOf:='text' else TypOf:=Cat[it.e].typ;
  end;

{ the value for the list }
function ShowValue (const it:TItem; out at:word) : UnicodeString;
  var v : UnicodeString;
      n : integer;
  begin
    at:=cWhite;
    if it.kind=2 then begin ShowValue:=RawValue(it); at:=cLightGreen; Exit end;
    if (CatFormat='randmax') and ((it.part=1) or (it.part=2)) and (it.kind=1) then
    begin
      ShowValue:=TU('(Zeilen darunter)','(lines below)'); at:=cDarkGray; Exit;
    end;
    if TypOf(it)='secret' then begin ShowValue:=WideChar($2022)+WideChar($2022)+WideChar($2022); at:=cDarkGray; Exit end;
    if it.li<0 then
    begin
      at:=cDarkGray;
      if (it.e>=0) and (Cat[it.e].def='') then ShowValue:=TU('(leer)','(empty)')
      else if it.e>=0 then ShowValue:=TU('Vorgabe: ','default: ')+Cat[it.e].def
      else ShowValue:='';
      Exit;
    end;
    v:=RawValue(it);
    if CatFormat='randmax' then
    begin
      if v='' then v:=TU('an','on')
      else if SameText(v,'no') then v:=TU('aus (no)','off (no)');
    end
    else if TypOf(it)='color' then
    begin
      n:=StrToIntDef(UTF8Encode(v),-1);
      if (n>=0) and (n<=15) then v:=v+'  '+ColorName(n);
    end;
    ShowValue:=v;
  end;

{ ================================================================ screen }

const
  atNorm  = cLightGray;
  atHead  = cYellow;
  atSel   = cBlack + 16*cLightCyan;
  atBar   = cBlack + 16*cLightGray;
  atHelpT = cWhite;
  atBox   = cWhite + 16*cBlue;

var
  Sel, First : integer;
  Msg : UnicodeString;
  FTitle : UnicodeString;
  ListW, ListH, HelpX, HelpY, HelpW, HelpH : integer;

procedure Geometry;
  begin
    if ScrW>=100 then
    begin
      ListW:=ScrW*48 div 100;
      ListH:=ScrH-2;
      HelpX:=ListW+1; HelpY:=1; HelpW:=ScrW-ListW-2; HelpH:=ScrH-2;
    end
    else begin
      ListW:=ScrW;
      HelpH:=(ScrH-2)*2 div 5;
      ListH:=ScrH-2-HelpH-1;
      HelpX:=1; HelpY:=1+ListH+1; HelpW:=ScrW-2;
    end;
  end;

{ wraps text into lines of width w }
procedure WrapText (const s:UnicodeString; w:integer; out res:TStringArray);
  var paras : TStringArray;
      i, p, q, last : integer;
      t : UnicodeString;
      n : integer;
      tmp : string;
  begin
    SetLength(res,0);
    n:=0;
    tmp:=UTF8Encode(s);
    paras:=tmp.Split([#10]);
    for i:=0 to High(paras) do
    begin
      t:=UTF8Decode(paras[i]);
      if t='' then begin SetLength(res,n+1); res[n]:=''; inc(n); Continue end;
      p:=1;
      while p<=Length(t) do
      begin
        if Length(t)-p+1<=w then q:=Length(t)
        else begin
          last:=0;
          for q:=p to p+w do if (q<=Length(t)) and (t[q]=' ') then last:=q;
          if last<=p then q:=p+w-1 else q:=last-1;
        end;
        SetLength(res,n+1); res[n]:=UTF8Encode(Copy(t,p,q-p+1)); inc(n);
        p:=q+1;
        while (p<=Length(t)) and (t[p]=' ') do inc(p);
      end;
    end;
  end;

function TypeText (e:integer) : UnicodeString;
  var t : string;
      i : integer;
      s : UnicodeString;
  begin
    if e<0 then begin TypeText:=TU('Text','text'); Exit end;
    t:=Cat[e].typ;
    if t='onoff' then s:=TU('On / Off (Ein / Aus)','On / Off')
    else if t='yesno' then s:=TU('1 = ja, 0 = nein','1 = yes, 0 = no')
    else if (t='int') or (t='flagint') then
    begin
      s:=TU('Zahl','number');
      if Cat[e].imin<>-MaxInt then s:=s+' '+UTF8Decode(IntToStr(Cat[e].imin))+WideChar($2013)+UTF8Decode(IntToStr(Cat[e].imax));
      if t='flagint' then s:=s+TU(' (oder ohne Zahl)',' (or without a number)');
    end
    else if t='choice' then
    begin
      s:='';
      for i:=0 to High(Cat[e].choices) do
      begin
        if i>0 then s:=s+' | ';
        s:=s+UTF8Decode(Cat[e].choices[i]);
      end;
    end
    else if t='color' then s:=TU('Farbe 0–15','colour 0–15')
    else if t='days7' then s:=TU('7 Zeichen So–Sa, _ = kein Hostlauf','7 characters Sun–Sat, _ = no host')
    else if t='time' then s:=TU('Uhrzeit hh:mm','time hh:mm')
    else if t='path' then s:=TU('Datei oder Ordner','file or folder')
    else if t='flag' then s:=TU('Schalter (an / aus / Vorgabe)','switch (on / off / default)')
    else if t='flagtext' then s:=TU('Schalter mit Text','switch with text')
    else if t='lines' then s:=TU('Textzeilen','lines of text')
    else if t='secret' then s:=TU('geheim – wird hier nicht gezeigt','secret – not shown here')
    else if t='readonly' then s:=TU('setzt das Programm selbst','set by the program itself')
    else s:=TU('Text','text');
    TypeText:=s;
  end;

{ the help of an item as lines with colours }
procedure HelpLines (const it:TItem; w:integer; var lines:TStringArray; var ats:array of word; out n:integer);
  var r : TStringArray;
      i : integer;
      e : integer;
      t : UnicodeString;

  procedure Add (const s:UnicodeString; at:word);
    begin
      if n>High(ats) then Exit;
      SetLength(lines,n+1);
      lines[n]:=UTF8Encode(s);
      ats[n]:=at;
      inc(n);
    end;

  procedure AddWrapped (const s:UnicodeString; at:word);
    var j : integer;
    begin
      WrapText(s,w,r);
      for j:=0 to High(r) do Add(UTF8Decode(r[j]),at);
    end;

  begin
    n:=0;
    SetLength(lines,0);
    e:=it.e;
    if it.kind=2 then
    begin
      if it.part=1 then t:=TU('Zeile in Teil 1 (geschützter Friendly Code)','line of part 1 (protected friendly code)')
      else t:=TU('Planetenzeile in Teil 2','planet line of part 2');
      Add(t,atHelpT);
      Add('',atNorm);
      AddWrapped(TU('Enter ändert die Zeile, Einfg fügt eine neue darunter ein, Entf löscht sie. '+
                    'Die Erklärung steht beim Eintrag über diesen Zeilen.',
                    'Enter changes the line, Ins adds a new one below, Del deletes it. '+
                    'The explanation is at the entry above these lines.'),cDarkGray);
      if e>=0 then
      begin
        Add('',atNorm);
        AddWrapped(L2(Cat[e].helpDe,Cat[e].helpEn),atNorm);
      end;
      Exit;
    end;
    if it.sect<>'' then t:=UTF8Decode(it.key)+'   ['+UTF8Decode(it.sect)+']' else t:=UTF8Decode(it.key);
    Add(t,atHelpT);
    if e<0 then
    begin
      Add('',atNorm);
      AddWrapped(TU('Zu diesem Eintrag gibt es keine Beschreibung. Er wird so gelassen, wie er ist, '+
                    'kann aber als Text geändert werden.',
                    'There is no description for this entry. It is kept as it is, '+
                    'but can be changed as text.'),atNorm);
      Exit;
    end;
    if L2(Cat[e].shortDe,Cat[e].shortEn)<>'' then AddWrapped(L2(Cat[e].shortDe,Cat[e].shortEn),cLightCyan);
    Add('',atNorm);
    AddWrapped(TU('Art: ','Kind: ')+TypeText(e),cDarkGray);
    if Cat[e].def<>'' then AddWrapped(TU('Vorgabe: ','Default: ')+Cat[e].def,cDarkGray);
    if (it.li<0) and (Cat[e].typ<>'lines') then AddWrapped(TU('Steht nicht in der Datei – es gilt die Vorgabe.',
                                                               'Not in the file – the default applies.'),cDarkGray);
    Add('',atNorm);
    t:=L2(Cat[e].helpDe,Cat[e].helpEn);
    if t<>'' then AddWrapped(t,atNorm);
    t:=L2(Cat[e].effDe,Cat[e].effEn);
    if t<>'' then
    begin
      Add('',atNorm);
      Add(TU('Was sich ändert:','What changes:'),cYellow);
      AddWrapped(t,atNorm);
    end;
    if Cat[e].example<>'' then
    begin
      Add('',atNorm);
      Add(TU('Beispiel:','Example:'),cYellow);
      WrapText(Cat[e].example,w-2,r);
      for i:=0 to High(r) do Add('  '+UTF8Decode(r[i]),cLightGreen);
    end;
  end;

procedure DrawScreen;
  var i, y, kw : integer;
      it : TItem;
      s, v : UnicodeString;
      at, va : word;
      hl : TStringArray;
      hat : array [0..499] of word;
      hn : integer;
      bar : UnicodeString;
  begin
    Geometry;
    ConClear(atNorm);
    ConFill(0,0,ScrW,' ',atBar);
    s:=' '+FTitle;
    if Dirty then s:=s+TU('   * geändert','   * changed');
    ConPut(0,0,CutW(s,ScrW-1),atBar);
    { the list }
    if Sel<First then First:=Sel;
    if Sel>=First+ListH then First:=Sel-ListH+1;
    if First<0 then First:=0;
    { the column of the names: as wide as the longest name, at most 26 }
    kw:=4;
    for i:=0 to NI-1 do
      if (Items[i].kind=1) and (Length(Items[i].key)+1>kw) then kw:=Length(Items[i].key)+1;
    if kw>ListW div 2 - 2 then kw:=ListW div 2 - 2;
    if kw>26 then kw:=26;
    for i:=0 to ListH-1 do
    begin
      if First+i>=NI then Break;
      y:=1+i;
      it:=Items[First+i];
      if it.kind=0 then
      begin
        ConPut(1,y,CutW(it.head,ListW-2),atHead);
        if Length(it.head)+3<ListW then ConFill(Length(it.head)+2,y,ListW-Length(it.head)-3,WideChar($2500),cBrown);
        Continue;
      end;
      if it.kind=2 then
      begin
        v:=ShowValue(it,va);
        s:='    '+v;
        ConPut(0,y,CutW(s,ListW),va);
      end
      else begin
        v:=ShowValue(it,va);
        s:='  '+PadW(CutW(UTF8Decode(it.key),kw),kw)+' ';
        ConPut(0,y,s,atNorm);
        ConPut(Length(s),y,CutW(v,ListW-Length(s)),va);
        { the short text behind the value, when there is room }
        if (it.e>=0) and (Length(s)+Length(v)+4<ListW) and (L2(Cat[it.e].shortDe,Cat[it.e].shortEn)<>'') then
          ConPut(Length(s)+Length(v)+3,y,CutW(L2(Cat[it.e].shortDe,Cat[it.e].shortEn),ListW-Length(s)-Length(v)-4),cDarkGray);
      end;
      if First+i=Sel then ConAttr(0,y,ListW,atSel);
    end;
    { scroll mark }
    if NI>ListH then
    begin
      y:=1+(Sel*(ListH-1)) div (NI-1);
      ConPut(ListW-1,y,WideChar($2588),cDarkGray);
    end;
    { frame between list and help }
    if HelpY=1 then for y:=1 to ScrH-2 do ConPut(ListW,y,WideChar($2502),cDarkGray)
    else ConFill(0,HelpY-1,ScrW,WideChar($2500),cDarkGray);
    { the help }
    if (Sel>=0) and (Sel<NI) and (Items[Sel].kind<>0) then
    begin
      HelpLines(Items[Sel],HelpW,hl,hat,hn);
      for i:=0 to hn-1 do
      begin
        if i>=HelpH then Break;
        if (i=HelpH-1) and (hn>HelpH) then
        begin
          ConPut(HelpX,HelpY+i,TU('… mehr mit F1','… more with F1'),cDarkGray);
          Break;
        end;
        ConPut(HelpX,HelpY+i,UTF8Decode(hl[i]),hat[i]);
      end;
    end;
    { bottom line }
    ConFill(0,ScrH-1,ScrW,' ',atBar);
    if Msg<>'' then bar:=' '+Msg
    else if (Sel<NI) and (Items[Sel].kind=2) then
      bar:=TU(' ↑↓ wählen'+FontKeysDe+'Enter ändern  Einfg neu  Entf löschen  F1 Hilfe  S speichern  Esc fertig',
              ' ↑↓ choose'+FontKeysEn+'Enter change  Ins new  Del delete  F1 help  S save  Esc done')
    else
      bar:=TU(' ↑↓ wählen'+FontKeysDe+'Enter ändern  Entf Vorgabe  F1 Hilfe  S speichern  Esc fertig  F2 Datei  X Editor',
              ' ↑↓ choose'+FontKeysEn+'Enter change  Del default  F1 help  S save  Esc done  F2 file  X editor');
    ConPut(0,ScrH-1,CutW(bar,ScrW),atBar);
    ConFlush;
  end;

{ a long text on the whole screen (F1, F2) }
procedure ShowLong (const title:UnicodeString; const lines:TStringArray; const ats:array of word; n:integer);
  var top, i : integer;
      k : TKey;
  begin
    top:=0;
    repeat
      ConClear(atNorm);
      ConFill(0,0,ScrW,' ',atBar);
      ConPut(1,0,CutW(title,ScrW-2),atBar);
      for i:=0 to ScrH-3 do
        if top+i<n then ConPut(2,1+i,UTF8Decode(lines[top+i]),ats[top+i]);
      ConFill(0,ScrH-1,ScrW,' ',atBar);
      ConPut(0,ScrH-1,TU(' ↑↓ Bild↑↓ blättern   Esc zurück',' ↑↓ PgUp/PgDn scroll   Esc back'),atBar);
      ConFlush;
      k:=ConKey;
      if (not k.ctrl and ((k.ch='+') or (k.ch='-'))) then begin ConZoom(Ord(k.ch='+')*2-1); Continue end;
      if k.resized then Continue;
      if k.wheel<>0 then inc(top,3*k.wheel);
      case k.vk of
        vkUp: dec(top);
        vkDown: inc(top);
        vkPgUp: dec(top,ScrH-3);
        vkPgDn, vkSpace: inc(top,ScrH-3);
        vkHome: top:=0;
        vkEnd: top:=n;
        vkEsc, vkF1, vkF2, vkEnter: Exit;
      end;
      if (k.ch='q') or (k.ch='Q') then Exit;
      if top>n-(ScrH-2) then top:=n-(ScrH-2);
      if top<0 then top:=0;
    until False;
  end;

procedure FullHelp;
  var hl : TStringArray;
      hat : array [0..1999] of word;
      hn : integer;
  begin
    if (Sel>=NI) or (Items[Sel].kind=0) then Exit;
    HelpLines(Items[Sel],ScrW-4,hl,hat,hn);
    ShowLong(FTitle,hl,hat,hn);
  end;

procedure AboutFile;
  var r : TStringArray;
      hl : TStringArray;
      hat : array [0..1999] of word;
      hn, i : integer;
      t : UnicodeString;
  begin
    hn:=0;
    SetLength(hl,0);
    t:=L2(IntroDe,IntroEn);
    if t='' then t:=TU('Zu dieser Datei gibt es keine Beschreibung.','There is no description for this file.');
    t:=t+#10#10+TU('Datei: ','File: ')+UTF8Decode(FName);
    t:=t+#10+TU('Gespeichert wird nur, was geändert wurde: der Wert in seiner eigenen Zeile. '+
                'Bemerkungen und Reihenfolge bleiben. Vor dem ersten Speichern legt der Editor eine Kopie '+
                'der alten Datei als ',
                'Only what was changed is saved: the value in its own line. Remarks and order stay. '+
                'Before the first save the editor keeps a copy of the old file as ')+
             UTF8Decode(ExtractFileName(FName))+'.suite-bak '+TU('an.','.');
    WrapText(t,ScrW-4,r);
    for i:=0 to High(r) do
    begin
      if hn>High(hat) then Break;
      SetLength(hl,hn+1); hl[hn]:=r[i]; hat[hn]:=atNorm; inc(hn);
    end;
    ShowLong(L2(CatTitleDe,CatTitleEn),hl,hat,hn);
  end;

{ ---------------------------------------------------------------- input }

{ a box in the middle with one line of input; returns False on Esc }
function InputBox (const title, hint:UnicodeString; var s:UnicodeString) : boolean;
  var k : TKey;
      bw, bx, by, cur, off, fw : integer;
  begin
    cur:=Length(s);
    off:=0;
    repeat
      DrawScreen;
      bw:=ScrW-8; if bw>90 then bw:=90;
      bx:=(ScrW-bw) div 2; by:=ScrH div 2-3;
      ConFill(bx,by,bw,' ',atBox);
      ConFill(bx,by+1,bw,' ',atBox);
      ConFill(bx,by+2,bw,' ',atBox);
      ConFill(bx,by+3,bw,' ',atBox);
      ConFill(bx,by+4,bw,' ',atBox);
      ConPut(bx+2,by,CutW(title,bw-4),cYellow+16*cBlue);
      fw:=bw-4;
      if cur<off then off:=cur;
      if cur>off+fw-1 then off:=cur-fw+1;
      ConFill(bx+2,by+2,fw,' ',cBlack+16*cLightGray);
      ConPut(bx+2,by+2,Copy(s,off+1,fw),cBlack+16*cLightGray);
      ConPut(bx+2,by+4,CutW(hint,bw-4),cLightGray+16*cBlue);
      ConFlush;
      ConCursor(bx+2+cur-off,by+2,True);
      k:=ConKey;
      if k.resized then Continue;
      case k.vk of
        vkEsc: begin ConCursor(0,0,False); InputBox:=False; Exit end;
        vkEnter: begin ConCursor(0,0,False); InputBox:=True; Exit end;
        vkLeft: if cur>0 then dec(cur);
        vkRight: if cur<Length(s) then inc(cur);
        vkHome: cur:=0;
        vkEnd: cur:=Length(s);
        vkBack: if cur>0 then begin Delete(s,cur,1); dec(cur) end;
        vkDel: if cur<Length(s) then Delete(s,cur+1,1);
      else
        if (k.ch>=' ') and not k.ctrl then begin Insert(k.ch,s,cur+1); inc(cur) end;
      end;
    until False;
  end;

{ a list to choose from; returns the index or -1 }
function PickBox (const title:UnicodeString; const opts:array of UnicodeString; cur:integer; colours:boolean) : integer;
  var k : TKey;
      bw, bh, bx, by, i, n, top : integer;
      at : word;
  begin
    n:=Length(opts);
    if (cur<0) or (cur>=n) then cur:=0;
    top:=0;
    repeat
      DrawScreen;
      bw:=Length(title)+6;
      for i:=0 to n-1 do if Length(opts[i])+8>bw then bw:=Length(opts[i])+8;
      if bw>ScrW-4 then bw:=ScrW-4;
      bh:=n+3; if bh>ScrH-4 then bh:=ScrH-4;
      bx:=(ScrW-bw) div 2; by:=(ScrH-bh) div 2;
      if cur<top then top:=cur;
      if cur>=top+bh-3 then top:=cur-(bh-3)+1;
      for i:=0 to bh-1 do ConFill(bx,by+i,bw,' ',atBox);
      ConPut(bx+2,by,CutW(title,bw-4),cYellow+16*cBlue);
      for i:=0 to bh-4 do
      begin
        if top+i>=n then Break;
        if top+i=cur then at:=atSel else at:=atBox;
        ConFill(bx+1,by+2+i,bw-2,' ',at);
        if colours then
        begin
          ConPut(bx+2,by+2+i,WideChar($2588)+WideChar($2588),(top+i) and 15 + 16*cBlue);
          ConPut(bx+5,by+2+i,CutW(opts[top+i],bw-7),at);
        end
        else ConPut(bx+2,by+2+i,CutW(opts[top+i],bw-4),at);
      end;
      ConFlush;
      k:=ConKey;
      if k.resized then Continue;
      if k.wheel<0 then k.vk:=vkUp else if k.wheel>0 then k.vk:=vkDown;
      case k.vk of
        vkUp: if cur>0 then dec(cur);
        vkDown: if cur<n-1 then inc(cur);
        vkHome: cur:=0;
        vkEnd: cur:=n-1;
        vkPgUp: begin dec(cur,bh-3); if cur<0 then cur:=0 end;
        vkPgDn: begin inc(cur,bh-3); if cur>n-1 then cur:=n-1 end;
        vkEnter: begin PickBox:=cur; Exit end;
        vkEsc: begin PickBox:=-1; Exit end;
      end;
    until False;
  end;

function YesNo (const q:UnicodeString) : integer;      { 1 yes, 0 no, -1 Esc }
  var opts : array [0..2] of UnicodeString;
  begin
    opts[0]:=TU('Ja','Yes'); opts[1]:=TU('Nein','No'); opts[2]:=TU('Abbrechen','Cancel');
    case PickBox(q,opts,0,False) of
      0: YesNo:=1;
      1: YesNo:=0;
    else YesNo:=-1;
    end;
  end;

function Valid (e:integer; const v:UnicodeString; out why:UnicodeString) : boolean;
  var n, i : integer;
      s : string;
  begin
    Valid:=True; why:='';
    if e<0 then Exit;
    s:=UTF8Encode(Trim(v));
    if (Cat[e].typ='int') or ((Cat[e].typ='flagint') and (s<>'')) then
    begin
      if (Cat[e].typ='flagint') and SameText(s,'no') then Exit;
      if not TryStrToInt(s,n) or (n<Cat[e].imin) or (n>Cat[e].imax) then
      begin
        Valid:=False;
        if Cat[e].imin<>-MaxInt then
          why:=UTF8Decode(Format(T('Bitte eine Zahl von %d bis %d.','Please a number from %d to %d.'),[Cat[e].imin,Cat[e].imax]))
        else why:=TU('Bitte eine Zahl.','Please a number.');
      end;
    end
    else if Cat[e].typ='time' then
    begin
      if (s<>'') and not ((Length(s)=5) and (s[3]=':') and (StrToIntDef(Copy(s,1,2),99)<24) and (StrToIntDef(Copy(s,4,2),99)<60)) then
      begin Valid:=False; why:=TU('Bitte als hh:mm, z. B. 03:45.','Please as hh:mm, e.g. 03:45.') end;
    end
    else if Cat[e].typ='days7' then
    begin
      if s<>'' then
      begin
        if Length(s)<>7 then Valid:=False
        else for i:=1 to 7 do if not (s[i] in ['A'..'Z','a'..'z','_']) then Valid:=False;
        if not Valid then why:=TU('Genau 7 Zeichen für So bis Sa, "_" = kein Hostlauf (z. B. _M_W_F_).',
                                  'Exactly 7 characters for Sun to Sat, "_" = no host (e.g. _M_W_F_).');
      end;
    end;
  end;

{ the new value of an ini setting }
procedure SetIniValue (var it:TItem; const v:UnicodeString);
  begin
    if it.li>=0 then IniSetLine(it.li,v)
    else it.li:=IniAdd(it.sect,it.key,v);
  end;

procedure EditIni;
  var it : TItem;
      e, i, c : integer;
      v, why, old : UnicodeString;
      opts : array of UnicodeString;
      typ : string;
  begin
    it:=Items[Sel];
    e:=it.e; typ:=TypOf(it);
    if (typ='secret') or (typ='readonly') then
    begin
      Msg:=TU('Diesen Wert setzt das Programm selbst – hier nicht änderbar.','The program sets this value itself – not changed here.');
      Exit;
    end;
    old:=RawValue(it);
    if (old='') and (it.li<0) and (e>=0) then old:=Cat[e].def;
    if typ='onoff' then
    begin
      { VPA64 counts Yes/On/True as on, anything else as off; the new
        value keeps the style of the old one (Yes/No or On/Off) }
      if SameText(old,'Yes') then v:='No'
      else if SameText(old,'No') then v:='Yes'
      else if SameText(old,'True') then v:='False'
      else if SameText(old,'False') then v:='True'
      else if SameText(old,'On') then v:='Off'
      else v:='On';
      SetIniValue(Items[Sel],v);
    end
    else if typ='yesno' then
    begin
      if Trim(old)='1' then v:='0' else v:='1';
      SetIniValue(Items[Sel],v);
    end
    else if typ='choice' then
    begin
      SetLength(opts,Length(Cat[e].choices));
      c:=0;
      for i:=0 to High(opts) do
      begin
        opts[i]:=UTF8Decode(Cat[e].choices[i]);
        if SameText(opts[i],old) then c:=i;
      end;
      c:=PickBox(UTF8Decode(it.key),opts,c,False);
      if c>=0 then SetIniValue(Items[Sel],opts[c]);
    end
    else if typ='color' then
    begin
      SetLength(opts,16);
      for i:=0 to 15 do opts[i]:=UTF8Decode(IntToStr(i))+'  '+ColorName(i);
      c:=PickBox(UTF8Decode(it.key),opts,StrToIntDef(UTF8Encode(old),0),True);
      if c>=0 then SetIniValue(Items[Sel],UTF8Decode(IntToStr(c)));
    end
    else begin
      v:=old;
      repeat
        if not InputBox(TU('Neuer Wert für ','New value for ')+UTF8Decode(it.key),
                        TypeText(e)+TU('   Enter = übernehmen, Esc = abbrechen','   Enter = take it, Esc = cancel'),v) then Exit;
        if Valid(e,v,why) then Break;
        Msg:=why;
      until False;
      Msg:='';
      SetIniValue(Items[Sel],Trim(v));
    end;
  end;

procedure EditRandmax;
  var it : TItem;
      e, c, li, i : integer;
      opts : array of UnicodeString;
      v, why : UnicodeString;
      code, val, typ : string;
      com : boolean;
      last : integer;
      val2 : string;
  begin
    it:=Items[Sel];
    e:=it.e;
    if it.kind=2 then
    begin
      v:=U(FL[it.li]);
      if InputBox(TU('Zeile ändern','Change the line'),TU('Enter = übernehmen, Esc = abbrechen','Enter = take it, Esc = cancel'),v) then
      begin
        FL[it.li]:=Enc(v); Dirty:=True;
      end;
      Exit;
    end;
    if (it.part=1) or (it.part=2) then
    begin
      { the description line of part 1/2: a new line at the end of the part }
      v:='';
      if InputBox(TU('Neue Zeile in Teil ','New line in part ')+UTF8Decode(IntToStr(it.part)),
                  TU('Enter = einfügen, Esc = abbrechen','Enter = insert, Esc = cancel'),v) and (Trim(v)<>'') then
      begin
        RmEnsureParts;
        FL.Insert(RmPartEnd(it.part),Enc(v)); Dirty:=True;
        BuildItems;
      end;
      Exit;
    end;
    if e<0 then typ:='flagtext' else typ:=Cat[e].typ;
    SetLength(opts,3);
    opts[0]:=TU('Vorgabe (Zeile auskommentieren)','default (comment the line out)');
    opts[1]:=TU('an (ohne Wert)','on (no value)');
    opts[2]:=TU('aus ("no")','off ("no")');
    if typ<>'flag' then
    begin
      SetLength(opts,4);
      opts[3]:=TU('Wert eingeben …','enter a value …');
    end;
    v:=RawValue(it);
    if it.li<0 then c:=0
    else if v='' then c:=1
    else if SameText(v,'no') then c:=2
    else c:=3;
    if c>High(opts) then c:=0;
    c:=PickBox(UTF8Decode(it.key),opts,c,False);
    if c<0 then Exit;
    if c=3 then
    begin
      repeat
        if not InputBox(TU('Wert für ','Value for ')+UTF8Decode(it.key),TypeText(e),v) then Exit;
        if Valid(e,v,why) then Break;
        Msg:=why;
      until False;
      Msg:='';
      val:=UTF8Encode(Trim(v));
    end
    else if c=2 then val:='no'
    else val:='';
    if c=0 then
    begin
      { every active line of this code becomes a remark }
      for i:=0 to FL.Count-1 do
        if (RmPart(i)=3) and RmParse(i,code,val,com) and not com and SameText(code,it.key) then RmComment(i);
      Items[Sel].li:=-1;
      Exit;
    end;
    li:=it.li;
    if li<0 then
    begin
      { a commented line of the code: take it back }
      last:=-1;
      for i:=0 to FL.Count-1 do
        if (RmPart(i)=3) and RmParse(i,code,val2,com) and com and SameText(code,it.key) then last:=i;
      li:=last;
    end;
    if li>=0 then RmSetLine(li,it.key,val)
    else begin
      RmEnsureParts;
      if val<>'' then FL.Add(it.key+' '+val) else FL.Add(it.key);
      Dirty:=True;
      li:=FL.Count-1;
    end;
    Items[Sel].li:=li;
  end;

{ ================================================================ main }

function EditSettings (const FileName, CatFile, SectionFilter, Title:string) : integer;
  var k : TKey;
      i, keep : integer;
      it : TItem;
      v : UnicodeString;
      code, val : string;
      com : boolean;

  procedure NextSel (d:integer);
    var j : integer;
    begin
      j:=Sel;
      repeat
        inc(j,d);
        if (j<0) or (j>=NI) then Exit;
      until Items[j].kind<>0;
      Sel:=j;
    end;

  procedure FixSel;
    begin
      if Sel>=NI then Sel:=NI-1;
      if Sel<0 then Sel:=0;
      if (NI>0) and (Items[Sel].kind=0) then
      begin
        NextSel(1);
        if Items[Sel].kind=0 then NextSel(-1);
      end;
    end;

  function AskSave : boolean;       { False = stay in the editor }
    begin
      AskSave:=True;
      if not Dirty then Exit;
      case YesNo(TU('Änderungen speichern?','Save the changes?')) of
        1: if not SaveFile then
           begin
             Msg:=TU('FEHLER: Datei kann nicht geschrieben werden.','ERROR: the file cannot be written.');
             AskSave:=False;
           end;
        0: ;
      else AskSave:=False;
      end;
    end;

  begin
    EditSettings:=-1;
    FName:=FileName;
    FL:=TStringList.Create;
    try
      LoadCatalogue(CatFile);
      LoadFile(FileName);
      if not FileExists(FileName) and (VpaTemplate(ExtractFileName(FileName))<>'') then
      begin                                          { 0.42 }
        FL.Text:=VpaTemplate(ExtractFileName(FileName));
        FileCrLf:=True;
        Dirty:=True;
      end;
      SecFilter:=SectionFilter;
      if not ConOpen then Exit;
      EditSettings:=0;
      FTitle:=UTF8Decode(Title);
      if FTitle='' then FTitle:=L2(CatTitleDe,CatTitleEn);
      FTitle:=FTitle+'  '+WideChar($2013)+'  '+UTF8Decode(FileName);
      BuildItems;
      Sel:=0; First:=0; Msg:='';
      if not FileExists(FileName) then Msg:=NewFileNote(ExtractFileName(FileName));   { 0.42 }
      FixSel;
      repeat
        DrawScreen;
        Msg:='';
        k:=ConKey;
        { 0.32: + and - make the text bigger or smaller }
        if (not k.ctrl and ((k.ch='+') or (k.ch='-'))) then begin ConZoom(Ord(k.ch='+')*2-1); Continue end;
        if k.resized then Continue;
        if k.wheel<>0 then begin NextSel(k.wheel); Continue end;
        case k.vk of
          vkUp: NextSel(-1);
          vkDown: NextSel(1);
          vkPgUp: begin for i:=1 to ListH-1 do NextSel(-1) end;
          vkPgDn: begin for i:=1 to ListH-1 do NextSel(1) end;
          vkHome: begin Sel:=0; FixSel end;
          vkEnd: begin Sel:=NI-1; FixSel end;
          vkF1: FullHelp;
          vkF2: AboutFile;
          vkEnter, vkSpace:
            if (NI>0) and (Items[Sel].kind<>0) then
            begin
              keep:=Sel;
              if CatFormat='randmax' then EditRandmax else EditIni;
              if CatFormat='randmax' then
              begin
                it:=Items[keep];
                BuildItems;
                Sel:=keep; FixSel;
              end;
            end;
          vkIns:
            if (CatFormat='randmax') and (NI>0) and ((Items[Sel].kind=2) or ((Items[Sel].part in [1,2]) and (Items[Sel].kind=1))) then
            begin
              v:='';
              if InputBox(TU('Neue Zeile','New line'),TU('Enter = einfügen, Esc = abbrechen','Enter = insert, Esc = cancel'),v) and (Trim(v)<>'') then
              begin
                RmEnsureParts;
                if Items[Sel].kind=2 then FL.Insert(Items[Sel].li+1,Enc(v))
                else FL.Insert(RmPartEnd(Items[Sel].part),Enc(v));
                Dirty:=True;
                keep:=Sel;
                BuildItems;
                Sel:=keep+1; FixSel;
              end;
            end;
          vkDel:
            if NI>0 then
            begin
              it:=Items[Sel];
              if it.kind=2 then
              begin
                if YesNo(TU('Zeile löschen?  ','Delete the line?  ')+U(FL[it.li]))=1 then
                begin
                  FL.Delete(it.li); Dirty:=True;
                  keep:=Sel; BuildItems; Sel:=keep; FixSel;
                end;
              end
              else if (it.kind=1) and (CatFormat='randmax') and (it.part=3) and (it.li>=0) then
              begin
                { randmax: the code goes back to its default - its lines become remarks }
                for i:=0 to FL.Count-1 do
                  if (RmPart(i)=3) and RmParse(i,code,val,com) and not com and SameText(code,it.key) then RmComment(i);
                keep:=Sel; BuildItems; Sel:=keep; FixSel;
                Msg:=TU('Auf die Vorgabe gesetzt.','Set to the default.');
              end
              else if (it.kind=1) and (CatFormat<>'randmax') and (it.e>=0) and (it.li>=0) and
                      not ((Cat[it.e].typ='secret') or (Cat[it.e].typ='readonly')) then
              begin
                IniSetLine(it.li,Cat[it.e].def);
                Msg:=TU('Auf die Vorgabe gesetzt.','Set to the default.');
              end;
            end;
          vkEsc:
            if AskSave then Break;
        else
          case k.ch of
            's','S':
              if Dirty then
              begin
                if SaveFile then Msg:=TU('Gespeichert.','Saved.')
                else Msg:=TU('FEHLER: Datei kann nicht geschrieben werden.','ERROR: the file cannot be written.');
              end
              else Msg:=TU('Nichts geändert.','Nothing changed.');
            'x','X':
              if AskSave then begin EditSettings:=1; Break end;
            'q','Q':
              if AskSave then Break;
            '?': FullHelp;
          end;
        end;
      until False;
    finally
      ConClose;
      FL.Free;
    end;
  end;

end.
