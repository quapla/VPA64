# ==== 4.1.78: hull choice (F5) - only hulls that can be built in this planets.nu game
# (C) 2026 by Steffen Frey, MPL 2.0 ====
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "function  EnterHull (x,y,ha0:int; restore: boolean) : int;\nfunction  EnterEngine",
"""function  EnterHull (x,y,ha0:int; restore: boolean) : int;
function  EnterHullSim (x,y,cur:int; restore: boolean) : int;   {4.1.78}
function  EnterEngine""", s)
a = s.index("function EnterHull (x,y,ha0:int; restore: boolean) : int;\n  var   i       : int;")
b = s.index("function EnterEngine (x,y,ha0:int; restore: boolean) : int;\n  const")
s = s[:a] + """{ 4.1.78: the hulls by name; the choice goes by the number of the hull, no longer
  by its name (two hulls can have the same first 18 characters).  build: only the
  hulls that a race of this planets.nu game can build ([RACEHULLS], c2nu 0.4.42) }
function HullChoice (x,y,cur:int; restore,build:boolean) : int;
  var   i,k,n,r,p : int;
        ok      : boolean;
        lst     : array [1..NUM_HULLS] of byte;
        can     : array [1..NUM_HULLS] of boolean;
  begin
    HullChoice:=cur;
    FillChar(can,SizeOf(can),0); n:=0;
    if build and Addon.NU then
      for p:=1 to NUM_RACES do
      begin
        r:=Race[p];
        if (r>=1) and (r<=12) and ((r<12) or (NuPlName[12]<>'')) then      { Horwasp only when they play }
          for i:=1 to NuRaceHullN[r] do
          begin
            k:=NuRaceHull[r,i];
            if (k>=1) and (k<=NUM_HULLS) and not can[k] then begin can[k]:=Yes; inc(n) end;
          end;
      end;
    ok:=(n=0);                            { no list: all hulls }
    n:=0;
    for i:=1 to NUM_HULLS do
      if (ok or can[i]) and (ITrim(Hulls[i].name)<>'') then
      begin
        k:=n;
        while (k>=1) and (Hulls[lst[k]].name>Hulls[i].name) do begin lst[k+1]:=lst[k]; dec(k) end;
        lst[k+1]:=i; inc(n);
      end;
    if n=0 then begin MenuKey:=27; Exit end;
    p:=1;
    NewMenu;
    if restore then UnLockReservedMemory(MenuSize(x,y,x+18*8,10,Yes));
    for i:=1 to n do
    begin
      AddMenuItem(Hulls[lst[i]].name,White,No);
      if lst[i]=cur then p:=i;
    end;
    ChooseMenu(x,y,x,x+18*8,10,White,Yellow,p,No,restore,-1);
    if (MenuKey=13) and (MenuValue>=1) and (MenuValue<=n) then HullChoice:=lst[MenuValue];
    NewMenu;
    if restore then LockReservedMemory;
  end;

function EnterHull (x,y,ha0:int; restore: boolean) : int;
  begin
    EnterHull:=HullChoice(x,y,ha0,restore,No);
  end;

function EnterHullSim (x,y,cur:int; restore: boolean) : int;
  begin
    EnterHullSim:=HullChoice(x,y,cur,restore,Yes);
  end;

""" + s[b:]
save(f, s)

f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "k:=EnterHull(x1,y,halpha[lr],No);", "k:=EnterHullSim(x1,y,v[lr].hull,No);   {4.1.78: hulls of this game, by number}", s)
save(f, s)
