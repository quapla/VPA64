# ==== 4.1.76 (d1): planets.nu cloak fuel model, distance mode and F'cast fixes ====
# (C) 2026 by Steffen Frey, MPL 2.0
#
# - planets.nu: two models for the order of cloak fuel and movement fuel (VPA64.INI [Interface]
#   NuCloakFuelModel = Client | Host, default Client).
#   Client: the planets.nu client (fuel.js getFuelUsage): per turn
#     floor(xv * floor(mass/10) * floor(dist) / turndist / 10000) + cloak fuel,
#     the mass for the movement fuel still holds the cloak fuel of that turn; then mass -= both.
#     D7c Painmaker, 2 TWD, warp 9, 247 kt, 213.5 ly: 27+25+17 = 69 kt (as the client shows).
#   Host: the host burns the cloak fuel first (planets.nu host order: step 3 Cloak before the
#     movement), the movement fuel is computed from the lighter ship: 26+25+17 = 68 kt (VPA64 4.1.75).
#   THost/PHost: unchanged (cloak fuel before movement, PHost CloakFuelBurn per player).
#   All predictions use CalcMove: ship screen (Burn/ETA), distance mode, RunHost (F'cast,
#   next turn), the future simulation (simul.pas), common mistakes and the fuel warnings.
# - Distance mode: the lone white "C" (cloak hot key) stayed when the ship does not cloak;
#   the "C" is now drawn only over the "Cloaked" label (and "Cloaking : n kt").
# - F'cast (forecast, F): unknown cargo (-1, foreign ships) is shown as "?" (was -1 and a red ZERO).

# ---------------------------------------------------------------- vpadata.pas
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "        AccurateFuelModel : boolean = No;\n",
"""        AccurateFuelModel : boolean = No;
        NuCloakFuelHost : boolean = No;  {4.1.76: planets.nu cloak fuel: No = client order (default), Yes = host order}
""", s)
s = lit(f, """        dx,dy                   : int;
        gr0,rw0                 : boolean;
        """,
"""        dx,dy                   : int;
        gr0,rw0                 : boolean;
        _cloakm                 : long;   {4.1.76: planets.nu client model: cloak fuel still in the moving mass}
        """, s)
s = lit(f, """  BEGIN (* CalcMove *)
    with sh do
    begin
      if (IsShipFunc3(sh,SPC_Cloak,SPC_HardenedCloak,-1)) and""",
"""  BEGIN (* CalcMove *)
    _cloakm:=0;         {4.1.76}
    with sh do
    begin
      if (IsShipFunc3(sh,SPC_Cloak,SPC_HardenedCloak,-1)) and""", s)
s = lit(f, """          inc(CloakBurnSum,_fuel);  {4.1.75}
          dec(mass,Max(Min(_fuel,fuel),0));
        end""",
"""          inc(CloakBurnSum,_fuel);  {4.1.75}
          dec(mass,Max(Min(_fuel,fuel),0));
          {4.1.76: planets.nu client (fuel.js getFuelUsage): the movement fuel of the turn is
            computed with the mass before the cloak fuel, then mass -= move + cloak fuel.
            Host order (NuCloakFuelModel=Host): cloak fuel first, as THost/PHost.}
          if Addon.NU and not NuCloakFuelHost then _cloakm:=Max(Min(_fuel,fuel),0);
        end""", s)
s = lit(f, """      _pmass:=mass;
      CorrectShipMass( @sh, _pmass);""",
"""      _pmass:=mass+_cloakm;     {4.1.76: was mass; _cloakm = 0 except planets.nu client model}
      CorrectShipMass( @sh, _pmass);""", s)
# PHost/planets.nu: a ship without enough fuel moved as far as the fuel goes, but the full
# movement fuel was still taken off (fuel < 0, F'cast -1 and ZERO).  THost (CalcMoveTim) was right.
s = lit(f, """            _move:=_dist-0.000001;
          end;
          fuel:=0;
        end;""",
"""            _move:=_dist-0.000001;
          end;
          _fuel:=Max(fuel,0);   {4.1.76: was fuel:=0 with the full _fuel taken off after (fuel < 0)}
        end;""", s)
save(f, s)

# ---------------------------------------------------------------- extfeat.pas: VPA64.INI [Interface] NuCloakFuelModel
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, "                  extShowScoreValue,extConfirmNotes,extStickyMouseRange,kUnknown);",
"                  extShowScoreValue,extConfirmNotes,extStickyMouseRange,extNuCloakFuelModel,kUnknown);  {4.1.76: NuCloakFuelModel}", s)
s = lit(f, """  CGExtKeyNames: array [1..151] of char =
      'CONNECTION CONNECTIONDIST SHOWMAPBORDER AUTODISAPPROVE SHOWCOLONISTPREDICTION SCORINGMETHOD SHOWCHEC'+
      'KMARK SHOWSCOREVALUE CONFIRMNOTES STICKYMOUSERANGE ';""",
"""  CGExtKeyNames: array [1..168] of char =      {4.1.76: + NUCLOAKFUELMODEL}
      'CONNECTION CONNECTIONDIST SHOWMAPBORDER AUTODISAPPROVE SHOWCOLONISTPREDICTION SCORINGMETHOD SHOWCHEC'+
      'KMARK SHOWSCOREVALUE CONFIRMNOTES STICKYMOUSERANGE NUCLOAKFUELMODEL ';""", s)
s = lit(f, """                                        if StickyMouseRange>100 then StickyMouseRange:=100;
                                        r:=true; end;""",
"""                                        if StickyMouseRange>100 then StickyMouseRange:=100;
                                        r:=true; end;
          extNuCloakFuelModel       : begin Trim(s); Upper(s);   {4.1.76: Client (default) or Host}
                                        NuCloakFuelHost:=(s='HOST');
                                        r:=true; end;""", s)
save(f, s)

# ---------------------------------------------------------------- vpa2.pas: distance mode, the "C" hot key
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """          if (dlc<>2) and (turn=today) and (dlship.owner=player) then
          begin
            SetColor(White);
            OutTextXY(MX0,392,'C');
          end;
          Exit;""",
"""          if (dlc=1) and (turn=today) and (dlship.owner=player) then  {4.1.76: was dlc<>2 - a lone "C" without "Cloaking"}
          begin
            SetColor(White);
            OutTextXY(MX0,392,'C');
          end;
          Exit;""", s)
s = lit(f, """        if (dlc<>2) and (turn=today) {and (dlship.owner=player)} then
        begin
          SetColor(White);
          OutTextXY(640-8,380+1*10,'C');
        end;""",
"""        if (dlc=1) and (turn=today) {and (dlship.owner=player)} then  {4.1.76: was dlc<>2 - the "C" stayed without "Cloaked"}
        begin
          SetColor(White);
          OutTextXY(640-8,380+1*10,'C');
        end;""", s)
save(f, s)

# ---------------------------------------------------------------- building.pas: F'cast with unknown values
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "procedure PretendHostAnywhere(showF_ :boolean; ShpNum:int);\n  {Getpillage: TRUE,  ShipNum",
"""{4.1.76: F'cast value; -1 = not known (foreign ships) -> '?'}
function FcastStr (v:long) : string;
  begin
    if v<0 then FcastStr:='?' else FcastStr:=NStr0(v);
  end;

procedure PretendHostAnywhere(showF_ :boolean; ShpNum:int);
  {Getpillage: TRUE,  ShipNum""", s)
s = lit(f, """            if (Ships^[i]^.fuel<1) then begin
              SetColor(lightred);
              OutTextXY(MX0-7*8, 248+2*8, 'ZERO');
              SetColor(LightGray);
            end else
              OutTextXY(MX0-7*8, 248+2*8, Nstr0(Ships^[i]^.fuel));
            OutTextXY(MX0-7*8, 248+3*8, Nstr0(Ships^[i]^.T));
            OutTextXY(MX0-7*8, 248+4*8, Nstr0(Ships^[i]^.D));
            OutTextXY(MX0-7*8, 248+5*8, Nstr0(Ships^[i]^.M));
            OutTextXY(MX0-7*8, 248+6*8, Nstr0(Ships^[i]^.Sup));
            OutTextXY(MX0-7*8, 248+7*8, Nstr0(Ships^[i]^.colonists));
            OutTextXY(MX0-7*8, 248+8*8, Nstr0(Ships^[i]^.credits));
            if ((Ships^[i]^.Bays) >0) or ((Ships^[i]^.Launchers) >0) then
              OutTextXY(MX0-7*8, 248+9*8, Nstr0(Ships^[i]^.TFNum)); """,
"""            {4.1.76: the cargo after the next host run; -1 (not known) as '?', was -1 and ZERO}
            if (TTurn^.data^.ship[i]<>nil) and (TTurn^.data^.ship[i]^.fuel<>-1) and (Ships^[i]^.fuel<1) then begin
              SetColor(lightred);
              OutTextXY(MX0-7*8, 248+2*8, 'ZERO');
              SetColor(LightGray);
            end else
              OutTextXY(MX0-7*8, 248+2*8, FcastStr(Ships^[i]^.fuel));
            OutTextXY(MX0-7*8, 248+3*8, FcastStr(Ships^[i]^.T));
            OutTextXY(MX0-7*8, 248+4*8, FcastStr(Ships^[i]^.D));
            OutTextXY(MX0-7*8, 248+5*8, FcastStr(Ships^[i]^.M));
            OutTextXY(MX0-7*8, 248+6*8, FcastStr(Ships^[i]^.Sup));
            OutTextXY(MX0-7*8, 248+7*8, FcastStr(Ships^[i]^.colonists));
            OutTextXY(MX0-7*8, 248+8*8, FcastStr(Ships^[i]^.credits));
            if ((Ships^[i]^.Bays) >0) or ((Ships^[i]^.Launchers) >0) then
              OutTextXY(MX0-7*8, 248+9*8, FcastStr(Ships^[i]^.TFNum)); """, s)
save(f, s)

# ---------------------------------------------------------------- vpa2.pas: C on a planet without data
# (found in the test: distance mode from planet 503 "(No data)", key C -> access violation, lplan = nil)
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "                    if RWMode and (ltype=LockP) and (lplan^.owner<>0) then",
"                    if RWMode and (ltype=LockP) and (lplan<>nil) and (lplan^.owner<>0) then  {4.1.76: lplan nil (no data) crashed}", s)
save(f, s)
