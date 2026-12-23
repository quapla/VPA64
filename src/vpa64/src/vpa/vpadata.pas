{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}(*
*******************************************************************
* VPADATA.PAS - Mainpart DATA Structures
*
* ${Id}: vpadata.pas,v 1.119 2016/07/16 07:55:40 sfplanets Exp $
*
*******************************************************************
*)

{$I switches.inc}
Unit    VPAData;        (* VPA Data Structures *)
{$C MOVEABLE PRELOAD PERMANENT}

Interface

uses TPCompat,    Mouse,AuxF,StrF,ptcgraph, Config; 

const   VerNum  = 383;

const   NUM_SHIPS    = 2047;  {4.0: was 999; 2047 is the most the lock word (LockLo) can hold}
        NUM_RACES    = 12;    {4.0: the classic eleven and the Horwasp}
        RACE_UNKNOWN = 13;    {4.0: unknown owner / game host, was 12}
       {$IFDEF VPA510}
          NUM_PLANETS = 510;       {experimental for 510 planets}
          Version = '3.83*';
       {$ELSE}
          NUM_PLANETS = 2047;      {4.0: was 500}
          Version = '4.1.85';
       {$ENDIF}


        NUM_MINES    = NUM_PLANETS; {4.0: table size only, was 500}
        NUM_MAX      = NUM_SHIPS; {4.0: was 999}
		{ need at least 162 - better 220 (planets.nu) - Can handle even 255 limit because auf 8bit}
        NUM_HULLS	 = 255;   {4.0: was 220; planets.nu has 232 hull types; 4.1.75: 255 (room for new planets.nu hulls, a hull id fits a byte)}
        MAX_RH       = NUM_HULLS;   {4.1.74: hull places of a race (planets.nu); THost/PHost use 1..20; 4.1.75: was 48 - a race list is never cut}		
        
type    IArr11  = array [1..11] of int;
        fcstr   = array [1..3] of char;
{$IFOPT N-}
        single  = real;
        double  = real;
{$ENDIF}

type    pptr    = ^PRec;
        PRec    = record
                    when0       : int;  { earliest data }
                    when        : int;  { latest data }
{ dat---> }         owner       : int;                  (* mandatory *)
                    {number     : int;  - in .dat only}
                    fcode       : fcstr;
                    mines       : int;
                    factories   : int;
                    defense     : int;
                    N,T,D,M     : long; { on surface }  { Dark Sense: }
                    colonists   : long;                 { N,T,D,M<>-1 }
                    supplies    : long;                 { Nc,Tc,Dc,Mc=-1 }
                    funds       : long;
                    Nc,Tc,Dc,Mc : long; { in core }     { =-2 for UTIL.DAT }
                    Nm,Tm,Dm,Mm : int;  { 100 mines per 1 turn }
                    Ctax,Ntax   : int;
                    Cstat,Nstat : int;
                    Ngovt       : int;
                    natives     : long;
                    Nrace       : int;
                    climate     : int;
{ dat---> }         build       : int;
                  end;
        bptr    = ^BRec;
        BRec    = record
{ dat---> }         {planet     : int; - in .dat only}
                    owner       : int;                  (* mandatory *)
                    defense     : int;
                    damage      : int;
                    El,Hl,Wl,Tl : int;
                    EE          : array [1..9] of int;
                    HH          : array [1..MAX_RH] of int; {4.1.74: was 1..20; 21..MAX_RH planets.nu only, see BaseToOld; 4.1.75: MAX_RH = 255}
                    WW          : array [1..10] of int;
                    LL,TT       : array [1..11] of int; {4.1.0: 11 = Quantum (planets.nu); not in BDATAn.DAT}
                    fighters    : int;
                    fShip,fOp   : int;
                    order       : int;
{ dat---> }         cHl,cEl,cWl,cWn,cTl,cTn,cBn : int;
                  end;
        sptr    = ^SRec;
        SRec    = record
                    when        : int;
{ dat---> }         {number     : int; - in .dat only}
                    owner       : int;                  (* mandatory *)
                    fcode       : fcstr;
                    warp        : int;
                    wx,wy       : int;  { waypoint }
                    x,y         : int;  { location }    (* mandatory *)
                    El,hull,Wl,weapons,bays,Tl,TFnum,launchers  : int;
                    mission     : int;  { if mission=-1 then enemy=heading }
                    enemy       : int;  {               else wx,wy - waypoint }
                    tow_ship    : int;
                    damage      : int;
                    crew        : int;
                    colonists   : int;
                    name        : array [1..20] of char;
                    fuel        : int;
                    T,D,M,Sup   : int;
                    CN,CT,CD,CM,CC,CS,CPl       : int;  { Unload/Jettison - uses tow_ship für $$ NU} 
                    TN,TT,TD,TM,TC,TS,TSh       : int;  { Transfer, $$ NU not implemented }
                    intr_ship   : int;
{ dat---> }         credits     : int;
                    mass,mass1,mass2    : int;
                    px1,py1,px2,py2     : int;
                    ship_id     : int;  { added by Stefan Reuther. Must be last. NOT STORED IN DATABASE. }
                  end;
        STRec   = record
{ dat---> }         {number     : int; - in .dat only}
                    owner       : int;
                    warp        : int;
                    x,y         : int;
                    hull        : int;
                    heading     : int;
{ dat---> }         name        : array [1..20] of char;
                  end;
        SVRec   = record
{ dat---> }         x,y         : int;
                    owner       : int;
{ dat---> }         mass        : int;
                  end;
        mptr    = ^MRec;
        MRec    = record
                    when        : int;
                    x,y         : int;
                    owner       : int;
                    units       : long;
                    web         : int;  { bit 0 - web, bit 1 - from KORE }
                  end;
        MKRec   = record        { mine record in KORE.DAT }
                    x,y         : int;
                    radius      : int;
                    owner       : int;
                  end;
        iptr    = ^IRec;
        IRec    = record
                    x,y         : int;
                    radius      : int;
                    voltage     : int;
                    heading     : int;
                    warp        : byte;
                    grow        : boolean;
                    px1,py1,px2,py2     : int;
                  end;
        uptr    = ^URec;
        URec    = record
                    when        : int;
{ dat---> }         color       : int;
                    name        : array [1..20] of char;
                    info        : array [1..2,1..20] of char;
                    x,y         : int;
                    warp        : int;
                    heading     : int;
                    rangeP      : int;
                    rangeS      : int;
                    radius      : int;
{ dat---> }         parent      : int;
                    px1,py1,px2,py2     : int;
                  end;
        wptr    = ^WRec;
        WRec    = record
                    when        : int;
                    x,y         : int;
                    mass        : int;
                    stable      : int;
                  end;
        EPln    = record
                    when        : int;  { for sensor sweep }
                    owner       : byte;
                    activity    : byte;
                      { bits 0-2        (and 7)         = industrial activity
                        bit  7          (and 128)       = base  }
                  end;
const   EP_Activity     = 7;    { mask for all industrial activity }
        EP_Base         = 128;  { mask for base }
        EP_NoBase       = 64;   { mask for no base }

        { these bits in newplan[i] indicate which fields are from this turn }
        NP_Owner        = 1;
        NP_NTDM_Funds   = 2;
        NP_MFD_FCode    = 4;
        NP_CPop         = 8;
        NP_NRace_NPop   = 16;
        NP_Climate      = 32;
        NP_Base         = 64;
        NP_Supplies     = 128;
        NP_See_It       = 63+128;

type    MarkType= (mrkNone,mrkFlag,mrkCircle,mrkCross,mrkSquare,
                   mrkRhombe,mrkPoint,mrkRCircle,mrkLine,mrkDLine,
                   mrkGrave,mrkCactus,mrkFlag1,mrkFlag2,mrkFlag3,
                   mrkArrow1,mrkArrow2,mrkArrow3,mrkArrow4,
                   mrkArrow5,mrkArrow6,mrkArrow7,mrkArrow8,
                   mrkNe,mrkTr,mrkDu,mrkMo,mrkSkull);
const   LastMark= mrkSkull;
type    MapMark = record
                    mtype       : MarkType;
                    color       : byte;
                    x,y         : int;
                    bind        : int;  { msgn if > 0, ship id if < 0 }
                    case byte of
                      0 : (text         : word;         { for all others }
                           xalg,yalg    : byte);
                      1 : (word0        : word;         { for RCircle }
                           radius       : word);
                      2 : (dx,dy        : int)          { for Line, DLine }
                  end;
        Marks   = array [1..2047] of MapMark;
const
    MarkMaskMax = 15;
var
    MarkXAlg : byte;
    MarkYAlg : byte;
    MarkGroup : array[MarkType] of String[15];
    LastMarkMask : int;
    MarkMask : array[0..MarkMaskMax] of String[127];
    CurMarkMask : int;

        zz                      : int; {Quapla BUG}
        
type MineExplosionRecordPtr = ^MineExplosionRecord;
     MineExplosionRecord = record
          x1,y1,mid1 : word;
          x2,y2,mid2 : word;
          units : long;
          next : MineExplosionRecordPtr;
        end;
var MineExplosions : MineExplosionRecordPtr;

type    ShipSortRecord = record
                           Id   : word;
                           Key  : word;
                           Key2 : word;
                           Icon : MarkType;
                           Color: byte;
                         end;
        ShipSortArray = array[1..NUM_SHIPS] OF ShipSortRecord;
var
        ShipSortTableType     : word;
const
        NO_ICON                  = mrkNone;
        NO_COLOR                 = 0;
        ICON_SHIP_BEFORE_PLANET  = mrkCircle;
        COLOR_SHIP_BEFORE_PLANET = Blue;
        ICON_SHIP_AFTER_PLANET   = mrkCircle;
        COLOR_SHIP_AFTER_PLANET  = Green;
        ICON_SHIP_NO_FUEL        = mrkCross;
        COLOR_SHIP_NO_FUEL       = Red;
        ICON_SHIP_NO_FC          = mrkCircle;
        COLOR_SHIP_NO_FC         = Yellow;
        ICON_SHIP_NO_FIGHT       = mrkRhombe;
        COLOR_SHIP_NO_FIGHT      = Brown;
        ICON_SHIP_PASSIVE        = mrkRhombe;
        COLOR_SHIP_PASSIVE       = White;


        ICON_SHIP_OWN_DESIGN     = mrkSquare;
        COLOR_SHIP_OWN_DESIGN    = Green;

        COLOR_SHIP_TOWED              = Green;
        COLOR_SHIP_TOWED_BY_TWO_SHIPS = Red;
        COLOR_SHIP_TOWED_HAS_WARP     = Yellow;
        ICON_SHIP_TOWED               = mrkCross;
        ICON_SHIP_TOWING              = mrkSquare;
        COLOR_SHIP_TOWING             = Green;

        ShipSortTableMaxType     = 3;

type
        ShipExpData   = array[1..NUM_SHIPS] of shortint;
        PlanetExpData = array[1..NUM_PLANETS] of shortint;
        BuildQData    = array[0..NUM_PLANETS] of int;      {0: Last Base that built, 1..NUM: 1 = built}
        {4.1.71: PHost repair report (UTIL.DAT record 56), kept in the REPR block of the database.
         Taken from VPA-Linux 56d6239, (c) 2026 Pablo Romano Gomez (MPL 2.0); same layout there.}
        RepairRec     = record
                          sid, reason, unitid, damage, crew : int;
                        end;
        RepairArr     = array[1..NUM_SHIPS] of RepairRec;
        boolptr = ^boolean;

type
        tdptr           = ^TurnData;
        TurnData        = record
                            planet      : array [1..NUM_PLANETS] of pptr;
                            base        : array [1..NUM_PLANETS] of bptr;
                            ship        : array [1..NUM_SHIPS] of sptr;
                            mines       : array [1..NUM_MINES] of mptr;
                            ion         : array [1..50]  of iptr;
                            worm        : array [0..199] of wptr;
                            ufo         : array [1..100] of uptr;
                            eplan       : array [1..NUM_PLANETS] of EPln;
                            newplan     : array [1..NUM_PLANETS] of byte;
                            xyplan      : array [1..NUM_PLANETS,1..2] of int;

                            nmark       : int;
                            mark        : ^Marks;
                            mtsize      : word;
                            mtext       : ^ByteArr;
                            ipos,opos,vpos : long;      { f.positions of msg blocks }
                            inum,onum,vnum : int;       { # of msgs in .db }
                            mopos          : long;      { f.pos of msgobj block }
                            shipexp        : ^ShipExpData;
                            planetexp      : ^PlanetExpData;
                            buildQ         : ^BuildQData;       {last Base that built}
                            repnum         : int;               {4.1.71: # of repair reports (REPR)}
                            repair         : ^RepairArr;        {4.1.71: only repnum entries allocated}
                          end;

        Score4          =       array [1..4] of int;
        ScoreList       =       array [1..11] of Score4; { PCFB }
        PBPList         =       array [1..11] of int;
        tptr    = ^TRec;
        TRec    = record
                    prev,next   : tptr;
                    turn        : int;
                    fpos        : long;
                    unk         : boolean;      { unknown blocks present }
                    score       : ScoreList;
                    IsPBP       : boolean;
                    PBP         : PBPList;
                    data        : tdptr;
                  end;

{        Planett = record
                    x,y         : int;
                    name        : array [1..20] of char;
                  end;}

        HullType= record
                    name        : array [1..18] of char;
                    pic         : int;
                    maxmass     : int;
                    T,D,M       : int;
                    fuel        : int;
                    crew        : int;
                    engines     : int;
                    mass        : int;
                    tech        : int;
                    cargo       : int;
                    bays,launchers,weapons      : int;
                    cost        : int;
                  end;
        EngType = record
                    name        : array [1..18] of char;
                    cost        : int;
                    T,D,M       : int;
                    tech        : int;
                    burn        : array [1..9] of long;
                  end;
        BeamType= record
                    name        : array [1..18] of char;
                    cost        : int;
                    T,D,M       : int;
                    mass        : int;
                    tech        : int;
                    kill,expl   : int;
                  end;
        TorpType= record
                    name        : array [1..6] of char;
                    cost,tcost  : int;  { cost = torp, tcost = tube! }
                    T,D,M       : int;
                    mass        : int;
                    tech        : int;
                    kill,expl   : int;
                  end;
        MITptr  = ^MITmisn;
        MITmisn = record
                    next        : MITptr;
                    mission     : int;
                    name        : string[18];
                    iname,tname : string[12];
                    param       : word;         { bit mask: 1 shl race }
                  end;                          { I = $8000, T = 1 }
        { Price for an item, allowing for supplies not just TDM$.
          Used for PHost 4.1 price options. }
        TFullPrice = record
                  MC,Tri,Dur,Mol: int;
                  Supplies      : int;
        end;
        T11Costs = array[1..11] of TFullPrice;
const
        MIT_I   = $8000;
        MIT_T   = 1;

        DBHeader        : array [1..14] of char = 'VPA Database'#13#10;
        DBVersion       : byte = 8;   {4.1.0: was 7; base records with 11 launcher/torpedo places}
        DBVersion7      : byte = 7;   {4.0: was 6; tables for 2047 planets and ships}
        DBHeadLen       = 15;

        PRecordSize     = 85;           { planet }
        BRecordSize     = 156;          { base }
        SRecordSize     = 107;          { ship }
        STRecordSize    = 34;           { target }
        MRecordSize     = 8;            { mines in KOREn.DAT }
        IRecordSize     = 12;           { ions in KOREn.DAT }
        URecordSize     = 78;           { UFO in KOREn.DAT }

type    DBlock          = record
                            tag         : long;
                            size        : long;
                            number      : int;
                          end;
        TimeStamp       = array [1..18] of char;
        TBlock          = record
                            tag         : long;
                            size        : long;
                            number      : int;
                            stamp       : TimeStamp;
                            score       : ScoreList;
                          end;

(*
        VPA.db ver 6 file structure:

        DBHeader        14
        DBVersion       1

        T_TAG           4
        Size            4
        Turn number     2
        TimeStamp       18              { stamp[1] = #0 means no stamp }
        Score           88
        Turn data       Size
        ...

        T_TAG           4
        Size            4
        Turn number     2
        TimeStamp       18
        Score           88
        Turn data       Size
        ...

        Turn data structure:

        Data block TAG  4
        Size            4
        # of records    2
        Data block      Size

        Planet record:
        id number       2
        PRec            SizeOf(PRec)

        Incoming message data block:
        message headers N*6
        message data    Size-N*6        (Size from DBlock)

        Incoming message header:
        offset from start       4
        length                  2

        Outgoing message data block:
        message headers N*10
        message data    Size-N*10       (Size from DBlock)

        Outgoing message header:
        offset from # of recs   4       (# of recs from DBlock)
        length                  2
        from                    2
        to                      2

*)

const
        T_TAG   = $4E525554;    { TURN } 
        P_TAG   = $4E414C50;    { PLAN }
        B_TAG   = $45534142;    { BASE }
        S_TAG   = $50494853;    { SHIP }
        M_TAG   = $454E494D;    { MINE }
        I_TAG   = $534E4F49;    { IONS }
        U_TAG   = $534F4655;    { UFOS }
        W_TAG   = $4D524F57;    { WORM }
        E_TAG   = $4E4C5045;    { EPLN }
        N_TAG   = $4E4C504E;    { NPLN }
        A_TAG   = $4B52414D;    { MARK }
        V_TAG   = $53524356;    { VCRS }
        IM_TAG  = $47534D49;    { IMSG }
        OM_TAG  = $47534D4F;    { OMSG }
        MO_TAG  = $4F47534D;    { MSGO }
        PP_TAG  = $53504250;    { PBPS }
        VE_TAG  = $53524556;    { VERS }
        PH_TAG  = $54534850;    { PHST }
        PW_TAG  = $53534150;    { PASS }
        SC_TAG  = $524F4353;    { SCOR }
        RE_TAG  = $53464552;    { REFS }
        XY_TAG  = $4C505958;    { XYPL }
        PEXP_TAG = $50584550;   { PEXP } 
        SEXP_TAG = $50584553;   { SEXP }
        BQ_TAG  = $51444c42;    { BLDQ } 
        NS_TAG  = $4353554E;    { NUSC  4.1.66: NuScore and NuBonus of the turn }
        FL_TAG  = $454C4946;    { FILE  4.1.66: a working file of the turn - name, then the bytes }
        RP_TAG  = $52504552;    { REPR  4.1.71: PHost repair reports, N*10 bytes (as in VPA-Linux 56d6239) }
        HX_TAG  = $584C5548;    { HULX  4.1.74: base hull places 21..MAX_RH, N * (planet, 28 ints); 4.1.75: N * (planet, places 21..hm) }
        DBFileN = 6;            { 4.1.66: the working files kept with every turn }

        TurnVer : int = 0;

		TRoot   : tptr = nil;
        TEnd    : tptr = nil;

        LockLo  = $07FF;        { lo and hi lock masks }
        LockHi  = $7800;        { 16 types * 2047 objects supported }
        LockP   = $0800;        { planet }
        LockS   = $1000;        { ship }
        LockB   = $4000;        { base }
        LockM   = $1800;        { minefield }
        LockI   = $2000;        { ion storm }
        LockA   = $2800;        { marker }
        LockW   = $3000;        { wormhole }
        LockU   = $3800;        { UFO }
        LockX   = $4800;        { 4.1.1: stellar object (planets.nu), number = place in NuSt }
   { Only used for actlist: }
		LockSkipS    = $0001;
		LockSkipP    = $0002;

		addir   : string[67] = '';
		lock    : int = 0;
		ltype   : int = 0;
        force   : int = 0;
		distlock: int = 0;
        dll     : int = 468;
        SWPlan  : boolean = Yes;
        RegWP   : boolean = No;
        RegVPA  : boolean = No;
        RWMode  : boolean = Yes;
        NewTurn : boolean = No;
		DFiles  : boolean = Yes;
		GPause  : boolean = No;
        Batch   : boolean = No;
        MaySave : boolean = No;
        PHOST   : boolean = No;

var
        PHOSTver: string[7];

{ Table with distance computation results for Tim-Host. We do not store
  all distances; instead, we just store a '1' bit if the value increases
  at this point. }
type TDistanceTable = array[1..168, 0..20] of byte;
     PDistanceTable = ^TDistanceTable;

const distance_table : PDistanceTable = nil;

const
        NatRace : array [0..10] of string[10] =
                ('','Humanoid','Bovinoid','Reptilian','Avian','Amorphous',
                 'Insectoid','Amphibian','Ghipsoldal','Siliconoid','??????????');
        NatGovt : array [0..9] of string[14] =
                ('Communism!!!','Anarchy','Pre-Tribal','Early Tribal','Tribal',
                 'Feudal','Monarchy','Representative','Participatory','Unity');
        NatGRate : array [0..9] of string[14] =
                ('','20%','40%','60%','80%','100%','120%','140%','160%','180%');
        Missions: array [0..15] of string[12] =
                ('','Exploration','Mine Sweep','Lay Mines','KILL!!!',
                 'Sensor Sweep','Colonize','Tow','Intrcept','','Cloak',
                 'Beam Up Fuel','Beam Up Du','Beam Up Tr','Beam Up Mo','Beam Up Supp');
        SpecMisn: array [1..RACE_UNKNOWN] of string[12] =
                ('Super Refit','Hissssss!','Super Spy','Pillage','Rob Ship','Repair Self',
                 'Web Mines','Dark Sense','Bld Fighters','Grnd Attack','Bld Fighters','Swarm','');
        BaseOrd : array [0..6] of string[17]=
                ('','Refuel','Maximize Defense','Load Torpedoes','Unload Freighters','Repair Base','Force a Surrender');
        Industry: array [0..5] of string[11] =
                ('Strange','Minimal','Light','Moderate','Substantial','Heavy');
        IonGrow : array [boolean] of string[9] = ('weakening','growing');
        IonLevel: array [1..5] of string[15] =
                ('Harmless','Moderate','Strong','Dangerous','Very DANGEROUS!');
        Stability: array [0..6] of string[18] =
                ('Strange','Very stable','Stable','Mostly stable',
                 'Unstable','Very unstable','Completely unstabl');
        Stability2: array [0..6] of string[18] =
                ('Strange','( 0% -  5%)','( 5% - 15%)','(15% - 30%)',
                 '(30% - 50%)','(50% - 80%)','(80% - 100%)');

type
        climate = (Arctic,Cool,Warm,Tropic,Desert);
        MFDtype = (_Mine,_Factory,_Defense);
        TLtype  = (_El,_Hl,_Wl,_Tl);
const
        ClimStr : array [climate] of string[6] = ('Arctic','Cool','Warm','Tropic','Desert');
        TScale  : array [climate] of byte = (0,15,40,65,85);
        mfdFNum : array [MFDtype] of int = (200,100,50);
        mfdCost : array [MFDtype] of int = (4,3,10);
        TechRace: array [TLtype] of int = (8,1,7,9);
        MIT     : MITptr = nil;

        MinSM   : int = 1000;
        MaxSM   : int = 0;
        today   : int = 0;
        Stamp   : TimeStamp = #0#0#0#0#0#0#0#0#0#0#0#0#0#0#0#0#0#0;

{var     Planets : array [1..NUM_PLANETS] of Planets;}
{PlanName: array [1..NUM_PLANETS,1..20] of char;}
{Bring Planetnames and Stromnames to HEAP - this saves a lot of DÁTA Memory, so we can use 162 Hulls and maybe more}
{Quapla with help of ChatGPT 18.2.23}

type
	TPlanName   = array[1..NUM_PLANETS, 1..20] of Char;
	TStormName = array [1..50,1..20] of char;
var
        PlanName: ^TPlanName;       {PlanName wird in VPAINIt.PAS definiert}
        StormName:^TStormName;
        Hulls   : array [0..NUM_HULLS] of HullType;
        Engines : array [1..9] of EngType;
        Beams   : array [1..10] of BeamType;
        Torps   : array [1..11] of TorpType;
        wmm,tmm : int;          { weap and torp max mass }
        RaceHull: array [1..NUM_RACES,1..MAX_RH] of word; {4.0: row 12 stays empty, TRUEHULL.DAT has eleven; 4.1.74: was 1..20}
        RaceName: array [0..RACE_UNKNOWN,1..12] of char;
        RaceFull: array [1..RACE_UNKNOWN,1..30] of char;
        MsgRaceFull: array [1..12,1..30] of char; {4.0: names for the message screens, where 12 is still the game host}
        pname   : array [1..20] of char;
        player  : int;
        plstr   : string[2];
        dbname  : filename;
        TTurn   : tptr;
        TPrev   : tptr;
        turn    : int;
        lship   : sptr;
        lplan   : pptr;
        lbase   : bptr;
        cloneID : int;          { ship ID to be cloned }
        splan   : array [1..NUM_SHIPS] of int;
        chuns   : boolean;
        actlist : array [0..NUM_MAX] of int; { actlist[0] is turn number }
var
        rcflags : array[1..NUM_SHIPS] of byte;
        alliance: array[0..4,1..NUM_RACES,1..NUM_RACES] of byte;

const
        IsData  : array [-1..RACE_UNKNOWN] of boolean = (No,No,No,No,No,No,No,No,No,No,No,No,No,No,No); {4.0: was -1..11; owner 12 read past the end}
        Race    : array [1..RACE_UNKNOWN] of int = (1,2,3,4,5,6,7,8,9,10,11,12,13);
        TrueHullByRace  : boolean = Yes;
        TaxRate : IArr11 = (200,100,100,100,100,100,100,100,100,100,100);
        TaxCRate : IArr11 = (200,100,100,100,100,100,100,100,100,100,100);
        TaxNRate : IArr11 = (200,100,100,100,100,100,100,100,100,100,100);
        TaxNBound : IArr11 = (100,100,100,100,100,20,100,100,100,100,100);
        MinRate : IArr11 = (70,200,100,100,100,100,100,100,100,100,100);
        FreeFighters : IArr11 =  (  0,  0,  0,  0,  0,  0,  0,  5,  0,  0,  0); 
        ProductionRate: IArr11 = (100,100,100,100,100,100,100,100,100,100,100);
        GroundKillFactor:IArr11= (1,30,1,15,1,1,1,1,1,1,1);
        GroundDefenseFactor:IArr11= (1,10,1,5,1,1,1,1,1,1,1);

        MaxColTempSlope : int = 1000;
        ClimateLimitsPopulation : boolean = Yes;
        ClimateDeathRate : int = 10;
        NativeClimateDeathRate : int = 0;
        CrystalsLikeDesert: boolean = Yes;
        CrystalSinTemp  : boolean = No;
        RaceGrowthRate : Iarr11 = (100,100,100,100,100,100,100,100,100,100,100);
        {TODO: use GrowthRate for calculation of required clans for growth}
        AssimilationRate : int = 100;
        OverpopulationEatsSupplies : boolean = No;
        IsHiss          : boolean = Yes;
        HissEffect      : byte = 5;
        MaxShipsHissing : int = 999; { Is this THost limit ??? PW }
        DetectMineRange : int = 200;
        WebMines        : boolean = Yes;
        SweepRate       : int = 4;
        WebSweepRate    : int = 3;
        SweepRange      : int = 5;
        WebSweepRange   : int = 0;
        FighterSweepRange : IArr11 = (0,0,0,0,0,0,0,0,0,0,100);
        FighterSweepRate  : IArr11 = (0,0,0,0,0,0,0,0,0,0,20);
        AllowColoniesSweepWebs : boolean = No;
        UnitsPerTorpRate : IArr11 = (100,100,100,100,100,100,100,100,400,100,100);
        MineHitDamageFor100KT : int = 100;
        WebHitDamageFor100KT  : int = 10;
        MineDecayRate   : int = 5;
        WebMineDecayRate: int = 5;
        StructureDecay  : int = 1;
        MineHitOdds     : int = 1;
        WebMineHitOdds  : int = 5;
        MineHitOddsWhenCloakedX10 : int = 5;
        IsESBonus       : boolean = Yes;
        ESBonus         : byte = 50;
        FedCrew         : boolean = Yes;
        Gravity         : boolean = Yes;
        GravityRange    : byte = 3;
        RoundWells      : boolean = Yes;
        HYPGravity      : boolean = Yes;
        AccurateFuelModel : boolean = No;
        NuCloakFuelHost : boolean = No;  {4.1.76: planets.nu cloak fuel: No = client order (default), Yes = host order}
        MaxIncome       : long = 5000;
        CloakFuelBurn   : int = 5;
        CloakPreventDamage : byte = 1;
        Cloning         : boolean = Yes;
        CloneCost       : IArr11 = (200,200,200,200,32767,200,32767,200,200,200,200);
        Wormholes       : boolean = No;
        WormPower       : int = 25;
        WrmTravelDistDivisor : int = 100;
        WrmTravelWarpSpeed   : int = 9;
        WrmTravelCloaked     : boolean = Yes;
        Gambling        : boolean = Yes;
        Chunnel         : boolean = Yes;
        IsMines         : boolean = Yes;
        Alchemy         : boolean = Yes;
        ColFBuild       : boolean = Yes;
        RobFBuild       : boolean = Yes;
        RGA             : boolean = Yes;
        SuperRefit      : boolean = Yes;
        Terraformers    : boolean = Yes;
        OneEngineTow    : boolean = No;
        HyperDrive      : boolean = Yes;
        GloryDevice     : boolean = Yes;
        AntiCloak       : boolean = Yes;
        ImperialAssault : boolean = Yes;
        AdvancedRefinery: boolean = Yes;
        BioScanners     : boolean = Yes;
        VPAExtra        : boolean = Yes; {VPA Extra Features by Quapla} 
        RamScoop        : byte = 2;
        NoFuelMove      : boolean = Yes;
        EnableRemote    : boolean = No;
        EnableGive      : boolean = No;
        AllowExtendedMissions     : Boolean = Yes;
        ExtMissionsStartAt        : int = 20;
        RecycleRate               : int = 75;
        DamageLevelForChunnelFail : int = 100;
        MinimumChunnelDistance    : int = 100;
        AllowAlliedChunneling     : Boolean = No;

        NumExperienceLevels       : int = 0;
        EPShipAging               : int = 15;
        EPShipAlchemy100KT        : int = 5;
        EPShipChunnel             : int = 30;
        EPShipHyperjump           : int = 30;
        EPShipMovement100LY       : int = 40;
        EPTrainingScale           : IArr11 = (70,70,70,70,70,70,70,70,70,70,70);
        EPAcademyScale            : IArr11 = (400,400,400,400,400,400,400,400,400,400,400);
        EPShipBuild10Fighters     : int = 0;
        EPShipBuild1000TorpUnits  : int = 0;
        ExperienceLevelNames      : string = 'Recruit,Soldier,Experienced,Elite,Ultra Elite';

        AllowAlternativeCombat    : boolean = No;

        StarbaseCostSet           : boolean = No;
        BaseFighterCostSet        : boolean = No;
        FreeFighterCostSet        : boolean = No;
        ShipFighterCostSet        : boolean = No;
        MaximumFightersOnBase     : IArr11 = (60,60,60,60,60,60,60,60,60,60,60);
        MaximumDefenseOnBase      : IArr11 = (200,200,200,200,200,200,200,200,200,200,200);

var Addon : record
   Unity, SB_Plus, Teleport,Orbiter           : boolean;
   SB_PlusMM                                  : int;           {Quapla Starbase+ Max Money }
   NU, NUUF, NUUA, NUNS, NUDTA, NUDTMC, NUION : boolean;		{Quapla changes for vgaplanets.nu Host}
{  abhost,raceplus   : boolean; more to come later}
end;                                        { true = Enable Addon Quapla }

const TPFCode : array [1..7] of char = 'CNTDMS$';

var
        StarbaseCost,
        BaseFighterCost,
        FreeFighterCost,
        ShipFighterCost           : T11Costs;

var
        Password        : string[10];
const
        NoPassword      : array [1..10] of char = 'NOPASSWORD';
        NewPassword     : string[10] = '';
        PlanetsRegInfo  : array [1..2,1..25] of char =
                        ( 'VGA Planets shareware    ', 'Version 3.00             ' );
        PWpos           : long = 0;

type
        xtype   = (Sh,Pl,Ba);           { EXACTLY this order!!! }
var
        Changed : array [xtype,0..(NUM_SHIPS+1) div 8] of byte; {4.0}
const
        DataChg : boolean = No;
        FIZZ_BIN: array [1..8] of char = 'FIZZ.BIN';
        xFName  : array [xtype] of string[5] = ('SHIP','PDATA','BDATA');
        xISize  : array [xtype] of byte = (SRecordSize,PRecordSize,BRecordSize);
        xINum   : array [xtype] of byte = (1,2,1);
        xFizz   : array [xtype] of int = (667,1667,1262);

type
        ch20    = array [1..20] of char;
        LRtype  = (Left,Right);
        VCRData = record
                    K0          : int;
                    int0        : int;
                    plnpic      : int;
                    planet      : int;
                    shpw        : array [LRType] of int;
                    dd          : array [LRType] of record
                      name      : ch20;
                      dam,crew,id : int;
                      race,realrace : byte;
                      pic,wl,
                      weaps,bays,tl,tfn,launs   : int;
                                  end;
                    shld        : array [LRType] of int;
                  end;

const
        VCSpeed : byte = 5;
        VCSet   : byte = 8;

type
                PDRec   = record
                    id          : int;
                    mines       : int;
                    factories   : int;
                    defense     : int;
                    supplies    : long; { total supp on the pl and all ships }
            end;
                PDArr   = array [1..NUM_PLANETS] of PDRec;
const
                PDis    : ^PDArr = nil;
        PDisN   : int = 0;
type
                BDRec   = record
                    id          : int;
                    fpos        : long;         { -> owner }
                    TF          : array [0..11] of int;  { 0 - fighters } {4.1.0: was 0..10}
                  end;                  { total on base and all ships }
                BDArr   = array [1..NUM_PLANETS] of BDRec;
const
                BDis    : ^BDArr = nil;
        BDisN   : int = 0;

var
        LocationPlanet          : int;
        LocationX,LocationY     : int;

type
        HullFuncs       = (hfAlchemy,hfRefinery,hfAdvRefinery,
                           hfHeat50,hfCool50,hfHeat100,
                           hfHyperDrive,hfGravitonic,
                           hfAllWormScan,hfGambling,hfAntiCloak,
                           hfImperialAssault,hfChunneling,hfRamScoop,
                           hfFullBioScan,hfAdvCloak,hfCloak,hfBioScan,
                           hfGloryDeviceL,hfGloryDeviceH);
{$IFNDEF VPACC}
const
        HullFunc1       = hfAlchemy;
        HullFunc2       = hfGloryDeviceH;
        HullFuncName    : array [1..5,1..50] of char =
                        ( 'Alchemy Refinery AdvancedRefinery HeatsTo50 CoolsT',
                          'o50 HeatsTo100 Hyperdrive Gravitonic ScansAllWormh',
                          'oles Gambling AntiCloak ImperialAssault Chunneling',
                          ' RamScoop FullBioscan AdvancedCloak Cloak Bioscan ',
                          'GloryDeviceLowDamage GloryDeviceHighDamage        ' );

var
        HullFunc: ^IntArr;      { [Hull,Fn],[Hull,Fn],... }
        HullFN  : int;
{$ELSE}
type
  THullFuncQueryResult = record
                           data  : pointer;
                           count : int;
                         end;

{Block Start from VPA2.PAS}                         
var     mt0,mt1         : longint;
        MineN,IonN,WormN,UfoN,MarkN   : int;
        BL0             : int;
        bOver           : boolean;
        AllH,eAllH,hOver: boolean;
        ScanH           : int;
        lsxy            : array [1..2,1..2] of int;
        dlship          : SRec;
{       dlf0            : long;
        dlw,dlc         : byte;}
        dlf             : long;
        dlt             : int;
        dlc             : byte;
        mEv0            : word;

const   iBeam : int = 10;
        jBeam : int = 10;
        jAmmo : int = 0;     {needed for ShowMines Simulation Quapla}
        iColo : int = 0;
        iDefense : int = 0;     {needed for GroundAttack Simulation Quapla}
				iRace : int = 0;				  {attacking Ground Attack Race}
									
var			GSOP : array [1..8] of int;
				{	planet 		: int;
					when			: int;
					Hiss			: int;
					Pillage		: int;
					RGA				: int;
					H50				: int;
					C50				: int;
					H100			: int;		GetShipsOverPlanet}

var     DScolorR: byte;
        DScolorO: byte;
        DScolorT: byte;
        DSwm    : byte;
const   DSdrawn : boolean = No;
        SRdrawn : boolean = No;
        forceDL : boolean = No;
var     SRradius: word;

const
        ShipSortTablePtr      : ^ShipSortArray = nil;
var
        ShipSortTableIndex    : word;
        ShipSortTableLock     : boolean;
{Block End from VPA2.PAS}                         

procedure EnumNewShipFunctions(var qr:THullFuncQueryResult; hull:int);
procedure EnumExistingShipFunctions(var qr:THullFuncQueryResult; sh:sptr; all:boolean);
procedure FreeShipFuncQueryResult(var qr:THullFuncQueryResult);
{$ENDIF}
var
        bgiDrv,bgiDir : str79;
        bgiMode : int;

{ ReservedMemory is old real-mode cruft to reserve a linear block of memory
  for important/emergency use. Ideally, it should better go away.
  Currently, it is used to make sure reservation of screen buffers always
  succeeds, but that requires that the screen buffer size is smaller than
  the ReservedMemory. In VPAMM, screen buffers are twice as big as in regular
  VPA, so we need twice the space. }
const
       {$IFDEF VPAMM}
        ReservedMemory  = 60000;
       {$ELSE}
        ReservedMemory  = 30000;
       {$ENDIF}
        ResMem  : pointer = nil;
    FCChar  : array [0..61] of char = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
        useSVGA   : boolean = false;
        customBGI : boolean = false;

procedure CheckMem (m:long);
procedure LockReservedMemory;
procedure UnLockReservedMemory (m:long);
function  Distance2 (x1,y1,x2,y2:int) : long;
function  Distance (x1,y1,x2,y2:int) : long;
function  Distance2Wrap (x1,y1,x2,y2:int) : long;
function  Ceil (a:single) : longint;
function  ERND (a:single) : longint;
function  TSearch (turn:int) : tptr;
function  PSearchXY (xx,yy:int) : int;
function  PSearchNm (s:str20) : int;
function  PDSearch (id:int) : int;
function  BDSearch (id:int) : int;
procedure LoadBDis (id:int; var b:BRec);
{ 4.1.0: a base as it stands in BDATAn.DAT/.DIS (without the planet number) }
type    BDatRec = array [1..154] of byte;
var     BaseDatBuf : BDatRec;
procedure BaseFromDat (var d:BDatRec; var b:BRec);
procedure BaseToDat (var b:BRec; var d:BDatRec);
procedure ReadBaseDat (var f:file; var b:BRec);
function  Base11Get (old:boolean; id:int; var l,t:int) : boolean;
procedure Base11Save;
{ 4.1.74: base records of 4.1.73 and older (20 hull places): database (B_TAG), simulation files }
const   OldBRecSize = 158;
type    OldBRec = array [1..OldBRecSize] of byte;
        TH48    = array [21..MAX_RH] of int;
procedure BaseFromOld (var o:OldBRec; var b:BRec);
procedure BaseToOld (var b:BRec; var o:OldBRec);
procedure BaseFromN (var o; places:int; var b:BRec);  {4.1.75: a file record with 20..n hull places}
function  BaseHas48 (var b:BRec) : boolean;          { a hull place 21..MAX_RH is not 0 }
function  Hull48Get (old:boolean; id:int; var b:BRec) : boolean;
procedure ReadTrueHull (var f:file);                 { TRUEHULL.DAT, then [TRUEHULL] of VPA64NU.INI }
var     NuHullSlots : int;      {4.1.74: hull places of the own race (planets.nu up to MAX_RH)}
        NuHullsCut  : int;      {4.1.74: hulls planets.nu lists beyond MAX_RH (not buildable here)}
function  ShipIsHere (i,x,y:int) : boolean;
function  ShipIsCloaking (player, mission:int) : boolean;
function  MSearchXY (x,y:int) : int;
function  EraseGameFile (const name:string) : boolean;
function  OpenFile (var f:file; name:str79; mode:byte; mustbe:boolean) : boolean;
function  OpenData (var f:file; name:filename; mustbe:boolean) : boolean;
function  Exists (name:filename) : boolean;
function  OpenRW (var f:file; name:filename; mustbe:boolean) : boolean;
function  OpenW (var f:file; name:filename; mustbe:boolean) : boolean;
procedure CloseData (var f:file);
procedure ReadTurnList;
function  LoadTurnData (t:tptr) : boolean;
function  DBFileName (k:int) : string;            {4.1.66}
function  DBFileThere (const fn:string) : boolean;  {4.1.66}
function  DBGetBlock (t:tptr; tag:long; const name:string; var p:pointer; var size:long) : boolean;   {4.1.66}
procedure DBRestoreFiles;                         {4.1.66: files the folder lacks come from the DB}
procedure NewTurnData (t:tptr);
procedure DisposeTurnData (t:tptr);    {4.1.66: in the interface}
procedure SetTurn (t:int);
procedure SetSPlan;                    {4.1.48: for the simulation}
function  CreateMark (var m:MapMark) : int;
procedure EraseMark (k:int);
procedure SetMarkText (k:int; var s:string);
function  GetMarkText (k:int) : str20;
function  PlanetIncome (p:pptr; id:int; accurate:boolean) : long;
function  MiningRate (p:pptr; NTDMc:long; NTDMm:int; plimited:boolptr) : int;
function  MaxPlanetStruct (p:pptr; limit:int) : int;
function  HissHChange (id:int) : int;
function  GetShipsOverPlanet (id, myrace:int) : int;
function  CHappyChange (id:int; accurate:boolean) : int;
function  NHappyChange (id:int; accurate:boolean) : int;
procedure CalcMaxPop(plan:pptr;var colo,ming,maxc,grow,maxnat,grownat,GAmin,GAmax, GA, GARem:longint);
function  ClimateType (t:int) : climate;
function  PlName (n:int; SayPlanet:boolean) : str20;
function  Location (x,y:int) : str20;
function  HullFit (n:byte; m1,m2:int) : boolean;
function  OwnShipDesign (owner,hull:byte) : boolean;
function  FuelCargoMass (h:sptr) : str20;
{function  CloakFuel (h:sptr) : int;
function  CalcFuel (h:sptr) : long;
function  ETA (h:sptr) : int;}
function StdTowPtr(h: SRec): sptr;
function StdTowPtrID(id: int): sptr;
FUNCTION CalcMassMove (var _sh:SPtr) : int;
function  BaseOrdName (o:int) : str20;
function  NuExtraAlchemy (const fc:fcstr) : boolean;   {4.1.78: nad, nat, nam with the planets.nu setting on}
procedure CalcMove (var sh:SRec; tow_sh:sptr; limit_fuel:boolean);
procedure CalcMovement (h,tow_h:sptr; var burn,time:int);
var       CloakBurnSum : int;   {4.1.75: cloak fuel in the last CalcMovement (part of burn)}
procedure SetShipMass (var h:SRec);
procedure RandomFCode (var s:fcstr);
procedure ChangeData (xt:xtype; n:int);
{ 4.1.27: ion storm drag.  The storms move first (warp^2 ly along their
  heading), then drag the ships in them by 0.75 x warp^2 in the same
  direction - before the ships move.  moves = 1: next turn, 2: the turn after. }
type  TIonDrag = record
        ion,volt,dist,dx,dy,prob : int;
      end;
function  IonDragAt (sx,sy,moves:int; var d:TIonDrag) : boolean;
{ 4.1.71: ion storm rules of THost (Host 3.22.003+) and PHost, see IonWarpRange }
function  IonWarpRange (ion:iptr; var w1,w2:int) : int;
function  IonWarpChance (ion:iptr; w:int) : int;
procedure IonNextPos (ion:iptr; moves:int; var px,py:int);
function  IonDrags (ion:iptr) : boolean;
function  IonFixed (sh:int; var dx,dy:int) : boolean;
procedure IonFixSet (sh,dx,dy:int; on:boolean);
function  InterdictField (n:int; var range,strength:longint; var sure:boolean) : boolean;
function  InterdictInfo (n:int; var txt:string; var col:int) : boolean;
function  SubspaceMove (n:int) : boolean;                              {4.1.62: HYP or chunnel}
function  HeldBy (n:int; var by:int) : boolean;                        {4.1.62: held by a field of another owner}
function  TowBlockedBy (n:int) : int;                                  {4.1.62: the field that stops this tow}
function  InterdictCatch (i,warp:int; var range,strength:longint) : int;   {4.1.62: foreign ships caught}
function  NuShipScan : int;                                      {4.1.42}
function  EnemySees (x,y,range:int) : int;                       {4.1.42}
function  EnemySeesShip (n:int) : int;                           {4.1.43}
const     EscMax = 400;                                          {4.1.46}
var       EscN : int;
          EscX,EscY,EscWX,EscWY : array [1..EscMax] of int;
procedure EscCompute (n,w:int);                                  {4.1.46}
var       EscPl : array [1..EscMax] of int;                      {4.1.84: planet for the next turn}
procedure EscSpecial (n:int);                                    {4.1.84}
var       MassWas : array [1..NUM_SHIPS] of int;                 {4.1.84: seen mass + 2 of a foreign ship with a load set by the player, 0 = as seen}
procedure MassSwap;                                              {4.1.84: seen <-> set, twice = as before}
function  EscAngle (x,y:int) : double;                           {4.1.46}
function  NuHypWellMiss (n:int) : int;                           {4.1.46}
function  HardenedMines (mineowner:int) : boolean;
procedure HostMove (dx,dy,travel:int; var ex,ey:int);
function  EscapePoint (n:int; var wx,wy,ex,ey:int) : boolean;
function  EnemyHere (n:int) : int;
function  IfChanged (xt:xtype; n:int) : boolean;
function  IsShipFunc (const sh:SRec; f:HullFuncs):boolean;
function  IsShipFunc3 (const sh:SRec; a,b,c:int):boolean;
function  RealShipOwner(sid:int):int;
function  IsAllied(bit:int;r1,r2:int):boolean;
{4.1.73: chunnel rules per host (derived from PCC2ng chunnelmission.cpp / hostversion.cpp)}
function  ChunnelMinFuel : int;                 { fuel of the initiator: PHost 51, THost/planets.nu 50 }
function  ChunnelDistOK (d2:long) : boolean;    { squared distance initiator - mate }
function  ChunnelOwnerOK (o1,o2:int) : boolean; { owner of initiator o1 and of mate o2 }
{$IFOPT N-}
function  Round(n : real):long;
{$ENDIF}

function  ShipExperience(sid : int):int;
function  PlanetExperience(pid : int):int;
procedure PutShipExperience(sid, exp : int);
procedure PutPlanetExperience(pid, exp : int);
{function  ExperienceLevelName(exp:int):string;}
function  BuildQ(pid : int):int;
procedure NewBuildQData(t : tptr);
procedure PutBuildQ(pid, exp : int);
procedure ClearRepairs(t : tptr);                           {4.1.71}
procedure AddRepair(t : tptr; const r : RepairRec);         {4.1.71}
function ControlPosition(xt:xtype; id:int):long;
function  UnderTow (id:int) : int;       { tower's id or 0 }
function  InGravityWell(pid:int;x,y:int):boolean;
function  NextTurnOnPlanet(pid:int;sid:int;speed:int):boolean;
function  ShipID(p:sptr):integer;
function  PlanetID(p:pptr):integer;

PROCEDURE GetBaseCost(player : INTEGER; VAR c:TFullPrice);
PROCEDURE GetFighterCost(player : INTEGER; VAR c:TFullPrice);
PROCEDURE GetShipFighterCost(player : INTEGER; VAR c:TFullPrice);
PROCEDURE GetFreeFighterCost(player : INTEGER; VAR c:TFullPrice);
FUNCTION GetMaxFightersOnBase(player : INTEGER):INTEGER;
FUNCTION GetMaxDefenseOnBase(player : INTEGER):INTEGER;

function PlanetCanBuildBase(p:pptr) : boolean;
function PlanetMayBuildBase(id:int) : boolean;
function  PlanetIdOf (p:pptr) : int;                         {4.1.1: 0 if p is not a planet of the current turn}
function  NuQuantumShown (b:bptr) : boolean;                 {4.1.11}
function  NuAdvOn (n:int) : boolean;                           {4.1.11: planets.nu advantage active for the player}
function  NuPlanetoid (id:int) : boolean;                    {4.1.1: planets.nu, planet in a debris disk}
function  NuPlanetoidMaxClans (id:int) : long;               {4.1.1: clans a planetoid supports}
function  NuPlanetoidMaxFor (id,r:int) : long;               {4.1.80: the same for race r}
procedure NuOverpop (clans,limit,suppl:long; var die,eaten:long);  {4.1.80}
procedure PlanetoidBaseCost (p:pptr; var c:TFullPrice);      {4.1.1: mining station instead of a starbase}
function  RmxGet (pid:int; var orders:string; var fest:boolean) : boolean;   {4.1.16: Randmax line of a planet}
procedure RmxPut (pid:int; const orders:string; fest:boolean);
function  NuBaseTypeOf (pid:int) : int;                      {4.1.14: 0 normal, 1 radiation shielded, 2 mining station, 3 command center}
function  NuMaxBaseDef (pid,owner:int) : int;                {4.1.14}
function  NuMaxBaseFig (pid,owner:int) : int;
function  BaseIdOf (b:bptr) : int;
function PlanetCanBuildFighter(p:pptr) : boolean;

procedure InitVPAData;

{ return the highest warp that the engine can fly without
  consuming excessive fuel }
function  GetSafeWarp(engineLevel: integer): integer;

{ return the optimal warp for a ship }
function  GetOptimalWarp(pShip: sptr): integer; 
function Unity_Disassemble(Unity_Planet : pptr) : int;
procedure CutShipNames(var s : string);
var     HullName30 : array [0..NUM_HULLS] of string[30];  {4.1.75: hull names as in HULLSPEC.DAT (Hulls[].name: 18, shortened)}

{ 4.1.48: the future simulation (unit Simul). While a simulated turn is on
  screen, TEnd^.data holds it and today is its turn; SimBlock stops what
  would write anything but the simulation file. }
type  SimRiskArr = array [1..NUM_SHIPS] of shortint;     { % lost in a fight, -1 none }
      TSimProc   = procedure;
      TSimBDis   = function (id:int; var b:BRec) : boolean;
var   SimActive  : boolean;
      SimK       : int;                  { T+k shown }
      SimRisk    : ^SimRiskArr;
      SimLeaveHook,SimSaveHook,SimDrawHook : TSimProc;
      SimBDisHook : TSimBDis;
function  SimBlock : boolean;            { in a simulated turn: a note and Yes }
function  SimRiskOf (id:int) : int;

procedure StartLog (const what:string);   {4.1.62: VPA64START.LOG, time of each start phase}
const     StartShow : boolean = False;      {4.1.62: also show the phase in the graphics window}

{ 4.1.73 (a2): PHost options per player.  pconfig.src "a,b,c,..." (fewer values
  repeat the last one, PHost rule).  The old scalar of the option (MineHitOdds,
  SweepRate, ...) keeps the value of the own player; PlCfg gives the value of
  player pl in PHost games (not planets.nu), elsewhere the scalar.  Defaults:
  PHost defaults of PCC2ng hostconfiguration.cpp. }
const   pDetectMineRange  : IArr11 = (200,200,200,200,200,200,200,200,200,200,200);  { MineScanRange }
        pHissEffect       : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);                        { HissEffectRate }
        pSweepRate        : IArr11 = (4,4,4,4,4,4,4,4,4,4,4);                        { MineSweepRate }
        pWebSweepRate     : IArr11 = (3,3,3,3,3,3,3,3,3,3,3);                        { WebMineSweepRate }
        pESBonus          : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);                        { EngineShieldBonusRate }
        pMaxIncome        : IArr11 = (5000,5000,5000,5000,5000,5000,5000,5000,5000,5000,5000); { MaxPlanetaryIncome }
        pCloakFuelBurn    : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pMineHitOdds      : IArr11 = (1,1,1,1,1,1,1,1,1,1,1);
        pWebMineHitOdds   : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pMineHitOddsWhenCloakedX10 : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pMineDecayRate    : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pWebMineDecayRate : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);
        pRecycleRate      : IArr11 = (75,75,75,75,75,75,75,75,75,75,75);
        pClimateDeathRate : IArr11 = (10,10,10,10,10,10,10,10,10,10,10);
        pSweepRange       : IArr11 = (10,10,10,10,10,10,10,10,10,10,10);             { MineSweepRange }
        pWebSweepRange    : IArr11 = (5,5,5,5,5,5,5,5,5,5,5);                        { WebMineSweepRange }
        pStructureDecay   : IArr11 = (1,1,1,1,1,1,1,1,1,1,1);                        { StructureDecayPerTurn }
{ 4.1.73 (a2): further PHost keys (PHost defaults; per player where PHost has arrays).
  Yes/No arrays hold 1/0, EMod* arrays are indexed by the experience level 1..10. }
        AllowPlanetAttacks        : boolean = Yes;
        PlanetsAttackKlingons     : boolean = No;
        PlanetsAttackRebels       : boolean = No;
        AllowESBonusAgainstPlanets: boolean = Yes;
        AllowRegisteredFunctions  : boolean = Yes;
        UseBaseTorpsInCombat      : IArr11 = (1,1,1,1,1,1,1,1,1,1,1);
        PlanetaryTorpsPerTube     : IArr11 = (3,3,3,3,3,3,3,3,3,3,3);
        ExtraFighterBays          : IArr11 = (3,0,0,0,0,0,0,0,0,0,0);
        FuelUsagePerFightFor100KT : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        FuelUsagePerTurnFor100KT  : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        MineOddsWarpBonusX100     : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        CloakMineOddsWarpBonusX100: IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        WebMineOddsWarpBonusX100  : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        MineTravelSafeWarp        : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        CloakedMineTravelSafeWarp : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        WebMineTravelSafeWarp     : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        ScanRange                 : IArr11 = (300,300,300,300,300,300,300,300,300,300,300);
        SensorRange               : IArr11 = (200,200,200,200,200,200,200,200,200,200,200);
        DarkSenseRange            : IArr11 = (200,200,200,200,200,200,200,200,200,200,200);
        WrmScanRange              : IArr11 = (100,100,100,100,100,100,100,100,100,100,100);
        EModExtraFighterBays      : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        EModEngineShieldBonusRate : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
        EModPlanetaryTorpsPerTube : IArr11 = (0,0,0,0,0,0,0,0,0,0,0);
{ 4.1.81: PHost towing }
        AllowAlternativeTowing    : boolean = No;
        TowedShipsBreakFree       : boolean = No;
        AllowTowCloakedShips      : boolean = No;
        TowedShipsCooperate       : byte = 255;    { 0 No, 1 Yes, 2 Allies, 255 not given: No before 4.0e, else Yes }
        TowStrengthEngineScale    : IArr11 = (1,1,1,1,1,1,1,1,1,1,1);
        TowStrengthDistanceScale  : IArr11 = (19,19,19,19,19,19,19,19,19,19,19);
function  PlCfg (const a:IArr11; sc:longint; pl:int) : longint;   {4.1.73}
function  NuR (o:int) : int;                                     {4.1.85: planets.nu: race of player o; other hosts: o as before}
function  PlOwn (const a:IArr11) : longint;                       {4.1.73: value of the own player}

{ 4.1.73 (a2): battle order (PCC2ng game/battleorderrule.cpp, derived from PCC2ng
  (C) Stefan Reuther & contributors, PCC II License Terms) }
function  FCodeNumeric (const fc:fcstr; var n:int) : boolean;     { numeric friendly code of this host }
function  ShipBattleOrder (const fc:fcstr; kill,armed,enemy,fuel:boolean) : int;
function  PlanetBattleOrder (const fc:fcstr; defense:boolean) : int;   { PHost; -1 = THost (none) }
function  PlanetBattleOrderAt (x,y:int) : int;                    { -1 = no planet or not known }
procedure BattleOrderSortKey (s:sptr; var r:ShipSortRecord; pb:int);   { ship list, PHost and THost }

Implementation

uses    SysUtils, NuGame, {4.1.1}
        Screen,ExtFeat,VPA3,Building,Keyboard,PHDiplo {4.1.73}
{$IFDEF VPACC},
        VPACC,Hullfunc
{$ENDIF};

procedure CheckMem (m:long);
  begin
    if MaxAvail<m+15 then RunError(250);
  end;

procedure LockReservedMemory;
  begin
    if ResMem<>nil then RunError(251);
    if MaxAvail<ReservedMemory then RunError(250);
    GetMem(ResMem,ReservedMemory);
  end;

procedure UnLockReservedMemory (m:long);
  begin
    if ResMem=nil then RunError(251);
    {PORT: size check against the DOS memory reserve removed}
    FreeMem(ResMem,ReservedMemory);
    ResMem:=nil;
  end;

function Distance2 (x1,y1,x2,y2:int) : long;
  var   dx,dy   : long;
  begin
    dx:=x1-x2; dy:=y1-y2;
    if mapwrap then begin
      while (2*dx> MapSize) do dx:=dx-MapSize;
      while (2*dx<-MapSize) do dx:=dx+MapSize;
      while (2*dy> MapSize) do dy:=dy-MapSize;
      while (2*dy<-MapSize) do dy:=dy+MapSize;
    end;
    Distance2:=dx*dx+dy*dy
  end;

function Distance (x1,y1,x2,y2:int) : long; begin
  Distance:=Trunc(sqrt(Distance2(x1,y1,x2,y2)));
end;

function Distance2Wrap (x1,y1,x2,y2:int) : long;
  var   dx,dy,t   : long;
  begin
    dx:=abs(x1-x2);
    dy:=abs(y1-y2);
    if (MapWrap) then
    begin
      t := MapSize - dx;
      if (dx>t) then dx := t;
      t := MapSize - dy;
      if (dy>t) then dy := t;
    end;
    Distance2Wrap:=dx*dx+dy*dy
  end;


function Ceil (a:single) : longint;
  begin
    if Frac(a)=0 then Ceil:=Round(a)
    else if a>0 then Ceil:=Round(a+0.5)
                else Ceil:=Round(a-0.5);
  end;

function ERND (a:single) : longint;
var
   f : single;
   b : longint;

  begin

    f := Frac(a);
    b := Trunc(a);

    if (b div 2)*2 = b then
      if f<=0.5 then ERND := b
      else           ERND := b + 1
    else
      if f< 0.5 then ERND := b
      else           ERND := b + 1

  end;


function TSearch (turn:int) : tptr;
  var   t       : tptr;
  begin
    t:=TEnd;
    while (t<>nil) and (t^.turn<>turn) do t:=t^.prev;
    TSearch:=t;
  end;

function PSearchXY (xx,yy:int) : int;
  var   i       : int;
        data    : tdptr;
  begin
    PSearchXY:=0;
    if (TTurn=nil) or (TTurn^.data=nil) then data:=TEnd^.data
                                        else data:=TTurn^.data;
    with data^ do
    for i:=1 to NUM_PLANETS do
      if (xyplan[i,1]=xx) and (xyplan[i,2]=yy) then
        begin PSearchXY:=i; Break end;
  end;

function PSearchNm (s:str20) : int;
  var   i,found,len : word;
        ls      : byte absolute s;
  begin
    len:=ls;
    found:=0;
    for i:=ls+1 to 20 do
      s[i]:=' ';
    ls:=20;
    with TTurn^.data^ do begin
      for i:=1 to NUM_PLANETS do
        if (xyplan[i,1]<>-1) and (StrCmp(PlanName^[i],s,ls)) then
          begin found:=i; Break end;
      ls:=len;
      if (found=0) then
        for i:=1 to NUM_PLANETS do
          if (xyplan[i,1]<>-1) and (StrCmp(PlanName^[i],s,ls)) then
            begin found:=i; Break end;
    end;
    PSearchNm:=found;
  end;

function PDSearch (id:int) : int;
  var   i       : int;
  begin
    for i:=1 to PDisN do
      if PDis^[i].id=id then begin PDSearch:=i; Exit end;
    PDSearch:=0;
  end;

function BDSearch (id:int) : int;
  var   i       : int;
  begin
    for i:=1 to BDisN do
      if BDis^[i].id=id then begin BDSearch:=i; Exit end;
    BDSearch:=0;
  end;

{ 4.1.0: file layout: owner..WW (92 bytes), 10 launchers, 10 torpedoes, fighters..cBn (22 bytes) }
procedure BaseFromDat (var d:BDatRec; var b:BRec);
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
        s,v     : AnsiString;   {4.1.75: was string - with 255 places a line is longer than 255 characters}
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
            v:=Copy(s,p+1,Length(s))+',';   {4.1.75: was 255}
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
        s       : AnsiString;   {4.1.75: was string - up to 255 hulls in one line}
        sec,key : string;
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
      s:=Copy(s,p+1,Length(s));        {4.1.75: was 255}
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
  end;

procedure ReadBaseDat (var f:file; var b:BRec);
  var d : BDatRec;
  begin
    BlockRead(f,d,BRecordSize-2);
    BaseFromDat(d,b);
  end;

{ 4.1.0: VPA64BASEn.INI, written by c2nu.pl 0.4.14 on every unpack:
    [NOW]  planet=launchers,torpedoes   of type 11 on the base, as ordered
    [OLD]  the same at the beginning of the turn
  VPA64 rewrites [NOW] when it saves; c2nu.pl reads it for the turn file. }
function Base11Get (old:boolean; id:int; var l,t:int) : boolean;
  var   tf      : text;
        s       : string;
        want    : string[5];
        sec     : string[5];
        p,q     : int;
        k,code  : long;
        fm      : byte;
  begin
    Base11Get:=No; l:=0; t:=0;
    if not Addon.NU then Exit;
    if old then want:='[OLD]' else want:='[NOW]';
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
      if s[1]='[' then sec:=Copy(s,1,5)
      else if sec=want then
      begin
        p:=Pos('=',s); q:=Pos(',',s);
        if (p>1) and (q>p) then
        begin
          Val(Copy(s,1,p-1),k,code);
          if (code=0) and (k=id) then
          begin
            Val(Copy(s,p+1,q-p-1),k,code); if code=0 then l:=k;
            Val(Copy(s,q+1,255),k,code);   if code=0 then t:=k;
            Base11Get:=Yes;
            Break;
          end;
        end;
      end;
    end;
    Close(tf);
    if IOResult<>0 then ;
  end;

{4.1.74: entry i (1..) of a block of TH48}
function TH48Ptr (p:pointer; i:int) : pointer;
  begin
    TH48Ptr:=pointer(PtrUInt(p)+PtrUInt(i-1)*SizeOf(TH48));
  end;

procedure Base11Save;
  var   tf      : text;
        i,id,pass,l,t : int;
        b       : bptr;
        ol,ot   : array [1..2] of ^IntArr;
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
    GetMem(ol[1],BDisN*2); GetMem(ol[2],BDisN*2);
    for i:=1 to BDisN do
    begin
      Base11Get(Yes,BDis^[i].id,l,t);
      ol[1]^[i]:=l; ol[2]^[i]:=t;
    end;
    Assign(tf,addir+'VPA64BASE'+plstr+'.INI'); Rewrite(tf);
    if IOResult=0 then
    begin
      Writeln(tf,'; launchers and torpedoes of type 11 (Quantum) on the own starbases');
      Writeln(tf,'; planet=launchers,torpedoes   [NOW] as ordered, [OLD] at the beginning of the turn');
      for pass:=1 to 2 do
      begin
        if pass=1 then Writeln(tf,'[NOW]') else Writeln(tf,'[OLD]');
        for i:=1 to BDisN do
        begin
          id:=BDis^[i].id;
          l:=ol[1]^[i]; t:=ol[2]^[i];
          if pass=1 then
          begin
            b:=TEnd^.data^.base[id];
            if b<>nil then begin l:=b^.LL[11]; t:=b^.TT[11] end;
          end;
          Writeln(tf,id,'=',l,',',t);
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
      Close(tf);
    end;
    if IOResult<>0 then ;
    FreeMem(ol[1],BDisN*2); FreeMem(ol[2],BDisN*2);
    FreeMem(oh,long(BDisN)*SizeOf(TH48));            {4.1.74}
  end;

procedure LoadBDis (id:int; var b:BRec);
  var   i       : int;
        f       : file;
  begin
    if SimActive and Assigned(SimBDisHook) then     {4.1.48: the start of the simulated turn}
      if SimBDisHook(id,b) then Exit;
    i:=BDSearch(id);            { MUST be i<>0 }
    OpenRW(f,xFName[Ba]+plstr+'.DIS',Yes);
    Seek(f,BDis^[i].fpos);
    ReadBaseDat(f,b);           {4.1.0}
    CloseData(f);
    Base11Get(Yes,id,b.LL[11],b.TT[11]);
    Hull48Get(Yes,id,b);        {4.1.74}
  end;

function ShipIsHere (i,x,y:int) : boolean;
  var   h       : sptr;
  begin
    h:=TTurn^.data^.ship[i];
    ShipIsHere:=(h<>nil) and (h^.when=turn) and (h^.x=x) and (h^.y=y);
  end;

function  ShipIsCloaking (player, mission:int) : boolean;
  begin
    ShipIsCloaking := (mission in [10, ExtMissionsStartAt+10])
                   or ((Race[player]=3) and (mission in [9, ExtMissionsStartAt+9, ExtMissionsStartAt+11]))
                   or (Addon.NU and (Race[player]=3) and (mission=21));  {4.1.75: planets.nu Cloak and Intercept of the Bird Men (client cloakFuel)}
  end;

function MSearchXY (x,y:int) : int;
  var   i       : int;
        m       : mptr;
  begin
    for i:=1 to 500 do
    begin
      m:=TTurn^.data^.mines[i];
      if (m<>nil) and (m^.x=x) and (m^.y=y) then begin MSearchXY:=i; Exit end;
    end;
    MSearchXY:=0;
  end;


function EraseGameFile (const name:string) : boolean;
  var f :  file;
  begin
    Assign(f,addir+name);
    Erase(f);
    EraseGameFile := IOResult=0;
  end;

function OpenFile (var f:file; name:str79; mode:byte; mustbe:boolean) : boolean;
  begin
    OpenFile:=No;
    if IOResult<>0 then {PORT};
    FileMode:=mode or $40; {PORT: allow shared open}
    Assign(f,FindShared(name)); {4.0a16}
    Reset(f,1);
    if (IOResult<>0) or (FileSize(f)=0) then
      if mustbe then
      begin
        Writeln(#13#10'Can''t read file ',name);
        if (Pos(':',name)=0) and (Pos('\',name)=0) then WriteSharedPlaces;   {4.1.25}
        Halt;
      end
      else Exit;
    OpenFile:=Yes;
  end;



{ 4.0a11: starbase primary orders of planets.nu above 6 (StarbaseMissions) }
const NuBaseOrd : array [7..23] of string[17] =
        ('Send Megacredits','Recv Megacredits','Lay Mines','Lay Web Mines','Mine Sweep',
         'Send Fighters','Receive Fighters','Upgrade to CCC','Make Homeworld',
         'Send Duranium','Receive Duranium','Send Tritanium','Receive Tritanium',
         'Send Molybdenum','Recv Molybdenum','Send Supplies','Receive Supplies');

function BaseOrdName (o:int) : str20;
  { 4.0a8: planets.nu has primary orders above 6; their names are not known here }
  begin
    if (o>=0) and (o<=6) then BaseOrdName:=BaseOrd[o]
    else if (o>=7) and (o<=23) then BaseOrdName:=NuBaseOrd[o]   {4.0a11}
    else BaseOrdName:='NU order '+NStr0(o);
  end;

function OpenData (var f:file; name:filename; mustbe:boolean) : boolean;
  begin
    OpenData:=No;
    if IOResult<>0 then {PORT: drop stale I/O error};
    if addir[0]<>#0 then if V64('',name)='' then ; {4.0a5}
    name:=V64(addir,name); {4.0a5: VPA64 file names}
    FileMode:=0 or $40; {PORT: allow shared open}
    Assign(f,addir+name);
    Reset(f,1);
    if (IOResult<>0) or (FileSize(f)=0) then
    begin
      Assign(f,FindShared(name)); {4.0a16}
      Reset(f,1);
      if (IOResult<>0) or (FileSize(f)=0) then
        if mustbe then begin Writeln(#13#10'Can''t read file ',name,' (looked in ',addir,', the current directory, the VPA64 directory and the one above)'); Halt end
                  else Exit;
    end;
    OpenData:=Yes;
  end;

function Exists (name:filename) : boolean;
  var f : file;
  begin
    Exists:=No;
    if IOResult<>0 then {PORT};
    name:=V64(addir,name); {4.0a5}
    FileMode:=0 or $40; {PORT: allow shared open}
    Assign(f,addir+name);
    Reset(f,1);
    if (IOResult<>0) or (FileSize(f)=0) then
      Exit;
    Close(f);
    Exists:=Yes;
  end;

function OpenRW (var f:file; name:filename; mustbe:boolean) : boolean;
  begin
    OpenRW:=Yes;
    if IOResult<>0 then {PORT};
    name:=V64(addir,name); {4.0a5}
    FileMode:=2 or $40; {PORT: allow shared open}
    Assign(f,addir+name);
    Reset(f,1);
    if IOResult<>0 then
      if mustbe then
        begin Writeln(#13#10'Can''t read/write file ',addir,name); Halt end
      else OpenRW:=No;
  end;

function OpenW (var f:file; name:filename; mustbe:boolean) : boolean;
  begin
    if IOResult<>0 then {PORT};
    name:=V64(addir,name); {4.0a5}
    Assign(f,addir+name);
    Rewrite(f,1);
    if IOResult=0 then OpenW:=Yes
    else begin
      Writeln(#13#10'Can''t write file ',addir,name);
      if mustbe then Halt;
      OpenW:=No;
    end;
  end;

procedure CloseData (var f:file);
  begin
    Close(f); if IOResult=0 then ;
  end;

  { Ensure that turn t has space for Queue-Data }
  procedure NewBuildQData(t : tptr);
  begin
    if t^.data^.BuildQ=nil then begin
      New(t^.data^.BuildQ);
      FillChar(t^.data^.BuildQ^, Sizeof(t^.data^.BuildQ^), 0);
    end;
  end;
  
{ Ensure that turn t has space for planet experience levels }
procedure NewPlanetExpData(t : tptr);
  begin
    if t^.data^.planetexp=nil then begin
      New(t^.data^.planetexp);
      FillChar(t^.data^.planetexp^, Sizeof(t^.data^.planetexp^), 255);
    end;
  end;

{ Ensure that turn t has space for ship experience levels }
procedure NewShipExpData(t : tptr);
  begin
    if t^.data^.shipexp=nil then begin
      New(t^.data^.shipexp);
      FillChar(t^.data^.shipexp^, Sizeof(t^.data^.shipexp^), 255);
    end;
  end;

  
{ Experience level of ship /sid/ in current turn. -1 if unknown or
  experience not used. }
function  ShipExperience(sid : int):int;
  var t : tptr;
  begin
    { NOTE: We generally want TTurn^.data. However, this function
      is called during turn setup, when TTurn^.data is nil, but
      TEnd contains the new/old data. So we fall back to using
      TEnd in this case. This may use the old experience levels
      for BackTrack(), but that's actually a good thing (the old
      levels were used to move the old ships), and in addition,
      level-restricted hyperjumpers are rare. }
    if (TTurn<>nil) and (TTurn^.data<>nil) then t := TTurn ELSE t := TEnd;
    if (t<>nil) and (t^.data<>nil) and (t^.data^.shipexp<>nil)
    then ShipExperience := t^.data^.shipexp^[sid]
    else ShipExperience := -1;
  end;

{ Experience level of planet /pid/ in current turn. -1 if unknown or
  experience not used. }
function  PlanetExperience(pid : int):int;
  var t : tptr;
  begin
    if (TTurn<>nil) and (TTurn^.data<>nil) then t := TTurn ELSE t := TEnd;
    if (t<>nil) and (t^.data<>nil) and (t^.data^.planetexp<>nil)
    then PlanetExperience := t^.data^.planetexp^[pid]
    else PlanetExperience := -1;
  end;

  { Build Ship at that Planet? Planet 0 for Last Basein current turn. 0 if unknown or
  BuilQ not used. }
function  BuildQ(pid : int) : int;
  var t : tptr;
  begin
    if (TTurn<>nil) and (TTurn^.data<>nil) then t := TTurn ELSE t := TEnd;
    if (t<>nil) and (t^.data<>nil) and (t^.data^.BuildQ<>nil)
    then BuildQ := t^.data^.BuildQ^[pid]
    else BuildQ := 0; 
  end;

  
{ Put ship experience level of ship /sid/ in most-recent turn. This does
  range checks and can thus be passed the raw, unchecked data from util.dat. }
procedure PutShipExperience(sid, exp : int);
  begin
    if (exp >= 0) and (sid > 0) and (sid <= NUM_SHIPS) then begin
      NewShipExpData(TEnd);
      TEnd^.data^.shipexp^[sid] := exp;
    end;
  end;

{ Put planet experience level of planet /pid/ in most-recent turn. This does
  range checks and can thus be passed the raw, unchecked data from util.dat. }
procedure PutPlanetExperience(pid, exp : int);
  begin
    if (exp >= 0) and (pid > 0) and (pid <= NUM_PLANETS) then begin
      NewPlanetExpData(TEnd);
      TEnd^.data^.planetexp^[pid] := exp;
    end;
  end;
  
{ Put planet Build in most-recent turn.}
procedure PutBuildQ(pid, exp : int);
  begin
    if (exp >= 0) and (pid >= 0) and (pid <= NUM_PLANETS) then begin
      NewBuildQData(TEnd);
      TEnd^.data^.buildq^[pid] := exp;
    end;
  end;

{4.1.71: repair reports of a turn. Taken from VPA-Linux 56d6239,
 (c) 2026 Pablo Romano Gomez (MPL 2.0).}
procedure ClearRepairs(t : tptr);
  begin
    if (t=nil) or (t^.data=nil) then Exit;
    with t^.data^ do
    begin
      if repair<>nil then FreeMem(repair, long(repnum)*SizeOf(RepairRec));
      repair:=nil;
      repnum:=0;
    end;
  end;

{4.1.71: one more report; the data come unchecked from UTIL.DAT or the database,
 ship ids out of range are dropped}
procedure AddRepair(t : tptr; const r : RepairRec);
  var   p       : ^RepairArr;
  begin
    if (t=nil) or (t^.data=nil) then Exit;
    if (r.sid<1) or (r.sid>NUM_SHIPS) then Exit;
    with t^.data^ do
    begin
      if repnum>=NUM_SHIPS then Exit;
      GetMem(p, long(repnum+1)*SizeOf(RepairRec));
      if repair<>nil then
      begin
        Move(repair^, p^, long(repnum)*SizeOf(RepairRec));
        FreeMem(repair, long(repnum)*SizeOf(RepairRec));
      end;
      repair:=p;
      inc(repnum);
      repair^[repnum]:=r;
    end;
  end;
  
  
{function  ExperienceLevelName(exp:int):string;
  var  i : int;
       s : string;
  begin
    if exp < 0 then begin
      ExperienceLevelName := '';
    end else begin
      s := ExperienceLevelNames;
      while exp > 0 do begin
        i := Pos(',', s);
        if i > 0 then Delete(s, 1, i);
        dec(exp);
      end;
      i := Pos(',', s);
      if i > 0 then s[0] := chr(i-1);
      Trim(s);
      ExperienceLevelName := s;
    end;
  end;}

{
  Read turn list. This will build up a list of turns in 'TRoot', and set
  'TEnd' to the data block of the current turn. It will initialize all
  file pointers. When you're unpacking an old turn, or a new version
  (rehost) of an existing turn, everything after that will be discarded.
               --sr
}
{4.0: one-time conversion of a version 6 database (VPA up to 3.83) to version 7.
 Only the tables whose size depends on the number of planets and ships change:
 they are padded to the new size, everything else is copied unchanged.
 The old file is kept as VPAn.DB6.}
procedure ConvertDatabase6;
  const BufSize = 60000;
  var   src,dst         : file;
        tb              : TBlock;
        b               : DBlock;
        buf             : pointer;
        fpT,fpEnd,want  : long;
        got             : word;
        fill            : byte;
        ok              : boolean;
        bak             : string[80];
        b2              : DBlock;       {4.0a9}
        p0,pp,qq        : long;
        skipped         : long;
        skipturns       : int;
        found,turnbad   : boolean;
  function GoodHdr (var h:DBlock; after:long) : boolean;
    { after = file position behind the header }
    var c : array [1..4] of char absolute h;
        i : int;
    begin
      GoodHdr:=No;
      for i:=1 to 4 do if not (c[i] in ['A'..'Z']) then Exit;
      if (h.size<0) or (after+h.size>fpEnd) then Exit;
      GoodHdr:=Yes;
    end;
  procedure CopyBytes (count:long);
    var k : long;
    begin
      while ok and (count>0) do
      begin
        k:=count; if k>BufSize then k:=BufSize;
        BlockRead(src,buf^,k,got);
        if got<>k then ok:=No else BlockWrite(dst,buf^,k);
        Dec(count,k);
      end;
    end;
  procedure PadBytes (count:long; value:byte);
    var k : long;
    begin
      FillChar(buf^,BufSize,value);
      while count>0 do
      begin
        k:=count; if k>BufSize then k:=BufSize;
        BlockWrite(dst,buf^,k);
        Dec(count,k);
      end;
    end;
  begin
    Writeln('Converting VPA database to the 4.0 format (one time)...');
    {4.1.71: also databases of VPA-Linux (version 6 as well); its REPR blocks are copied as they are}
    bak:=addir+dbname+'6';
    Assign(dst,bak); Erase(dst); if IOResult<>0 then ;
    Assign(src,addir+dbname); Rename(src,bak);
    if IOResult<>0 then begin Writeln('ERROR: can''t rename ',addir,dbname,' to ',bak); Halt end;
    FileMode:=$40; Reset(src,1);
    Assign(dst,addir+dbname); Rewrite(dst,1);
    if IOResult<>0 then RunError(252);
    GetMem(buf,BufSize);
    ok:=Yes; skipped:=0; skipturns:=0;
    BlockWrite(dst,DBHeader,SizeOf(DBHeader)); BlockWrite(dst,DBVersion,1);   {4.1.71: VPA-Linux e43c6d5}
    Seek(src,DBHeadLen);
    while ok and not Eof(src) do
    begin
      BlockRead(src,tb,SizeOf(tb),got);
      if (got<>SizeOf(tb)) or (tb.tag<>T_TAG) or (tb.size<0) then begin ok:=No; Break end;
      fpEnd:=FilePos(src)+tb.size;
      if fpEnd>FileSize(src) then begin ok:=No; Break end;
      fpT:=FilePos(dst);
      BlockWrite(dst,tb,SizeOf(tb));
      turnbad:=No;
      while ok and (FilePos(src)+SizeOf(b)<=fpEnd) do
      begin
        p0:=FilePos(src);
        BlockRead(src,b,SizeOf(b),got);
        if got<>SizeOf(b) then begin ok:=No; Break end;
        if not GoodHdr(b,p0+SizeOf(b)) then
        begin                           {4.0a9: look for the next valid block of this turn}
          found:=No; pp:=p0+1;
          while (not found) and (pp+SizeOf(b)<=fpEnd) do
          begin
            Seek(src,pp); BlockRead(src,b,SizeOf(b),got);
            if (got=SizeOf(b)) and GoodHdr(b,pp+SizeOf(b)) then
            begin
              qq:=pp+SizeOf(b)+b.size;
              if qq=fpEnd then found:=Yes
              else if qq+SizeOf(b)<=fpEnd then
              begin
                Seek(src,qq); BlockRead(src,b2,SizeOf(b2),got);
                if (got=SizeOf(b2)) and GoodHdr(b2,qq+SizeOf(b2)) then found:=Yes;
              end;
            end;
            if not found then inc(pp);
          end;
          if not turnbad then begin turnbad:=Yes; inc(skipturns) end;
          if not found then
          begin
            inc(skipped,fpEnd-p0);
            Seek(src,fpEnd);
            Break;
          end;
          inc(skipped,pp-p0);
          Seek(src,pp+SizeOf(b));
        end;
        want:=b.size; fill:=0;
        if b.tag=E_TAG    then begin want:=long(NUM_PLANETS)*SizeOf(EPln); b.number:=NUM_PLANETS end else
        if b.tag=N_TAG    then begin want:=NUM_PLANETS; b.number:=NUM_PLANETS end else
        if b.tag=XY_TAG   then begin want:=long(NUM_PLANETS)*4; fill:=$FF; b.number:=NUM_PLANETS end else
        if b.tag=PEXP_TAG then begin want:=NUM_PLANETS; fill:=$FF; b.number:=NUM_PLANETS end else
        if b.tag=SEXP_TAG then begin want:=NUM_SHIPS; fill:=$FF; b.number:=NUM_SHIPS end else
        if b.tag=BQ_TAG   then begin want:=long(NUM_PLANETS+1)*2; b.number:=NUM_PLANETS+1 end;
        got:=0;
        if want>=b.size then
        begin
          fpEnd:=fpEnd;                 { nothing to skip }
          tb.size:=b.size; b.size:=want;
          BlockWrite(dst,b,SizeOf(b));
          CopyBytes(tb.size);
          PadBytes(want-tb.size,fill);
        end
        else begin                      { table was larger than now: cut }
          tb.size:=b.size; b.size:=want;
          BlockWrite(dst,b,SizeOf(b));
          CopyBytes(want);
          Seek(src,FilePos(src)+tb.size-want);
        end;
      end;
      if ok then
      begin
        CopyBytes(fpEnd-FilePos(src));  { odd bytes at the end of the turn, if any }
        tb.size:=FilePos(dst)-fpT-SizeOf(tb);
        Seek(dst,fpT+4); BlockWrite(dst,tb.size,4);
        Seek(dst,FileSize(dst));
      end;
    end;
    if IOResult<>0 then ok:=No;
    if ok and (skipped>0) then
      Writeln('  NOTE: ',skipped,' unreadable bytes in ',skipturns,' old turn(s) were left out.');
    FreeMem(buf,BufSize);
    Close(src); Close(dst);
    if IOResult<>0 then ;
    if not ok then
    begin                               { put the old file back }
      Erase(dst); if IOResult<>0 then ;
      Assign(src,bak); Rename(src,addir+dbname);
      Writeln('ERROR: VPA database is damaged, conversion not possible.');
      RunError(254);
    end;
    if FileExistsDos(addir+'VPA'+plstr+'.DB') then
    begin                               {4.0a5: the untouched VPAn.DB is the backup}
      Assign(src,bak); Erase(src); if IOResult<>0 then ;
      Writeln('  done. The old database VPA',plstr,'.DB stays unchanged.');
    end
    else Writeln('  done. The old database is kept as ',bak);
  end;

procedure ReadTurnList;
  var   id      : array [1..DBHeadLen] of char;
        tb      : TBlock;
        b       : DBlock;
        t       : tptr;
        fp      : long;
        p,pe    : long;         {4.1.80}
        f       : file;
  procedure AddTurn;
    begin
      CheckMem(SizeOf(TRec));
      New(t); t^.next:=nil;
      if TRoot=nil then
      begin
        t^.prev:=nil;
        TRoot:=t;
      end
      else begin
        TEnd^.next:=t;
        t^.prev:=TEnd;
      end;
      TEnd:=t;
      t^.fpos:=fp;
      t^.unk:=No;
      t^.IsPBP:=No;
      t^.data:=nil;
    end;
  begin
    fp:=0;
    Assign(f,addir+dbname);
    Reset(f,1);
    if IOResult<>0 then Writeln(' doesn''t exist yet.')
    else begin
      Writeln;
      BlockRead(f,id,DBHeadLen);
      if Copy(id,1,14)<>DBHeader then RunError(254);
      if byte(id[15])=6 then            {4.0: old format, convert once}
      begin
        Close(f);
        ConvertDatabase6;
        Assign(f,addir+dbname);
        Reset(f,1);
        BlockRead(f,id,DBHeadLen);
      end;
      if (byte(id[15])<>DBVersion) and (byte(id[15])<>7) then {4.1.0: 7 differs only in the base records, see B_TAG}
        begin Writeln('ERROR: Unknown version of VPA database'); Halt end;
      fp:=FilePos(f);
      while not Eof(f) do
      begin
        BlockRead(f,tb,SizeOf(tb));
        if (IOResult<>0) or
           (tb.tag<>T_TAG) or (tb.size<0) or (tb.number<=0) then RunError(254);
        if (today<>0) and ((tb.number>today) or ((tb.number=today) and
           (tb.stamp[1]<>#0) and (tb.stamp<>Stamp))) then Break;
        AddTurn;
        t^.turn:=tb.number;
        t^.score:=tb.score;
        {4.1.80: the build points are not always the first block of the turn (saved a second time:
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
        Seek(f,fp+SizeOf(tb)+tb.size);
        if IOResult<>0 then RunError(254);
        fp:=FilePos(f);
      end;
      CloseData(f);
    end;
    TTurn:=TEnd;        { set TTurn to the last turn in db }
    if (today<>0) and ((TEnd=nil) or (TEnd^.turn<>today)) then
    begin
      AddTurn;
      t^.turn:=today;
    end;
    if TEnd<>nil then today:=TEnd^.turn;
  end;

procedure NewTurnData (t:tptr);
  var   i       : int;
  begin
    if t^.data<>nil then Exit;
    New(t^.data);
    FillChar(t^.data^,SizeOf(TurnData),0);
    t^.data^.xyplan[1,1]:=-30000;       { XREF to LoadMap }
  end;

procedure DisposeTurnData (t:tptr);
  var   i       : int;
  begin
    if t^.data=nil then Exit;
    with t^.data^ do
    begin
      for i:=0 to NUM_SHIPS do          {Bug? This should't be on 500, Quapla}
      begin
        if (i>=1) and (i<=NUM_PLANETS) then
        begin
          if planet[i]<>nil then Dispose(planet[i]);
          if base[i]<>nil then Dispose(base[i]);
          if mines[i]<>nil then Dispose(mines[i]);
        end;
        if (i>=1) and (i<=NUM_SHIPS) then
          if ship[i]<>nil then Dispose(ship[i]);
        if (i>=1) and (i<=50) and (ion[i]<>nil) then Dispose(ion[i]);
        if (i>=1) and (i<=100) and (ufo[i]<>nil) then Dispose(ufo[i]);
        if (i>=0) and (i<=199) and (worm[i]<>nil) then Dispose(worm[i]);
      end;
      if mark<>nil then FreeMem(mark,nmark*SizeOf(MapMark));
      if mtext<>nil then FreeMem(mtext,mtsize);
      if shipexp<>nil then Dispose(shipexp);
      if planetexp<>nil then Dispose(planetexp);
    end;
    ClearRepairs(t);                    {4.1.71}
    Dispose(t^.data);
    t^.data:=nil;
  end;

function FreeDataMemory (size:long; critical:boolean) : boolean;
  var   t,t1,t2 : tptr;
        m       : long;
  begin
    m:=MaxAvail;
    t1:=TRoot;
    t2:=TEnd^.prev; if t2=nil then t2:=t1;
    while (m<size) and ((t1<>TTurn) or (t2<>TTurn)) do
    begin
      if Abs(t1^.turn-turn)>Abs(t2^.turn-turn) then
        begin t:=t1; t1:=t1^.next end
      else
        begin t:=t2; t2:=t2^.prev end;
      if t=nil then Break;
      DisposeTurnData(t);
      m:=MaxAvail;
    end;
    FreeDataMemory:=(m>=size);
    if critical and (m<size) then RunError(250);
  end;


function DBFileThere (const fn:string) : boolean;   {4.1.66}
  var f : file;
  begin
    if IOResult<>0 then ;
    Assign(f,fn);
    {$I-} Reset(f,1); {$I+}
    DBFileThere:=(IOResult=0);
    {$I-} Close(f); {$I+}
    if IOResult<>0 then ;
  end;

{ 4.1.66: the working files that belong to the history of the game }
function DBFileName (k:int) : string;
  begin
    case k of
      1 : DBFileName:='VPA64CHAT.TXT';
      2 : DBFileName:='VPA64CHAT.SNT';
      3 : DBFileName:='VPA64CHAT.SEE';
      4 : DBFileName:='VPA64SECT'+plstr+'.INI';
      5 : DBFileName:='VPA64DIP.INI';
      6 : DBFileName:='VPA64NOTE.INI';
      else DBFileName:='';
    end;
  end;

{ 4.1.66: a block of a turn in the database (FILE blocks: the one with this
  name); p is new memory of size bytes (the caller frees it with FreeMem) }
function DBGetBlock (t:tptr; tag:long; const name:string; var p:pointer; var size:long) : boolean;
  var f : file;
      tb : TBlock;
      b : DBlock;
      fend : long;
      nm : string;
      l : byte;
  begin
    DBGetBlock:=No; p:=nil; size:=0;
    if (t=nil) or (t^.fpos<=0) then Exit;
    if IOResult<>0 then ;
    Assign(f,addir+dbname);
    {$I-} Reset(f,1); {$I+}
    if IOResult<>0 then Exit;
    {$I-}
    if t^.fpos+SizeOf(tb)>FileSize(f) then begin Close(f); if IOResult<>0 then ; Exit end;   {4.1.67: turn not saved yet}
    Seek(f,t^.fpos);
    BlockRead(f,tb,SizeOf(tb));
    if (IOResult<>0) or (tb.tag<>T_TAG) or (tb.size<0) then begin Close(f); if IOResult<>0 then ; Exit end;
    fend:=t^.fpos+SizeOf(tb)+tb.size;
    if fend>FileSize(f) then fend:=FileSize(f);
    while FilePos(f)+SizeOf(b)<=fend do
    begin
      BlockRead(f,b,SizeOf(b));
      if (IOResult<>0) or (b.size<0) or (FilePos(f)+b.size>fend) then Break;
      if b.tag=tag then
      begin
        if tag=FL_TAG then
        begin
          BlockRead(f,l,1); nm[0]:=chr(l);
          if l>0 then BlockRead(f,nm[1],l);
          if UpperCase(nm)<>UpperCase(name) then begin Seek(f,FilePos(f)+b.size-1-l); Continue end;
          size:=b.size-1-l;
        end
        else size:=b.size;
        if size<0 then Break;
        if size>0 then begin GetMem(p,size); BlockRead(f,p^,size) end;
        DBGetBlock:=(IOResult=0);
        Break;
      end;
      Seek(f,FilePos(f)+b.size);
    end;
    Close(f);
    {$I+}
    if IOResult<>0 then ;
  end;

{ 4.1.66: given only the database (a friend, a new folder) - the working files
  come back from the last turn that has them }
procedure DBRestoreFiles;
  var k : int;
      t : tptr;
      p : pointer;
      size : long;
      g : file;
  begin
    for k:=1 to DBFileN do
    begin
      if DBFileThere(addir+DBFileName(k)) then Continue;
      t:=TEnd;
      while t<>nil do
      begin
        if DBGetBlock(t,FL_TAG,DBFileName(k),p,size) then
        begin
          Assign(g,addir+DBFileName(k));
          {$I-} Rewrite(g,1); {$I+}
          if IOResult=0 then
          begin
            if size>0 then BlockWrite(g,p^,size);
            Close(g);
            if IOResult<>0 then ;
            Writeln('Restored ',DBFileName(k),' from the database (turn ',t^.turn,')');
          end;
          if p<>nil then FreeMem(p,size);
          Break;
        end;
        t:=t^.prev;
      end;
    end;
  end;

function LoadTurnData (t:tptr) : boolean;
  var   i,k     : word; { word, not int }
        b       : DBlock;
        fp      : long;
        f       : file;
        isxyplan: boolean;
        rep     : RepairRec;            {4.1.71}
        ob      : OldBRec;              {4.1.74}
        hxpos,hxsize : long;            {4.1.74: block HULX of the turn}
        hxnum,es: long;
        hx      : array [0..MAX_RH-20] of int;   {4.1.75: MAX_RH = 255}
        bx      : array [1..1024] of byte;      {4.1.75: base record of another size}
        bs      : long;
  function BadNum (bad:boolean) : boolean;      {4.1.80: a wrong object number is a read error like the others}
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
      NoMem:=No;
      if not FreeDataMemory(m,Yes) then
      begin
        Close(f);
        NoMem:=Yes;
      end;
    end;
  begin
    LoadTurnData:=No;
    if (t=nil) or (t^.fpos=0) or (t^.data<>nil) then Exit;
    if not FreeDataMemory(SizeOf(TurnData),Yes) then Exit;
    Assign(f,addir+dbname);
    Reset(f,1);
    if IOResult<>0 then RunError(253);
    Seek(f,t^.fpos+SizeOf(TBlock));
    if IOResult<>0 then RunError(253);
    NewTurnData(t);
    hxpos:=0; hxnum:=0; hxsize:=0;     {4.1.74}
    with t^.data^ do
    begin
      repeat
        BlockRead(f,b,SizeOf(b));
        if IOResult<>0 then RunError(253);
        fp:=FilePos(f);
        if b.tag=PP_TAG then
        begin
          t^.IsPBP:=Yes;
          BlockRead(f,t^.PBP,SizeOf(PBPList));
        end     else
        if b.tag=P_TAG then
          for i:=1 to b.number do
          begin
            BlockRead(f,k,2);
            if BadNum((k<1) or (k>NUM_PLANETS)) or NoMem(SizeOf(PRec)) then Exit;   {4.1.80}
            if planet[k]=nil then New(planet[k]);
            BlockRead(f,planet[k]^,SizeOf(PRec));
          end   else
        if b.tag=B_TAG then
          for i:=1 to b.number do
          begin
            BlockRead(f,k,2);
            if BadNum((k<1) or (k>NUM_PLANETS)) or NoMem(SizeOf(BRec)) then Exit;   {4.1.80}
            if base[k]=nil then New(base[k]);
            if b.size div b.number-2=BRecordSize-2 then   {4.1.0: record of database version 7}
            begin
              BlockRead(f,BaseDatBuf,BRecordSize-2);
              BaseFromDat(BaseDatBuf,base[k]^);
            end
            else if b.size div b.number-2=OldBRecSize then   {4.1.74: the layout of the file (20 hull places)}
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
            end;
          end   else
        if b.tag=S_TAG then
          for i:=1 to b.number do
          begin
            BlockRead(f,k,2);
            if BadNum((k<1) or (k>NUM_SHIPS)) or NoMem(SizeOf(SRec)) then Exit;   {4.1.80}
            if ship[k]=nil then New(ship[k]);
            BlockRead(f,ship[k]^,SizeOf(SRec) - 2);
            ship[k]^.ship_id := k;
          end   else
        if b.tag=M_TAG then
          for i:=1 to b.number do
          begin
            BlockRead(f,k,2);
            if BadNum((k<1) or (k>NUM_MINES)) or NoMem(SizeOf(MRec)) then Exit;   {4.1.80}
            if mines[k]=nil then New(mines[k]);
            BlockRead(f,mines[k]^,SizeOf(MRec));
          end   else
        if b.tag=I_TAG then
          for i:=1 to b.number do
          begin
            BlockRead(f,k,2);
            if BadNum((k<1) or (k>50)) or NoMem(SizeOf(IRec)) then Exit;   {4.1.80}
            if ion[k]=nil then New(ion[k]);
            BlockRead(f,ion[k]^,SizeOf(IRec));
            CheckIonTrail(ion[k]^);             {4.1.80}
          end   else
        if b.tag=U_TAG then
          for i:=1 to b.number do
          begin
            BlockRead(f,k,2);
            if BadNum((k<1) or (k>100)) or NoMem(SizeOf(URec)) then Exit;   {4.1.80}
            if ufo[k]=nil then New(ufo[k]);
            BlockRead(f,ufo[k]^,SizeOf(URec));
          end   else
        if b.tag=W_TAG then
          for i:=1 to b.number do
          begin
            BlockRead(f,k,2);
            if BadNum((k<0) or (k>199)) or NoMem(SizeOf(WRec)) then Exit;   {4.1.80}
            if worm[k]=nil then New(worm[k]);
            BlockRead(f,worm[k]^,SizeOf(WRec));
          end   else
        if b.tag=E_TAG then begin BlockRead(f,eplan,MinL(b.size,SizeOf(eplan))); Seek(f,fp+b.size) end else
        if b.tag=N_TAG then begin BlockRead(f,newplan,MinL(b.size,SizeOf(newplan))); Seek(f,fp+b.size) end else
        if b.tag=XY_TAG then begin BlockRead(f,xyplan,MinL(b.size,SizeOf(xyplan))); Seek(f,fp+b.size) end else
        if b.tag=A_TAG then
        begin
          if mark<>nil then FreeMem(mark,nmark*SizeOf(MapMark));
          if mtext<>nil then FreeMem(mtext,mtsize);
          if NoMem(b.size+16) then Exit;
          nmark:=b.number;
          k:=nmark*SizeOf(MapMark);
          if nmark>0 then
          begin
            GetMem(mark,k);
            BlockRead(f,mark^,k);
          end;
          mtsize:=b.size-k;
          if mtsize>0 then
          begin
            GetMem(mtext,mtsize);
            BlockRead(f,mtext^,mtsize);
          end;
        end     else
        if b.tag=IM_TAG then
        begin
          ipos:=fp-2;
          inum:=b.number;
          Seek(f,fp+b.size);
        end     else
        if b.tag=OM_TAG then
        begin
          opos:=fp-2;
          onum:=b.number;
          Seek(f,fp+b.size);
        end     else
        if b.tag=V_TAG then
        begin
          vpos:=fp-2;
          vnum:=b.number;
          Seek(f,fp+b.size);
        end     else
        if b.tag=MO_TAG then
        begin
          mopos:=fp;
          Seek(f,fp+b.size);
        end     else
        if b.tag=PW_TAG then
        begin
          if t^.turn=today then PWpos:=fp;
          Seek(f,fp+b.size);
        end     else
        if b.tag=VE_TAG then
        begin
          TurnVer:=b.number;
          {Seek(f,fp+b.size);}  { size = 0 }
        end     else
        if b.tag=PH_TAG then
        begin
          if t^.turn=today then
          begin
            PHOST:=Yes;
            PHOSTver[0]:=char(b.size);
            BlockRead(f,PHOSTver[1],b.size);
          end
          else Seek(f,fp+b.size);
        end     else
        if b.tag=PEXP_TAG then
        begin
          NewPlanetExpData(t);
          i := Min(b.size, NUM_PLANETS);
          BlockRead(f,planetexp^,i);
          Seek(f,fp+b.size);
        end else
        if b.tag=SEXP_TAG then
        begin
          NewShipExpData(t);
          i := Min(b.size, NUM_SHIPS);
          BlockRead(f,shipexp^,i);
          Seek(f,fp+b.size);
        end else
        if b.tag=BQ_TAG then
        begin
          NewBuildQData(t);
          i := MinL(b.size, SizeOf(BuildQ^)); {4.0: was NUM_PLANETS+1 bytes, i.e. only half of the table}
          BlockRead(f,BuildQ^,i);
          Seek(f,fp+b.size);
        end else
        if b.tag=RP_TAG then            {4.1.71: repair reports (also from VPA-Linux databases)}
        begin
          ClearRepairs(t);
          k:=b.number;
          if long(k)*SizeOf(RepairRec)>b.size then k:=b.size div SizeOf(RepairRec);
          for i:=1 to k do
          begin
            BlockRead(f,rep,SizeOf(RepairRec));
            AddRepair(t,rep);
          end;
          Seek(f,fp+b.size);
        end else
        if b.tag=HX_TAG then            {4.1.74: read after all blocks, the bases must be there}
        begin
          hxpos:=fp; hxnum:=b.number; hxsize:=b.size;
          Seek(f,fp+b.size);
        end else
        if b.tag<>T_TAG then
        begin
          t^.unk:=Yes;
          Seek(f,fp+b.size);
        end;
        if IOResult<>0 then RunError(253);
      until Eof(f) or (b.tag=T_TAG);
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
      if (t<>TEnd) and (xyplan[1,1]=-30000) then        { XREF to LoadMap }
        Move(TEnd^.data^.xyplan,xyplan,SizeOf(xyplan));
    end;
    Close(f);
    LoadTurnData:=Yes;
  end;

procedure SetSPlan;
  var   i       : int;
  begin
    FillChar(splan,SizeOf(splan),0);
    chuns:=No;
    for i:=1 to NUM_SHIPS do
      if TTurn^.data^.ship[i]<>nil then
      with TTurn^.data^.ship[i]^ do
      begin
        splan[i]:=PSearchXY(x,y);
        if (not chuns) and (turn=TTurn^.turn)
         and (IsShipFunc3(TTurn^.data^.ship[i]^,SPC_Chunneling,SPC_ChunnelSelf,SPC_ChunnelOthers))
          then chuns:=Yes;
      end;
  end;

procedure SetTurn (t:int);
  begin
    TTurn:=TSearch(t);
    if TTurn=nil then Exit;
    turn:=t;
    if TTurn^.data=nil then LoadTurnData(TTurn);
    TPrev:=TSearch(t-1);
    if (TPrev<>nil) and (TPrev^.data=nil) then TPrev:=nil;
    SetSPlan;
  end;

function CreateMark (var m:MapMark) : int;
  var   i       : int;
        s       : word;
        p       : pointer;
  begin
    CreateMark:=0;
    with TEnd^.data^ do
    begin
        i:=1;
        while (i<=nmark) and (mark^[i].mtype<>mrkNone) do inc(i);
        if i>nmark then
        begin
          if (i>2047) or (i>65520 div SizeOf(MapMark)) then Exit;
          s:=i*SizeOf(MapMark);
          if not FreeDataMemory(s,No) then Exit;
          GetMem(p,s);
          if nmark>0 then
          begin
            dec(s,SizeOf(MapMark));
            Move(mark^,p^,s);
            FreeMem(mark,s);
          end;
          mark:=p;
          inc(nmark);
        end;
        mark^[i]:=m;
    end;
    CreateMark:=i;
  end;

procedure EraseMark (k:int);
  var   s       : string[1];
  begin
    with TEnd^.data^.mark^[k] do
    begin
      if mtype=mrkNone then Exit;
      if not (mtype in [mrkRCircle..mrkDLine]) and (text<>0) then
      begin
        s[0]:=#0;
        SetMarkText(k,s);
      end;
      mtype:=mrkNone;
    end;
  end;

procedure SetMarkText (k:int; var s:string);
  var   p       : word;
        i,mts   : int;
        ls      : byte absolute s;
        m       : ^ByteArr;
  begin
    with TEnd^.data^ do
    begin
      if (k>nmark) or (mark^[k].mtype in [mrkNone,mrkRCircle..mrkDLine]) then Exit;
      mts:=0;
      for i:=1 to nmark do
        if (i<>k) and (not (mark^[i].mtype in [mrkNone,mrkRCircle..mrkDLine])) and (mark^[i].text<>0) then
          inc(mts,mtext^[mark^[i].text]+1);
      inc(mts,IIF(ls=0,0,word(ls)+1));
      if MaxAvail<mts then Exit;
      GetMem(m,mts);
      p:=1;
      for i:=1 to nmark do
        if (i<>k) and (not (mark^[i].mtype in [mrkNone,mrkRCircle..mrkDLine])) and (mark^[i].text<>0) then
        begin
          Move(mtext^[mark^[i].text],m^[p],mtext^[mark^[i].text]+1);
          mark^[i].text:=p;
          inc(p,m^[p]+1);
        end;
      if ls=0 then mark^[k].text:=0
      else begin
        Move(s,m^[p],ls+1);
        mark^[k].text:=p;
      end;
      FreeMem(mtext,mtsize);
      mtext:=pointer(m);
      mtsize:=mts;
    end;
  end;

function GetMarkText (k:int) : str20;
  var   s       : str20;
        ls      : byte absolute s;
        p       : word;
  begin
    s:='';
    with TTurn^.data^ do
    if (k<=nmark) and not (mark^[k].mtype in [mrkNone,mrkRCircle..mrkDLine]) then
    begin
      p:=mark^[k].text;
      if p>0 then
      begin
        Move(mtext^[p],s,Min(mtext^[p]+1,20));
        if ls>20 then ls:=20;
      end;
    end;
    GetMarkText:=s;
  end;

function PlanetIncome (p:pptr; id:int; accurate:boolean) : long;
  var   l       : long;
        c       : long;
        nt      : int;
  begin
    l:=-1;
    if p<>nil then
    with p^ do
      if (colonists>0) and (Ctax<>-1) and
         (Nrace<>-1) and (natives<>-1) and (Ntax<>-1) and (Ngovt<>-1) then
        if colonists<>0 then
        begin
          l:=0;
          nt:=Ntax;
          if (not PHost) and (nt > TaxNBound[owner]) then nt:=TaxNBound[owner];
          if Nrace<>5 then l:=Round(natives*nt*Ngovt/5000);
          if colonists<l then l:=colonists;
          if Nrace=6 then l:=l*2;
          if (PHost) then begin
            if (Nstat+NHappyChange(id,accurate)<30) then l:=0; {No tax cash when happy < 30}
            if (Cstat+CHappyChange(id,accurate)<30) then c:=0 {No tax cash when happy < 30}
                                           else c:=colonists;
          end else begin
            if (Nstat+NHappyChange(id,accurate)<31) then l:=0; {No tax cash when happy < 31}
            if (Cstat+CHappyChange(id,accurate)<31) then c:=0 {No tax cash when happy < 31}
                                           else c:=colonists;
          end;
          if PHOSTver[1]>char(50) then { char(50) = '2' }
            l:=l*TaxNRate[owner] div 100+          { Phost 3 }
               Round(c*Ctax/1000)*TaxCRate[owner] div 100
          else
            l:=l*TaxRate[owner] div 100+      { Thost + Phost 2}
               Round(c*Ctax/1000)*TaxRate[owner] div 100;
          if l>PlCfg(pMaxIncome,MaxIncome,owner) then l:=PlCfg(pMaxIncome,MaxIncome,owner);   {4.1.73: per player}
		  if ADDON.NUNS then inc(l,factories);
        end;		
    PlanetIncome:=l;
  end;

function MiningRate (p:pptr; NTDMc:long; NTDMm:int; plimited:boolptr) : int;
  var   l      : int;
        add    : int;
  begin
    l:=0;
    if plimited<>nil then plimited^:=False;           {4.1.84}
    if p<>nil then
     with p^ do
      if (owner>0) and (owner<=11) and (Nrace<>-1) and (mines<>-1) and (NTDMc<>0) then begin
        if PHost then begin
          if (PHOSTver >= '4.1') OR ((PHOSTver < '4') AND (PHOSTver >= '3.5')) then add := 50
                                                                               else add := 0;
          l:=((((long(NTDMm)*MinRate[owner]+add) div 100)*IIF(Nrace=3,2,1) )*mines+add) div 100
          end else if Addon.NU then
            begin
            l:=Round(long(NTDMm)*mines/100* MinRate[owner]/100*IIF(Nrace=3,2,1)); {different calc NU}
            if NuDebrisN>0 then           {4.1.1: a mining station doubles the rate}
            begin
              add:=PlanetIdOf(p);
              if NuPlanetoid(add) then if TTurn^.data^.base[add]<>nil then
                l:=Round(long(NTDMm)*mines/100* MinRate[owner]/100*IIF(Nrace=3,2,1)*2);
            end;
          end
          else
            l:=Round(Round(long(NTDMm)*mines/100) * MinRate[owner]/100) * IIF(Nrace=3,2,1);
        if plimited<>nil then plimited^ := (l > NTDMc);
        if l > NTDMc then l := NTDMc;
      end;
    MiningRate:=l;
  end;

function MaxPlanetStruct (p:pptr; limit:int) : int;
  begin
    MaxPlanetStruct:=0;
    with p^ do
    if colonists>0 then
      if colonists<=limit then MaxPlanetStruct:=colonists
                          else if (Addon.NU) then 
							MaxPlanetStruct:=Trunc(Sqrt(colonists-limit))+limit  {NU does math.floor not math.round! Quapla}
							else MaxPlanetStruct:=Round(Sqrt(colonists-limit))+limit;
  end;

function HissHChange (id:int) : int;
begin
  HissHChange:=Min(GetShipsOverPlanet(id,2),MaxShipsHissing)*HissEffect;
end;
  
function GetShipsOverPlanet (id, myrace:int) : int;
{Parameter: id:     Ships over that Planet next turn
                        Ship ID [1]
                        Turn [2]
            MyRace: 2:  Mission Hisss [3]
                    4:  Mission Pillage [4]
                    10: Mission RGA [5]
                    50: Heat 50 [6]
                    0:  Cool 0 [7]
                    100:Heat 100 [8]
            uses record: GSOP[x]}
  var   k,x,y: int;
        h       : SRec;
  begin		
    GetShipsOverPlanet:=0;
		if (GSOP[1]<>id) or (GSOP[2]<>turn) then begin
			x:=TTurn^.data^.xyplan[id,1];
			y:=TTurn^.data^.xyplan[id,2];
			GSOP[1] := id; GSOP[2] := turn;
			for k:=3 to 8 do GSOP[k]:=0;
			for k:=1 to NUM_SHIPS do
			begin
				if (TTurn^.data^.ship[k]<>NIL) then begin 
          h:=TTurn^.data^.ship[k]^;
          if (h.when=turn) then begin
            if (h.x=x) and (h.y=y) and (h.weapons>0) and (h.fuel>0) then begin {Missions before move! QUAPLA!!}
  {Hiss}			if (h.mission in [9, ExtMissionsStartAt+11]) and (Race[RealShipOwner(k)]=2)
                      then begin inc(GSOP[3]); continue; end;
  {HEAT 50}   if IsShipFunc(h,hfHeat50) then begin inc(GSOP[6]); continue; end;
  {COOL 50}   if IsShipFunc(h,hfCool50) then begin inc(GSOP[7]); continue; end;
  {HEAT 100}  if IsShipFunc(h,hfHeat100) then begin inc(GSOP[8]); continue; end;
            end; 
            if (showF) then begin	                                        {Mission after Move, only if ShowF}
              if (UnderTow(k)>0) then h:=TTurn^.data^.ship[UnderTow(k)]^; {being towed}
              if (h.hull<>-1) and (h.mission<>-1) and (h.fuel<>-1) and     {4.1.71: VPA-Linux 05e8fb9 -}
                 (h.mass<>-1) and (h.warp<>-1) and (h.El<>-1) then         {  Engines[-1]/Hulls[-1] otherwise}
                CalcMove(h,StdTowPtr(h),No);
            end;
            if (h.x=x) and (h.y=y) and (h.weapons>0) and (h.fuel>0) then begin {after move}
  {Pill}		  if (h.mission in [9, ExtMissionsStartAt+11]) and (Race[RealShipOwner(k)]=4)
                      then inc(GSOP[4]);
  {RGA}	  		if (h.mission in [9, ExtMissionsStartAt+11]) and (Race[RealShipOwner(k)]=10)
                      then inc(GSOP[5]);
            end; 
          end;        
        end; 
      end;
		end;			{Same Parameters, end Calculation}
		case myrace of
			2		:	GetShipsOverPlanet:=GSOP[3];
			4		:	GetShipsOverPlanet:=GSOP[4];
			10	: GetShipsOverPlanet:=GSOP[5];
			50	: GetShipsOverPlanet:=GSOP[6];
			0		: GetShipsOverPlanet:=GSOP[7];
			100	: GetShipsOverPlanet:=GSOP[8];
		end;
	end;


function CHappyChange ( id:int; accurate:boolean) : int;
  var   i       : int;
        p       : pptr;
        tempCtax: int;
  begin
    i:=0;
    p:=TTurn^.data^.planet[id];
    if p<>nil then
    with p^ do
    begin
      tempCtax := Ctax;
      if (Cstat < 30) then tempCtax:=0; {No taxation below happy=30 }
      if (colonists>0) and (owner<>-1) and (tempCtax<>-1) and
         (climate<>-1) and (mines<>-1) and (factories<>-1) then begin
            i:=Min(HissHChange(id),Max(100-Cstat,0));						
            if GetShipsOverPlanet(id,4) > 0 then i:=i-10; {Pillage}
            if GetShipsOverPlanet(id,10) > 0 then i:=i-60; {RGA}
            i:=i+trunc( 1000-Sqrt(colonists)-tempCtax*80
                      -Abs(climate-IIF(Race[owner]=7,0,50))*3
                      -(mines+factories) div 3 ) div 100;
          end;
    end;
    CHappyChange:=i;
  end;

function NHappyChange (id:int; accurate:boolean) : int;
  var   i       : int;
        p       : pptr;
        tempNtax: int;
  begin
		i:=0;
    p:=TTurn^.data^.planet[id];
    if p<>nil then
    with p^ do
    begin
      tempNtax := Ntax;
      if (Nstat < 30) then tempNtax:=0; {No taxation below happy=30 }
      if (Nrace>0) and (natives>0) and (Ntax<>-1) and (Ngovt<>-1) and
         (mines<>-1) and (factories<>-1) then begin
            i:=Min(HissHChange(id),Max(100-Nstat,0)); {Hisss Quapla}
            if GetShipsOverPlanet(id,4) > 0 then i:=i-10; 
						{Pillage+RGA no move with accurate=false}
            if GetShipsOverPlanet(id,10) > 0 then i:=i+Min(30,Max(100-(Nstat+i),0)); {RGA}         
            i:=i+trunc( (500-Sqrt(natives)-tempNtax*85
                     -(mines+factories) div 2+Ngovt*50 )/100)
                     +IIF(Nrace=4,10,0); (*Dacian*)
            if Addon.NU and (NuStN>0) then          {4.1.9: nebula bonus}
              with TTurn^.data^ do
                if (id>=1) and (id<=NUM_PLANETS) and (xyplan[id,1]>=0) then
                  if NuNebulaIntensity(xyplan[id,1],xyplan[id,2])>0 then
                    if NuNebulaVisibility(NuNebulaIntensity(xyplan[id,1],xyplan[id,2]))<50 then Inc(i,5);
        (*
        i:=Round( 500-Sqrt(natives)-tempNtax*85
                     -(mines+factories) div 2+Ngovt*50 ) div 100
                     +IIF(Nrace=4,10,0)
                     +Min(HissHChange(id,TRUE),Max(100-Nstat,0));
                     *)
      end;
    end;
    NHappyChange:=i;
  end;


  procedure CalcMaxPop(plan:pptr;var colo,ming,maxc,grow,maxnat,grownat,GAmin,GAmax, GA,GARem:long);
  var newnat,Amin,Amax,amorph,assim,supp,ar,dr,af,df:long;
      nudie,nueat : long; nudisk : boolean;   {4.1.80}
      tax,dp,temp,r,i:integer;
  begin
    with plan^ do begin
      temp:=100-climate; {should be predicted}
      if (colonists=0) or (owner<1) or (owner>NUM_RACES) then r:=race[player] else r:=race[owner];   {4.1.71: VPA-Linux ec0461f}
      if (r=0) then r:=race[player];
      grow:=0; supp:=0;
      colo := colonists; 
      
      {Add-On Unity -> Planet-Code DA? -> 100*? Borg Clans will be disassempled into 50% Supplys Quapla}
      assim:=0;
      if Addon.Unity and (r=6) and (fcode[1]='D')AND(fcode[2]='A')AND
               (fcode[3] in ['1','2','3','4','5','6','7','8','9' ]) then begin
        assim:=-(ord(fcode[3])-ord('0'))*100;          {Quick hack -> DA5 -> assim := -500}
        if -assim > colo then assim := -colo; {all Clans disassembled}
      end;
      
      {Pillage/RGA Colonists}
      if (GetShipsOverPlanet(PlanetID(plan), 4)>0) then begin 
        colo := colo - Trunc((colo * 0.2)+20.9);
        newnat := natives - Trunc((colo * 0.2)+120.9);
        end else newnat := natives;
      if (GetShipsOverPlanet(PlanetID(plan), 10)>0) then colo := trunc (colo * 0.8);

      
      {Maximum population: maxc}
      if (not ClimateLimitsPopulation) then maxc:=250000
      else if ((r=7) and CrystalsLikeDesert) then begin
        if (PHost and CrystalSinTemp) then
          if (temp<15) then maxc:=Trunc(3+MaxColTempSlope*temp/100)
          else maxc:=Trunc(100000*sin(temp*3.14159/200))
        else maxc:=1000*LongInt(temp);
      end else if ((r=10) and (temp<20)) then maxc:=90000
      else if (temp<15) then
        if PHost then maxc:=Trunc(3+temp*MaxColTempSlope/100)
        else maxc:=Trunc((299.9+200*temp)/ClimateDeathRate)
      else if (temp>84) then
        if PHost then maxc:=Trunc(1+(100-temp)*MaxColTempSlope/100)
        else maxc:=Trunc((20099.9-200*temp)/ClimateDeathRate)
      else
        if PHost then maxc:=Round(sin(temp*3.14159/100)*100000)
        else maxc:=Round(sin((100-temp)*3.14/100)*100000);
      if (maxc=0) then maxc:=1;
      if ((maxc<60) and (r in [4,9,10,11]) and (temp>80)) then maxc:=60; {Donovan says Temp>80, was 84)
{!}   if (maxc<100/ClimateDeathRate-1) then maxc:=Trunc(99/ClimateDeathRate-1);
       {TODO: check above formula}
      nudisk:=NuPlanetoid(PlanetID(plan));             {4.1.80: debris disk: 0 clans, 500 with a mining station}
      if nudisk then maxc:=NuPlanetoidMaxFor(PlanetID(plan),r);

        {Make Supplies on planet}
        if (Addon.Unity) then supp := Unity_Disassemble(plan); {Adds DA? Supps Quapla}
{!}     if (factories>0) then supp:=supp+factories;  {should be predicted - decay?}
        if ((Nrace=2) and (natives>0)) then
         supp:=supp+minL(colo,natives DIV 100);
        if (PHost) then supp:=Trunc(supp*ProductionRate[r]/100);

      {Supplies production before assimilation, before growth, after decay}
      if (OverpopulationEatsSupplies) and (colo>maxc) and not Addon.NU then begin   {4.1.80: planets.nu below}
        supp:=(supp+supplies)-1-trunc((colo-maxc)/40); {-trunc((colo-maxc)/40) added by quapla}
        maxc:=maxc+Round((supp div 40){*(100/ClimateDeathRate)}); {omitted by quapla}
      end;

      {Minimum population to get at least 1 clan growth, considering amorphous}
      amorph:=0;
      if ((Nrace=5) and (Natives>0)) then begin
         if (PHost) then begin
           if ((owner>0) or (Nstat<>-1)) then
             case Nstat+NHappyChange(PlanetID(plan),TRUE) of
               70..200:amorph:=5;
               50..69:amorph:=20;
               else amorph:=40;
             end
           else amorph:=5;
        end else
          amorph:=Max(5,95-(Nstat+NHappyChange(PlanetID(plan),TRUE)));
      end;
      
      if ((r=7) and CrystalsLikeDesert and (temp>0)) then
        if ((Nrace=5) and (Natives>0)) then begin
          ming:=ceil(11000/temp);
          Amin:=Max(NHappyChange(PlanetID(plan),TRUE),0);  {only helper variable}
          if (Amin=0) then ming:=ceil(2000*(amorph+0.5)/temp)
          else if (PHost) then begin
            Amax:=Max((69-Nstat) div (Amin),0);
            for i:=1 to Amax DO
             ming:=round(2000*(ming+IIF(Nstat+i*Amin<50,40,20))/(2000+temp));
          end else begin
            Amax:=Max((89-Nstat) div (Amin),0);
            for i:=1 to Amax DO
             ming:=round(2000*(ming+95-(Nstat+i*Amin))/(2000+temp));
          end;
        end else ming:=ceil(1000/temp)
      else if ((temp<15) or (temp>84)) then ming:=0
      else if ((Nrace=5) and (Natives>0)) then begin
        ming:=ceil(110/sin(3.14*(100-temp)/100));
          Amin:=Max(NHappyChange(PlanetID(plan),TRUE),0);  {only helper variable}
        if (Amin=0) then ming:=ceil(20*(amorph+0.5)/sin(3.14*(100-temp)/100))
        else if (PHost) then begin
          Amax:=Max((69-Nstat) div (Amin),0);
          for i:=1 to Amax DO
           ming:=round(20*(ming+IIF(Nstat+i*Amin<50,40,20))/(20+sin(3.14*(100-temp)/100)));
        end else begin
          Amax:=Max((89-Nstat) div (Amin),0);
          for i:=1 to Amax DO
           ming:=round(20*(ming+95-(Nstat+i*Amin))/(20+sin(3.14*(100-temp)/100)));
        end;
      end else ming:=ceil(10/sin(3.14*(100-temp)/100));
      if nudisk then ming:=-1;                         {4.1.80: never any growth there}
      
      {population growth through borg assimilation (only if not Amorphous=5)} 
      if ((r=6) and (Nrace>0) and (Nrace<>5) and (Natives>0)) then begin
        assim:=MinL(round((colo+assim)*AssimilationRate/100),Natives)+assim; 
        ming:=MaxL(ming-Natives,1);
      end;
      if (colo+assim=0) then colo := -3 else colo:=colo+assim;
      {To identify full assimilation later in WriteMaxPop}
      
      if ((colonists>0) and (owner<>0) and (owner<>player)) then begin 
      {original colononist, since no more DP can be built because of assimilation}
        {Enemy planet, calculate Ground Attack Amin and Amax}
        if (colonists>50) then dp:=50+trunc(sqrt(colonists-50))
        else if (colonists>0) then dp:=colonists
        else dp:=0;
        df:=long(GroundDefenseFactor[owner]);
        af:=long(GroundKillFactor[player]);
        GAmin:=long(Ceil(colo*(df/af)));
        GAmax:=long(Ceil(colo*df*((1+dp/20.0)/af)));     {Quapla Formula changed}
        ar := long(iColo*af); {??}
        dr := long(trunc (colo * df*((1+iDefense/20.0))));
        if (ar>dr) then GARem := long(TRound((ar-dr)/af))
                   else GARem := long(TRound((ar-dr)/df));
        GA := long(Ceil(colo*df*((1+iDefense/20.0)/af)));
      end else begin {Ground Attack Calculation}
				if (iRace>0) then begin						{=0 shows nothing but Key}
					if (colonists>50) then dp:=50+trunc(sqrt(colonists-50))
					else if (colonists>0) then dp:=colonists
					else dp:=0;
					df:=long(GroundDefenseFactor[player]);
					af:=long(GroundKillFactor[iRace]);
					GAmin:=long(Ceil(colo*df*((1+defense/20.0)/af)));
					GAmax:=long(Ceil(colo*df*((1+dp/20.0)/af)));
				end;
				
        if nudisk or (Addon.NU and (colo>maxc)) then begin   {4.1.80: planets.nu: no growth, overpopulation}
          NuOverpop(colo,maxc,supp+MaxL(supplies,0),nudie,nueat);
          grow:=assim-nudie-amorph;
          if nudisk and (colonists<=0) then begin grow:=0; colo:=-1 end;
        end else if (colo<ming) then begin
          grow:=0;
        end else if (colo<maxc) then begin
          if (ctax>=0) then tax:=ctax else tax:=0;
          {grow:assimilation, add growth, minus amorph, limited by maxc}
          if (Cstat+CHappyChange(PlanetID(plan),TRUE)>69) then begin
            if ((r=7) and CrystalsLikeDesert) then
              if (PHost) then
                if (CrystalSinTemp and (temp>=15)) then grow:=round(
                   sin(temp*3.14159/200)*colo*RaceGrowthRate[player]/(2000*(1+tax/5)))
                else grow:=round(temp*colo*RaceGrowthRate[player]/(200000*(1+tax/5)))
              else grow:=round(colo*temp/(400*(tax+5)))      {No PHOST but r=7}
            else if ((temp>=15) and (temp<=84)) then begin        {No r=7 and grow-temp}
              if (PHost) then grow:=assim+round(SIN(temp*3.14159/100)
                              *colo*RaceGrowthRate[player]/((1+tax/5)*2000))
              else                                                {No PHOST, no R=7, grow-temp}
                grow:=assim+round(sin(3.14*(100-temp)/100)*colo/(4*(5+tax)));
                
              if (colo+grow>maxc) then grow:=maxc-colo; {no R=7, grow-temp}
            end else grow:=assim;                                 {no R=7, no grow temp -> just assimimilation}
          end else grow:=assim;                                   {no grow because unhappy, just assimilation}
            
          grow:=grow-amorph;
        end else if (colo=maxc) then begin
          grow:=assim-amorph;
        end else begin
          {population exceeds maxc, overpop die}
          if (ClimateLimitsPopulation) then
             if (PHost) then
               if (colo>250000) then
                 grow:=maxc-colo
               else begin
                 grow:=-Ceil(colo*ClimateDeathRate/100);
                 if (colo-grow<maxc) then grow:=maxc-colo;
               end
             else if ((r=7) and CrystalsLikeDesert) then grow:=maxc-colo
             else if (temp<15) then
               grow:=assim+(temp+1)*2-Trunc(colo*ClimateDeathRate/100)+(supp div 40)
             else if (temp>84) then
               grow:=assim+(100-temp)*2-Trunc(colo*ClimateDeathRate/100)+(supp div 40)
             else grow:=maxc-colo;
          grow:=grow-amorph;
        end;
        if not (nudisk and (colonists<=0)) then       {4.1.80}
        grow := grow  - (colonists-colo);
        if colo < 0 then colo := -1;
      end;
      
      {max and growth for natives}
      if ((Nrace>0) and (newnat>0)) then begin
        if (Ntax>=0) then tax:=Ntax else tax:=0;
        grownat:=0;
        if (Nrace=9) and (not PHost or (PHost and CrystalsLikeDesert)) then begin
          maxnat:=1000*LongInt(temp);
          if (PHost) then begin
            grownat:=trunc((newnat-assim)/2500*temp/(1+tax/5));
          end else if (newnat-assim<maxnat) then grownat:=round(temp/500*(newnat-assim)/(tax+5))
        end else if (PHost) then begin
          maxnat:=trunc(sin(temp*3.1415927/100)*156000+0.01);
{         if (temp=50) then maxnat:=156000;}
          grownat:=trunc(sin(temp*3.14159/100)*(newnat-assim)/(25*(1+tax/5)));
        end else begin
          maxnat:=trunc(sin(3.14*(100-temp)/100)*150000);
          if (newnat-assim<maxnat) then
            grownat:=round(sin(3.14*(100-temp)/100)*(newnat-assim)/(5*(tax+5)));
        end;
        if (Nstat+NHappyChange(PlanetID(plan),TRUE)<70) then grownat:=0;
        if (PHost) then begin
          if (newnat>maxnat) then
            grownat:=-minL(newnat-maxnat,trunc((newnat*NativeClimateDeathRate)/100))
          else if (newnat+grownat>maxnat) then
            grownat:=maxnat-newnat;
        end else if (newnat-assim>66000) then
          grownat:=grownat div 2;
        grownat:=grownat-assim;
      end else maxnat:=-1;
      grownat := grownat + (newnat-natives);
    end;
  end;

function ClimateType (t:int) : climate;
  var   c       : climate;
  begin
    for c:=Arctic to Desert do
      if 100-t>=TScale[c] then ClimateType:=c;
  end;

function PlName (n:int; SayPlanet:boolean) : str20;
  var   s       : str20;
  begin
    if PlanetNames then s:=PlanName^[n]
    else begin
      s:=NStr0(n);
      if SayPlanet then s:='Planet '+s;
    end;
    StrF.Trim(s);    {4.1.81: not the function of SysUtils}
    PlName:=s;
  end;

function Location (x,y:int) : str20;
  var   k,xx,yy : int;
        gr2     : long;
        data    : tdptr;
  begin
    if MapWrap then WrapXY(x,y);
    LocationPlanet:=PSearchXY(x,y);
    LocationX:=x;
    LocationY:=y;
    if LocationPlanet<>0 then Location:=PlName(LocationPlanet,Yes)
    else begin
      if Gravity then
      begin
        if (TTurn=nil) or (TTurn^.data=nil) then data:=TEnd^.data
                                            else data:=TTurn^.data;
        with data^ do
        for k:=NUM_PLANETS downto 1 do
        begin
          xx:=xyplan[k,1];
          yy:=xyplan[k,2];
          gr2:=GravityRange*GravityRange;
          if (not NuPlanetoid(k)) and    {4.1.4}
             ((RoundWells and (Distance2(x,y,xx,yy)<=gr2)) or
             ((not RoundWells) and (Abs(x-xx)<=GravityRange) and (Abs(y-yy)<=GravityRange))) then
          begin
            LocationPlanet:=k;
            LocationX:=xx;
            LocationY:=yy;
            Break;
          end;
        end;
      end;
      if LocationPlanet<>0 then Location:='÷'+PlName(LocationPlanet,Yes)
                           else Location:='('+NStr0(x)+','+NStr0(y)+')';
    end;
  end;

function HullFit (n:byte; m1,m2:int) : boolean;
  begin
    HullFit:=(m1>=Hulls[n].mass) and (m2<=Hulls[n].maxMass);
  end;

function OwnShipDesign (owner,hull:byte) : boolean;
  var   i       : byte;
        myrace  : int;
  begin
    OwnShipDesign:=No;
    if TrueHullByRace then myrace:=Race[owner]
                      else myrace:=owner;
    for i:=1 to MAX_RH do                {4.1.74: was 20}
      if hull=RaceHull[myrace,i] then begin OwnShipDesign:=Yes; Break end;
  end;

function FuelCargoMass (h:sptr) : str20;
  var   i,j     : int;
        s,s1    : string[6];
  begin
    s:=''; s1:='';
    with h^ do
    if (hull<>-1) and (mass<>-1) then
    begin
      j:=mass-Hulls[hull].mass;
      Str(j,s);
      i:=Hulls[hull].launchers*tmm+Hulls[hull].weapons*wmm;
      if i>0 then
      begin
        if j<=i then s1:='0' else Str(j-i,s1);
        s1:=s1+'-';
      end;
    end;
    FuelCargoMass:=s1+s;
  end;

{This function returns pointer to ship beeing towed using std data
 The function is called when adjusting ship speeds in turn processing -
 in this case we don't want a fallback to TEnd since we may no longer
 tow the ship }
function StdTowPtrID(id: int): sptr;
var
        i       : int;
        h,h1    : sptr;
begin
    h  := TTurn^.data^.ship[id];
    h1 := nil;
    if (h <> nil) and (h^.mission=7) then
    begin
      i:=IIF(h^.mission=7,h^.tow_ship,0);
      if i>0 then h1 :=TTurn^.data^.ship[i];
    end;
    StdTowPtrID := h1;
end;

{This function returns pointer to ship beeing towed using std data}
function StdTowPtr(h: SRec): sptr;
var
        i       : int;
        h1      : sptr;
begin
    h1 := nil;
    if (h.mission=7) then
    begin
      i:=IIF(h.mission=7,h.tow_ship,0);

      if (TTurn <> nil) and (TTurn^.data <> nil) and (i>0)
      then h1 :=TTurn^.data^.ship[i];
    end;
    StdTowPtr := h1;
end;

{
  Compute distance, Tim-style.

  Tim's compiler disagrees with this one (and both differ from IEEE) when
  considering pythagoras terms. INT(SQR(3^2)) yields 2 with PDS BASIC.

  Instead of finding a formula which matches that behaviour, we just build
  a table of distances. Only distances <= 162 ly matter, for other
  distances it just matters that they're larger. Therefore we don't
  need to care about precision for large values, and our table has a
  bounded size.
}
FUNCTION TimDist(dx, dy : INTEGER): INTEGER;
VAR value, index, bit : INTEGER;
TYPE ArrayType = ARRAY[1..168, 0..20] OF BYTE;
CONST fuel_ptr : ^ArrayType = NIL;

  FUNCTION BitCount(a : INTEGER):INTEGER;
  BEGIN
    a := (a AND $55) + ((a AND $AA) SHR 1);
    a := (a AND $33) + ((a AND $CC) SHR 2);
    BitCount := (a AND $0F) + ((a AND $F0) SHR 4);
  END;

BEGIN
  IF dx < 0 THEN dx := -dx;
  IF dy < 0 THEN dy := -dy;
  IF dy = 0 THEN BEGIN
    IF dx = 0 THEN BEGIN
      TimDist := 0;
      Exit;
    END;
    dy := dx;
    dx := 0;
  END;

  { Imprecise mode. We do this if the value is out of range anyway, and
    if the distance table is not available. The latter can happen when
    PHost was not detected upon load, but user browses to a previous
    turn which did use PHost. }
  IF (dx >= 168) OR (dy >= 168) OR (distance_table = NIL) THEN BEGIN
    TimDist := Trunc(Sqrt(Distance2(0, 0, dx, dy)));
    Exit;
  END;

  value := dy-1;
  index := 0;
  WHILE dx >= 8 DO BEGIN
    Inc(value, BitCount(distance_table^[dy][index]));
    Inc(index);
    Dec(dx, 8);
  END;

  FOR bit := 0 TO dx DO
   IF distance_table^[dy][index] AND (1 SHL bit) <> 0 THEN
    Inc(value);
  TimDist := Value;
END;

FUNCTION CalcMassMove (var _sh:SPtr) : int;
var mkt : int;
begin
  with _sh^ do begin
  { fighter building: mission=9 or FC=lfm for race 9 and 11
  no mission needed for race 10, ship must have bays}
    if (Race[owner] in [9..11]) and (bays>0) and (fuel>0) then begin
      if ((mission=9) and (Race[owner] in [9,11])) or (fcode = 'lfm') or 
          (mission=ExtMissionsStartAt+12) then begin
        mkt := Min(T div 3,M div 2);
        mkt := Min(mkt,Sup div 5);
        if (mission=ExtMissionsStartAt+12) then mkt := Min(mkt,intr_ship);
      end;
    end;
    { 'mkt' and mission 20 }
    if ((fcode='mkt')or(mission=ExtMissionsStartAt) or 
        (mission=ExtMissionsStartAt+12)) and(launchers>0) then
    begin
      mkt := Min(T,D);
      mkt := Min(mkt,M);
      mkt := Min(mkt,credits div Torps[Tl].cost);
      if (mission=ExtMissionsStartAt+12) then mkt := Min(mkt,intr_ship);
    end;
  end;
  CalcMassMove := mkt;
END;

function NuExtraAlchemy (const fc:fcstr) : boolean;
  var c : string[3];
  begin
    c:=UpCase(fc);
    NuExtraAlchemy:=Addon.NU and ((c='NAD') or (c='NAT') or (c='NAM')) and NuSetOn('fcodesextraalchemy');
  end;

{4.1.78: planets.nu client getFuelEfficiencyMods + turnFuel: the movement fuel of one
  turn (already rounded down) times each percentage, one after the other, rounded up at
  the end; the cloak fuel is not part of it }
function NuFuelMods (owner,hull:int; f:long) : long;
  var v  : double;
      p  : int;
      md : boolean;
  begin
    NuFuelMods:=f;
    if not Addon.NU then Exit;
    v:=f; md:=No;
    if (owner=player) and NuAdvOn(88) then begin v:=v*70; v:=v/100; md:=Yes end;
    if NuHullOf(hull)=18 then
    begin
      p:=NuSetInt('supertransportfuelmod');
      if p>0 then begin v:=v*p; v:=v/100; md:=Yes end;
    end;
    if md then NuFuelMods:=Ceil(v);
  end;

PROCEDURE CalcMove (var sh:SRec; tow_sh:sptr; limit_fuel:boolean);
  VAR   _fuel,_mass,_pmass      : long;
        _mass_save              : long;
        _dist,_travel,i         : int;
        _hypfuel                : int;            {for Unity AHP-Jump - Quapla}
        _hypdist                : long;
        h1                      : sptr;
        _sdist                  : single;
        dist_squared            : long;
        dx,dy                   : int;
        gr0,rw0                 : boolean;
        _cloakm                 : long;   {4.1.76: planets.nu client model: cloak fuel still in the moving mass}
        
  { This function corrects ship mass prediction due to
    alchemy, rafinery, torpedo and fighter building,
    Borg Self repair and supplies repairing damage}
  { Mines laying should be here too }
  procedure CorrectShipMass( p :sptr; var _mass : long);
    var
      mkt,k : long;
      _damage : int;
    begin
      if Building.SimRun then Exit;     {4.1.50: the simulation's RunHost did all this before the move}
      with p^ do
      begin
      {Ship cannot Alchemy and Rafinery at once}
      {FIXME: in PHost 4, it can}
      if NuExtraAlchemy(fcode) and (IsShipFunc(p^,hfAlchemy)) then    {4.1.78: 6 supplies -> 1+1}
            _mass := _mass - (Sup div 6)*4
      else
      if Addon.NU and IsShipFunc(p^,hfAlchemy) then      {4.1.79: 9 supplies -> 3 minerals, NAL in any case}
      begin
        if UpCase(fcode)<>'NAL' then _mass := _mass - (Sup div 9)*6;
      end
      else
      if (IsShipFunc(p^,hfAlchemy)) and (fcode<>'NAL') then
            _mass := _mass - Sup + Sup div 3 + Sup mod 3;
      if (IsShipFunc(p^,hfRefinery)) and (fcode<>'NAL') and not (Addon.NU and (UpCase(fcode)='NAL')) then   {4.1.79}
            _mass := _mass - Min(Sup,Min(M+D+T,Hulls[hull].fuel-fuel)); { -2 + 1 }
      {Advanced Rafinery does not change ship mass}

      {minefield laying/sweep/scoop - all done in ShowMineSim}
      if (
           ((mission in [3,ExtMissionsStartAt+1,ExtMissionsStartAt+16]) OR
           ((Race[owner]=7)and(mission in [9,ExtMissionsStartAt+2,ExtMissionsStartAt+11,ExtMissionsStartAt+17]))) AND
           (launchers>0)and(fuel>0)and(TFnum>0) ) 
          OR
         (
           ((mission=2) and (p^.fcode='msc') or (mission=ExtMissionsStartAt+3)) AND
           (launchers>0) and (fuel>0) and (weapons>0)
          ) then begin
              k:=ShowMineSim(p^.ship_id);
              inc(_mass,k);
            end;

      {Borg self repair - fixed Quapla}
       _damage := damage;
       if (Race[owner]=6)and(mission=9)and(_damage>0)and(fuel>0) then
         _damage:=  _damage - Min(_damage,10);
      { fighter building: mission=9 or FC=lfm for race 9 and 11
        no mission needed for race 10
        ship must have bays}
      if (Race[owner] in [9..11]) and (bays>0) and (fuel>0) then begin
        if ((mission=9) and (Race[owner] in [9,11])) or (fcode = 'lfm') or 
            (mission=ExtMissionsStartAt+12) then begin
          _mass := _mass - CalcMassMove(p) * 9; { - 10 + 1 }
        end;
      end;
      { 'mkt' and mission 20 }
      if ((fcode='mkt')or(mission=ExtMissionsStartAt) or 
            (mission=ExtMissionsStartAt+12)) and(launchers>0) then
        begin
          _mass := _mass - CalcMassMove(p) * 2; { -3 +1 }
        end;
      {using supplies for ship repair }
      if (_damage>0)and(Sup>0) then
      begin
        mkt  := Min(_damage,Sup div 5);
        _mass := _mass - mkt *5;
      end;
      end;  {with p^}
    end;
	
  procedure CalcMoveTim;
    var tdist : long;
    begin
      tdist := TimDist(sh.wx, sh.wy);
      with sh do
      begin
        if tdist<=_travel then begin
          _fuel:=long(_fuel)*tdist*_mass div (long(_travel)*10000);
          if (_fuel>fuel) and (fuel>0) then
            _fuel:=Max(fuel,Ceil(Trunc(_sdist+0.44)*_fuel/_travel));
            { distance = ERnd(max_travel*fuel/fuelusage) transformed for fuel
              _sdist is used because Tim checks a rounded distance-moved
              (0.55 rounded down) against _travel to determin if wp is reached }
			{TODO NU: Math.floor(xv * Math.floor(mass / 10) * ((Math.floor(distance) / turndistance) / 10000)) + this.cloakFuel();}
        end else _fuel:=long(_fuel)*_mass div 10000;

        if limit_fuel and (_fuel>fuel) then
        begin
          if fuel>0 then
          begin
            _travel:=Round(long(_travel)*fuel/_fuel);
            fuel:=0;
          end
          else _travel:=0;
          _fuel:=0;
        end;

        if _sdist > _travel then begin
          if Abs(wx) > Abs(wy) then begin
            dx := Trunc(long(_travel) * Abs(wx) / _sdist  + 0.5);
            dy := Trunc(long(dx)      * Abs(wy) / Abs(wx) + 0.5);
          end else begin
            dy := Trunc(long(_travel) * Abs(wy) / _sdist  + 0.5);
            dx := Trunc(long(dy)      * Abs(wx) / Abs(wy) + 0.5);
          end;
          if wx<0 then dx := -dx;
          if wy<0 then dy := -dy;
        end else begin
          dx := wx;
          dy := wy;
        end;

        _sdist := Sqrt(long(dx)*dx+long(dy)*dy);  { for Cobol }
        _dist := Trunc(_sdist);
      end;
    end;

  { Compute movement for one turn.
	Nu uses the same model as PHOST - I aussumed - Quapla - max Movement NU up to 81.5LY not 81.9LY
    Input:  _fuel    EngineFuelConsumption, i.e. 8100 for TWD at Warp 9
            _mass    ship mass, corrected
            _pmass   ship mass, not corrected
            _travel  warp^2 * gravfactor
    Output: _fuel    fuel usage
            dx,dy    relative movement
            _dist    position }
  {4.1.73: PHost rounds a partial move away from zero and keeps the sign (-10.3 -> -11);
    Ceil gave -10 for ships flying west or south.  Derived from PCC2ng
    (C) Stefan Reuther & contributors, game/map/shippredictor.cpp computeMovementStep.}
  function RoundAway (v:double) : long;
    begin
      if v>=0 then RoundAway:=Ceil(v) else RoundAway:=-Ceil(-v);
    end;

  procedure CalcMovePHOST;      {Also includes NU}
    var _rate   : single;
        _distf  : single;
        _move   : single;

    begin
      with sh do
      begin
        if _sdist>_travel then _move:=_travel
                          else _move:=_sdist;

        _rate:=_fuel/(long(_travel)*100000);
        if AccurateFuelModel then _fuel:=Round((1.0-Exp(-_rate*_move))*_pmass)
        else if Addon.NU then     {4.1.75: planets.nu turnFuel, exact in integers}
          _fuel:=NuFuelMods(owner,hull,Int64(_fuel)*_mass*Trunc(_move) div (Int64(_travel)*10000))   {4.1.78}
                             else _fuel:=Trunc(_rate*10*_mass*Trunc(_move));
        if limit_fuel and (_fuel>fuel) then
        begin
          if fuel<1 then _move:=0 else
          if AccurateFuelModel then _move:=Ln(_pmass/(_pmass-fuel))/_rate
          else if Addon.NU then _move:=fuel/_fuel*_move   {4.1.78: client MoveShip; 4.1.79: every ship}
          else begin
            _distf:=_mass*_rate*10;
            _dist:=Trunc(fuel/_distf);
            while Trunc(_distf*_dist)<=fuel do inc(_dist);
            _move:=_dist-0.000001;
          end;
          _fuel:=Max(fuel,0);   {4.1.76: was fuel:=0 with the full _fuel taken off after (fuel < 0)}
        end;

        if _move=_sdist then
        begin
          dx:=wx;
          dy:=wy;
        end
        else begin
          if wx=0 then dx:=0 else if (addon.nu) then dx:=Round(wx*_move/_sdist) else dx:=RoundAway(wx*_move/_sdist); {4.1.73}
          if wy=0 then dy:=0 else if (addon.nu) then dy:=Round(wy*_move/_sdist) else dy:=RoundAway(wy*_move/_sdist);
        end;
        _dist:=Trunc(_move);    {was: for Cobol. probably no longer used -sr}
        _sdist:=Trunc(_move);   {for Cobol}
      end;
    end;

  BEGIN (* CalcMove *)
    _cloakm:=0;         {4.1.76}
    with sh do
    begin
      if (IsShipFunc3(sh,SPC_Cloak,SPC_HardenedCloak,-1)) and
         ShipIsCloaking(owner, mission) and
         (not ShipOrHullDoes(ship_id, int(SPC_AdvancedCloak), -1, -1)) then
      begin
        _fuel:=Max(Hulls[hull].mass*PlCfg(pCloakFuelBurn,CloakFuelBurn,owner) div 100,PlCfg(pCloakFuelBurn,CloakFuelBurn,owner));   {4.1.73: per player}
        if (fuel>_fuel) or (not limit_fuel) then
        begin
          dec(fuel,_fuel);      {assuming that Cl.F.B. works before movement}
          inc(CloakBurnSum,_fuel);  {4.1.75}
          dec(mass,Max(Min(_fuel,fuel),0));
          {4.1.76: planets.nu client (fuel.js getFuelUsage): the movement fuel of the turn is
            computed with the mass before the cloak fuel, then mass -= move + cloak fuel.
            Host order (NuCloakFuelModel=Host): cloak fuel first, as THost/PHost.}
          if Addon.NU and not NuCloakFuelHost then _cloakm:=Max(Min(_fuel,fuel),0);
        end
        else mission:=0;
      end;
      
      {No Movement at Warp=0, no Waypoints or Misssion = Training} 
      if (warp<1) or (wx or wy=0) or (mission=ExtMissionsStartAt+18) then Exit;
      dist_squared := Distance2(0, 0, wx, wy);
      _sdist:=Sqrt(dist_squared);

      _hypdist := 0; _hypfuel := 0;
      if Addon.Unity and (fcode='AHP') and (fuel>=60) then begin
        _hypdist := 700; _hypfuel := 60; end;
      if (fcode='HYP') and (fuel>=50) then begin
        _hypdist := 350; _hypfuel := 50; end;

      if HyperDrive and (IsShipFunc(sh,hfHyperDrive)) and (_hypdist>0)  {only true if HYP/AHP}
        then begin
        { in PHost, a 340 ly jump is exact; in THost it isn't. }
        if (PHOST or Addon.NU) then i:=0 else i:=1;
        if (dist_squared-i>=long(_hypdist-10)*(_hypdist-10)) and (dist_squared+i<=long(_hypdist+10)*(_hypdist+10)) then
        begin
          dx:=wx; dy:=wy;
        end
        else begin
          dx:=Trunc(_hypdist/_sdist*Abs(wx)+0.4999999)*Sign(wx);
          dy:=Trunc(_hypdist/_sdist*Abs(wy)+0.4999999)*Sign(wy);
        end;
        inc(x,dx); dec(wx,dx);
        inc(y,dy); dec(wy,dy);
        {wx:=0; wy:=0; warp:=0;}
        fcode:='hyp';
        dec(fuel,_hypfuel);
        if HYPGravity then
        begin
          if not (PHOST or Addon.NU) then
          begin
            gr0:=Gravity; i:=GravityRange; rw0:=RoundWells;
            Gravity:=Yes; GravityRange:=2; RoundWells:=No;
          end;
          Location(x,y);      
          x:=LocationX;
          y:=LocationY;
          if not (PHOST or Addon.NU) then
          begin
            Gravity:=gr0; GravityRange:=i; RoundWells:=rw0;
          end;
        end;
        Exit;
      end;

      _dist:=Trunc(_sdist);
      _travel:=warp*warp;
      if IsShipFunc(sh,hfGravitonic) then _travel:=_travel*2;
      if (El<1) or (El>9) or (warp<1) or (warp>9) then _fuel:=0 {4.0a6: unknown engine/warp}
      else _fuel:=Engines[El].burn[warp];
      _pmass:=mass+_cloakm;     {4.1.76: was mass; _cloakm = 0 except planets.nu client model}
      CorrectShipMass( @sh, _pmass);
      _mass_save := _pmass;
      _mass:=Max(_pmass div 10,1);
      if not AccurateFuelModel and PHOST and not Addon.NU then _mass:=Max(ERND(_pmass/10.0),1); {4.1.75: planets.nu floor(mass/10), as its client}
      i:=IIF(mission=7,tow_ship,0);
      if i>0 then               { tow }
      begin                     { what about self-towing? }
        {h1:=TTurn^.data^.ship[i];}
        h1 := tow_sh;
        if (h1<>nil) and (h1^.mass<>-1) and (h1^.hull<>-1) then
        begin
          _pmass:=h1^.mass;
          {Ship cannot Alchemy and Rafinery at once}
          CorrectShipMass( h1, _pmass);
          if TSh=i then inc(_pmass,TN+TT+TD+TM+TC+TS);
          if (PHOST or Addon.NU) then { HOST rounds both masses to multiple of 10, PHost rounds just the sum }
          begin
            inc(_pmass,_mass_save);
            _mass:=0;
          end;
          inc(_mass,Max(_pmass div 10,1));
          if not AccurateFuelModel and PHOST and not Addon.NU then _mass:=Max(ERND(_pmass/10.0),1);   {4.1.78: as without a tow}
        end;
      end;
    
      if (PHOST or Addon.NU) then CalcMovePHOST
               else CalcMoveTim;
      inc(x,dx); dec(wx,dx);
      inc(y,dy); dec(wy,dy);
      dec(mass,Max(Min(_fuel,fuel),0));
      dec(fuel,_fuel);
    
      if fuel>=0 then   { don't add fuel in Cobol runs out of fuel - to show BURN, not MAKE }
       if Mission<>8 then
        if IsShipFunc(sh, hfRamScoop) then
         fuel:=Min(Round(fuel+_sdist*RamScoop),Hulls[hull].fuel);

      if warp>1 then
      begin
        Location(x,y);  
        x:=LocationX;
        y:=LocationY;
      end;
    end;
  END;  (* CalcMove *)

procedure CalcMovement (h,tow_h:sptr; var burn,time:int);
  var   sh      : SRec;
  begin
    with h^ do
    if (hull=-1) or (mission=-1) or (fuel=-1) or (mass=-1) or (warp=-1) or (El=-1) then
    begin
      burn:=20000;
      time:=20000;
      Exit;
    end;
    sh:=h^;
    time:=0;
    CloakBurnSum:=0;    {4.1.75}
    repeat { CalcMove must be called at least once for cloaking without moving }
      if time>=100 then
      begin
        burn:=20000;
        time:=20000;
        Break;
      end;
      {if (not NoFuelMove) and (sh.fuel=0) then Break;}
      CalcMove(sh,tow_h,No);
      inc(time);
    until (sh.warp=0) or (sh.wx or sh.wy=0);
    burn:=h^.fuel-sh.fuel;
  end;

{function CloakFuel (h:sptr) : int;
  begin
    CloakFuel:=0;
    with h^ do
    if (IsShipFunc(h^,hfCloak)) and
       ((mission in [10,ExtMissionsStartAt+10]) or ((Race[owner]=3) and (mission in [9,ExtMissionsStartAt+9]))) then
      CloakFuel:=Max(Hulls[hull].mass*CloakFuelBurn div 100,CloakFuelBurn);
  end;}

(*function CalcFuel (h:sptr) : long;
  var   mm,i2,n         : int;
        ef,r            : long;
        n1              : int;
        h1              : sptr;
        nd,dd,kf        : single;
  begin
    r:=0; n:=0;
    with h^ do
    begin
      if (warp=-1) or (mission=-1) then r:=-1 else
      if (warp>0) and (wx or wy<>0) then
      begin
        dd:=wx; nd:=wy;
        dd:=Sqrt(dd*dd+nd*nd);            [ XREF to LockDistTarget ]
        mm:=mass;
        n1:=IIF(mission=7,tow_ship,0);
        if n1>0 then               [ tow ]
        begin
          h1:=TTurn^.data^.ship[n1];
          if (h1<>nil) and (h1^.mass<>-1) then inc(mm,h1^.mass);
          if TSh=n1 then inc(mm,TN+TT+TD+TM+TC+TS);
        end;
        i2:=warp*warp;
        if IsShipFunc(h^,hfGravitonic) then i2:=i2*2;
        if (El<1) or (El>9) or (warp<1) or (warp>9) then ef:=0 {4.0a6}
        else ef:=Engines[El].burn[warp];
        kf:=ef/100000;
        n:=Ceil(dd/i2);
        dec(n);
        if n>0 then inc(r,Trunc(long(mm)*(1-Exp(n*Ln(1-kf)))));
        nd:=dd-i2*n;
        inc( r , Trunc(nd*((long(mm)-MinL(r,fuel)) div 10)*(ef/i2)/10000) );
      end;
      inc(n);
      inc(r,long(CloakFuel(h))*n);
    end;
    CalcFuel:=r;
  end;*)

(*function ETA (h:sptr) : int;
  var   i2      : int;
        dd      : long;
  begin
    ETA:=0;
    with h^ do
    begin
      if (warp=0) or (wx or wy=0) then Exit;
      i2:=warp*warp;                    [ XREF to LockDistTarget ]
      if IsShipFunc(h^,hfGravitonic) then i2:=i2*2;
      dd:=Distance2(0,0,wx,wy);
      if dd<(i2+1)*(i2+1) then ETA:=1 else ETA:=Ceil(Sqrt(dd)/i2);     [ XREF to Report ]
    end;
  end;*)

procedure SetShipMass (var h:SRec);
  begin
    h.mass:=Hulls[h.hull].mass+h.weapons*Beams[h.Wl].mass+h.launchers*Torps[h.Tl].mass+
            h.fuel+h.T+h.D+h.M+h.Sup+h.colonists+h.TFnum;
    h.mass1:=h.mass;
    h.mass2:=h.mass;
  end;

procedure RandomFCode (var s:fcstr);
  var n : int;
  begin
    n:=0;
    repeat                              {4.1.73: never a special code (FCODES.TXT, XTRFCODE.TXT), as PCC2ng}
      s[1]:=FCChar[Random(36)];
      s[2]:=FCChar[36+Random(26)];
      s[3]:=FCChar[Random(62)];
      inc(n);
    until FCAllowedRandom(s) or (n>200);
  end;

{ 4.1.27: ion storm drag of a position (4.1.71: planets.nu only, THost and
  PHost in IonDragHost).  planets.nu cloudy storms add up
  (weighted by the distance from the centre), otherwise the strongest storm
  counts; a growing storm from 143 MeV on is taken as 150.  The direction is
  that of the storm whose centre is nearest (cloudy) or the strongest one.
  prob: chance in % that a ship aimed against the drag ends in the gravity
  well of its target, the heading of the storm changing by up to 10 degrees. }
{ 4.1.71: ion storm rules for THost and PHost.
  Speed rules of Host 3.22.003 and later, the same in PHost - derived from PCC2,
  Stefan Reuther's ion storm description (ion.html), (c) Stefan Reuther; PHost:
  phost4doc formulas.html.  Taken from VPA-Linux 9a1fab3 (IonFcGetWarps),
  (c) 2026 Pablo Romano Gomez, MPL 2.0:
    more than 250 MeV: warp 8, else radius below 200: warp 6,
    else warp 2 (20%), 3 (48%) or 4 (32%) at random.
  Returns the likely warp, w1..w2 the possible ones.  planets.nu: its own warp. }
function IonWarpRange (ion:iptr; var w1,w2:int) : int;
  begin
    if Addon.NU then
    begin
      w1:=ion^.warp; w2:=w1;
    end
    else if ion^.voltage>250 then begin w1:=8; w2:=8 end
    else if ion^.radius<200 then begin w1:=6; w2:=6 end
    else begin w1:=2; w2:=4 end;
    if w1=w2 then IonWarpRange:=w1 else IonWarpRange:=3;
  end;

{ 4.1.71: chance in % that the storm moves at warp w next turn }
function IonWarpChance (ion:iptr; w:int) : int;
  var w1,w2 : int;
  begin
    IonWarpRange(ion,w1,w2);
    if (w<w1) or (w>w2) then IonWarpChance:=0
    else if w1=w2 then IonWarpChance:=100
    else if w=2 then IonWarpChance:=20
    else if w=3 then IonWarpChance:=48
    else IonWarpChance:=32;
  end;

{ 4.1.71: likely centre after 1 or 2 moves (likely warp, heading unchanged) }
procedure IonNextPos (ion:iptr; moves:int; var px,py:int);
  var w,w1,w2 : int;
      d       : real;
  begin
    w:=IonWarpRange(ion,w1,w2);
    d:=1.0*w*w*moves;
    px:=ion^.x+Round(Sin(ion^.heading*Pi/180.0)*d);
    py:=ion^.y+Round(Cos(ion^.heading*Pi/180.0)*d);
  end;

{ 4.1.71: does the storm drag ships next turn (THost/PHost)?  The same test for
  the Alt-I distance mode, S-Drag, the map and the simulation.
  HOST: storms of 150 MeV or more (class 4 and 5, ion.html); a growing storm
  from 143 MeV on is counted, as in VPA-Linux daa69b4 (the order of growth and
  ship effects is not documented for HOST).
  PHost: more than 150 MeV, and the voltage changes before the effects
  (MoveIonStorms before IonStormEffects, pcontrol.html): growing storms gain
  2*Random(6) (0..10), weakening ones lose 4..14 MeV (formulas.html).  Counted
  when it is more likely than not: growing from 145, weakening from 159 MeV. }
function IonDrags (ion:iptr) : boolean;
  var v : int;
  begin
    v:=ion^.voltage;
    if PHOST then
    begin
      if ion^.grow then IonDrags:=v>=145 else IonDrags:=v>=159;
    end
    else IonDrags:=(v>=150) or (ion^.grow and (v>=143));
  end;

{ 4.1.71: THost/PHost part of IonDragAt.  The storm moves at its likely warp
  (IonWarpRange); prob counts all possible warps (with their chance) and
  headings (+-10 degrees). }
function IonDragHost (sx,sy,moves:int; var d:TIonDrag) : boolean;
  var i,best,c,w,w1,w2,wl : int;
      px,py            : int;
      dd               : long;
      g,dr,ex,ey,sum   : real;
      drag,res         : boolean;
  begin
    IonDragHost:=No; res:=No;
    best:=0;
    with TTurn^.data^ do
      for i:=1 to 50 do
        if ion[i]<>nil then
        begin
          IonNextPos(ion[i],moves,px,py);
          dd:=Sqr(long(px)-sx)+Sqr(long(py)-sy);
          if dd>long(ion[i]^.radius)*ion[i]^.radius then Continue;
          drag:=IonDrags(ion[i]);
          if (best=0) or (drag and not res) or
             ((drag=res) and (ion[i]^.voltage>ion[best]^.voltage)) then
          begin
            best:=i; res:=drag;
          end;
        end;
    if best=0 then Exit;
    IonDragHost:=res;
    d.ion:=best;
    with TTurn^.data^.ion[best]^ do
    begin
      d.volt:=voltage;
      if res and (d.volt<150) then d.volt:=150;   { growing: dragging next turn }
      wl:=IonWarpRange(TTurn^.data^.ion[best],w1,w2);
      dr:=0.75*wl*wl;
      d.dist:=Round(dr);
      d.dx:=Round(Sin(heading*Pi/180.0)*dr);
      d.dy:=Round(Cos(heading*Pi/180.0)*dr);
      if Gravity then g:=GravityRange+0.5 else g:=0.5;
      sum:=0;
      for w:=w1 to w2 do
        for c:=-10 to 10 do
        begin
          ex:=Sin((heading+c)*Pi/180.0)*0.75*w*w-d.dx;
          ey:=Cos((heading+c)*Pi/180.0)*0.75*w*w-d.dy;
          if Sqrt(ex*ex+ey*ey)<=g then sum:=sum+IonWarpChance(TTurn^.data^.ion[best],w);
        end;
      d.prob:=Round(sum/21);
    end;
  end;

function IonDragAt (sx,sy,moves:int; var d:TIonDrag) : boolean;
  var i,v,best,c,n : int;
      px,py        : long;
      dd,bd        : long;
      g            : real;
  begin
    FillChar(d,SizeOf(d),0);
    IonDragAt:=No;
    best:=0; bd:=0;
    if (TTurn=nil) or (TTurn^.data=nil) then Exit;
    if not Addon.NU then begin IonDragAt:=IonDragHost(sx,sy,moves,d); Exit end;   {4.1.71: THost/PHost}
    with TTurn^.data^ do
      for i:=1 to 50 do
        if ion[i]<>nil then
          with ion[i]^ do
          begin
            px:=x+Round(Sin(heading*Pi/180.0)*long(warp)*warp*moves);
            py:=y+Round(Cos(heading*Pi/180.0)*long(warp)*warp*moves);
            dd:=Sqr(px-sx)+Sqr(py-sy);
            if dd>long(radius)*radius then Continue;
            if Addon.NU and Addon.NUION then
            begin
              if radius>0 then v:=Round((1-Sqrt(dd)/radius)*voltage) else v:=voltage;
              inc(d.volt,v);
              if (best=0) or (dd<bd) then begin best:=i; bd:=dd end;
            end
            else begin
              v:=voltage;
              if grow and (v>=143) and (v<150) then v:=150;
              if v>d.volt then begin d.volt:=v; best:=i end;
            end;
          end;
    if best=0 then Exit;
    d.ion:=best;
    with TTurn^.data^.ion[best]^ do
    begin
      d.dist:=Round(long(warp)*warp*0.75);
      d.dx:=Round(Sin(heading*Pi/180.0)*d.dist);
      d.dy:=Round(Cos(heading*Pi/180.0)*d.dist);
    end;
    if Gravity then g:=GravityRange+0.5 else g:=0.5;
    n:=0;
    for c:=-10 to 10 do
      if Abs(Sin(c*Pi/180.0)*d.dist)<=g then inc(n);
    d.prob:=Round(n*100/21);
    IonDragAt:=d.volt>=150;
  end;

{ 4.1.27: waypoints moved against the drag (Alt-I), VPA64ION<n>.INI in the
  game directory: "ship = turn,dx,dy".  Only entries of the current turn count. }
const IonFixMax = 400;
      IonFixT   : int = -1;       { turn the list was read for, -1 = not read }
var   IonFixN   : int;
      IonFixL   : array [1..IonFixMax] of record sh,dx,dy : int; end;

function IonT0 (s:string) : string;
  begin
    while (s<>'') and (s[1]=' ') do Delete(s,1,1);
    while (s<>'') and (s[Length(s)]=' ') do Delete(s,Length(s),1);
    IonT0:=s;
  end;

procedure IonFixLoad;
  var t : text;
      l : string;
      p,a,b,c,e,code : int;
      fm : byte;
  begin
    if IonFixT=today then Exit;
    IonFixT:=today; IonFixN:=0;
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(t,addir+'VPA64ION'+plstr+'.INI'); {$I-} Reset(t); {$I+}
    FileMode:=fm;
    if IOResult<>0 then Exit;
    while not Eof(t) and (IonFixN<IonFixMax) do
    begin
      {$I-} ReadLn(t,l); {$I+}
      if IOResult<>0 then Break;
      p:=Pos('=',l);
      if (p=0) or (l[1]=';') then Continue;
      Val(IonT0(Copy(l,1,p-1)),a,code); if code<>0 then Continue;
      Delete(l,1,p); l:=l+',';
      p:=Pos(',',l); Val(IonT0(Copy(l,1,p-1)),e,code); Delete(l,1,p);
      if (code<>0) or (e<>today) then Continue;
      p:=Pos(',',l); Val(IonT0(Copy(l,1,p-1)),b,code); Delete(l,1,p);
      p:=Pos(',',l); Val(IonT0(Copy(l,1,p-1)),c,code);
      inc(IonFixN);
      IonFixL[IonFixN].sh:=a; IonFixL[IonFixN].dx:=b; IonFixL[IonFixN].dy:=c;
    end;
    Close(t);
  end;

function IonFixed (sh:int; var dx,dy:int) : boolean;
  var i : int;
  begin
    IonFixed:=No; dx:=0; dy:=0;
    IonFixLoad;
    for i:=1 to IonFixN do
      if IonFixL[i].sh=sh then
      begin
        dx:=IonFixL[i].dx; dy:=IonFixL[i].dy;
        IonFixed:=Yes; Exit;
      end;
  end;

procedure IonFixSet (sh,dx,dy:int; on:boolean);
  var i,k : int;
      t   : text;
  begin
    if SimActive then Exit;     {4.1.48: not in a simulated turn}
    IonFixLoad;
    k:=0;
    for i:=1 to IonFixN do if IonFixL[i].sh=sh then k:=i;
    if on then
    begin
      if k=0 then
      begin
        if IonFixN>=IonFixMax then Exit;
        inc(IonFixN); k:=IonFixN;
      end;
      IonFixL[k].sh:=sh; IonFixL[k].dx:=dx; IonFixL[k].dy:=dy;
    end
    else if k>0 then
    begin
      IonFixL[k]:=IonFixL[IonFixN];
      dec(IonFixN);
    end;
    if IOResult<>0 then ;
    Assign(t,addir+'VPA64ION'+plstr+'.INI');
    if IonFixN=0 then begin {$I-} Erase(t); {$I+} if IOResult<>0 then ; Exit end;
    {$I-} Rewrite(t); {$I+}
    if IOResult<>0 then Exit;
    WriteLn(t,'; waypoints moved against ion storm drag (VPA64, Alt-I): ship = turn,dx,dy');
    for i:=1 to IonFixN do
      WriteLn(t,IonFixL[i].sh,' = ',today,',',IonFixL[i].dx,',',IonFixL[i].dy);
    Close(t);
  end;

{ 4.1.29: planets.nu, Aggregator Class Interdictor.  With the Interdict
  mission (planets.nu 33, here 34) the ship stays put and holds a field of
  radius warp^2 ly.  Ships with a hull mass below the field strength cannot
  move away from it, and no ship can be towed inside it.  The strength is
  (engine warp)^4 / warp^2: transwarp at warp 9 81 kt over 81 ly, at warp 7
  134 kt over 49 ly.  Foreign ships: their mission and engines are not known -
  a stopped-looking interdictor with a warp set may hold a field, the strength
  then assumed for transwarp (sure = No). }
function InterdictField (n:int; var range,strength:longint; var sure:boolean) : boolean;
  var sh : sptr;
      e,w : longint;
  begin
    InterdictField:=No; range:=0; strength:=0; sure:=No;
    if not ADDON.NU then Exit;
    if (n<1) or (n>NUM_SHIPS) then Exit;
    sh:=TTurn^.data^.ship[n];
    if sh=nil then Exit;
    if not NuHullInterdictor(sh^.hull) then Exit;
    w:=sh^.warp;
    if (w<1) or (w>9) then Exit;
    if (sh^.owner=player) and (sh^.mission<>-1) then
    begin
      if sh^.mission<>34 then Exit;
      if sh^.fuel<=0 then Exit;
      e:=sh^.El; if (e<1) or (e>9) then e:=9;
      if w>e then w:=e;
      sure:=Yes;
    end
    else e:=9;
    range:=w*w;
    strength:=(e*e*e*e+(w*w) div 2) div (w*w);
    InterdictField:=Yes;
  end;

{ 4.1.42: planets.nu - the range in which ships are seen (shipscanrange) }
function NuShipScan : int;
  begin
    NuShipScan:=300;
    if ADDON.NU and (NuSetInt('shipscanrange')>0) then NuShipScan:=NuSetInt('shipscanrange');
  end;

{ 4.1.42: an enemy ship of this turn (number > 0) or an enemy planet (- number)
  within range of x,y; 0 = none }
function EnemySees (x,y,range:int) : int;
  var i : int;
  begin
    EnemySees:=0;
    with TTurn^.data^ do
    begin
      for i:=1 to NUM_SHIPS do
        if (ship[i]<>nil) and (ship[i]^.owner>0) and (ship[i]^.owner<>player) and
           (ship[i]^.when=TTurn^.turn) and (Distance(x,y,ship[i]^.x,ship[i]^.y)<=range) then
        begin EnemySees:=i; Exit end;
      if range>=NuShipScan then
        for i:=1 to NUM_PLANETS do
          if (planet[i]<>nil) and (planet[i]^.owner>0) and (planet[i]^.owner<=11) and (planet[i]^.owner<>player) and
             (xyplan[i,1]>0) and (Distance(x,y,xyplan[i,1],xyplan[i,2])<=range) then
          begin EnemySees:=-i; Exit end;
    end;
  end;

{ 4.1.43: who of the enemy sees own ship n (as EnemySees; 0 = nobody): ships and
  planets see ships within shipscanrange; inside a nebula only within the
  visibility there; a cloaking ship is not seen (in a nebula only advanced cloak) }
function EnemySeesShip (n:int) : int;
  var vr,nk,i : int;
      cl : boolean;
  begin
    EnemySeesShip:=0;
    if TTurn^.data^.ship[n]=nil then Exit;
    with TTurn^.data^.ship[n]^ do
    begin
      vr:=NuShipScan;
      nk:=NuNebulaIntensity(x,y);
      if nk>0 then vr:=Min(vr,NuNebulaVisibility(nk));
      cl:=IsShipFunc3(TTurn^.data^.ship[n]^,SPC_Cloak,SPC_HardenedCloak,SPC_AdvancedCloak) and
          ShipIsCloaking(owner,mission) and (fuel>0) and
          ((nk=0) or ShipOrHullDoes(ship_id,int(SPC_AdvancedCloak),-1,-1));
      if cl then Exit;
      EnemySeesShip:=EnemySees(x,y,vr);
      { EnemySees takes the planets only at the full scan range }
      if (vr<NuShipScan) then
        with TTurn^.data^ do
          for i:=1 to NUM_PLANETS do
            if (planet[i]<>nil) and (planet[i]^.owner>0) and (planet[i]^.owner<=11) and (planet[i]^.owner<>player) and
               (xyplan[i,1]>0) and (Distance(x,y,xyplan[i,1],xyplan[i,2])<=vr) then
            begin EnemySeesShip:=-i; Exit end;
    end;
  end;

{ 4.1.29: the line for the ship screen.  Red: an own ship is held by a foreign
  field or tows inside a field; yellow: perhaps (foreign interdictor, mission
  unknown); green: the field of an own interdictor. }
{ 4.1.62: ship n leaves by hyperjump (friendly code HYP, warp set) or through
  a chunnel (warp 0, friendly code = number of the target ship): both pass
  any interdiction field }
function SubspaceMove (n:int) : boolean;
  var sh : sptr;
      fcs : string[3];
      tgt,code : long;
  begin
    SubspaceMove:=No;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.owner<>player) then Exit;
    if HyperDrive and IsShipFunc(sh^,hfHyperDrive) and (sh^.fcode='HYP') and (sh^.warp>0) then
    begin SubspaceMove:=Yes; Exit end;
    if Chunnel and (sh^.warp=0) and IsShipFunc(sh^,hfChunneling) then
    begin
      fcs:=sh^.fcode;
      while (Length(fcs)>0) and (fcs[Length(fcs)]=' ') do Delete(fcs,Length(fcs),1);
      Val(fcs,tgt,code);
      if (fcs<>'') and (code=0) and (tgt>=1) and (tgt<=NUM_SHIPS) then
        if TTurn^.data^.ship[tgt]<>nil then SubspaceMove:=Yes;
    end;
  end;

{ 4.1.62: ship n (any owner) wants to move away from a field of another owner
  and is lighter than its strength: held.  Own ships: their waypoint; foreign
  ships: their heading as seen.  by = the interdictor }
function HeldBy (n:int; var by:int) : boolean;
  var sh,o : sptr;
      i : int;
      r,st : longint;
      sure : boolean;
      d0,d1,hm : long;
      tx,ty : int;
  begin
    HeldBy:=No; by:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.hull<1) or (sh^.hull>NUM_HULLS) then Exit;
    if SubspaceMove(n) then Exit;
    if sh^.warp<=0 then Exit;
    if sh^.owner=player then
    begin
      if (sh^.mission=-1) or ((sh^.wx=0) and (sh^.wy=0)) or (Abs(sh^.wx)>=5000) or (Abs(sh^.wy)>=5000) then Exit;
      tx:=sh^.x+sh^.wx; ty:=sh^.y+sh^.wy;
    end
    else begin
      if (sh^.mission<>-1) or (sh^.when<>TTurn^.turn) then Exit;     { heading not seen }
      tx:=sh^.x+Round(sh^.warp*sh^.warp*Sin(sh^.enemy*Pi/180));
      ty:=sh^.y+Round(sh^.warp*sh^.warp*Cos(sh^.enemy*Pi/180));
    end;
    hm:=Hulls[sh^.hull].mass;
    for i:=1 to NUM_SHIPS do
      if (i<>n) and InterdictField(i,r,st,sure) then
      begin
        o:=TTurn^.data^.ship[i];
        if o^.owner=sh^.owner then Continue;
        d0:=Distance(sh^.x,sh^.y,o^.x,o^.y);
        if (d0>r) or (hm>=st) then Continue;
        d1:=Distance(tx,ty,o^.x,o^.y);
        if d1>d0 then begin HeldBy:=Yes; by:=i; Exit end;
      end;
  end;

{ 4.1.62: an own tow inside any interdiction field does not work; the field }
function TowBlockedBy (n:int) : int;
  var sh,o : sptr;
      i : int;
      r,st : longint;
      sure : boolean;
  begin
    TowBlockedBy:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.owner<>player) or (sh^.mission<>7) then Exit;
    for i:=1 to NUM_SHIPS do
      if (i<>n) and InterdictField(i,r,st,sure) then
      begin
        o:=TTurn^.data^.ship[i];
        if Distance(sh^.x,sh^.y,o^.x,o^.y)<=r then begin TowBlockedBy:=i; Exit end;
      end;
  end;

{ 4.1.62: own interdictor i at warp w: radius, strength and how many foreign
  ships seen this turn lie in the field and are lighter (they can only stay
  or come closer) }
function InterdictCatch (i,warp:int; var range,strength:longint) : int;
  var sh : sptr;
      j,n,e : int;
  begin
    InterdictCatch:=0; range:=0; strength:=0;
    sh:=TTurn^.data^.ship[i];
    if (sh=nil) or (warp<1) or (warp>9) then Exit;
    e:=sh^.El; if (e<1) or (e>9) then e:=9;
    if warp>e then warp:=e;
    range:=warp*warp;
    strength:=(long(e)*e*e*e+(warp*warp) div 2) div (warp*warp);
    n:=0;
    with TTurn^.data^ do
      for j:=1 to NUM_SHIPS do
        if (ship[j]<>nil) and (j<>i) and (ship[j]^.owner<>player) and (ship[j]^.owner>0) and
           (ship[j]^.when=TTurn^.turn) and (ship[j]^.hull>=1) and (ship[j]^.hull<=NUM_HULLS) then
          if (Distance(ship[j]^.x,ship[j]^.y,sh^.x,sh^.y)<=range) and (Hulls[ship[j]^.hull].mass<strength) then inc(n);
    InterdictCatch:=n;
  end;

function InterdictInfo (n:int; var txt:string; var col:int) : boolean;
  var sh,o : sptr;
      i,by : int;
      r,st : longint;
      sure : boolean;
      d0,d1,hm : long;
  begin
    InterdictInfo:=No; txt:=''; col:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if sh=nil then Exit;
    if sh^.owner<>player then
    begin               { 4.1.62: a foreign ship in an own field }
      if (sh^.when<>TTurn^.turn) or (sh^.hull<1) or (sh^.hull>NUM_HULLS) then Exit;
      for i:=1 to NUM_SHIPS do
        if (i<>n) and InterdictField(i,r,st,sure) and sure then
        begin
          o:=TTurn^.data^.ship[i];
          if Distance(sh^.x,sh^.y,o^.x,o^.y)>r then Continue;
          if Hulls[sh^.hull].mass<st then
          begin txt:='held by '+NStr0(i)+' (W'+NStr0(o^.warp)+', <'+NStr0(st)+'kt)'; col:=LightRed end
          else begin txt:='in field '+NStr0(i)+', too heavy'; col:=LightGray end;
          InterdictInfo:=Yes; Exit;
        end;
      Exit;
    end;
    if sh^.mission=-1 then Exit;
    if SubspaceMove(n) then Exit;           { 4.1.62: HYP / chunnel pass the field }
    hm:=Hulls[sh^.hull].mass;
    for i:=1 to NUM_SHIPS do
      if (i<>n) and InterdictField(i,r,st,sure) then
      begin
        o:=TTurn^.data^.ship[i];
        d0:=Distance(sh^.x,sh^.y,o^.x,o^.y);
        if d0>r then Continue;
        if sh^.mission=7 then              { tow - blocked by every field }
        begin
          txt:='TOW BLOCKED (field '+NStr0(i)+')'; col:=LightRed;
          InterdictInfo:=Yes; Exit;
        end;
        if (o^.owner<>player) and (hm<st) and (sh^.warp>0) and ((sh^.wx<>0) or (sh^.wy<>0)) and
           (Abs(sh^.wx)<5000) and (Abs(sh^.wy)<5000) then
        begin
          d1:=Distance(sh^.x+sh^.wx,sh^.y+sh^.wy,o^.x,o^.y);
          if d1>d0 then
          begin
            if sure then begin txt:='INTERDICTED by '+NStr0(i); col:=LightRed end
            else begin txt:='Interdict? ship '+NStr0(i)+' '+NStr0(r)+'ly'; col:=Yellow end;
            if IsShipFunc3(sh^,SPC_Cloak,SPC_HardenedCloak,SPC_AdvancedCloak) and ShipIsCloaking(sh^.owner,sh^.mission) then
              txt:=txt+' (cloaked)';           { 4.1.62: held all the same, only not seen }
            InterdictInfo:=Yes; Exit;
          end;
        end;
      end;
    if InterdictField(n,r,st,sure) then
    begin
      txt:='Field '+NStr0(r)+'ly <'+NStr0(st)+'kt'; col:=LightGreen;
      InterdictInfo:=Yes;
    end;
  end;

{ 4.1.29: where a ship with warp w ends for the waypoint dx,dy (THost and
  planets.nu, normal engines): within w^2 ly it gets there, else it moves along
  the major axis round(w^2*major/dist) and along the minor axis
  round(that*minor/major) - so it can end a bit beyond w^2 ly. }
procedure HostMove (dx,dy,travel:int; var ex,ey:int);
  var ax,ay,ma,mi : longint;
      d : double;
      swap : boolean;
  begin
    ex:=dx; ey:=dy;
    if longint(dx)*dx+longint(dy)*dy<=sqr(longint(travel)) then Exit;
    ax:=Abs(dx); ay:=Abs(dy);
    swap:=ay>ax;
    if swap then begin ma:=ay; mi:=ax end else begin ma:=ax; mi:=ay end;
    d:=Sqrt(1.0*ma*ma+1.0*mi*mi);
    ma:=Trunc(1.0*travel*ma/d+0.5);
    if ax+ay=0 then Exit;
    if swap then mi:=Trunc(ma*(1.0*ax/ay)+0.5) else mi:=Trunc(ma*(1.0*ay/ax)+0.5);
    if swap then begin ex:=mi; ey:=ma end else begin ex:=ma; ey:=mi end;
    if dx<0 then ex:=-ex;
    if dy<0 then ey:=-ey;
  end;

{ 4.1.29: escape point.  An enemy at the same place intercepts the ship: it
  flies to where the ship ends.  With a long waypoint the ship can end beyond
  w^2 ly on a point that the enemy, flying there with the same warp, misses by
  1 ly through the rounding of HostMove (the same points as in McNimble's
  Toolkit for planets.nu by Kero van Gelder, evasionDeltas; gravitonic ships
  with twice the reach against gravitonic interceptors).  Such a long waypoint also breaks a
  tow (waypoint longer than w^2, 25 kt fuel, two engines, warp not below the
  tower's).  Chosen: the escape point nearest in direction to the waypoint set
  now, with the shortest long waypoint that leads there. }
function EscapePoint (n:int; var wx,wy,ex,ey:int) : boolean;
  var sh : sptr;
      w,tr,r,x,y,fx,fy,gx,gy : int;
      a0,a,best : double;
      bl,l,lim : longint;
  function AT2 (y,x:double) : double;   { ArcTan2 without the Math unit }
    begin
      if x>0 then AT2:=ArcTan(y/x)
      else if x<0 then begin if y>=0 then AT2:=ArcTan(y/x)+Pi else AT2:=ArcTan(y/x)-Pi end
      else if y>0 then AT2:=Pi/2 else if y<0 then AT2:=-Pi/2 else AT2:=0;
    end;
  begin
    EscapePoint:=No;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.warp<1) or (sh^.warp>9) then Exit;
    if (sh^.wx=0) and (sh^.wy=0) then Exit;
    w:=sh^.warp;
    tr:=w*w;
    if ADDON.NU and NuHullGravitonic(sh^.hull) then tr:=2*tr;   { gravitonic: twice as far, the escape points too }
    a0:=AT2(sh^.wy,sh^.wx);
    lim:=sqr(longint(tr))+tr div 5+1;   { at least 0.1 ly longer than the reach }
    r:=2*tr+3;
    best:=99; bl:=MaxLongint;
    for x:=-r to r do
      for y:=-r to r do
      begin
        l:=longint(x)*x+longint(y)*y;
        if (l<lim) or (l>sqr(longint(r))) then Continue;
        HostMove(x,y,tr,fx,fy);
        HostMove(fx,fy,tr,gx,gy);
        if (gx=fx) and (gy=fy) then Continue;      { the enemy gets there too }
        a:=Abs(AT2(fy,fx)-a0);
        if a>Pi then a:=2*Pi-a;
        if (a<best-1e-9) or ((Abs(a-best)<1e-9) and (l<bl)) then
        begin
          best:=a; bl:=l;
          wx:=x; wy:=y; ex:=fx; ey:=fy;
          EscapePoint:=Yes;
        end;
      end;
  end;

{ 4.1.46: planets.nu - own ship n jumps (HYP) to a point exactly 3 ly beside a
  planet on a straight line (dx or dy = 3): the warp well does not pull it in,
  the ship stays 3 ly away.  Result: that planet, 0 = no such case }
function NuHypWellMiss (n:int) : int;
  var sh : sptr;
      tx,ty,i,dx,dy : int;
  begin
    NuHypWellMiss:=0;
    if not ADDON.NU then Exit;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (sh^.owner<>player) or (sh^.warp=0) or (sh^.fcode<>'HYP') then Exit;
    if not (HyperDrive and IsShipFunc(sh^,hfHyperDrive)) then Exit;
    if (sh^.wx=0) and (sh^.wy=0) then Exit;
    tx:=sh^.x+sh^.wx; ty:=sh^.y+sh^.wy;
    with TTurn^.data^ do
    begin
      for i:=1 to NUM_PLANETS do
        if (xyplan[i,1]=tx) and (xyplan[i,2]=ty) then Exit;      { right on a planet }
      for i:=1 to NUM_PLANETS do
        if (xyplan[i,1]>0) and ((i>NuMaxPlan) or (NuDebris[i]=0)) then
        begin
          dx:=Abs(xyplan[i,1]-tx); dy:=Abs(xyplan[i,2]-ty);
          if ((dx=3) and (dy=0)) or ((dx=0) and (dy=3)) then begin NuHypWellMiss:=i; Exit end;
        end;
    end;
  end;

{ 4.1.46: angle of x,y (-Pi..Pi) }
function EscAngle (x,y:int) : double;
  begin
    if x>0 then EscAngle:=ArcTan(y/x)
    else if x<0 then begin if y>=0 then EscAngle:=ArcTan(y/x)+Pi else EscAngle:=ArcTan(y/x)-Pi end
    else if y>0 then EscAngle:=Pi/2 else if y<0 then EscAngle:=-Pi/2 else EscAngle:=0;
  end;

{ 4.1.46: all escape points of ship n at warp w (see EscapePoint): EscX/EscY
  where the ship ends, EscWX/EscWY the shortest waypoint that leads there;
  sorted by the angle }
procedure EscCompute (n,w:int);
  var sh : sptr;
      tr,r,x,y,fx,fy,gx,gy,i,j : int;
      l,lim : longint;
      ang : array [1..EscMax] of double;
      bl  : array [1..EscMax] of longint;
      t : int;
      td : double;
      tl : longint;
  begin
    EscN:=0;
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (w<1) or (w>9) then Exit;
    tr:=w*w;
    if ADDON.NU and NuHullGravitonic(sh^.hull) then tr:=2*tr;
    lim:=sqr(longint(tr))+tr div 5+1;
    r:=2*tr+3;
    for x:=-r to r do
      for y:=-r to r do
      begin
        l:=longint(x)*x+longint(y)*y;
        if (l<lim) or (l>sqr(longint(r))) then Continue;
        HostMove(x,y,tr,fx,fy);
        HostMove(fx,fy,tr,gx,gy);
        if (gx=fx) and (gy=fy) then Continue;
        j:=0;
        for i:=1 to EscN do if (EscX[i]=fx) and (EscY[i]=fy) then begin j:=i; Break end;
        if j=0 then
        begin
          if EscN>=EscMax then Continue;
          inc(EscN); j:=EscN;
          EscX[j]:=fx; EscY[j]:=fy; bl[j]:=MaxLongint;
          ang[j]:=EscAngle(fx,fy);
        end;
        if l<bl[j] then begin bl[j]:=l; EscWX[j]:=x; EscWY[j]:=y end;
      end;
    for i:=2 to EscN do                    { by the angle }
    begin
      j:=i;
      while (j>1) and (ang[j-1]>ang[j]) do
      begin
        td:=ang[j]; ang[j]:=ang[j-1]; ang[j-1]:=td;
        tl:=bl[j]; bl[j]:=bl[j-1]; bl[j-1]:=tl;
        t:=EscX[j]; EscX[j]:=EscX[j-1]; EscX[j-1]:=t;
        t:=EscY[j]; EscY[j]:=EscY[j-1]; EscY[j-1]:=t;
        t:=EscWX[j]; EscWX[j]:=EscWX[j-1]; EscWX[j-1]:=t;
        t:=EscWY[j]; EscWY[j]:=EscWY[j-1]; EscWY[j-1]:=t;
        dec(j);
      end;
    end;
  end;

{ 4.1.84: of the escape points at warp 9 only those from which the ship reaches the warp well of a
  planet in the next turn, again with warp 9, while the interceptor, 1 ly beside, reaches it with
  no waypoint at all.  EscPl = this planet; one entry for each planet. }
procedure EscSpecial (n:int);
  const RM = 170;
  type  TReach = array [-RM..RM,-RM..RM] of boolean;
        TPt    = record ex,ey,wx,wy,pl : int end;
  var   R    : ^TReach;
        sh   : sptr;
        tr,x,y,fx,fy,i,p,k,m : int;
        l    : longint;
        Pt   : array [1..EscMax] of TPt;
  function Diff_ (a,b:int) : longint;
    var d : longint;
    begin
      d:=longint(a)-b;
      if MapWrap then
      begin
        if d>MapSize div 2 then d:=d-MapSize
        else if d<-(MapSize div 2) then d:=d+MapSize;
      end;
      Diff_:=d;
    end;
  function Into (dx,dy:longint) : boolean;               { can a ship end in the well around dx,dy }
    var a,b : int;
        u,v : longint;
    begin
      Into:=Yes;
      for a:=-GravityRange to GravityRange do
        for b:=-GravityRange to GravityRange do
          if not RoundWells or (longint(a)*a+longint(b)*b<=longint(GravityRange)*GravityRange) then
          begin
            u:=dx+a; v:=dy+b;
            if u*u+v*v<=longint(tr)*tr then Exit;
            if (Abs(u)<=RM) and (Abs(v)<=RM) then if R^[u,v] then Exit;
          end;
      Into:=No;
    end;
  begin
    EscCompute(n,9);
    sh:=TTurn^.data^.ship[n];
    if (sh=nil) or (EscN=0) then Exit;
    if not Gravity then begin EscN:=0; Exit end;
    tr:=81;
    if ADDON.NU and NuHullGravitonic(sh^.hull) then tr:=162;
    New(R);
    FillChar(R^,SizeOf(R^),0);
    for x:=-(2*tr+3) to 2*tr+3 do
      for y:=-(2*tr+3) to 2*tr+3 do
      begin
        l:=longint(x)*x+longint(y)*y;
        if l<=longint(tr)*tr then Continue;
        HostMove(x,y,tr,fx,fy);
        if (Abs(fx)<=RM) and (Abs(fy)<=RM) then R^[fx,fy]:=Yes;
      end;
    k:=0; m:=0;
    with TTurn^.data^ do
      for i:=1 to EscN do
      begin
        HostMove(EscX[i],EscY[i],tr,fx,fy);              { here the interceptor ends }
        for p:=1 to NUM_PLANETS do
          if (xyplan[p,1]>0) and not NuPlanetoid(p) then
          begin
            l:=Sqr(Diff_(xyplan[p,1],sh^.x+EscX[i]))+Sqr(Diff_(xyplan[p,2],sh^.y+EscY[i]));
            if (l<Sqr(longint(tr)-2)) or (l>Sqr(longint(tr)+8)) then Continue;
            if not Into(Diff_(xyplan[p,1],sh^.x+EscX[i]),Diff_(xyplan[p,2],sh^.y+EscY[i])) then Continue;
            if Into(Diff_(xyplan[p,1],sh^.x+fx),Diff_(xyplan[p,2],sh^.y+fy)) then Continue;
            if k<EscMax then
            begin
              Inc(k);
              with Pt[k] do begin ex:=EscX[i]; ey:=EscY[i]; wx:=EscWX[i]; wy:=EscWY[i]; pl:=p end;
            end;
          end;
      end;
    Dispose(R);
    EscN:=k;
    for i:=1 to k do
      with Pt[i] do
      begin EscX[i]:=ex; EscY[i]:=ey; EscWX[i]:=wx; EscWY[i]:=wy; EscPl[i]:=pl end;
  end;

{ 4.1.84: the database keeps the mass that was seen, not the one the player has set for planning }
procedure MassSwap;
  var i,m : int;
  begin
    if (TEnd=nil) or (TEnd^.data=nil) then Exit;
    for i:=1 to NUM_SHIPS do
      if (MassWas[i]<>0) and (TEnd^.data^.ship[i]<>nil) then
      begin
        m:=TEnd^.data^.ship[i]^.mass;
        TEnd^.data^.ship[i]^.mass:=MassWas[i]-2;
        MassWas[i]:=m+2;
      end;
  end;

{ 4.1.29: a foreign ship on the same place (it could intercept or tow) }
function EnemyHere (n:int) : int;
  var sh,o : sptr;
      i : int;
  begin
    EnemyHere:=0;
    sh:=TTurn^.data^.ship[n];
    if sh=nil then Exit;
    for i:=1 to NUM_SHIPS do
    begin
      o:=TTurn^.data^.ship[i];
      if (i<>n) and (o<>nil) and (o^.owner<>player) and (o^.owner>0) and
         (o^.x=sh^.x) and (o^.y=sh^.y) and (o^.when=TTurn^.turn) then begin EnemyHere:=i; Exit end;
    end;
  end;

{ 4.1.29: planets.nu "hardenedmines\": fighters cannot sweep mines of the Robots }
function HardenedMines (mineowner:int) : boolean;
  begin
    HardenedMines:=ADDON.NU and (mineowner>=1) and (mineowner<=11) and
                   (Race[mineowner]=9) and NuSetOn('hardenedmines');
  end;

procedure ChangeData (xt:xtype; n:int);
  begin
    dec(n);
    Changed[xt,n div 8]:=Changed[xt,n div 8] or (1 shl (n and 7));
    DataChg:=Yes;
    if not SimActive then ExtFeatChangeDataHook(xt, n+1);   {4.1.48}
  end;

{ 4.1.48 }
function SimBlock : boolean;
  begin
    SimBlock:=SimActive;
    if not SimActive then Exit;
    SetViewPort(0,0,639,479,ClipOn);
    Clear(0,468,479,479);
    SetColor(LightRed);
    OutTextXY(0,468,'Simulation: not here - = goes back. (key)');
    ReadKey;
    Clear(0,468,479,479);
  end;

function SimRiskOf (id:int) : int;
  begin
    SimRiskOf:=-1;
    if SimActive and (SimRisk<>nil) and (id>=1) and (id<=NUM_SHIPS) then SimRiskOf:=SimRisk^[id];
  end;

function IfChanged (xt:xtype; n:int) : boolean;
  begin
    dec(n);
    IfChanged:=(Changed[xt,n div 8] and (1 shl (n and 7)) <> 0);
  end;

{$IFDEF VPACC}
function IsShipFunc3 (const sh:SRec; a,b,c:int):boolean;
  var omask,xmask,i:int;
  begin
    if (sh.ship_id > 0) and (sh.ship_id <= NUM_SHIPS) then begin
      { do we know the hull? }
      if sh.hull > 0 then begin
        if sh.owner > 0 then omask := 1 shl sh.owner else omask := -1;
        i := ShipExperience(sh.ship_id);
        if i >= 0 then xmask := 1 shl i else xmask := -1;
        if HullDoes(sh.hull, a, b, c, omask, xmask, hf_NoNewShips) then begin
          IsShipFunc3 := true;
          Exit;
        end;
      end;
      { just ask whether it has a ship-specific function }
      IsShipFunc3 := ShipDoes(sh.ship_id, a, b, c);
    end else begin
      IsShipFunc3 := false;
    end;
  end;

{ check whether ship has a function }
function IsShipFunc (const sh:SRec; f:HullFuncs):boolean;
  begin
    IsShipFunc := IsShipFunc3(sh, int(f), -1, -1);
  end;

procedure EnumNewShipFunctions(var qr:THullFuncQueryResult; hull:int);
  var player_ :int;
  begin
    if player>20 then player_ := player-20 else player_ := player;
    qr.count := EnumHullfuncsForHull(hull, nil, 0, 1 shl player_, -1, hf_NoRacialAbilities);
    if qr.count<>0 then begin
      qr.data := Malloc(qr.count * SizeOf(THullFunction));
      if qr.data=nil then qr.count := 0
                     else EnumHullfuncsForHull(hull, qr.data, 0, 1 shl player_, -1, hf_NoRacialAbilities);
    end;
  end;

procedure EnumExistingShipFunctions(var qr:THullFuncQueryResult; sh:sptr; all:boolean);
  var q : THullFuncSelection;
      i : int;
  begin
    q.ship_id := sh^.ship_id;
    q.hull_id := sh^.hull;
    if (sh^.owner > 0) and not all then q.filter_owner_mask := 1 shl sh^.owner else q.filter_owner_mask := -1;
    i := ShipExperience(q.ship_id);
    if (i >= 0) and not all then q.filter_level_mask := 1 shl i else q.filter_level_mask := -1;
    if all then i:=0 else i:=hf_NoRacialAbilities;
    qr.count := EnumHullfuncs(q, nil, 0, i);
    if qr.count<>0 then begin
      qr.data := Malloc(qr.count * SizeOf(THullFunction));
      if qr.data=nil then qr.count := 0
                     else EnumHullfuncs(q, qr.data, 0, i);
    end;
  end;

procedure FreeShipFuncQueryResult(var qr:THullFuncQueryResult);
  begin
    if qr.count<>0 then FreeMem(qr.data, qr.count * SizeOf(THullFunction));
  end;

{$ELSE}
function IsHullFunc (h:byte; f:HullFuncs) : int;
  var i : int;        { returns # of (h,f) pair in HullFunc }
  begin
    IsHullFunc:=0;
    for i:=1 to HullFN do
      if word(HullFunc^[i])=word(h)+(word(ord(f)) shl 8) then
      begin IsHullFunc:=i; Exit end;
  end;

{ check whether ship has a function }
function IsShipFunc (const sh:SRec; f:HullFuncs):boolean;
  begin
    IsShipFunc := (IsHullFunc(sh.hull, f) <> 0);
  end;
{$ENDIF}

{ Real owner of a ship }
function RealShipOwner(sid:int):int;
begin
  if (rcflags[sid]<>0) and (rcflags[sid]<>255)
   then RealShipOwner:=rcflags[sid]
   else RealShipOwner:=TTurn^.data^.ship[sid]^.owner;
end;

function IsAllied(bit:int;r1,r2:int):boolean;
begin
   if ((r1=r2) or (alliance[bit,r1,r2]=3)) then begin
      IsAllied:=TRUE;
      Exit;
   end;
   if ((alliance[4,r1,r2]>0) and
       ((alliance[bit,r1,r2]=2) or ((alliance[bit,r1,r2]>0) and (alliance[bit,r2,r1]>0)))) then
      IsAllied:=TRUE
   else
      IsAllied:=FALSE;
end;

{4.1.73: chunnel rules per host.  Derived from PCC2ng (C) Stefan Reuther & contributors
  (PCC II License): game/map/chunnelmission.cpp, game/hostversion.cpp.
  PHost: initiator needs 51 kt fuel, distance >= MinimumChunnelDistance, another owner only with
  AllowAlliedChunneling and a full ship alliance both ways.  THost: 50 kt, the host compares
  ERND(Sqrt(d2))>=100, i.e. d2>=9901, same owner only.  planets.nu: as before.}
function ChunnelMinFuel : int;
begin
  if PHOST and not Addon.NU then ChunnelMinFuel:=51 else ChunnelMinFuel:=50;
end;

function ChunnelDistOK (d2:long) : boolean;
begin
  if (not PHOST) and (not Addon.NU) then ChunnelDistOK:=d2>=9901
  else ChunnelDistOK:=d2>=long(MinimumChunnelDistance)*long(MinimumChunnelDistance);
end;

function ChunnelOwnerOK (o1,o2:int) : boolean;
begin
  if o1=o2 then ChunnelOwnerOK:=True
  else if PHOST and not Addon.NU then
  begin
    if (not AllowAlliedChunneling) or (o1<1) or (o1>NUM_RACES) or (o2<1) or (o2>NUM_RACES) then
      ChunnelOwnerOK:=False
    else if (o1=player) or (o2=player) then     { the own alliances are known from UTIL.DAT }
      ChunnelOwnerOK:=(alliance[0,o1,o2]>=2) and (alliance[0,o2,o1]>=2)
    else ChunnelOwnerOK:=True;                   { two other races: not known, as before }
  end
  else ChunnelOwnerOK:=PHOST and AllowAlliedChunneling;   { THost: never; planets.nu: unchanged }
end;

function ControlPosition(xt:xtype; id:int):long;
begin
  if (xt=Sh) and (id>500) then {4.0: layout of the control file, not the planet count}
   ControlPosition := (1499+id)*4
  else
   ControlPosition := int(xt)*2000+(id-1)*4;
end;

{$IFOPT N-}
{ round to nearest or even. In IEEE FP mode, Turbo's "Round" already does
  what we want, but not in 48-bit-FP mode }
function  Round(n : real):long;
var  res : long;
begin
  res := System.Round(n);
  if odd(res) and (res - n = 0.5) then dec(res);
  Round := res;
end;
{$ENDIF}

function UnderTow (id:int) : int;       { tower's id or 0 }
  var   i       : int;
        h0,h1   : sptr;
  begin
    UnderTow:=0;
    h0:=TTurn^.data^.ship[id];
    if (h0=NIL) or (h0^.when<>turn) then Exit;
    for i:=1 to NUM_SHIPS do
    begin
      h1:=TTurn^.data^.ship[i];
      if (i<>id) and (h1<>nil) and (h1^.when=turn) and
         (h1^.mission=7) and (h1^.tow_ship=id) and
         (h0^.x=h1^.x) and (h0^.y=h1^.y) then
        begin UnderTow:=i; Exit end;
    end;
  end;


function InGravityWell(pid:int;x,y:int):boolean;
var xx,yy:int;
begin
  xx:=TTurn^.data^.xyplan[pid,1];
  yy:=TTurn^.data^.xyplan[pid,2];
  InGravityWell:=((x=xx) and (y=yy)) or (not NuPlanetoid(pid)) and ((RoundWells and {4.1.4}
                  (Distance2(x,y,xx,yy)<=GravityRange*GravityRange)) or
                  ((not RoundWells) and
                  (Abs(x-xx)<=GravityRange) and (Abs(y-yy)<=GravityRange)))
end;
function NextTurnOnPlanet(pid:int;sid:int;speed:int):boolean;
var s:sptr;
    x,y,d:int;
begin
  s:=TTurn^.data^.ship[sid];
  if ((s<>NIL) and (s^.when=today)) then begin
    if (speed<0) then speed:=s^.warp;
    speed:=speed*speed;
    d:=Round(sqrt(s^.wx*s^.wx+s^.wy*s^.wy));
    if (d<=speed) then begin
      x:=s^.x+s^.wx;
      y:=s^.y+s^.wy;
    end else begin
      x:=s^.x+round(long(s^.wx)*speed/d);
      y:=s^.y+round(long(s^.wy)*speed/d);
    end;
    NextTurnOnPlanet:=InGravityWell(pid,x,y)
  end else
    NextTurnOnPlanet:=FALSE
end;

function  ShipID(p:sptr):integer;
var i:integer;
begin
  if p=NIL then ShipID:=0
  else begin
    for i:=1 to NUM_SHIPS do
      if (TTurn^.data^.ship[i]=p) then begin
        ShipID:=i;
        exit;
      end;
  end;
  ShipID:=0;
end;
function  PlanetID(p:pptr):integer;
var i:integer;
begin
  if p=NIL then PlanetID:=0
  else begin
    for i:=1 to NUM_PLANETS do
      if (TTurn^.data^.planet[i]=p) then begin
        PlanetID:=i;
        exit;
      end;
  end;
  PlanetID:=0;
end;

{ The following functions copied from PCC: }
{ Get cost of a starbase }
PROCEDURE GetBaseCost(player : INTEGER; VAR c:TFullPrice);
BEGIN
  IF StarbaseCostSet THEN BEGIN
    IF (player > 0) AND (player <= 11) THEN c := StarbaseCost[player]
                                       ELSE c := StarbaseCost[1]
  END ELSE BEGIN
    c.MC := 900;
    c.Tri := 402;
    c.Dur := 120;
    c.Mol := 340;
    c.Supplies := 0;
  END;
END;

{ Get cost of a fighter }
PROCEDURE GetFighterCost(player : INTEGER; VAR c:TFullPrice);
BEGIN
  IF BaseFighterCostSet THEN BEGIN
    IF (player > 0) AND (player <= 11) THEN c := BaseFighterCost[player]
                                       ELSE c := BaseFighterCost[1]
  END ELSE BEGIN
    c.MC := 100;
    c.Tri := 3;
    c.Dur := 0;
    c.Mol := 2;
    c.Supplies := 0;
  END;
END;

{ Get cost of a fighter on ship }
PROCEDURE GetShipFighterCost(player : INTEGER; VAR c:TFullPrice);
BEGIN
  IF ShipFighterCostSet THEN BEGIN
    IF (player > 0) AND (player <= 11) THEN c := ShipFighterCost[player]
                                       ELSE c := ShipFighterCost[1]
  END ELSE BEGIN
    c.MC := 0;
    c.Tri := 3;
    c.Dur := 0;
    c.Mol := 2;
    c.Supplies := 5;
  END;
END;

{ Get cost of a "free" fighter }
PROCEDURE GetFreeFighterCost(player : INTEGER; VAR c:TFullPrice);
BEGIN
  IF FreeFighterCostSet THEN BEGIN
    IF (player > 0) AND (player <= 11) THEN c := FreeFighterCost[player]
                                       ELSE c := FreeFighterCost[1]
  END ELSE BEGIN
    c.MC := 0;
    c.Tri := 3;
    c.Dur := 0;
    c.Mol := 2;
    c.Supplies := 0;
  END;
END;

{ Get maximum allowed fighters on a base }
FUNCTION GetMaxFightersOnBase(player : INTEGER):INTEGER;
BEGIN
  IF (player>0) AND (player<=11) THEN BEGIN
    GetMaxFightersOnBase := MaximumFightersOnBase[player];
  END ELSE BEGIN
    GetMaxFightersOnBase := 60;
  END;
END;

{ Get maximum allowed defense on a base }
FUNCTION GetMaxDefenseOnBase(player : INTEGER):INTEGER;
BEGIN
  IF (player>0) AND (player<=11) THEN BEGIN
    GetMaxDefenseOnBase := MaximumDefenseOnBase[player];
  END ELSE BEGIN
    GetMaxDefenseOnBase := 200;
  END;
END;

function PlanetIdOf (p:pptr) : int;
  var i : int;
  begin
    PlanetIdOf:=0;
    if p=nil then Exit;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if planet[i]=p then begin PlanetIdOf:=i; Exit end;
  end;

function NuAdvOn (n:int) : boolean;
  begin
    NuAdvOn:=Addon.NU and (n>=0) and (n<=255) and NuAdv[n];
  end;

function NuQuantumShown (b:bptr) : boolean;
  begin
    NuQuantumShown:=No;
    if not Addon.NU then Exit;
    if (Race[player]=1) and (NuSetOn('quantumtorpedos') or not NuInfo) then NuQuantumShown:=Yes   { without VPA64NU.INI: assume yes }
    else if b<>nil then NuQuantumShown:=(b^.LL[11]>0) or (b^.TT[11]>0);
  end;

function NuPlanetoid (id:int) : boolean;
  begin
    NuPlanetoid:=Addon.NU and (id>=1) and (id<=NuMaxPlan) and (NuDebris[id]>0);
  end;

{ planets.nu client: 0 clans, 500 with a mining station; the hot/cold world
  rules of Fury, Robots, Rebels and Colonies still apply where the planetoid
  has a temperature }
function NuPlanetoidMaxFor (id,r:int) : long;       {4.1.80: r = race; also for a planetoid nobody owns yet}
  var m : long;
      p : pptr;
  begin
    m:=0;
    if TTurn^.data^.base[id]<>nil then m:=500;
    p:=TTurn^.data^.planet[id];
    if (p<>nil) and (p^.climate>=0) and (p^.climate<=100) then
    begin                               { climate = 100 - temperature }
      if (r in [4,9,10,11]) and (100-p^.climate>80) and (m<60) then m:=60;
      if (r=10) and (100-p^.climate<=19) then m:=90000;
    end;
    NuPlanetoidMaxFor:=m;
  end;

function NuPlanetoidMaxClans (id:int) : long;
  var p : pptr;
      r : int;
  begin
    p:=TTurn^.data^.planet[id];
    r:=0;
    if (p<>nil) and (p^.owner>=1) and (p^.owner<=NUM_RACES) then r:=Race[p^.owner];
    NuPlanetoidMaxClans:=NuPlanetoidMaxFor(id,r);
  end;

{ 4.1.80: planets.nu client: every turn above the limit costs 1 supply and 1 more for
  each 400 clans too many; each 4 supplies left feed a clan; a tenth of the rest dies }
procedure NuOverpop (clans,limit,suppl:long; var die,eaten:long);
  var rem : long;
  begin
    die:=0; eaten:=0;
    if clans<=limit then Exit;
    eaten:=1+((clans-limit+9) div 10) div 40;
    rem:=suppl-eaten; if rem<0 then rem:=0;
    if eaten>suppl then eaten:=suppl;
    if eaten<0 then eaten:=0;
    limit:=limit+(rem+2) div 4;
    if clans>limit then die:=(clans-limit+9) div 10;
  end;

{ 4.1.14: the kind of the starbase of a planet. c2nu 0.4.17 tells it for the
  bases that exist; for a base that is not built yet it follows from the place:
  a planetoid gets a mining station, a planet inside the radiation of a star
  cluster a radiation shielded base (not for the Robots, they are immune). }
{ 4.1.16: randmax.ini of the game directory.  Three sections, divided by lines
  of stars; the second holds one line per planet: number, orders, remark.
  A remark that begins with "#fest" fixes the line for Randgen64. }
const RmxPid    : int = -1;          { last planet asked for }
      RmxOrd    : string = '';
      RmxFest   : boolean = No;
      RmxFound  : boolean = No;

function RmxLineId (const line:AnsiString) : long;
  var i : int;
      n : long;
  begin
    RmxLineId:=-1;
    i:=1; n:=0;
    while (i<=Length(line)) and (line[i] in ['0'..'9']) do
    begin
      n:=n*10+Ord(line[i])-48; Inc(i);
      if n>99999 then Exit;
    end;
    if (i>1) and ((i>Length(line)) or (line[i] in [' ',#9])) then RmxLineId:=n;
  end;

function RmxStars (const line:AnsiString) : boolean;
  begin
    RmxStars:=Copy(line,1,3)='***';
  end;

procedure RmxSplit (const line:AnsiString; var ord,rem:AnsiString);    { orders without the number / remark without its sign }
  var i,a,b : int;
  begin
    i:=1;
    while (i<=Length(line)) and (line[i] in ['0'..'9']) do Inc(i);
    ord:=Copy(line,i,Length(line)); rem:='';
    a:=Pos('#',ord); b:=Pos(';',ord);
    if (a=0) or ((b>0) and (b<a)) then a:=b;
    if a>0 then begin rem:=Copy(ord,a+1,Length(ord)); ord:=Copy(ord,1,a-1) end;
    while (Length(ord)>0) and (ord[1] in [' ',#9]) do Delete(ord,1,1);
    while (Length(ord)>0) and (ord[Length(ord)] in [' ',#9]) do Delete(ord,Length(ord),1);
    while (Length(rem)>0) and (rem[1] in [' ',#9]) do Delete(rem,1,1);
  end;

function RmxGet (pid:int; var orders:string; var fest:boolean) : boolean;
  var t        : text;
      line,o,r : AnsiString;
      sec      : int;
  begin
    if pid<>RmxPid then
    begin
      RmxPid:=pid; RmxFound:=No; RmxOrd:=''; RmxFest:=No;
      {$I-}
      Assign(t,addir+'randmax.ini'); Reset(t);
      if IOResult=0 then
      begin
        sec:=1;
        while (not Eof(t)) and (sec<=2) do
        begin
          ReadLn(t,line);
          if IOResult<>0 then Break;
          if RmxStars(line) then Inc(sec)
          else if (sec=2) and (pid>0) and (RmxLineId(line)=pid) then
          begin
            RmxSplit(line,o,r);
            RmxOrd:=Copy(o,1,80);
            RmxFest:=(LowerCase(Copy(r,1,4))='keep') or (LowerCase(Copy(r,1,4))='fest');   { "fest": 4.1.16 }
            RmxFound:=Yes;
            Break;
          end;
        end;
        Close(t);
        if IOResult=0 then ;
      end;
      {$I+}
    end;
    orders:=RmxOrd; fest:=RmxFest;
    RmxGet:=RmxFound;
  end;

{ writes the line of the planet; everything else in the file stays as it is.
  The old file is kept as randmax.vpa until the new one is complete. }
procedure RmxPut (pid:int; const orders:string; fest:boolean);
  var t,u      : text;
      line,o,r,nl : AnsiString;
      sec      : int;
      done     : boolean;
      ids      : string[8];
  procedure NewLine;
    begin
      Str(pid,ids);
      while Length(ids)<3 do ids:='0'+ids;
      nl:=ids+' '+orders;
      if (LowerCase(Copy(r,1,4))='keep') or (LowerCase(Copy(r,1,4))='fest') then
      begin
        Delete(r,1,4);
        while (Length(r)>0) and (r[1] in [' ',#9]) do Delete(r,1,1);
      end;
      if fest then begin nl:=nl+' #keep'; if r<>'' then nl:=nl+' '+r end
      else if r<>'' then nl:=nl+' # '+r;
    end;
  begin
    if SimBlock then Exit;      {4.1.48}
    if pid<=0 then Exit;
    RmxPid:=-1;
    {$I-}
    Assign(t,addir+'randmax.ini'); Reset(t);
    if IOResult<>0 then Exit;
    Assign(u,addir+'randmax.new'); Rewrite(u);
    if IOResult<>0 then begin Close(t); if IOResult=0 then ; Exit end;
    sec:=1; done:=No;
    while not Eof(t) do
    begin
      ReadLn(t,line);
      if RmxStars(line) then
      begin
        if (sec=2) and not done then
        begin
          r:=''; NewLine; WriteLn(u,nl); done:=Yes;
        end;
        Inc(sec);
        WriteLn(u,line);
      end
      else if (sec=2) and (not done) and (RmxLineId(line)=pid) then
      begin
        RmxSplit(line,o,r);
        NewLine; WriteLn(u,nl); done:=Yes;
      end
      else WriteLn(u,line);
    end;
    Close(t); Close(u);
    if (IOResult=0) and done then
    begin
      Assign(u,addir+'randmax.vpa'); Erase(u); if IOResult=0 then ;
      Assign(t,addir+'randmax.ini'); Rename(t,addir+'randmax.vpa');
      if IOResult=0 then
      begin
        Assign(u,addir+'randmax.new'); Rename(u,addir+'randmax.ini');
        if IOResult<>0 then
        begin                           { put the old file back }
          Assign(t,addir+'randmax.vpa'); Rename(t,addir+'randmax.ini');
          if IOResult=0 then ;
        end;
      end;
    end
    else begin
      Assign(u,addir+'randmax.new'); Erase(u); if IOResult=0 then ;
    end;
    {$I+}
  end;

function NuBaseTypeOf (pid:int) : int;
  begin
    NuBaseTypeOf:=0;
    if (not Addon.NU) or (pid<1) or (pid>NUM_PLANETS) or (pid>NuMaxPlan) then Exit;
    with TTurn^.data^ do
    begin
      if (NuBaseType[pid]>=0) and (base[pid]<>nil) then begin NuBaseTypeOf:=NuBaseType[pid]; Exit end;
      if NuPlanetoid(pid) then begin NuBaseTypeOf:=2; Exit end;
      if (planet[pid]<>nil) and (NuStN>0) then
        if (planet[pid]^.owner>=1) and (planet[pid]^.owner<=NUM_RACES) then
          if (Race[planet[pid]^.owner]<>9) and (NuRadiationAt(xyplan[pid,1],xyplan[pid,2])>0) then NuBaseTypeOf:=1;
    end;
  end;

function NuMaxBaseDef (pid,owner:int) : int;
  begin
    case NuBaseTypeOf(pid) of
      1 : NuMaxBaseDef:=250;
      2 : NuMaxBaseDef:=50;
      3 : NuMaxBaseDef:=300;
      else NuMaxBaseDef:=GetMaxDefenseOnBase(owner);
    end;
  end;

function NuMaxBaseFig (pid,owner:int) : int;
  begin
    case NuBaseTypeOf(pid) of
      1 : NuMaxBaseFig:=80;
      2 : NuMaxBaseFig:=20;
      3 : NuMaxBaseFig:=120;
      else NuMaxBaseFig:=GetMaxFightersOnBase(owner);
    end;
  end;

function BaseIdOf (b:bptr) : int;
  var i : int;
  begin
    BaseIdOf:=0;
    if b=nil then Exit;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if base[i]=b then begin BaseIdOf:=i; Exit end;
  end;

procedure PlanetoidBaseCost (p:pptr; var c:TFullPrice);
  begin
    if not Addon.NU then Exit;
    case NuBaseTypeOf(PlanetIdOf(p)) of
      2 : begin c.MC:=480; c.Tri:=242; c.Dur:=70; c.Mol:=160; c.Supplies:=0 end;
      1 : begin c.MC:=1100; c.Tri:=582; c.Dur:=145; c.Mol:=380; c.Supplies:=0 end;   {4.1.14: radiation shielded}
    end;
  end;

function PlanetCanBuildBase(p:pptr) : boolean;
var sbc : TFullPrice;
begin
  GetBaseCost(p^.owner, sbc);
  PlanetoidBaseCost(p, sbc); {4.1.1}
  PlanetCanBuildBase := (p^.funds+p^.supplies >= sbc.Supplies+sbc.MC)   
                    and (p^.supplies          >= sbc.Supplies)
                    and (p^.T                 >= sbc.Tri)
                    and (p^.D                 >= sbc.Dur)
                    and (p^.M                 >= sbc.Mol);
end;

function PlanetMayBuildBase(id:int) : boolean;
var sbc,rc : TFullPrice;
    j : int;
    p : pptr;
    s : sptr;
begin
  p := TTurn^.data^.planet[id];
  GetBaseCost(p^.owner, sbc);
  PlanetoidBaseCost(p, sbc); {4.1.1}
  rc.MC := p^.funds;
  rc.supplies := p^.supplies;
  rc.Tri := p^.T;
  rc.Dur := p^.D;
  rc.Mol := p^.M;
  for j := 1 to NUM_SHIPS do begin
    s:=TTurn^.data^.ship[j];
    if ((s<>NIL)) then begin
      if ((s^.owner=player) and (TTurn^.data^.xyplan[id,1]=s^.x) 
      and (TTurn^.data^.xyplan[id,2]=s^.y)) then begin
        inc(rc.Tri,s^.T); inc(rc.Dur,s^.D); inc(rc.Mol,s^.M);
        inc(rc.MC,s^.credits); inc(rc.supplies,s^.sup);                           
      end;
    end;
  end;
  PlanetMayBuildBase := (rc.Supplies+rc.MC      >= sbc.Supplies+sbc.MC)   
                    and (rc.Supplies            >= sbc.Supplies)
                    and (rc.Tri                 >= sbc.Tri)
                    and (rc.Dur                 >= sbc.Dur)
                    and (rc.Mol                 >= sbc.Mol);
end;


function PlanetCanBuildFighter(p:pptr) : boolean;
var sbc : TFullPrice;
begin
  GetFighterCost(p^.owner, sbc);
  PlanetCanBuildFighter := (p^.funds+p^.supplies >= sbc.Supplies+sbc.MC)
                    and (p^.supplies          >= sbc.Supplies)
                    and (p^.T                 >= sbc.Tri)
                    and (p^.D                 >= sbc.Dur)
                    and (p^.M                 >= sbc.Mol);
end;

procedure InitVPAData;
Begin
  Randomize;
  FillChar(Changed,SizeOf(Changed),0);
  FillChar(rcflags, Sizeof(rcflags), 0);
  FillChar(alliance, Sizeof(alliance), 0);
  New(MineExplosions);
  MineExplosions^.next:=NIL;
End;

{ return the highest warp that the engine can fly without
  consuming excessive fuel - within 120% of the norm }
function  GetSafeWarp(engineLevel: integer): integer;
var lWarp: long;
begin
  for lWarp:=9 downto 1 do begin
    if (Engines[engineLevel].burn[lWarp] <= lWarp*lWarp*120) then begin
      GetSafeWarp := lWarp;
      exit;
    end;
  end;
end;


{ return the optimal warp for a ship }
function  GetOptimalWarp(pShip: sptr): integer;
var                                                         
  lDummyShip: SRec;
  eta, fuel, warp,
  newEta, newFuel, i: integer;
begin
  if (not OptimizeFuel) then begin
    GetOptimalWarp := GetSafeWarp(pShip^.el);
    exit;
  end;
  
  if (pShip^.mission = 8) then begin { intercept }
    GetOptimalWarp := GetSafeWarp(pShip^.El);
    exit;
  end;

  Location(pShip^.x+pShip^.wx,pShip^.y+pShip^.wy);
  if (LocationPlanet = 0) then begin
    { destination is no planet }
    GetOptimalWarp := GetSafeWarp(pShip^.El);
    exit;
  end;
  
  { start with safe warp, go down if it saves fuel }
  lDummyShip := pShip^;
  lDummyShip.warp := getSafeWarp(lDummyShip.El);
  warp := lDummyShip.warp;
  CalcMovement(@lDummyShip,StdTowPtr(lDummyShip), fuel, eta);


  for i:=lDummyShip.warp-1 downto 1 do begin
    lDummyShip.warp := i;
    CalcMovement(@lDummyShip,StdTowPtr(lDummyShip), newFuel, newEta);
    if (newEta = eta) and (newFuel < fuel) then begin
       warp := i;
       fuel := newFuel;
    end;
  end;
  GetOptimalWarp := warp;
end;

{Unity Addon disassembles 100 Colos in 50 Supps - Called from different points - Quapla}
function Unity_Disassemble(Unity_Planet : pptr) : int;
var _tmp : int;
begin
  Unity_Disassemble:=0;
  with Unity_planet^ do begin
    if ((owner=6) and (fcode[1]='D') AND (fcode[2]='A') AND
       (fcode[3] in ['1','2','3','4','5','6','7','8','9' ])) then begin
      _tmp:=(ord(fcode[3])-ord('0'))*50;      
      if (_tmp>(colonists-(_tmp*2))) then Unity_Disassemble := colonists div 2 
      else Unity_Disassemble:=_tmp;
    end;
  end;
end;

procedure CutShipNames(var s : string);
  var ls  : byte absolute s;
  begin
      ls:=RLen(s);
      StrSubst(s,' CLASS','');
      StrSubst(s,' TORPEDO','');
      if ls>18 then begin
        StrSubst(s,' DEEP SPACE','');
        StrSubst(s,' BLOCKADE','');
        StrSubst(s,'EY SHIP','EYER');
        StrSubst(s,' VESSEL','ER');
        StrSubst(s,'BATTLE','B-');
        StrSubst(s,'NEUTRONIC','N.');
        StrSubst(s,'T FREIGHTER','T');
        StrSubst(s,'SUPER-','');
        StrSubst(s,' LIGHT','');
        if ls>18 then begin
            StrSubst(s,'CRUISER','CR.');
            StrSubst(s,'CARRIER','CARR.');
            StrSubst(s,'DESTROYER','DS.');
            StrSubst(s,'FRIGATE','FR.');
            StrSubst(s,'TRANSPORT','TR.');
            StrSubst(s,'BASESHIP','BS.');
            StrSubst(s,'SHIP','SH.');
        end;
      end;
      if ls>18 then ls:=18;
      while ls<18 do s:=s+' ';
  end;

{ 4.1.62: one line per start phase with the seconds since the first one }
const StartT0 : double = 0;
procedure StartLog (const what:string);
  var f : text;
      t : double;
      s : string[12];
  begin
    t:=SysUtils.Now*86400.0;
    Assign(f,'VPA64START.LOG');
    {$I-}
    if StartT0=0 then StartT0:=StartLogT0;     {4.1.73: same clock as TPCompat.EarlyLog}
    if StartT0=0 then begin StartT0:=t; Rewrite(f) end
    else begin Append(f); if IOResult<>0 then Rewrite(f) end;
    if IOResult<>0 then Exit;
    Str(t-StartT0:7:2,s);
    Writeln(f,s,' s  ',what);
    Close(f);
    {$I+}
    if IOResult<>0 then;
    if StartShow then
    begin
      SetViewPort(0,0,GetMaxX,GetMaxY,ClipOn);
      SetFillStyle(SolidFill,Black); Bar(0,460,479,479);
      SetColor(LightGray); OutTextXY(4,466,'VPA64 starting: '+what+' ...');
    end;
  end;


{ ---- 4.1.73 (a2): PHost options per player ---- }
function PlCfg (const a:IArr11; sc:longint; pl:int) : longint;
  begin
    if PHOST and not Addon.NU and (pl>=1) and (pl<=11) then PlCfg:=a[pl] else PlCfg:=sc;
  end;

{ 4.1.85: planets.nu can have a race more than once: the number of a player is no longer his race.
  THost and PHost: unchanged, the number itself. }
function NuR (o:int) : int;
  begin
    if Addon.NU and (o>=1) and (o<=NUM_RACES) then NuR:=Race[o] else NuR:=o;
  end;

function PlOwn (const a:IArr11) : longint;
  begin
    if (player>=1) and (player<=11) then PlOwn:=a[player] else PlOwn:=a[1];
  end;

{ ---- 4.1.73 (a2): battle order, derived from PCC2ng game/battleorderrule.cpp and
  game/spec/friendlycodelist.cpp (isNumeric), (C) Stefan Reuther & contributors ---- }
function FCodeNumeric (const fc:fcstr; var n:int) : boolean;
  var   i,e,a   : int;
        neg,ph  : boolean;
  begin
    FCodeNumeric:=False; n:=1000;
    ph:=PHOST and not Addon.NU;
    i:=1; e:=3;
    if ph and ((PHOSTver='') or (PHOSTver>='4.0h') or ((PHOSTver<'4') and (PHOSTver>='3.4j'))) then
    begin                                       { space padded codes (PHost 4.0h, 3.4j) }
      while (e>=1) and (fc[e]=' ') do dec(e);
      while (i<=e) and (fc[i]=' ') do inc(i);
      if i>e then Exit;
    end;
    neg:=No;
    if ph and ((PHOSTver='') or (PHOSTver>='2.9')) and (fc[i]='-') then
    begin                                       { negative codes (PHost 2.9) }
      neg:=Yes; inc(i);
      if i>e then Exit;
    end;
    a:=0;
    while i<=e do
    begin
      if not (fc[i] in ['0'..'9']) then Exit;
      a:=a*10+ord(fc[i])-ord('0');
      inc(i);
    end;
    if neg then n:=-a else n:=a;
    FCodeNumeric:=True;
  end;

function ShipBattleOrder (const fc:fcstr; kill,armed,enemy,fuel:boolean) : int;
  var   n       : int;
  begin
    if not FCodeNumeric(fc,n) then n:=1000;
    if PHOST and not Addon.NU then
    begin
      if n=1000 then
        if kill then n:=1000 else if armed then n:=1002 else n:=1004;
    end
    else begin
      if not fuel then n:=1000;
      if n=1000 then
      begin
        if not kill then inc(n,10);
        if not enemy then inc(n,5);
      end;
    end;
    ShipBattleOrder:=n;
  end;

function PlanetBattleOrder (const fc:fcstr; defense:boolean) : int;
  var   n       : int;
  begin
    PlanetBattleOrder:=-1;
    if not (PHOST and not Addon.NU) then Exit;
    if (fc='ATT') or (fc='NUK') then n:=0
    else if not FCodeNumeric(fc,n) then
      if defense then n:=1001 else n:=1003;
    PlanetBattleOrder:=n;
  end;

function PlanetBattleOrderAt (x,y:int) : int;
  var   i       : int;
  begin
    PlanetBattleOrderAt:=-1;
    if (TTurn=nil) or not (PHOST and not Addon.NU) then Exit;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (xyplan[i,1]=x) and (xyplan[i,2]=y) and (x<>-1) then
        begin
          if (planet[i]<>nil) and (planet[i]^.fcode<>#$FF#$FF#$FF) and (planet[i]^.defense>=0) then
            PlanetBattleOrderAt:=PlanetBattleOrder(planet[i]^.fcode,planet[i]^.defense>0);
          Exit;
        end;
  end;

{ the key of the ship list "battle order" (lower first):
  PHost: numeric friendly code 1000+fc (blue: before the planet at this place,
  green: after it), Kill mission 2000+id, armed 3000+id, unarmed 4000+id (as
  the host: 1000/1002/1004), no fuel 5000+id;
  THost: as before, but only three digits 000..999 are numeric (no sign) }
procedure BattleOrderSortKey (s:sptr; var r:ShipSortRecord; pb:int);
  var   fc      : int;
        armed,kill,num : boolean;
  begin
    with s^ do
    if (fuel<>-1) and (mission<>-1) and (enemy<>-1) and (fcode<>#$FF#$FF#$FF) then
    begin
      armed:=(weapons>0) or (bays>0) or (launchers>0);
      kill:=(mission=4);
      num:=FCodeNumeric(fcode,fc) and (fc>=-99) and (fc<=999);
      if PHOST and not Addon.NU then
      begin
        if fuel<=0 then
        begin
          r.key:=r.id+5000; r.icon:=ICON_SHIP_NO_FUEL; r.color:=COLOR_SHIP_NO_FUEL;
        end
        else if num then
        begin
          r.key:=fc+1000;
          if not armed then begin r.icon:=ICON_SHIP_PASSIVE; r.color:=COLOR_SHIP_PASSIVE end
          else if ((pb>=0) and (fc<pb)) or ((pb<0) and (fc<0)) then
            begin r.icon:=ICON_SHIP_BEFORE_PLANET; r.color:=COLOR_SHIP_BEFORE_PLANET end
          else begin r.icon:=ICON_SHIP_AFTER_PLANET; r.color:=COLOR_SHIP_AFTER_PLANET end;
        end
        else if kill then
          begin r.key:=r.id+2000; r.icon:=ICON_SHIP_NO_FC; r.color:=COLOR_SHIP_NO_FC end
        else if armed then
          begin r.key:=r.id+3000; r.icon:=ICON_SHIP_NO_FIGHT; r.color:=COLOR_SHIP_NO_FIGHT end
        else
          begin r.key:=r.id+4000; r.icon:=ICON_SHIP_PASSIVE; r.color:=COLOR_SHIP_PASSIVE end;
      end
      else if fuel<=0 then
        begin r.key:=r.id+5000; r.icon:=ICON_SHIP_NO_FUEL; r.color:=COLOR_SHIP_NO_FUEL end
      else if not armed then
        begin r.key:=r.id+4000; r.icon:=ICON_SHIP_PASSIVE; r.color:=COLOR_SHIP_PASSIVE end
      else if not ((mission=4) or (enemy<>0)) then
        begin r.key:=r.id+3000; r.icon:=ICON_SHIP_NO_FIGHT; r.color:=COLOR_SHIP_NO_FIGHT end
      else if num then
        begin r.key:=fc+1000; r.icon:=ICON_SHIP_AFTER_PLANET; r.color:=COLOR_SHIP_AFTER_PLANET end
      else
        begin r.key:=r.id+2000; r.icon:=ICON_SHIP_NO_FC; r.color:=COLOR_SHIP_NO_FC end;
    end
    else r.key:=r.id+6000;                     { enemy ships }
  end;

end.
