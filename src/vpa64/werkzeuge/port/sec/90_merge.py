# ==== 4.1.73: merge fixes (C) 2026 by Steffen Frey, MPL 2.0 ====
# The config key list grew above 256 entries (4.1.73 PHost keys): byte(key) wraps around.
import re
f = 'vpa/config.pas'; s = load(f)
n = len(re.findall(r'byte\((key|k[A-Za-z0-9]+)\)', s))
assert n > 0
s = re.sub(r'byte\((key|k[A-Za-z0-9]+)\)', r'ord(\1)', s)   # {4.1.73: ord instead of byte}
save(f, s)

# ---- A2 <-> A3: experience level of real ships/planets in the PHost combat simulator
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "TCombat,NuGame,PVCRALG; {4.1.71: PVCRALG}", "TCombat,NuGame,PVCRALG,UtilExt; {4.1.71: PVCRALG; 4.1.73: UtilExt}", s)
s = lit(f, "{ a real planet/base: the base torpedoes as their value, no damage, level 0 }\nprocedure PhFromBase (b:bptr);",
"""{ 4.1.73: ids of real objects for the experience level }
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
procedure PhFromBase (b:bptr);""", s)
s = lit(f, "    PhSimLvl[Right]:=0;                 {4.1.73: A3 hook - experience level of the planet, once known}",
           "    PhSimLvl[Right]:=GetPlanetExpLevel(PhBaseId(b));   {4.1.73: experience level of the planet}", s)
s = lit(f, "      PhSimLvl[lr]:=0;                  {4.1.73: A3 hook - experience level of the ship (GetShipExpLevel(ship_id))}",
           "      if ltype=LockS then PhSimLvl[lr]:=GetShipExpLevel(lock and LockLo) else PhSimLvl[lr]:=0;   {4.1.73: experience level}", s)
s = lit(f, "\tPhSimLvl[lr]:=0;                    {4.1.73: A3 hook - experience level of the ship (GetShipExpLevel(ship_id))}",
           "\tPhSimLvl[lr]:=GetShipExpLevel(PhShipId(s));   {4.1.73: experience level}", s)
save(f, s)

# ---- A2 <-> A4: AllowRegisteredFunctions from pconfig.src for the friendly code warning
f = 'vpa/phdiplo.pas'; s = load(f)
s = lit(f, "const A4AllowRegFunc : boolean = Yes;   {4.1.73: A2 hook - PHost AllowRegisteredFunctions (default Yes)}\n", "", s)
s = lit(f, "RegRestricted:=SWPlan and not A4AllowRegFunc   {4.1.73: A2 hook}", "RegRestricted:=SWPlan and not AllowRegisteredFunctions   {4.1.73}", s)
save(f, s)

# ---- "% PCONFIG" section header in pconfig.src = PHost section (found by A3)
f = 'vpa/config.pas'; s = load(f)
s = lit(f, "        Trim(s); Upper(s);\n        sec:=cfgSec(ItemPos(s,SecNames));",
           "        Trim(s); Upper(s);\n        if s='PCONFIG' then s:='PHOST';   {4.1.73: PHost writes % PCONFIG too}\n        sec:=cfgSec(ItemPos(s,SecNames));", s)
save(f, s)
