//////////////////////////////////////////////////////////////////////////
// This file is protected by the GPL. To find out more read licence.txt
// that accompanies this file.
//////////////////////////////////////////////////////////////////////////
// History (to find out the exact history read randgen.doc):
//  File originally made by Thomas Voigt
//  Modified by Hantig Dacian - see randgen.doc for details
//////////////////////////////////////////////////////////////////////////

// version tracking variable
// please add a new line for every person that modifies this version of Randgen
#define  VER	"RANDGEN - originally made by Thomas Voigt. Current version:\n"\
                "RANDGEN v1.4.11 released on Oct/28/2004\n (by Hantig Dacian)"

#define  NOFACT      170  // if the number of MC per % exceeds this value
                          // randgen will try to build few factories

#define  MINTAX       40  // reduce mines if tax per % exceeds this number

#define  TaxRevenue		100  // the percent from the taxes all races (except Feds) will receive ...
#define  TaxRevenueFeds	200  // the percent from the taxes Feds will receive ...

#define  MiningRate			100  // the percent from the minerals mined all races (except Feds and Lizards) will receive ...
#define  MiningRateLizards	200  // the percent from the minerals mined Lizards will receive ...
#define  MiningRateFeds		 70  // the percent from the minerals mined Feds will receive ...

#define  MINETURN     20  // number of turns to mine out a planet

#define  GROWTURNS    30  // turns to reach max. pop. in calculation

#define  MINNAT     1  // minimum native number for taxation

#define  GROWTAX       3  // tax with growth method if the safetax is higher

#define  MaxTaxationIncome	5000	// the maximum amount of money allowed from a planet on one turn

#define  SafeTaxRate	70	// the intended happiness when safe taxing instead of growing the natives

#define  DoNotHide		0	// Do not try to make the structures in order to hide the planet
#define  HideScan		1	// hide the planets from scan
#define  HideBioscan	2	// hide the planets from bioscan

#define  TransUraniumRate 5 // default value

////const double PI=3.1415926535897932384626433832795; // value of the PI
const double PI=3.14; // value of the PI


#include <stdio.h>
#include <stdlib.h>
#include <ctype.h>
#include <errno.h>
#include <string.h>

#ifdef __MSDOS__
#include <dir.h>
#endif

#include <math.h>
#include "vgap.h" 
#include "vgapdata.h"


#define max(a,b)    (((a) > (b)) ? (a) : (b))
#define min(a,b)    (((a) < (b)) ? (a) : (b))


typedef enum {NoTax=0, Safetax, Growth} TaxMethod_Type;

typedef struct
{
    Int16           mFactories,
                    mMines,
                    mDefense;
    TaxMethod_Type  mTaxMethod;
    Int16           mDesiredHappiness;
	TaxMethod_Type  mColTaxMethod;
	Int16			mColDesiredHappiness;
}
Randmax_Struct;

planetdata pdata;

short      player        =   0;

int        newini        =   0,
           hide			 =   DoNotHide,
           defense       =  21,
           miningrate    =  -1,    /* default */
           taxrate       =  -1,    /* default */
           nofact        = NOFACT,
           mintax        = MINTAX,
           gMineTurns    = MINETURN,
           growturns     = GROWTURNS,
           growtax       = GROWTAX,
		   maximumTaxationIncome = MaxTaxationIncome,
		   safeTaxInsteadOfGrowthTaxRate = SafeTaxRate,
		   forceSafeTaxInsteadOfGrowth = 0,
           transUraniumRate = TransUraniumRate;

Boolean    gUpdate       = True,
           gForcedUpdate = False;

char       gCommentChar  = ';';
