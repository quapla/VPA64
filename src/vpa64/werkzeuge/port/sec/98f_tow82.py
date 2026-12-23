# ==== 4.1.82 (h1): tow reports on the ship screen instead of the map (backlog 72, 59), free small font (70) ====
# (C) 2026 by Steffen Frey, MPL 2.0.  The font table port/files/little_vpa.inc is under the SIL OFL 1.1.
import shutil as _sh

# ---------------------------------------------------------------- 70: the small font
for _fn in ('litt_vpa.chr', 'litt_vpa.inc'):         # the Borland font, if mkport.py still made it
    _p = os.path.join(T, 'vpa', _fn)
    if os.path.exists(_p): os.remove(_p)
_sh.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'files', 'little_vpa.inc'),
         os.path.join(T, 'vpa', 'little_vpa.inc'))
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, "{$I litt_vpa.inc}   {PORT: LITT_VPA.CHR as a byte table, was linked as litt_vpa.obj}\n",
"""{$I little_vpa.inc}   {4.1.82: the free font Little Character (SIL OFL 1.1), was litt_vpa}
""", s)
s = lit(f, "    if UseSmallFont then GrErr(RegisterBGIFont(@LittVpaFont));\n",
"""    if UseSmallFont then
      if CyrillicFont then GrErr(RegisterBGIFont(@LittVpaFontRus))      {4.1.82}
      else GrErr(RegisterBGIFont(@LittVpaFont));
""", s)
save(f, s)
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "{PORT: font is loaded from LITT_VPA.CHR}", "{4.1.82: the font is in little_vpa.inc}", s)
s = lit(f, "procedure LoadAlternateFont;\n  var f:file;\n", """{4.1.82: is the font loaded with "Font = ..." a Cyrillic one (code page 866)?  There the Russian
  letters at 130 and 142 look like the Latin B and O; VPA64RUS.FNT yes, sanserif.fnt no.  Without
  such a font VPA64 writes code page 437 }
function CyrillicFont : boolean;
  function Same (a,b:int) : boolean;
    var i : int;
    begin
      Same:=No;
      for i:=0 to 15 do
        if StandardFont[a*16+i]<>StandardFont[b*16+i] then Exit;
      Same:=Yes;
    end;
  begin
    CyrillicFont:=(FontName<>'') and Same(130,Ord('B')) and Same(142,Ord('O'));
  end;

procedure LoadAlternateFont;
  var f:file;
""", s)
_o = "procedure LoadAlternateFont;\n"                 # the first one is the interface
assert s.count(_o) == 2
s = s.replace(_o, _o + "function  CyrillicFont : boolean;   {4.1.82}\n", 1)
save(f, s)

# ---------------------------------------------------------------- 72: the rule "assumed to hold"
f = 'vpa/building.pas'; s = load(f)
s = lit(f, "procedure RunHost(number :word; TempShipsPtr: stptr);   {4.1.48: for the simulation}\n",
"""procedure RunHost(number :word; TempShipsPtr: stptr);   {4.1.48: for the simulation}
function  ShipDataKnown (h:sptr) : boolean;            {4.1.82: all data of the ship known}
function  TowAssumed (h,e:sptr) : boolean;             {4.1.82: ship h tows e: e might resist, but its data are not known}
""", s)
_can = """  function CanTow (h:sptr) : boolean;                     { also: can resist }
    begin
      CanTow:=No;
      if (h^.hull<1) or (h^.hull>NUM_HULLS) then Exit;
      if Hulls[h^.hull].engines>1 then CanTow:=Yes
      else if not Addon.NU then
        CanTow:=OneEngineTow or (PHOST and IsShipFunc3(h^,SPC_Tow,-1,-1));
    end;

"""
_ally = """  function AllyShips (o,t:int) : boolean;                 { PHost: o offers t the ship level }
    begin
      AllyShips:=No;
      if (o<1) or (o>NUM_RACES) or (t<1) or (t>NUM_RACES) then Exit;
      AllyShips:=(o=t) or (alliance[0,o,t]>=2) or ((alliance[0,o,t]=1) and (alliance[0,t,o]>0));
    end;

"""
s = lit(f, _can, "", s)                              # both one level up, for TowAssumed
s = lit(f, _ally, "", s)
s = lit(f, "{  Below procedure is for forecasting next turn     minerals on given base/planet.\n",
"""{ 4.1.82: was inside of TowPhase }
""" + _can + _ally + """  { PHost: the ship e does not resist the tower h, whatever its data are }
  function Cooperates (h,e:sptr) : boolean;
    var n : int;
    begin
      Cooperates:=No;
      if not PHOST or Addon.NU then Exit;
      n:=TowedShipsCooperate;
      if n=255 then if (PHOSTver='') or (PHOSTver>='4.0e') then n:=1 else n:=0;
      Cooperates:=((n>=1) and (h^.owner=e^.owner)) or ((n=2) and AllyShips(e^.owner,h^.owner));
    end;

function ShipDataKnown (h:sptr) : boolean;             { as RunHost asks for its GoodShips }
  begin
    with h^ do
      ShipDataKnown:=(hull<>-1) and (mission<>-1) and (fuel<>-1) and (mass<>-1) and (warp<>-1) and
                     (El<>-1) and (Wl<>-1) and (Tl<>-1) and (T<>-1) and (D<>-1) and (M<>-1);
  end;

function TowAssumed (h,e:sptr) : boolean;              { used by RunHost and by the ship screen }
  begin
    TowAssumed:=No;
    if (h=nil) or (e=nil) then Exit;
    if ShipDataKnown(e) or Cooperates(h,e) then Exit;
    TowAssumed:=Yes;
    if PHOST and not Addon.NU and AllowAlternativeTowing then Exit;
    if (e^.hull>=1) and (e^.hull<=NUM_HULLS) then TowAssumed:=CanTow(e);
  end;

{  Below procedure is for forecasting next turn     minerals on given base/planet.
""", s)
s = lit(f, """        w,n : int;
        r,d : double;
    begin
      Resist:=trHold;
      h:=TempShips[id]; e:=TempShips[ie];
      if PHOST and not Addon.NU then
      begin
        n:=TowedShipsCooperate;
        if n=255 then if (PHOSTver='') or (PHOSTver>='4.0e') then n:=1 else n:=0;
        if (n>=1) and (h^.owner=e^.owner) then Exit;
        if (n=2) and AllyShips(e^.owner,h^.owner) then Exit;
        if AllowAlternativeTowing then
        begin
          if not GoodShips^[ie] then begin Resist:=trAssume; Exit end;
          r:=Strength(e,nil);
""", """        w   : int;
        r,d : double;
    begin
      Resist:=trHold;
      h:=TempShips[id]; e:=TempShips[ie];
      if Cooperates(h,e) then Exit;                       {4.1.82}
      if not GoodShips^[ie] then
      begin
        if TowAssumed(h,e) then Resist:=trAssume;
        Exit;
      end;
      if PHOST and not Addon.NU then
      begin
        if AllowAlternativeTowing then
        begin
          r:=Strength(e,nil);
""", s)
s = lit(f, """      if (e^.hull>=1) and (e^.hull<=NUM_HULLS) then if not CanTow(e) then Exit;
      if not GoodShips^[ie] then begin Resist:=trAssume; Exit end;
      w:=h^.warp;
""", """      if (e^.hull>=1) and (e^.hull<=NUM_HULLS) then if not CanTow(e) then Exit;
      w:=h^.warp;
""", s)
save(f, s)

# ---------------------------------------------------------------- 72: the simulation keeps what failed, per turn and tower
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, "procedure SimComparePage (auto:boolean);   { Alt-S }\n\nimplementation\n",
"""procedure SimComparePage (auto:boolean);   { Alt-S }
function  SimTowNote (id:int; var c:byte) : string;    { 4.1.82: how the tow of ship id went before the shown simulated turn }

implementation
""", s)
a = s.index("{ 4.1.81: what was assumed or failed with the tows of a simulated turn; shown on its map }\n")
b = s.index("{ 4.1.81: missions that follow a ship: Intercept,", a)
assert b - a < 900
s = s[:a] + """{ 4.1.82: the tows of a simulated turn that failed or stopped early: shown on the screen of the
  towing ship (SimTowNote; before: all tows on the map).  An assumed tow is told on the screen of
  the towed ship (VPA2.SayMoving).  Only in memory }
const MaxNote = 500;
type  TNote = string[32];                    { small font: at most 144 pixels }
var   TowNote  : array [1..MaxNote] of record t,id:int; c:byte; s:TNote end;
      TowNoteN : int;

procedure NoteTow (tno,id:int; c:byte; const s:TNote; const long_:string);     { s='' : only the log }
  begin
    Log('Ship '+NStr0(id)+long_);
    if (s='') or (TowNoteN>=MaxNote) then Exit;
    inc(TowNoteN);
    TowNote[TowNoteN].t:=tno; TowNote[TowNoteN].id:=id;
    TowNote[TowNoteN].c:=c;   TowNote[TowNoteN].s:=s;
  end;

procedure ClearNotes (tno:int);
  var i,n : int;
  begin
    n:=0;
    for i:=1 to TowNoteN do
      if TowNote[i].t<>tno then begin inc(n); TowNote[n]:=TowNote[i] end;
    TowNoteN:=n;
  end;

function SimTowNote (id:int; var c:byte) : string;
  var i : int;
  begin
    SimTowNote:=''; c:=LightRed;
    if not SimActive or (turn<>today) then Exit;
    for i:=1 to TowNoteN do                   { the last one: the end of the order after an early stop }
      if (TowNote[i].t=today) and (TowNote[i].id=id) then
      begin SimTowNote:=TowNote[i].s; c:=TowNote[i].c end;
  end;

""" + s[b:]
a = s.index("  procedure SayTow (i,j:int);     {4.1.81}\n")
b = s.index("  begin\n    SaveGlob(g);\n    w:=CopyTD(src);\n", a)
assert b - a < 1900 and "star cluster" in s[a:b]
s = s[:a] + """  procedure SayTow (i,j:int);     {4.1.81; 4.1.82: a short text for the ship screen}
    var b : string[12];
        t : string[24];
    procedure Fail (const s:TNote; const l:string);
      begin NoteTow(tno+1,i,LightRed,s,l) end;
    begin
      b:=NStr0(j); t:=': tow of '+b;
      case tRes[i] of
        trAssume : NoteTow(tno+1,i,0,'',' tows '+b+' (foreign, data unknown: assumed to hold)');
        trFree   : Fail('no fuel left: '+b+' broke free',': no fuel left, '+b+' breaks free and flies on');
        trWarp   : Fail('tow of '+b+' broke: its warp '+NStr0(pre^[j]^.warp),
                        t+' breaks: its warp '+NStr0(pre^[j]^.warp)+', far waypoint');
        trStrong : Fail('tow of '+b+' broke: too strong',t+' breaks: it is not weaker');
        trEngine : Fail('tow failed: one engine',': one engine, cannot tow');
        trFuel   : Fail('tow failed: no fuel',': no fuel, cannot tow');
        trLost   : Fail('tow of '+b+' lost: other tower',t+' lost: another ship tows it');
        trSelf   : Fail('tow failed: is towed itself',': is towed itself, does not tow '+b);
        trHere   : Fail('tow failed: '+b+' not here',': ship '+b+' not here, no tow');
        trHull   : Fail(b+' cannot be towed',': ship '+b+' cannot be towed');
        trHyp    : Fail('tow failed: hyperjump',': hyperjump, does not tow '+b);
        trCloak  : Fail('tow failed: '+b+' cloaks',': ship '+b+' cloaks, no tow');
        trLoop   : Fail('tow failed: ring of tows',t+' fails: that ship tows in a ring');
      end;
      if tStop[i]=1 then NoteTow(tno+1,i,Yellow,'tow stopped: debris disk',': tow stops before the debris disk');
      if tStop[i]=2 then NoteTow(tno+1,i,Yellow,'tow stopped: star cluster',': tow stops before the star cluster');
    end;
""" + s[b:]
s = lit(f, "        Log('Ship '+NStr0(i)+': tow blocked by the field of '+NStr0(TowBlockedBy(i)));\n",
"""        NoteTow(tno+1,i,LightRed,'tow failed: interdictor '+NStr0(TowBlockedBy(i)),     {4.1.82}
                ': tow blocked by the field of '+NStr0(TowBlockedBy(i)));
""", s)
s = lit(f, "          NoteTow(tno+1,'Ship '+NStr0(i)+': no fuel left, the tow order ends');\n",
           "          NoteTow(tno+1,i,LightRed,'no fuel left: tow order ended',': no fuel left, the tow order ends');   {4.1.82}\n", s)
s = lit(f, "procedure SimDrawMap;\n  var i,n,xx,yy : int;\n", "procedure SimDrawMap;\n  var i,xx,yy : int;\n", s)
a = s.index("    n:=0;                                     {4.1.81: the tows: what was assumed, what failed}\n")
b = s.index("    if SimRisk<>nil then\n", a)
assert b - a < 420
s = s[:a] + s[b:]                                    # 4.1.82: no tow lines on the map any more
save(f, s)

# ---------------------------------------------------------------- 72: the ship screen
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """        SetColor(Yellow);
        OutTextXY(MX0,128,'Being towed by '+NStr0(towed));
""", """        SetColor(Yellow);
        if TowAssumed(TTurn^.data^.ship[towed],lship) then      {4.1.82: foreign ship, data not known}
          SmallLine(128,'assumed to be towed by '+NStr0(towed))
        else
        OutTextXY(MX0,128,'Being towed by '+NStr0(towed));
""", s)
s = lit(f, "procedure SayMoving;            { currently called for lship only }\n",
"""{ 4.1.82: one line of the right column in the small font, at most 144 pixels wide }
procedure SmallLine (y:int; s:string);
  begin
    if UseSmallFont then SetTextStyle(SmallFont,HorizDir,4);
    while (s<>'') and (TextWidth(s)>640-MX0) do Dec(s[0]);
    OutTextXY(MX0,y-IIF(UseSmallFont,2,0),s);
    if UseSmallFont then SetTextStyle(DefaultFont,HorizDir,1);
  end;

procedure SayMoving;            { currently called for lship only }
""", s)
s = lit(f, "      SayMission(h,number);\n      if (mission<>-1) and (enemy<>-1) then\n",
"""      SayMission(h,number);
      s2:=SimTowNote(number,twc);              {4.1.82: simulation: the tow of this ship failed}
      if s2<>'' then
      begin
        SetColor(twc);
        SmallLine(IIF(mission>15,120,208),s2);     { below Enemy:; with a third mission line above Dest: }
        SetColor(cSInfo);
      end;
      if (mission<>-1) and (enemy<>-1) then
""", s)
s = lit(f, "        itx     : string;     {4.1.29}\n        itc     : int;\n        s       : string[18];\n",
           "        itx     : string;     {4.1.29}\n        itc     : int;\n        twc     : byte;       {4.1.82}\n        s       : string[18];\n", s)
save(f, s)
