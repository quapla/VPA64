# ==== 4.1.75 (c3): cloak mission for planets.nu hulls, F11 = window, full hull name in the build screen ====
# (C) 2026 by Steffen Frey, MPL 2.0
#
# - Backlog 41: planets.nu: c2nu.pl writes HULLFUNC.TXT with planets.nu hull ids (e.g. 2034 =
#   D7c Painmaker, 1087, 1021 ...).  The hull function loader took every number as a VPA hull
#   place, so ids > NUM_HULLS were dropped (no Cloak mission, no cloak fuel, ...) and ids that
#   happen to be <= NUM_HULLS could hit the wrong place.  With planets.nu the numbers are now
#   translated to the places via [HULLS] of VPA64NU.INI (NuHullOf), as the build screen does.
# - Backlog 42: F11 toggles window/full screen like Alt-Enter everywhere; go to turn = Alt-F2.
# - Backlog 43: build screen shows the full hull name (small font when it does not fit).

# ---------------------------------------------------------------- cc/hullfunc.pas (41)
f = 'cc/hullfunc.pas'; s = load(f)
s = lit(f, "USES PHostM, VPAData, StrF, ccFileUtil, VPACC;",
"USES PHostM, VPAData, StrF, ccFileUtil, VPACC, NuGame; {4.1.75: NuGame for planets.nu hull ids}", s)
s = lit(f, """  Level    : INTEGER;
  Func     : INTEGER;

  PROCEDURE ParseAllowed(""",
"""  Level    : INTEGER;
  Func     : INTEGER;

  {4.1.75: a hull number of the file.  planets.nu (c2nu.pl): the number is a planets.nu
   hull id (1..3999), the places come from [HULLS] of VPA64NU.INI; else a VPA hull place.}
  PROCEDURE IncludeHullNum(k : LONGINT);
  VAR p : INTEGER;
  BEGIN
    {$IFDEF VPA}
    IF ADDON.NU THEN BEGIN
      FOR p:=1 TO HullCnt DO
        IF NuHullOf(p) = k THEN Include(Hull, p);
      Exit;
    END;
    {$ENDIF}
    IF (k>0) AND (k<=HullCnt) THEN Include(Hull, k);
  END;

  PROCEDURE ParseAllowed(""", s)
s = lit(f, """              Val(s1, k, j);
              IF (j>1) THEN Val(Copy(s1,1,j-1), k, j);
              IF (j=0) AND (k>0) AND (k<=HullCnt) THEN BEGIN
                IF s2='' THEN BEGIN
                  Include(Hull, k);
                END ELSE BEGIN
                  Val(s2, l, j);
                  IF (j>1) THEN Val(Copy(s,1,j-1), l, j);
                  IF (j=0) AND (l<=HullCnt) THEN BEGIN
                    WHILE (k <= l) DO BEGIN
                      Include(Hull, k);
                      Inc(k);
                    END;
                  END;
                END;
              END;""",
"""              Val(s1, k, j);
              IF (j>1) THEN Val(Copy(s1,1,j-1), k, j);
              IF (j=0) AND (k>0) AND ((k<=HullCnt) {$IFDEF VPA} OR ADDON.NU {$ENDIF}) THEN BEGIN {4.1.75: planets.nu ids}
                IF s2='' THEN BEGIN
                  IncludeHullNum(k);                  {4.1.75: was Include(Hull, k)}
                END ELSE BEGIN
                  Val(s2, l, j);
                  IF (j>1) THEN Val(Copy(s,1,j-1), l, j);
                  IF (j=0) AND ((l<=HullCnt) {$IFDEF VPA} OR (ADDON.NU AND (l<4000)) {$ENDIF}) THEN BEGIN
                    WHILE (k <= l) DO BEGIN
                      IncludeHullNum(k);              {4.1.75: was Include(Hull, k)}
                      Inc(k);
                    END;
                  END;
                END;
              END;""", s)
save(f, s)

# ---------------------------------------------------------------- keyboard.pas (42)
f = 'unit/keyboard.pas'; s = load(f)
s = lit(f, """        if c=#28 then
        begin                                  { 4.0a15: Alt+Enter = window / full screen }""",
"""        if (c=#28) or (c=#133) then           {4.1.75: F11 (#0#133) as well; Shift/Ctrl/Alt-F11 stay keys}
        begin                                  { 4.0a15: Alt+Enter = window / full screen }""", s)
save(f, s)

# ---------------------------------------------------------------- vpa2.pas (42, 43)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "{F11}   $8500   : GoTurn;\n",
"{       $8500 F11 is the window switch (unit Keyboard) 4.1.75: go to turn = Alt-F2 only }\n", s)
# 4.1.77: no full hull name on the ship screen (the full name only in the build screen)
save(f, s)

# ---------------------------------------------------------------- vpadata.pas / vpainit.pas (43)
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "procedure CutShipNames(var s : string);\n\n",
"""procedure CutShipNames(var s : string);
var     HullName30 : array [0..NUM_HULLS] of string[30];  {4.1.75: hull names as in HULLSPEC.DAT (Hulls[].name: 18, shortened)}

""", s)
save(f, s)

f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, """      ProcessName(s[1],30);
      CutShipNames(s); {moved to VPA Data}""",
"""      ProcessName(s[1],30);
      HullName30[i]:=Copy(s,1,RLen(s));    {4.1.75: the full name for the build screen}
      CutShipNames(s); {moved to VPA Data}""", s)
s = lit(f, "    Hulls[0].name:='LAMER DAVE FRIGATE';",
"""    Hulls[0].name:='LAMER DAVE FRIGATE';
    HullName30[0]:='LAMER DAVE FRIGATE';       {4.1.75}""", s)
s = lit(f, "    for i:=1 to NUM_HULLS do FillChar(Hulls[i].name,SizeOf(Hulls[i].name),' ');",
"""    for i:=1 to NUM_HULLS do FillChar(Hulls[i].name,SizeOf(Hulls[i].name),' ');
    for i:=1 to NUM_HULLS do HullName30[i]:='';   {4.1.75}""", s)
save(f, s)

# ---------------------------------------------------------------- building.pas (43)
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """      OutTextXY(ShX,ShY,name);
      SetColor(White);
      OutTextXY(ShX,ShY+1*10,'Tech level:    '+NStr(tech));""",
"""      s1:=HullName30[currhull];               {4.1.75: full name (was name, 18 characters)}
      if ls1=0 then s1:=name;
      if TextWidth(s1)<=IX2-ShX+1 then OutTextXY(ShX,ShY,s1)
      else begin                              {4.1.75: up to the "Tech levels" line in the small font}
        SetTextStyle(SmallFont,HorizDir,4);
        OutTextXY(ShX,ShY-2,s1);
        SetTextStyle(DefaultFont,HorizDir,1);
      end;
      SetColor(White);
      OutTextXY(ShX,ShY+1*10,'Tech level:    '+NStr(tech));""", s)
save(f, s)

# ---------------------------------------------------------------- vpainit.pas (41)
# HULLFUNC.TXT is read (Config.InitHullFunc) before VPA64NU.INI (OpenGraph): read it again
# once the planets.nu hull ids of the places are known.
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "    if ADDON.NU then NuLoad(addir+'VPA64NU.INI'); {4.0a12}\n",
"""    if ADDON.NU then NuLoad(addir+'VPA64NU.INI'); {4.0a12}
    {$IFDEF VPACC}
    if ADDON.NU then Hullfunc.LoadHullfuncFile;  {4.1.75: HULLFUNC.TXT has planets.nu hull ids, the places are known now}
    {$ENDIF}
""", s)
save(f, s)

# ==== backlog 44: cloak fuel in the burn / ETA prediction ====
# The cloak fuel itself was already in CalcMove (THost/PHost formula, PCC2ng hull.cpp
# getCloakFuelUsage: max(hull mass * CloakFuelBurn / 100, CloakFuelBurn); planets.nu client:
# max(5, floor(hull mass / 100 * 5)) - the same with CloakFuelBurn 5), but planets.nu hulls
# with ids > 105 had no Cloak function (backlog 41), so no fuel was counted.  Further:
# - planets.nu: advanced cloak hulls 3033 and 1047 (client: advancedCloakHulls 29,31,3033,1047)
#   burn no fuel; HULLFUNC.TXT lists them only as Cloak -> AdvancedCloak added for them.
# - planets.nu: fuel per turn = floor(xv * floor(mass/10) * floor(dist) / turndist / 10000)
#   (help.planets.nu "Fuel Consumption Details", client turnFuel); VPA64 rounded mass/10.
# - planets.nu: the Bird Men burn cloak fuel with Cloak and Intercept too (client cloakFuel).
# - Burn on the ship screen shows the cloak part separately: "Burn: 45+24 kt".

f = 'cc/hullfunc.pas'; s = load(f)
s = lit(f, """  THEN LoadDefaultHullfuncs;
  FindRacialAbilities;
END; { LoadHullfuncFile }""",
"""  THEN LoadDefaultHullfuncs;
  {$IFDEF VPA}
  IF ADDON.NU THEN NuAdvancedCloak;      {4.1.75}
  {$ENDIF}
  FindRacialAbilities;
END; { LoadHullfuncFile }""", s)
s = lit(f, """PROCEDURE LoadHullfuncFile;
BEGIN""",
"""{$IFDEF VPA}
{4.1.75: planets.nu advanced cloak hulls (client: advancedCloakHulls = 29, 31, 3033, 1047)
  burn no cloak fuel; c2nu.pl's HULLFUNC.TXT lists them as Cloak only.}
PROCEDURE NuAdvancedCloak;
VAR p : INTEGER;
    h : LONGINT;
BEGIN
  FOR p:=1 TO HullCnt DO BEGIN
    h := NuHullOf(p);
    IF (h=29) OR (h=31) OR (h=3033) OR (h=1047) THEN
      AddFunctionToHull(p, SPC_AdvancedCloak, ALL_PLAYERS, 0, asHull);
  END;
END;
{$ENDIF}

PROCEDURE LoadHullfuncFile;
BEGIN""", s)
save(f, s)

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "      if not AccurateFuelModel and (PHOST or Addon.NU) then _mass:=Max(ERND(_pmass/10.0),1);\n",
"      if not AccurateFuelModel and PHOST and not Addon.NU then _mass:=Max(ERND(_pmass/10.0),1); {4.1.75: planets.nu floor(mass/10), as its client}\n", s)
s = lit(f, """        if AccurateFuelModel then _fuel:=Round((1.0-Exp(-_rate*_move))*_pmass)
                             else _fuel:=Trunc(_rate*10*_mass*Trunc(_move));""",
"""        if AccurateFuelModel then _fuel:=Round((1.0-Exp(-_rate*_move))*_pmass)
        else if Addon.NU then     {4.1.75: planets.nu turnFuel, exact in integers}
          _fuel:=Int64(_fuel)*_mass*Trunc(_move) div (Int64(_travel)*10000)
                             else _fuel:=Trunc(_rate*10*_mass*Trunc(_move));""", s)
s = lit(f, """          dec(fuel,_fuel);      {assuming that Cl.F.B. works before movement}""",
"""          dec(fuel,_fuel);      {assuming that Cl.F.B. works before movement}
          inc(CloakBurnSum,_fuel);  {4.1.75}""", s)
s = lit(f, """    sh:=h^;
    time:=0;
    repeat { CalcMove must be called at least once for cloaking without moving }""",
"""    sh:=h^;
    time:=0;
    CloakBurnSum:=0;    {4.1.75}
    repeat { CalcMove must be called at least once for cloaking without moving }""", s)
s = lit(f, "procedure CalcMovement (h,tow_h:sptr; var burn,time:int);\nprocedure SetShipMass",
"""procedure CalcMovement (h,tow_h:sptr; var burn,time:int);
var       CloakBurnSum : int;   {4.1.75: cloak fuel in the last CalcMovement (part of burn)}
procedure SetShipMass""", s)
s = lit(f, """    ShipIsCloaking := (mission in [10, ExtMissionsStartAt+10])
                   or ((Race[player]=3) and (mission in [9, ExtMissionsStartAt+9, ExtMissionsStartAt+11]));""",
"""    ShipIsCloaking := (mission in [10, ExtMissionsStartAt+10])
                   or ((Race[player]=3) and (mission in [9, ExtMissionsStartAt+9, ExtMissionsStartAt+11]))
                   or (Addon.NU and (Race[player]=3) and (mission=21));  {4.1.75: planets.nu Cloak and Intercept of the Bird Men (client cloakFuel)}""", s)
save(f, s)

f = 'vpa/screen.pas'; s = load(f)
s = lit(f, """procedure SayFuel;
  var   i,e     : int;
        s,s1    : string[4];""",
"""procedure SayFuel;
  var   i,e     : int;
        s       : string[4];
        s1      : string[12];   {4.1.75: was 4; "45+24"}""", s)
s = lit(f, """          s1:=NStrMax(i,4,'+'); Trim(s1);
          if i>0 then OutTextXY(MX0,152,'Burn: '+s1+' kt') else""",
"""          s1:=NStrMax(i,4,'+'); Trim(s1);
          if (i>0) and (CloakBurnSum>0) and (CloakBurnSum<=i) then   {4.1.75: the cloak fuel separately}
            s1:=NStr0(i-CloakBurnSum)+'+'+NStr0(CloakBurnSum);
          if i>0 then OutTextXY(MX0,152,'Burn: '+s1+' kt') else""", s)
save(f, s)
