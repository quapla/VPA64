{ VPA64 - 64-bit rewrite 2026: (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}
unit HullHelp;
{ VPA64 4.1.52: a short help for each special function of a hull (the blue
  line in the starbase build screen). The names come from HULLFUNC/PHost or,
  for planets.nu, from VPA64NU.INI [HULLSPECIAL]; they are compared without
  blanks and signs. planets.nu also gives the hull's own text
  ([HULLSPECIALTEXT], c2nu.pl 0.4.37), which is shown below. }

interface

function HullFnText (const name:string) : string;

implementation

uses NuGame;   { 4.1.78 }

function Key (const s:string) : string;
  var i : integer;
      r : string;
  begin
    r:='';
    i:=1;
    while i<=Length(s) do
    begin
      if s[i]='(' then Break;                   { " (L1)" experience levels }
      if s[i] in ['a'..'z','0'..'9'] then r:=r+s[i]
      else if s[i] in ['A'..'Z'] then r:=r+chr(ord(s[i])+32);
      inc(i);
    end;
    Key:=r;
  end;

const N = 78;
      T : array [1..N,1..2] of string[200] = (
  ('alchemyship',       'Turns cargo into other goods each turn: classic alchemy 3 supplies into 1 mineral; some planets.nu ships make fuel instead (see the text below).'),
  ('alchemy',           'Turns 3 supplies in the cargo hold into 1 mineral each turn (friendly codes alt, ald, alm choose the mineral; NAL stops it).'),
  ('advancedrefinery',  'Turns minerals in the cargo hold into neutronium (fuel) without supplies.'),
  ('refinery',          'Turns minerals and supplies in the cargo hold into neutronium (fuel).'),
  ('heatsto50',         'Terraforming: warms the planet it orbits by 1 degree per turn up to 50.'),
  ('coolsto50',         'Terraforming: cools the planet it orbits by 1 degree per turn down to 50.'),
  ('heatsto100',        'Terraforming: warms the planet it orbits by 1 degree per turn up to 100.'),
  ('terraformship',     'Terraforming: changes the temperature of the planet it orbits by 1 degree per turn (see the text below for the direction).'),
  ('hyperdrive',        'Jumps about 350 ly through hyperspace for 50 fuel: friendly code HYP, a waypoint and warp > 0. Not out of a warp well.'),
  ('hyperjump',         'Jumps about 350 ly through hyperspace for 50 fuel: friendly code HYP, a waypoint and warp > 0. Not out of a warp well.'),
  ('gravitonic',        'Gravitonic accelerator: flies twice as far as other ships at the same warp.'),
  ('scansallwormholes', 'Sees all wormholes of the map.'),
  ('gamblingship',      'Casino on board: makes 1 MC per turn for each clan of colonists it carries.'),
  ('gambling',          'Casino on board: makes 1 MC per turn for each clan of colonists it carries.'),
  ('advancedanticloak', 'Anti-cloak that also uncovers ships with an advanced cloak.'),
  ('anticloakimmunity', 'Anti-cloak devices do not uncover this ship.'),
  ('anticloak',         'Uncovers cloaked enemy ships near it; they cannot stay cloaked.'),
  ('tachyondevice',     'Decloaks every cloaked enemy ship within 10 ly.'),
  ('imperialassault',   'Imperial assault: drop 10 clans on any planet and it is yours.'),
  ('chunnelinitiator',  'Opens a chunnel (wormhole) to another chunnel ship: friendly code = id of the target; ships with it go along.'),
  ('chunnelself',       'Can chunnel itself to a chunnel target (friendly code = id of the target).'),
  ('chunnelothers',     'Can send other ships through a chunnel without going itself.'),
  ('chunneltarget',     'Ships that can chunnel may jump to this ship.'),
  ('chunnelstabilizer', 'Lets ships in the area start chunnels while they are moving.'),
  ('chunneling',        'Opens a chunnel (wormhole) to another chunnel ship: friendly code = id of the target, enough fuel, minimum distance.'),
  ('stargate',          'Ships can chunnel from here to any other stargate or chunnel target.'),
  ('ramscoop',          'Collects neutronium from space while it flies.'),
  ('fullbioscan',       'Finds all native life of a planet when it sensor sweeps.'),
  ('advancedbioscan',   'Finds all native life of a planet when it sensor sweeps.'),
  ('bioscan',           'Finds some native life (about 20%) on planets when it sensor sweeps.'),
  ('advancedcloak',     'Cloaks without burning fuel (planets.nu: also in ion storms).'),
  ('hardenedcloak',     'PHost: a cloak that is harder to break than the normal one (see the PHost documentation).'),
  ('blinkcloak',        'Can cloak for one turn, then has to stay uncloaked for one turn.'),
  ('webcloak',          'Is cloaked while it starts the turn in its owner''s web mines.'),
  ('recloakintercept',  'Cloaks again right after a cloak-intercept attack (if undamaged).'),
  ('cloakedfighterbays','While cloaked, adds its bays and fighters to own carriers in the same fight.'),
  ('cloak',             'Can become invisible with the cloak mission. Burns fuel while cloaked; ion storms and anti-cloak uncover it.'),
  ('glorydevicelowdamage', 'Can blow itself up (friendly code pop) and damages the ships at its place.'),
  ('glorydevicehighdamage','Can blow itself up (friendly code pop) and badly damages the ships at its place.'),
  ('glorydevice',       'Can blow itself up (friendly code pop) and damages the ships at its place.'),
  ('unclonable',        'This hull cannot be cloned.'),
  ('cloneonce',         'This hull can be cloned only once.'),
  ('ungiveable',        'This ship cannot be given to another player.'),
  ('giveonce',          'This ship can be given away only once.'),
  ('level2tow',         'PHost: a strong tractor beam that can also tow ships that try to escape.'),
  ('tow',               'Has a tractor beam to tow other ships (tow mission).'),
  ('planetimmunity',    'Planets cannot attack this ship.'),
  ('orecondenser',      'Raises the mineral density of the planet it orbits by 5% per turn (up to 50%).'),
  ('boarding',          'PHost: can capture enemy ships by boarding them.'),
  ('academy',           'PHost: trains crew - ships gain experience faster.'),
  ('repairship',        'Repairs other ships in space with the Repair Ship mission (no crew added).'),
  ('repairs',           'Repairs other ships in space.'),
  ('fullweaponry',      'PHost: keeps its full weapons even when damaged.'),
  ('hardenedengines',   'PHost: damage does not slow the engines down.'),
  ('commander',         'PHost: gives experience to the other ships of its fleet.'),
  ('commandship',       'Own ships at its place (not intercepting) move before enemy ships and before mine laying.'),
  ('ionshield',         'Ion storms do not harm, drag or uncover it.'),
  ('webmineimmunity',   'Web mines do not stop or drain it, nor the ships travelling with it.'),
  ('radiationshielding','Loses no crew or colonists in star cluster radiation.'),
  ('elusive',           'Torpedoes hit it only rarely (planets.nu: 10%).'),
  ('squadron',          'A few long range fighters: a defeat costs only one of them, the others attack again.'),
  ('pod',               'Horwasp pod: hard to see and must be intercepted to be attacked.'),
  ('swarm',             'Can split apart and spread its clans to all planets within 100 ly.'),
  ('heavyhull',         'Fighters hardly get through its heavy hull.'),
  ('deepscanner',       'Deep scan: may find moving ships within 200 ly. It must stand still, away from planets and warp wells.'),
  ('nebulascanner',     'Sees ships and planets inside nebulas up to 100 ly away, whatever the intensity.'),
  ('chameleondevice',   'Can look like any other ship type (10 fuel per turn).'),
  ('educator',          'Raises the government of the natives by 5% per turn, up to Representative.'),
  ('disruptionfield',   'Makes enemy ships start the fight with weapons uncharged and 2 fighter bays less (not the Federation).'),
  ('emorksspiritbonus', 'One more fighter bay for each homeworld you hold.'),
  ('tantrumdevice',     'Charges up in ion storms and releases a kinetic blast.'),
  ('temporallance',     'Throws itself and the ships with it forward in time and space; they come back elsewhere turns later.'),
  ('sunburstdevice',    'Heats a planet within 200 ly by up to 2 degrees.'),
  ('moveminefields',    'Can push and pull minefields (Push / Pull Minefield missions).'),
  ('trailer',           'Has no engines: cannot move or intercept by itself, it must be towed.'),
  ('interdictor',       'Interdict mission: lighter ships in the field cannot move away, and nobody can tow there.'),
  ('shieldgenerator',   'Gives your other ships at its place extra shields.'),
  ('stealtharmor',      'Harder to see - the slower it flies, the less visible.'));

function HullFnText (const name:string) : string;
  var k : string;
      i : integer;
  begin
    HullFnText:='';
    k:=Key(name);
    if k='' then Exit;
    if (k='webmineimmunity') and NuSetOn('sapphirenowebimmunity') then          { 4.1.78 }
      begin HullFnText:='Switched off in this game: web mines stop and drain it like any other ship.'; Exit end;
    if (k='stealtharmor') and (NuSetInt('simplestealtharmordist')>0) then       { 4.1.78 }
    begin
      Str(NuSetInt('simplestealtharmordist'),k);
      HullFnText:='Enemy ships see it only within '+k+' ly. Not while it is damaged, out of fuel or irradiated.';
      Exit;
    end;
    for i:=1 to N do
      if k=T[i,1] then begin HullFnText:=T[i,2]; Exit end;
    for i:=1 to N do                            { "Chunnel Initiator ..." and the like }
      if Copy(k,1,Length(T[i,1]))=T[i,1] then begin HullFnText:=T[i,2]; Exit end;
    if Copy(k,1,7)='enables' then
      HullFnText:='Trade station: starbases within 100 ly can send and receive money. It must stand still, away from planets.'
    else if Copy(k,1,9)='recharges' then
      HullFnText:='Refuels the ships at its place every turn.'
    else if Copy(k,1,11)='accelerates' then
      HullFnText:='Accelerates pods sent through it and refuels the ships at its place.';
  end;

end.
