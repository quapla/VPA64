# builds port/files/pvcralg.pas from VPA-Linux VPA/PVCRALG.PAS (commit a2c358a)
import sys
src = open('/home/claude/ref/vpa-linux/VPA/PVCRALG.PAS', encoding='latin-1').read()
def rep(old, new, cnt=1):
    global src
    n = src.count(old)
    assert n == cnt, (old, n)
    src = src.replace(old, new)

head_old = src[:src.index('Interface')]
header = '''{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{$I switches.inc}
Unit PVCRALG;   (* native PHost combat (port of PCC2ng) *)
{$V-}
{ ===========================================================================
  Native PHost combat for VPA64 4.1.71.

  Derived from PCC2ng (c2ng), game/vcr/classic/pvcralgorithm.cpp and its
  Visualizer interface, (c) Stefan Reuther & contributors, used under the
  "PCC II License Terms" (BSD-style; see LICENSE-PCC2.txt): redistributions
  must retain this copyright notice; modifications are marked.

  Taken from VPA-Linux commit a2c358a (v3.67.7-1, file VPA/PVCRALG.PAS),
  Free Pascal port (c) 2026 Pablo Romano Gomez; checked there bit-exact
  against PVCR.EXE and PCC2ng.  The comments in Spanish are his.

  4.1.71 adaptations for VPA64 (marked with 4.1.71 comments):
  - the PHost combat configuration (TCombatCfg, CombatCfg, defaults and the
    reading of the pconfig.src keys) lives in this unit instead of VPADATA and
    CONFIG, so that the memory layout of VPADATA (game database) is unchanged;
  - VcrFileCaps (capabilities of the VCR file) lives here;
  - TVcrObject.race: the race for the race rules (Lizard 150 %, Privateer
    beams); 0 = from the owner via PlayerRace (VCR records), the combat
    simulator sets it directly;
  - InitBattle clamps weapon counts and types to the PHost limits (checkSide
    of PCC2ng) instead of running over the arrays;
  - ExpLevelName (VPA64 has no ExperienceLevelName).
  =========================================================================== }

'''
src = header + src[src.index('Interface'):]

rep("uses AuxF, VPAData;   { int (AuxF); VCRData, LRtype, ch20 (VPAData) }",
"""uses AuxF, VPAData;   { int (AuxF); VCRData, LRtype, ch20 (VPAData) }

{4.1.71: PHost combat configuration, from VPA-Linux VPADATA.PAS (moved here)}
type
        EArr    = array [1..10] of int;   { experience modifiers (EMod*), per level 1..10 }
        LArr11  = array [1..11] of longint;
        TCombatCfg = record
          BeamHitOdds, BeamHitBonus,
          BeamRechargeRate, BeamRechargeBonus,
          TorpHitOdds, TorpHitBonus,
          TubeRechargeRate, TubeRechargeBonus,
          BayRechargeRate, BayRechargeBonus, BayLaunchInterval,
          ShieldDamageScaling, ShieldKillScaling, HullDamageScaling, CrewKillScaling,
          MaxFightersLaunched, StrikesPerFighter, FighterMovementSpeed,
          FighterBeamExplosive, FighterBeamKill, FighterKillOdds,
          BeamHitFighterCharge, BeamHitShipCharge, ShipMovementSpeed : IArr11;
          EModBeamHitOdds, EModBeamHitBonus,
          EModBeamRechargeRate, EModBeamRechargeBonus,
          EModTorpHitOdds, EModTorpHitBonus,
          EModTubeRechargeRate, EModTubeRechargeBonus,
          EModBayRechargeRate, EModBayRechargeBonus,
          EModShieldDamageScaling, EModShieldKillScaling,
          EModHullDamageScaling, EModCrewKillScaling,
          EModMaxFightersLaunched, EModStrikesPerFighter, EModFighterMovementSpeed,
          EModFighterBeamExplosive, EModFighterBeamKill,
          EModBeamHitFighterCharge : EArr;
          FighterFiringRange, BeamFiringRange,
          BeamHitFighterRange, TorpFiringRange    : LArr11;   { metres, may exceed 32767 }
          StandoffDistance     : longint;
          FireOnAttackFighters : boolean;
          PlanetsHaveTubes     : boolean;
        end;

var     CombatCfg   : TCombatCfg;
        VcrFileCaps : word;      { capabilities of the VCR file (PCC2 rule: from its first record) }

procedure InitCombatCfgDefaults;                       {4.1.71: PHost defaults, before pconfig.src}
function  PvcrConfigKey (key:string; val:string) : boolean;  {4.1.71: one pconfig.src key; True if used}
function  ExpLevelName (lvl:int) : string;            {4.1.71: name of an experience level}
""")

# race field
rep("""    experience  : int;
    isPlanet    : boolean;
  end;""", """    experience  : int;
    isPlanet    : boolean;
    race        : int;     {4.1.71: race for the race rules; 0 = PlayerRace(owner)}
  end;""")

rep("Implementation\n", "Implementation\n\nuses StrF;   {4.1.71: Parse, Value, Trim, Upper}\n")

rep("""      o.isPlanet    := (lr = Right) and (vcr.planet <> 0);""",
"""      o.isPlanet    := (lr = Right) and (vcr.planet <> 0);
      o.race        := 0;                      {4.1.71: from the owner}""")

# PrepSide race usage
rep("""  procedure PrepSide (var st : TSideStatus; var o : TVcrObject);
    var i, owner, bt, tt, j, charge : int;
    begin""", """  procedure PrepSide (var st : TSideStatus; var o : TVcrObject);
    var i, owner, bt, tt, j, charge : int;
        orace : int;                                   {4.1.71}
    begin
      {4.1.71: checkSide of PCC2ng - weapon types and counts within the PHost limits}
      if (o.beamType < 1) or (o.beamType > 10) then begin o.beamType := 0; o.numBeams := 0; end;
      if (o.torpType < 1) or (o.torpType > 10) then begin o.torpType := 0; o.numLaunchers := 0; o.numTorps := 0; end;
      if o.numBeams > VCR_MAX_BEAMS then o.numBeams := VCR_MAX_BEAMS;
      if o.numLaunchers > VCR_MAX_TORPS then o.numLaunchers := VCR_MAX_TORPS;
      if o.numBays > VCR_MAX_BAYS then o.numBays := VCR_MAX_BAYS;
      if o.numBeams < 0 then o.numBeams := 0;
      if o.numLaunchers < 0 then o.numLaunchers := 0;
      if o.numBays < 0 then o.numBays := 0;""")
rep("""      owner := o.owner;
""", """      owner := o.owner;
      if o.race > 0 then orace := o.race else orace := PlayerRace(owner);   {4.1.71}
""")
rep("if PlayerRace(owner) = 5 then", "if orace = 5 then")
rep("if PlayerRace(owner) = 2 then", "if orace = 2 then")

# config procedures appended before final 'end.'
tail = r'''
{ ---------------------------------------------------------------------------
  4.1.71: PHost combat configuration.  From VPA-Linux CONFIG.PAS
  (InitCombatCfgDefaults, ReadCombatKey with GetArray/GetArrayL/GetEMod),
  moved into this unit.  Defaults from PCC2ng hostconfiguration.cpp.
  --------------------------------------------------------------------------- }
procedure InitCombatCfgDefaults;
  procedure F (var a:IArr11; v:int);
    var i : byte;
    begin for i:=1 to 11 do a[i]:=v; end;
  procedure FL (var a:LArr11; v:longint);
    var i : byte;
    begin for i:=1 to 11 do a[i]:=v; end;
  procedure FE (var a:EArr);
    var i : byte;
    begin for i:=1 to 10 do a[i]:=0; end;
  begin
    with CombatCfg do begin
      F(BeamHitOdds,100);          F(BeamHitBonus,0);
      F(BeamRechargeRate,8);       F(BeamRechargeBonus,0);
      F(TorpHitOdds,65);           F(TorpHitBonus,0);
      F(TubeRechargeRate,45);      F(TubeRechargeBonus,0);
      F(BayRechargeRate,52);       F(BayRechargeBonus,2);
      F(BayLaunchInterval,3);
      F(ShieldDamageScaling,80);   F(ShieldKillScaling,0);
      F(HullDamageScaling,80);     F(CrewKillScaling,80);
      F(MaxFightersLaunched,19);   F(StrikesPerFighter,7);
      F(FighterMovementSpeed,235); F(ShipMovementSpeed,75);
      F(FighterBeamExplosive,2);   F(FighterBeamKill,2);
      FL(FighterFiringRange,3000); F(FighterKillOdds,20);
      FL(BeamFiringRange,20000);   FL(BeamHitFighterRange,100000);
      F(BeamHitFighterCharge,500); F(BeamHitShipCharge,600);
      FL(TorpFiringRange,30000);
      StandoffDistance     := 3000;
      FireOnAttackFighters := No;
      PlanetsHaveTubes     := No;
      FE(EModBeamHitOdds);         FE(EModBeamHitBonus);
      FE(EModBeamRechargeRate);    FE(EModBeamRechargeBonus);
      FE(EModTorpHitOdds);         FE(EModTorpHitBonus);
      FE(EModTubeRechargeRate);    FE(EModTubeRechargeBonus);
      FE(EModBayRechargeRate);     FE(EModBayRechargeBonus);
      FE(EModShieldDamageScaling); FE(EModShieldKillScaling);
      FE(EModHullDamageScaling);   FE(EModCrewKillScaling);
      FE(EModMaxFightersLaunched); FE(EModStrikesPerFighter);
      FE(EModFighterMovementSpeed);
      FE(EModFighterBeamExplosive); FE(EModFighterBeamKill);
      FE(EModBeamHitFighterCharge);
    end;
  end;

function PvcrConfigKey (key:string; val:string) : boolean;
  { key in capitals, val the value (comment removed).  Per player arrays
    repeat the last value (PHost rule), EMod* arrays per level 1..10. }
  var s : string;
  function YesNo : boolean;
    begin
      Trim(s); Upper(s);
      YesNo:=(s='YES') or (s='ON') or (s='TRUE') or (s='1');
    end;
  procedure GetArray (var a:IArr11);
    var i : byte; s1 : string;
    begin
      for i:=1 to 11 do
      begin
        Parse(s,s1,',');
        if (Length(s1)=0) and (i>1) then a[i]:=a[i-1]
                                    else a[i]:=Value(s1);
      end;
    end;
  procedure GetArrayL (var a:LArr11);
    var i : byte; s1 : string;
    begin
      for i:=1 to 11 do
      begin
        Parse(s,s1,',');
        if (Length(s1)=0) and (i>1) then a[i]:=a[i-1]
                                    else a[i]:=Value(s1);
      end;
    end;
  procedure GetEMod (var a:EArr);
    var i : byte; s1 : string;
    begin
      for i:=1 to 10 do
      begin
        Parse(s,s1,',');
        if (Length(s1)=0) and (i>1) then a[i]:=a[i-1]
                                    else a[i]:=Value(s1);
      end;
    end;
  begin
    s:=val;
    PvcrConfigKey:=True;
    with CombatCfg do
    if      key='BEAMHITODDS'           then GetArray(BeamHitOdds)
    else if key='BEAMHITBONUS'          then GetArray(BeamHitBonus)
    else if key='BEAMRECHARGERATE'      then GetArray(BeamRechargeRate)
    else if key='BEAMRECHARGEBONUS'     then GetArray(BeamRechargeBonus)
    else if key='TORPHITODDS'           then GetArray(TorpHitOdds)
    else if key='TORPHITBONUS'          then GetArray(TorpHitBonus)
    else if key='TUBERECHARGERATE'      then GetArray(TubeRechargeRate)
    else if key='TUBERECHARGEBONUS'     then GetArray(TubeRechargeBonus)
    else if key='BAYRECHARGERATE'       then GetArray(BayRechargeRate)
    else if key='BAYRECHARGEBONUS'      then GetArray(BayRechargeBonus)
    else if key='BAYLAUNCHINTERVAL'     then GetArray(BayLaunchInterval)
    else if key='SHIELDDAMAGESCALING'   then GetArray(ShieldDamageScaling)
    else if key='SHIELDKILLSCALING'     then GetArray(ShieldKillScaling)
    else if key='HULLDAMAGESCALING'     then GetArray(HullDamageScaling)
    else if key='CREWKILLSCALING'       then GetArray(CrewKillScaling)
    else if key='MAXFIGHTERSLAUNCHED'   then GetArray(MaxFightersLaunched)
    else if key='STRIKESPERFIGHTER'     then GetArray(StrikesPerFighter)
    else if key='FIGHTERMOVEMENTSPEED'  then GetArray(FighterMovementSpeed)
    else if key='FIGHTERBEAMEXPLOSIVE'  then GetArray(FighterBeamExplosive)
    else if key='FIGHTERBEAMKILL'       then GetArray(FighterBeamKill)
    else if key='FIGHTERFIRINGRANGE'    then GetArrayL(FighterFiringRange)
    else if key='FIGHTERKILLODDS'       then GetArray(FighterKillOdds)
    else if key='BEAMFIRINGRANGE'       then GetArrayL(BeamFiringRange)
    else if key='BEAMHITFIGHTERRANGE'   then GetArrayL(BeamHitFighterRange)
    else if key='BEAMHITFIGHTERCHARGE'  then GetArray(BeamHitFighterCharge)
    else if key='BEAMHITSHIPCHARGE'     then GetArray(BeamHitShipCharge)
    else if key='TORPFIRINGRANGE'       then GetArrayL(TorpFiringRange)
    else if key='SHIPMOVEMENTSPEED'     then GetArray(ShipMovementSpeed)
    else if key='STANDOFFDISTANCE'      then StandoffDistance:=Value(s)
    else if key='FIREONATTACKFIGHTERS'  then FireOnAttackFighters:=YesNo
    else if key='PLANETSHAVETUBES'      then PlanetsHaveTubes:=YesNo
    else if key='EMODBEAMHITODDS'          then GetEMod(EModBeamHitOdds)
    else if key='EMODBEAMHITBONUS'         then GetEMod(EModBeamHitBonus)
    else if key='EMODBEAMRECHARGERATE'     then GetEMod(EModBeamRechargeRate)
    else if key='EMODBEAMRECHARGEBONUS'    then GetEMod(EModBeamRechargeBonus)
    else if key='EMODTORPHITODDS'          then GetEMod(EModTorpHitOdds)
    else if key='EMODTORPHITBONUS'         then GetEMod(EModTorpHitBonus)
    else if key='EMODTUBERECHARGERATE'     then GetEMod(EModTubeRechargeRate)
    else if key='EMODTUBERECHARGEBONUS'    then GetEMod(EModTubeRechargeBonus)
    else if key='EMODBAYRECHARGERATE'      then GetEMod(EModBayRechargeRate)
    else if key='EMODBAYRECHARGEBONUS'     then GetEMod(EModBayRechargeBonus)
    else if key='EMODSHIELDDAMAGESCALING'  then GetEMod(EModShieldDamageScaling)
    else if key='EMODSHIELDKILLSCALING'    then GetEMod(EModShieldKillScaling)
    else if key='EMODHULLDAMAGESCALING'    then GetEMod(EModHullDamageScaling)
    else if key='EMODCREWKILLSCALING'      then GetEMod(EModCrewKillScaling)
    else if key='EMODMAXFIGHTERSLAUNCHED'  then GetEMod(EModMaxFightersLaunched)
    else if key='EMODSTRIKESPERFIGHTER'    then GetEMod(EModStrikesPerFighter)
    else if key='EMODFIGHTERMOVEMENTSPEED' then GetEMod(EModFighterMovementSpeed)
    else if key='EMODFIGHTERBEAMEXPLOSIVE' then GetEMod(EModFighterBeamExplosive)
    else if key='EMODFIGHTERBEAMKILL'      then GetEMod(EModFighterBeamKill)
    else if key='EMODBEAMHITFIGHTERCHARGE' then GetEMod(EModBeamHitFighterCharge)
    else PvcrConfigKey:=False;
  end;

function ExpLevelName (lvl:int) : string;
  var i : int; s : string;
  begin
    s := ExperienceLevelNames;
    while lvl > 0 do
    begin
      i := Pos(',', s);
      if i > 0 then Delete(s, 1, i) else s := '';
      dec(lvl);
    end;
    i := Pos(',', s);
    if i > 0 then s := Copy(s, 1, i-1);
    Trim(s);
    ExpLevelName := s;
  end;

begin
  InitCombatCfgDefaults;    {4.1.71}
  VcrFileCaps := 0;
end.
'''
assert src.rstrip().endswith('end.')
src = src.rstrip()[:-4] + tail
# CRLF? keep LF like other port/files
open(sys.argv[1], 'w', encoding='latin-1').write(src)
print('ok')
