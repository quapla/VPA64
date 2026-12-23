{ VPA64 - 64-bit rewrite 2026: (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}
unit Manager;
{ VPA64 4.1.82: the planet manager (Alt-R) - taxes, buildings and friendly codes of the own
  planets.  It takes the place of Randgen and Randmax (Thomas Voigt, Steffen Pietsch, Hantig
  Dacian), whose idea it follows; it is written anew and shares no code with them.

  Taxes: for every planet all taxes are tried for the next turns (dynamic programming over the
  happiness), the plan with the most money is taken.  What a tax does to the happiness, the
  income and the growth is asked from the functions VPA shows everywhere else (NHappyChange,
  CHappyChange, PlanetIncome, NativeGrowth, ColonistGrowth), so planets.nu, PHost and THost
  each get their own rules.  Every turn it is planned again.

  The rules, the planets kept by hand and what was seen at the start of the turn are in
  VPA64MGR<p>.DB in the game directory, the defaults for new games in VPA64MGR.DEF next to
  the program.  randmax.ini is read once, when there is no VPA64MGR<p>.DB yet.

  4.1.83: automatic mode (MgrAuto): everything is set once at the start of a new turn;
  three ways to tax, a start phase for every new planet, assimilation of the Cyborg,
  few factories where natives pay well, starbase defense and fighters. }

interface

uses TPCompat, AuxF, VPAData;

procedure ManagerPages;                      { Alt-R }
procedure MgrTurnStart;                      { after the turn was read: remember the taxes }
function  MgrOn : boolean;                   { the manager is in use in this game }
function  MgrKept (pid:int) : boolean;       { by hand }
procedure MgrToggleKeep (pid:int);
procedure MgrDrawLayer;                      { map layer R }
procedure MgrAuto;                           { 4.1.83: at the start, when the turn is new }
const MgrFresh : boolean = No;               { today's turn is not in the database yet }
function  MgrWord (pid:int) : string;        { 4.1.83: planet screen }

implementation

uses StrF, ptcgraph, Screen, Keyboard, Mouse, ExtFeat, VPA2, VPA3, NuGame, PHDiplo;

const MaxLook = 40;
      MgrTag  : string[8] = 'VPA64MGR';
      MgrVer  = 2;
      HelpMgr = 24;                          { page of VPA64.HLP }
      MNow = 0; MMax = 1; MGrow = 2;         { ways to tax: money now, most money, growth }
      Disc : array [MNow..MGrow] of double = (0.90,1.0,1.0);   { worth of money one turn later; 0.90 gave
                                               the most in the first 20 turns (40 planets calculated) }

type  TRules  = record
                  nTax,nEarly           : boolean;
                  nLook,nGrow,nFull,
                  nMax,nMin             : int;
                  cTax                  : boolean;
                  cFrom                 : longint;
                  cGrow,cFull,cMax      : int;
                  bOn                   : boolean;
                  bF1,bM1,bD1           : int;
                  bF,bD                 : int;       { -1 = as many as possible }
                  bMode                 : int;       { mines: 0 none, 1 number, 2 as many as possible, 3 empty by turn }
                  bM,bT                 : int;
                  bLeave                : longint;
                  bSell                 : boolean;
                  fNew                  : boolean;
                  fList                 : string[100];
                  rv                    : byte;      { 4.1.83: 0 = rules of 4.1.82 }
                  auto                  : boolean;
                  nStart,nSM,nMeth      : int;       { first turns of a planet, way to tax then and later }
                  cStart,cSM,cMeth      : int;
                  bRich                 : int;       { few factories and mines from this money for 1 percent, 0 = off }
                  bSellN                : longint;   { sell the supplies above, -1 = no }
                  bbD,bbF               : int;       { starbase: defense posts, fighters }
                  free                  : array [1..40] of byte;
                end;
      TFile   = record
                  tag                   : string[8];
                  ver                   : int;
                  rules                 : TRules;
                  baseTurn              : int;       { taxes at the first start in this turn }
                  setTurn               : int;       { taxes set by the manager in this turn }
                  codeTurn              : int;       { friendly codes made in this turn }
                  keep                  : array [1..NUM_PLANETS] of boolean;
                  baseN,baseC,setN,setC : array [1..NUM_PLANETS] of shortint;
                  { 4.1.83 }
                  autoTurn              : int;       { last turn the automatic mode has seen }
                  autoN                 : int;       { planets it changed then }
                  first                 : array [1..NUM_PLANETS] of int;       { turn the planet became ours }
                  meth                  : array [1..NUM_PLANETS] of shortint;  { 0 = by the rules, else way + 1 }
                  baseF,baseM,baseD,
                  setF,setM,setD        : array [1..NUM_PLANETS] of int;
                end;
      TPlan   = record
                  id                    : int;
                  kept,hand,sel,nat     : boolean;
                  n0,n1,c0,c1           : int;       { taxes at the start of the turn and planned }
                  nowN,nowC,nowF,nowM,nowD : int;       { 4.1.83: as they are now }
                  way                   : int;       { way to tax the natives }
                  startOf               : int;       { turn of the start phase, 0 = over }
                  incC                  : longint;
                  bd0,bd1,bf0,bf1       : int;       { starbase }
                  redo,stay,own         : boolean;   { plan from the start of the turn; leave as it is; tax by the user }
                  pT,pD,pM              : longint;   { minerals after building }
                  h0,h1,ch0,ch1         : int;       { happiness now and after the turn }
                  inc0,inc1             : longint;
                  f0,m0,d0,f1,m1,d1     : int;
                  sup,fund              : longint;   { after building }
                  capped                : boolean;   { the clans limit the natives' money }
                  look                  : int;
                  path                  : array [1..MaxLook] of byte;
                  mc                    : array [1..MaxLook] of int;
                  eq                    : int;       { highest tax that keeps the happiness }
                  eqMC                  : longint;
                  cp1,cnK,cnT             : int;       { colonists: the next other tax and in how many turns }
                end;
      TPlans  = array [1..NUM_PLANETS] of TPlan;
      TTab    = array [0..100] of longint;
      TDTab   = array [0..100] of int;
      TKTab   = array [1..MaxLook] of TTab;

var   MF        : TFile;
      Have     : boolean;          { VPA64MGR<p>.DB is there }
      Loaded   : boolean;
      PLA       : ^TPlans;
      PN       : int;              { plans }
      Sum0,Sum1: longint;
      Rnd      : boolean;          { page 5: new codes with the next Enter }
      Resume   : boolean;          { back from the map: the page as it was }
      ResTurn  : int;
      CurP     : int;
      Imported : int;              { lines taken from randmax.ini, -1 = none }
      Take     : array [1..NUM_PLANETS] of boolean;    { 4.1.83: take the plan although changed by hand }
      Undone   : boolean;          { put back what was built this turn before planning }
      KT       : ^TKTab;           { Cyborg: money by turn }

{ --------------------------------------------------------------- file }

function FName : string;
  begin
    FName:=addir+'VPA64MGR'+plstr+'.DB';
  end;

function ProgDir : string;
  var s : string;
  begin
    s:=ParamStr(0);
    while (s<>'') and not (s[Length(s)] in ['\',':','/']) do Delete(s,Length(s),1);
    ProgDir:=s;
  end;

function DName : string;
  begin
    DName:=ProgDir+'VPA64MGR.DEF';
  end;

procedure NewRules (var r:TRules);           { what 4.1.82 did not know }
  begin
    with r do
    begin
      rv:=1; auto:=Yes;
      nStart:=15; nSM:=MNow; nMeth:=MMax;
      cStart:=15; cSM:=MMax; cMeth:=MMax;       { taxes slow down the growth, clans are worth more at first }
      bRich:=170;
      if bSell then bSellN:=0 else bSellN:=-1;
      bbD:=0; bbF:=0;
    end;
  end;

procedure DefaultRules (var r:TRules);
  begin
    FillChar(r,SizeOf(r),0);
    with r do
    begin
      nTax:=Yes; nEarly:=Yes; nLook:=12; nGrow:=40; nFull:=40; nMax:=100; nMin:=1;
      cTax:=Yes; cFrom:=1000; cGrow:=70; cFull:=40; cMax:=100;
      bOn:=Yes; bF1:=15; bM1:=20; bD1:=15; bF:=-1; bD:=21; bMode:=3; bM:=100; bT:=60;
      bLeave:=0; bSell:=No;
      fNew:=Yes; fList:='NUK ATT PB? mf? bum dmp con noc NTP HYP lfm gs? bd? ###';
    end;
    NewRules(r);
  end;

function Sane (var r:TRules) : boolean;
  begin
    with r do
      Sane:=(nLook in [1..MaxLook]) and (nGrow in [0..100]) and (nFull in [0..100]) and (nMax in [0..100]) and
            (nMin>=0) and (cGrow in [0..100]) and (cFull in [0..100]) and (cMax in [0..100]) and
            (bMode in [0..3]) and (Length(fList)<=100) and
            (nSM in [0..2]) and (nMeth in [0..2]) and (cSM in [0..2]) and (cMeth in [0..2]) and
            (nStart>=0) and (cStart>=0) and (bRich>=0) and (bSellN>=-1) and (bbD>=0) and (bbF>=0);
  end;

function ReadRules : boolean;                { the defaults of the user, else those of VPA64 }
  var g : file;
      r : TRules;
      n : longint;
      t : string[8];
      ok : boolean;
  begin
    ReadRules:=No;
    DefaultRules(MF.rules);
    Assign(g,DName); FileMode:=0; Reset(g,1);
    if IOResult<>0 then Exit;
    if FileSize(g)=SizeOf(t)+SizeOf(r) then
    begin
      BlockRead(g,t,SizeOf(t),n); BlockRead(g,r,SizeOf(r),n);
      ok:=(IOResult=0) and (t=MgrTag);
      if ok and (r.rv=0) then NewRules(r);
      if ok and Sane(r) then begin MF.rules:=r; ReadRules:=Yes end;
    end;
    Close(g); if IOResult=0 then ;
  end;

procedure WriteDefaults;
  var g : file;
      t : string[8];
  begin
    Assign(g,DName); FileMode:=2; Rewrite(g,1);
    if IOResult<>0 then Exit;
    t:=MgrTag;
    BlockWrite(g,t,SizeOf(t)); BlockWrite(g,MF.rules,SizeOf(MF.rules));
    Close(g); if IOResult=0 then ;
  end;

procedure SaveF;
  var g,o : file;
      ok  : boolean;
  begin
    if not RWMode then Exit;
    MF.tag:=MgrTag; MF.ver:=MgrVer;
    Assign(g,FName+'.new'); FileMode:=2; Rewrite(g,1);
    if IOResult<>0 then Exit;
    BlockWrite(g,MF,SizeOf(MF));
    ok:=IOResult=0;
    Close(g); if IOResult<>0 then ok:=No;
    if not ok then begin Erase(g); if IOResult=0 then ; Exit end;
    Assign(o,FName); Erase(o); if IOResult=0 then ;
    Rename(g,FName);
    if IOResult=0 then Have:=Yes;
  end;

procedure LoadF;
  var g : file;
      n,old : longint;
      i : int;
  begin
    if Loaded then Exit;
    Loaded:=Yes; Have:=No; Imported:=-1;
    FillChar(MF,SizeOf(MF),0);
    Assign(g,FName); FileMode:=0; Reset(g,1);
    if IOResult=0 then
    begin
      old:=PChar(@MF.autoTurn)-PChar(@MF);            { the file of 4.1.82 ends here }
      if (FileSize(g)=SizeOf(MF)) or (FileSize(g)=old) then
      begin
        n:=FileSize(g);
        BlockRead(g,MF,n,n);
        Have:=(IOResult=0) and (MF.tag=MgrTag) and (MF.ver in [1,MgrVer]);
        if Have and (MF.ver=1) then
        begin
          NewRules(MF.rules);
          for i:=1 to NUM_PLANETS do
          begin
            MF.baseF[i]:=-1; MF.baseM[i]:=-1; MF.baseD[i]:=-1;
            MF.setF[i]:=-1; MF.setM[i]:=-1; MF.setD[i]:=-1;
          end;
          MF.ver:=MgrVer;
        end;
        if Have then Have:=Sane(MF.rules);
      end;
      Close(g); if IOResult=0 then ;
    end;
    if not Have then
    begin
      FillChar(MF,SizeOf(MF),0);
      if ReadRules then ;
    end;
  end;

procedure MgrTurnStart;
  var i : int;
      p : pptr;
  begin
    LoadF;
    if (TEnd=nil) or (TEnd^.data=nil) or (MF.baseTurn=today) then Exit;
    MF.baseTurn:=today;
    for i:=1 to NUM_PLANETS do
    begin
      p:=TEnd^.data^.planet[i];
      MF.baseN[i]:=-1; MF.baseC[i]:=-1;
      MF.baseF[i]:=-1; MF.baseM[i]:=-1; MF.baseD[i]:=-1;
      if p<>nil then
        if (p^.owner=player) and (p^.when=today) then
        begin
          MF.baseN[i]:=p^.Ntax; MF.baseC[i]:=p^.Ctax;
          MF.baseF[i]:=p^.factories; MF.baseM[i]:=p^.mines; MF.baseD[i]:=p^.defense;
          if (MF.first[i]=0) and (MF.autoTurn>0) then MF.first[i]:=today;
          Continue;
        end;
      MF.first[i]:=0; MF.meth[i]:=0;
    end;
    if Have then SaveF;
  end;

{ 4.1.83: how long the planets are ours, from the turns in the database (once in a game) }
procedure FindFirst;
  var i,t  : int;
      r    : tptr;
      had  : boolean;
      open_ : array [1..NUM_PLANETS] of boolean;
      some : boolean;
  begin
    for i:=1 to NUM_PLANETS do
    begin
      open_[i]:=No;
      if (MF.first[i]=0) and (TEnd^.data^.planet[i]<>nil) then
        with TEnd^.data^.planet[i]^ do open_[i]:=(owner=player) and (when=today);
      if open_[i] then MF.first[i]:=today;
    end;
    t:=today;
    repeat
      Dec(t);
      r:=TSearch(t);
      if (r=nil) or (today-t>40) then Break;
      had:=r^.data<>nil;
      if not had then if not LoadTurnData(r) then Break;
      some:=No;
      for i:=1 to NUM_PLANETS do
        if open_[i] then
        begin
          open_[i]:=No;
          if r^.data^.planet[i]<>nil then
            if (r^.data^.planet[i]^.owner=player) and (r^.data^.planet[i]^.when=t) then
            begin open_[i]:=Yes; MF.first[i]:=t; some:=Yes end;
        end;
      if not had then DisposeTurnData(r);
    until not some;
  end;

function MgrOn : boolean;
  begin
    LoadF;
    MgrOn:=Have;
  end;

function MgrKept (pid:int) : boolean;
  begin
    MgrKept:=(pid>=1) and (pid<=NUM_PLANETS) and MF.keep[pid];
  end;

procedure MgrToggleKeep (pid:int);
  begin
    if (pid<1) or (pid>NUM_PLANETS) or SimBlock then Exit;
    MF.keep[pid]:=not MF.keep[pid];
    SaveF;
  end;

function MgrWord (pid:int) : string;
  begin
    if not MF.rules.auto then MgrWord:='all manual' else
    if MgrKept(pid) then MgrWord:='manual' else MgrWord:='automatic';
  end;

{ --------------------------------------------------------------- randmax.ini }

procedure Import;
  var t        : text;
      line,o,r : AnsiString;
      sec,i,k,id,cnt : int;
      w        : string;
      first    : boolean;
      list     : string;
      list3    : string;
  function NextWord (var a:AnsiString) : string;
    var j : int;
    begin
      while (a<>'') and (a[1] in [' ',#9]) do Delete(a,1,1);
      j:=1;
      while (j<=Length(a)) and not (a[j] in [' ',#9]) do Inc(j);
      NextWord:=Copy(a,1,j-1); Delete(a,1,j-1);
    end;
  function Num (const s:string; def:int) : int;
    var v,c : int;
    begin
      Val(s,v,c);
      if (s='') or (c<>0) then Num:=def else Num:=v;
    end;
  procedure Orders (a:AnsiString);
    var fSeen,mSeen,dSeen : boolean;
        v : int;
    begin
      fSeen:=No; mSeen:=No; dSeen:=No;
      with MF.rules do
      begin
        nTax:=No; cTax:=No; bF1:=0; bM1:=0; bD1:=0; bF:=0; bMode:=0; bD:=0;
        repeat
          w:=NextWord(a);
          if w='' then Break;
          v:=Num(Copy(w,2,9),-1);
          case w[1] of
            'f' : begin if fSeen or (v<0) then bF:=v else bF1:=v; fSeen:=Yes end;
            'm' : begin
                    if mSeen or (v<0) then begin if v<0 then bMode:=2 else begin bMode:=1; bM:=v end end else bM1:=v;
                    mSeen:=Yes;
                  end;
            'd' : begin if dSeen or (v<0) then bD:=v else bD1:=v; dSeen:=Yes end;
            'n','t' : nTax:=Yes;
            'c','a' : cTax:=Yes;
            's' : bSellN:=MaxL(v,0);
            'b' : begin
                    v:=Num(Copy(w,3,9),-1);
                    if w[2]='d' then begin if v<0 then bbD:=200 else bbD:=v end
                    else if w[2]='f' then begin if v<0 then bbF:=60 else bbF:=v end;
                  end;
          end;
        until No;
        if bF=0 then bF:=bF1;
        if bD=0 then bD:=bD1;
        if (bMode=0) and (bM1>0) then begin bMode:=1; bM:=bM1 end;
      end;
    end;
  begin
    Imported:=-1;
    Assign(t,addir+'randmax.ini'); FileMode:=0; Reset(t);
    if IOResult<>0 then Exit;
    cnt:=0; sec:=1; first:=Yes; list:='';
    while not Eof(t) do
    begin
      ReadLn(t,line);
      if IOResult<>0 then Break;
      if Copy(line,1,3)='***' then begin Inc(sec); Continue end;
      o:=line; r:='';
      i:=Pos('#',o); k:=Pos(';',o);
      if (i=0) or ((k>0) and (k<i)) then i:=k;
      if i>0 then begin r:=Copy(o,i+1,255); o:=Copy(o,1,i-1) end;
      while (r<>'') and (r[1] in [' ',#9]) do Delete(r,1,1);
      case sec of
        1 : begin
              w:=NextWord(o);
              if w='' then Continue;
              Inc(cnt);
              if LowerCase(w)='default' then w:='NUK ATT PB? mf? bum dmp con noc ###';
              if Length(list)+Length(w)+1<=100 then
              begin
                if list<>'' then list:=list+' ';
                list:=list+w;
              end;
            end;
        2 : begin
              w:=NextWord(o);
              if w='' then Continue;
              id:=Num(w,-1);
              if id=0 then begin Orders(o); Inc(cnt) end
              else if (id>=1) and (id<=NUM_PLANETS) then
                if (LowerCase(Copy(r,1,4))='keep') or (LowerCase(Copy(r,1,4))='fest') then
                begin MF.keep[id]:=Yes; Inc(cnt) end;
            end;
        3 : begin
              w:=LowerCase(NextWord(o));
              list3:=LowerCase(NextWord(o)); i:=Num(list3,-1);
              with MF.rules do
              begin
                k:=cnt; Inc(cnt);
                if (w='nth') and (i in [0..100]) then nFull:=i
                else if (w='cth') and (i in [0..100]) then cFull:=i
                else if (w='mnt') and (i in [0..100]) then nMax:=i
                else if (w='mct') and (i in [0..100]) then cMax:=i
                else if ((w='ctx') or (w='cts')) and (i>0) then cFrom:=IIF(i<=10,1,0)*longint(i)*10000+IIF(i<=10,0,1)*longint(i)
                else if ((w='mcc') or (w='cmp')) and (i>0) then cFrom:=i
                else if (w='not') and (list3='no') then nMeth:=MGrow
                else if (w='cot') and (list3='no') then cMeth:=MGrow
                else if (w='mnm') and (i>=0) and (i<=50) then nMin:=i
                else if (w='rno') and (list3<>'no') then fNew:=No
                else if (w='ssp') and (list3<>'no') then bSellN:=MaxL(i,0)
                else cnt:=k;
              end;
            end;
      end;
    end;
    Close(t); if IOResult=0 then ;
    if list<>'' then MF.rules.fList:=list;
    Imported:=cnt;
  end;

{ --------------------------------------------------------------- the plan }

function OwnPlanet (i:int) : boolean;
  var p : pptr;
  begin
    OwnPlanet:=No;
    p:=TTurn^.data^.planet[i];
    if p=nil then Exit;
    with p^ do
      OwnPlanet:=(owner=player) and (when=today) and (colonists>0) and (Ctax>=0) and (Cstat>=0) and
                 (mines>=0) and (factories>=0) and (defense>=0) and (supplies>=0) and (funds>=0) and
                 (climate>=0) and (climate<=100);
  end;

{ only what lasts: ships that lower the happiness once (pillage, ground attack) are left out }
procedure Lasting (id:int);
  begin
    if GetShipsOverPlanet(id,2)=0 then ;
    GSOP[4]:=0; GSOP[5]:=0;
  end;

procedure PlanBuild (p:pptr; id:int; var q:TPlan);
  var f,m,d,k,need,turns : int;
      su,fu : longint;
      big : boolean;
      lim : longint;
      room : longint;                                       { 4.1.83: factories and mines that cost no tax }
  procedure Buy (var cur:int; want,most,cost:int; limited:boolean);
    var n : longint;
    begin
      if want<0 then n:=most else n:=Min(want,most);
      n:=n-cur;
      if limited then n:=MinL(n,room);
      if n<=0 then Exit;
      if ADDON.NUNS then n:=MinL(n,(fu-MF.rules.bLeave) div (cost+1))
      else n:=MinL(MinL(n,su),(fu+su-MF.rules.bLeave) div (cost+1));
      if n<=0 then Exit;
      if ADDON.NUNS then fu:=fu-n*(cost+1)
      else begin
        su:=su-n; fu:=fu-n*cost;
        if fu<0 then begin su:=su+fu; fu:=0 end;            { supplies are sold }
      end;
      cur:=cur+n;
      if limited then room:=room-n;
    end;
  function RichRoom : longint;       { natives that pay well: how many more factories and mines cost no percent }
    var sv   : PRec;
        e,j  : int;
        a,b  : longint;
    function Steady (n:int) : int;                          { highest tax that keeps the happiness }
      var t : int;
      begin
        p^.factories:=n; p^.mines:=0;
        t:=MF.rules.nMax;
        repeat
          p^.Ntax:=t;
          if (t=0) or (NHappyChange(id,No)>=0) then Break;
          Dec(t);
        until No;
        Steady:=t;
      end;
    begin
      RichRoom:=30000;
      if not q.nat or (MF.rules.bRich=0) or not MF.rules.nTax or (Race[player]=6) then Exit;
      sv:=p^;
      Lasting(id);
      p^.Nstat:=50;
      e:=Steady(f+m);
      if e>0 then
      begin
        p^.Nstat:=200; p^.Cstat:=200; p^.Ctax:=0;
        p^.Ntax:=e; a:=PlanetIncome(p,id,No);
        p^.Ntax:=e-1; b:=PlanetIncome(p,id,No);
        if a-b>=MF.rules.bRich then
        begin
          p^.Nstat:=50; j:=0;
          while (j<700) and (Steady(f+m+j+1)>=e) do Inc(j);
          RichRoom:=j;
        end;
      end;
      p^:=sv;
      GSOP[1]:=0;
    end;
  procedure Pay (n,cost:longint);                           { money for the starbase }
    begin
      fu:=fu-n*cost;
      if fu<0 then begin su:=su+fu; fu:=0 end;
    end;
  procedure BuildBase;                                      { 4.1.83 }
    var b : bptr;
        c : TFullPrice;
        n,mo : longint;
    begin
      b:=TTurn^.data^.base[id];
      if b=nil then Exit;
      if b^.owner<>player then Exit;
      with MF.rules do
      begin
        n:=Min(bbD,NuMaxBaseDef(id,player))-b^.defense;
        mo:=fu; if not ADDON.NUNS then mo:=mo+su;
        n:=MinL(MinL(n,q.pD),(mo-bLeave) div mfdCost[_Defense]);
        if n>0 then begin q.bd1:=b^.defense+n; q.pD:=q.pD-n; Pay(n,mfdCost[_Defense]) end;
        GetFighterCost(player,c);
        n:=Min(bbF,NuMaxBaseFig(id,player))-b^.fighters;
        mo:=fu; if not ADDON.NUNS then mo:=mo+su;
        if c.MC>0 then n:=MinL(n,(mo-bLeave) div c.MC);
        if c.Tri>0 then n:=MinL(n,q.pT div c.Tri);
        if c.Dur>0 then n:=MinL(n,q.pD div c.Dur);
        if c.Mol>0 then n:=MinL(n,q.pM div c.Mol);
        if c.Supplies>0 then n:=0;
        if n>0 then
        begin
          q.bf1:=b^.fighters+n; Pay(n,c.MC);
          q.pT:=q.pT-n*c.Tri; q.pD:=q.pD-n*c.Dur; q.pM:=q.pM-n*c.Mol;
        end;
      end;
    end;
  function Need1 (core:longint; dens:int) : int;            { mines that empty this mineral in time }
    var k,m0 : int;
        r    : longint;
    begin
      Need1:=0;
      if (core<=0) or (dens<=0) then Exit;
      m0:=p^.mines;
      k:=0;
      repeat
        Inc(k);
        p^.mines:=k;
        r:=longint(MiningRate(p,1000000000,dens,nil))*turns;
      until (r>=core) or (k>=MaxPlanetStruct(p,200));
      p^.mines:=m0;
      Need1:=k;
    end;
  function DiskStay (k:int) : longint;                      { clans that stay on a planetoid with k more factories }
    var c,s,g,di,ea : longint;
        n : int;
    begin
      c:=p^.colonists; s:=su-k; g:=f+k;
      for n:=1 to 100 do
      begin
        if c<=lim then Break;
        if g>c then g:=c;
        s:=s+g;
        NuOverpop(c,lim,s,di,ea);
        s:=s-ea; c:=c-di;
      end;
      DiskStay:=c;
    end;
  begin
    f:=p^.factories; m:=p^.mines; d:=p^.defense;
    su:=p^.supplies; fu:=p^.funds;
    room:=30000; big:=Yes;
    q.bd0:=0; q.bf0:=0;
    if TTurn^.data^.base[id]<>nil then
      with TTurn^.data^.base[id]^ do if owner=player then begin q.bd0:=defense; q.bf0:=fighters end;
    q.bd1:=q.bd0; q.bf1:=q.bf0;
    q.pT:=p^.T; q.pD:=p^.D; q.pM:=p^.M;
    if q.redo then                            { 4.1.83: plan from the start of the turn, take back what was built }
    begin
      if ADDON.NUNS then
        fu:=fu+longint(f-q.f0)*(mfdCost[_Factory]+1)+longint(m-q.m0)*(mfdCost[_Mine]+1)+longint(d-q.d0)*(mfdCost[_Defense]+1)
      else begin
        su:=su+(f-q.f0)+(m-q.m0)+(d-q.d0);
        fu:=fu+longint(f-q.f0)*mfdCost[_Factory]+longint(m-q.m0)*mfdCost[_Mine]+longint(d-q.d0)*mfdCost[_Defense];
      end;
      f:=q.f0; m:=q.m0; d:=q.d0;
    end;
    if not q.stay then
    begin
      if MF.rules.bOn then
      begin
      if ADDON.NU then
        if NuPlanetoid(id) then
        begin
          lim:=NuPlanetoidMaxFor(id,Race[player]);
          big:=p^.colonists<=lim;
        end;
      if not big then
      begin
        need:=0;
        for k:=1 to Min(MaxPlanetStruct(p,100)-f,MinL(su,(fu+su) div 4)) do
          if DiskStay(k)>DiskStay(need) then need:=k;
        Buy(f,f+need,MaxPlanetStruct(p,100),mfdCost[_Factory],No);
      end
      else with MF.rules do
      begin
        Buy(f,bF1,MaxPlanetStruct(p,100),mfdCost[_Factory],No);
        Buy(m,bM1,MaxPlanetStruct(p,200),mfdCost[_Mine],No);
        Buy(d,bD1,MaxPlanetStruct(p,50),mfdCost[_Defense],No);
        room:=RichRoom;
        Buy(f,bF,MaxPlanetStruct(p,100),mfdCost[_Factory],Yes);
        case bMode of
          1 : Buy(m,bM,MaxPlanetStruct(p,200),mfdCost[_Mine],Yes);
          2 : Buy(m,-1,MaxPlanetStruct(p,200),mfdCost[_Mine],Yes);
          3 : begin
                turns:=Max(1,bT-today);
                need:=Max(Max(Need1(p^.Nc,p^.Nm),Need1(p^.Tc,p^.Tm)),Max(Need1(p^.Dc,p^.Dm),Need1(p^.Mc,p^.Mm)));
                Buy(m,need,MaxPlanetStruct(p,200),mfdCost[_Mine],Yes);
              end;
        end;
        Buy(d,bD,MaxPlanetStruct(p,50),mfdCost[_Defense],No);
      end;
      end;
      if (MF.rules.bbD>0) or (MF.rules.bbF>0) then BuildBase;
      with MF.rules do
        if big and (bSellN>=0) and (su>bSellN) and not ADDON.NUNS then begin fu:=fu+su-bSellN; su:=bSellN end;
    end;
    q.f1:=f; q.m1:=m; q.d1:=d; q.sup:=su; q.fund:=fu;
  end;

{ best taxes for the next turns: inc_ = money, dh = change of the happiness, gr = growth in
  clans by tax; rate = money one clan more brings in a turn, lvl = lowest happiness,
  dsc = worth of money one turn later; KT = money by turn, where the natives vanish }
procedure Best (var inc_:TTab; var dh:TDTab; var gr:TTab; rate,dsc:double; h0,look,most,least,lvl:int;
                var path:array of byte);
  var V,W   : array [0..100] of double;
      A     : array [1..MaxLook,0..100] of byte;
      cand  : array [1..101] of int;
      cn,k,h,h2,t,i,bt : int;
      x,bv  : double;
      money : longint;
      ok    : boolean;
  begin
    cn:=0;
    for t:=0 to most do
    begin
      ok:=(t=0) or (inc_[t]>=longint(least)*t);
      if ok and (t>0) then              { more money than every lower tax, else it is of no use }
        for i:=1 to cn do if (cand[i]>0) and (inc_[cand[i]]>=inc_[t]) then ok:=No;
      if ok and (t>0) and (inc_[t]<=0) then ok:=No;
      if ok then begin Inc(cn); cand[cn]:=t end;
    end;
    { of the taxes with the same change of the happiness the highest money is enough (tax 0 stays: growth) }
    for i:=cn-1 downto 2 do
      if dh[cand[i]]=dh[cand[i+1]] then
      begin
        for k:=i to cn-1 do cand[k]:=cand[k+1];
        Dec(cn);
      end;
    for h:=0 to 100 do V[h]:=0;
    for k:=look downto 1 do
    begin
      for h:=0 to 100 do
      begin
        bv:=-1; bt:=0;
        for i:=1 to cn do
        begin
          t:=cand[i];
          if (h<30) and (t>0) then Continue;                { no taxes from the unhappy }
          h2:=Min(100,h+dh[t]);
          if (h2<lvl) and ((t>0) and (h2<=h)) then Continue;
          if h2<0 then h2:=0;
          x:=dsc*V[h2];
          if KT<>nil then money:=KT^[k][t] else money:=inc_[t];
          if h2>=31 then x:=x+money;
          if h2>=70 then x:=x+gr[t]*rate*(look-k);
          if x>bv+0.001 then begin bv:=x; bt:=t end;
        end;
        W[h]:=bv; A[k,h]:=bt;
      end;
      V:=W;
    end;
    h:=Max(0,Min(100,h0));
    for k:=1 to look do
    begin
      path[k-1]:=A[k,h];
      h:=Max(0,Min(100,h+dh[A[k,h]]));
    end;
  end;

var   KTab    : TKTab;
      KGone   : boolean;                                    { no natives left at the end }

procedure Tables (p:pptr; id:int; nat:boolean; ntaxNow,look:int; var inc_:TTab; var dh:TDTab; var gr:TTab);
  var t,k : int;
      n,c,a : longint;
      l0,tmp : longint;
      sv : PRec;
  begin
    sv:=p^;
    Lasting(id);
    p^.Nstat:=50; p^.Cstat:=50;
    for t:=0 to 100 do
      if nat then begin p^.Ntax:=t; dh[t]:=NHappyChange(id,No) end
      else begin p^.Ctax:=t; dh[t]:=CHappyChange(id,No) end;
    p^:=sv;
    p^.Nstat:=200; p^.Cstat:=200;                           { money without the limit of the happiness }
    if nat then begin p^.Ntax:=0; p^.Ctax:=0 end else begin p^.Ntax:=ntaxNow; p^.Ctax:=0 end;
    l0:=PlanetIncome(p,id,No);
    for t:=0 to 100 do
    begin
      if nat then p^.Ntax:=t else p^.Ctax:=t;
      inc_[t]:=PlanetIncome(p,id,No)-l0;
    end;
    KT:=nil; KGone:=No;
    if (Race[player]=6) and (sv.Nrace>0) and (sv.Nrace<>5) and (sv.natives>0) then      { 4.1.83: assimilation }
    begin
      KT:=@KTab;
      n:=sv.natives; c:=sv.colonists;
      for t:=0 to 100 do inc_[t]:=0;
      for k:=1 to look do
      begin
        p^.natives:=n; p^.colonists:=c;
        if nat then p^.Ntax:=0 else p^.Ctax:=0;
        l0:=PlanetIncome(p,id,No);
        for t:=0 to 100 do
        begin
          if nat then p^.Ntax:=t else p^.Ctax:=t;
          KTab[k][t]:=PlanetIncome(p,id,No)-l0;
          inc_[t]:=inc_[t]+KTab[k][t];
        end;
        a:=MinL(c*AssimilationRate div 100,n);
        n:=n-a; c:=c+a;
      end;
      KGone:=n<=0;
    end;
    p^:=sv;
    p^.Nstat:=100; p^.Cstat:=100;
    if nat then p^.Ctax:=0 else p^.Ntax:=0;
    CGPlanId:=id;
    for t:=0 to 100 do
    begin
      if nat then begin p^.Ntax:=t; gr[t]:=NativeGrowth(p,id) end
      else begin p^.Ctax:=t; gr[t]:=ColonistGrowth(p,id,tmp) end;
      if gr[t]<0 then gr[t]:=0;
    end;
    CGPlanId:=0;
    p^:=sv;
    GSOP[1]:=0;                                             { counted again when it is needed }
  end;

procedure Results (p:pptr; var q:TPlan);                    { money and happiness with the planned taxes }
  var sv : PRec;
  procedure Put (n,c,f,m,d:int);
    begin
      p^.Ntax:=n; p^.Ctax:=c; p^.factories:=f; p^.mines:=m; p^.defense:=d;
    end;
  begin
    sv:=p^;
    q.incC:=MaxL(PlanetIncome(p,q.id,No),0);
    q.h0:=p^.Nstat; q.ch0:=p^.Cstat;
    Put(q.n0,q.c0,q.f0,q.m0,q.d0);
    q.inc0:=MaxL(PlanetIncome(p,q.id,No),0);
    Put(q.n1,q.c1,q.f1,q.m1,q.d1);
    q.inc1:=MaxL(PlanetIncome(p,q.id,No),0);
    q.h1:=Min(100,p^.Nstat+NHappyChange(q.id,No));
    q.ch1:=Min(100,p^.Cstat+CHappyChange(q.id,No));
    p^:=sv;
  end;

function WayOf (id,first_,sm,later:int; var start:int) : int;          { 4.1.83 }
  begin
    start:=0;
    if (MF.first[id]>0) and (today-MF.first[id]<first_) then start:=today-MF.first[id]+1;
    if MF.meth[id]>0 then WayOf:=MF.meth[id]-1
    else if start>0 then WayOf:=sm else WayOf:=later;
  end;

procedure PlanOne (id:int; var q:TPlan);
  var p     : pptr;
      sv    : PRec;
      IN_,IC,GN,GC : TTab;
      DN,DC : TDTab;
      k,t,lvl,w,cs,hh : int;
      rate,add : double;
      st    : boolean;
      cp    : array [1..MaxLook] of byte;
  begin
    p:=TTurn^.data^.planet[id];
    FillChar(q,SizeOf(q),0);
    q.id:=id; q.kept:=MF.keep[id]; q.look:=MF.rules.nLook;
    with p^ do
    begin
      q.nat:=(Nrace>0) and (Nrace<>5) and (natives>0) and (Ntax>=0) and (Nstat>=0) and (Ngovt>=0);
      q.n0:=Max(Ntax,0); q.c0:=Ctax; q.f0:=factories; q.m0:=mines; q.d0:=defense;
      q.nowN:=q.n0; q.nowC:=q.c0; q.nowF:=q.f0; q.nowM:=q.m0; q.nowD:=q.d0;
      if (MF.baseTurn=today) and not SimActive then
      begin
        if MF.baseN[id]>=0 then q.n0:=MF.baseN[id];
        if MF.baseC[id]>=0 then q.c0:=MF.baseC[id];
        if MF.baseF[id]>=0 then begin q.f0:=MF.baseF[id]; q.m0:=MF.baseM[id]; q.d0:=MF.baseD[id] end;
        st:=MF.setTurn=today;
        q.hand:=(q.n0<>q.nowN) or (q.c0<>q.nowC) or (q.f0<>q.nowF) or (q.m0<>q.nowM) or (q.d0<>q.nowD);
        if q.hand and st and (q.nowN=MF.setN[id]) and (q.nowC=MF.setC[id]) and
           ((MF.setF[id]<0) or ((q.nowF=MF.setF[id]) and (q.nowM=MF.setM[id]) and (q.nowD=MF.setD[id]))) then q.hand:=No;
        if st and (MF.setN[id]=-2) then q.hand:=Yes;
        q.redo:=(q.nowF>=q.f0) and (q.nowM>=q.m0) and (q.nowD>=q.d0);
      end;
    end;
    q.stay:=q.kept or (q.hand and not Take[id]);
    if q.stay then q.redo:=No;
    q.n1:=q.nowN; q.c1:=q.nowC;
    PlanBuild(p,id,q);
    q.way:=WayOf(id,MF.rules.nStart,MF.rules.nSM,MF.rules.nMeth,q.startOf);
    if q.nat or not q.kept then
    begin
      sv:=p^;
      p^.factories:=q.f1; p^.mines:=q.m1; p^.defense:=q.d1;
      if q.nat then
      begin
        Tables(p,id,Yes,0,q.look,IN_,DN,GN);
        q.eq:=0;
        for t:=0 to MF.rules.nMax do if (DN[t]>=0) and (IN_[t]>IN_[q.eq]) then q.eq:=t;
        q.capped:=(KT=nil) and (IN_[Min(100,q.eq+1)]=IN_[q.eq]) and (IN_[q.eq]>0);
        if GN[0]<=0 then lvl:=MF.rules.nFull
        else if q.way=MGrow then lvl:=Max(70,MF.rules.nGrow) else lvl:=MF.rules.nGrow;
        if KGone then lvl:=Min(lvl,31);                     { nobody left to riot }
        if q.capped or (KT<>nil) then rate:=0 else rate:=IN_[q.eq]/p^.natives;
        if MF.rules.nTax and not q.kept then
        begin
          Best(IN_,DN,GN,rate,Disc[q.way],p^.Nstat,q.look,MF.rules.nMax,MF.rules.nMin,lvl,q.path);
          if not q.stay then q.n1:=q.path[1];
        end
        else if not q.stay then q.n1:=0
        else for k:=1 to q.look do q.path[k]:=q.nowN;
        if KT<>nil then
        begin
          for k:=1 to q.look do q.mc[k]:=MinL(KT^[k][q.path[k]],30000);
          q.eqMC:=IN_[q.eq];
        end
        else begin                                          { with the money of the clans that grow meanwhile }
          hh:=p^.Nstat; add:=0; q.eqMC:=0;
          for k:=1 to q.look do
          begin
            t:=q.path[k];
            if t>0 then q.mc[k]:=IN_[t]+Round(add) else q.mc[k]:=0;
            hh:=Min(100,hh+DN[t]);
            if hh>=70 then add:=add+GN[t]*rate;
          end;
          hh:=p^.Nstat; add:=0;
          for k:=1 to q.look do
          begin
            q.eqMC:=q.eqMC+IN_[q.eq]+Round(add);
            if hh+DN[q.eq]>=70 then add:=add+GN[q.eq]*rate;
          end;
        end;
      end;
      if not q.kept then
        if MF.rules.cTax and (p^.colonists>=MF.rules.cFrom) then
        begin
          Tables(p,id,No,q.n1,q.look,IC,DC,GC);
          w:=WayOf(id,MF.rules.cStart,MF.rules.cSM,MF.rules.cMeth,cs);
          if GC[0]<=0 then lvl:=MF.rules.cFull
          else if w=MGrow then lvl:=Max(70,MF.rules.cGrow) else lvl:=MF.rules.cGrow;
          t:=0;
          for k:=0 to MF.rules.cMax do if (DC[k]>=0) and (IC[k]>IC[t]) then t:=k;
          rate:=IC[t]/p^.colonists; if KT<>nil then rate:=rate/q.look;
          if q.nat and q.capped then rate:=rate+1;          { a clan more collects one megacredit more }
          Best(IC,DC,GC,rate,Disc[w],p^.Cstat,q.look,MF.rules.cMax,MF.rules.nMin,lvl,cp);
          if not q.stay then q.c1:=cp[1];
          k:=2; while (k<=q.look) and (cp[k]=cp[1]) do Inc(k);
          q.cp1:=cp[1];
          if k<=q.look then begin q.cnK:=k-1; q.cnT:=cp[k] end;
        end
        else if not q.stay then q.c1:=0;
      p^:=sv;
      GSOP[1]:=0;
    end;
    Results(p,q);
  end;

function Changed_ (var q:TPlan) : boolean;
  begin
    with q do Changed_:=(n0<>n1) or (c0<>c1) or (f0<>f1) or (m0<>m1) or (d0<>d1) or (bd0<>bd1) or (bf0<>bf1);
  end;

function Open_ (var q:TPlan) : boolean;                      { 4.1.83: not yet set }
  begin
    with q do Open_:=(nowN<>n1) or (nowC<>c1) or (nowF<>f1) or (nowM<>m1) or (nowD<>d1) or (bd0<>bd1) or (bf0<>bf1) or
                     (sup<>TTurn^.data^.planet[id]^.supplies) or (fund<>TTurn^.data^.planet[id]^.funds);
  end;

function Rank (var q:TPlan) : int;
  begin
    if q.kept then Rank:=3 else if Open_(q) then Rank:=1 else if Changed_(q) then Rank:=2 else Rank:=4;
  end;

procedure CountSums;
  var i : int;
  begin
    Sum0:=0; Sum1:=0;
    for i:=1 to PN do
      with PLA^[i] do
      begin
        Sum0:=Sum0+inc0;
        if sel then Sum1:=Sum1+inc1 else Sum1:=Sum1+incC;
      end;
  end;

procedure MakePlans;
  var i,j : int;
      x   : TPlan;
      a,b : longint;
  begin
    if PLA=nil then New(PLA);
    PN:=0;
    for i:=1 to NUM_PLANETS do
      if OwnPlanet(i) then
      begin
        Inc(PN);
        PlanOne(i,PLA^[PN]);
        with PLA^[PN] do sel:=Open_(PLA^[PN]) and not stay;
      end;
    for i:=2 to PN do                        { changes first, the most money on top }
    begin
      x:=PLA^[i];
      a:=longint(Rank(x))*1000000-(x.inc1-x.inc0);
      j:=i-1;
      while j>=1 do
      begin
        b:=longint(Rank(PLA^[j]))*1000000-(PLA^[j].inc1-PLA^[j].inc0);
        if b<=a then Break;
        PLA^[j+1]:=PLA^[j];
        Dec(j);
      end;
      PLA^[j+1]:=x;
    end;
    CountSums;
  end;

{ --------------------------------------------------------------- friendly codes }

function Protected_ (const c:fcstr) : boolean;
  var l   : string;
      w   : string[8];
      i   : int;
      u   : string[3];
      hit : boolean;
  begin
    Protected_:=Yes;
    if FCIsSpecial(c) then Exit;
    if ADDON.NU then
    begin
      u:=c; for i:=1 to 3 do u[i]:=UpCase(u[i]);
      if FCIsSpecial(u) then Exit;
      for i:=1 to 3 do if u[i] in ['A'..'Z'] then u[i]:=Chr(Ord(u[i])+32);
      if FCIsSpecial(u) then Exit;
    end;
    l:=MF.rules.fList+' ';
    while Pos(' ',l)>0 do
    begin
      w:=Copy(l,1,Pos(' ',l)-1); Delete(l,1,Pos(' ',l));
      if Length(w)<>3 then Continue;
      hit:=Yes;
      for i:=1 to 3 do
        if not ((w[i]='?') or ((w[i]='#') and (c[i] in ['0'..'9'])) or (UpCase(w[i])=UpCase(c[i]))) then hit:=No;
      if hit then Exit;
    end;
    Protected_:=No;
  end;

function CodesOpen : int;                    { planets that get a new code }
  var i,n : int;
  begin
    n:=0;
    for i:=1 to PN do
      if not PLA^[i].kept then
        if not Protected_(TTurn^.data^.planet[PLA^[i].id]^.fcode) then Inc(n);
    CodesOpen:=n;
  end;

function CodesDue : boolean;
  begin
    CodesDue:=Rnd or (MF.rules.fNew and ((MF.codeTurn<>today) or SimActive));
  end;

procedure NewCodes;
  var i,n : int;
      p   : pptr;
  begin
    for i:=1 to PN do
      if not PLA^[i].kept then
      begin
        p:=TTurn^.data^.planet[PLA^[i].id];
        if not Protected_(p^.fcode) then
        begin
          n:=0;
          repeat RandomFCode(p^.fcode); Inc(n) until (not Protected_(p^.fcode)) or (n>50);
          ChangeData(Pl,PLA^[i].id);
        end;
      end;
    if not SimActive then MF.codeTurn:=today;
    Rnd:=No;
  end;

procedure Apply;
  var i : int;
      p : pptr;
  begin
    if (MF.setTurn<>today) and not SimActive then
    begin
      MF.setTurn:=today;
      for i:=1 to NUM_PLANETS do
      begin MF.setN[i]:=-1; MF.setC[i]:=-1; MF.setF[i]:=-1; MF.setM[i]:=-1; MF.setD[i]:=-1 end;
    end;
    for i:=1 to PN do
      with PLA^[i] do
      begin
        if sel then
        begin
          p:=TTurn^.data^.planet[id];
          if nat then p^.Ntax:=n1;
          p^.Ctax:=c1;
          p^.factories:=f1; p^.mines:=m1; p^.defense:=d1;
          p^.supplies:=sup; p^.funds:=fund;
          if (bd1<>bd0) or (bf1<>bf0) then
          begin
            p^.T:=pT; p^.D:=pD; p^.M:=pM;
            with TTurn^.data^.base[id]^ do begin defense:=bd1; fighters:=bf1 end;
            ChangeData(Ba,id);
          end;
          ChangeData(Pl,id);
        end;
        if (sel or not stay) and not SimActive then
        begin
          MF.setN[id]:=n1; MF.setC[id]:=c1; MF.setF[id]:=f1; MF.setM[id]:=m1; MF.setD[id]:=d1;
          if not nat then MF.setN[id]:=nowN;
          if own or not (sel or not Open_(PLA^[i])) then MF.setN[id]:=-2;       { by hand }
        end;
      end;
    if CodesDue then NewCodes;
    GSOP[1]:=0;
    FillChar(Take,SizeOf(Take),0);
    SaveF;
  end;

{ 4.1.83: the automatic mode: once in a turn, when VPA is started.  In a game where the
  manager was never used it begins with the next new turn, a turn already played stays. }
procedure MgrAuto;
  var i,a,b : int;
      due,run : boolean;
      s : string;
  begin
    if not RWMode or SimActive or (TTurn=nil) or (Race[player]=12) then Exit;
    if (TTurn^.data=nil) or (turn<>today) then Exit;
    LoadF;
    due:=MF.autoTurn<>today;
    run:=MF.rules.auto and (MgrFresh or (MF.autoTurn>0));
    if not due and run and (MF.autoN>0) and (MF.setTurn=today) then      { left without saving: again }
    begin
      a:=0; b:=0;
      for i:=1 to NUM_PLANETS do
        if OwnPlanet(i) and (MF.baseN[i]>=0) and (MF.setN[i]>=0) then
          if (MF.setN[i]<>MF.baseN[i]) or (MF.setC[i]<>MF.baseC[i]) or (MF.setF[i]<>MF.baseF[i]) or
             (MF.setM[i]<>MF.baseM[i]) or (MF.setD[i]<>MF.baseD[i]) then
          begin
            Inc(a);
            with TTurn^.data^.planet[i]^ do
              if (Max(Ntax,0)=MF.baseN[i]) and (Ctax=MF.baseC[i]) and (factories=MF.baseF[i]) and
                 (mines=MF.baseM[i]) and (defense=MF.baseD[i]) then Inc(b);
          end;
      if (a>0) and (a=b) then
      begin
        due:=Yes; MF.codeTurn:=0; MF.setTurn:=0;
      end;
    end;
    if not due then Exit;
    if not Have then Import;
    if MF.autoTurn=0 then FindFirst;
    MF.autoN:=0;
    if run then
    begin
      FillChar(Take,SizeOf(Take),0);
      MakePlans;
      for i:=1 to PN do if PLA^[i].sel then Inc(MF.autoN);
      Apply;
      Dispose(PLA); PLA:=nil; PN:=0;
    end;
    MF.autoTurn:=today;
    SaveF;
    Imported:=-1;
    if MF.autoN>0 then
    begin
      SetViewPort(0,0,639,479,ClipOn);
      SetColor(Yellow);
      s:=NStr0(MF.autoN)+' planets: Alt-R';
      OutTextXY(MX0+(640-MX0-Length(s)*8) div 2,26*8+150,s);
    end;
  end;

{ --------------------------------------------------------------- the pages }

const NPages  = 5;
      PName   : array [1..NPages] of string[10] = ('Planets','Natives','Colonists','Buildings','Codes');
      RowY    = 88;
      RowH    = 18;
      NRow    = 12;

procedure T (x,y:int; c:byte; const s:string);
  begin
    SetColor(c);
    OutTextXY(x,y,s);
  end;

procedure TR (x,y:int; c:byte; const s:string);           { ends at x }
  begin
    T(x-Length(s)*8,y,c,s);
  end;

procedure Blue_ (y1,y2:int);
  begin
    SetFillStyle(SolidFill,Blue);
    Bar(8,y1,631,y2);
  end;

procedure Head (page:int);
  var i,x : int;
      s   : string;
  begin
    Clear(0,0,639,479);
    x:=12;
    for i:=1 to NPages do
    begin
      if i=page then
      begin
        SetFillStyle(SolidFill,White);
        Bar(x-4,8,x+(Length(PName[i])+2)*8+3,23);
        T(x,12,Black,NStr0(i)+' '+PName[i]);
      end
      else begin
        T(x,12,White,NStr0(i));
        T(x+16,12,LightGray,PName[i]);
      end;
      x:=x+(Length(PName[i])+4)*8;
    end;
    s:='turn '+NStr0(turn);
    if SimActive then s:=s+' SIM';
    if Length(s)+Length(RaceName[player])<=16 then s:=RaceName[player]+'  '+s;
    TR(628,12,Yellow,s);
    SetColor(LightGray);
    SetLineStyle(SolidLn,0,NormWidth);
    Line(8,32,631,32); Line(8,56,631,56);
  end;

procedure Box (y1,y2:int);
  begin
    SetColor(LightGray);
    Rectangle(8,y1,631,y2);
  end;

procedure Keys (x,y:int; const k,s:string);
  begin
    T(x,y,White,k);
    T(x+(Length(k)+1)*8,y,LightGray,s);
  end;

function Arr (a,b:longint) : string;
  begin
    Arr:=NStr0(a)+' '#26' '+NStr0(b);
  end;

{ page 1 }
const Way_ : array [MNow..MGrow] of string[12] = ('money now','max money','growth');

function WayName (w,start,of_:int; own:boolean) : string;      { 4.1.83 }
  var a : string;
  begin
    a:=Way_[w];
    if own then a:=a+' (G)'
    else if start>0 then a:=a+', turn '+NStr0(start)+' of '+NStr0(of_);
    WayName:=a;
  end;

procedure DrawPlanets (top,cur:int; col:int; note:string);
  var i,y,k,n,nk,mx,h,x,e : int;
      c,cc : byte;
      s,s2 : string;
      p    : pptr;
      tot  : longint;
  begin
    Head(1);
    n:=0; nk:=0;
    for i:=1 to PN do with PLA^[i] do
    begin
      if sel then Inc(n);
      if kept or hand then Inc(nk);
    end;
    T(12,41,LightGray,'Income'); T(68,41,White,NStr0(Sum0)+' '#26' ');
    T(68+(Length(NStr0(Sum0))+3)*8,41,LightGreen,NStr0(Sum1)+' MC');
    if Sum1>=Sum0 then s:='+'+NStr0(Sum1-Sum0) else s:=NStr0(Sum1-Sum0);
    T(248,41,IIF(Sum1>=Sum0,LightGreen,LightRed),s+' MC next turn');
    TR(544,41,LightGray,NStr0(n)+' open, '+NStr0(nk)+' by hand');
    if MF.rules.auto then TR(628,41,LightGreen,'AUTOMATIC') else TR(628,41,Yellow,'MANUAL');
    T(32,70,LightGray,'ID Planet'); T(204,70,LightGray,'Natives'); T(292,70,LightGray,'Happy');
    T(364,70,IIF(col=1,White,LightGray),'Tax N'); T(428,70,IIF(col=2,White,LightGray),'Tax C');
    T(492,70,LightGray,'MC'); T(572,70,LightGray,'Build');
    for i:=top to Min(PN,top+NRow-1) do
      with PLA^[i] do
      begin
        y:=RowY+(i-top)*RowH;
        p:=TTurn^.data^.planet[id];
        if i=cur then Blue_(y-5,y+12);
        c:=LightGray;
        if kept or hand then c:=Yellow else if i=cur then c:=White;
        if kept then T(12,y,Yellow,'K')
        else if sel then T(12,y,LightGreen,#251)
        else if hand then T(12,y,Yellow,'h')
        else if Open_(PLA^[i]) then T(12,y,LightGray,'-')
        else if Changed_(PLA^[i]) then T(12,y,DarkGray,#251);
        s:=NStr0(id); while Length(s)<4 do s:=' '+s;
        T(20,y,c,s);
        s:=PlName(id,No);
        T(60,y,c,Copy(s,1,17));
        if nat or (p^.Nrace=5) then
        begin
          s:=NStr0(p^.natives div 10)+'K '+Copy(NatRace[p^.Nrace],1,4);
          TR(284,y,c,s);
          if h0<>h1 then T(292,y,IIF((h1<40),LightRed,c),NStr0(h0)+#26+NStr0(h1)) else T(292,y,c,NStr0(h0));
        end
        else if ch0<>ch1 then T(292,y,IIF(ch1<40,LightRed,c),NStr0(ch0)+#26+NStr0(ch1))
        else T(292,y,c,NStr0(ch0));
        cc:=c; if n0<>n1 then cc:=LightGreen;
        if nat then
          if n0<>n1 then T(364,y,cc,NStr0(n0)+#26+NStr0(n1)) else T(364,y,cc,NStr0(n0));
        cc:=c; if c0<>c1 then cc:=LightGreen;
        if c0<>c1 then T(428,y,cc,NStr0(c0)+#26+NStr0(c1)) else T(428,y,cc,NStr0(c0));
        if inc0<>inc1 then T(492,y,IIF(inc1>inc0,LightGreen,LightRed),NStr0(inc0)+#26+NStr0(inc1))
        else T(492,y,c,NStr0(inc0));
        s:='';
        if f1<>f0 then s:=s+'f'+NStr0(f1-f0);
        if m1<>m0 then s:=s+'m'+NStr0(m1-m0);
        if d1<>d0 then s:=s+'d'+NStr0(d1-d0);
        if bd1<>bd0 then s:=s+'D'+NStr0(bd1-bd0);
        if bf1<>bf0 then s:=s+'F'+NStr0(bf1-bf0);
        if Length(s)>7 then
        begin
          SetTextStyle(SmallFont,HorizDir,4); T(572,y-1,c,s); SetTextStyle(DefaultFont,HorizDir,1);
        end
        else T(572,y,c,s);
      end;
    if PN>NRow then TR(628,70,LightGray,'') ;
    if PN=0 then T(12,RowY,Yellow,'No own planets in this turn.');
    { why }
    Box(316,428);
    if (cur>=1) and (cur<=PN) then
      with PLA^[cur] do
      begin
        p:=TTurn^.data^.planet[id];
        s:=NStr0(id)+' '+PlName(id,No);
        if nat then TR(624,324,LightGray,WayName(way,startOf,MF.rules.nStart,MF.meth[id]>0));
        if kept then T(16,324,White,s+' - by hand')
        else if nat then T(16,324,White,s+' - why '+NStr0(n1)+'%?')
        else T(16,324,White,s);
        if kept then
          T(16,340,LightGray,'Stays as it is, also in the next turns. '#27' '#26' sets the tax, K: automatic again.')
        else if nat then
        begin
          tot:=0; for k:=1 to look do tot:=tot+mc[k];
          if n1<>path[1] then
            T(16,340,Yellow,'Your tax. The plan says '+NStr0(path[1])+'%, Space takes it.')
          else if n1=0 then
          begin
            k:=1; while (k<=look) and (path[k]=0) do Inc(k);
            if not MF.rules.nTax then T(16,340,LightGray,'The rules say: no tax for natives (page 2).')
            else if k<=look then
            begin
              if h0<70 then s:='Happiness '+NStr0(h0)+' is low' else s:='Waiting brings more here';
              T(16,340,LightGray,s+': no tax until turn '+NStr0(turn+k-1)+'.');
            end
            else T(16,340,LightGray,'No tax brings anything here.');
          end
          else if capped and (mc[1]>=mc[look]) then
            T(16,340,LightGray,NStr0(p^.colonists)+' clan(s) collect '+NStr0(mc[1])+' MC at most, '+NStr0(n1)+'% is enough.')
          else begin
            case way of
              MNow  : s:=NStr0(n1)+'% brings money now; over '+NStr0(look)+' turns: ';
              MGrow : s:=NStr0(n1)+'% lets them grow; over '+NStr0(look)+' turns: ';
              else    s:=NStr0(n1)+'% is the most over the next '+NStr0(look)+' turns: ';
            end;
            T(16,340,LightGray,s);
            T(16+Length(s)*8,340,LightGreen,NStr0(tot)+' MC');
            s2:='  ('+NStr0(eq)+'% steady: '+NStr0(eqMC)+')';
            T(16+(Length(s)+Length(NStr0(tot))+3)*8,340,LightGray,s2);
          end;
          k:=2; while (k<=look) and (path[k]=path[1]) do Inc(k);
          if (k<=look) and (n1=path[1]) then T(16,355,LightGray,'Then '+NStr0(path[k])+'%, set in turn '+NStr0(turn+k-1)+'. Planned again every turn.')
          else T(16,355,LightGray,'Planned again every turn.');
        end
        else if p^.Nrace=5 then T(16,340,LightGray,'Amorphous natives pay no tax.')
        else T(16,340,LightGray,'No natives.');
        if not kept then
        begin
          s:='Colonists: tax '+NStr0(c1)+'%, happiness '+Arr(ch0,ch1)+'.';
          if (p^.colonists<MF.rules.cFrom) and MF.rules.cTax then s:=s+' Under '+NStr0(MF.rules.cFrom)+' clans: no tax.'
          else if (cnK>0) and (c1=cp1) then s:=s+' Then '+NStr0(cnT)+'%, set in turn '+NStr0(turn+cnK)+'.';
          T(16,370,LightGray,Copy(s,1,76));
        end;
        if nat and not kept then
        begin
          mx:=1; for k:=1 to look do if mc[k]>mx then mx:=mc[k];
          T(16,404,LightGray,'MC'); T(16,416,LightGray,'turn '+NStr0(turn+1));
          e:=(600-104) div look;
          for k:=1 to look do
          begin
            h:=longint(mc[k])*24 div mx;
            x:=104+(k-1)*e;
            SetFillStyle(SolidFill,IIF(mc[k]=mx,LightGreen,Green));
            if h>0 then Bar(x,411-h,x+e-3,411);
          end;
          TR(628,416,LightGray,'turn '+NStr0(turn+look));
        end;
      end;
    Keys(12,436,#24#25,'planet'); Keys(100,436,#27#26,'tax'); Keys(164,436,'Tab','natives/colonists');
    Keys(348,436,'Space','take/skip'); Keys(484,436,'K','by hand');
    Keys(12,450,'A','automatic/manual'); Keys(180,450,'G','way to tax'); Keys(296,450,'M','map');
    Keys(356,450,'1-5','rules'); Keys(444,450,'F1','help'); Keys(516,450,'Esc','leave');
    T(12,464,LightGreen,'Enter');
    if n>0 then T(60,464,LightGray,'apply all '#251) else T(60,464,LightGray,'save      ');
    if CodesDue then T(156,464,LightGray,'and new friendly codes for '+NStr0(CodesOpen)+' planets');
    if note<>'' then begin Clear(12,464,631,471); T(12,464,Yellow,Copy(note,1,77)) end;
  end;

{ pages 2-5: lines with a value }
type  TKind = (kTitle,kBool,kNum,kAll,kMode,kText,kInfo,kWay,kSell);
      TItem = record
                kind : TKind;
                cap  : string[60];
                v    : pointer;
                lo,hi,st : longint;
                big  : boolean;              { longint }
                u    : string[14];
                h1,h2 : string[78];
              end;
var   It      : array [1..20] of TItem;
      ItN     : int;

procedure AddI (k:TKind; const t_:string; v_:pointer; l,h,s:longint; b:boolean; const u_,a,c:string);
  begin
    Inc(ItN);
    with It[ItN] do
    begin
      kind:=k; cap:=t_; v:=v_; lo:=l; hi:=h; st:=s; big:=b; u:=u_; h1:=a; h2:=c;
    end;
  end;

procedure RaceInfo (nat:boolean);            { 4.1.83: what the host does for this race, counted in every plan }
  var n : int;
  begin
    if PHOSTver[1]>'2' then begin if nat then n:=TaxNRate[player] else n:=TaxCRate[player] end else n:=TaxRate[player];
    if n<>100 then AddI(kInfo,'Tax rate of your race',nil,0,0,0,No,NStr0(n)+'%','From the host settings, counted in every plan.','');
    if nat and not PHost and (TaxNBound[player]<100) then
      AddI(kInfo,'Natives pay you at most',nil,0,0,0,No,NStr0(TaxNBound[player])+'%','A rule of the host for the Cyborg, counted in every plan.','');
    if Race[player]=6 then
      AddI(kInfo,'Assimilation',nil,0,0,0,No,NStr0(AssimilationRate)+'%','The plan counts how the natives vanish and your clans grow:',
           'tax the natives while they are there, down to happiness 31 at the end.');
    if not nat and (Race[player]=7) and CrystalsLikeDesert then
      AddI(kInfo,'Crystals like desert',nil,0,0,0,No,'yes','From the host settings: growth, limit and happiness count it.','');
  end;

procedure Items (page:int);
  const W1 = 'Money now: tax at once. Max money: the most over the turns looked ahead.';
        W2 = 'Growth: never under 70 while they grow. G on page 1: for one planet.';
  begin
    ItN:=0;
    with MF.rules do
    case page of
      2 : begin
            AddI(kTitle,'TAX NATIVES',nil,0,0,0,No,'','','');
            AddI(kBool,'Tax natives',@nTax,0,0,0,No,'','No: the natives pay nothing.','');
            AddI(kNum,'Start phase of every new planet',@nStart,0,100,1,No,' turns','Counted from the turn the planet became yours. 0 = no start phase.','');
            AddI(kWay,'Way to tax in the start phase',@nSM,0,2,1,No,'',W1,W2);
            AddI(kWay,'Way to tax later',@nMeth,0,2,1,No,'',W1,W2);
            AddI(kNum,'Look ahead',@nLook,3,MaxLook,1,No,' turns',
                 'The manager tries every tax for this many turns and keeps the best plan.','');
            AddI(kTitle,'HAPPINESS NEVER BELOW',nil,0,0,0,No,'','','');
            AddI(kNum,'Natives that still grow',@nGrow,30,100,5,No,'',
                 'Natives grow only at 70 or more; the plan counts what this growth brings.','');
            AddI(kNum,'Natives at their limit',@nFull,30,100,5,No,'','They do not grow any more. Below 40 there may be riots.','');
            AddI(kTitle,'LIMITS',nil,0,0,0,No,'','','');
            AddI(kNum,'Highest tax',@nMax,0,100,5,No,'%','','');
            AddI(kNum,'Each percent must bring at least',@nMin,0,50,1,No,' MC','For natives and colonists. 1 = every megacredit counts.','');
            RaceInfo(Yes);
          end;
      3 : begin
            AddI(kTitle,'TAX COLONISTS',nil,0,0,0,No,'','','');
            AddI(kBool,'Tax colonists',@cTax,0,0,0,No,'','No: the colonists pay nothing.','');
            AddI(kNum,'Only planets with at least',@cFrom,0,100000,100,Yes,' clans','Small colonies pay little and should grow.','');
            AddI(kNum,'Start phase of every new planet',@cStart,0,100,1,No,' turns','Counted from the turn the planet became yours. 0 = no start phase.','');
            AddI(kWay,'Way to tax in the start phase',@cSM,0,2,1,No,'',W1,'Growth: never under 70 while they grow.');
            AddI(kWay,'Way to tax later',@cMeth,0,2,1,No,'',W1,'Growth: never under 70 while they grow.');
            AddI(kTitle,'HAPPINESS NEVER BELOW',nil,0,0,0,No,'','','');
            AddI(kNum,'Colonists that still grow',@cGrow,30,100,5,No,'','Colonists grow only at 70 or more.','');
            AddI(kNum,'Colonists at their limit',@cFull,30,100,5,No,'','They do not grow any more. Below 40 there may be riots.','');
            AddI(kTitle,'LIMITS',nil,0,0,0,No,'','','');
            AddI(kNum,'Highest tax',@cMax,0,100,5,No,'%','','');
            RaceInfo(No);
          end;
      4 : begin
            AddI(kTitle,'PLANET',nil,0,0,0,No,'','','');
            AddI(kBool,'Build factories, mines and defense posts',@bOn,0,0,0,No,'','No: nothing is built.','');
            AddI(kNum,'First: factories',@bF1,0,250,5,No,'','The first buildings of a colony, in this order.','');
            AddI(kNum,'       mines',@bM1,0,250,5,No,'','The first buildings of a colony, in this order.','');
            AddI(kNum,'       defense posts',@bD1,0,100,1,No,'','15 hide the planet from sensor sweeps, 20 also from bioscans.','');
            AddI(kAll,'Then:  factories',@bF,0,250,5,No,'','','');
            AddI(kMode,'       mines',@bMode,0,3,1,No,'','Empty by turn: only as many mines as the minerals need until then.','');
            if bMode=3 then AddI(kNum,'       empty by turn',@bT,1,999,5,No,'','','')
            else if bMode=1 then AddI(kNum,'       number of mines',@bM,0,250,5,No,'','','');
            AddI(kAll,'       defense posts',@bD,0,100,1,No,'','','');
            AddI(kNum,'Few of them where natives pay for 1% at least',@bRich,0,1000,10,No,' MC',
                 '200 factories and mines cost about 1% tax. From this money on only as many are',
                 'built (after "First") as cost no percent. 0 = off.');
            AddI(kTitle,'MONEY',nil,0,0,0,No,'','','');
            AddI(kNum,'Leave on the planet at least',@bLeave,0,30000,50,Yes,' MC','Money and supplies together. Keep something for ships.','');
            AddI(kSell,'Sell supplies',@bSellN,0,2000,10,Yes,'','After building. Above N: this many supplies stay on the planet.','');
            AddI(kTitle,'STARBASE',nil,0,0,0,No,'','','');
            AddI(kNum,'Defense posts up to',@bbD,0,300,10,No,'','10 MC and 1 duranium each. 0 = none.','');
            AddI(kNum,'Fighters up to',@bbF,0,120,5,No,'','They cost minerals that ships may need. 0 = none.','');
          end;
      5 : begin
            AddI(kTitle,'FRIENDLY CODES',nil,0,0,0,No,'','','');
            AddI(kBool,'New random codes each turn',@fNew,0,0,0,No,'','Once a turn: automatic at the start, manual with Enter on page 1.','Planets by hand keep their code.');
            AddI(kText,'Never change',@fList,0,0,0,No,'','Enter: edit. ? = any sign, # = any digit, blanks between the codes.',
                 'Special codes (FCODES.TXT) are never changed or made anyway.');
            AddI(kInfo,'Planets that get a new code',nil,0,0,0,No,'','','');
          end;
    end;
  end;

function ValStr (i:int) : string;
  const Mode : array [0..3] of string[14] = ('none','a number','all','empty by turn');
  var n : longint;
  begin
    ValStr:='';
    with It[i] do
    begin
      if kind=kInfo then begin if u<>'' then ValStr:=u else ValStr:=NStr0(CodesOpen)+' of '+NStr0(PN); Exit end;
      if (v=nil) or (kind=kText) then Exit;
      if kind=kBool then begin if boolean(v^) then ValStr:='yes' else ValStr:='no'; Exit end;
      if big then n:=longint(v^) else n:=int(v^);
      case kind of
        kNum  : ValStr:=NStr0(n)+u;
        kAll  : if n<0 then ValStr:='all' else ValStr:=NStr0(n)+u;
        kMode : ValStr:=Mode[n];
        kWay  : ValStr:=Way_[n];
        kSell : if n<0 then ValStr:='no' else ValStr:='above '+NStr0(n);
      end;
    end;
  end;

procedure Change_ (i,d:int);
  var n : longint;
  begin
    with It[i] do
    begin
      if v=nil then Exit;
      if kind=kBool then begin boolean(v^):=not boolean(v^); Exit end;
      if kind=kText then Exit;
      if big then n:=longint(v^) else n:=int(v^);
      case kind of
        kNum  : begin
                  if (d>0) and (n mod st<>0) and (n>0) then n:=(n div st+1)*st else
                  if (d<0) and (n mod st<>0) and (n>0) then n:=(n div st)*st else n:=n+d*st;
                  if n<lo then n:=lo; if n>hi then n:=hi;
                end;
        kAll,
        kSell : if n<0 then begin if d<0 then n:=hi else n:=lo end
                else begin n:=n+d*st; if (n>hi) or (n<lo) then n:=-1 end;
        kMode : n:=(n+d+4) mod 4;
        kWay  : n:=(n+d+3) mod 3;
      end;
      if big then longint(v^):=n else int(v^):=n;
    end;
  end;

procedure DrawRules (page,cur:int; before:longint; const note:string);
  var i,y,rh : int;
      s   : string;
  begin
    Head(page);
    rh:=20; if ItN>13 then rh:=IIF(ItN>16,16,17);
    s:='Income with these rules  ';
    T(12,41,LightGray,s); T(12+Length(s)*8,41,LightGreen,NStr0(Sum1)+' MC');
    TR(628,41,White,NStr0(before)+' MC'); TR(628-(Length(NStr0(before))+4)*8,41,LightGray,'before');
    y:=72;
    for i:=1 to ItN do
      with It[i] do
        if kind=kTitle then
        begin
          if i>1 then y:=y+IIF(rh<20,6,10);
          T(12,y,White,cap);
          y:=y+rh;
        end
        else begin
          if i=cur then Blue_(y-IIF(rh<20,4,5),y+IIF(rh<20,11,12));
          T(12,y,IIF(i=cur,White,LightGray),cap);
          if kind=kText then
          begin
            y:=y+16;
            T(28,y,LightGreen,Copy(string(v^),1,75));
            if Length(string(v^))>75 then begin y:=y+12; T(28,y,LightGreen,Copy(string(v^),76,75)) end;
          end
          else begin
            s:=ValStr(i);
            if (i=cur) and (kind<>kInfo) then s:=#17' '+s+' '#16;
            TR(628,y,IIF(i=cur,White,IIF(kind=kInfo,LightGray,LightGreen)),s);
          end;
          y:=y+rh;
        end;
    Box(388,428);
    if (cur>=1) and (cur<=ItN) then
    begin
      T(16,396,LightGray,It[cur].h1); T(16,411,LightGray,It[cur].h2);
    end;
    Keys(12,436,#24#25,'line'); Keys(100,436,#27#26,'change'); Keys(188,436,'1-5','page');
    Keys(276,436,'D','use for new games'); Keys(436,436,'I','import randmax.ini');
    if page=5 then Keys(12,450,'R','new codes with the next Enter on page 1');
    T(12,464,LightGreen,'Enter'); T(60,464,LightGray,'to the planets');
    Keys(204,464,'Esc','leave, nothing changed'); Keys(436,464,'F1','help');
    if note<>'' then begin Clear(12,464,631,471); T(12,464,Yellow,Copy(note,1,77)) end;
  end;

procedure EditList;
  var s   : string;
      ls  : byte absolute s;
      k   : word;
  begin
    s:=MF.rules.fList;
    repeat
      Clear(12,436,631,471);
      T(12,440,Yellow,'Never change these codes (Enter = take, Esc = as before):');
      if ls<=74 then T(12,456,White,s+'_') else T(12,456,White,Copy(s,ls-73,74)+'_');
      k:=ReadKey;
      if k=8 then begin if ls>0 then Dec(ls) end
      else if (k>=32) and (k<127) and (ls<100) then s:=s+Chr(k);
    until (k=13) or (k=27);
    if k=13 then begin StrF.Trim(s); MF.rules.fList:=s end;
  end;

procedure ManagerPages;
  var page,top,cur,col,rc,i : int;
      k      : word;
      done   : boolean;
      sv     : TFile;
      before : longint;
      note   : string;
      new_   : boolean;
  procedure ReTax (d:int);                   { another tax for this planet }
    begin
      with PLA^[cur] do
      begin
        if (col=1) and nat then n1:=Max(0,Min(100,n1+d)) else c1:=Max(0,Min(100,c1+d));
        Results(TTurn^.data^.planet[id],PLA^[cur]);
        own:=(nat and (n1<>path[1])) or (c1<>cp1);
        sel:=Open_(PLA^[cur]);
        CountSums;
      end;
    end;
  procedure First;                           { first line that has a value }
    begin
      rc:=1; while (rc<ItN) and (It[rc].kind=kTitle) do Inc(rc);
    end;
  procedure Again;
    var id,j : int;
    begin
      id:=0; if (cur>=1) and (cur<=PN) then id:=PLA^[cur].id;
      MakePlans;
      for j:=1 to PN do if PLA^[j].id=id then cur:=j;
      if cur>PN then cur:=PN; if cur<1 then cur:=1;
    end;
  begin
    if (TTurn=nil) or (TTurn^.data=nil) then Exit;
    if (turn<>today) or not RWMode then
    begin
      SetViewPort(0,0,639,479,ClipOn);
      Clear(0,468,479,479); T(0,468,LightRed,'The planet manager works only in the current turn.');
      ReadKey; Clear(0,468,479,479); Exit;
    end;
    if Race[player]=12 then
    begin
      SetViewPort(0,0,639,479,ClipOn);
      Clear(0,468,479,479); T(0,468,LightRed,'The Horwasp have no taxes: no planet manager.');
      ReadKey; Clear(0,468,479,479); Exit;
    end;
    LoadF;
    MouseOff;
    SetViewPort(0,0,639,479,ClipOn);
    if not Resume then FillChar(Take,SizeOf(Take),0);
    note:=''; new_:=not Have;
    sv:=MF;
    if new_ and not SimActive then
    begin
      Import;
      if Imported>=0 then
      begin
        note:='randmax.ini: '+NStr0(Imported)+' lines taken over.';
        Imported:=-1;                        { said once }
      end;
    end;
    page:=1; col:=1; top:=1; rc:=1;
    if not (Resume and (ResTurn=turn) and (PLA<>nil) and (PN>0)) then begin MakePlans; CurP:=1 end;
    cur:=Max(1,Min(CurP,PN));
    Resume:=No;
    before:=Sum1;
    done:=No;
    repeat
      if cur<top then top:=cur;
      if cur>top+NRow-1 then top:=cur-NRow+1;
      LockScreen;
      if page=1 then DrawPlanets(top,cur,col,note) else begin Items(page); if rc>ItN then rc:=ItN; DrawRules(page,rc,before,note) end;
      UnlockScreen;
      note:='';
      k:=ReadKey;
      case k of
        27 : begin MF:=sv; Rnd:=No; done:=Yes end;
        ord('1')..ord('5') : begin page:=k-48; Items(page); if page>1 then First; before:=Sum1 end;
        $3B00 : begin i:=helpscr; helpscr:=HelpMgr; ClearDevice; Help; helpscr:=i; ClearDevice end;
      else
        if page=1 then
          case k of
            $4800 : if cur>1 then Dec(cur);
            $5000 : if cur<PN then Inc(cur);
            $4900 : cur:=Max(1,cur-NRow);
            $5100 : cur:=Max(1,Min(PN,cur+NRow));
            $4700 : cur:=1;
            $4F00 : cur:=Max(1,PN);
            9     : col:=3-col;
            $4B00 : if PN>0 then ReTax(-1);
            $4D00 : if PN>0 then ReTax(1);
            ord(' ') : if PN>0 then
                       begin
                         if PLA^[cur].kept then note:='By hand: K gives the planet back to the automatic.'
                         else begin
                           i:=PLA^[cur].id;
                           if PLA^[cur].hand and not PLA^[cur].sel then
                           begin
                             Take[i]:=Yes; PlanOne(i,PLA^[cur]);
                             PLA^[cur].sel:=Open_(PLA^[cur]);
                           end
                           else if PLA^[cur].hand then
                           begin
                             Take[i]:=No; PlanOne(i,PLA^[cur]);
                           end
                           else if not Open_(PLA^[cur]) then note:='Nothing open here. '#27' '#26' sets another tax, K: by hand.'
                           else PLA^[cur].sel:=not PLA^[cur].sel;
                           CountSums;
                           if cur<PN then Inc(cur);
                         end;
                       end;
            ord('k'),ord('K') : if PN>0 then
                       begin
                         with PLA^[cur] do
                         begin
                           i:=id; MF.keep[id]:=not MF.keep[id];
                           PlanOne(i,PLA^[cur]);
                           sel:=Open_(PLA^[cur]) and not stay;
                         end;
                         CountSums;
                       end;
            ord('a'),ord('A') : begin
                         MF.rules.auto:=not MF.rules.auto;
                         if MF.rules.auto then note:='Automatic: every new turn all planets are set at the start (not those by hand).'
                         else note:='Manual: nothing is set at the start, all planets stay as they are.';
                       end;
            ord('g'),ord('G') : if PN>0 then
                       if PLA^[cur].nat then
                       begin
                         with PLA^[cur] do
                         begin
                           i:=id; MF.meth[i]:=(MF.meth[i]+1) mod 4;
                           PlanOne(i,PLA^[cur]);
                           sel:=Open_(PLA^[cur]) and not stay;
                         end;
                         if MF.meth[i]=0 then note:='Way to tax: by the rules on page 2.'
                         else note:='Way to tax only for this planet: '+Way_[MF.meth[i]-1]+'.';
                         CountSums;
                       end;
            ord('m'),ord('M') : if PN>0 then
                       begin
                         Resume:=Yes; ResTurn:=turn; CurP:=cur;
                         force:=PLA^[cur].id or LockP; ForceKey:=13;
                         done:=Yes;
                       end;
            13 : begin Apply; done:=Yes end;
          end
        else
          case k of
            $4800 : repeat if rc>1 then Dec(rc) else rc:=ItN until It[rc].kind<>kTitle;
            $5000 : repeat if rc<ItN then Inc(rc) else rc:=1 until It[rc].kind<>kTitle;
            $4B00,$4D00 : begin
                      if k=$4D00 then Change_(rc,1) else Change_(rc,-1);
                      Again;
                    end;
            13 : if It[rc].kind=kText then begin EditList; Again end else page:=1;
            ord('r'),ord('R') : if page=5 then begin Rnd:=Yes; note:='New codes for '+NStr0(CodesOpen)+' planets with Enter on page 1.' end;
            ord('d'),ord('D') : begin WriteDefaults; note:='These rules are the start for new games now.' end;
            ord('i'),ord('I') : begin
                      Import;
                      if Imported<0 then note:='There is no randmax.ini in this game.'
                      else note:='randmax.ini: '+NStr0(Imported)+' lines taken over.';
                      Again;
                    end;
          end;
      end;
    until done;
    if Resume then else begin CurP:=1; if PLA<>nil then begin Dispose(PLA); PLA:=nil end; PN:=0 end;
    
    ClearDevice;
    DrawRightScreen;
    ch:=2;
    MouseOn;
  end;

{ --------------------------------------------------------------- map layer R }

{ 4.1.83: what was changed in this turn; yellow = by the player }
procedure MgrDrawLayer;
  var i,xx,yy : int;
      mgr     : boolean;
      s       : string[40];
  begin
    if (TTurn=nil) or (TTurn^.data=nil) or (turn<>today) or SimActive then Exit;
    if Race[player]=12 then Exit;
    LoadF;
    if MF.baseTurn<>today then Exit;
    SetLineStyle(SolidLn,0,NormWidth);
    for i:=1 to NUM_PLANETS do
      if OwnPlanet(i) and (MF.baseN[i]>=0) and (MF.baseF[i]>=0) then
        with TTurn^.data^.planet[i]^ do
        begin
          s:='';
          if (Nrace>0) and (Ntax>=0) and (Ntax<>MF.baseN[i]) then s:=s+' '+NStr0(MF.baseN[i])+'>'+NStr0(Ntax)+'%';
          if Ctax<>MF.baseC[i] then s:=s+' c'+NStr0(MF.baseC[i])+'>'+NStr0(Ctax)+'%';
          if factories>MF.baseF[i] then s:=s+' f'+NStr0(factories-MF.baseF[i]);
          if mines>MF.baseM[i] then s:=s+' m'+NStr0(mines-MF.baseM[i]);
          if defense>MF.baseD[i] then s:=s+' d'+NStr0(defense-MF.baseD[i]);
          if s='' then Continue;
          mgr:=(MF.setTurn=today) and (Max(Ntax,0)=MF.setN[i]) and (Ctax=MF.setC[i]) and
               ((MF.setF[i]<0) or ((factories=MF.setF[i]) and (mines=MF.setM[i]) and (defense=MF.setD[i])));
          if Abs2Scr(TTurn^.data^.xyplan[i,1],TTurn^.data^.xyplan[i,2],xx,yy) then
          begin
            if mgr then SetColor(LightGreen) else SetColor(Yellow);
            Circle(xx,yy,6);
            if ratioN>=PNRatio then
            begin
              SetTextStyle(SmallFont,HorizDir,4);
              OutTextXY(xx+9,yy-4,Copy(s,2,39));
              SetTextStyle(DefaultFont,HorizDir,1);
            end;
          end;
        end;
  end;

end.
