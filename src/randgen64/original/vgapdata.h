//////////////////////////////////////////////////////////////////////////
// This file is protected by the GPL. To find out more read licence.txt
// that accompanies this file.
//////////////////////////////////////////////////////////////////////////
// History (to find out the exact history read randgen.doc):
//  File originally made by Thomas Voigt
//  (Not Modified since then)
//////////////////////////////////////////////////////////////////////////

#ifndef _VGAPDATA_H_
#define _VGAPDATA_H_

#include "stdtyp.h"

/*
some constants
*/

/* We use 'static const' for type-safe usage whenever possible but we
 * must use '#define' when the value is also to be used as an initializer
 */
#define 		   RACE_NR		 11    /* Number of races */
#define 		   SHIP_NR		500    /* Max number of ships */
#define 		   PLANET_NR	500    /* Number of planets */
#define 		   BASE_NR		500    /* Max number of bases */
static const Uns16 MINE_NR	  = 500;   /* Max number of mines */
#define            HULL_NR      105    /* Number of hulls in HULLSPEC.DAT */
#define            ENGINE_NR      9    /* Number of engines in ENGSPEC.DAT */
#define            BEAM_NR       10    /* Number of beams in BEAMSPEC.DAT */
#define            TORP_NR       10    /* Number of torps in TORPSPEC.DAT */

#define 	LONGNAME_SIZE		 30    /* Length of full race name */
#define 	SHORTNAME_SIZE		 20    /* Length of short race name */
#define 	ADJECTIVE_SIZE		 12    /* Length of race adjective */
#define     RACENAME_RACE_SIZE   (LONGNAME_SIZE+SHORTNAME_SIZE+ADJECTIVE_SIZE)
#define     RACENAME_SIZE        (RACENAME_RACE_SIZE*RACE_NR)
									   /* Size of RACE.NM file */

static const Uns16 RACEHULLS		=	20; /* Max number of hulls per race */
#define            MAX_SPEED             9  /* Max warp speed on a ship */
#define            MAX_BEAMS            20  /* Max number of beams on a ship */
#define            MAX_TUBES            20  /* Max number of tubes on a ship */
#define            MAX_BAYS             20  /* Max number of bays on a ship */
#define            MAX_PLANET_BAYS      50  /* max number of bays on a planet/SB */
static const Uns16 MAX_BASE_DEFENSE =  200; /* Max defences for a base */
static const Uns16 MAX_BASE_FIGHTERS=	60; /* Max fighters for a base */
static const Uns16 MAX_TECH 		=	10; /* Max tech level */
static const Uns16 MAX_DENSITY		=  100; /* Max mineral density in a planet */
static const Int16 MAX_HAPPY		=  100; /* Max happiness for colonists and natives */
static const Int16 MIN_HAPPY		= -300; /* Min happiness for colonists and natives */
static const Int16 MAX_COORDINATE	=10000; /* coordinate limits given by planets.exe */
static const Int16 MIN_COORDINATE	=	 0; /* ...defined as int for limiting */
static const Uns16 MAX_SHIP_CREDITS =10000; /* max credits allowed on a ship */
static const Uns16 MAX_WORMHOLES    = 100;  /* maximum supported wormholes */
static const Uns16 MAX_MINES        =      700;   /* sqrt(249800) + 200 */
static const Uns16 MAX_FACTORIES    =      600;   /* sqrt(249900) + 100 */
static const Uns16 MAX_DEFENSE      =      550;   /* sqrt(249950) +  50 */
static const Uns32 MAX_POPULATION   = 25000000UL;
static const Uns16 MAX_TAX          =      100;
static const Uns16 MAX_TEMP         =      100;

static const Uns16 PLANET_SIZE		=	85; /* size of Planet_Struct in PDATA.HST */
static const Uns16 BASE_SIZE		=  156; /* size of Base_Struct in BDATA.HST */
static const Uns16 SHIP_SIZE		=  107; /* size of Ship_Struct in SHIP.HST */
static const Uns16 MINE_SIZE		=	12; /* size of Mine_Struct in MINES.HST */
static const Uns16 TURNTIME_SIZE    =   20; /* size of Turntime_Struct in NEXTTURN.HST */
static const Uns16 HULLSPEC_SIZE	=	60; /* size of Hullspec_Struct in HULLSPEC.DAT */
static const Uns16 ENGSPEC_SIZE 	=	66; /* size of Engspec_Struct in ENGSPEC.DAT */
static const Uns16 TORPSPEC_SIZE	=	38; /* size of Torpspec_Struct in TORPSPEC.DAT */
static const Uns16 BEAMSPEC_SIZE	=	36; /* size of Beamspec_Struct in BEAMSPEC.DAT */
static const Uns16 TRUEHULL_SIZE	=  440; /* Number of races * RACEHULLS * sizeof(Uns16) */
#define 		   PLANETNAME_SIZE		20	/* size of a record in PLANET.NM */
static const Uns16 VCR_SIZE         =  100; /* size of a Vcr_Struct record */
static const Uns16 SHIPXY_SIZE      =    8; /* size of a record in SHIPXY.DAT */
static const Uns16 XYPLAN_SIZE		=	 6; /* size of a record in XYPLAN.DAT */
static const Uns16 BASEORDER_SIZE   =   14; /* size of BaseOrder_Struct in AUXDATA.HST */
static const Uns16 GEN_SIZE_MIN     =  288; /* minimum size of GEN.HST */
static const Uns16 GEN_SIZE_MAX     =  450; /* maximum size of GEN.HST */
static const Uns16 EXT_MESSAGE_SIZE =    8; /* size of ExtMessage_Struct */

#define TURN_HEADER_SIZE 28     /* size of Header_Struct */
#define TURN_END_SIZE    256    /* size of TurnEnd_Struct */

/* The order here is important as it is used to index into arrays and as
   limits for loops. Don't change it. */
typedef enum {NEUTRONIUM=0, TRITANIUM=1, DURANIUM=2, MOLYBDENUM=3,
              COLONISTS=4, SUPPLIES=5, CREDITS=6, NumCargoTypes=7 }
CargoType_Def;

typedef enum {NoOwner=0, NoRace=0,
			  Federation=1,
			  Gorn=2, Lizards=2,
			  Romulans=3, Birdmen=3,
              Klingons=4,
			  Orions=5, Privateers=5,
			  Borg=6, Cyborg=6,
			  Tholians=7, Crystals=7,
			  Empire=8,
			  Cylons=9, Robots=9,
			  Rebels=10,
			  Colonies=11}
RaceType_Def;

typedef enum {NoNatives=0, Humanoid=1, Bovinoid=2, Reptilian=3, Avian=4,
			  Amorphous=5, Insectoid=6, Amphibian=7, Ghipsoldal=8,
			  Siliconoid=9, NumNativeTypes=9}
NativeType_Def;

typedef enum {NoGovm=0, Anarchy=1, PreTribal=2, EarlyTribal=3, Tribal=4,
			  Feudal=5, Monarchy=6, Representative=7, Participatory=8,
			  Unity=9, NumGovmTypes=9}
NativeGovm_Def;

typedef enum {NoMission=0, Exploration=1, MineSweep=2, LayMines=3, Kill=4,
			  SensorSweep=5, Colonize=6, Tow=7, Intercept=8, SpecialMission=9,
              Cloak=10, GatherNeutronium=11, GatherDuranium=12,
              GatherTritanium=13, GatherMolybdenum=14, GatherSupplies=15,
              NumShipMissions=15 }
ShipMission_Def;

typedef enum {NoBaseMiss=0, Refuel=1, MaxDefense=2, LoadTorps=3,
              UnloadFreighters=4, RepairBase=5, ForceSurrender=6}
BaseMission_Def;

typedef enum {FIX_MISSION=1, RECYCLE_MISSION=2}
BaseFixMission_Def;

typedef enum {ENGINE_TECH=0, HULL_TECH=1, BEAM_TECH=2, TORP_TECH=3}
BaseTech_Def;

/*************************************************************************
 host data
 *************************************************************************/

typedef struct
{
	RaceType_Def   Owner;
	Uns16		   Id;
	char		   FriendlyCode[3];
	Uns16		   Mines,
				   Factories,
				   Defense;
    Uns32          Cargo[7],      /* N, T, D, M, CLANS!!!, S, MC */
				   Core[4];
	Uns16		   Density[4],
				   ColTax,
				   NatTax;
	Int16		   ColHappy,
				   NatHappy;
	NativeGovm_Def Govm;
    Uns32          NativePopulation;        /* CLANS!!! */
	NativeType_Def NativeType;
    Uns16          Temp;                    /* Really, 100-temperature */
	Boolean 	   BuildBase;
}
Planet_Struct;

/* pdata.hst : Int16 <unknown>, Planet_Struct[500] planetdata */

typedef struct
{
	Uns16			Id;
	RaceType_Def	Owner;
	char			FriendlyCode[3];
	Uns16			Speed;
    Int16           Waypoint[2];            /* OFFSET from location */
    Uns16           Location[2];            /* x,y */
	Uns16			Engine,
					Hull,
					BeamType,
					BeamNumber,
					Bays,
					TorpType,
					Ammunition,
					TubeNumber;
	ShipMission_Def Mission;
	RaceType_Def	Enemy;				 /* primary enemy */
	Uns16			TowTarget,
					Damage,
					Crew,
					Colonists;
	char			Name[20];			 /* NO closing 0 !!! */
    Uns16           Cargo[5],            /* N, T, D, M, S */ /* NO CLANS!!! */
					Dump[6],			 /* N, T, D, M, C, S */
					DumpPlanet, 		 /* 0 for jettison */
					Transfer[6],		 /* N, T, D, M, C, S */
					TransferShip,
					InterceptTarget,
					Credits;
}
Ship_Struct;

/* ship.hst : Int16 <unknown>, Ship_Struct shipdata[500] */

typedef struct
{
	Uns16			  Id;
	RaceType_Def	  Owner;
	Uns16			  Defense,
					  Damage,
					  TechLevel[4],
					  Engines[9],
					  Hulls[20],
					  Beams[10],
					  Tubes[10],
					  Torps[10],
					  Fighters,
					  FixingShip;
   BaseFixMission_Def FixOrder;
   BaseMission_Def	  Order;
   Uns16			  ToBuild[7];  /* hull,eng,beam,#beams,torp,#torp,bla */
}
Base_Struct;

/* This enumeration defines the various positions in the ToBuild member
   of Base_Struct */

#endif /* _VGAPDATA_H_ */

