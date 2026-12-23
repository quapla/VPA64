# 4.1.73 (a3): PHost UTIL.DAT records 1/2/14/15/31/33/38/43/47/48/51/53/58/59,
# Ufos 101+ (SKOREn.DAT, also unpacked from the RST), experience points and level names,
# the wormhole explanation (Ctrl-F1), PHost score tables (U on the score screen).
#
# New unit port/files/utilext.pas (UtilExt). Record layouts, the SKORE layout and the
# experience rules are derived from PCC2ng (C) Stefan Reuther & contributors
# (PCC II License Terms, LICENSE-PCC2.txt). Everything is kept in memory and read again
# from UTIL.DAT at every start; no database change.
import os as _os, shutil as _sh
_sh.copy(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)), 'files', 'utilext.pas'),
         _os.path.join(T, 'vpa', 'utilext.pas'))

# ---------------------------------------------------------------- msgread.pas
f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, "uses    VPAData,StrF,Keyboard,Screen,Messages,Config,VPAInit,UtilFmt,ExtFeat\n",
           "uses    UtilExt, {4.1.73: A3}\n        VPAData,StrF,Keyboard,Screen,Messages,Config,VPAInit,UtilFmt,ExtFeat\n", s)

s = lit(f, "  procedure ReadUtilData;\n    var uh      : record\n",
r"""  {4.1.73: A3 - PHost UTIL.DAT records 1,2,14,15,31,33,38,43,47,48,51,53,58,59.
   Layouts derived from PCC2ng game/v3/structures.hpp + udata/parser.cpp,
   (C) Stefan Reuther & contributors, PCC II License. Reads at most rs bytes; the
   caller seeks to the end of the record (newpos) afterwards.}
  procedure ReadUtilA3 (rt:int; rs:word);
    var ub      : array [0..255] of byte;
        uw      : array [0..127] of int absolute ub;
        ul      : array [0..63] of long absolute ub;
        n,i,k   : int;
        nm      : string;
        u       : URec;
        h       : sptr;
        ok      : boolean;
        a,b     : longint;
    function UStr (ofs,len:int) : string;       { #0-terminated name in ub }
      var t : string;
          j : int;
      begin
        t:='';
        for j:=ofs to ofs+len-1 do
          if ub[j]=0 then Break else t:=t+chr(ub[j]);
        Trim(t);
        UStr:=t;
      end;
    function Rd (mn:int) : boolean;             { read the record (max. 256 bytes), zero filled }
      begin
        FillChar(ub,SizeOf(ub),0);
        n:=rs; if n>SizeOf(ub) then n:=SizeOf(ub);
        if n>0 then BlockRead(f,ub,n);
        Rd:=(IOResult=0) and (n>=mn);
      end;
    procedure SetDamage (sid,dmg:int);          { foreign ship seen this turn }
      begin
        if (sid<1) or (sid>NUM_SHIPS) then Exit;
        h:=TEnd^.data^.ship[sid];
        if (h<>nil) and (h^.when=today) and (h^.owner<>player) and not IsData[h^.owner] then
          begin h^.damage:=dmg; DataChg:=Yes end;
      end;
    function IsExec (const t:string) : boolean;  { same rule as WriteFile (record 34) }
      var j : int;
          e : string;
      begin
        IsExec:=No;
        j:=Pos('.',t);
        if j=0 then Exit;
        e:=Copy(t,j+1,3);
        IsExec:=Pos(','+e+',',',EXE,COM,BAT,OVR,SYS,DLL,CMD,PS1,VBS,LNK,SCR,')<>0;
      end;
    function LFWrite (const fn:string; fsize:longint; txt,append:boolean) : boolean;
      var pf    : file;
          cnt   : word;
          j,j0  : word;
          crlf  : word;
      begin
        LFWrite:=No;
        if append then
        begin
          if not OpenRW(pf,fn,No) then Exit;
          Seek(pf,FileSize(pf));
        end
        else begin
          Writeln('Writing ',addir,fn,'...');
          if not OpenW(pf,fn,No) then begin GPause:=Yes; Exit end;
        end;
        crlf:=$0A0D;
        while fsize>0 do
        begin
          cnt:=SizeOf(ub); if cnt>fsize then cnt:=fsize;
          BlockRead(f,ub,cnt);
          if not txt then BlockWrite(pf,ub,cnt)
          else begin
            j0:=0;
            for j:=0 to cnt-1 do
              if ub[j]=10 then
              begin
                if j>j0 then BlockWrite(pf,ub[j0],j-j0);
                BlockWrite(pf,crlf,2);
                j0:=j+1;
              end;
            if cnt>j0 then BlockWrite(pf,ub[j0],cnt-j0);
          end;
          dec(fsize,cnt);
        end;
        CloseData(pf);
        LFWrite:=Yes;
      end;
    begin
      if not UtilXIsPHost then Exit;            { PHost only, never planets.nu }
      with TEnd^.data^ do
      case rt of
        1     : if Rd(6) then                   { explosion: x,y,ship[,name] }
                  UtilXAddBang(uw[0],uw[1],bkExplosion,uw[2],0,StrIf(n>=26,UStr(6,20),''));
        2     : if Rd(8) then                   { mine hit: ship,x,y,damage[,name] }
                begin
                  UtilXAddBang(uw[1],uw[2],bkMineHit,uw[0],uw[3],StrIf(n>=28,UStr(8,20),''));
                  SetDamage(uw[0],uw[3]);
                end;
        14    : if Rd(10) and (uw[4]>=0) and (uw[4]<=199) then   { wormhole }
                begin
                  k:=uw[4];
                  if worm[k]=nil then begin CheckMem(SizeOf(WRec)); New(worm[k]) end;
                  worm[k]^.when:=today;
                  worm[k]^.x:=uw[0];
                  worm[k]^.y:=uw[1];
                  worm[k]^.mass:=Max(uw[2],1);           { radius uses Ln(mass) }
                  if (uw[3]>=0) and (uw[3]<=5) then worm[k]^.stable:=uw[3]+1
                  else if uw[3]>5 then worm[k]^.stable:=6
                  else worm[k]^.stable:=0;
                  if n>=12 then WormUfo[k]:=uw[5];
                  if n>=14 then WormBidir[k]:=IIF(uw[6]<>0,1,0);
                  DataChg:=Yes;
                end;
        15    : if Rd(12) then SetDamage(uw[0],uw[4]);   { wormhole travel: new damage }
        31    : if Rd(10) and (uw[1]>=1) and (uw[1]<=NUM_MINES) then   { mine scoop }
                  if (n>=14) and (mines[uw[1]]<>nil) then
                  begin
                    Move(ub[6],a,4);                     { units swept }
                    Move(ub[10],b,4);                    { units before }
                    a:=MaxL(0,b-a);
                    if (mines[uw[1]]^.when<>today) or (mines[uw[1]]^.units>a) then
                    begin
                      mines[uw[1]]^.units:=a;
                      mines[uw[1]]^.when:=today;
                      DataChg:=Yes;
                    end;
                  end;
        33    : if Rd(76) and (uw[0]>=1) and (uw[0]<=XUfoLast) then  { general object (Ufo) }
                begin
                  FillChar(u,SizeOf(u),0);
                  k:=uw[0];
                  u.when:=today;
                  u.color:=uw[3];
                  Move(ub[14],u.name,20);
                  Move(ub[34],u.info,40);
                  u.x:=uw[1]; u.y:=uw[2];
                  u.warp:=uw[5];
                  u.heading:=uw[6];
                  u.radius:=uw[4];
                  u.parent:=uw[37];                      { type code }
                  FillChar(u.px1,8,$FF);
                  if u.color=0 then u.color:=7;         { LightGray }
                  if k<=100 then
                  begin
                    if ufo[k]<>nil then
                    with ufo[k]^ do
                    begin
                      u.rangeP:=rangeP; u.rangeS:=rangeS;
                      if when=today then Move(px1,u.px1,8) else
                      if when=today-1 then
                      begin
                        u.px1:=x; u.py1:=y;
                        u.px2:=px1; u.py2:=py1;
                      end else
                      if when=today-2 then begin u.px2:=x; u.py2:=y end;
                    end;
                    if (ufo[k]=nil) or Diff(u,ufo[k]^,SizeOf(URec)) then
                    begin
                      if ufo[k]=nil then begin CheckMem(SizeOf(URec)); New(ufo[k]) end;
                      ufo[k]^:=u;
                      DataChg:=Yes;
                    end;
                  end
                  else UtilXSetUfo(k,u);
                end;
        38    : if Rd(16) and (race=player) then        { PAL of this player }
                begin
                  PALOld:=ul[0]; PALDecay:=ul[1]; PALGain:=ul[2]; PALTotal:=ul[3];
                  k:=UtilXFindScore(2,Yes);
                  if (k<>0) and (XScore[k].val[race]<0) then XScore[k].val[race]:=ul[3];
                end;
        43    : if Rd(44) then                          { minefield quotas }
                begin
                  k:=UtilXFindScore(3,Yes);
                  i:=UtilXFindScore(4,Yes);
                  if (k<>0) and (i<>0) then
                    for n:=1 to 11 do
                    begin
                      if uw[n-1]>=0 then XScore[k].val[n]:=uw[n-1];
                      if uw[n+10]>=0 then XScore[i].val[n]:=uw[n+10];
                    end;
                end;
        47    : if race=player then                     { non-existing planets }
                  for i:=1 to rs div 2 do
                  begin
                    BlockRead(f,k,2);
                    if (k>=1) and (k<=NUM_PLANETS) then
                    begin
                      if not NonExist[k] then inc(NumNonExist);
                      NonExist[k]:=Yes;
                      if xyplan[k,1]<>-1 then
                      begin
                        xyplan[k,1]:=-1; xyplan[k,2]:=-1;
                        DataChg:=Yes;
                      end;
                    end;
                  end;
        48    : if Rd(44) then                          { PAL summary }
                begin
                  k:=UtilXFindScore(2,Yes);
                  if k<>0 then
                    for n:=1 to 11 do
                      if ul[n-1]>=0 then XScore[k].val[n]:=ul[n-1];
                  if race=player then
                  begin
                    FillChar(TEnd^.PBP,SizeOf(PBPList),$FF);
                    for n:=1 to 11 do
                      if ul[n-1]>=0 then TEnd^.PBP[n]:=MinL(ul[n-1],32767);
                    TEnd^.IsPBP:=Yes;
                    DataChg:=Yes;
                  end;
                end;
        51    : if Rd(102) then                         { player score }
                begin
                  k:=UtilXFindScore(uw[25],Yes);
                  if k<>0 then
                  with XScore[k] do
                  begin
                    nm:=UStr(0,50);
                    if nm<>'' then name:=nm;
                    turnlimit:=uw[26];
                    Move(ub[54],a,4);
                    winlimit:=a;
                    for n:=1 to 11 do
                    begin
                      Move(ub[58+(n-1)*4],a,4);
                      if a>=0 then val[n]:=a;
                    end;
                  end;
                end;
        53    : if Rd(10) then                          { one minefield explodes }
                begin
                  Move(ub[6],a,4);
                  UtilXAddBang(uw[0],uw[1],bkMineField,uw[2],MinL(a,32767),'');
                  k:=uw[2];
                  if (k>=1) and (k<=NUM_MINES) and (mines[k]<>nil) and (mines[k]^.when<>today) then
                  begin
                    mines[k]^.units:=MaxL(0,mines[k]^.units-a);
                    DataChg:=Yes;
                  end;
                end;
        58    : if Rd(4) then UtilXAddBang(uw[0],uw[1],bkMineHitNew,0,0,'');  { explosion in a minefield }
        59    : if lookmsg and (race=player) and (rs>=2) then  { long file transfer (PHost 4.1+) }
                begin
                  BlockRead(f,ub,2);
                  k:=ub[1];                             { name length }
                  if k>rs-2 then Exit;
                  nm:='';
                  if k>0 then
                  begin
                    BlockRead(f,ub[2],k);
                    for i:=2 to k+1 do nm:=nm+chr(ub[i]);
                  end;
                  Upper(nm);
                  i:=ub[0];                             { flags: 1 text, 2 not first, 4 not last }
                  ok:=No;
                  if i and 2<>0 then
                  begin
                    if LFOpen and (LFName=nm) then
                      ok:=LFWrite(nm,longint(rs)-2-k,i and 1=1,Yes)
                    else Writeln('File ',nm,' in ',UTIL_DAT,' is missing parts - ignored.');
                  end
                  else begin
                    LFOpen:=No;
                    if (not IsSafeTransferName(nm)) or IsExec(nm) then
                    begin
                      Writeln(#13#10#7'                     !!! SECURITY VIOLATION !!!'#7#13#10+
                              #13#10'A file with an unsafe name was sent via '+UTIL_DAT+' (record 59).'+
                              #13#10'The attempt is denied by VPA. The name of the file was "'+nm+'".');
                      GPause:=Yes;
                    end
                    else ok:=LFWrite(nm,longint(rs)-2-k,i and 1=1,No);
                    LFName:=nm;
                  end;
                  LFOpen:=ok;
                  if ok and (i and 4=0) then            { last part: as record 34 }
                  begin
                    if nm=PCONFIG_SRC then ReadConfigFile(addir+PCONFIG_SRC,sPHOST);
                    if Pos(nm,
'PLANET.NM,STORM.NM,RACE.NM,BEAMSPEC.DAT,TORPSPEC.DAT,ENGSPEC.DAT,HULLSPEC.DAT,TRUEHULL.DAT'
                       )<>0 then LoadPlanetsData;
                  end;
                  if i and 4=0 then LFOpen:=No;
                end;
      end;
    end;

  procedure ReadUtilData;
    var uh      : record
""", s)

s = lit(f, "          49, 50: if lookmsg and (uh.rsize>=Sizeof(util_exp)) then begin   {4.1.73}\n",
"""          1,2,14,15,31,33,38,43,47,48,51,53,58,59 :
                  ReadUtilA3(uh.rtype,uh.rsize);        {4.1.73: A3, PHost only}
          49, 50: if (lookmsg or UtilXIsPHost) and (uh.rsize>=Sizeof(util_exp)) then begin   {4.1.73; A3: points every start}
""", s)
s = lit(f, """                    if util_exp.id = uscore_Experience then begin {Exp-Level}
                      while (uh.rsize >= Sizeof(util_exp_entry)) do begin
                        Blockread(f, util_exp_entry, Sizeof(util_exp_entry));
                        Dec(uh.rsize, Sizeof(util_exp_entry));
                        if uh.rtype=49 then PutShipExperience(util_exp_entry.id, util_exp_entry.value)
""", """                    if (util_exp.id = uscore_Experience) or
                       ((util_exp.id = 2) and UtilXIsPHost) then begin {Exp-Level; 4.1.73: 2 = experience points}
                      while (uh.rsize >= Sizeof(util_exp_entry)) do begin
                        Blockread(f, util_exp_entry, Sizeof(util_exp_entry));
                        Dec(uh.rsize, Sizeof(util_exp_entry));
                        if util_exp.id = 2 then begin                       {4.1.73: points (PCC2ng ScoreId_ExpPoints)}
                          if (uh.rtype=49) and (util_exp_entry.id>=1) and (util_exp_entry.id<=NUM_SHIPS) then
                            ShipExpPts[util_exp_entry.id]:=word(util_exp_entry.value)
                          else if (uh.rtype=50) and (util_exp_entry.id>=1) and (util_exp_entry.id<=NUM_PLANETS) then
                            PlanetExpPts[util_exp_entry.id]:=word(util_exp_entry.value);
                        end else
                        if uh.rtype=49 then PutShipExperience(util_exp_entry.id, util_exp_entry.value)
""", s)
s = lit(f, "    {if PHOST then ReadUtilData;}\n",
"""    {if PHOST then ReadUtilData;}
    UtilXBegin;                                         {4.1.73: A3 - util extras of this turn}
    if (race=player) and not Addon.NU then UtilXLoadSkore(race);   {4.1.73: Ufos 101+}
""", s)
save(f, s)

# ---------------------------------------------------------------- config.pas: experience keys
f = 'vpa/config.pas'; s = load(f)
s = lit(f, "uses    Screen,ptcgraph,VPAData,Messages,VPAInit,RST_TRN,ExtFeat,PVCRALG {4.1.71}\n",
           "uses    UtilExt, {4.1.73: A3}\n        Screen,ptcgraph,VPAData,Messages,VPAInit,RST_TRN,ExtFeat,PVCRALG {4.1.71}\n", s)
s = lit(f, "      if ExtFeatReadConfigFileHook( s, sec ) then Continue;\n",
"""      UtilXConfigLine(s,sec=sPHOST);    {4.1.73: A3 - ExperienceLevels, EPPlanetAging ... (not consumed)}
      if ExtFeatReadConfigFileHook( s, sec ) then Continue;
""", s)
save(f, s)

# ---------------------------------------------------------------- rst_trn.pas: SKORE from the RST
f = 'vpa/rst_trn.pas'; s = load(f)
s = lit(f, "\tTruncate(dat);\n\tCloseData(dat);\n      end;\n\n    end\t{ VER3.5 data }\n",
"""\tTruncate(dat);
\tCloseData(dat);
      end;

      {4.1.73: A3 - SKORE: Ufos 101 and up -> SKOREn.DAT (file layout as written by PCC2ng
       game/v3/unpacker.cpp unpackSkore, (C) Stefan Reuther & contributors, PCC II License)}
      l:=content.xufo-1;
      n:=0;
      if (l>=0) and (l+2<=fs) then
      begin
\tSeek(rst,l);
\tBlockRead(rst,n,2);
      end;
      if (n>100) and (n<=1000) and (l+2+long(n-100)*URecordSize<=fs) then
      begin
\tOpenW(dat,'SKORE'+plstr+'.DAT',Yes);
\tFillChar(buf^,105,0);
\tbuf^[97]:=ord('y'); buf^[98]:=ord('A'); buf^[99]:=ord('m'); buf^[100]:=ord('s'); buf^[101]:=ord('z');
\tMove(n,buf^[102],2);
\tk:=1; Move(k,buf^[104],2);\t\t{ result version >= 1 }
\tBlockWrite(dat,buf^,105);
\tfor i:=101 to n do
\tbegin
\t  BlockRead(rst,buf^,URecordSize);
\t  BlockWrite(dat,buf^,URecordSize);
\tend;
\tTruncate(dat);
\tCloseData(dat);
      end
      else begin
\tAssign(dat,addir+'SKORE'+plstr+'.DAT');
\tErase(dat);
\tif IOResult<>0 then ;
      end;

    end\t{ VER3.5 data }
""", s)
save(f, s)

# ---------------------------------------------------------------- vpa2.pas: map, ship + mine + wormhole info, Ctrl-F1
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "uses    NuGame, {4.0.29}\n", "uses    UtilExt, {4.1.73: A3}\n        NuGame, {4.0.29}\n", s)
# Ufos 101+ (SKORE, util.dat 33) on the map
s = lit(f, """            DrawWCircle(xx,yy,long(radius)*ratio2 div ratio1);
          end;
      end;
      if Addon.NU and NuShowK then DrawStellar(No); {4.1.1}
""", """            DrawWCircle(xx,yy,long(radius)*ratio2 div ratio1);
          end;
        if turn=today then                    {4.1.73: A3 - Ufos 101+ (SKORE, UTIL.DAT 33), today only}
          for i:=XUfoFirst to XUfoLast do
            if XUfo[i]<>nil then
            with XUfo[i]^ do
              if Abs2Scr(x,y,xx,yy) then
              begin
                SetColor(IIF(showU,color,Black));
                DrawWCircle(xx,yy,Max(2,long(radius)*ratio2 div ratio1));
                s:=name; Trim(s);
                if UseSmallFont then SetTextStyle(SmallFont,HorizDir,4);
                SetTextJustify(CenterText,BottomText);
                OutTextXY(xx,yy-4,s);
                SetTextJustify(LeftText,TopText);
                if UseSmallFont then SetTextStyle(DefaultFont,HorizDir,1);
              end;
      end;
      if Addon.NU and NuShowK then DrawStellar(No); {4.1.1}
""", s)
# explosions (util.dat 1/2/53/58) with the mine explosions (X)
s = lit(f, """            mexptr:=mexptr^.next;
         end;
      end;
""", """            mexptr:=mexptr^.next;
         end;
         for i:=1 to NumBang do                 {4.1.73: A3 - PHost explosions from UTIL.DAT}
           with Bang[i] do
             if Abs2Scr(x,y,xx,yy) then
               case kind of
                 bkMineHit   : DrawMark(xx,yy,Yellow,mrkFlag);
                 bkMineField : DrawMark(xx,yy,LightGray,mrkRhombe);
                 else          DrawMark(xx,yy,LightRed,mrkCross);
               end;
      end;
""", s)
# ship screen: experience points, level name, next level
s = lit(f, "      i := ShipExperience(number);\n      if i >= 0 then begin\n        j := EPShipAging;",
           "      i := ShipExpLevelX(number);    {4.1.73: A3 - also from the experience points}\n      if i >= 0 then begin\n        j := EPShipAging;", s)
s = lit(f, """        OutTextXY(MX0+8*8,72-2,s); 
        SetTextStyle(DefaultFont,HorizDir,1);
      end;
""", """        OutTextXY(MX0+8*8,72-2,s); 
        if NumExperienceLevels>0 then           {4.1.73: A3 - level name, points, next level}
        begin
          ShipExpGrowthId:=number; ShipExpGrowth:=j;
          OutTextXY(MX0,103,ExpInfoLine(i,ShipExpPoints(number),j));
        end;
        SetTextStyle(DefaultFont,HorizDir,1);
      end;
""", s)
# mine screen: minefield quota of the owner (util.dat 43)
s = lit(f, "      OutTextXY(MX0,120,'Units : '+s);\n",
           "      OutTextXY(MX0,120,'Units : '+s);\n      OutTextXY(MX0,128,MineQuotaText(owner));   {4.1.73: A3 - UTIL.DAT 43}\n", s)
# wormhole screen: direction, Ufo, hint for the details
s = lit(f, "      OutTextXY(MX0,112,'Radius: '+NStr0(Round( Exp(Ln(mass)*WormPower/100)/2 )));\n",
"""      OutTextXY(MX0,112,'Radius: '+NStr0(Round( Exp(Ln(mass)*WormPower/100)/2 )));
      if (when=today) and (turn=today) and (WormBidir[number]>=0) then        {4.1.73: A3 - UTIL.DAT 14}
        OutTextXY(MX0,120,StrIf(WormBidir[number]=1,'Bidirectional','One-way'));
      if PHOST then
      begin
        SetColor(DarkGray);
        OutTextXY(MX0,214,'Ctrl-F1: details');
        SetColor(cWInfo);
      end;
""", s)
s = lit(f, "{^f1    $5E00   : ShipList;}\n",
           "{^f1}   $5E00   : Exit;         {4.1.73: A3 - details of a wormhole / ship experience (vpa.pas)}\n", s)
save(f, s)

# ---------------------------------------------------------------- vpa.pas: Ctrl-F1 -> Details
f = 'vpa/vpa.pas'; s = load(f)
s = lit(f, "  Scores,ScrSaver{,Details};\n", "  Scores,ScrSaver,Details;   {4.1.73: A3 - Details again (Ctrl-F1)}\n", s)
s = lit(f, "{_f1\t$5400\t: DetailedInfo;}\n",
           "{_f1\t$5400\t: DetailedInfo;}\n{^f1}\t$5E00\t: if (ltype=LockW) or (ltype=LockS) then DetailedInfo;   {4.1.73: A3}\n", s)
save(f, s)

# ---------------------------------------------------------------- vpa4.pas: planet experience
f = 'vpa/vpa4.pas'; s = load(f)
s = lit(f, "uses NuGame, {4.1.1}\n", "uses UtilExt, {4.1.73: A3}\n     NuGame, {4.1.1}\n", s)
s = lit(f, "    i := PlanetExperience(number);\n    if i >= 0 then s := ' (L' + NStr0(i) + ')' else s := '';\n    OutTextXY(MX0,72,'Planet '+NStr(number) + s);    \n",
"""    i := PlanetExpLevelX(number);      {4.1.73: A3 - also from the experience points}
    if i >= 0 then s := ' (L' + NStr0(i) + ')' else s := '';
    OutTextXY(MX0,72,'Planet '+NStr(number) + s);
    if (i >= 0) and (NumExperienceLevels > 0) then     {4.1.73: A3 - level name, points, next level}
    begin
      SetTextStyle(SmallFont,HorizDir,4);
      OutTextXY(MX0,95,ExpInfoLine(i,PlanetExpPoints(number),PlanetExpGrowth(TTurn^.data^.planet[number])));
      SetTextStyle(DefaultFont,HorizDir,1);
    end;
""", s)
save(f, s)

# ---------------------------------------------------------------- scores.pas: PAL column, U = PHost scores
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "uses\tptcgraph,StrF,Screen,Mouse,Keyboard,NuGame,Messages;",
           "uses\tUtilExt, {4.1.73: A3}\n\tptcgraph,StrF,Screen,Mouse,Keyboard,NuGame,Messages;", s)
s = lit(f, "      if PHOST then s:='' else s:='P.B.P.';\n",
"""      if not PHOST then s:='P.B.P.'
      else if TTurn^.IsPBP then s:='PAL' else s:='';     {4.1.73: A3 - PHost build points (UTIL.DAT 48)}
      if PHOST and (not Addon.NU) and UtilXHaveScores and (TTurn^.turn=today) then
      begin
        SetColor(LightGray); OutTextXY(34*8,0,'U - PHost scores');
        SetColor(Yellow);    OutTextXY(34*8,0,'U');
      end;
""", s)
s = lit(f, "\t$3B00\t: begin\n\t\t    ClearDevice;\n\t\t    Help;\n\t\t    DrawFirst;\n\t\t  end;\n",
"""\t$3B00\t: begin
\t\t    ClearDevice;
\t\t    Help;
\t\t    DrawFirst;
\t\t  end;
\tord('u'),ord('U')                       {4.1.73: A3 - PHost score tables (UTIL.DAT 38/43/48/51)}
\t\t: if PHOST and not Addon.NU then
\t\t  begin
\t\t    UtilXScorePage;
\t\t    DrawFirst;
\t\t    Clr;
\t\t  end;
""", s)
save(f, s)

# ---------------------------------------------------------------- details.pas: wormhole + ship experience
f = 'vpa/details.pas'; s = load(f)
s = lit(f, "uses TPCompat,\tAuxF,StrF,Mouse,Keyboard,Screen,ptcgraph,VPAData;\n",
           "uses TPCompat,\tAuxF,StrF,Mouse,Keyboard,Screen,ptcgraph,VPAData,UtilExt;   {4.1.73: A3 UtilExt}\n", s)
s = lit(f, "procedure ExplainShip;\n  begin\n  end;\n",
r"""procedure ExplainShip;          {4.1.73: A3 - experience (PHost 4); estimate as in PCC2ng getNumTurnsUntil}
  var   h       : sptr;
        lv,g,k  : int;
        n       : int;
        yy      : int;
        p       : longint;
        t       : string;
  procedure L (c:byte; const tx:string);
    begin
      SetColor(c); OutTextXY(0,yy,tx); inc(yy,10);
    end;
  begin
    yy:=20;
    h:=TTurn^.data^.ship[number];
    t:='';
    if (h<>nil) and (h^.name[1]<>#$FF) then begin t:=h^.name; Trim(t); t:=' - '+t end;
    L(White,'Ship '+NStr0(number)+t);
    inc(yy,10);
    if NumExperienceLevels<=0 then
    begin
      L(LightGray,'Experience levels are not used in this game');
      L(LightGray,'(NumExperienceLevels = 0 in PCONFIG.SRC).');
      Exit;
    end;
    lv:=ShipExpLevelX(number);
    p:=ShipExpPoints(number);
    if (lv<0) and (p<0) then
    begin
      L(LightGray,'The experience of this ship is not known.');
      L(LightGray,'PHost reports it in UTIL.DAT for own and allied ships.');
      Exit;
    end;
    L(LightGray,'Experience level: '+NStr0(lv)+' ('+ExpLevelName(lv)+')');
    if p>=0 then L(LightGray,'Experience points: '+NStr0(p))
            else L(LightGray,'Experience points: not reported');
    if ShipExpGrowthId=number then g:=ShipExpGrowth else g:=EPShipAging;
    L(LightGray,'Expected gain: about '+NStr0(g)+' points per turn');
    L(DarkGray,'(aging, movement, training, alchemy, building; no combat)');
    inc(yy,10);
    L(White,'Level  Name                 From points  Reached');
    for k:=0 to Min(NumExperienceLevels,MaxExpLevels) do
    begin
      t:=NStr0(k); RPad(t,7);
      t:=t+ExpLevelName(k);
      RPad(t,28);
      if k=0 then t:=t+'          0'
      else begin
        t:=t+NStr0Pad(ExpLevelPts[k],11);
      end;
      if k<=lv then t:=t+'  yes'
      else if p>=0 then
      begin
        n:=ExpTurnsUntil(ExpLevelPts[k],p,g);
        if n>0 then t:=t+'  in ~'+NStr0(n)+Proper(n,' turn');
      end;
      L(IIF(k=lv,Yellow,LightGray),t);
    end;
    inc(yy,10);
    L(DarkGray,'ExperienceLimit: '+NStr0(ExperienceLimit)+' points');
  end;
""", s)
s = lit(f, "procedure ExplainWormhole;\n  begin\n  end;\n",
r"""procedure ExplainWormhole;      {4.1.73: A3 - PHost stability bands as in PDK worm.c}
  var   w,ww    : wptr;
        yy,k    : int;
        d       : long;
        dx,dy   : long;
        t       : string;
  procedure L (c:byte; const tx:string);
    begin
      SetColor(c); OutTextXY(0,yy,tx); inc(yy,10);
    end;
  begin
    yy:=20;
    if (number<0) or (number>199) then Exit;
    w:=TTurn^.data^.worm[number];
    L(White,'Wormhole '+NStr0(number));
    inc(yy,10);
    if w=nil then begin L(LightGray,'We know nothing about this wormhole.'); Exit end;
    with w^ do
    begin
      if when=turn then t:='this turn' else t:=NStr(turn-when)+Proper(turn-when,' turn')+' ago';
      L(LightGray,'Seen '+t+' at ('+NStr0(x)+','+NStr0(y)+')');
      L(LightGray,'Mass: '+NStr0(mass)+' kt, radius '+NStr0(Round(Exp(Ln(Max(mass,1))*WormPower/100)/2))+' ly');
      if (stable>=1) and (stable<=6) then
        L(LightGray,'Stability: '+Stability[stable]+' '+Stability2[stable]+' instability')
      else L(LightGray,'Stability: unknown');
      inc(yy,6);
      L(DarkGray,'PHost stability bands (instability):');
      for k:=1 to 6 do
        if k=6 then L(IIF(k=stable,Yellow,DarkGray),'  Completely unstable '+Stability2[k])
        else L(IIF(k=stable,Yellow,DarkGray),'  '+Stability[k]+' '+Stability2[k]);
      inc(yy,6);
      if (when=today) and (turn=today) and (WormBidir[number]>=0) then
        L(LightGray,StrIf(WormBidir[number]=1,'Bidirectional: ships can travel both ways',
                                             'One-way wormhole (not bidirectional)'));
      if (when=today) and (turn=today) and (WormUfo[number]>0) then
        L(LightGray,'Shown by the host as Ufo #'+NStr0(WormUfo[number]));
      k:=number xor 1;
      ww:=TTurn^.data^.worm[k];
      if ww=nil then L(LightGray,'Other end: wormhole '+NStr0(k)+' (not seen)')
      else begin
        dx:=Abs(long(x)-ww^.x); dy:=Abs(long(y)-ww^.y);
        if MapWrap then
        begin
          if dx>MapSize div 2 then dx:=MapSize-dx;
          if dy>MapSize div 2 then dy:=MapSize-dy;
        end;
        d:=Round(Sqrt(dx*dx+dy*dy));
        L(LightGray,'Other end: wormhole '+NStr0(k)+' at ('+NStr0(ww^.x)+','+NStr0(ww^.y)+'), '+NStr0(d)+' ly away');
        if PHOST and (WrmTravelDistDivisor>0) then
          L(LightGray,'Travel equals '+NStr0(Round(d/WrmTravelDistDivisor))+' ly at warp '+NStr0(WrmTravelWarpSpeed));
      end;
      if PHOST then
        L(LightGray,StrIf(WrmTravelCloaked,'Cloaked ships stay cloaked in the wormhole',
                                          'Cloaked ships decloak in the wormhole'));
    end;
  end;
""", s)
save(f, s)
