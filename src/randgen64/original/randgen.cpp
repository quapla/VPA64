//////////////////////////////////////////////////////////////////////////
// This file is protected by the GPL. To find out more read licence.txt
// that accompanies this file.
//////////////////////////////////////////////////////////////////////////
// History (to find out the exact history read randgen.doc):
//  File originally made by Thomas Voigt
//  Modified by Hantig Dacian
//////////////////////////////////////////////////////////////////////////

// Randgen.cpp : Defines the entry point for the console application.
//

#include "StdAfx.h"

#include "stdafx.h"

#include "randgen.h"

#pragma warning( disable : 4514 )
#include <limits.h>
#include <direct.h>
 
int getIncome(vgaplanet *pPlanet, long numberOfNatives, int numberOfColonists, int taxRate, int maxAllowedIncome){
	int income;
	if(pPlanet->nat_type EQ Amorphous) return 0;
	income=(numberOfNatives*taxRate*pPlanet->govm);
	if (income%5000>=2500) income=income/5000+1;
	else income/=5000;
	if(income>numberOfColonists) income=numberOfColonists;
	//income=(income*taxRate(pPlanet))/100;
	if(pPlanet->nat_type EQ Insectoid) income*=2;
	return min(income, maxAllowedIncome);
}

int getHappinessChange(int natives, int tax, int structures, int nativeGovernmentType){
	int res;
	res=(int)((500-sqrt(natives)-tax*85-(int)(structures/2)+50*nativeGovernmentType)/100);
	return res;
}

int getMaxColonistPopulation(vgaplanet *pPlanet){
	int res;
	if(pPlanet->owner EQ Crystals) res=1000*pPlanet->temp;
	else res=(int)(sin(PI*((100-pPlanet->temp)/100.0))*100000);
	return res;
}

int getMiningRate(vgaplanet* pPlanet)
{
    if (miningrate!=-1)
        return(miningrate);
    else
        switch(pPlanet->owner)
        {
            case   1 : return(70);
            case   2 : return(200);
            default  : return(100);
        }
}

int TaxRate(vgaplanet* pPlanet)
{
    if (taxrate==-1)
        return(taxrate);
    else
        if (pPlanet->owner==1)
            return(200);
        else
            return(100);
}

int read_planets(planetdata planets)
{
    vgaplanet pl;
    FILE      *plfile=NULL;
    char      fname[15];
    int       i=0, err=0, found=0;
	short number=0;
	short from=0, p=0, to=0;

    if (player)
       from=to=player;
    else
    {
        from=1;
        to=11;
    }

    for (p=from; p<=to; p++)
    {
        sprintf(fname,"pdata%d.dat",p);
        if ((plfile=fopen(fname,"rb"))!=NULL)
        {
            printf("\nfound planet data of player %d",p);
            found++;

            switch (player)
            {
                case  0 : player=p;
                          break;
                case -1 : break;
                default : if (from!=to)
                              player=-1;
            }

            err|=(1-fread(&number,2,1,plfile));
            for (i=0; ((i<number)&&(!err)); i++)
            {
                err|=(1-fread(&pl,plsize,1,plfile));
				pl.temp=(Int16)(100-pl.temp);
                if ((pl.id<501)&&(pl.id>0))
                {
                    if (planets[pl.id] == NULL)
                    {
                        if ((planets[pl.id]=new vgaplanet)!=NULL)
                        {
                            *planets[pl.id]=pl;
                            planets[pl.id]->owner=p;
                        }
                        else
                            err=1;
                    }
                }
				
            }
            fclose(plfile);
        }
    }

    if (err!=0)
        printf("\ni/o error or out of memory\n");
    else
        if (found==0)
        {
            err=1;
            printf("\n\nERROR : no planet data found !!!\n");
        }
    return(err);
}

int safetax(Int16 nat_type, Int16 structures, Int16 govm, int natives) 
// get the max safetax for a planet with a specified native type, number of structures already on the planet,
// type of the native's government and a number of natives
{
	int HC=0; // desired happiness change must be 0 = means no change in the happiness
	int result=0;
	if(nat_type EQ Avian) HC=-10; // for Avians +10 is added, so it must be adjusted accordingly
	result=((int)(500-sqrt(natives)-(structures)/2+50*govm-100*HC))/85;
    return result;
}

int safetax(vgaplanet* pPlanet, int numberOfNatives=0) // get the max safetax for that planet
{
	/*
    double t=0;
	t=5 + (double)pPlanet->govm/2;
	t-=- sqrt((double)pPlanet->natives/10000)
        - (double)(pPlanet->mines+pPlanet->fact)/200;
    if (pPlanet->nat_type==4) t+=10;
	
	return( (int)((t+0.99)/0.85) );
	*/
	int natives=0;
	if (numberOfNatives>0) natives=numberOfNatives;
	else natives=pPlanet->natives;
	return safetax(pPlanet->nat_type, Int16(pPlanet->mines+pPlanet->fact), pPlanet->govm, natives);
}

long getNativesPopulationLimitForPlanet(vgaplanet *pPlanet){
    if(pPlanet->nat_type NEQ Siliconoid) return max((long)(sin(PI*(100-pPlanet->temp)/100.0)*150000),pPlanet->natives);
	else return max((long)(pPlanet->temp*1000),pPlanet->natives);
}

long getNativesPopulationLimit(long natives, int nativesType, int temp){
    if(nativesType NEQ Siliconoid) return max((long)(sin(PI*(100-temp)/100.0)*150000),natives);
	else return max((long)(temp*1000),natives);
}

long getGrowthForPlanetWith(long natives, long nativesLimit, short nativesType, int temp, int tax, int growturns=1){
	long lPopAfterGrowturns=0, nativesAdded=0, lPopLimit=nativesLimit;
	lPopAfterGrowturns=natives;
	for(int j=0;j<growturns;j++){
		if(nativesType NEQ Siliconoid) 
				nativesAdded=(long)(( sin(PI*(100-temp)/100.0)*lPopAfterGrowturns/(5.0*(tax+5)) )*10+5)/10; // rounded
		else	
				nativesAdded=(long)(( temp/100.0*lPopAfterGrowturns/(5.0*(tax+5)) )*10+5)/10; // rounded
		if(lPopAfterGrowturns>long(66000)) nativesAdded/=2;
		if(lPopAfterGrowturns<lPopLimit)
			if(lPopAfterGrowturns+nativesAdded>lPopLimit)
				lPopLimit=lPopAfterGrowturns+nativesAdded;
		lPopAfterGrowturns=min(lPopLimit,lPopAfterGrowturns+nativesAdded);
	}
	return lPopAfterGrowturns;
}

long getGrowthForPlanet(vgaplanet *pPlanet, int growturns=1){
	return getGrowthForPlanetWith(pPlanet->natives, getNativesPopulationLimitForPlanet(pPlanet), pPlanet->nat_type, pPlanet->temp, 0, growturns);
}

void GetPlanet(Randmax_Struct* pRandOrder, vgaplanet* pPlanet)
{
    int         lFactories=-1,
                lMaxIncome=0,
				i=0,
				mySafetax=-1;
	Int16		lMines=-1,
				lMines2=-1,
                lMiningRate=-1,
                lAvailStructures=0,
				lLong=0,
				tryFactories=0,
				intendedMines=-1,
				intended=0;
	long		lPopAfterGrowturns=0,
                lPopLimit=0;
    double		lHappyChange=0;
	    //char        tmpstr[40];


   /// pPlanet->fact=short(((pPlanet->fact+9)/10)*10);		/* round up to a multiple of 10 */
   /// pPlanet->mines=short(((pPlanet->mines+9)/10)*10);	/* round up to a multiple of 10 */

	// generate mines for planet without natives
	// max factories is default
	// don't ignore minerals with low density

    lMiningRate = getMiningRate(pPlanet);
    for (i=0; i<4; i++)
    {
        lLong=(short)(((pPlanet->ground[i]+((gMineTurns-1)*pPlanet->density[i]*transUraniumRate)/100)*10000.0)/(gMineTurns*lMiningRate*max(pPlanet->density[i],1)));
        
		/// lLong/=max(pPlanet->density[i],25);

		lMines=max(lMines,lLong);
        lMines=(short) min(lMines,SHRT_MAX);
		lMines=max(short(0),lMines);
    }
    if ((pPlanet->natives>0)&&(pPlanet->nat_type EQ Reptilian))
       lMines/=2;
    /// lMines=max(lMines,20);


/* Got the mine number. Now check how we need to reduce mines and factories
   due to valuable natives. */

    if (     (pPlanet->natives   >  0)
         AND (pPlanet->nat_type NEQ Amorphous)
         AND (pPlanet->owner    NEQ Borg)
       )
    {

        lPopLimit=getNativesPopulationLimitForPlanet(pPlanet);
        /// lGrowthRate=sin((100-pPlanet->temp)*PI/100)/25.0;

		lPopAfterGrowturns=getGrowthForPlanet(pPlanet,growturns);
        /// lPopAfterGrowturns=(Uns32)min( (long)pPlanet->natives*pow((1+lGrowthRate),(double)growturns) , lPopLimit);

        /*
		lMaxIncome=(int)(lPopAfterGrowturns*pPlanet->govm*TaxRate(pPlanet)/500000);  // one percent
        if (pPlanet->nat_type EQ Insectoid)
            lMaxIncome*=2;                // insectoids
		*/
		lMaxIncome=getIncome(pPlanet, lPopAfterGrowturns, getMaxColonistPopulation(pPlanet), 1, maximumTaxationIncome);  // one percent
		lMaxIncome=max(lMaxIncome,1);

// number of available structures at lPopAfterGrowturns : lAvailStructures

        if (lMaxIncome>nofact)
        {
			/*
			// old code
			lHappyChange = 5 + (float)pPlanet->govm/2 - sqrt((float)lPopLimit/10000)
                         - (float)(pPlanet->mines+pPlanet->fact)/200;
            if (pPlanet->nat_type EQ Avian)
                lHappyChange+=10;
			*/

/* tax rate influences happiness : HappyChange-=TaxRate*.85
   therefore the "leftover" happychange is happychange-.85*safetax
   and safetax is happychange/.85
   // old explanation
 */
			/*
			// old code
			lHappyChange-=0.85*((int)(lHappyChange/0.85));
			*/
			lHappyChange=0;
			if(pPlanet->natives>0 && pPlanet->nat_type==Avian) lHappyChange-=10;
			mySafetax=safetax(pPlanet);
			do{
				lAvailStructures=(Int16)(1000+100*pPlanet->govm-200*lHappyChange-2*sqrt(lPopAfterGrowturns)-170*mySafetax);
				if (lAvailStructures<=0) {
					mySafetax--;
					if (mySafetax<=0) {
						mySafetax=0;
						break;
					}
				}
			} while(lAvailStructures<=0);
			/// lAvailStructures=(Int16)(max(lAvailStructures,0));

/* existing mines and factories are already taken into account in the
   happychange calculation, therefore the available structures is the
   number of structures that we can build

   We calculate the wished mines/factories relation and compare them
   to the amounts that we have. Mines don't need to exceed the number
   that we already calculated (to mine out all minerals in GROWTURNS),
   and we want at least 20 factories.  We calculate the factory difference
   that we need to get to 20. If lAvailStructures is smaller than this number
   then we increase it by 170. 75% of the remaining lAvailStructures will be
   spent for mines.
   // old explanation
*/
			/*
            if (lAvailStructures<20-min(pPlanet->fact,20))
                lAvailStructures+=170;
			*/

/* first we want at least 20 factories. 
 // old explanation
*/
            /*
			lFactories=max(pPlanet->fact,20);
			*/

			if (pPlanet->fact>lAvailStructures){
				lFactories=lAvailStructures;
				lMines=0;
			}
			else{
				lAvailStructures=(short)(lAvailStructures-pPlanet->fact);
				if(pPlanet->mines>lAvailStructures){
					lFactories=pPlanet->fact;
					lMines=lAvailStructures;
					lMines=(short)max(0, lMines);
				}
				else{
					lAvailStructures=(short)(lAvailStructures-pPlanet->mines);
					if(lMines-pPlanet->mines>=lAvailStructures){
						tryFactories=100;
						if (lAvailStructures>tryFactories-pPlanet->fact) {
							lFactories=tryFactories;
							lMines=Int16(lAvailStructures-tryFactories+pPlanet->fact);
						}
						else{
							tryFactories=10;
							if (lAvailStructures>tryFactories-pPlanet->fact) {
								lFactories=tryFactories;
								lMines=Int16(lAvailStructures-tryFactories+pPlanet->fact);
							}
							else{
								lFactories=pPlanet->fact;
								lMines=(short)(lAvailStructures);
							}
						}
						lMines=(Int16)(lMines+pPlanet->mines);
					}
					else{
						if(lMines>pPlanet->mines){
							lAvailStructures=(short)(lAvailStructures-lMines+pPlanet->mines);
						}
						lFactories=(short)(pPlanet->fact+lAvailStructures);
					}
				}
			}


			/*
			// not needed any more
			if (lMines>lAvailStructures) {
				lMines=lAvailStructures;
			}

            lAvailStructures=(Int16)(lAvailStructures-lMines);
			lFactories=lAvailStructures;
			*/

			/*
            lFactories+=(lAvailStructures/40)*10;
            lAvailStructures-=(lAvailStructures/40)*10;
			// old code
			*/

/* now we build mines : The wished mine number (lMines) is decreased if
   we don't have enough structures available. 
			// old explanation
			*/
			/*
            lMines=short(min(lMines, pPlanet->mines + lAvailStructures));
            lAvailStructures-=lMines-pPlanet->mines;
			// old code
			*/
/* if we still have structures available then we use them for factories. 
			// old explanation
			*/
			/*
            lFactories+=lAvailStructures;
			// old code
			*/

        }
        else   // factories remain 0=max
			/*
            if ((lMaxIncome>mintax)&&(lMines>=20))
			// old code ... we don't need minimum 20 mines
			*/
			if (lMaxIncome>mintax)
            {
				intended=1;
				intendedMines=lMines;
                lMines=short(((long)lMines*mintax/lMaxIncome));
				// Dacian : this formula need to be verified
                lMines=short(min(lMines,200*mintax/lMaxIncome));
                /// lMines=(short)max(lMines,10);
				if (lMines>=intendedMines) {
					intended=0;
				}
            }

    }

    if (lMines>600)
        lMines=600;

    int exit_while=0;
	lMines2=lMines;
    while (!exit_while) {
        --lMines2;
        // verify if the calculated number of mines is not negative
        if (lMines2<1) break;
        // ... or if the calculated number of mines is smaller than the actual number of mines
        if (pPlanet->mines>lMines2) break;
        // now check if the current number of mines (lMines2) extract the same amount of minerals 
        // as the maximum number of mines (lMines)
        for(i=0;i<4;++i){
            int extr1,extr2;
            extr2=(lMines*pPlanet->density[i]*lMiningRate)/10000;
            if (extr2>pPlanet->ground[i]) extr2=pPlanet->ground[i];

            extr1=(lMines2*pPlanet->density[i]*lMiningRate)/10000;
            if (extr1>pPlanet->ground[i]) extr1=pPlanet->ground[i];

            if (extr1!=extr2){
                exit_while=1;
                break;
            }
        }
	}
    lMines=lMines2+1;

	/*
    if (lMines>0)
    {
        lMines     = (short)(10*(lMines/10));
        lMines     = max(lMines,10);
    }
	// old code
	*/
    
	if (lFactories>=0)
        /// lFactories = 10*(lFactories/10);
		;
    else
        lFactories = -1;

//
// generate randmax order
//

/* Native taxation */
	if (getMaxColonistPopulation(pPlanet)<=pPlanet->clans) {
		pRandOrder->mColTaxMethod=Safetax;
		pRandOrder->mColDesiredHappiness=70;
	}
	else
		pRandOrder->mColTaxMethod=Growth;

	if((pPlanet->temp<=14 || pPlanet->temp>=85) && pPlanet->owner != Crystals){
		pRandOrder->mColTaxMethod=Safetax;
		pRandOrder->mColDesiredHappiness=40;
	}

    if ( (pPlanet->natives>0) AND (pPlanet->nat_type NEQ Amorphous) )
    {
		/* the choice for the Borg is easy :-) */

        if (pPlanet->owner EQ Borg)
        {
            pRandOrder->mTaxMethod        = Safetax;
            pRandOrder->mDesiredHappiness = 30;
			//if(pPlanet->temp<=14 || pPlanet->temp>=85){
				pRandOrder->mColTaxMethod=Safetax;
				pRandOrder->mColDesiredHappiness=98;
			//}
        }
        else
            if (lPopLimit > pPlanet->natives) /* growth possible */
            { /// here : The following "if" needs to be refined and to put some optimization

				int colPop=getMaxColonistPopulation(pPlanet);
				
				/// 1) if the max allowed number of colonists won't be able to get the extra money from growing 
				///    the natives for "growturns" turns and the extra supplies from the Bovs (when it is the case) then there is no 
				///    need for growing
				if	(
					getIncome(pPlanet, pPlanet->natives, colPop, safetax(pPlanet), maximumTaxationIncome)<
					getIncome(pPlanet, lPopLimit, colPop, safetax(pPlanet, lPopLimit), maximumTaxationIncome) ||
					
					((pPlanet->nat_type == Bovinoid) && (min((pPlanet->natives/10.0+9)/10, colPop)<min((lPopAfterGrowturns/10.0+9)/10, colPop)))
					)
				{
					if ((safetax(pPlanet)<=growtax) && (pPlanet->nat_type NEQ Bovinoid))
					{
						pRandOrder->mTaxMethod        = Safetax;
						pRandOrder->mDesiredHappiness = 70;
					}
					else{	// then we need to grow the natives
						if (forceSafeTaxInsteadOfGrowth!=0) {
							pRandOrder->mTaxMethod        = Safetax;
							pRandOrder->mDesiredHappiness = short(safeTaxInsteadOfGrowthTaxRate);
						}
						else{
							pRandOrder->mTaxMethod = Growth;

							//now check if the natives are Avians
							if (pPlanet->nat_type EQ Avian) {
								// see how much happiness they're going to get into one turn of NO tax
								long lHC=10;
								lHC+=getHappinessChange(pPlanet->natives, 0, pPlanet->fact+pPlanet->mines, pPlanet->nat_type);
								if (pPlanet->nathappy+lHC>=90) {
									//verify if this turn they're not going to be taxed
									if (pPlanet->nathappy+lHC>=100) {
										// they're going to be taxed this turn anyway, so there is no need 
										// of putting the extra tax order
									}
									else{
										//Don't let them get more than 90% this turn
										pRandOrder->mTaxMethod = Safetax;
										pRandOrder->mDesiredHappiness = 88;
									}
								}
							}
							/*
							//here 
							/// 1) if there should be growth, then we need the maximum growth if there is only a turn until population limit
							if(pPlanet->natives+getGrowthForPlanet(pPlanet)>lPopLimit){
								int ch=pPlanet->nathappy; // current happiness
								if(pPlanet->nat_type == Avian) ch+=10;
								if(ch>100) ch=100;
								for (int tax=0;tax<=100;tax++){
									if(ch+getHappinessChange(pPlanet->natives, tax, pPlanet->fact+pPlanet->mines, pPlanet->govm)<70){
										break;
									}
									//if(pPlanet->natives+getGrowthForPlanet(pPlanet))
								}
							}
							else{
								pRandOrder->mTaxMethod        = Growth;
							}
                            */
							
						}
					}
				}
				else
				{
                    pRandOrder->mTaxMethod        = Safetax;
                    pRandOrder->mDesiredHappiness = 40;
					if (intended) {
						//if we intended to build more mines then we could, then we can build them, as long as :
						//1) Natives are already at 41% hapiness
						//2) Those mines are not built already :)
						//3) the current safetax is greater than 0
						//4) The additional mines DO NOT change the tax rate
						if (pPlanet->nathappy==41) {
							if (pPlanet->mines<intendedMines) {
								int oldSafetax=0;
								Int16 j;
								oldSafetax=safetax(pPlanet);
								if (oldSafetax>0) {
									for(j=intendedMines;j>pPlanet->mines;j--)
										if (oldSafetax<=safetax(pPlanet->nat_type, Int16(pPlanet->fact+j), pPlanet->govm, pPlanet->natives)) {
											lMines=j;
											break;
										}
								}
							}
						}
					}
				}
            }
            else
            {
                pRandOrder->mTaxMethod        = Safetax;
                pRandOrder->mDesiredHappiness = 40;
				if (intended) {
					//if we intended to build more mines then we could, then we can build them, as long as :
					//1) Natives are already at 41% hapiness
					//2) Those mines are not built already :)
					//3) the current safetax is greater than 0
					//4) The additional mines DO NOT change the tax rate
					if (pPlanet->nathappy==41) {
						if (pPlanet->mines<intendedMines) {
							int oldSafetax=0;
							Int16 j;
							oldSafetax=safetax(pPlanet);
							if (oldSafetax>0) {
								for(j=intendedMines;j>pPlanet->mines;j--)
									if (oldSafetax<=safetax(pPlanet->nat_type, Int16(pPlanet->fact+j), pPlanet->govm, pPlanet->natives)) {
										lMines=j;
										break;
									}
							}
						}
					}
				}
            }
    }

	/* factories and mines are NOT updated if the previous factory order was
	not at max, i.e. we have a valuable planet */

    if ((pRandOrder->mFactories<=0) OR gForcedUpdate)
    {
        pRandOrder->mFactories = short(lFactories);
        pRandOrder->mMines     = lMines;
    }

    if (pRandOrder->mDefense >= 0)
    {
        if (defense>=0)
            pRandOrder->mDefense = short(max(defense, pRandOrder->mDefense));
        else
            pRandOrder->mDefense = -1;
    }

	
}


void GenerateOrder(char* pOrder, vgaplanet* pPlanet)
{
    Randmax_Struct lRandOrder;
    char           *lCharPtr,
                   lStr[20];


    memset(&lRandOrder,0,sizeof(lRandOrder));
    lRandOrder.mFactories=-1;

    if (strlen(pOrder))
    {
/*  order already exists */
        if (!gUpdate)
            return;

/* now parse the line */

/* first cut the string at the first occurrance of a comment character */
        lCharPtr=strchr(pOrder, gCommentChar);
        if (lCharPtr NEQ NULL)
            lCharPtr[0]=0;

/* do a toupper on the string */
        lCharPtr=pOrder;
        while (*lCharPtr NEQ 0)
        {
            lCharPtr[0]=char(toupper(lCharPtr[0]));
            lCharPtr++;
        }

/* now grep for the commands */

        if ((lCharPtr=strchr(pOrder, 'F')) NEQ NULL)
        {
            if (isdigit(lCharPtr[1]))
                lRandOrder.mFactories=short(atoi(&lCharPtr[1]));
        }

        if ((lCharPtr=strchr(pOrder, 'M')) NEQ NULL)
        {
            if (isdigit(lCharPtr[1]))
                lRandOrder.mMines=short(atoi(&lCharPtr[1]));
        }

        if ((lCharPtr=strchr(pOrder, 'D')) NEQ NULL)
        {
            if (isdigit(lCharPtr[1]))
                lRandOrder.mDefense=short(atoi(&lCharPtr[1]));
        }

        if ((lCharPtr=strchr(pOrder, 'N')) NEQ NULL)
            lRandOrder.mTaxMethod=Growth;
        else
            if ((lCharPtr=strchr(pOrder, 'T')) NEQ NULL)
            {
                if (isdigit(lCharPtr[1]))
                    lRandOrder.mDesiredHappiness=short(atoi(&lCharPtr[1]));
                lRandOrder.mTaxMethod=Safetax;
            }
        if ((lCharPtr=strchr(pOrder, 'C')) NEQ NULL)
            lRandOrder.mColTaxMethod=Growth;
        else
            if ((lCharPtr=strchr(pOrder, 'A')) NEQ NULL)
            {
                if (isdigit(lCharPtr[1]))
                    lRandOrder.mColDesiredHappiness=short(atoi(&lCharPtr[1]));
                lRandOrder.mColTaxMethod=Safetax;
            }
    }

    GetPlanet(&lRandOrder, pPlanet);

    if (pPlanet->id<100)
    {
        if (pPlanet->id<10)
            sprintf(pOrder,"00%d ",pPlanet->id);
        else
            sprintf(pOrder,"0%d ",pPlanet->id);
    }
    else
        sprintf(pOrder,"%d ",pPlanet->id);

	// special orders (like hiding the planet from Scan and Bioscan)
	if (hide!=DoNotHide && pPlanet->defense<20) {
		// if we need to hade then planet and we ain't for enough defences then a special order is needed
		if (pPlanet->fact>15 || pPlanet->mines>20) {
			// if the planet already HAS more than 15 factories or 20 mines
			// then we need to hide the planet ASAP
		}
		else{
			// if the planet does not already have a number of structures that must be hidden
			// then we can add the factories order first and then the defence order
			if (lRandOrder.mFactories<0 || lRandOrder.mFactories>=15) {
				// if the planet has a regular order with more or equal then 15 factories
				strcat(pOrder,"f15 ");
			}
			else{
				// if the planet has a regular order with less then 15 factories
				sprintf(lStr,"f%d ",lRandOrder.mFactories);
				strcat(pOrder,lStr);
			}
		}
		if (hide==HideScan) {
			strcat(pOrder,"d15 ");
		}
		else if (hide==HideBioscan) {
			strcat(pOrder,"d20 ");
		}
	}

	// now goes the regular order
	strcat(pOrder,"f");

	if (lRandOrder.mFactories>=0)
	{
		sprintf(lStr,"%d",lRandOrder.mFactories);
		strcat(pOrder,lStr);
	}

    strcat(pOrder," m");
    if (lRandOrder.mMines>=0)
    {
        sprintf(lStr,"%d",lRandOrder.mMines);
        strcat(pOrder,lStr);
    }

    if (lRandOrder.mDefense >= 0)
    {
        sprintf(lStr," d%d",lRandOrder.mDefense);
        strcat(pOrder,lStr);
    }
    else
        if (lRandOrder.mDefense == -1)
        {
            sprintf(lStr," d");
            strcat(pOrder,lStr);
        }

    if ((pPlanet->natives) AND (pPlanet->nat_type NEQ Amorphous))
    {
        if (lRandOrder.mTaxMethod EQ Growth)
            strcat(pOrder," n");
        else
        {
            sprintf(lStr," t%d",lRandOrder.mDesiredHappiness);
            strcat(pOrder,lStr);
        }
    }

    if (lRandOrder.mColTaxMethod EQ Growth)
        ////strcat(pOrder," c");
		;
    else
    {
        sprintf(lStr," a%d",lRandOrder.mColDesiredHappiness);
        strcat(pOrder,lStr);
    }

//    sprintf(tmpstr,"  ; lAvailStructures=%d, hc=%f  income=%d",lAvailStructures,hc,income);
//    strcat(order,tmpstr);

//    strcat(pOrder,"\n");
}


void generate_ini()
{
    FILE   *ini=NULL, *oldini=NULL;
    int    i=0, id=0;
    char   *randline=(char*)malloc(300),
           *lCommentline=(char*)malloc(300),
           *lCommentPtr=NULL,
           **orders=new char*[planetnr+1];


    memset(orders,0,(planetnr+1)*4);

    if (remove("randmax.bak"))
        if (errno==EACCES)
        {
            printf("\ncan't delete RANDMAX.BAK : access denied\n");
            goto end;
        }


    if (rename("randmax.ini","randmax.bak"))
    {
        switch (errno)
        {
            case ENOENT : newini=1;
                          break;
            case EACCES : printf("\ncan't rename RANDMAX.INI to RANDMAX.BAK : access denied\n");
                          goto end;
            default     : break;
        }
    }

    if ((ini=fopen("randmax.ini","wt"))==NULL)
    {
        printf("can't open RANDMAX.INI for writing");
        goto end;
    }

    if (!newini)          // copy start of old randmax.ini
    {
        oldini=fopen("randmax.bak","rt");

        do                // first section
        {
            fgets(randline,100,oldini);
            fputs(randline,ini);
        }
        while ((strncmp("***",randline,3))&&(!feof(oldini)));


        do                // second section
        {
            fgets(randline,100,oldini);
            id=atoi(randline);

            if (((id>0)&&(id<=500)) || ((id==0)&&(!strncmp("000",randline,3))))
            {
                orders[id]=new char[100];
                strcpy(orders[id],randline);
            }
            else
                if (strncmp("***",randline,3))
                    fputs(randline,ini);
        }
        while ((strncmp("***",randline,3))&&(!feof(oldini)));
    }
    else    // if (!newini)
    {
        printf("\ncreating NEW randmax.ini");
        fputs("NAL\n",ini);
        fputs("al?\n",ini);

        fputs("bdm\n",ini);
        fputs("bum\n",ini);
        fputs("bt?\n",ini);
        
		fputs("ff?\n",ini);
        fputs("FF?\n",ini);
        fputs("ee?\n",ini);
        
		fputs("mkt\n",ini);
        fputs("md?\n",ini);
        fputs("mi?\n",ini);
        fputs("msc\n",ini);
		fputs("mf?\n",ini);
        
		fputs("pop\n",ini);
        fputs("trg\n",ini);
        
		fputs("cln\n",ini);
        fputs("gs?\n",ini);
        
		fputs("HYP\n",ini);
        fputs("lfm\n",ini);
        fputs("nbr\n",ini);
        fputs("NTP\n",ini);
        
		fputs("con\n",ini);
        fputs("noc\n",ini);
        
        fputs("ATT\n",ini);
        fputs("NUK\n",ini);

        fputs("dmp\n",ini);
        fputs("PB?\n",ini);
        
		fputs("SMF\n",ini);
        fputs("LMF\n",ini);
        fputs("GE?\n",ini);
        fputs("GB?\n",ini);
        fputs("GT?\n",ini);
        fputs("UE?\n",ini);
        fputs("UB?\n",ini);
        fputs("UT?\n",ini);
        fputs("UA?\n",ini);
        fputs("TM?\n",ini);
        fputs("RMT\n",ini);
        fputs("***\n",ini);
    }


    for (i=1; i<=planetnr; i++)
    {
        if (pdata[i]!=NULL)
        {
            if (orders[i]==NULL)
            {
                orders[i]=new char[160];
                orders[i][0]=0;
            }
            lCommentPtr=strchr(orders[i],gCommentChar);
            if (lCommentPtr NEQ 0)
                strcpy(lCommentline,lCommentPtr);
            GenerateOrder(orders[i], pdata[i]);
            if (lCommentPtr NEQ 0)
                strcat(orders[i],lCommentline);
            else
                strcat(orders[i],"\n");

        }
    }

    if (orders[0]==NULL)
        fputs("000 n c1\n",ini);

    for (i=0; i<=planetnr; i++)
        if (orders[i]!=NULL)
        {
            fputs(orders[i],ini);
            delete orders[i];
        }

    fputs("***\n",ini);

    if (!newini)
    {
        while ( fgets(randline,100,oldini))          // third section
            fputs(randline,ini);

        fclose(oldini);
        fclose(ini);
    }
    else    // if (!newini)
    {
        fputs("not\n",ini);
        fputs("cot\n",ini);
        fputs("hca\n",ini);
        fputs("cda\n",ini);
        fputs("nt% 100\n",ini);
        fputs("cth 40\n",ini);
        fputs("nth 40\n",ini);
        fputs("cts 70\n",ini);
        fputs("nts 70\n",ini);
        fputs("ntx 70\n",ini);
        fputs("ctx 70\n",ini);

        char buffer[20];
        fputs("mmc ",ini);
        sprintf(buffer, "%d",maximumTaxationIncome);
        fputs(buffer,ini);
        fputs("\n",ini);

        if (player==6)
        {
            fputs("mnt 20; this must be put for the Borg\n",ini);
        }
        else
        {
            fputs("# mnt 20 ; this must be put for the Borg\n",ini);
        }
        sprintf(randline,"mnn %d\n",MINNAT);
        fputs(randline,ini);
        fclose(ini);
    }

end: free(randline);
     free(lCommentline);
     free(orders);
}


void init()
{
    memset(pdata,0,(planetnr+1)&4);
}




void clear()
{
    int i=0;

    for (i=1; i<=500; i++)
        if (pdata[i]!=NULL)
            delete pdata[i];
}



void print_help()
{
    printf("\n\nUsage :");
    printf("\n=======");
    printf("\nRANDGEN [DIRECTORY] [Options]");
    printf("\n where options are");
    printf("\n/b      : hide planet from bioscan (make \"f15 d20\" and then the needed order)");
    printf("\n/dNNN   : add a defense order (dNNN) to every planet, /d means max defense");
    printf("\n/gNNN   : turns number for population calculation (default %d)", GROWTURNS);
    printf("\n/h      : hide the planet from scan (make \"f15 d15\" and then the needed order)");
    printf("\n/iNNN   : income limit for factory maximization (default %d)", NOFACT);
    printf("\n/mNNN   : miningrate NNN (default %d, Lizards %d, Feds %d)", MiningRate, MiningRateLizards, MiningRateFeds);
    printf("\n/n      : generate new randmax.ini (old will be renamed to randmax.bak)");
    printf("\n/oNNN   : time to outmine a planet (default %d)", MINETURN);
    printf("\n/pNN    : generate only for player NN");
    printf("\n/rNNN   : income limit for mine reduction (default %d)", MINTAX);
    printf("\n/sNN    : safetax limit for growth method taxation (default %d)", GROWTAX);
    printf("\n/tNNN   : taxrate NNN (default %d, Feds %d)",TaxRevenue, TaxRevenueFeds);
    printf("\n/uNNNNN : maximUm income per planet (default %d)", MaxTaxationIncome);
    printf("\n/xNNN   : Trans Uranium Rate (default %d)", TransUraniumRate);
}


int main(int argc, char* argv[])
{
    int   i=0,p=0;
    char  path[100]=".", pl[10],oldpath[100];

    init();

    if (argc>1)
    {
        for (i=argc-1; i>0; i--)
            if (argv[i][0]!='-')
                strncpy(path,argv[i],100);
            else
                switch (toupper(argv[i][1]))
                {
                case 'A' : gUpdate=False;
                   break;
                case 'B' : hide=HideBioscan;
                   break;
                case 'D' : memcpy(pl,&argv[i][2],3);
                    pl[3]=0;
                    if (strlen(pl)==0)
                        defense=-1;
                    else
                    {
                        p=atoi(pl);
                        if (p>0)
                            defense=p;
                    }
                    break;
                case 'F' : gForcedUpdate=True;
                   gUpdate=True;
                   break;
                case 'G' : memcpy(pl,&argv[i][2],3);
                    pl[3]=0;
                    p=atoi(pl);
                    if ((p>0)&&(p<500)){
                        growturns=p;
                    }
                    break;
                case 'H' : hide=HideScan;
                    break;
                case 'I' : memcpy(pl,&argv[i][2],3);
                    pl[3]=0;
                    p=atoi(pl);
                    if ((p>0)&&(p<500))
                        nofact=p;
                    break;
                case 'M' : memcpy(pl,&argv[i][2],3);
                    pl[3]=0;
                    miningrate=atoi(pl);
                    if ((miningrate<=0)||(miningrate>500))
                        miningrate=-1;
                    break;
                case 'N' : newini=1;
                   break;
                case 'O' : memcpy(pl,&argv[i][2],3);
                    pl[3]=0;
                    p=atoi(pl);
                    if ((p>0)&&(p<500))
                        gMineTurns=p;
                    break;
                case 'P' : memcpy(pl,&argv[i][2],3);
                   pl[3]=0;
                   p=atoi(pl);
                   if ((p>0)&&(p<12))
                      player=short(p);
                   break;
                case 'R' : memcpy(pl,&argv[i][2],3);
                    pl[3]=0;
                    p=atoi(pl);
                    if ((p>0)&&(p<500))
                        mintax=p;
                    break;
                case 'S' : memcpy(pl,&argv[i][2],3);
                    pl[3]=0;
                    p=atoi(pl);
                    if ((p>0)&&(p<15))
                        growtax=p;
                    break;
                case 'T' : memcpy(pl,&argv[i][2],3);
                   pl[3]=0;
                   taxrate=atoi(pl);
                   if ((taxrate<0)||(taxrate>500))
                      taxrate=-1;
                   break;
                case 'U' : memcpy(pl,&argv[i][2],5);
                   pl[5]=0;
                   p=atoi(pl);
                   if ((p>0))
                      maximumTaxationIncome=p;
                   break;
                case 'V' : memcpy(pl,&argv[i][2],4);
                   pl[4]=0;
                   p=atoi(pl);
				   forceSafeTaxInsteadOfGrowth = 1;
                   if ((p>0))
					   safeTaxInsteadOfGrowthTaxRate = p;
                   break;
                case 'X' : memcpy(pl,&argv[i][2],3);
                    pl[4]=0;
                    p=atoi(pl);
                    transUraniumRate = TransUraniumRate;
                    if ((p>0))
                        transUraniumRate = p;
                    break;
                default  : printf("unknown parameter %s\n",argv[i]);
                   break;
                }
    }

	if (growturns<gMineTurns) {
		gMineTurns=growturns;
	}

    getcwd(oldpath,100);

    if (chdir(path))
    {
       printf("\n\nERROR :can't chdir to %s",path);
       print_help();
    }
    else
    {
        printf("\n");printf(VER);
        printf("\nSetup :");
        printf("\ntax rate          : ");
        if (taxrate+1)
            printf("%d",taxrate);
        else
            printf("default");
        printf("\nmining rate       : ");
        if (miningrate+1)
            printf("%d",miningrate);
        else
            printf("default");
        printf("\nDefense           : ");
        switch (defense)
        {
            case -1 : printf("max");
                      break;
            case  0 : printf("none");
                      break;
            default : printf("%d",defense);
        }

        printf("\nMINETURNS         : %d",gMineTurns);
        printf("\nMINEINCOME        : %d",mintax);
        printf("\nNOFACT            : %d",nofact);
        printf("\nGROWTURNS         : %d",growturns);
        printf("\nSAFETAX           : %d",growtax);
        printf("\nMaxIncome         : %d",maximumTaxationIncome);
		if (forceSafeTaxInsteadOfGrowth!=0) {
			printf("\nForceSafeTax      : %d",safeTaxInsteadOfGrowthTaxRate);
		}
		if (hide==HideScan) {
			printf("\nHideScan          : Yes");
		}
		else if (hide==HideBioscan) {
			printf("\nHideBioscan       : Yes");
		}
        if (transUraniumRate!=TransUraniumRate) {
            printf("\nTransUraniumRate  : %d",transUraniumRate);
        }
        
        if (!read_planets(pdata))
            generate_ini();
        else
            print_help();

        clear();
        chdir(oldpath);
    }
	return 0;
}

