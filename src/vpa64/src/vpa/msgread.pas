{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{
*******************************************************************
* MSGREAD.PAS - Import Data from Message to VPA
*
* $Id: msgread.pas,v 1.40 2016/07/16 07:55:40 sfplanets Exp $
*
*******************************************************************
}
{$I switches.inc}
Unit    MsgRead;        (* VPA Incoming Message Data Processing *)

Interface

uses TPCompat,    AuxF;

type    IntArrPtr       = ^IntArr;

const   keepmsg : IntArrPtr = nil;      { #messages,msgno1,msgno2,... }
        MCRC    : IntArrPtr = nil;      { #allocated,#filled,crc1,crc2... }
        VCRC    : IntArrPtr = nil;

procedure ReadMessages (race:byte; lookmsg:boolean);
{Moved here for ExtFeat.}
procedure DecodeObject (var buf; var obj; len:word);

Implementation

uses    UtilExt, {4.1.73: A3}
        VPAData,StrF,Keyboard,Screen,Messages,Config,VPAInit,UtilFmt,ExtFeat
{$IFDEF VPACC},
        PHostM,Hullfunc
{$ENDIF};

const   FirstRun: boolean = Yes;

const   VPA_MSG         : array [1..9] of char = 'VPA64.MSG'; {4.0a5}
        VPAMSG_DAT      : array [1..12] of char = 'VPA64MSG.DAT'; {4.0a5}

type    MsgType = (mData,
                   mEMail,
                   mCommon,mMarker,
                   mOwnMines,mGatherMines,mEnemyMines,mEnemyMinesOutside,
                   mEnemyMinesInside,mSensorSweep,mDistressCall,mSurrender,
                   mExploration,mDarkSense,mSuperSpy,mBioScanner, {13...}
                   mIonStorm,mWormhole,
                   mBattle,mPlanetBattle,mExplosion,
                   mHConfig1,mHConfig2,mHConfig3,mHConfig4,mHConfig5,
                   mHConfig6,mHConfig7,mHConfig8,mHConfig9,mHConfig10,
                   mPBP,mPillage,mSpaceDock,mMineExplosion, mExNU, {36 + unknwon}
                   mUnknown );  { UNKNOWN must be the last }
const   MsgT1   = mData;
        MsgT2   = mExNU;
        MsgNames: array [1..7,1..50] of char =
                ( 'DATA E-MAIL COMMON MARKER OWNMINES GATHERMINES ENE',
                  'MYMINES ENEMYMINESOUTSIDE ENEMYMINESINSIDE SENSORS',
                  'WEEP DISTRESSCALL SURRENDER EXPLORATION DARKSENSE ',
                  'SUPERSPY BIOSCANNER IONSTORM WORMHOLE BATTLE PLANE',
                  'TBATTLE EXPLOSION HCONFIG1 HCONFIG2 HCONFIG3 HCONF',
                  'IG4 HCONFIG5 HCONFIG6 HCONFIG7 HCONFIG8 HCONFIG9 H',
                  'CONFIG10 PBP PILLAGE SPACEDOCK MINEEXPLOSION EXNU '); {35}
        MsgRType: array [MsgT1..MsgT2] of char = '@!!AMMMMMEEEPPPPIWYZXHHHHHHHHHH!PBU'; {35}
type    MsgFlds = (mfObject,mfData,
                   mfX,mfY,mfId,mfOwner,mfMines,mfWeb,mfGather,mfActivity,mfRadius,
                   mfVoltage,mfHeading,mfWarp,mfGrow,
                   mfMass,mfStable,
                   mfId1,mfId2,mfName1,mfName2,mfName,
                   mfPlanet,mfClimate,mfClans,mfN,mfT,mfD,mfM,mfFunds,mfSupplies,
                   mfFactories,mfDefenses,mfFCode,mfNRace,mfNatives,
                   mfAlchemy,mfColFB,mfRobFB,mfRGA,mfSuperRefit,mfWebs,mfMinRate,
                   mfTaxRate,mfDetectMine,mfNoFuelMove,mfSweepRate,mfWebSweepRate,
                   mfFedCrew,mfESBonus,mfESRate,mfHiss,mfHissEffect,mfGravity,
                   mfMaxIncome,mfCloakFB,mfCloning,mfGambling,mfChunnel,mfTerraform,
                   mfCPDamage,mfOneEngTow,mfHyperDrive,mfGlory,mfLoki,mfAssault,
                   mfAdvRef,mfBioScan,mfRamScoop,mfPBP,mfNClans,mfX2,mfY2,
                   mfAssRate, mfCrystalDesert, mfClimateLimits, mfCDR, mfEatSupplies,
                   mfStructDecay, mfSweepRange, mfWebSweepRange, mfDist, mfSweepDist,
                   mfMinesDest, mfFreeFighter, mfVPAExtra, mfMineDecay, 
                   mfShipName, mfWebDecay); {89}
const   MsgF1   = mfObject;
        MsgF2   = mfWebDecay;
        MsgFNames: array [1..14,1..50] of char =
                ( 'OBJECT DATA X Y ID OWNER MINES WEB GATHER ACTIVITY',
                  ' RADIUS VOLTAGE HEADING WARP GROW MASS STABLE ID1 ',
                  'ID2 NAME1 NAME2 NAME PLANET CLIMATE CLANS N T D M ',
                  'FUNDS SUPPLIES FACTORIES DEFENSES FCODE NRACE NATI',
                  'VES ALCHEMY COLFB ROBFB RGA SUPERREFIT WEBS MINRAT',
                  'E TAXRATE DETECTMINE NOFUELMOVE SWEEPRATE WEBSWEEP',
                  'RATE FEDCREW ESBONUS ESRATE HISS HISSEFFECT GRAVIT',
                  'Y MAXINCOME CLOAKFB CLONING GAMBLING CHUNNEL TERRA',
                  'FORMERS CPDAMAGE ONEENGTOW HYPERDRIVE GLORYDEVICE ',
                  'ANTICLOAK ASSAULT ADVREFINERY BIOSCANNERS RAMSCOOP',
                  ' PBP NCLANS X2 Y2 ASSRATE CRYSTALDESERT CLIMATELIM',
                  'ITS CDR EATSUPPLIES STRUCTDECAY SWEEPRANGE WEBSWEE',
                  'PRANGE DIST SWEEPDIST MINESDEST FREEFIGHTERS VPAEX',
                  'TRA MINEDECAY SHIPNAME WEBDECAY                   ');  {89}
        MsgFl   : array [MsgT1..MsgT2] of set of MsgFlds =
                ( [mfObject,mfData],
                  [],
                  [],[mfX,mfY,mfX2,mfY2,mfRadius],
                  [mfId,mfX,mfY,mfMines,mfWeb],
                  [mfId,mfX,mfY,mfMines,mfGather],
                  [mfId,mfOwner,mfX,mfY,mfMines,mfWeb],
                  [mfId,mfOwner,mfX,mfY,mfDist,mfSweepDist,mfMines,mfWeb],
                  [mfId,mfOwner,mfX,mfY,mfMinesDest,mfMines,mfWeb],
                  [mfId,mfOwner,mfActivity],[mfPlanet,mfOwner],[mfPlanet,mfOwner],
                  [mfPlanet,mfOwner,mfClimate,mfClans],  {13}
                  [mfId,mfOwner,mfN,mfT,mfD,mfM,mfFunds],
                  [mfPlanet,mfMines,mfFactories,mfDefenses,mfFCode,mfN,mfT,mfD,mfM,mfFunds,mfSupplies],
                  [mfId,mfNRace,mfNatives,mfClimate],
                  [mfX,mfY,mfRadius,mfVoltage,mfHeading,mfWarp,mfGrow], {Ion}
                  [mfId,mfX,mfY,mfMass,mfStable],
                  [mfX,mfY,mfId1,mfId2],[mfName1,mfName2],[mfX,mfY,mfName],
                  [mfMines,mfAlchemy,mfColFB,mfRobFB],
                  [mfHiss,mfRGA,mfSuperRefit,mfWebs],
                  [mfCloakFB,mfAssRate],[mfFreeFighter,mfMineDecay,mfWebDecay,mfStructDecay],
                  [mfMinRate,mfEatSupplies,mfDetectMine,mfNoFuelMove],
                  [mfTaxRate,mfESBonus,mfESRate],
                  [mfFedCrew,mfHissEffect,mfSweepRate,mfWebSweepRate,mfSweepRange,mfWebSweepRange,mfTerraform,mfCPDamage],
                  [mfGravity,mfOneEngTow,mfHyperDrive,mfCDR,mfCrystalDesert,mfClimateLimits],
                  [mfMaxIncome,mfCloning,mfGambling,mfChunnel,mfGlory,mfLoki,mfAssault],
                  [mfAdvRef,mfBioScan,mfRamScoop,mfVPAExtra],
                  [mfPBP],
                  [mfId,mfNClans], [mfShipName,mfPlanet],
                  [mfX,mfY,mfX2,mfY2,mfMines], [mfPlanet,mfClimate] ); {36}
        MsgTChar: array [1..14] of char = '9defilmnpstwyz';
        MsgTLock: array [1..14] of word =
                 (0,LockP,LockS,LockS,LockI,LockM,LockM,0,LockP,LockS,LockP,LockS,LockP,LockP);
        MarkName: array [mrkNone..LastMark] of string[6] =
                ('XXXXXX','FLAG','CIRCLE','CROSS','SQUARE','RHOMBE',
                 'POINT','XXXXXX','XXXXXX','XXXXXX','GRAVE','CACTUS',
                 'FLAG1','FLAG2','FLAG3',
                 'ARROW1','ARROW2','ARROW3','ARROW4',
                 'ARROW5','ARROW6','ARROW7','ARROW8',
                 'NE','TR','DU','MO','SKULL');
        StarBase: string[8] = 'starbase';
        PlanStr : string[6] = 'planet';
        RobStr  : string[6] = 'robbed';
        WebStr  : string[3] = 'WEB';
        UtilStr = 'Data generated by VPA for THost.';

procedure DecodeObject (var buf; var obj; len:word);
  var i : word;
  begin
    for i:=1 to len do
      ByteArr(obj)[i]:=byte(ByteArr(buf)[2*i-1]-ord('a')) or
                       byte(byte(ByteArr(buf)[2*i]-ord('a')) shl 4);
  end;

{4.1.73: names of files sent in UTIL.DAT (type 27, 34, 59) are checked before anything is written.
  Refused: path parts (\ / : ..), drive letters, characters outside ASCII 33..126, names longer
  than 8.3, executables and the files of the game and of VPA64 itself.  The list follows
  game/v3/attachmentunpacker.cpp (KIND_MAP, hasInvalidCharacter), derived from PCC2ng
  (C) Stefan Reuther & contributors, PCC II License.}
function TransferWildMatch (const pat,nam:string; pi,ni:integer) : boolean;
  begin
    while pi<=Length(pat) do
    begin
      if pat[pi]='*' then
      begin
        while (pi<=Length(pat)) and (pat[pi]='*') do inc(pi);
        if pi>Length(pat) then begin TransferWildMatch:=True; Exit end;
        while ni<=Length(nam) do
        begin
          if TransferWildMatch(pat,nam,pi,ni) then begin TransferWildMatch:=True; Exit end;
          inc(ni);
        end;
        TransferWildMatch:=False; Exit;
      end;
      if ni>Length(nam) then begin TransferWildMatch:=False; Exit end;
      if (pat[pi]<>'?') and (pat[pi]<>nam[ni]) then begin TransferWildMatch:=False; Exit end;
      inc(pi); inc(ni);
    end;
    TransferWildMatch:=ni>Length(nam);
  end;

function IsSafeTransferName (const name:string) : boolean;
  const NBad = 60;
        Bad  : array [1..NBad] of string[12] = (
          '*.EXE','*.COM','*.BAT','*.OVR','*.SYS','*.DLL','*.CMD','*.PS1','*.VBS','*.JS',
          '*.SCR','*.PIF','*.LNK','*.MSI','*.CPL','*.HTA','*.WSF','*.REG','*.Q','*.QC',
          '*.INI','*.DB','*.TRN','*.RST','*.LOG','VPA*','VPH*.DLL','WINPLAN*','C2NU.*','C2CONNECT.*',
          'C2RST.TXT','C2TRN.TXT','FIZZ.BIN','KEY.REG','GEN*.DAT','PDATA*.*','SHIP*.DAT','BDATA*.*','CONTROL.DAT','CONTRL*.DAT',
          'KORE*.DAT','SKORE*.DAT','MDATA*.DAT','MESS*.DAT','TARGET*.*','UTIL*.DAT','VCR*.DAT','CMD*.TXT','CONFIG*.CC','CP*.CC',
          'XYPLAN*.DAT','LEECH*.DAT','RESOURCE.PLN','DISTTABL.DAT','PTCPAS.CFG','AUTORUN.INF','SHIP*.DIS','*.CHR','*.HLP','*.MSG');
  var n   : string[80];
      i,d : integer;
  begin
    IsSafeTransferName:=False;
    if (Length(name)=0) or (Length(name)>12) then Exit;
    n:=name;
    d:=0;
    for i:=1 to Length(n) do
    begin
      if (n[i]<=' ') or (n[i]>#126) or (n[i] in ['\','/',':','*','?','"','<','>','|']) then Exit;
      n[i]:=UpCase(n[i]);
      if n[i]='.' then inc(d);
    end;
    if (Pos('..',n)>0) or (n[1]='.') or (d>1) then Exit;
    i:=Pos('.',n);
    if (i=0) and (Length(n)>8) then Exit;
    if (i>9) or ((i>0) and (Length(n)-i>3)) then Exit;
    for i:=1 to NBad do
      if TransferWildMatch(Bad[i],n,1,1) then Exit;
    IsSafeTransferName:=True;
  end;

PROCEDURE ReadMessages (race:byte; lookmsg:boolean);

  var   s       : string[79];
        ls      : byte absolute s;
        s1      : string[79];
        ls1     : byte absolute s1;
        keepstr : string[29];
        fl      : set of MsgFlds;
        mfl     : MsgFlds;
        n       : int;
        k,i     : byte;
        l       : long;
        mm      : Msg;
        t       : text;
        mt      : MsgType;
        keep    : boolean;
        keeplist: ^IntArr;
        klsize  : word;
        vcrlist : ^ByteArr;
        vlsize  : word;
        b       : BRec;
        p       : PRec absolute b;
        h       : SRec absolute b;
        m       : MRec absolute b;
        is      : IRec absolute b;
        w       : WRec absolute b;
        a       : MapMark absolute b;
        e       : EPln;
        x,y     : int;
        radius  : int;
        id      : int;
        owner   : int;
        id1,id2 : int;
        name1,name2     : str20;
        shipname     : str30;
        f,g,v,u : file;
        msgobj,msgvcr   : int;
        o       : ObjType;
        sender  : byte;
        pls     : string[2];
        nmes    : int;
        UTIL_DAT: string[10];
        newpln  : byte;
        msgdate : int;
        x2,y2   : int;
        dist,sdist : int; {distance from mine field outer edge}
        minesDest  : int; {mine units swept}
        units      : long; {mine units exploding}
        writeUtilData : boolean;
        lplus   : boolean;      {4.1.75: line given as "9+" or "[text]+": search the line}
        lplusk  : byte;         {4.1.75: the line found by that search (0: none)}

  procedure Warning (s:string; cancel:boolean);
    begin
      Writeln(s);
      s:=RaceName[race]; Trim(s);
      Writeln('  (',VPA_MSG,' line ',l,', ',s,' incoming message ',n,')');
      GPause:=Yes;
      if cancel then mt:=mUnknown;
    end;

  function GetLinePos (LineNo:byte; before:boolean) : byte;
    var k       : byte;
        ss      : string[79];
        lss     : byte absolute ss;
        scan    : boolean;      {4.1.75}
        loffs   : int;          {4.1.75: "+n" after "[text]"}
    begin
      Parse(s,ss,','); RTrim(ss);
      GetLinePos:=0;
      {4.1.75: "9+" or "[text]+" - the next position ([str]) is searched from that line on}
      scan:=lplus and (LineNo<>0);
      loffs:=0;
      if LineNo=0 then
      begin
        lplus:=No; lplusk:=0;
        if (lss>1) and (ss[lss]='+') then begin dec(lss); RTrim(ss); lplus:=Yes end
        else begin                      {4.1.75: "[text]+n" - n lines after the line with text}
          k:=Pos(']+',ss);
          if (k>1) and (k+1<lss) then
          begin
            loffs:=Value(Copy(ss,k+2,lss-k-1));
            if loffs<=0 then begin Warning('Syntax error',Yes); Exit end;
            lss:=k;
          end;
        end;
      end
      else lplus:=No;
      if lss=0 then begin Warning('Syntax error',Yes); Exit end;   {4.1.75: empty part}
      if ss[1]<>'[' then
      begin
        k:=Value(ss);
        if k=0 then Warning('Syntax error',Yes);
      end
      else begin
        if ss[lss]<>']' then begin Warning('Syntax error',Yes); Exit end;
        Delete(ss,1,1); dec(lss);
        if LineNo=0 then        { searching for line number }
        begin
          k:=IIF(ss='(',1,0);   { !!! exception !!! Don't search for '(' in the 1st line! }
          repeat inc(k) until (k>mm.lines) or (PosInStr(ss,mm.text[k])<>0);
          if k>mm.lines then k:=0;
          if (k<>0) and (loffs>0) then  {4.1.75: "[text]+n"}
          begin
            inc(k,loffs);
            if k>mm.lines then k:=0;
          end;
        end
        else begin                      { searching for pos in line }
          if scan then                  {4.1.75: first line from LineNo on with the string}
          begin
            k:=0; lplusk:=LineNo;
            while (k=0) and (lplusk<=mm.lines) do
            begin
              k:=PosInStr(ss,mm.text[lplusk]);
              if k=0 then inc(lplusk);
            end;
            if k=0 then lplusk:=0;
          end
          else k:=PosInStr(ss,mm.text[LineNo]);
          if (k<>0) and not before then inc(k,lss);
        end;
      end;
      GetLinePos:=k;
    end;

  function GetNumber : long;
    var l       : long;
        a       : int;
    begin
      s:=mm.text[k];
      Delete(s,1,i-1); LTrim(s);
      a:=1;
      while (a<=ls) and (s[a] in ['+','-','0'..'9']) do inc(a);
      ls:=a-1;
      Val(s,l,a);
      if a<>0 then Warning('Actual field value ('+s+') is invalid',Yes);
      GetNumber:=l;
    end;

  function GetName : str20;
    var ss      : str40;        { 40, not 20! }
        j       : int;
    begin
      if ls<>0 then j:=GetLinePos(k,Yes) else j:=0;
      if j=0 then j:=byte(mm.text[k,0])+1;
      ss:=Copy(mm.text[k],i,j-i);
      Trim(ss);
      RPad(ss,20);
      GetName:=ss;
    end;

  function GetShipName : str30;
    var ss      : str60;        { 60, not 30! }
        j       : int;
    begin
      if ls<>0 then j:=GetLinePos(k,Yes) else j:=0;
      if j=0 then j:=byte(mm.text[k,0])+1;
      ss:=Copy(mm.text[k],i,j-i);
      Trim(ss);
      RPad(ss,30);
      GetShipName:=ss;
    end;
    
  function GetRace : int;
    var r,q,o   : int;
    begin
      s:=Copy(mm.text[k],i,40);
      LTrim(s);
      if (s[0]<>#0) and (s[1]='(') then Delete(s,1,1); {4.0a10: planets.nu puts the name in brackets}
      r:=1;
      while (r<=11) and (not StrCmp(s,RaceName[r],RLen(RaceName[r]))) do inc(r);
      if r=12 then
      begin
        Warning('Actual race name ("'+s+'") is unknown',No);
        PHOSTget:=PHOSTget or PGraces;
      end
      else if Addon.NU then                      {4.1.85}
      begin
        o:=0;
        if (id>=1) and (id<=NUM_PLANETS) and (MsgRType[mt]='P') then o:=TEnd^.data^.eplan[id].owner
        else if (id>=1) and (id<=500) and (MsgRType[mt]='M') and (TEnd^.data^.mines[id]<>nil) then o:=TEnd^.data^.mines[id]^.owner;
        if (o>=1) and (o<=11) and (o<>player) and (NuR(o)=NuR(r)) then r:=o
        else if r=player then
          for q:=11 downto 1 do
            if (q<>player) and (NuR(q)=NuR(player)) then r:=q;
      end;
      GetRace:=r;
    end;

  function GetNRace : int;
    var r       : int;
    begin
      s:=Copy(mm.text[k],i,40);
      LTrim(s);
    if StrCmp(s,'no life',7) or StrCmp(s,'No Native Life',14) then GetNRace:=0 {NU/HOST}
    else begin
      r:=1;
      while (r<=9) and (not StrCmp(s,NatRace[r],RLen(NatRace[r]))) do inc(r);
      if r=10 then Warning('Actual native race name ("'+s+'") is unknown',No);
      GetNRace:=r;
    end;
  end;

  { 4.1.71 (VPA-Linux a65026e): the header (-d0XXX) points to the planet of the
    base; several planets can share a name and GetPlanet takes the first }
  function HeaderPlanetMatches : boolean;
    var pn      : int;
    begin
      HeaderPlanetMatches:=No;
      if (msgobj and LockHi)<>LockP then Exit;
      pn:=msgobj and LockLo;
      if (pn<1) or (pn>NUM_PLANETS) then Exit;
      s:=Copy(mm.text[k],i,40);
      Trim(s);
      s1:=PlanName^[pn];
      Trim(s1);
      HeaderPlanetMatches:=(s=s1) or ((Length(s1)>=19) and (Copy(s,1,Length(s1))=s1));
    end;

  function GetPlanet : int;
    var pn      : int;
    begin
      if msgobj<>0 then begin GetPlanet:=msgobj and LockLo; Exit end;
      s:=Copy(mm.text[k],i,40);
      Trim(s);
      pn:=1;
      while pn<=NUM_PLANETS do
      begin
        s1:=PlanName^[pn];
        Trim(s1);
        if s=s1 then Break;
        if (Length(s1)>=19) and (Copy(s,1,Length(s1))=s1) then Break;   {4.1.30: name cut to 20 characters}
        inc(pn);
      end;
      if pn>NUM_PLANETS then Warning('Actual planet name ("'+LeftWord(s)+'") is unknown',Yes);
      GetPlanet:=pn;
      msgobj:=pn or LockP;
    end;
      
  function GetWeb : byte;
    begin
      s:=LeftWord(Copy(mm.text[k],i,40));
      Upper(s);
      GetWeb:=byte(s=WebStr);
    end;

  function GetActivity : byte;
    var n       : byte;
    begin
      GetActivity:=0;
      s:=LeftWord(Copy(mm.text[k],i,40));
      Capitalize(s);
      for n:=1 to 5 do
        if s=Industry[n] then begin GetActivity:=n; Exit end;
    end;

  function GetStable : byte;
    var n       : byte;
    begin
      GetStable:=0;
      s:=Copy(mm.text[k],i,40);
      Trim(s);
      for n:=1 to 5 do
        if StrCmp(s,Stability[n],byte(Stability[n,0])) then begin GetStable:=n; Exit end;
    end;

  function GetYN : boolean;
    begin
      s:=LeftWord(Copy(mm.text[k],i,40));
      Upper(s);
      GetYN:=(s='YES') or (s='ON');
    end;

  procedure GetRates (var Rates:IArr11);
    var j,r     : byte;
    begin
      for j:=1 to 11 do
      begin
        s:=mm.text[k];
        if Copy(s,1,2)<>'  ' then Exit;
        s:=Copy(mm.text[k],3,12);
        i:=16;
        for r:=1 to 11 do
          if s=RaceName[r] then begin Rates[r]:=GetNumber; Break end;
        inc(k);
      end;
    end;
    
  procedure GetPBP;
    var j,r     : byte;
    begin
      TEnd^.IsPBP:=Yes;
      FillChar(TEnd^.PBP,SizeOf(PBPList),$FF);
      DataChg:=Yes;
      for j:=1 to 11 do
      begin
        s:=mm.text[k];
        i:=Pos(':',s)+1;
        if i=1 then Exit;
        ls:=i-2; Trim(s);
        if s[ls]='!' then dec(ls);
        if s[ls]='+' then dec(ls);
        RPad(s,12);
        for r:=1 to 11 do
          if s=RaceName[r] then begin TEnd^.PBP[r]:=GetNumber; Break end;
        inc(k);
      end;
    end;

  procedure CheckSender (warning1:boolean);
    var rs      : str20;
    begin
      if warning1 and (not (sender in [1..11])) then Warning('Data sender is unknown',No);
      if not AcceptData[sender] then
      begin
        if sender=0 then rs:='unknown senders'
                    else rs:='race '+NStr(sender);
        Warning('Data rejected: transmissions from '+rs+' are disabled in '+VPADATA_INI,Yes);
      end;
    end;

  procedure GetObject;
    begin
      CheckSender(No);
      s:=Copy(mm.text[k],i,40);
      Trim(s);
      o:=Obj2;
      while (o>oNone) and (not StrCmp(s,ObjName[o],byte(ObjName[o,0]))) do dec(o);
      if o=oNone then
      begin
        Warning('Data rejected: invalid object type',Yes);
        Exit;
      end;
      if o=oMark then Exit;
      Delete(s,1,byte(ObjName[o,0])+1);
      id:=Value(s);
      if (id<=0) or (id>NUM_PLANETS) then
      begin
        Warning('Data rejected: invalid object ID',Yes);
        Exit;
      end;
    end;

  procedure GetData;
    var dl      : array [1..2] of word;
        ll      : long absolute dl;
        crc     : word;
        buf     : array [0..MaxOSize-1] of word;
        b1      : bptr;
        p1      : pptr absolute b1;
        h1      : sptr absolute b1;
        m1      : mptr absolute b1;
        i       : int;
        p00     : PRec;
    begin
      CheckSender(Yes);
      crc:=0;
      ll:=GetNumber;
      if ll=0 then crc:=1;
      dl[1]:=Max(Min(dl[1],MaxOSize div 2),0);
      for i:=1 to (dl[1]-1) div 20+1 do
        Move(mm.text[k+i,1],buf[(i-1)*20],40);
      for i:=1 to dl[1] do crc:=(crc shl 1)+buf[i-1];
      if crc<>dl[2] then
      begin
        Warning('Data rejected: transmission error',Yes);
        Exit;
      end;
      DecodeObject(buf,b,ObjSize[o]);
      with TEnd^.data^ do
      case o of
        oPlanet : begin
                    DecodeObject(buf[SizeOf(PRec)],e,SizeOf(EPln));
                    if (e.owner=player) or IsData[e.owner] then Exit;
                    if (e.when=0) or (e.when>eplan[id].when) then eplan[id]:=e;
                    if (p.owner=-1) and (e.owner<>-1) then p.owner:=e.owner;
                    DataChg:=Yes;
                    msgobj:=id or LockP;
                    FillChar(p00,SizeOf(PRec),$FF);
                    if not Diff(p,p00,SizeOf(PRec)) then Exit;
                    p1:=planet[id];
                    if (p1<>nil) and ((p1^.owner=player) or IsData[p1^.owner] or (p1^.when>=p.when)) then Exit;
                    if p1=nil then
                      begin CheckMem(SizeOf(PRec)); New(planet[id]) end;
                    planet[id]^:=p;
                  end;
{       oBase   : begin
                    b1:=base[id];
                    if (b1<>nil) and (b1^.owner=player) then Exit;
                    if b1=nil then
                      begin CheckMem(SizeOf(BRec)); New(base[id]) end;
                    base[id]^:=b;
                  end;}
{       oShip   : begin
                    h1:=ship[id];
                    if (h1<>nil) and ((h1^.owner=player) or (h1^.when>=h.when)) then Exit;
                    if h1=nil then
                      begin CheckMem(SizeOf(SRec)); New(ship[id]) end;
                    h.ship_id := id;
                    ship[id]^:=h;
                  end;}
        oMines  : begin
                    m1:=mines[id];
                    if (m1<>nil) and ((m1^.owner=player) or IsData[m1^.owner] or (m1^.when>=m.when)) then Exit;
                    if m1=nil then
                      begin CheckMem(SizeOf(MRec)); New(mines[id]) end;
                    mines[id]^:=m;
                  end;
        oMark   : begin
                    ls:=0;
                    if dl[1]>SizeOf(MapMark) then
                    begin
                      DecodeObject(buf[SizeOf(MapMark)],s[0],1);
                      DecodeObject(buf[SizeOf(MapMark)+1],s[1],ls);
                    end;
                    a.bind:=0;
                    if not (a.mtype in [mrkNone,mrkRCircle..mrkDLine]) then a.text:=0;
                    id:=CreateMark(a);
                    if ls>0 then SetMarkText(id,s);
                  end;
      end;
      DataChg:=Yes;
      msgobj:=id or ObjLock[o];
    end;

  procedure FindVCR (ch:char);  { must be NEVER called with race<>player }
    var vcr     : VCRData;
        i,di    : int;
        n1,n2   : str20;
    begin
      i:=IIF(ch='X',nmsg[m_VCR],1);
      di:=IIF(ch='X',-1,1);
      while (i>0) and (i<=nmsg[m_VCR]) do
      begin
        Seek(v,long(i-1)*SizeOf(VCRData)+2);
        BlockRead(v,vcr,SizeOf(VCRData));
        if ch<>'Y' then
        begin
          n1:=vcr.dd[Left].name;
          StrSubst(n1,#0,' ');
          n2:=vcr.dd[Right].name;
          StrSubst(n2,#0,' ');
        end;
        if (vcrlist^[i]=0) and
          ( (ch='Z') and (n1=name1) and (n2=name2)
          or
            (ch='X') and ((n1=name1) or (n2=name2))
          or
            (ch='Y') and ((vcr.dd[Left].id=id1) and (vcr.dd[Right].id=id2) or
                          (vcr.dd[Left].id=id2) and (vcr.dd[Right].id=id1)) ) then
        begin
          if ch='Z' then
          begin
            id1:=vcr.dd[Left].id;
            id2:=vcr.dd[Right].id;
            {x:=Planets[id2].x;
            y:=Planets[id2].y;}
            msgobj:=id2 or LockP;
          end;
          msgvcr:=i;
          vcrlist^[i]:=1;
          Break;
        end;
        inc(i,di);
      end;
    end;

  procedure KeepMark;
    var mrk     : MarkType;
        a       : MapMark;
        tt,nn   : word;
    begin
      if (x=0) or (y=0) then
      begin
        if msgobj=0 then Exit;
        tt:=msgobj and LockHi;
        nn:=msgobj and LockLo;
        with TEnd^.data^ do
        case tt of
          LockP : begin 
										x:=xyplan[nn,1]; y:=xyplan[nn,2] 
									end;	
          LockS : if ship[nn]<>nil then begin x:=ship[nn]^.x; y:=ship[nn]^.y end;
          LockM : if mines[nn]<>nil then begin x:=mines[nn]^.x; y:=mines[nn]^.y end;
          LockI : if ion[nn]<>nil then begin x:=ion[nn]^.x; y:=ion[nn]^.y end;
        end;
      end;
      if (x<=0) or (y<=0) then Exit;
      Parse(keepstr,s1,' '#9); Upper(s1);
      if ls1=0 then Exit;
      FillChar(a,SizeOf(a),0);
      a.mtype:=mrkCross;
      a.x:=x; a.y:=y;
      a.bind:=keeplist^[1];
      if s1='LINE' then a.mtype:=mrkLine else
      if s1='DLINE' then a.mtype:=mrkDLine else
      for mrk:=mrkNone to LastMark do
        if s1=MarkName[mrk] then begin a.mtype:=mrk; Break end;
      if byte(keepstr[0])>0 then a.color:=Value(keepstr);
      if not (a.color in [1..15]) then a.color:=13;
      if (radius > 0) and (a.mtype=mrkCircle) then begin
        a.radius := radius;
        a.mtype := mrkRCircle;
      end;
      if (a.mtype=mrkLine) or (a.mtype=mrkDLine) then begin
        if (x2<0) or (y2<0) then begin
          Warning('LINE marker must define X2 and Y2 field', false);
          Exit;
        end;
        a.dx := x - x2;
        a.dy := y - y2;
      end;
      nn:=CreateMark(a) or LockA;
      DataChg:=Yes;
      if msgobj=0 then msgobj:=nn;
    end;

  function CheckCRC (crc:int; var ACRC:IntArrPtr) : boolean;
    var i       : int;
        p       : pointer;
    begin
      CheckCRC:=No;
      for i:=3 to ACRC^[2] do
        if crc=ACRC^[i] then Exit;
      CheckCRC:=Yes;
      if ACRC^[2]=ACRC^[1] then
        if MaxAvail>=(ACRC^[1]+10)*2+16 then
        begin
          GetMem(p,(ACRC^[1]+10)*2);
          Move(ACRC^,p^,ACRC^[1]*2);
          FreeMem(ACRC,ACRC^[1]*2);
          ACRC:=p;
          inc(ACRC^[1],10);
        end
        else dec(ACRC^[2]);
      inc(ACRC^[2]);
      ACRC^[ACRC^[2]]:=crc;
    end;

  function CheckMessageCRC : boolean;
    var i,j,crc : int;
    begin
      crc:=0;
      for i:=4 to mm.lines do
      begin
        s:=mm.text[i];
        for j:=1 to ls do
        begin
          crc:=int(word((word(crc) shl 1) or (word(crc) shr 15)));
          inc(crc,byte(s[j]));
        end;
      end;
      CheckMessageCRC:=CheckCRC(crc,MCRC);
    end;

  function CheckVcrCRC (var vcr:VCRData) : boolean;
    const       VCRSize = SizeOf(VCRData);
    var         crc     : int;
    begin
      crc:=int(RolSum16(vcr,VCRSize));
      CheckVcrCRC:=CheckCRC(crc,VCRC);
    end;

  procedure MergeMessage;       { add mm to player's MDATA.DAT }
    var f       : file;
        i,n     : int;
        fs,fp,fp0,fp1   : long;
        ih      : record
                    offs        : long;         { offs = offset + 1 }
                    len         : word;
                  end;
        mb      : MsgBuf;
    begin
      OpenRW(f,'MDATA'+plstr+'.DAT',Yes);
      fs:=FileSize(f);
      BlockRead(f,n,2);
      inc(n);
      Seek(f,0);
      BlockWrite(f,n,2);
      fp:=2+long(n)*SizeOf(ih);
      for i:=1 to n-1 do        { relocate messages if needed }
      begin
        BlockRead(f,ih,SizeOf(ih));
        if ih.offs-1<fp then
        begin
          fp0:=FilePos(f);
          fp1:=ih.offs-1;
          Seek(f,fp0-SizeOf(ih));
          ih.offs:=fs+1;
          ih.len:=Min(ih.len,SizeOf(mb));
          BlockWrite(f,ih,SizeOf(ih));
          Seek(f,fp1);
          BlockRead(f,mb,ih.len);
          Seek(f,fs);
          BlockWrite(f,mb,ih.len);
          inc(fs,ih.len);
          Seek(f,fp0);
        end;
      end;
      WriteMessage(f,n,mm,0,fs,Yes,0);
      CloseData(f);
      DataChg:=Yes;
    end;

  procedure MergeVCRs;          { add race's VCRs to player's VCR.DAT }
    var f,v             : file;
        i,j,n,nv,nv1    : int;
        vcr,pvcr        : VCRData;
        pvc             : boolean;
        last10          : array [1..10] of byte;
    begin
      if vcrn[race]=0 then Exit;
      OpenRW(f,'VCR'+pls+'.DAT',Yes);
      OpenRW(v,'VCR'+plstr+'.DAT',Yes);
      BlockRead(f,n,2);
      BlockRead(v,nv,2);
      Seek(v,long(nv)*SizeOf(vcr)+2);
      BlockRead(v,last10,10);
      pvc:=No;
      if nv>1 then
      begin
        Seek(v,long(nv-1)*SizeOf(vcr)+2);
        BlockRead(v,pvcr,SizeOf(vcr));
        if word(pvcr.K0+pvcr.int0)=48879 then pvc:=Yes;
      end;
      if pvc then begin dec(n); dec(nv) end;
      nv1:=nv;
      for i:=1 to n do
      begin
        BlockRead(f,vcr,SizeOf(vcr));
        if CheckVcrCRC(vcr) then
        begin
          Seek(v,long(nv1)*SizeOf(vcr)+2);
          BlockWrite(v,vcr,SizeOf(vcr));
          inc(nv1);
        end;
      end;
      if nv1<>nv then
      begin
        Seek(v,long(nv1)*SizeOf(vcr)+2);
        if pvc then
        begin
          BlockWrite(v,pvcr,SizeOf(vcr));
          inc(nv1);
        end;
        BlockWrite(v,last10,10);
        Seek(v,0);
        BlockWrite(v,nv1,2);
      end;
      CloseData(f);
      CloseData(v);
    end;

  procedure WriteHConfigTxt;
    var t       : text;
        i       : int;
    begin
      if race<>player then Exit;
      Assign(t,addir+'HCONFIG.TXT');
      if mt=mHConfig1 then
      begin
        Writeln('Writing ',addir,'HCONFIG.TXT...');
        Rewrite(t);
      end
      else Append(t);
      if IOResult<>0 then Exit;
      for i:=IIF(mt=mHConfig1,5,2) to mm.lines do Writeln(t,mm.text[i]);
      Close(t);
    end;

  function PurgeUtilData(force: boolean): boolean;
    var uh      : record
                    rtype       : int;
                    rsize       : word;
                  end;
        util_buf: array[1..100] of byte;
        util_ct : Util13Control ABSOLUTE util_buf;
        rcount  : word;
        newpos  : longint;
        byVpa   : boolean;
        current : boolean;
    begin
      PurgeUtilData:=false;
      if (PHOST) or (addon.nu) then Exit; {PHOST does not need this}
      UTIL_DAT:='UTIL'+pls+'.DAT';
      if Exists(UTIL_DAT) then begin
        byVpa:=false;
        {utilX.dat exists. Check if it was created by us so we may delete it.}
        if OpenRW(u,UTIL_DAT,No) then begin
          while (IOResult=0) and (not Eof(u)) do begin
            BlockRead(u,uh,SizeOf(uh),rcount);
            if rcount < SizeOf(uh) then Break;
            newpos := filepos(u) + uh.rsize;
            if (uh.rtype = 13) then begin
              BlockRead(u,util_ct,Sizeof(util_ct));
              if (util_ct.major=0) or (util_ct.minor=0) or (util_ct.game=UtilStr) then
                byVpa:=true;
              current:=util_ct.turn=today;
              Break;
            end;
            seek(u, newpos);
          end;
          CloseData(u);
        end;
        {Delete util.dat if it was created by VPA.}
        if (byVpa and (force or not current)) then begin
          Erase(u);
          PurgeUtilData:=true;
        end;
      end else
        PurgeUtilData:=true;
    end;

  procedure PrepareUtilData;
    var uh      : record
                    rtype       : int;
                    rsize       : word;
                  end;
        util_buf: array[1..100] of byte;
        util_ct : Util13Control ABSOLUTE util_buf;
        rcount  : word;
        newpos  : longint;
    begin
      writeUtilData:=false;
      if (PHOST) or (addon.nu) then Exit; {PHOST does not need this}
      UTIL_DAT:='UTIL'+pls+'.DAT';
      if (PurgeUtilData(true)) then begin
        if OpenW(u,UTIL_DAT,No) then begin
          {OpenW(u,UTIL_DAT,Yes);}
          Writeln('Creating ',addir,UTIL_DAT,'...');
          {Write header.}
          FillChar(util_ct, Sizeof(util_ct), 0);
          util_ct.timestamp:=Stamp;
          util_ct.turn:=today;
          util_ct.player:=race;
          util_ct.major:=0;
          util_ct.minor:=0;
          util_ct.game:=UtilStr;
          uh.rtype:=13; uh.rsize:=SizeOf(util_ct);
          BlockWrite(u,uh,SizeOf(uh));
          BlockWrite(u,util_ct,SizeOf(util_ct));
          writeUtilData:=true;
        end;
      end else
        Writeln('Skipping creation of ',addir,UTIL_DAT,'.');
    end;

  procedure FinishUtilData;
    var uh      : record
                    rtype       : int;
                    rsize       : word;
                  end;
        util_buf: array[1..100] of byte;
        util_ct : Util13Control ABSOLUTE util_buf;
    begin
      if (writeUtilData) then begin
        {close file}
        uh.rtype:=30; uh.rsize:=0;
        BlockWrite(u,uh,SizeOf(uh));
        CloseData(u);
      end;
    end;

  { Write changes to util.dat for THost. }
  procedure StoreUtilData;
    var uh      : record
                    rtype       : int;
                    rsize       : word;
                  end;
        util_buf : array[1..100] of byte;
        util_mexp : Util29MinesExplode ABSOLUTE util_buf;
    procedure StoreRecord(rtype: int; rsize: word);
      begin
        uh.rtype:=rtype; uh.rsize:=rsize;
        BlockWrite(u,uh,SizeOf(uh));
        BlockWrite(u,util_buf,rsize);
      end;
    begin
      if (not writeUtilData) then Exit;
      FillChar(util_buf, Sizeof(util_buf), 0);
      case MsgRType[mt] of
        'U'     : if (mt=mMineExplosion) then begin
                    util_mexp.x1 := x;
                    util_mexp.y1 := y;
                    util_mexp.x2 := x2;
                    util_mexp.y2 := y2;
                    util_mexp.units := units;
                    StoreRecord( 29, SizeOf(util_mexp) );
                  end;
      end;
    end;

  procedure InitRec;
    begin
      with TEnd^.data^ do
      case MsgRType[mt] of
        'P'     : if (id>=1) and (id<=NUM_PLANETS) then
                  begin
                    if planet[id]<>nil
                    then p:=planet[id]^
                    else FillChar(p,SizeOf(p),#$FF);
                    e:=eplan[id];
                    newpln:=newplan[id];
                  end;
        'M'     : if (id>=1) and (id<=500) then
                  begin
                    if mines[id]<>nil then m:=mines[id]^
                    else FillChar(m,SizeOf(m),#$FF);
                    owner:=race;
                  end;
        'I'     : if msgobj<>0 then
                  begin
                    id:=msgobj and LockLo;
                    if (id>=1) and (id<=50) then
                      if ion[id]<>nil then is:=ion[id]^
                                      else FillChar(is,SizeOf(is),#$FF);
                  end;
        'E'     : if (id>=1) and (id<=NUM_PLANETS) then e:=eplan[id];
      end;
    end;

  procedure InitRecU(amt:MsgType; aid:int);
    begin
      mt := amt;
      id := aid;
      InitRec;
    end;

  { write back changes (called via StoreRec or StoreRecU) }
  procedure StoreRecGen(from_msg : boolean);
    var sb      : boolean;
        mexptr  : MineExplosionRecordPtr;
        i       : int;
    begin
      with TEnd^.data^ do 
      case MsgRType[mt] of
        'P'     : if (id>=1) and (id<=NUM_PLANETS) and (owner<>player) and (not IsData[owner]) and
                     ((p.when<>today) or ((p.owner<>player) and not IsData[p.owner])) then
                  begin
                    newplan[id]:=newpln;
                    p.when:=msgdate;
                    if p.when0=-1 then p.when0:=p.when;
                    if newpln and NP_MFD_FCode=0 then p.fcode:=#$FF#$FF#$FF;
                    if (owner=-1) and (newpln and NP_Owner<>0) and
                       not (eplan[id].owner in [0,255]) then owner:=eplan[id].owner;
                    if (Owner <> -1) then begin
                      p.owner:=owner;
                      eplan[id].owner:=owner;
                    end
                    { 4.1.71 (VPA-Linux bb13291): the report names no owner (Super Spy) and the record
                      says ours (or a race we have data of): that is an old turn - forget it, else the
                      planet counts as ours today and the real owner's reports are thrown away }
                    else if (p.owner>=-1) and (p.owner<=RACE_UNKNOWN) and ((p.owner=player) or IsData[p.owner]) then
                      p.owner:=-1;
                    if planet[id]=nil then
                      begin CheckMem(SizeOf(PRec)); New(planet[id]) end;
                    planet[id]^:=p;
                    if from_msg and (mt in [mExploration,mDarkSense]) then
                    begin
                      if (Addon.NU) then sb:=PosInStr(StarBase,mm.text[mm.lines-2])<>0    {At NU Starbase is 2 lines above}
                                    else sb:=PosInStr(StarBase,mm.text[mm.lines])<>0;
                      eplan[id].activity:=(eplan[id].activity and ($FF-EP_Base-EP_NoBase)) or IIF(sb,EP_Base,EP_NoBase);
                      newplan[id]:=newplan[id] or NP_Base;
                    end;
                    msgobj:=id or LockP;
                    DataChg:=Yes;
                  end;
        'M'     : if (id>=1) and (id<=500) then
                  begin
                    {if m.mines=0 then
                    begin
                      if mines[id]<>nil then Dispose(mines[id]);
                    end
                    else begin}
                      m.x:=x; m.y:=y;
                      m.owner:=owner;
                      m.when:=msgdate;
                      if (not (PHOST or Addon.NU)) then begin
                        {check for web mines by distance}
                        if (dist>=0) and (sdist>=0) then
                          if (SweepRange <> WebSweepRange) then
                          begin
                            if (dist-sdist = WebSweepRange) then
                              m.web := m.web or 1;
                          end;
                        {check for web mines by number of units swept}
                        {unfortunately, we don't have the id of the ship that swept...}
                        if (minesDest>=0) and (m.units > 0) then
                          if (minesDest mod SweepRate > 0) and (minesDest mod WebSweepRate = 0) then
                            m.web := m.web or 1;
                      end;
                      if mines[id]=nil then
                        begin CheckMem(SizeOf(MRec)); New(mines[id]) end;
                      mines[id]^:=m;
                      msgobj:=id or LockM;
                    {end;}
                    DataChg:=Yes;
                  end;
        'I'     : if (id>=1) and (id<=50) then
                  begin
                    is.x:=x; is.y:=y;
                    if ion[id]=nil then
                      begin CheckMem(SizeOf(IRec)); New(ion[id]) end;
                    ion[id]^:=is;
                    msgobj:=id or LockI;
                    DataChg:=Yes;
                  end;
        'W'     : if (id>=0) and (id<=199) then
                  begin
                    w.when:=msgdate;
                    w.x:=x; w.y:=y;
                    if worm[id]=nil then
                      begin CheckMem(SizeOf(WRec)); New(worm[id]) end;
                    worm[id]^:=w;
                    msgobj:=id or LockW;
                    DataChg:=Yes;
                  end;
        'E'     : if (id>=1) and (id<=NUM_PLANETS) and
                     (e.owner<>player) and (not IsData[e.owner]) and
                     (owner<>player) and (not IsData[owner]) then
                  begin
                    if mt=mSensorSweep then e.when:=msgdate;
                    if owner<>-1 then
                    begin
                      e.owner:=owner;
                      newplan[id]:=newplan[id] or NP_Owner;
                    end;
                    if mt=mSurrender then
                    begin
                      e.activity:=(e.activity and $FF-EP_NoBase) or EP_Base;
                      newplan[id]:=newplan[id] or NP_Base;
                    end;
                    eplan[id]:=e;
                    if planet[id]<>nil then planet[id]^.owner:=owner;
                    msgobj:=id or LockP;
                    DataChg:=Yes;
                  end;
        'B'     : if (id>=1) and (id<=NUM_PLANETS) and (planet[id]<>nil) then   {4.1.71: VPA-Linux a1b7069}
                  begin                       { Store building bases, Quapla }
                      DataChg:=Yes;
                      CutShipNames(ShipName);                   {ShipName:= Built Ship }                      
                      for i := 1 to NUM_HULLS do 
                          if (Hulls[i].name=ShipName) then break; {i:= Ship ID}
                      PutBuildQ(id,i);                 { Planet id built ship i }
                      if (planet[id]^.fcode[1]='P') and (planet[id]^.fcode[2]='B') and
                      (planet[id]^.fcode[3] in ['1','2','3','4','5','6','7','8','9']) then
                      begin                            { FCode = PBx }
                        i := id;
                        repeat
                          if i=1 then i:=NUM_PLANETS else dec(i);
                          if base[i]<>NIL then begin
                            if i=BuildQ^[0] then PutBuildQ(0,id); { possibly built inline the Q, more checks necessary}
                          end;
                        until (i=id);
                      end else PutBuildQ(0,id);                 { Q-Build: Base-ID stored as last}
{                      writeln('New ship ',ShipName,'(',i,') built at: Base No. ',id);}
                  end;
        { the following three must not happen with from_msg = false }
        'Y','Z','X'     : if race=player then FindVCR(MsgRType[mt]);
        'H'     : begin HConfChg:=Yes; WriteHConfigTxt end;
        '!'     : if RWMode and (mt=mEMail) and (race<>player) and CheckMessageCRC then MergeMessage;
        'U'     : if (mt=mMineExplosion) then
                  begin
                    {writeln('MineExplosion',x);}
                    mexptr:=MineExplosions;
                    while (mexptr^.next<>NIL) do
                      mexptr:=mexptr^.next;
                    if (mexptr^.next=NIL) then begin
                       mexptr^.x1:=x;
                       mexptr^.y1:=y;
                       mexptr^.mid1:=0;
                       mexptr^.x2:=x2;
                       mexptr^.y2:=y2;
                       mexptr^.mid2:=0;
                       mexptr^.units:=units;
                       new(mexptr^.next);
                       mexptr:=mexptr^.next;
                       mexptr^.next:=NIL;
                    end;
                  end;
(*      Add here code to store mineexplosions in memory and permanently
        as messages are not read on each start of vpa. Idea: create an own
        utilx.dat for games without utilx.dat from host? *)
      end;
    end;

  { write back changes after parsing util.dat }
  procedure StoreRecU;
    begin
      StoreRecGen(false);
    end;

  { write back changes after parsing a message }
  procedure StoreRec;
    begin
      StoreRecGen(true);
      if (writeUtilData) then
        StoreUtilData;
      if race=player then
      begin
        if keep then
        begin
          inc(keeplist^[1]);
          keeplist^[1+keeplist^[1]]:=n;
          KeepMark;
        end;
      end;
    end;

  procedure CheckMsgObj;                {    v-race        }
    var t       : byte;                 { (-p6409)         }
        w,lw    : word;                 {   ^ ^^^object id }
        h       : sptr;                 { type             }
        m       : mptr;
    begin
      msgobj:=0;
      if (mm.text[1,1]<>'(') or (not (mm.text[1,2] in ['-','o'])) or (mm.text[1,8]<>')') then Exit;
      t:=Pos(mm.text[1,3],MsgTChar);
      if t=0 then Exit;
      w:=Value(Copy(mm.text[1],5,3));
      if w=0 then Exit;
      lw:=MsgTLock[t];
      if lw=0 then
        if MsgTChar[t]='9' then lw:=IIF(PosInStr(RobStr,mm.text[4])=0,LockP,LockS)
                           else lw:=IIF(PosInStr(PlanStr,mm.text[2])=0,LockS,LockP);
      msgobj:=w or lw;
      if lw=LockS then
      begin
        h:=TEnd^.data^.ship[w];
        if (h=nil) or (h^.when<>today) then msgobj:=0;
      end else
      if lw=LockM then
      begin
        m:=TEnd^.data^.mines[w];
        if (m=nil) or (m^.when<>today) then msgobj:=0;
      end;
    end;

  function WriteFile (fn:filename; fsize:word; txt:boolean) : boolean;
    var pf      : file;
        pp      : ^ByteArr;
        pw,pw1  : word;
        i,i0    : word;
        crlf    : word;
    begin
      WriteFile:=No;
      if not IsSafeTransferName(fn) then       {4.1.73: path parts, executables, game and VPA64 files}
      begin
        Writeln(#7'util.dat file transfer refused: ',fn);
        Writeln('  (',UTIL_DAT,' tried to write a file that could damage the game or the program;',
                ' nothing was written - please tell your game master)');
        GPause:=Yes;
        Exit;
      end;
      Writeln('Writing ',addir,fn,'...');
      if not OpenW(pf,fn,No) then
      begin
        GPause:=Yes;
        Exit;
      end;
      crlf:=$0A0D;
      if MaxAvail>long(fsize) then pw:=fsize else pw:=MaxAvail;
      GetMem(pp,pw);
      while fsize>0 do
      begin
        if pw<=fsize then pw1:=pw else pw1:=fsize;
        BlockRead(f,pp^,pw1);
        if not txt then BlockWrite(pf,pp^,pw1)
        else begin
          i:=0;
          repeat
            i0:=i;
            repeat inc(i) until ((i>pw1) or (pp^[i]=10));
            if i<=pw1 then
            begin
              BlockWrite(pf,pp^[i0+1],i-i0-1);
              BlockWrite(pf,crlf,2);
            end;
          until i>pw1;
        end;
        dec(fsize,pw1);
      end;
      FreeMem(pp,pw);
      CloseData(pf);
      WriteFile:=Yes;
    end;

  {4.1.73: A3 - PHost UTIL.DAT records 1,2,14,15,31,33,38,43,47,48,51,53,58,59.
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
                    rtype       : int;
                    rsize       : word;
                  end;
        ht      : STRec;
        pt      : record
                    id          : int;
                    owner       : int;
                    temp        : int;
                    Nrace       : int;
                    Ngovt       : int;
                    natives     : long;
                    N,T,D,M     : long;
                    colonists   : long;
                    supplies    : long;
                    funds       : long;
                  end;
        wr      : record
                    x,y         : int;
                    mass        : int;
                    stable      : int;
                    id          : int;
                  end;
        fh      : record
                    name        : string[12]; {4.0a5: message format, stays 12}
                    flag        : byte;
                  end;
        lfhn    : byte absolute fh;
        crec    : record
                    stamp       : TimeStamp;
                    turn        : int;
                    race        : int;
                  end;
        util_rc : record
                    sid         : int;
                    flag        : int;
                  end;
        util_exp_entry : record  id, value : int; end;
        abend   : boolean;
        newpos  : longint;
        rcount  : word;
        i,j,k   : int;
        util_buf : array[1..100] of byte;       { allocate some memory }
        util_mf : Util0Minefield ABSOLUTE util_buf;
        util_ds : Util3DarkSense ABSOLUTE util_buf;
        util_ss : Util4SuperSpy  ABSOLUTE util_buf;
        util_ex : Util5Explore   ABSOLUTE util_buf;
        util_scan : Util6Sensor  ABSOLUTE util_buf;
        util_all  : Util22Alliance ABSOLUTE util_buf;
        util_bio  : Util23Bioscan ABSOLUTE util_buf;
        util_mexp : Util29MinesExplode ABSOLUTE util_buf;
        util_pill : Util32Pillage ABSOLUTE util_buf;
        util_batt : Util7Battle  ABSOLUTE util_buf;
        util_bq   : Util39QueueEntry ABSOLUTE util_buf;
        util_drain: Util40WebDrain ABSOLUTE util_buf;
        util_exp  : Util49ShipScore ABSOLUTE util_buf;
        util_sdef : Util57SpecialDef ABSOLUTE util_buf;
        mexptr    : MineExplosionRecordPtr;
        util_ion  : Util17Ionstorm ABSOLUTE util_buf;
        util_surr : Util19Surrender ABSOLUTE util_buf;
        util_rep  : Util56Repair ABSOLUTE util_buf;   {4.1.71}
        rep       : RepairRec;                        {4.1.71}

    {4.1.73: inside ReadUtilData every BlockRead(f,...) reads at most up to the end of the
      current record (newpos) and fills the rest of the structure with zeros: records of older
      PHost versions are shorter than VPA's structures and must not read into the next record.
      The record header itself is read with System.BlockRead.}
    procedure BlockRead (var ff:file; var buf; count:longint);
      var avail : longint;
      begin
        if count<=0 then Exit;
        FillChar(buf,count,0);
        avail:=newpos-FilePos(ff);
        if avail<count then
          if avail>0 then count:=avail else count:=0;
        if count>0 then System.BlockRead(ff,buf,count);
      end;
        
    begin
      UTIL_DAT:='UTIL'+pls+'.DAT';
      if not OpenRW(f,UTIL_DAT,No) then Exit;
      {4.1.71: PHost only - UTIL.DAT read again: its repair reports replace those from the database}
      if (race=player) and PHOST and not Addon.NU then ClearRepairs(TEnd);
      Writeln('Reading ',addir,UTIL_DAT,'...');
      abend:=No;
      msgdate:=today;
      while (not abend) and (IOResult=0) and (not Eof(f)) do
      begin
        System.BlockRead(f,uh,SizeOf(uh),rcount);     {4.1.73: header outside the record limit}
        if rcount < SizeOf(uh) Then Break;
        newpos := filepos(f) + uh.rsize;
        msgvcr:=0;
        id:=0; owner:=-1;
        x:=0; y:=0; x2:=-1; y2:=-1; radius:=-1;
        o:=oNone;
        case uh.rtype of
          0,46   : begin                                 { minefield }
                    BlockRead(f,util_mf,Sizeof(util_mf));
                    InitRecU(mEnemyMines, util_mf.id);
                    x := util_mf.x;
                    y := util_mf.y;
                    owner := util_mf.owner;
                    m.units := util_mf.units;
                    m.web := util_mf.web;
                    StoreRecU;
                  end;
          { 1 - Explosion (can this be done?) }
          { 2 - Mine Hit (not processed by vpa.msg) }
          3     : begin                                 { dark sense }
                    if NewTurn then begin         { only if new infos}
                      BlockRead(f, util_ds, Sizeof(util_ds));
                      InitRecU(mDarkSense, util_ds.pid);
                      owner := util_ds.owner;
                      p.N := util_ds.n; p.Nc := -1;
                      p.T := util_ds.t; p.Tc := -1;
                      p.D := util_ds.d; p.Dc := -1;
                      p.M := util_ds.m; p.Mc := -1;
                      p.funds := util_ds.mc;
                      newpln := newpln OR (NP_Owner OR NP_NTDM_Funds OR NP_Base);
                      with TEnd^.data^ do
                      begin
                         if util_ds.base <> 0 then eplan[id].activity:=eplan[id].activity OR EP_Base
                         else eplan[id].activity:= eplan[id].activity OR EP_NoBase;
                      end;
                      StoreRecU;
                    end;
                  end;
          4     : begin                                 { super spy }
                    BlockRead(f, util_ss, Sizeof(util_ss));
                    InitRecU(mSuperSpy, util_ss.pid);
                    p.mines := util_ss.mines;
                    p.factories := util_ss.factories;
                    p.defense := util_ss.defense;
                    Move(util_ss.fc, p.fcode, 3);
                    p.N := util_ss.n; p.Nc := -1;
                    p.T := util_ss.t; p.Tc := -1;
                    p.D := util_ss.d; p.Dc := -1;
                    p.M := util_ss.m; p.Mc := -1;
                    p.funds := util_ss.mc;
                    if uh.rsize>=SizeOf(util_ss) then           {4.1.73: older PHost: 31 bytes, no supplies}
                    begin
                      p.supplies := util_ss.supplies;
                      newpln := newpln OR (NP_Owner OR NP_NTDM_Funds OR NP_MFD_FCode OR NP_Supplies);
                    end
                    else newpln := newpln OR (NP_Owner OR NP_NTDM_Funds OR NP_MFD_FCode);
                    StoreRecU;
                  end;
          5     : begin                                 { planet visited }
                    BlockRead(f, util_ex, Sizeof(util_ex));
                    InitRecU(mExploration, util_ex.pid);
                    p.climate := 100 - util_ex.temp;
                    p.colonists := util_ex.colonists DIV 100;
                    owner := util_ex.owner;
                    newpln := newpln OR (NP_Climate OR NP_CPop);
                    if uh.rsize>=SizeOf(util_ex) then          {4.1.73: base flag only if the record has it}
                    if (util_ex.base =1) then
                      TEnd^.data^.eplan[util_ex.pid].activity := TEnd^.data^.eplan[util_ex.pid].activity or 128
                      else TEnd^.data^.eplan[util_ex.pid].activity := TEnd^.data^.eplan[util_ex.pid].activity and not 128; {4.1.73: was "and 128"}
                    { Quick-Hack, EP_Base=128 - Base setzen Quapla}
                    StoreRecU;
                  end;
          6     : begin                                  { Sensor Sweep }
                    BlockRead(f, util_scan, Sizeof(util_scan));
                    InitRecU(mSensorSweep, util_scan.pid);
                    owner := util_scan.owner;
                    if (util_scan.activity>=0) and (util_scan.activity<5) then
                     e.activity:=(e.activity and (EP_Base or EP_NoBase)) or (util_scan.activity+1);
                    StoreRecU;
                  end;
          { 7 - VCR }
          7     : begin
                   {$IFDEF VPACC}
                    if word(uh.rsize) > Sizeof(util_batt) then uh.rsize := Sizeof(util_batt);
                    BlockRead(f, util_batt, uh.rsize);
                    AddBattleResult(util_batt, uh.rsize);
                   {$ENDIF}
                  end;
          { 8 - Meteorite. Not handled by VPA.MSG }
          { 9 - Giant meteor. VPA.MSG generates a marker. }
          10    : begin                                 { ship target }
                    BlockRead(f,id,2);
                    BlockRead(f,ht,SizeOf(ht));
                    GetShipTarget(id,h,ht);
                  end;
          11    : begin                                 { base target }
                    BlockRead(f,id,2);
                    BlockRead(f,owner,2);
                    if (owner<>player) and (not IsData[owner]) then
                    with TEnd^.data^ do
                    begin
                      eplan[id].owner:=owner;
                      eplan[id].activity:=EP_Base;
                    end;
                  end;
          12    : begin                                 { planet target }
                    BlockRead(f,pt,SizeOf(pt));
                    if (pt.owner<>player) and (not IsData[pt.owner]) then
                    with TEnd^.data^ do
                    begin
                      if NewTurn then begin   {only new planet data}
                        FillChar(p,SizeOf(p),#$FF);
                        p.when:=today;
                        p.when0:=today;
                        p.owner:=pt.owner;
                        p.climate:=100-pt.temp;
                        p.Nrace:=pt.Nrace;
                        p.Ngovt:=pt.Ngovt;
                        p.natives:=pt.natives div 100;
                        p.N:=pt.N; p.Nc:=-2;
                        p.T:=pt.T; p.Tc:=-2;
                        p.D:=pt.D; p.Dc:=-2;
                        p.M:=pt.M; p.Mc:=-2;
                        p.build:=-2; {for funds}
                        p.colonists:=pt.colonists div 100;
                        p.supplies:=pt.supplies;
                        p.funds:=pt.funds;
                        if (planet[pt.id]<>nil) then with planet[pt.id]^ do begin
                          if Nc>=0 then p.Nc:=Nc;
                          if Tc>=0 then p.Tc:=Tc;
                          if Dc>=0 then p.Dc:=Dc;
                          if Mc>=0 then p.Mc:=Mc;
                          if Nm>=0 then p.Nm:=Nm;
                          if Tm>=0 then p.Tm:=Tm;
                          if Dm>=0 then p.Dm:=Dm;
                          if Mm>=0 then p.Mm:=Mm;
                        end;
                        if planet[pt.id]=nil then
                          begin CheckMem(SizeOf(PRec)); New(planet[pt.id]) end;
                        planet[pt.id]^:=p;
                        eplan[pt.id].owner:=pt.owner;
                        eplan[pt.id].activity:=0;
                        DataChg:=Yes;
                      end;
                    end;
                  end;
          13    : begin
                    BlockRead(f,crec,SizeOf(crec));
                    if (crec.race<>race) or (crec.turn<>today) or
                       (crec.stamp<>Stamp) then
                    begin
                      abend:=Yes;
                      GPause:=true;
                      if (crec.turn<>today) then
                        Writeln(#9'File is from a different turn (', crec.turn, ') - skipping it...')
                      else if (crec.race<>race) then
                        Writeln(#9'File is from a different race (', crec.race, ') - skipping it...')
                      else
                        Writeln(#9'File has wrong time-stamp (', crec.stamp, ') - skipping it...');
                    end;
                    {else Seek(f,FilePos(f)+uh.rsize-SizeOf(crec));}
                  end;
{         14    : begin
                    BlockRead(f,wr,SizeOf(wr));
                    w.when:=today;
                    w.x:=wr.x;
                    w.y:=wr.y;
                    w.mass:=wr.mass;
                    w.stable:=wr.stable;
                    with TEnd^.data^ do
                    begin
                      if worm[wr.id]=nil then
                        begin CheckMem(SizeOf(WRec)); New(worm[wr.id]) end;
                      worm[wr.id]^:=w;
                    end;
                    DataChg:=Yes;
                  end;}
         17    : begin                                 {Ionstorm Quapla}
                    BlockRead(f,util_ion,Sizeof(util_ion));
                    InitRecU(mIonStorm, util_ion.stormid);
                    id := util_ion.stormid;
                    {4.1.80: InitRec knows storms of messages only - the record (with the last positions) from the turn}
                    FillChar(is,SizeOf(is),#$FF);
                    if (id>=1) and (id<=50) then
                      if TEnd^.data^.ion[id]<>nil then is:=TEnd^.data^.ion[id]^;
                    x := util_ion.x; 
                    y := util_ion.y;
                    is.voltage := util_ion.volt;
                    is.heading := util_ion.head;
                    is.warp := util_ion.speed;
                    is.radius := util_ion.radius; radius := util_ion.radius;
                    {is.class := util_ion.class; no class defined in vpadata IREC}
                    if (util_ion.grow <> 0) then is.grow := true else is.grow := false;
                    StoreRecU;
                   end;
          19    : begin          { Surrender } {Take Care PHost < 1.3 only 3 Interger, no baseowner!}
                    BlockRead(f,util_surr,Sizeof(util_surr));
                    TEnd^.data^.eplan[util_surr.bid].activity := TEnd^.data^.eplan[util_surr.bid].activity or 128; 
                    { Quick-Hack, EP_Base=128 - Base setzen Quapla}
                    if (TEnd^.data^.ship[util_surr.sid]<>NIL) and (uh.rsize>=SizeOf(util_surr)) then {4.1.73}
                      TEnd^.data^.ship[util_surr.sid]^.owner := util_surr.baseowner;
                   end;
          22    : if uh.rsize>=22 then begin            { Alliance }
                    {4.1.73: as c2ng udata/parser.cpp processAlliances - the conditional
                     bytes are optional (older PHost: 22 bytes), a level counts by its
                     own bit (0x20 is the main "ally" offer, not needed for a level),
                     conditional only together with the offer. Values as before:
                     2 = offered, 1 = conditional, 0 = none }
                    FillChar(util_all,Sizeof(util_all),0);
                    BlockRead(f,util_all,Min(uh.rsize,Sizeof(util_all)));
                    for i:=0 to 4 do begin
                      k:=1 shl i;
                      for j:=1 to 11 do begin
                        if (util_all[j] and k)<>0 then
                          alliance[i,race,j]:=IIF((util_all[j+22] and k)<>0,1,2)
                        else alliance[i,race,j]:=0;
                        if (util_all[j+11] and k)<>0 then
                          alliance[i,j,race]:=IIF((util_all[j+33] and k)<>0,1,2)
                        else alliance[i,j,race]:=0;
                      end;
                    end;
                    if race=player then begin   {4.1.73: for the diplomacy screen (Alt-D); bit $20 -> pha_Valid}
                      for j:=1 to 11 do begin
                        PAlliance.OfferedTo[j]:=(util_all[j] and $1F) or IIF((util_all[j] and $20)<>0,pha_Valid,0);
                        PAlliance.OfferedFrom[j]:=(util_all[j+11] and $1F) or IIF((util_all[j+11] and $20)<>0,pha_Valid,0);
                        PAlliance.ConditionalTo[j]:=util_all[j+22] and $1F;
                        PAlliance.ConditionalFrom[j]:=util_all[j+33] and $1F;
                      end;
                      PAllyValid:=Yes;
                    end;
                  end;
          54    : if (race=player) and (uh.rsize>=2) then begin   {4.1.73: permanent enemies (PHost 4.0i+)}
                    BlockRead(f,util_buf,2);
                    PEnemies:=util_buf[1] or (word(util_buf[2]) shl 8);
                  end;
          23    : begin                                 { bioscan }
                    BlockRead(f,util_bio,Sizeof(util_bio));
                    InitRecU(mBioScanner, util_bio.pid);
                    p.nrace := util_bio.ntype;
                    if p.nrace<>0 then p.natives:=util_bio.npop div 100;
                    p.climate := 100-util_bio.temp;
                    newpln := newpln or (NP_NRace_NPop or NP_Climate);
                    StoreRecU;
                  end;
          27    : if lookmsg and (race=player) and WriteFile(PCONFIG_SRC,uh.rsize,No) then
                    ReadConfigFile(addir+PCONFIG_SRC,sPHOST);
          29    : begin                                     { Minefield Explosions }
                    BlockRead(f,util_mexp,Sizeof(util_mexp));
                    mexptr:=MineExplosions;
                    while (mexptr^.next<>NIL) do begin
                       if (mexptr^.mid1=util_mexp.mid1) and
                          (mexptr^.mid2=util_mexp.mid2) and
                          (util_mexp.mid1>0) then break;
                       mexptr:=mexptr^.next;
                    end;
                    if (mexptr^.next=NIL) then begin
                       mexptr^.x1:=util_mexp.x1;
                       mexptr^.y1:=util_mexp.y1;
                       mexptr^.mid1:=util_mexp.mid1;
                       mexptr^.x2:=util_mexp.x2;
                       mexptr^.y2:=util_mexp.y2;
                       mexptr^.mid2:=util_mexp.mid2;
                       mexptr^.units:=util_mexp.units;
                       new(mexptr^.next);
                       mexptr:=mexptr^.next;
                       mexptr^.next:=NIL;
                    end;
                  end;
          32    : begin                                     { pillage }
                    BlockRead(f,util_pill,Sizeof(util_pill));
                    InitRecU(mPillage, util_pill.pid);
                    p.natives:=util_pill.natives;
                    if (p.natives=0) then p.nrace:=0;
                    if (p.nrace<0) then p.nrace:=10;
                    newpln := newpln or NP_NRace_NPop;
                    StoreRecU;
                  end;
          34    : if lookmsg and (race=player) and (uh.rsize>=13) then   {4.1.73}
                  begin
                    BlockRead(f,fh.name[1],13); lfhn:=12;
                    while (lfhn>0) and (fh.name[lfhn]=#0) do dec(lfhn);
                    Upper(fh.name);
                    if WriteFile(fh.name,uh.rsize-13,fh.flag and 1=1) then
                    begin
                      if fh.name=PCONFIG_SRC then ReadConfigFile(addir+PCONFIG_SRC,sPHOST);
                      if Pos(fh.name,
'PLANET.NM,STORM.NM,RACE.NM,BEAMSPEC.DAT,TORPSPEC.DAT,ENGSPEC.DAT,HULLSPEC.DAT,TRUEHULL.DAT'
                         )<>0 then LoadPlanetsData;
                    end;
                  end;
          37    : begin
                    while (uh.rsize >= 4) do begin
                      BlockRead(f, util_rc, 4);
                      dec(uh.rsize, 4);
                      if (util_rc.sid > 0) and (util_rc.sid <= NUM_SHIPS) then rcflags[util_rc.sid] := util_rc.flag;
                    end;
                  end;
{$IFDEF VPACC}
          39    : begin
                    while (uh.rsize >= sizeof(util_bq)) do begin
                      BlockRead(f, util_bq, sizeof(util_bq));
                      dec(uh.rsize, sizeof(util_bq));
                      AddBuildQueueEntry(util_bq);
                    end;
                  end;
          52    : begin
                    { FIXME: quick & dirty }
                    if uh.rsize > sizeof(util_buf) then uh.rsize := sizeof(util_buf);
                    if uh.rsize > 0 then begin
                      BlockRead(f, util_buf, uh.rsize);
                      AddShipFunctions(util_buf, uh.rsize);
                    end;
                  end;
{
  procedure GetPBP;
    var j,r     : byte;
    begin
      TEnd^.IsPBP:=Yes;
      FillChar(TEnd^.PBP,SizeOf(PBPList),$FF);
      DataChg:=Yes;
      for j:=1 to 11 do
      begin
        s:=mm.text[k];
        i:=Pos(':',s)+1;
        if i=1 then Exit;
        ls:=i-2; Trim(s);
        if s[ls]='!' then dec(ls);
        if s[ls]='+' then dec(ls);
        RPad(s,12);
        for r:=1 to 11 do
          if s=RaceName[r] then begin TEnd^.PBP[r]:=GetNumber; Break end;
        inc(k);
      end;
    end;

--- Type 51 (Player Score) [PHost 3.4d / 4.0+] ---
+0  50 BYTEs   Name; player-readable description of this score.
+50     WORD    Identifier
                 1      Per-game Score. This is intended to be used by
                        the "main" scoring program in use for this game
                        to report "the score".
                 2      Build points (PAL / PBP)
                 3      Minefields allowed
                 4      Minefields laid
                 5..99  reserved
                 100+   available
                 1000   (c2nu) Military Score
                 1001   (c2nu) Inventory Score
+52     WORD    Turns-over-limit required to win, -1 if not known.
+54     DWORD   Win limit, -1 if none
+58  11 DWORDs  Scores for each player. -1 if not known.
}
          57    : begin
                    BlockRead(f, util_sdef, sizeof(util_sdef));
                    AddSpecialDef(util_sdef);
                  end;
{$ENDIF}
          56    : if (race=player) and PHOST and (not Addon.NU) and (uh.rsize>=SizeOf(util_rep)) then
                  begin                 {4.1.71: repair report (PHost 3.4k/4.0i+), taken from VPA-Linux 56d6239}
                    BlockRead(f,util_rep,SizeOf(util_rep));
                    rep.sid:=util_rep.sid;
                    rep.reason:=util_rep.reason;
                    rep.unitid:=util_rep.repairer_id;
                    rep.damage:=util_rep.damage;
                    rep.crew:=util_rep.crew;
                    AddRepair(TEnd,rep);
                  end;
          40    : begin                       { Web drain complete }
                    BlockRead(f,util_drain,Sizeof(util_drain));
                    if (TEnd^.data^.ship[util_drain.sid]<>NIL) and
                       (Tend^.data^.ship[util_drain.sid]^.fuel<0) then
                      TEnd^.data^.ship[util_drain.sid]^.fuel:=0;
                  end;
          1,2,14,15,31,33,38,43,47,48,51,53,58,59 :
                  ReadUtilA3(uh.rtype,uh.rsize);        {4.1.73: A3, PHost only}
          49, 50: if (lookmsg or UtilXIsPHost) and (uh.rsize>=Sizeof(util_exp)) then begin   {4.1.73; A3: points every start}
                    BlockRead(f, util_exp, Sizeof(util_exp)); 
                    Dec(uh.rsize, Sizeof(util_exp));
                    if (util_exp.id = uscore_Experience) or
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
                                       else PutPlanetExperience(util_exp_entry.id, util_exp_entry.value);
                      end;
                    end;
                  end;
        end;
        seek(f, newpos);
      end;
      CloseData(f);
    end;

    procedure CheckIMSN;
      var       r       : byte;
                stmp    : TimeStamp;
      begin
        if OpenRW(f,VPAMSG_DAT,No) then
        begin
          BlockRead(f,stmp,SizeOf(TimeStamp));
          BlockRead(f,imsn,SizeOf(imsn));
          BlockRead(f,vcrn,SizeOf(vcrn));
          CloseData(f);
          if stmp=Stamp then Exit;
        end;
        OpenW(f,VPAMSG_DAT,Yes);
        BlockWrite(f,Stamp,SizeOf(TimeStamp));
        for r:=1 to 11 do
          if OpenRW(g,'MDATA'+NStr(r)+'.DAT',No) then
          begin
            BlockRead(g,imsn[r],2);
            CloseData(g);
            OpenRW(g,'VCR'+NStr(r)+'.DAT',Yes);
            BlockRead(g,vcrn[r],2);
            CloseData(g);
          end;
        BlockWrite(f,imsn,SizeOf(imsn));
        BlockWrite(f,vcrn,SizeOf(vcrn));
        CloseData(f);
      end;

  procedure MakeMCRC;   { f is already open }
    var i       : int;
    begin
      CheckMem(12*2);
      GetMem(MCRC,12*2);
      MCRC^[1]:=12;
      MCRC^[2]:=2;
      for i:=1 to imsn[player] do
        if ReadMessage(f,i,mm,0,Yes)<>0 then CheckMessageCRC;
    end;

  procedure MakeVCRC;   { f is already open }
    var i       : int;
        vcr     : VCRData;
    begin
      CheckMem(12*2);
      GetMem(VCRC,12*2);
      VCRC^[1]:=12;
      VCRC^[2]:=2;
      Seek(f,2);
      for i:=1 to vcrn[player] do
      begin
        BlockRead(f,vcr,SizeOf(VCRData));
        CheckVcrCRC(vcr);
      end;
    end;

  BEGIN
    if FirstRun and RWMode then
    begin
      CheckIMSN;
      if lookmsg then
      begin
        OpenRW(f,'MDATA'+plstr+'.DAT',Yes);
        BlockWrite(f,imsn[player],2);
        MakeMCRC;
        CloseData(f);
        OpenRW(f,'VCR'+plstr+'.DAT',Yes);
        BlockWrite(f,vcrn[player],2);
        Seek(f,FileSize(f)-10);
        BlockRead(f,s,10);
        Seek(f,long(vcrn[player])*SizeOf(VCRData)+2);
        BlockWrite(f,s,10);
        MakeVCRC;
        CloseData(f);
      end;
    end;

    pls:=NStr(race);

    OpenRW(f,'MDATA'+pls+'.DAT',Yes);
    BlockRead(f,nmes,2);

    if race=player then
    begin
      nmsg[m_In]:=nmes;

      CheckWinPlanMess;
      OpenRW(v,'MESS'+pls+'.DAT',Yes);
      BlockRead(v,nmsg[m_Out],2);
      CloseData(v);

      OpenRW(v,'VCR'+pls+'.DAT',Yes);
      BlockRead(v,nmsg[m_VCR],2);
    end
    else begin
      nmes:=imsn[race];
      if RWMode and lookmsg then MergeVCRs;
    end;
    CloseData(f);

    {if PHOST then ReadUtilData;}
    UtilXBegin;                                         {4.1.73: A3 - util extras of this turn}
    if (race=player) and not Addon.NU then UtilXLoadSkore(race);   {4.1.73: Ufos 101+}
    PurgeUtilData(false);
    ReadUtilData;

    if not lookmsg then
    begin
      if race=player then CloseData(v);
      Exit;
    end;

    if FirstRun then
    begin
      if not ReadConfigFile(addir+VPADATA_INI,sData) then Move(IsData[1],AcceptData[1],11);
      WriteDConfig;

      Writeln('Reading messages...');
      FirstRun:=No;
    end;

    if race=player then OpenW(g,'VPA64MSG'+plstr+'.DAT',Yes);

    if V64('',VPA_MSG)='' then ; {4.0a5: take over an old VPA.MSG}
    Assign(t,VPA_MSG);
    Reset(t);
    if IOResult<>0 then
    begin
      WriteLn('WARNING: Message-File "'+VPA_MSG+'" missing - can not parse messages');
      if race=player then begin CloseData(g); CloseData(v) end;
      GPause:=Yes;
      Exit;
    end;
    Readln(t,s);
    if ((Pos(#10,s)<>0) and (race=player)) then
    begin
        Writeln(#13#10#7'!!! Attention !!!'#13#10,
                'The file ',VPA_MSG,' is a UNIX-style text file!'#13#10,
                'Its format is not readable for most non-UNIX programs, including VPA.'#13#10,
                'The contents of this file are ignored.'#13#10,
                'Please provide a DOS-style version of this file.'#13#10);
        GPause:=Yes;
    end;


    if race=player then
    begin
      klsize:=(nmsg[m_In]+1)*2;
      CheckMem(klsize);
      GetMem(keeplist,klsize);
      keeplist^[1]:=0;

      vlsize:=nmsg[m_VCR];
      CheckMem(vlsize);
      GetMem(vcrlist,vlsize);
      FillChar(vcrlist^,vlsize,0);
    end;

    OpenRW(f,'MDATA'+pls+'.DAT',Yes);
    PrepareUtilData;
    Seek(f,2);
    for n:=1 to nmes do
    begin
      sender:=ReadMessage(f,n,mm,0,Yes);
      CheckMsgObj;
      msgvcr:=0;
      id:=0; owner:=-1;
      dist:=-1; sdist:=-1;
      minesDest:=-1;
      msgdate:=IIF(mm.text[1,2]='o',today-1,today);
      x:=0; y:=0; x2:=-1; y2:=-1; radius:=-1;
      o:=oNone;

      if ExtFeatReadMessagesHook(sender,mm) then Continue;

      mt:=mUnknown;
      Reset(t); l:=0;
      while not Eof(t) do
      begin
        Readln(t,s); inc(l);
        ProcessTabs(s); Trim(s);
        if (ls=0) or (s[1]=';') then Continue;
        Parse(s,s1,' '#9); Upper(s1);
        if s1='MESSAGE' then
        begin
          s1:=LeftWord(s); Upper(s1);
          mt:=MsgType(ItemPos(s1,MsgNames));
          if mt>=mUnknown then
            begin Warning('Unknown message type "'+s1+'"',Yes); Continue end
          else begin
            fl:=MsgFl[mt];
            keep:=No;
            id:=0; owner:=-1;           {4.1.75: as for a fresh message (a failed rule left values)}
            dist:=-1; sdist:=-1; minesDest:=-1;
            x:=0; y:=0; x2:=-1; y2:=-1; radius:=-1;
          end;
        end else
        if mt=mUnknown then Continue else
        if s1='CHECK' then
        begin
          k:=GetLinePos(0,No);
          if k=0 then
            begin mt:=mUnknown; Continue end;
          if ls=0 then Continue;        { no pos and str specified }
          i:=GetLinePos(k,No);
          if i=0 then
            begin mt:=mUnknown; Continue end;
          if lplusk<>0 then k:=lplusk;  {4.1.75: "9+" / "[text]+"}
          if ls=0 then Continue;        { no str specified }
          if PosInStr(s,mm.text[k])<>i then
            begin mt:=mUnknown; Continue end;
        end else
        if s1='KEEP' then begin keep:=Yes; keepstr:=s end else
        if s1='END' then
        begin
          { in "Marker", radius is optional and magic. When there is
            a "radius" tag, we make a RCircle; when there is none - Circle
            fl is set of *missing* tags. }
          if (mt=mMarker) then begin
            if (mfRadius in fl) then begin
              exclude(fl, mfRadius);
              radius := -1;
            end;
            if (mfX2 in fl) or (mfY2 in fl) then begin
              exclude(fl, mfX2);
              exclude(fl, mfY2);
              x2 := -1;
              y2 := -1;
            end;
          end;
          if fl=[] then begin StoreRec; Break end
          else begin
            ls:=0;
            for mfl:=MsgF1 to MsgF2 do
            begin
              ItemStr(MsgFNames,word(mfl),s1);
              if mfl in fl then s:=s+s1+',';
            end;
            dec(ls);
            Warning('Field(s) '+s+' must be defined before END',Yes);
          end;
          mt:=mUnknown;
        end else
        begin
          mfl:=MsgFlds(ItemPos(s1,MsgFNames));
          if (mfl>MsgF2) then begin Warning('Unknown field "' + s1 + '"', Yes); Continue end;
          if not(mfl in fl) then begin Warning('Duplicate field "'+s1+'"',Yes); Continue end;
          fl:=fl-[mfl];
          k:=GetLinePos(0,No);
          if k=0 then
            begin Warning('Bad line number',Yes); Continue end;
          i:=GetLinePos(k,No);
          if i=0 then
            begin Warning('Bad string position',Yes); Continue end;
          if lplusk<>0 then k:=lplusk;  {4.1.75: "9+" / "[text]+"}
          case mfl of
            mfObject    : GetObject;
            mfData      : GetData;
            mfX         : x:=GetNumber;
            mfY         : y:=GetNumber;
            mfX2        : x2:=GetNumber;
            mfY2        : y2:=GetNumber;
            mfId        : begin id:=GetNumber; InitRec end;
            mfOwner     : begin owner:=GetRace;
                                newpln:=newpln or NP_Owner end;
            mfMines     : if MsgRType[mt]='M' then m.units:=GetNumber else
                          if MsgRType[mt]='H' then IsMines:=GetYN else
                          if MsgRType[mt]='U' then units:=GetNumber
                                              else p.mines:=GetNumber;
            mfMinesDest : minesDest:=GetNumber;
            mfDist      : dist:=GetNumber;
            mfSweepDist : sdist:=GetNumber;
            mfWeb       : m.web:=GetWeb;
            mfGather    : dec(m.units,MinL(GetNumber,m.units));
            mfActivity  : e.activity:=(e.activity and (EP_Base or EP_NoBase)) or GetActivity;
            mfRadius    : if mt=mIonStorm then begin InitRec; is.radius:=GetNumber end
                          else radius := GetNumber;
            mfVoltage   : is.voltage:=GetNumber;
            mfHeading   : is.heading:=GetNumber;
            mfWarp      : is.warp:=GetNumber;
            mfGrow      : is.grow:=(LeftWord(Copy(mm.text[k],i,20))=IonGrow[Yes]);
            mfMass      : w.mass:=GetNumber;
            mfStable    : w.stable:=GetStable;
            mfId1       : id1:=GetNumber;
            mfId2       : id2:=GetNumber;
            mfName1     : name1:=GetName;
            mfName2     : name2:=GetName;
            mfName      : begin name1:=GetName; name2:=name1 end;
            mfShipName  : ShipName:=GetShipName;
            mfPlanet    : begin
                            if mt=mSurrender then msgobj:=0; { yes, from text }
                            if (mt=mSpaceDock) and not HeaderPlanetMatches then msgobj:=0;   {4.1.71: VPA-Linux a65026e}
                            id:=GetPlanet;
                            InitRec;
                          end;
            mfClimate   : begin p.climate:=100-GetNumber;
                                newpln:=newpln or NP_Climate end;
            mfClans     : begin p.colonists:=GetNumber;
                                newpln:=newpln or NP_CPop end;
            mfN         : begin
                            if p.Nc=-2 then p.Nc:=GetNumber-p.N   {util.dat}
                            else begin p.N:=GetNumber; p.Nc:=-2 end;
                                     end;
            mfT         : if p.Tc=-2 then p.Tc:=GetNumber-p.T   {util.dat}
                                     else begin p.T:=GetNumber; p.Tc:=-1 end;
            mfD         : if p.Dc=-2 then p.Dc:=GetNumber-p.D   {util.dat}
                                     else begin p.D:=GetNumber; p.Dc:=-1 end;
            mfM         : if p.Mc=-2 then p.Mc:=GetNumber-p.M   {util.dat}
                                     else begin p.M:=GetNumber; p.Mc:=-1 end;
            mfFunds     : begin 
                                if (p.build<>-2) then p.funds:=GetNumber {not from util dat}
                                else p.build:=-1;
                                newpln:=newpln or NP_NTDM_Funds 
                          end;
            mfSupplies  : begin p.supplies:=GetNumber;
                                newpln:=newpln or NP_Supplies end;
            mfFactories : p.factories:=GetNumber;
            mfDefenses  : p.defense:=GetNumber;
            mfFCode     : begin
                            s:=LeftWord(Copy(mm.text[k],i,40));
                            Move(s[1],p.fcode,3);
                            newpln:=newpln or NP_MFD_FCode;
                          end;
            mfNRace     : begin p.nrace:=GetNRace;
                                newpln:=newpln or NP_NRace_NPop end;
            mfNatives   : if p.nrace<>0 then p.natives:=GetNumber div 100;
            mfAlchemy   : Alchemy:=GetYN;
            mfColFB     : ColFBuild:=GetYN;
            mfRobFB     : RobFBuild:=GetYN;
            mfRGA       : RGA:=GetYN;
            mfSuperRefit: SuperRefit:=GetYN;
            mfWebs      : WebMines:=GetYN;
            mfMinRate   : GetRates(MinRate);
            mfTaxRate   : GetRates(TaxRate);
            mfEatSupplies: OverpopulationEatsSupplies:=GetYN;
            mfDetectMine: DetectMineRange:=GetNumber;
            mfNoFuelMove: NoFuelMove:=GetYN;
            mfSweepRate : SweepRate:=GetNumber;
            mfWebSweepRate : WebSweepRate:=GetNumber;
            mfSweepRange: SweepRange:=GetNumber;
            mfWebSweepRange : WebSweepRange:=GetNumber;
            mfFedCrew   : FedCrew:=GetYN;
            mfESBonus   : begin IsESBonus:=GetYN; if not IsESBonus then ESBonus:=0 end;
            mfESRate    : if IsESBonus then ESBonus:=GetNumber;
            mfHiss      : begin IsHiss:=GetYN; if not IsHiss then HissEffect:=0 end;
            mfHissEffect: if IsHiss then HissEffect:=GetNumber;
            mfGravity   : Gravity:=GetYN;
            mfMaxIncome : MaxIncome:=GetNumber;
            mfCloning   : Cloning:=GetYN;
            mfGambling  : Gambling:=GetYN;
            mfChunnel   : Chunnel:=GetYN;
            mfCloakFB   : CloakFuelBurn:=GetNumber;
            mfAssRate   : AssimilationRate:=GetNumber;
            mfCPDamage  : CloakPreventDamage:=GetNumber;
            mfTerraform : Terraformers:=GetYN;
            mfOneEngTow : OneEngineTow:=GetYN;
            mfHyperDrive: HyperDrive:=GetYN;
            mfCDR       : ClimateDeathRate:=GetNumber;
            mfCrystalDesert: CrystalsLikeDesert:=GetYN;
            mfClimateLimits: ClimateLimitsPopulation:=GetYN;
            mfGlory     : GloryDevice:=GetYN;
            mfLoki      : AntiCloak:=GetYN;
            mfAssault   : ImperialAssault:=GetYN;
            mfAdvRef    : AdvancedRefinery:=GetYN;
            mfBioScan   : BioScanners:=GetYN;
            mfRamScoop  : RamScoop:=GetNumber;
            mfVPAExtra   : VPAExtra:=GetYN;
            mfStructDecay : StructureDecay:=GetNumber;
            mfFreeFighter : GetRates(FreeFighters);
            mfMineDecay : MineDecayRate:=GetNumber;
            mfWebDecay  : WebMineDecayRate:=GetNumber;
            mfPBP       : GetPBP;
            mfNClans    : begin
                            p.natives:=GetNumber;
                            if (p.natives=0) then p.nrace:=0;
                            if (p.nrace<0) then p.nrace:=10;
                          end;
          end;
        end;
      end;
      if race=player then
      begin
        BlockWrite(g,msgobj,2);
        BlockWrite(g,msgvcr,2);
      end;
    end;
    Close(t);
    CloseData(f);
    FinishUtilData;
    if race=player then
    begin
      BlockWrite(g,keeplist^[2],keeplist^[1]*2);
      CloseData(g);
    end;
    CloseData(v);

    if race=player then
    begin
      if keeplist^[1]>0 then
      begin
        n:=(keeplist^[1]+1)*2;
        CheckMem(n);
        GetMem(keepmsg,n);
        Move(keeplist^,keepmsg^,n);
        DataChg:=Yes;
      end;
      FreeMem(keeplist,klsize);
    end;

  END;

End.
