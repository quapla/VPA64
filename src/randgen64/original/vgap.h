//////////////////////////////////////////////////////////////////////////
// This file is protected by the GPL. To find out more read licence.txt
// that accompanies this file.
//////////////////////////////////////////////////////////////////////////
// History (to find out the exact history read randgen.doc):
//  File originally made by Thomas Voigt
//  (Not modified since then)
//////////////////////////////////////////////////////////////////////////

#ifndef _VGAP_H_
#define _VGAP_H_

#define boolean   short
#define true      1
#define false     0

#define shipnr    500
#define planetnr  500
#define basenr    500
#define minenr    500
#define hullnr    105
#define engnr       9
#define beamnr     10
#define torpnr     10
#define racenr     11
#define racehulls  20

#define plsize     85
#define basesize  156
#define shipsize  107
#define minesize   12
#define hspecsize  60
#define especsize  66
#define tspecsize  38
#define bspecsize  36
#define pnamesize  20
#define vcrsize   100
#define minesize   12

#define setupsize 302

typedef struct
{
    short          owner,
                   id;
	char   	       fc[3];
	short	  	   mines,
                   fact,
                   defense;
	long   	       mined[4],
                   clans,
                   suppl,
                   mc,
				   ground[4];
	short          density[4];
	short          coltax,
                   nattax,
                   colhappy,
                   nathappy,
                   govm;
	long           natives;
	short          nat_type,
                   temp;
	boolean        build_base;
}
vgaplanet;

typedef vgaplanet *planetptr;

/* pdata.hst : short <unknown>, vgaplanet[500] planetdata */





typedef struct
{
    short          id,
                   owner;
    char           fc[3];
	short          warp;
	short          waypoint[2],
                   location[2];          /* x,y */
	short          eng,
                   hull,
				   beamt,
                   beams,
                   bays,
                   torps,
                   fish,
                   tubes,
                   mission,
                   primen,
			       towed_ship,
                   damage,
                   crew,
                   settlers;
	char           name[20];
	short          cargo[5],	          /* fuel,trit,dur,moly,suppl  */
                   dump[7],               /* f,t,d,m,clans,suppl,planet */
				   transfer[7],           /* f,t,d,m,clans,suppl,ship */
                   intercept,
                   mc;
}
vgaship;

typedef vgaship *shipptr;

/* ship.hst : short <unknown>, vgaship shipdata[500] */




typedef struct
{
    short          id,
                   owner,
                   defense,
				   damage,
                   techlevel[4],
			       engines[9],
                   hulls[20],
			       beams[10],
                   tubes[10],
                   torps[10],
                   fighters,
                   ship_to_fix,
                   fix_order,
                   primorder,
                   to_build[7];  /* hull,eng,beam,#beams,torp,#torp, bla  */
}
vgabase;

typedef vgabase *baseptr;

/* bdata.hst : short <unknown>, vgabase basedata[500], short turnnumber */




typedef struct
{
      short            x,y,
                     owner;
}
xydata;

/* xyplan.hst, xyplan.dat : xydata[500] ; xyplan.dat : owner always 0 */


typedef   planetptr  planetdata[planetnr+1];         /* pdata[0]==NULL !!! (set in init ) */
typedef   shipptr    shipdata[shipnr+1];
typedef   baseptr    basedata[basenr+1];

#endif
