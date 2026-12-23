# ==== 4.1.85: planets.nu games in which a race plays more than once (backlog 83) ====
# (C) 2026 by Steffen Frey, MPL 2.0.
# c2nu.pl 0.4.45 gives every player a number of his own (1..11) and writes the race of
# the numbers that differ from it into [SLOTS] of VPA64NU.INI.  VPA64 puts them into
# Race[]; the rules that asked the number now ask the race.  planets.nu only.
import re as _re85

f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "function  PlOwn (const a:IArr11) : longint;", "function  NuR (o:int) : int;                                     {4.1.85: planets.nu: race of player o; other hosts: o as before}\nfunction  PlOwn (const a:IArr11) : longint;", s)
s = lit(f, "function PlOwn (const a:IArr11) : longint;\n", """{ 4.1.85: planets.nu can have a race more than once: the number of a player is no longer his race.
  THost and PHost: unchanged, the number itself. }
function NuR (o:int) : int;
  begin
    if Addon.NU and (o>=1) and (o<=NUM_RACES) then NuR:=Race[o] else NuR:=o;
  end;

function PlOwn (const a:IArr11) : longint;
""", s)
save(f, s)

# ---- [SLOTS] is read with the configuration, before the data of the turn
f = 'vpa/config.pas'; s = load(f)
s = lit(f, "procedure ReadConfig2 (RWMode:boolean);\n  begin\n", """{ 4.1.85: [SLOTS] of VPA64NU.INI (c2nu.pl 0.4.45): number of a player = his race, when they differ.
  The values that belong to a race go along. }
procedure NuSlots;
  var t        : text;
      l        : string;
      n,r,p,c  : int;
      fm       : byte;
      on       : boolean;
  procedure CopyR (var a:IArr11);
    begin a[n]:=a[r] end;
  begin
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(t,addir+'VPA64NU.INI'); Reset(t);
    FileMode:=fm;
    if IOResult<>0 then Exit;
    on:=No;
    while not Eof(t) do
    begin
      ReadLn(t,l);
      if IOResult<>0 then Break;
      if (l<>'') and (l[1]='[') then
      begin
        if on then Break;
        on:=Copy(l,1,7)='[SLOTS]';
        Continue;
      end;
      if not on or (l='') or (l[1]=';') then Continue;
      p:=Pos(';',l); if p>0 then l:=Copy(l,1,p-1);
      p:=Pos('=',l); if p<2 then Continue;
      while (l<>'') and (l[Length(l)]=' ') do Delete(l,Length(l),1);
      Val(Copy(l,p+2,3),r,c); if c<>0 then Continue;
      l:=Copy(l,1,p-1);
      while (l<>'') and (l[Length(l)]=' ') do Delete(l,Length(l),1);
      Val(l,n,c); if c<>0 then Continue;
      if (n<1) or (n>11) or (r<1) or (r>12) then Continue;
      Race[n]:=r;
      if r<=11 then
      begin
        CopyR(TaxRate); CopyR(TaxCRate); CopyR(TaxNRate); CopyR(TaxNBound); CopyR(MinRate); CopyR(FreeFighters);
        CopyR(GroundKillFactor); CopyR(GroundDefenseFactor); CopyR(FighterSweepRange); CopyR(FighterSweepRate);
        CopyR(UnitsPerTorpRate); CopyR(CloneCost); CopyR(ExtraFighterBays);
      end;
    end;
    Close(t);
    if IOResult<>0 then ;
  end;

procedure ReadConfig2 (RWMode:boolean);
  begin
""", s)
s = lit(f, "    if PHOST and not Addon.NU then PHostFinal73;", "    if Addon.NU then NuSlots;                         {4.1.85}\n    if PHOST and not Addon.NU then PHostFinal73;", s)
save(f, s)

# ---- rules of a race that asked the number of the player
f = 'vpa/extfeat.pas'; s = load(f)
s, n1 = _re85.subn(r"if \(owner=6\) and \(natives>0\) and \(Nrace<>5\) then begin", "if (NuR(owner)=6) and (natives>0) and (Nrace<>5) then begin", s)
s = lit(f, "if (p^.owner=7) and CrystalsLikeDesert", "if (NuR(p^.owner)=7) and CrystalsLikeDesert", s)
s, n2 = _re85.subn(r"if \(owner=7\) and CrystalsLikeDesert", "if (NuR(owner)=7) and CrystalsLikeDesert", s)
s = lit(f, "if (temp>80) and (owner in [4,9,10,11]) then", "if (temp>80) and (NuR(owner) in [4,9,10,11]) then", s)
s = lit(f, "if (temp<20) and (owner=10) then", "if (temp<20) and (NuR(owner)=10) then", s)
s, n3 = _re85.subn(r"\(\(natives<colonists\) and \(owner=6\)\)", "((natives<colonists) and (NuR(owner)=6))", s)
s = lit(f, "((sh^.owner=4) or (sh^.owner=1) or", "((NuR(sh^.owner)=4) or (NuR(sh^.owner)=1) or", s)
assert (n1, n2, n3) == (2, 2, 2), (n1, n2, n3)
save(f, s)

f = 'vpa/plansim.pas'; s = load(f)
s, n1 = _re85.subn(r"in_ ?\.OWNER\s*=\s*(\d+)", r"NuR(trunc(in_.OWNER))=\1", s)
s, n2 = _re85.subn(r"next\.OWNER\s*=\s*6\b", "NuR(trunc(next.OWNER))=6", s)
assert (n1, n2) == (9, 1), (n1, n2)
save(f, s)

f = 'vpa/building.pas'; s = load(f)
s = lit(f, "if not ((owner = 2) or (owner = 7)) then colonists", "if not ((NuR(owner) = 2) or (NuR(owner) = 7)) then colonists", s)
save(f, s)

f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "(Race[owner]<>player) and (hull<>-1)", "(IIF(Addon.NU,owner,Race[owner])<>player) and (hull<>-1)", s)
s = lit(f, "      if Pos(K[i],s)>0 then begin SecRaceId:=R[i]; Exit end;\n", """      if Pos(K[i],s)>0 then
      begin
        SecRaceId:=R[i];
        if Addon.NU then                         {4.1.85: "feds 2" - the second player of the race}
          for q:=1 to 11 do
            if (q<>R[i]) and (Race[q]=R[i]) then
            begin
              n:=RaceName[q]; Trim(n);
              if (n<>'') and (n[Length(n)] in ['2'..'9']) and (Pos(n[Length(n)],s)>0) then SecRaceId:=q;
            end;
        Exit;
      end;
""", s)
s = lit(f, "  var i : int;\n  begin\n    SecRaceId:=0;\n", "  var i,q : int;\n      n   : string;\n  begin\n    SecRaceId:=0;\n", s)
s = lit(f, "mission:=IIF(player=3,9,10)", "mission:=IIF(NuR(player)=3,9,10)", s)
save(f, s)

# ---- Alt-D, page of the advantages: by race
f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "if (code<>0) or (id<>r) then Continue;", "if (code<>0) or (id<>NuR(r)) then Continue;       {4.1.85}", s)
save(f, s)

# ---- a message gives only the name of the race: with two of them the known owner, or the one that is not us
f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, "  function GetRace : int;\n    var r       : int;\n", "  function GetRace : int;\n    var r,q,o   : int;\n", s)
s = lit(f, "        PHOSTget:=PHOSTget or PGraces;\n      end;\n      GetRace:=r;\n", """        PHOSTget:=PHOSTget or PGraces;
      end
      else if Addon.NU then                      {4.1.85}
      begin
        o:=0;
        if (id>=1) and (id<=NUM_PLANETS) and (MsgRType[mt]='P') then o:=TEnd^.data^.eplan[id].owner
        else if (id>=1) and (id<=500) and (MsgRType[mt]='M') and (TEnd^.data^.mines[id]<>nil) then o:=TEnd^.data^.mines[id]^.owner;
        if (o>=1) and (o<=11) and (o<>player) and (NuR(o)=NuR(r)) then r:=o
        else if r=player then
          for q:=11 downto 1 do
            if (q<>player) and (NuR(q)=NuR(player)) then r:=q;
      end;
      GetRace:=r;
""", s)
save(f, s)
