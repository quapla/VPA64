{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}Unit	VCS;		(* Video Combat Simulator *)
{A-}

Interface

procedure InitVCR;
procedure CombatSimulation;
function SimLossPct (a,b,pl,bs:pointer; n:smallint) : smallint;   {4.1.48}

Implementation

uses TPCompat,	VPAData,ptcgraph,Screen,Mouse,Keyboard,StrF,AuxF,TCombat,NuGame,PVCRALG,UtilExt; {4.1.71: PVCRALG; 4.1.73: UtilExt}

type    CArr20	= array [1..20] of char;
	VRec	= record
		    shpw	: int;
		    name	: CArr20;
		    dam,crew	: int;		{ pln: crew=base? (0 or 100) }
		    w0		: int;
		    owner	: word;
		    pic		: word;
		    Wl,weaps,bays,Tl,TFn,launs	: int;  { pln: launs=base def }
		    shld	: int;                  {      Tl   =base dam }
		    El		: byte;
		    hull	: byte;
		  end;

var	WName	: array [1..10,1..6] of char;
const	VRSize	= SizeOf(VRec);
	SX	: array [LRType] of int = (16,304);
	RName	: array [1..5,1..6] of char = ('Fed','Lizard','Usual','Fasc.','Privat');
	PBName1	: CArr20 = 'PLANET WITH BASE    ';
	PBName2	: CArr20 = 'PLANET WITHOUT BASE ';
	RY	= 200;
	RX	= 20;
	RFPlan	: array [1..12] of byte = (1,2,3,4,24,25,26,39,40,41,42,43);
	RFBase	= 23;
	RR	: byte = 1;
	halpha	: array [LRType] of byte = (0,0);
	VPAVCR	: array [1..12] of char = 'VPA64VCR.INI'; {4.0a5}
	INISize	= VRSize*2+1+1+1+1+2+1;
	VCStPos	= VRSize*2;
	VCSpPos	= VRSize*2+1+1+1;

const	WNSkipChars	: array [1..5] of char = 'aeiou';

procedure InitVCR;
  var	f	: file;
	i	: byte;
	s	: string[18];
	ls	: byte absolute s;
  begin
    RR:=Random(118)+1;
    if OpenRW(f,VPAVCR,No) then
    begin
      if FileSize(f)<>INISize then
	begin CloseData(f); Erase(f) end
      else begin
	Seek(f,VCStPos);
	BlockRead(f,VCSet,1);
	Seek(f,VCSpPos);
	BlockRead(f,VCSpeed,1);
	if not (VCSpeed in [1..9]) then VCSpeed:=5;
	CloseData(f);
      end;
    end;
    VCSpeed:=7;                       {4.1.30: start with speed 7 and without sound}
    VCSet:=VCSet and not 8;
    VCSet:=VCSet or 2;                {4.1.56: and without animation - the result at once (V shows the fight)}
    for i:=1 to 10 do
    begin
      s:=Beams[i].name;
      StrSubst(s,'Heavy ','H.');
      if (ls>6) and (Pos(s[6],WNSkipChars)<>0) and
	 (s[7]<>' ') and (Pos(s[7],WNSkipChars)=0) then Delete(s,6,1);
  { ('Laser ','X-Ray ','Plasma','Blastr','Positr','Disrup','H.Blas','Phaser','H.Disr','H.Phas');}
      Move(s[1],WName[i,1],6);
    end;
  end;

{ 4.1.48: CombatSimulation with SimFOn set fights the simulation's fights
  without a screen (SimLossPct) }
const	VCNum	: byte = 2;             {4.1.64: fights per S without animation: 1,10,100,1000,10000 (index 0..4)}
	VCQuiet	: boolean = False;      {4.1.64: StartCombat draws nothing}
var	SimFOn	: boolean;
	SimFA,SimFB,SimFPl,SimFBs : pointer;
	SimFN,SimFRes : smallint;

PROCEDURE CombatSimulation;

var	v	: array [LRType] of VRec;
	sett	: byte;
	wl0,tl0	: byte;
	el0	: byte;
	rhull0	: byte;
	d	: VCRData;
	result	: boolean;
	bfn	: int;
	alw_rnd	: int;
	nunote	: string[79];           {4.0.29}

procedure InitVCS;
  var	f	: file;
        sp0,snd0 : byte;
        anim0   : byte;
  begin
    snd0:=VCSet and 8;
    anim0:=VCSet and 2;                {4.1.56: animation stays as set in this run}
    FillChar(v,VRSize*2,0);
    v[Left].name[20]:=' ';
    v[Right].name[20]:=' ';
    el0:=0;
    alw_rnd:=Random(1000);

    if OpenRW(f,VPAVCR,No) then
    begin
      BlockRead(f,v,VRSize*2);
      BlockRead(f,VCSet,1);
      VCSet:=(VCSet and not 8) or snd0;
      VCSet:=(VCSet and not 2) or anim0;     {4.1.56}
      VCSet:=(VCSet and $FE) or (byte(not FedCrew) and 1);
      if PHOST then VCSet:=VCSet or 4;
      BlockRead(f,wl0,1);
      if not (wl0 in [1..10]) then wl0:=10;
      BlockRead(f,tl0,1);
      if (not (tl0 in [1..11])) or ((tl0=11) and not Addon.NU) then tl0:=10; {4.0.29}
      BlockRead(f,sp0,1);              {4.1.30: speed and sound stay as set in this run}
      BlockRead(f,halpha,2);
      if not (halpha[Right] in [1..NUM_HULLS]) then
	begin halpha[Left]:=1; halpha[Right]:=1 end;
      BlockRead(f,rhull0,1);
      if not (rhull0 in [1..NUM_HULLS]) then rhull0:=1;
      CloseData(f);
    end;
  end;

const   HeadX	= 21*8;
	StartX	= 25*8;
	StartY	= 248;
	VersusX	= 26*8;
	VersusY	= 56;
	PromptY	= 460;
	SettX	= 640-18*8;
	SettY	= 230;
	ResultX	= 26*8;
	ResultY	= 308;
	ResY	= 320;
	ResGX	= 15;
	ResGY	= ResY+10;
	ViewX	= 27*8;
	ViewY	= 272;


{ ===========================================================================
  4.1.73 (a2): PHost combat simulator (PHost games, not planets.nu).  The
  units are set up with the PHost rules before PVCRALG fights.  Derived from
  PCC2ng game/sim/run.cpp (packPlanet, applyShipModificators, unpackPlanet,
  plimit, getDamageTech), (C) Stefan Reuther & contributors, used under the
  PCC II License Terms (see LICENSE-PCC2.txt); VPA64 changes: the VPA unit
  record (v[]), the race classes of the simulator, the Fed shield bonus shown
  after the fight (as planets.nu), base torpedoes kept as their value in mc.
  =========================================================================== }
const PhSimLvl  : array [LRType] of byte = (0,0);   { experience level of each unit (input, 0 = none) }
      PhPlnTT   : int = 1;          { planet: torpedo tech of the base }
      PhPlnBTC  : longint = 0;      { planet: torpedoes stored at the base, their value in mc }
      PhTorpT   : int = 0;          { planet: torpedo type of the last fight }
      PhTorps0  : int = 0;          { planet: torpedoes at the start of the last fight }
      PhTorps1  : int = 0;          { and after it }

function PhOn : boolean;
  begin
    PhOn:=PHOST and not Addon.NU;
  end;

function PhRound (x:double) : longint;     { roundToInt of PCC2ng: halves away from zero }
  begin
    if x<0 then PhRound:=-Trunc(-x+0.5) else PhRound:=Trunc(x+0.5);
  end;

function PhPl (lr:LRType) : int;           { the player whose options apply (as SimOwner of TCombat) }
  var p,rc : int;
  function RC0 (p:int) : int;
    begin if Race[p] in [1,2,5] then RC0:=Race[p] else RC0:=3; end;
  begin
    rc:=v[lr].owner; if not (rc in [1,2,5]) then rc:=3;
    if (PvcrSimPlayer[lr]>=1) and (PvcrSimPlayer[lr]<=11) and (RC0(PvcrSimPlayer[lr])=rc) then
      begin PhPl:=PvcrSimPlayer[lr]; Exit end;
    PhPl:=1;
    for p:=11 downto 1 do if RC0(p)=rc then PhPl:=p;
  end;

function PhLvlOn : boolean;                { the game has experience levels (PHost 4) }
  begin
    PhLvlOn:=PhOn and (NumExperienceLevels>0) and (PHOSTver>='4');
  end;

function PhLvl (lr:LRType) : int;
  begin
    if PhLvlOn then PhLvl:=Min(PhSimLvl[lr],Min(NumExperienceLevels,10)) else PhLvl:=0;
  end;

function PhEMod (const a:IArr11; lvl:int) : int;
  begin
    if (lvl>=1) and (lvl<=10) then PhEMod:=a[lvl] else PhEMod:=0;
  end;

function PhESB (lr:LRType; pln:boolean) : longint;   { engine shield bonus in % }
  var b : longint;
  begin
    b:=0;
    if IsESBonus and ((not pln) or AllowESBonusAgainstPlanets) then b:=pESBonus[PhPl(lr)];
    PhESB:=b+PhEMod(EModEngineShieldBonusRate,PhLvl(lr));
  end;

function PhDamTech (tech,dmg:int) : int;   { getDamageTech: tech the damaged base can use }
  var m : int;
  begin
    m:=(100-dmg) div 10;
    if tech>m then tech:=m;
    if tech<=0 then tech:=1;
    PhDamTech:=tech;
  end;

function PhPlnTorpType : int;              { torpedo type of the planet (PlanetsHaveTubes) }
  var ed,t : longint;
  begin
    ed:=longint(v[Right].shpw)*(100-Max(0,Min(v[Right].dam,100))) div 100;
    t:=PhRound(Sqrt(ed/2.0));
    if (v[Right].crew<>0) and (PhDamTech(PhPlnTT,v[Right].Tl)>t) then t:=PhDamTech(PhPlnTT,v[Right].Tl);
    if t>10 then t:=10;
    if t<0 then t:=0;
    PhPlnTorpType:=t;
  end;

{ the units of d as PHost sets them up (after the THost setup of StartCombat
  and DoSimFights, which this replaces) }
procedure PhUnits (pln:boolean);
  var lr        : LRType;
      pl,lvl,lim,bonus,h,dm,bdef,bftr,tt,tubes : int;
      ed,ebd,t,n : longint;
      armed,fed,base : boolean;
  begin
    for lr:=Left to Right do
    if not (pln and (lr=Right)) then
    with d.dd[lr] do
    begin
      pl:=PhPl(lr); lvl:=PhLvl(lr); h:=v[lr].hull;
      armed:=(v[lr].weaps>0) or (v[lr].bays>0) or (v[lr].launs>0);
      fed:=(race=1) and (VCSet and 1=0);
      dam:=v[lr].dam; crew:=v[lr].crew;
      wl:=v[lr].Wl; weaps:=v[lr].weaps; bays:=v[lr].bays;
      tl:=v[lr].Tl; launs:=v[lr].launs; tfn:=v[lr].TFn;
      d.shpw[lr]:=v[lr].shpw;                           { engine shield bonus }
      t:=PhESB(lr,pln);
      if (t<>0) and (v[lr].El in [1..9]) then inc(d.shpw[lr],t*Engines[v[lr].El].cost div 100);
      if fed then inc(d.shpw[lr],50);                   { Fed: +50 kt, shields +25 after the fight }
      d.shld[lr]:=Max(0,Min(v[lr].shld,100-dam));
      if not armed then d.shld[lr]:=0;                  { freighters have no shields }
      bonus:=ExtraFighterBays[pl]+PhEMod(EModExtraFighterBays,lvl);
      if bays<>0 then inc(bays,bonus);
      if not fed then                                   { damage limits, Lizards 150 % }
      begin
        lim:=IIF(race=2,150,100);
        launs:=Min(launs,Hulls[h].launchers-longint(Hulls[h].launchers)*dam div lim);
        bays:=Min(bays,(Hulls[h].bays+bonus)-longint(Hulls[h].bays+bonus)*dam div lim);
        weaps:=Min(weaps,Hulls[h].weapons-longint(Hulls[h].weapons)*dam div lim);
      end;
      weaps:=Max(0,weaps); bays:=Max(0,bays); launs:=Max(0,launs);
      if launs=0 then tl:=0;
      if (launs=0) and (bays=0) then tfn:=0;
      if weaps=0 then wl:=0;
      if lvl>0 then weaps:=weaps or (lvl shl 8);        { PVCRALG: the level in the high byte }
    end;
    if pln then
    with d.dd[Right] do
    begin
      pl:=PhPl(Right); lvl:=PhLvl(Right);
      dm:=Max(0,Min(v[Right].dam,100));                  { planet damage }
      base:=v[Right].crew<>0;
      if base then begin bdef:=v[Right].launs; bftr:=v[Right].TFn end else begin bdef:=0; bftr:=0 end;
      ed:=longint(v[Right].shpw)*(100-dm) div 100;
      ebd:=(longint(v[Right].shpw)+bdef)*(100-dm) div 100;
      id:=0; crew:=0; dam:=dm;
      tfn:=PhRound(Sqrt(ed))+bftr;
      wl:=PhRound(Sqrt(ed/2.0));
      if base and (PhDamTech(v[Right].Wl,v[Right].Tl)>wl) then wl:=PhDamTech(v[Right].Wl,v[Right].Tl);
      if wl<1 then wl:=1;
      if wl>10 then wl:=10;
      t:=PhRound(Sqrt(ebd/3.0));
      if t>IIF(AllowAlternativeCombat,20,10) then t:=IIF(AllowAlternativeCombat,20,10);
      weaps:=t or (lvl shl 8);
      bays:=tfn-bftr;
      if base then inc(bays,5);
      tl:=0; launs:=0;
      d.shpw[Right]:=100+ed+longint(bdef)*(100-dm) div 100;
      d.shld[Right]:=v[Right].shld;
      PhTorpT:=0; PhTorps0:=0; PhTorps1:=0;
      if CombatCfg.PlanetsHaveTubes then
      begin
        tt:=PhPlnTorpType;
        tubes:=Min(PhRound(Sqrt(ebd/4.0)),20);
        n:=longint(PlanetaryTorpsPerTube[pl]+PhEMod(EModPlanetaryTorpsPerTube,lvl))*tubes;
        if (UseBaseTorpsInCombat[pl]<>0) and (tt>0) and (Torps[tt].cost>0) then
          inc(n,PhPlnBTC div Torps[tt].cost);
        if n>255 then n:=255;
        if n<0 then n:=0;
        if (tt>0) and (tubes>0) then
        begin
          tl:=tt;
          launs:=smallint(word(tubes or (n shl 8)));   { PVCRALG: tubes low byte, torpedoes high byte }
          PhTorpT:=tt; PhTorps0:=n; PhTorps1:=n;
        end;
      end;
      bfn:=tfn;
    end;
  end;

{ after the fight: the Fed shield bonus (PHost: +25 % after each fight), the
  torpedoes the planet has left }
procedure PhAfterFight (pln:boolean);
  var lr : LRType;
  begin
    if pln and (PhTorps0>0) then PhTorps1:=VcrObjInfo(vsRight).numTorps;
    if VCSet and 1=0 then
      for lr:=Left to Right do
        if ((lr=Left) or not pln) and (d.dd[lr].race=1) and (d.dd[lr].crew>0) and (d.dd[lr].dam<100) and
           not (d.dd[lr].pic in [ExplPic,SurrPic]) then
          d.shld[lr]:=Min(d.shld[lr]+25,Max(0,100-d.dd[lr].dam));
  end;

{ R (take the result) for a PHost planet: unpackPlanet of PCC2ng }
procedure PhPlanetResult;
  var nb : longint;
  begin
    v[Right].dam:=Max(0,Min(d.dd[Right].dam,100));
    if v[Right].crew<>0 then
    begin
      nb:=longint(v[Right].TFn)-(bfn-d.dd[Right].tfn);  { fighters lost: first those of the base }
      if nb<0 then begin v[Right].shpw:=Max(0,v[Right].shpw+nb); v[Right].TFn:=0 end
              else v[Right].TFn:=nb;
      if (PhTorpT>0) and (PhTorps1<PhTorps0) and (UseBaseTorpsInCombat[PhPl(Right)]<>0) then
        PhPlnBTC:=Max(0,PhPlnBTC-longint(PhTorps0-PhTorps1)*Torps[PhTorpT].cost);
    end;
  end;

{ the result lines of a PHost planet }
procedure PhWritePlanet;
  var nb,df : longint;
  begin
    nb:=longint(v[Right].TFn)-(bfn-d.dd[Right].tfn);
    df:=v[Right].shpw;
    if (v[Right].crew<>0) and (nb<0) then df:=Max(0,df+nb);
    OutTextXY(SX[Right],ResY+2*12,'Defense     : '+NStr0(df));
    if v[Right].crew<>0 then OutTextXY(SX[Right],ResY+3*12,'Fighters    : '+NStr0(Max(nb,0)));
    if PhTorps0>0 then OutTextXY(SX[Right],ResY+4*12,'Torpedoes   : '+NStr0(PhTorps1));
  end;

{ the experience level and the engine shield bonus beside the unit }
procedure PhDrawExtra (lr:LRType);
  var t : longint;
  begin
    Clear(SX[lr]+21*8,192,SX[lr]+26*8-1,199);
    if PhLvlOn then
    begin
      SetColor(White);
      OutTextXY(SX[lr]+21*8,192,'Lvl '+NStr0(PhLvl(lr)));
    end;
    if PhOn and (v[lr].hull<>0) then
    begin
      Clear(SX[lr]+16*8,120,SX[lr]+24*8-1,127);
      t:=PhESB(lr,v[Right].hull=0);
      SetColor(LightGray);
      if t<>0 then OutTextXY(SX[lr]+16*8,120,'ESB '+NStr0(t)+'%');
    end;
  end;

{ the PHost lines of the planet: damage, torpedo tech and torpedoes of the base }
procedure PhDrawPln;
  var tt : int;
  begin
    Clear(SX[Right],156,SX[Right]+24*8-1,180+7);
    SetColor(White);
    OutTextXY(SX[Right],156,'Damage      : '+NStr0(Max(0,Min(v[Right].dam,100)))+'%');
    if (v[Right].crew<>0) and CombatCfg.PlanetsHaveTubes then
    begin
      OutTextXY(SX[Right],168,' Torp. tech : '+NStr0(PhPlnTT));
      tt:=PhPlnTorpType;
      if (UseBaseTorpsInCombat[PhPl(Right)]<>0) and (tt>0) and (Torps[tt].cost>0) then
        OutTextXY(SX[Right],180,' Base torps : '+NStr0(PhPlnBTC div Torps[tt].cost)+' '+Torps[tt].name);
    end;
  end;

{ 4.1.73: ids of real objects for the experience level }
function PhShipId (p:sptr) : int;
  var i : int;
  begin
    PhShipId:=0;
    if p=nil then Exit;
    for i:=1 to NUM_SHIPS do if TTurn^.data^.ship[i]=p then begin PhShipId:=i; Exit end;
  end;
function PhBaseId (p:bptr) : int;
  var i : int;
  begin
    PhBaseId:=0;
    if p=nil then Exit;
    for i:=1 to NUM_PLANETS do if TTurn^.data^.base[i]=p then begin PhBaseId:=i; Exit end;
  end;

{ a real planet/base: the base torpedoes as their value, no damage, level from util.dat }
procedure PhFromBase (b:bptr);
  var i : int;
  begin
    v[Right].dam:=0;
    PhSimLvl[Right]:=GetPlanetExpLevel(PhBaseId(b));   {4.1.73: experience level of the planet}
    PhPlnBTC:=0;
    if b=nil then Exit;
    PhPlnTT:=Max(1,b^.Tl);
    for i:=1 to 10 do
      if b^.TT[i]>0 then inc(PhPlnBTC,longint(b^.TT[i])*Torps[i].cost);
  end;

procedure WriteAtt;
  var	s	: string[38];
  begin
    SetColor(_Yellow);
    OutTextXY(HeadX,0,'COMBAT SIMULATOR');
    SetLineStyle(SolidLn,0,NormWidth);
    Line(HeadX,12,HeadX+16*8-1,12);
    OutTextXY(StartX,StartY,'S');
    OutTextXY(48,PromptY,'Enter  +     -                       Tab');
    OutTextXY(SettX+8,SettY+12,'E');
    OutTextXY(SettX+8,SettY+2*12,'F');
    OutTextXY(SettX+6*8,SettY+3*12,'L');
    OutTextXY(SettX+2*8,SettY+4*12,'o');
    OutTextXY(SettX+8,SettY+5*12,'A');
    OutTextXY(SettX+8*8,SettY+6*12,'1 9');
    OutTextXY(SettX+8,SettY+7*12,'N');                 {4.1.64}
    SetColor(White);
    OutTextXY(VersusX,VersusY,'versus');
    OutTextXY(SettX,SettY,'Settings:');
    Clear(SettX+14*8,SettY+12,SettX+18*8-1,SettY+6*12+7);
    if ESBonus=0 then s:='OFF' else s:=NStr(ESBonus)+'%';
    if PhOn then                       {4.1.73: per player - the values of the two units}
      if PhESB(Left,v[Right].hull=0)<>PhESB(Right,No) then s:='L/R'
      else if PhESB(Left,v[Right].hull=0)=0 then s:='OFF' else s:=NStr(PhESB(Left,v[Right].hull=0))+'%';
    OutTextXY(SettX+2*8,SettY+12,'ngine bonus '+s);
    if VCSet and 1=0 then s:='ON' else s:='OFF';
    OutTextXY(SettX+2*8,SettY+2*12,'ed bonus    '+s);
    if VCSet and 4=0 then s:='ON' else s:='OFF';
    OutTextXY(SettX+8,SettY+3*12,'Anti- eftWin '+s);
    if VCSet and 8=0 then s:='OFF' else s:='ON';
    OutTextXY(SettX+8,SettY+4*12,'S und        '+s);
    if VCSet and 2=0 then s:='ON' else s:='OFF';
    OutTextXY(SettX+2*8,SettY+5*12,'nimation    '+s);
    OutTextXY(SettX+8,SettY+6*12,'Speed ( - )  '+chr(VCSpeed+ord('0')));
    Clear(SettX+14*8,SettY+7*12,639,SettY+7*12+7);
    case VCNum of 0 : s:='1'; 1 : s:='10'; 2 : s:='100'; 3 : s:='1000'; else s:='10000' end;
    OutTextXY(SettX+2*8,SettY+7*12,'o. fights   '+s);   {4.1.64: without animation}
    OutTextXY(StartX+8,StartY,'IMULATE');
    OutTextXY(0,PromptY,'Press      ,   and   to modify parameters,     to swap ships');
    OutTextXY(48,PromptY+12,'Space to accept');
    s:='locked known ship/planet (if any)';
    if (ltype=LockP) or (ltype=LockS) then
    begin
      if ltype=LockP then
      begin
	if TTurn^.data^.planet[lock and LockLo]<>nil then
	  s:='planet '+PlanName^[lock and LockLo];
      end
      else if (lship<>nil) and (lship^.hull>0) then
	begin
	  s:=Hulls[lship^.hull].name; Trim(s);
	  if lship^.name[1]<>' ' then
	  begin
	    s:=s+' "'+lship^.name;
	    RTrim(s); s:=s+'"';
	  end;
	end;
      SetColor(_Yellow);
      OutTextXY(48,PromptY+12,'Space');
    end;
    SetColor(White);
    OutTextXY(176,PromptY+12,s);
  end;

procedure ClearResult;
  begin
    if result then
    begin
      Clear(0,ResultY,479,ResY+4*12+7);
      Clear(ViewX,ViewY,ViewX+4*8-1,ViewY+7);
      result:=Off;
    end;
  end;

procedure ClearStats;
  begin
    Clear(0,ResY+5*12,639,ResY+6*12+7);
  end;

procedure WriteResult;
  var	s	: string[4];
	lr	: LRType;
	x	: int;
  begin
    ClearResult;
    SetColor(_Yellow);
    OutTextXY(ResultX,ResultY,'R');
    OutTextXY(ViewX,ViewY,'V');
    SetColor(White);
    OutTextXY(ResultX+8,ResultY,'esult');
    OutTextXY(ViewX+8,ViewY,'iew');
    for lr:=Left to Right do
    with d.dd[lr] do
    begin
      SetColor(White);
      Str(d.shld[lr],s);
      OutTextXY(SX[lr],ResY,'Shield      : '+s+'%');
      Str(dam,s);
      OutTextXY(SX[lr],ResY+12,'Damage      : '+s+'%');
      if (lr=Left) or (d.planet=0) then
      begin
	Str(crew,s);
	OutTextXY(SX[lr],ResY+2*12,'Crew        : '+s);
	Str(tfn,s);
	if v[lr].bays>0 then OutTextXY(SX[lr],ResY+3*12,'Fighters    : '+s)
	else if v[lr].launs>0 then OutTextXY(SX[lr],ResY+3*12,'Torpedoes   : '+s);
      end
      else if PhOn then PhWritePlanet   {4.1.73}
      else begin
	Str(Max(v[Right].shpw-Round(v[Right].shpw*dam/100)-Max(bfn-tfn-v[Right].TFn,0),0),s);
	OutTextXY(SX[Right],ResY+2*12,'Defense     : '+s);
	if v[Right].crew<>0 then
	begin
	  Str(Max(v[Right].TFn-(bfn-tfn),0),s);
	  OutTextXY(SX[Right],ResY+3*12,'Fighters    : '+s);
	  Str(dam+v[Right].Tl,s);
	  OutTextXY(SX[Right],ResY+4*12,'Base damage : '+s+'%');
	end;
      end;
      x:=ResultX+IIF(lr=Left,-ResGX-24,6*8-2+ResGX);
      if pic=ExplPic then
      begin
	SetColor(_Red);
	SetLineStyle(SolidLn,0,ThickWidth);
	Line(x,ResGY,x+25,ResGY+25);
	Line(x,ResGY+25,x+25,ResGY);
	SetLineStyle(SolidLn,0,NormWidth);
      end
      else if pic=SurrPic then
      begin
	SetFillStyle(1,White);
	Bar(x,ResGY,x+25,ResGY+10);
	Line(x,ResGY+11,x,ResGY+25);
      end;
    end;
    result:=On;
  end;

procedure LoadPicture (lr:LRType);
  var	pic	: byte;
  begin
    Clear(SX[lr]+RX,RY,SX[lr]+RX+103,RY+103);
    pic:=v[lr].pic;
    if (pic<=0) or (pic>151) then pic:=111;
    LoadPic(lr,pic,pic in RotPic,(lr=Right) xor (pic in FliPic),Yes,Yes);
    SetPal;
  end;

procedure DrawPicture (lr:LRType);
  begin
  	if useSVGA then
  	begin
        convertImage(img[lr]^,img256);
        PortPutPic(SX[lr]+RX+(104-img[lr]^[1]) div 2,RY+(104-img[lr]^[2]) div 2,img256,NormalPut);
    end
    else
        PortPutPic(SX[lr]+RX+(104-img[lr]^[1]) div 2,RY+(104-img[lr]^[2]) div 2,img[lr]^,NormalPut);
  end;

procedure FillShip (lr:LRType; hull:word);
  begin
    if v[lr].weaps>0 then wl0:=v[lr].Wl;
    if v[lr].launs>0 then tl0:=v[lr].Tl;
    el0:=v[lr].El; if not (el0 in [1..9]) then el0:=9;
    FillChar(v[lr],VRSize,0);
    with Hulls[hull] do
    begin
      v[lr].hull:=hull;
      v[lr].shpw:=mass;
      FillChar(v[lr].name,20,' ');
      Move(name[1],v[lr].name,18);
      v[lr].dam:=0;
      v[lr].crew:=crew;
      v[lr].w0:=0;
      v[lr].owner:=IIF(hull in [1..13,19,20],1,
		   IIF(hull in [21..25,49],2,
		   IIF(hull in [42..46,50],5,3)));
      v[lr].pic:=pic;
      LoadPicture(lr);
      v[lr].weaps:=weapons;
      if weapons>0 then	v[lr].Wl:=IIF(wl0 in [1..10],wl0,10);
      v[lr].bays:=bays;
      v[lr].launs:=launchers;
      if launchers>0 then v[lr].Tl:=IIF((tl0>=1) and (tl0<=IIF(Addon.NU,11,10)),tl0,10); {4.0.29}
      if (bays or launchers)<>0 then v[lr].TFn:=cargo;
      if (weapons or bays or launchers)<>0 then v[lr].shld:=100;
      v[lr].El:=el0;
    end
  end;

const NuSimRad : boolean = No;      {4.1.14: the base of the planet is radiation shielded}
      NuSimSSG : array [LRType] of byte = (0,0);   {4.1.19: Shield Generators (Saber) with this ship, 0..2}

{ 4.1.19: highest shield of the ship: 100 less the damage; an undamaged ship
  with Shield Generator support 25 more for each generator }
function NuShieldMax (lr:LRType) : int;
  var m : int;
  begin
    m:=100-IIF((v[lr].owner=2) and not (PHOST and not Addon.NU),Max(v[lr].dam-50,0),v[lr].dam);   {4.1.73: PHost: 100-damage}
    if Addon.NU and (NuSimSSG[lr]>0) and (v[lr].hull<>0) and (v[lr].dam<=0) then m:=100+25*NuSimSSG[lr];
    NuShieldMax:=Max(0,m);
  end;

procedure DrawPln;
  var	s	: string[6];
  begin
    SetColor(White);
    with v[Right] do
    begin
      Str(shpw,s);
      OutTextXY(SX[Right],72,'Defense     : '+s);
      Str(shld:3,s);
      OutTextXY(SX[Right],84 ,'Shield      : '+s+'%');
      OutTextXY(SX[Right],96,'Base        : '+chr(IIF(crew=0,ord('N'),IIF(Addon.NU and NuSimRad,ord('R'),ord('Y')))));
      if crew<>0 then
      begin
	Str(launs,s);
	OutTextXY(SX[Right],108,' Defense    : '+s);
	Str(Tl:3,s);
	OutTextXY(SX[Right],120,' Damage     : '+s+'%');
	Str(Wl,s);
	OutTextXY(SX[Right],132,' Weapon lvl : '+s);
	Str(TFn,s);
	OutTextXY(SX[Right],144,' Fighters   : '+s);
      end
      else Clear(SX[Right],108,SX[Right]+20*8-1,144+7);
      OutTextXY(SX[Right],192,'Owning race : '+RName[owner]);
      if PhOn then begin PhDrawPln; PhDrawExtra(Right) end;   {4.1.73}
      if crew=0 then pic:=RFPlan[Random(12)+1]
		else pic:=RFBase;
      LoadPicture(Right);
      DrawPicture(Right);
    end;
    OutTextXY(SX[Right],44,'Planet');
  end;

procedure DrawShip (lr:LRType);
  var	s	: string[4];
  begin
    with v[lr] do
    begin
      Clear(SX[lr]-8,44,SX[lr]+20*8-1,199);
      SetColor(_Yellow);
      if name[1]=#0 then
      begin
	OutTextXY(SX[lr],56,'<None>');
	Exit;
      end;
      OutTextXY(SX[lr],56,name);
      if hull=0 then begin DrawPln; Exit end;
      SetColor(White);
      Str(shpw,s);
      OutTextXY(SX[lr],72 ,'Shield power: '+s);
      if (weaps or bays or launs)<>0 then
      begin
	Str(shld:3,s);
	OutTextXY(SX[lr],84 ,'Shield      : '+s+'%');
	if Addon.NU and (NuSimSSG[lr]>0) then       {4.1.19}
	begin
	  SetColor(Yellow);
	  OutTextXY(SX[lr]+19*8,84,'+'+chr(48+NuSimSSG[lr])+'G');
	  SetColor(White);
	end;
      end;
      Str(dam:3,s);
      OutTextXY(SX[lr],96 ,'Damage      : '+s+'%');
      Str(crew,s);
      OutTextXY(SX[lr],108,'Crew        : '+s);
      Str(El,s);
      OutTextXY(SX[lr],120,'Engine level: '+s);
      if Wl>0 then
      begin
	OutTextXY(SX[lr],132,'Weapon level: '+WName[Wl]);
	Str(weaps,s);
	OutTextXY(SX[lr],144,'Weapons     : '+s);
      end;
      if Tl>0 then
      begin
	OutTextXY(SX[lr],156,'Torp. level : '+Torps[Tl].name);
	Str(launs,s);
	OutTextXY(SX[lr],168,'T-Launchers : '+s);
	Str(TFn,s);
	OutTextXY(SX[lr],180,'Torpedoes   : '+s);
      end;
      if bays>0 then
      begin
	Str(bays,s);
	OutTextXY(SX[lr],168,'Fighter bays: '+s);
	Str(TFn,s);
	OutTextXY(SX[lr],180,'Fighters    : '+s);
      end;
      OutTextXY(SX[lr],192,'Owning race : '+RName[owner]);
      PhDrawExtra(lr);                  {4.1.73}
      DrawPicture(lr);
    end;
    if lr=Right then OutTextXY(SX[Right],44,'Ship');
  end;

procedure GetResult;
  var	lr	: LRType;
  begin
    for lr:=Left to Right do
    with d.dd[lr] do
      if not (pic in [ExplPic,SurrPic]) then
      begin
	v[lr].shld:=d.shld[lr];
	if (lr=Left) or (d.planet=0) then
	begin
	  v[lr].dam:=dam;
	  v[lr].crew:=crew;
	  v[lr].tfn:=tfn;
	end
	else if PhOn then PhPlanetResult   {4.1.73}
	else begin
	  v[Right].shpw:=Max(v[Right].shpw-Round(v[Right].shpw*dam/100)-Max(bfn-tfn-v[Right].TFn,0),0);
	  if v[Right].crew<>0 then
	  begin
	    v[Right].launs:=Max(v[Right].launs-Round(v[Right].launs*dam/100),0);
	    v[Right].Wl:=Max(v[Right].Wl-Round(v[Right].Wl*dam/100),1);
	    v[Right].TFn:=Max(v[Right].TFn-(bfn-tfn),0);
	    inc(v[Right].Tl,dam);
	    if v[Right].Tl>99 then
	    begin
	      v[Right].crew:=0;
	      v[Right].name:=PBName2;
	      v[Right].launs:=0;
	      v[Right].Tl:=0;
	      v[Right].dam:=0;
	      v[Right].TFn:=0;
	    end;
	  end;
	end;
	DrawShip(lr);
      end;
  end;

procedure ModShip (lr:LRType; n:byte);

  function EnterRace (x,y,ha0:int; restore: boolean) : int;
    const xsize=8; lines=4; cI=White; cH=Yellow; cB=White;
    var   i : int;
    begin
      NewMenu;
      for i:=1 to 5 do if i<>4 then AddMenuItem(RName[i],cI,Yes);
      ChooseMenu(x,y,x,x+xsize*8,lines,cB,cH,ha0,No,restore,-1);
      if (MenuKey=13) and (MenuValue>0) and (MenuValue<=4) then begin
        for i:=1 to 5 do if RName[i]=MenuString then 
          begin  EnterRace:=i; Break;  end;
      end else EnterRace:=ha0;
      NewMenu;
    end;

  var	s	: str20;
	ls	: byte absolute s;
	a	: int;
	i,k	: word;
	x1,x2,y	: int;
	nlr	: LRType;
  begin
    nlr:=LRtype(byte(lr) xor 1);
    case n of
      0	: begin				{ ship/planet }
	    rhull0:=v[Right].hull;
	    v[Right].hull:=0;
	    v[Right].name:=PBName1;
	    v[Right].shpw:=100;
	    v[Right].shld:=100;
	    v[Right].crew:=100;
	    v[Right].launs:=10;
	    v[Right].Tl:=0;
	    v[Right].Wl:=1;
	    v[Right].TFn:=20;
	    if not (v[Right].owner in [1,2,3,5]) then v[Right].owner:=3;
	    DrawShip(Right);
	  end;
      1	: begin				{ hull }
	    x1:=SX[lr]; x2:=x1+20*8-1; y:=56;
	    MenuHiliteColor:=_Gray;
	    k:=EnterHullSim(x1,y,v[lr].hull,No);   {4.1.78: hulls of this game, by number}
	    MenuHiliteColor:=DefaultHilite;
	    if (MenuKey=13) and (k in [1..NUM_HULLS]) then
	      begin FillShip(lr,k); halpha[lr]:=MenuValue end;
	    DrawShip(lr);
	  end;
      3	: if Addon.NU and ((ch=ord('+')) or (ch=ord('-'))) then   {4.1.19: +/- = Shield Generators with the ship}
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
	    x1:=SX[lr]+14*8; x2:=x1+3*8-1; y:=84;
	    Clear(x1,y,x2,y+7);
	    s:=GetStr(x1,y,3);
	    Val(s,k,a);
	    if (k>0) or ((k=0) and (s[1]='0')) then v[lr].shld:=k;
	    v[lr].shld:=Max(0,Min(v[lr].shld,NuShieldMax(lr)));   {4.1.19}
	    Clear(x1,y,x2,y+7);
	    Str(v[lr].shld:3,s);
	    SetColor(White);
	    OutTextXY(x1,y,s);
	  end;
      4	: begin					{ damage }
	    x1:=SX[lr]+14*8; x2:=x1+3*8-1; y:=96;
	    Clear(x1,y,x2,y+7);
	    s:=GetStr(x1,y,3);
	    Val(s,k,a);
	    if (k>0) or ((k=0) and (s[1]='0')) then v[lr].dam:=Min(k,IIF(v[lr].owner=2,150,99));
	    v[lr].shld:=Max(0,Min(v[lr].shld,NuShieldMax(lr)));   {4.1.19}
	    DrawShip(lr);
	  end;
      5	: begin					{ crew }
	    x1:=SX[lr]+14*8; x2:=x1+4*8-1; y:=108;
	    Clear(x1,y,x2,y+7);
	    s:=GetStr(x1,y,4);
	    Val(s,k,a);
	    if k>0 then v[lr].crew:=Min(k,Max(Hulls[v[lr].hull].crew,10));
	    Clear(x1,y,x2,y+7);
	    Str(v[lr].crew,s);
	    SetColor(White);
	    OutTextXY(x1,y,s);
	  end;
      6 : begin                                 { El }
            x1:=SX[lr]+14*8; x2:=x1+8-1; y:=120;
            case ch of
              ord('-'): if (v[lr].El>1) then dec(v[lr].El);
              ord('+'): if (v[lr].El<9) then inc(v[lr].El);
              13 : begin
                     MenuHiliteColor:=_Gray;
                     k:=EnterEngine(x1,y,v[lr].El,Yes);
                     MenuHiliteColor:=DefaultHilite;
                     if (MenuKey=13) and (MenuValue<>v[lr].El) and (k in [1..9]) then
                       v[lr].El:=MenuValue
            end;   end;
            Clear(x1,y,x2,y+7);
            SetColor(White);
            OutTextXY(x1,y,chr(ord('0')+v[lr].El));
          end;
      7 : if (v[lr].weaps>0) then begin         { Wl }
            x1:=SX[lr]+14*8; x2:=x1+6*8-1; y:=132;
            case ch of 
              ord('-') : if (v[lr].Wl>1) then dec(v[lr].Wl);
              ord('+') : if (v[lr].Wl<10) then inc(v[lr].Wl);
              13 : begin
                     MenuHiliteColor:=_Gray;
                     k:=EnterBeam(x1,y,v[lr].Wl,Yes);
                     MenuHiliteColor:=DefaultHilite;
                     if (MenuKey=13) and (MenuValue<>v[lr].Wl) and (k in [1..10]) then
                       v[lr].Wl:=MenuValue
            end;   end;
            Clear(x1,y,x2,y+7);
            SetColor(White);
            OutTextXY(x1,y,WName[v[lr].Wl]);
          end;
      8	: if (v[lr].weaps>=0) and			{ weaps }
	     (((ch=ord('-')) and (v[lr].weaps>0)) or
	     ((ch=ord('+')) and (v[lr].weaps<Hulls[v[lr].hull].weapons))) then
	  begin
	    x1:=SX[lr]+14*8; x2:=x1+2*8-1; y:=144;
	    if ch=ord('-') then dec(v[lr].weaps)
			   else inc(v[lr].weaps);
	    Clear(x1,y,x2,y+7);
	    SetColor(White);
	    Str(v[lr].weaps,s);
	    OutTextXY(x1,y,s);
	  end;
      9 : if (v[lr].launs>0) then begin         { Tl }
            x1:=SX[lr]+14*8; x2:=x1+6*8-1; y:=156;
            case ch of 
              ord('-') : if (v[lr].Tl>1) then dec(v[lr].Tl);
              ord('+') : if (v[lr].Tl<IIF(Addon.NU,11,10)) then inc(v[lr].Tl); {4.0.29}
              13 : begin
                     MenuHiliteColor:=_Gray;
                     k:=EnterTorp(x1,y,v[lr].Tl,Yes);
                     MenuHiliteColor:=DefaultHilite;
                     if (MenuKey=13) and (MenuValue<>v[lr].Tl) and (k in [1..11]) then
                       v[lr].Tl:=MenuValue
            end;   end;
            Clear(x1,y,x2,y+7);
            SetColor(White);
            OutTextXY(x1,y,Torps[v[lr].Tl].name);
          end;
      10: if (v[lr].launs>=0) then		{ launs }
	  begin
	    if (((ch=ord('-')) and (v[lr].launs>0)) or
	       ((ch=ord('+')) and (v[lr].launs<Hulls[v[lr].hull].launchers))) then
	    begin
	      x1:=SX[lr]+14*8; x2:=x1+2*8-1; y:=168;
	      if ch=ord('-') then dec(v[lr].launs)
			     else inc(v[lr].launs);
	      Clear(x1,y,x2,y+7);
	      SetColor(White);
	      Str(v[lr].launs,s);
	      OutTextXY(x1,y,s);
	    end
	  end;
      11: if (v[lr].launs>0) or (v[lr].bays>0) then	{ t/f }
	  begin
	    x1:=SX[lr]+14*8; x2:=x1+3*8-1; y:=180;
	    Clear(x1,y,x2,y+7);
	    s:=GetStr(x1,y,3);
	    Val(s,k,a);
	    if (k>0) or ((k=0) and (s[1]='0')) then v[lr].TFn:=Min(k,Hulls[v[lr].hull].cargo);
	    Clear(x1,y,x2,y+7);
	    Str(v[lr].TFn,s);
	    SetColor(White);
	    OutTextXY(x1,y,s);
	  end;
      12: begin						{ owner }
	    x1:=SX[lr]+14*8; x2:=x1+6*8-1;
	    y:=v[lr].owner;
          if (ch=13) then begin
            y:=IIF(y=5,3,IIF(y=3,4,y));
            MenuHiliteColor:=_Gray;
            y:=EnterRace(x1,192,y,Yes);
            MenuHiliteColor:=DefaultHilite;
            if (MenuKey=27) then y:=v[lr].owner;
	    end else repeat
	      if ch=ord('-') then dec(y) else inc(y);
	    until (y<>4) or Addon.NU;   {4.1.15}
	    v[lr].owner:=IIF(y=0,5,IIF(y=6,1,y));
	    y:=192;
	    Clear(x1,y,x2,y+7);
	    SetColor(White);
	    OutTextXY(x1,y,RName[v[lr].owner]);
	  end;
    end;
  end;

procedure PhModPln (n:byte);             {4.1.73: the PHost lines of the planet}
  var s : str20; a,k,tt,x1,y : int;
  begin
    x1:=SX[Right]+14*8;
    case n of
      9 : begin
            y:=156; Clear(x1,y,x1+4*8-1,y+7);
            s:=GetStr(x1,y,3); Val(s,k,a);
            if (k>0) or ((k=0) and (s[1]='0')) then v[Right].dam:=Max(0,Min(k,100));
          end;
      10: if (v[Right].crew<>0) and CombatCfg.PlanetsHaveTubes then
            if (ch=ord('-')) and (PhPlnTT>1) then dec(PhPlnTT)
            else if (ch=ord('+')) and (PhPlnTT<10) then inc(PhPlnTT);
      11: if (v[Right].crew<>0) and CombatCfg.PlanetsHaveTubes then
          begin
            tt:=PhPlnTorpType;
            y:=180; Clear(x1,y,x1+10*8-1,y+7);
            s:=GetStr(x1,y,4); Val(s,k,a);
            if ((k>0) or ((k=0) and (s[1]='0'))) and (tt>0) then PhPlnBTC:=longint(Max(0,k))*Torps[tt].cost;
          end;
    end;
    DrawPln;
  end;

procedure ModPln (n:byte);
  var	s	: str20;
	ls	: byte absolute s;
	a	: int;
	i,k	: int;
	x1,x2,y	: int;
  begin
    if PhOn and (n in [9..11]) then begin PhModPln(n); Exit end;   {4.1.73}
    case n of
      0	: begin FillShip(Right,rhull0); DrawShip(Right) end;
      1 : if v[Right].crew=0 then DrawShip(Right);
      2	: begin					{ planetary defense }
	    x1:=SX[Right]+14*8; x2:=x1+3*8-1; y:=72;
	    Clear(x1,y,x2,y+7);
	    s:=GetStr(x1,y,3);
	    Val(s,k,a);
	    if (k>0) or ((k=0) and (s[1]='0')) then v[Right].shpw:=k;
	    Clear(x1,y,x2,y+7);
	    Str(v[Right].shpw,s);
	    SetColor(White);
	    OutTextXY(x1,y,s);
	  end;
      3 : begin					{ shield }
	    x1:=SX[Right]+14*8; x2:=x1+3*8-1; y:=84;
	    Clear(x1,y,x2,y+7);
	    s:=GetStr(x1,y,3);
	    Val(s,k,a);
	    if (k>0) or ((k=0) and (s[1]='0')) then v[Right].shld:=Min(k,100);
	    Clear(x1,y,x2,y+7);
	    Str(v[Right].shld:3,s);
	    SetColor(White);
	    OutTextXY(x1,y,s);
	  end;
      4 : if Addon.NU and (ch=ord('+')) and (v[Right].crew<>0) then   {4.1.14: Y <-> R}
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
	    NuSimRad:=No;
	    x1:=SX[Right]+14*8; x2:=x1+1*8-1; y:=96;
	    v[Right].crew:=IIF(ch=ord('-'),0,100);
	    if v[Right].crew<>0 then v[Right].name:=PBName1
	    else begin
	      v[Right].name:=PBName2;
	      v[Right].launs:=0;
	      v[Right].Tl:=0;
	      v[Right].dam:=0;
	      v[Right].TFn:=0;
	    end;
	    Clear(x1,y,x2,y+7);
	    DrawPln;
	    SetColor(_Yellow);
	    Clear(SX[Right],56,SX[Right]+19*8-1,63);
	    OutTextXY(SX[Right],56,v[Right].name);
	  end;
      5	: if v[Right].crew<>0 then		{ base defense }
	  begin
	    x1:=SX[Right]+14*8; x2:=x1+3*8-1; y:=108;
	    Clear(x1,y,x2,y+7);
	    s:=GetStr(x1,y,3);
	    Val(s,k,a);
	    if (k>0) or ((k=0) and (s[1]='0')) then v[Right].launs:=Min(k,IIF(Addon.NU and NuSimRad,250,GetMaxDefenseOnBase(v[Right].owner)));
	    Clear(x1,y,x2,y+7);
	    Str(v[Right].launs,s);
	    SetColor(White);
	    OutTextXY(x1,y,s);
	  end;
      6	: if v[Right].crew<>0 then              { base damage }
	  begin
	    x1:=SX[Right]+14*8; x2:=x1+3*8-1; y:=120;
	    Clear(x1,y,x2,y+7);
	    s:=GetStr(x1,y,3);
	    Val(s,k,a);
	    if (k>0) or ((k=0) and (s[1]='0')) then v[Right].Tl:=Min(k,99);
	    Clear(x1,y,x2,y+7);
	    Str(v[Right].Tl,s);
	    SetColor(White);
	    OutTextXY(x1,y,s);
	  end;
      7	: if (v[Right].crew<>0) and			{ base Wl }
	     (((ch=ord('-')) and (v[Right].Wl>1)) or
	      ((ch=ord('+')) and (v[Right].Wl<10))) then
	  begin
	    x1:=SX[Right]+14*8; x2:=x1+2*8-1; y:=132;
	    if ch=ord('-') then dec(v[Right].Wl)
			   else inc(v[Right].Wl);
	    Clear(x1,y,x2,y+7);
	    Str(v[Right].Wl,s);
	    SetColor(White);
	    OutTextXY(x1,y,s);
	  end;
      8	: if v[Right].crew<>0 then		{ base fighters }
	  begin
	    x1:=SX[Right]+14*8; x2:=x1+2*8-1; y:=144;
	    Clear(x1,y,x2,y+7);
	    s:=GetStr(x1,y,2);
	    Val(s,k,a);
	    if (k>0) or ((k=0) and (s[1]='0')) then v[Right].TFn:=Min(k,IIF(Addon.NU and NuSimRad,80,GetMaxFightersOnBase(v[Right].owner)));
	    Clear(x1,y,x2,y+7);
	    Str(v[Right].TFn,s);
	    SetColor(White);
	    OutTextXY(x1,y,s);
	  end;
      12: begin				{ owner }
	    x1:=SX[Right]+14*8; x2:=x1+6*8-1;
	    y:=v[Right].owner;
	    repeat
	      if ch=ord('-') then dec(y) else inc(y);
	    until (y<>4) or Addon.NU;   {4.1.15}
	    v[Right].owner:=IIF(y=0,5,IIF(y=6,1,y));
	    y:=192;
	    Clear(x1,y,x2,y+7);
	    SetColor(White);
	    OutTextXY(x1,y,RName[v[Right].owner]);
	  end;
    end;
  end;

procedure AcceptShip (lr:LRType);
  begin
    with lship^ do
    begin
      FillShip(lr,hull);
      if name[1]<>#$FF then Move(name,v[lr].name,20);
      if damage<>-1 then v[lr].dam:=damage;
      if crew<>-1 then v[lr].crew:=crew;
      v[lr].owner:=IIF(Race[owner] in [1,2,3,5],Race[owner],IIF(Addon.NU and (Race[owner]=4),4,3));   {4.1.15: Fascist beams}
      PvcrSimPlayer[lr]:=owner;         {4.1.71}
      if ltype=LockS then PhSimLvl[lr]:=GetShipExpLevel(lock and LockLo) else PhSimLvl[lr]:=0;   {4.1.73: experience level}
      if (Wl<>-1) and (weapons<>-1) then
      begin
	v[lr].weaps:=weapons;
	v[lr].Wl:=Wl;
      end;
      if (Tl<>-1) and (launchers<>-1) then
      begin
	v[lr].Tl:=Tl;
	v[lr].launs:=launchers;
      end;
      if TFnum<>-1 then v[lr].TFn:=TFnum
      else if mass<>-1 then v[lr].TFn:=Min(mass-Hulls[hull].mass,v[lr].TFn);
      if (damage<>-1) and ((weapons>0) or (bays>0) or (launchers>0)) then
	v[lr].shld:=100-IIF(Race[owner]=2,Max(damage-50,0),damage);
      if El<>-1 then v[lr].El:=El;
    end;
  end;

procedure AcceptPln;
  var	p	: pptr;
	b	: bptr;
  begin
    p:=TTurn^.data^.planet[lock and LockLo];
    if p=nil then Exit;
    with v[Right] do
    begin
      v[Right].hull:=0;
      FillChar(name,20,' ');
      Move(PlanName^[lock and LockLo],name,20);
      owner:=IIF(Race[p^.owner] in [1,2,3,5],Race[p^.owner],IIF(Addon.NU and (Race[p^.owner]=4),4,3));   {4.1.15}
      PvcrSimPlayer[Right]:=p^.owner;   {4.1.71}
      if (p^.defense<>-1) then shpw:=p^.defense
      else if (p^.colonists>50) then shpw:=50+round(SQRT(p^.colonists-50))
      else if (p^.colonists>0) then shpw:=p^.colonists
      else shpw:=0;
      shld:=100;
      b:=TTurn^.data^.base[lock and LockLo];
      if b=nil then
      begin
	crew:=0;
	launs:=0;
	Tl:=0;
	TFn:=0;
	Wl:=1;
      end
      else begin
	crew:=100;
	launs:=b^.defense;
	Tl:=b^.damage;
	TFn:=b^.fighters;
	Wl:=b^.Wl;
      end;
    end;
    PhFromBase(b);                      {4.1.73}
    DrawShip(Right);
  end;

{ 4.0.29: planets.nu - what differs from the plain fight for these two ships.
  All of it comes from the settings of the game, so a classic game changes nothing.
    - torpedoes hit an elusive ship (squadrons; single gunboats where the game
      says so) only with the given rate, Quantum torpedoes a gravitonic ship
    - torpedo types have their own combat range
    - part of the fighter shots at an elusive ship or a Fed frigate miss }
const SsgMass : array [1..9] of int = (1,1,2,2,13,27,85,100,150);   {4.1.19: half the price of one engine}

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
    if pln and NuSimRad and (v[Right].crew<>0) then Note('radiation base +200 kt');   {4.1.14}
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
          NuSquad[lr]:=Yes;             {4.1.19}
          Note(side[lr]+' squadron');
        end;
        if (NuSimSSG[lr]>0) and (v[lr].El in [1..9]) then       {4.1.19}
        begin
          NuShMax[lr]:=100+25*NuSimSSG[lr];
          Note(side[lr]+' shield gen +'+NStr0(SsgMass[v[lr].El]*NuSimSSG[lr])+' kt');
        end;
      end;
    end;
    if pln and (NuHullOf(v[Left].hull)=2050) and (v[Right].owner<>1) then
    begin
      d.dd[Right].bays:=Max(0,d.dd[Right].bays-2);
      Note('planet bays -2');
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

{ 4.1.71: PHost games (not planets.nu) fight with the native PHost combat.
  PvSeed <> 0: the PHost random seed of the next fight (statistics), else
  the seed is the number 1..119 of the fight }
const   PvSeed  : word = 0;
function PvcrOn : boolean;
  begin
    PvcrOn:=PHOST and not Addon.NU;
  end;
function PvcrCaps : word;              { capabilities: those of the VCR file, else by host version }
  begin
    if VcrFileCaps<>0 then PvcrCaps:=VcrFileCaps
    else if PHOSTver>='4' then PvcrCaps:=7      { death ray, experience, beam behaviour 4.0k (as PCC2) }
    else PvcrCaps:=0;
  end;
procedure PvcrFight (Show:boolean);
  begin
    if PvSeed<>0 then d.K0:=int(PvSeed);
    if Show then CombatPHost(d,Show,VCSpeed,VCSet and 8<>0,No,PvcrCaps,PHOSTver>='3',Yes)
            else CombatPHost(d,No,0,No,No,PvcrCaps,PHOSTver>='3',Yes);
  end;

procedure StartCombat (RND:byte; Show:boolean);
  var	f	: file;
	pln	: boolean;
	i,k	: int;
	mw,mb,ml: byte;
	lr	: LRType;
  begin
    if (v[Left].name[1]=#0) or (v[Right].name[1]=#0) then Exit;
    pln:=(v[Right].hull=0);
    if RND>119 then RND:=1 else if RND=0 then RND:=119;
    RR:=RND;
    d.K0:=RR;
    d.int0:=0;
    if not pln then
    begin
      d.plnpic:=0; d.planet:=0;
      d.shpw[Left]:=v[Left].shpw+Engines[v[Left].El].cost*ESBonus div 100;
      d.shpw[Right]:=v[Right].shpw+Engines[v[Right].El].cost*ESBonus div 100;
    end
    else begin
      d.plnpic:=Random(49)+1;
      d.planet:=1;
      d.shpw[Left]:=v[Left].shpw;
      d.shpw[Right]:=v[Right].shpw+100+IIF(v[Right].crew=0,0,v[Right].launs) { Pl.def. }
                      +IIF(Addon.NU and NuSimRad and (v[Right].crew<>0),200,0);   {4.1.14}
      if not PhOn then v[Right].dam:=0;	{ pln: damage is always 0 }   {4.1.73: PHost: planet damage}
    end;
    Move(v[Left].name,d.dd[Left].name,42);
    Move(v[Right].name,d.dd[Right].name,22);
    if not pln then Move(v[Right].crew,d.dd[Right].crew,20)
    else with d.dd[Right] do
    begin
      id:=0;
      race:=v[Right].owner;			{ race }
      pic:=v[Right].pic;			{ pic }
      wl:=Max(1,Max(Min(Round(Sqrt(v[Right].shpw/2)),10),IIF(v[Right].crew<>0,v[Right].Wl,0)));	{ Wl }
      weaps:=Min(Round(Sqrt((d.shpw[Right]-100)/3)),10); { weaps }
      bays:=Round(Sqrt(v[Right].shpw));  	{ bays }
      tfn:=bays+v[Right].TFn;			{ TFn }
      if Addon.NU then                  {4.0a13: planets.nu: fewer bays than fighters}
      begin
        bays:=Trunc(Sqrt(v[Right].shpw));
        tfn:=Round(Sqrt(Max(v[Right].shpw,1)-0.75))+v[Right].TFn;
        if v[Right].shpw<1 then tfn:=v[Right].TFn;
      end;
      crew:=tfn;				{ crew }
      if v[Right].crew<>0 then inc(bays,5);	{ base: +5 bays }
      tl:=0; launs:=0;				{ Tl,launs }
      bfn:=tfn;
    end;
    for lr:=Left to Right do
    begin
      d.shld[lr]:=v[lr].shld;
      if (lr=Right) and pln then Break;
      if Addon.NU and NuInfo and (NuSimSSG[lr]>0) and (v[lr].El in [1..9]) then   {4.1.19: combat mass of the Shield Generator}
        inc(d.shpw[lr],SsgMass[v[lr].El]*NuSimSSG[lr]);
      if (d.dd[lr].race=1) and (VCSet and 1=0) then	{ VCSet and 1=0 -> Fed ON }
      begin
	inc(d.shpw[lr],50);
	if not Addon.NU then            {4.0a13: planets.nu recharges the Fed shields after the fight}
	d.shld[lr]:=Min(d.shld[lr]+25,100-d.dd[lr].dam);
	if d.dd[lr].bays>0 then inc(d.dd[lr].bays,3);
      end
      else begin
	k:=IIF(d.dd[lr].race=2,Max(d.dd[lr].dam-50,0),d.dd[lr].dam);
	if PHOST then
	with Hulls[v[lr].hull] do
	begin
	  mw:=weapons-weapons*k div 100;
	  mb:=bays-bays*k div 100;
	  ml:=launchers-launchers*k div 100;
	end
	else begin mw:=10-k div 10; mb:=mw; ml:=mb end;
	d.dd[lr].weaps:=Max(0,Min(d.dd[lr].weaps,mw));
	d.dd[lr].bays:=Max(0,Min(d.dd[lr].bays,mb));
	d.dd[lr].launs:=Max(0,Min(d.dd[lr].launs,ml));
      end;
    end;
    if (VCSet and 4=0) and (not pln) and
       (alw_rnd>=400) and ((d.shpw[Right]>140) or (Addon.NU and (d.shpw[Right]=140))) and (v[Left].bays>0) then {4.1.3}
      inc(d.shpw[Right],360);	{ Anti-LeftWin }
    if not Show and not VCQuiet then
    begin
      Clear(StartX-3*8,StartY,StartX+11*8-1,StartY+7);
      SetColor(White);
      OutTextXY(StartX-3*8,StartY,'SIMULATING....');
    end;
    NuCombatDefaults;                   {4.0.29}
    nunote:='';
    if PhOn then PhUnits(pln);         {4.1.73: the PHost units}
    if Addon.NU and NuInfo then NuRules(pln);
    if PvcrOn then PvcrFight(Show) else {4.1.71}
    Combat(d,Show,VCSpeed,VCSet and 8<>0,No);
    NuCombatDefaults;
    if PhOn then PhAfterFight(pln);    {4.1.73}
    if Addon.NU and (VCSet and 1=0) then        {4.0a13: Fed shields +25% after the fight}
      for lr:=Left to Right do
        if ((lr=Left) or not pln) and (d.dd[lr].race=1) and (d.dd[lr].crew>0) and (d.dd[lr].dam<100) then
          d.shld[lr]:=Min(d.shld[lr]+25,100-d.dd[lr].dam);
    if Addon.NU and NuInfo then                 {4.1.19: Shield Generator: +25% for each after the fight}
      for lr:=Left to Right do
        if ((lr=Left) or not pln) and (NuSimSSG[lr]>0) and (d.dd[lr].crew>0) and (d.dd[lr].dam<100) and
           not (d.dd[lr].pic in [ExplPic,SurrPic]) then
          d.shld[lr]:=Min(d.shld[lr]+25*NuSimSSG[lr],
                          IIF(d.dd[lr].dam<=0,100+25*NuSimSSG[lr],Max(0,100-d.dd[lr].dam)));
    if VCQuiet then Exit;               {4.1.64: many fights, the averages afterwards}
    if not Show then Clear(StartX-3*8,StartY,StartX+11*8-1,StartY+7);
    WriteAtt;
    WriteResult;
    WriteNuNote;                        {4.0.29}
    if Show then
      for lr:=Left to Right do
      begin
	if d.dd[lr].pic=ExplPic then LoadPicture(lr);
	DrawShip(lr);
      end;
  end;
  
{ 4.1.48: the future simulation - in how many of SimFN fights (in %) the
  own ship SimFA is lost against the ship SimFB, or against the planet
  SimFPl with its base SimFBs (SimFB=nil). Nothing is drawn. }
function DoSimFights : int;
  var	pln	: boolean;
	i,k,lost: int;
	mw,mb,ml: byte;
	lr	: LRType;
	RND	: byte;
	a,b	: sptr;
  procedure FromShip (lr:LRType; s:sptr);
    begin
      FillChar(v[lr],VRSize,0);
      with Hulls[s^.hull] do
      begin
	v[lr].hull:=s^.hull;
	v[lr].shpw:=mass;
	FillChar(v[lr].name,20,' ');
	Move(name[1],v[lr].name,18);
	v[lr].crew:=crew;
	v[lr].pic:=pic;
	v[lr].weaps:=weapons;
	if weapons>0 then v[lr].Wl:=10;
	v[lr].bays:=bays;
	v[lr].launs:=launchers;
	if launchers>0 then v[lr].Tl:=10;
	if (bays or launchers)<>0 then v[lr].TFn:=cargo;
	if (weapons or bays or launchers)<>0 then v[lr].shld:=100;
	v[lr].El:=9;
      end;
      with s^ do
      begin
	if damage>0 then v[lr].dam:=damage;
	if crew>0 then v[lr].crew:=crew;
	v[lr].owner:=IIF(Race[owner] in [1,2,3,5],Race[owner],IIF(Addon.NU and (Race[owner]=4),4,3));
	PvcrSimPlayer[lr]:=owner;           {4.1.71}
	PhSimLvl[lr]:=GetShipExpLevel(PhShipId(s));   {4.1.73: experience level}
	if (Wl>0) and (weapons>=0) then begin v[lr].weaps:=weapons; v[lr].Wl:=Wl end;
	if (Tl>0) and (launchers>=0) then begin v[lr].Tl:=Tl; v[lr].launs:=launchers end;
	if TFnum>=0 then v[lr].TFn:=TFnum
	else if mass>0 then v[lr].TFn:=Max(0,Min(mass-Hulls[hull].mass,v[lr].TFn));
	if (damage>=0) and ((v[lr].weaps>0) or (v[lr].bays>0) or (v[lr].launs>0)) then
	  v[lr].shld:=100-IIF(Race[owner]=2,Max(damage-50,0),damage);
	if (El>=1) and (El<=9) then v[lr].El:=El;
      end;
    end;
  procedure FromPlanet (p:pptr; bb:bptr);
    begin
      FillChar(v[Right],VRSize,0);
      with v[Right] do
      begin
	hull:=0;
	if bb<>nil then name:=PBName1 else name:=PBName2;
	owner:=IIF(Race[p^.owner] in [1,2,3,5],Race[p^.owner],IIF(Addon.NU and (Race[p^.owner]=4),4,3));
	PvcrSimPlayer[Right]:=p^.owner;     {4.1.71}
	if p^.defense>=0 then shpw:=p^.defense
	else if p^.colonists>50 then shpw:=50+Round(Sqrt(p^.colonists-50))
	else if p^.colonists>0 then shpw:=p^.colonists
	else shpw:=0;
	shld:=100;
	if bb=nil then begin crew:=0; launs:=0; Tl:=0; TFn:=0; Wl:=1 end
	else begin
	  crew:=100;
	  launs:=Max(0,bb^.defense);
	  Tl:=Max(0,bb^.damage);
	  TFn:=Max(0,bb^.fighters);
	  Wl:=Max(1,bb^.Wl);
	end;
      end;
      PhFromBase(bb);                   {4.1.73}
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
    pln:=(v[Right].hull=0);
    if RND>119 then RND:=1 else if RND=0 then RND:=119;
    RR:=RND;
    d.K0:=RR;
    d.int0:=0;
    if not pln then
    begin
      d.plnpic:=0; d.planet:=0;
      d.shpw[Left]:=v[Left].shpw+Engines[v[Left].El].cost*ESBonus div 100;
      d.shpw[Right]:=v[Right].shpw+Engines[v[Right].El].cost*ESBonus div 100;
    end
    else begin
      d.plnpic:=Random(49)+1;
      d.planet:=1;
      d.shpw[Left]:=v[Left].shpw;
      d.shpw[Right]:=v[Right].shpw+100+IIF(v[Right].crew=0,0,v[Right].launs) { Pl.def. }
                      +IIF(Addon.NU and NuSimRad and (v[Right].crew<>0),200,0);   {4.1.14}
      if not PhOn then v[Right].dam:=0;	{ pln: damage is always 0 }   {4.1.73: PHost: planet damage}
    end;
    Move(v[Left].name,d.dd[Left].name,42);
    Move(v[Right].name,d.dd[Right].name,22);
    if not pln then Move(v[Right].crew,d.dd[Right].crew,20)
    else with d.dd[Right] do
    begin
      id:=0;
      race:=v[Right].owner;			{ race }
      pic:=v[Right].pic;			{ pic }
      wl:=Max(1,Max(Min(Round(Sqrt(v[Right].shpw/2)),10),IIF(v[Right].crew<>0,v[Right].Wl,0)));	{ Wl }
      weaps:=Min(Round(Sqrt((d.shpw[Right]-100)/3)),10); { weaps }
      bays:=Round(Sqrt(v[Right].shpw));  	{ bays }
      tfn:=bays+v[Right].TFn;			{ TFn }
      if Addon.NU then                  {4.0a13: planets.nu: fewer bays than fighters}
      begin
        bays:=Trunc(Sqrt(v[Right].shpw));
        tfn:=Round(Sqrt(Max(v[Right].shpw,1)-0.75))+v[Right].TFn;
        if v[Right].shpw<1 then tfn:=v[Right].TFn;
      end;
      crew:=tfn;				{ crew }
      if v[Right].crew<>0 then inc(bays,5);	{ base: +5 bays }
      tl:=0; launs:=0;				{ Tl,launs }
      bfn:=tfn;
    end;
    for lr:=Left to Right do
    begin
      d.shld[lr]:=v[lr].shld;
      if (lr=Right) and pln then Break;
      if Addon.NU and NuInfo and (NuSimSSG[lr]>0) and (v[lr].El in [1..9]) then   {4.1.19: combat mass of the Shield Generator}
        inc(d.shpw[lr],SsgMass[v[lr].El]*NuSimSSG[lr]);
      if (d.dd[lr].race=1) and (VCSet and 1=0) then	{ VCSet and 1=0 -> Fed ON }
      begin
	inc(d.shpw[lr],50);
	if not Addon.NU then            {4.0a13: planets.nu recharges the Fed shields after the fight}
	d.shld[lr]:=Min(d.shld[lr]+25,100-d.dd[lr].dam);
	if d.dd[lr].bays>0 then inc(d.dd[lr].bays,3);
      end
      else begin
	k:=IIF(d.dd[lr].race=2,Max(d.dd[lr].dam-50,0),d.dd[lr].dam);
	if PHOST then
	with Hulls[v[lr].hull] do
	begin
	  mw:=weapons-weapons*k div 100;
	  mb:=bays-bays*k div 100;
	  ml:=launchers-launchers*k div 100;
	end
	else begin mw:=10-k div 10; mb:=mw; ml:=mb end;
	d.dd[lr].weaps:=Max(0,Min(d.dd[lr].weaps,mw));
	d.dd[lr].bays:=Max(0,Min(d.dd[lr].bays,mb));
	d.dd[lr].launs:=Max(0,Min(d.dd[lr].launs,ml));
      end;
    end;
    if (VCSet and 4=0) and (not pln) and
       (alw_rnd>=400) and ((d.shpw[Right]>140) or (Addon.NU and (d.shpw[Right]=140))) and (v[Left].bays>0) then {4.1.3}
      inc(d.shpw[Right],360);	{ Anti-LeftWin }
      NuCombatDefaults;
      nunote:='';
      if PhOn then PhUnits(pln);       {4.1.73: the PHost units}
      if Addon.NU and NuInfo then NuRules(pln);
      if PvcrOn then                    {4.1.71: PHost: the fights spread over the PHost seeds}
      begin
        PvSeed:=1+((i-1)*long(65534)) div SimFN;
        PvcrFight(No);
        PvSeed:=0;
      end else
      Combat(d,No,0,No,No);
      NuCombatDefaults;
      if d.dd[Left].pic in [ExplPic,SurrPic] then inc(lost);
    end;
    DoSimFights:=Round(lost*100.0/SimFN);
  end;

{ 4.1.84: after many fights: what happens to a ship in more than 74.9 % of them is shown }
procedure ShowEnd (des1,cap1,des2,cap2,n:longint);
  procedure One (lr:LRType; des,cap:longint);
    begin
      if (n<=0) or KeyPressed then Exit;
      if 1000.0*des>749.0*n then
      begin
        EndShow(lr,Yes,VCSet and 8<>0,SX[Left]+RX,RY,SX[Right]+RX,RY);
        LoadPicture(lr); DrawPicture(lr);                 { its own picture again }
      end
      else if 1000.0*cap>749.0*n then
        EndShow(lr,No,VCSet and 8<>0,SX[Left]+RX,RY,SX[Right]+RX,RY);
    end;
  begin
    One(Left,des1,cap1);
    if d.planet=0 then One(Right,des2,cap2) else One(Right,0,des2+cap2);
  end;

procedure FindWorstCase(lr:LRType);
var
	i,j   : int;
	other : LRType;
	maxDam: int;
	minDam: int;
	maxSh : int;
	minSh : int;
	idx   : byte;
	limit : array [LRType] of int;
	destr : array [LRType] of int;
	captu : array [LRType] of int;
  procedure CountStats( lr: LRType );
  begin
    if (d.dd[lr].dam > limit[lr]) then
      destr[lr] := destr[lr] + 1
    else if ((lr=Left) or (d.planet=0)) then
      if (d.dd[lr].crew<=0) then
        captu[lr] := captu[lr] +1;
  end;
  procedure WriteStats;
  var f: double;
      s: string;
  begin
    ClearStats;
    SetColor(Lightgray);
    f:=destr[Left]; f:=f/119; Str(f*100.0:5:1,s);
    OutTextXY(SX[Left],ResY+5*12, 'Killed      : '+NStr0(destr[Left])+' ('+s+'%)');
    f:=captu[Left]; f:=f/119; Str(f*100.0:5:1,s);
    OutTextXY(SX[Left],ResY+6*12, 'Captured    : '+NStr0(captu[Left])+' ('+s+'%)');
    if (d.planet=0) then begin
      f:=destr[Right]; f:=f/119; Str(f*100.0:5:1,s);
      OutTextXY(SX[Right],ResY+5*12,'Killed      : '+NStr0(destr[Right])+' ('+s+'%)');
      f:=captu[Right]; f:=f/119; Str(f*100.0:5:1,s);
      OutTextXY(SX[Right],ResY+6*12,'Captured    : '+NStr0(captu[Right])+' ('+s+'%)');
    end else begin
      f:=destr[Right]; f:=f/119; Str(f*100.0:5:1,s);
      OutTextXY(SX[Right],ResY+6*12,'Captured    : '+NStr0(destr[Right])+' ('+s+'%)');
    end;
  end;
  procedure UpdateExtrema;
  begin
    maxDam := Max(d.dd[lr].dam,maxDam);
    minSh := Min(d.shld[lr],minSh);
    minDam := Min(d.dd[other].dam,minDam);
    maxSh := Max(d.shld[other],maxSh);
  end;
begin
  if (lr=Left) then other:=Right else other:=Left;
  if (v[Left].name[1]=#0) or (v[Right].name[1]=#0) then Exit;      {4.1.84: without both there is no fight}
  maxDam := 0;
  minDam := 9999;
  maxSh  := 0;
  minSh  := 100;
  limit[Left]  := IIF(v[Left].owner=2,150,99);
  limit[Right] := IIF((v[Right].owner=2) and (d.planet=0),150,99);
  destr[Left]  := 0;
  destr[Right] := 0;
  captu[Left]  := 0;
  captu[Right] := 0;
  j:=0;
  for i:=1 to 119 do begin
    alw_rnd:=Random(1000);
    StartCombat(i,false);
    {count losses and captures}
    CountStats(Left);
    CountStats(Right);
    {remember worst case}
    if ((d.dd[lr].dam > maxDam) and (maxDam <= limit[lr])) then begin
      UpdateExtrema;
      idx := i;
    end else if ((d.dd[lr].dam = maxDam) or (d.dd[lr].dam>limit[lr])) then begin
      if (d.shld[lr] < minSh) then begin
        UpdateExtrema;
        idx := i;
      end else begin
    {OutTextXY(j*40,ResY+6*12, NStr0(maxSh)); inc(j);}
        if (d.dd[other].dam < minDam) then begin
          UpdateExtrema;
          idx := i;
        end else if (d.shld[other] > maxSh) then begin
          UpdateExtrema;
          idx := i;
        end;
      end;
    end;
  end;
  alw_rnd:=Random(1000);
  StartCombat(idx,false);
  WriteStats;
  ShowEnd(destr[Left],captu[Left],destr[Right],captu[Right],119);      {4.1.84}
end;

{ 4.1.64: without animation S fights N times (each with the next of the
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
      if PvcrOn then PvSeed:=1+Random(65535);   {4.1.71: PHost: any of its 65535 seeds}
      StartCombat(((rnd0+step*(k+1)-1) mod 119 + 119) mod 119 + 1,No);
      PvSeed:=0;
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
        OutTextXY(SX[lr],ResY+6*12,'Captured    : '+NStr0(des[lr]+cap[lr])+' ('+F1(100.0*(des[lr]+cap[lr])/n)+'%)')      {4.1.84: was the percentage of the destroyed}
      else begin
        OutTextXY(SX[lr],ResY+5*12,'Destroyed   : '+NStr0(des[lr])+' ('+s+'%)');
        OutTextXY(SX[lr],ResY+6*12,'Captured    : '+NStr0(cap[lr])+' ('+t+'%)');
      end;
    end;
    result:=On;
    ShowEnd(des[Left],cap[Left],des[Right],cap[Right],n);      {4.1.84}
  end;

procedure CombatSimulator;
  var	f	: file;
	pp	: byte;
	pn	: LRType;
	s	: string[3];
	a	: int;
	v0	: VRec;
  begin
    UnlockReservedMemory(ReservedMemory);
    TCombatInit(Yes);

    WriteAtt;
    LoadPicture(Left);
    DrawShip(Left);
    LoadPicture(Right);
    DrawShip(Right);
    result:=Off;
    pn:=Left; pp:=1;
    repeat
      SetColor(_Yellow);
      OutTextXY(SX[pn]-16,48+pp*12-IIF(pp<=1,4,0),#7);
      ch:=ReadKey;
      SetColor(Black);
      OutTextXY(SX[pn]-16,48+pp*12-IIF(pp<=1,4,0),#7);
      case ch of
	$4800	: if v[pn].name[1]<>#0 then
		    if pp=IIF(pn=Right,0,1) then pp:=12 else dec(pp)
		  else pp:=1;
	$5000	: if v[pn].name[1]<>#0 then
		    if pp=12 then pp:=IIF(pn=Right,0,1) else inc(pp)
		  else pp:=1;
	$4B00	: begin pn:=Left; if pp=0 then pp:=1 end;
	$4D00	: pn:=Right;
	13	: if (pp in [0,1,3,4,5,6,7,9,11,12]) and (v[pn].hull<>0) then
		    begin ModShip(pn,pp); ClearResult; ClearStats end
		  else if (pp=1) and (v[pn].name[1]=#0) then
		    begin ModShip(pn,1); ClearResult; ClearStats end
		  else if ((pp in [0,1,2,3,5,6,8,12]) or (PhOn and (pp in [9,11]))) and (v[pn].hull=0) then   {4.1.73}
		    begin ModPln(pp); ClearResult; ClearStats end;
	ord('+'),ord('-')	:
		  if ((pp in [0,6,7,8,9,10,12]) or (Addon.NU and (pp=3))) and (v[pn].hull<>0) then   {4.1.19: +/- on Shield}
		    begin ModShip(pn,pp); ClearResult; ClearStats end
		  else if ((pp in [0,4,7,12]) or (PhOn and (pp=10))) and (v[pn].hull=0) then   {4.1.73}
		    begin ModPln(pp); ClearResult; ClearStats end;
	32	: if (ltype=LockS) and (lship^.hull>0) then
		  begin
		    AcceptShip(pn);
		    ClearResult;
		    ClearStats;
		    DrawShip(pn);
		  end
		  else if (pn=Right) and (ltype=LockP) then AcceptPln;
	9	: if v[Right].hull<>0 then
		    begin v0:=v[Left]; v[Left]:=v[Right]; v[Right]:=v0;
			  ClearResult;
			  ClearStats;
			  LoadPicture(Left); LoadPicture(Right);
			  DrawShip(Left); DrawShip(Right); 		 end;
	ord('f'): begin
		    VCSet:=VCSet xor 1;
		    FedCrew:=not FedCrew;
		    ClearResult;
		    ClearStats;
		    WriteAtt;
		  end;
	ord('l'): begin
		    VCSet:=VCSet xor 4;
		    ClearResult;
		    ClearStats;
		    WriteAtt;
		  end;
	ord('a'): begin VCSet:=VCSet xor 2; WriteAtt end;
	ord('o'): begin VCSet:=VCSet xor 8; WriteAtt end;
	ord('s'): if VCSet and 2<>0 then ManyFights(1)        {4.1.64: without animation N fights}
		  else begin
		    alw_rnd:=Random(1000);
		    StartCombat(RR+1,VCSet and 2=0);
		  end;
	ord('S'): if VCSet and 2<>0 then ManyFights(-1)
		  else begin
		    alw_rnd:=Random(1000);
		    StartCombat(RR-1,VCSet and 2=0);
		  end;
	ord('n'),ord('N'): begin VCNum:=(VCNum+1) mod 5; WriteAtt end;   {4.1.64}
	ord('w'): begin
	            FindWorstCase(Left);
	          end;
	ord('W'): begin
	            FindWorstCase(Right);
	          end;
	ord('v'): if result then StartCombat(RR,Yes);
	ord('e'): begin
		    Clear(SettX+14*8,SettY+12,SettX+18*8-1,SettY+12+7);
		    s:=GetStr(SettX+14*8,SettY+12,3);
		    Val(s,ESBonus,a);
		    if ESBonus>100 then ESBonus:=100;
		    if PhOn then begin for a:=1 to 11 do pESBonus[a]:=ESBonus; IsESBonus:=Yes; DrawShip(Left); DrawShip(Right) end;   {4.1.73}
		    ClearResult;
		    ClearStats;
		    WriteAtt;
		  end;
	ord('1')..ord('9'):
		  begin
		    VCSpeed:=ch-ord('0');
		    WriteAtt;
		  end;
	ord('x'),ord('X'): if PhLvlOn and (v[pn].name[1]<>#0) then   {4.1.73: experience level of the unit}
		  begin
		    if ch=ord('x') then PhSimLvl[pn]:=(PhSimLvl[pn]+1) mod (Min(NumExperienceLevels,10)+1)
		    else PhSimLvl[pn]:=(PhSimLvl[pn]+Min(NumExperienceLevels,10)) mod (Min(NumExperienceLevels,10)+1);
		    ClearResult; ClearStats; DrawShip(pn);
		  end;
	ord('r'): if result then begin GetResult; ClearResult; ClearStats end;
	$3B00	: begin
		    if BadVideoOrMouse then PortRestoreCrtMode;
		    if not useSVGA then
                      if customBGI then PortSetGraphMode(bgiMode)
                      else PortSetGraphMode(VGAHi);
		    Help;
		    ClearDevice;
		    WriteAtt;
		    SetPal;
		    DrawShip(Left);
		    DrawShip(Right);
		  end;
      end;
    until ch=27;
    Assign(f,addir+V64(addir,'VPAVCR.INI')); {4.0a5}
    Rewrite(f,1);
    if IOResult=0 then
    begin
      BlockWrite(f,v,VRSize*2);
      BlockWrite(f,VCSet,1);
      BlockWrite(f,wl0,1);
      BlockWrite(f,tl0,1);
      BlockWrite(f,VCSpeed,1);
      BlockWrite(f,halpha,2);
      BlockWrite(f,rhull0,1);
      Close(f);
      if IOResult<>0 then ;
    end;
    TCombatFinish;
    LockReservedMemory;
  end;

  var	mx,my	: int;
  BEGIN
    if SimFOn then begin SimFRes:=DoSimFights; Exit end;    {4.1.48}
    MouseOff;
    MouseDisabled:=True;
    mx:=MouseX; my:=MouseY;
    ClearDevice;
    InitVCS;
    helpscr:=4;
    CombatSimulator;
    helpscr:=0;
    if BadVideoOrMouse then PortRestoreCrtMode;
    if not useSVGA then
      if customBGI then PortSetGraphMode(bgiMode)
      else PortSetGraphMode(VGAHi);
    DrawRightScreen;
    MoveMouseTo(mx,my);
    MouseDisabled:=False;
    MouseOn;
    ResetMouse;
    if lock<>0 then begin force:=lock; ForceKey:=13 end;
    ch:=2;		{ redraw map }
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

End.
