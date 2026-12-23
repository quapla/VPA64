# 4.1.80: planets.nu - colonists on planetoids (debris disks) and the overpopulation rule, by the
# planets.nu client (maxClansForClimate, colonistGrowth, climateDeathClans, climateDeathSupplies)
f='vpa/vpadata.pas'; s=load(f)
s=lit(f,"function  NuPlanetoidMaxClans (id:int) : long;               {4.1.1: clans a planetoid supports}\n",
"""function  NuPlanetoidMaxClans (id:int) : long;               {4.1.1: clans a planetoid supports}
function  NuPlanetoidMaxFor (id,r:int) : long;               {4.1.80: the same for race r}
procedure NuOverpop (clans,limit,suppl:long; var die,eaten:long);  {4.1.80}
""",s)
s=lit(f,"""function NuPlanetoidMaxClans (id:int) : long;
  var m : long;
      p : pptr;
  begin
    m:=0;
    if TTurn^.data^.base[id]<>nil then m:=500;
    p:=TTurn^.data^.planet[id];
    if (p<>nil) and (p^.owner>=1) and (p^.owner<=NUM_RACES) and (p^.climate>=0) and (p^.climate<=100) then
    begin                               { climate = 100 - temperature }
      if (Race[p^.owner] in [4,9,10,11]) and (100-p^.climate>80) and (m<60) then m:=60;
      if (Race[p^.owner]=10) and (100-p^.climate<=19) then m:=90000;
    end;
    NuPlanetoidMaxClans:=m;
  end;
""","""function NuPlanetoidMaxFor (id,r:int) : long;       {4.1.80: r = race; also for a planetoid nobody owns yet}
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
""",s)
s=lit(f,"  var newnat,Amin,Amax,amorph,assim,supp,ar,dr,af,df:long;\n","  var newnat,Amin,Amax,amorph,assim,supp,ar,dr,af,df:long;\n      nudie,nueat : long; nudisk : boolean;   {4.1.80}\n",s)
s=lit(f,"       {TODO: check above formula}\n","       {TODO: check above formula}\n      nudisk:=NuPlanetoid(PlanetID(plan));             {4.1.80: debris disk: 0 clans, 500 with a mining station}\n      if nudisk then maxc:=NuPlanetoidMaxFor(PlanetID(plan),r);\n",s)
s=lit(f,"      if (OverpopulationEatsSupplies) and (colo>maxc) then begin\n","      if (OverpopulationEatsSupplies) and (colo>maxc) and not Addon.NU then begin   {4.1.80: planets.nu below}\n",s)
s=lit(f,"      end else ming:=ceil(10/sin(3.14*(100-temp)/100));\n","      end else ming:=ceil(10/sin(3.14*(100-temp)/100));\n      if nudisk then ming:=-1;                         {4.1.80: never any growth there}\n",s)
s=lit(f,"        if (colo<ming) then begin\n          grow:=0;\n","""        if nudisk or (Addon.NU and (colo>maxc)) then begin   {4.1.80: planets.nu: no growth, overpopulation}
          NuOverpop(colo,maxc,supp+MaxL(supplies,0),nudie,nueat);
          grow:=assim-nudie-amorph;
          if nudisk and (colonists<=0) then begin grow:=0; colo:=-1 end;
        end else if (colo<ming) then begin
          grow:=0;
""",s)
s=lit(f,"        grow := grow  - (colonists-colo);\n","        if not (nudisk and (colonists<=0)) then       {4.1.80}\n        grow := grow  - (colonists-colo);\n",s)
save(f,s)

f='vpa/extfeat.pas'; s=load(f)
a="procedure ReCalcPlanet (new: pptr; old: pptr);\n"
i=s.index(a)
s=s[:i]+"const CGPlanId : int = 0;          {4.1.80: number of the planet for ColonistGrowth(p,-1,..), 0 = unknown}\n    CGSuppDone : boolean = No;   {4.1.80: the supplies of this turn are already in p^.supplies}\n"+s[i:]
s=lit(f,"      if Addon.NU and (num>0) and NuPlanetoid(num) then limit:=NuPlanetoidMaxClans(num);\n      if Addon.NU and ((current>limit) or ((num>0) and NuPlanetoid(num))) then\n",
"""      pid:=IIF(num>0,num,CGPlanId);                          {4.1.80: also in the growth tables and the simulation}
      if Addon.NU and NuPlanetoid(pid) then limit:=NuPlanetoidMaxFor(pid,IIF((owner>=1) and (owner<=NUM_RACES),Race[owner],Race[player]));
      if Addon.NU and ((current>limit) or NuPlanetoid(pid)) then
""",s)
s=lit(f,"""          suppl:=supplies+SupplyProduction(p);
          tmp:=Round(suppl/4);                    { clans fed by supplies }
          if current>limit+tmp then
          begin
            supplEaten:=1+(current-limit-tmp) div 400;
            if supplEaten>suppl then supplEaten:=suppl;
            current:=current-((current-limit-tmp+9) div 10);
          end;
""","""          suppl:=supplies;
          if not CGSuppDone then suppl:=suppl+SupplyProduction(p);
          NuOverpop(current,limit,suppl,tmp,supplEaten);     {4.1.80}
          current:=current-tmp;
""",s)
s=lit(f,"  suppl,newSuppl,currMaxPop: long;\n  CstatCh, NstatCh : int;\nbegin\n  ColonistGrowth:=0;\n","  suppl,newSuppl,currMaxPop: long;\n  CstatCh, NstatCh : int;\n  pid : int;   {4.1.80}\nbegin\n  ColonistGrowth:=0;\n",s)
s=lit(f,"        new^.colonists := new^.colonists + ColonistGrowth(new, -1, tmp);\n","        CGSuppDone:=Addon.NU;\n        new^.colonists := new^.colonists + ColonistGrowth(new, -1, tmp);\n        CGSuppDone:=No;\n        if Addon.NU then new^.supplies := MaxL(new^.supplies-tmp,0);   {4.1.80: eaten by too many clans}\n",s)
s=lit(f,"      ReCalcPlanet (line^.p, line^.prev^.p);\n","      CGPlanId:=line^.pid;               {4.1.80}\n      ReCalcPlanet (line^.p, line^.prev^.p);\n      CGPlanId:=0;\n",s)
n=s.count("      if (ColonistGrowth(l^.p, -1, tmp)<=0) then\n"); assert n==4,n
s=s.replace("      if (ColonistGrowth(l^.p, -1, tmp)<=0) then\n","      if (CGColGrow(l)<=0) then   {4.1.80}\n")
s=lit(f,"procedure BCStratBorgGrowthOptimized(maxLines:byte);\nconst\n","""function CGColGrow (l:BCLinePtr) : long;       {4.1.80: growth of a line of the growth table, with its planet number}
var t : long;
begin
  CGPlanId:=l^.pid;
  CGColGrow:=ColonistGrowth(l^.p,-1,t);
  CGPlanId:=0;
end;

procedure BCStratBorgGrowthOptimized(maxLines:byte);
const
""",s)
save(f,s)
f='vpa/building.pas'; s=load(f)
s=lit(f,"    if (lplan <> nil) then ReCalcPlanet(lplan,lplan);\n","    if (lplan <> nil) then begin CGPlanId:=number; ReCalcPlanet(lplan,lplan); CGPlanId:=0 end;   {4.1.80}\n",s)
save(f,s)
f='vpa/screen.pas'; s=load(f)                 # a limit of 0 is shown as 0
n=s.count("cline,'<='+NStr(maxcol));"); assert n==3,n
s=s.replace("cline,'<='+NStr(maxcol));","cline,'<='+NStr0(maxcol));")
save(f,s)
