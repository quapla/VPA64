# 4.1.80 (item 53): diplomacy screen (Alt-D) - the row of a Crystal player shows the
# protection from his web mines.  planets.nu: colour of 'they offer'; PHost: colour of his
# sign in the column Mine.  THost: the screen has no data of the other players - unchanged.
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, "function  WebAltE : boolean; ", """function  NuWebColor (r:int) : byte;     {4.1.80: Alt-D, protection from the webs of Crystal player r}
function  WebAltE : boolean; """, s)
s = lit(f, """{ 4.1.78: no web drain for ship h: immune""", """{ 4.1.80: the web owner's level towards us is enough for no drain (was in NuNoDrain) }
function NuDrainLevel (webowner:int) : boolean;
  var lv : int;
  begin
    lv:=NuSetInt('webdraindiplomacylevel');
    NuDrainLevel:=NuWebImmune(webowner) or ((lv>0) and NuWebLevel(webowner,lv));
  end;

{ 4.1.80: the webs of player r for us: green = no hit and no drain, yellow = hits but no
  drain, red = hits and drain, white = relation or settings not known }
function NuWebColor (r:int) : byte;
  begin
    NuWebColor:=White;
    if not (ADDON.NU and NuInfo) or (r<1) or (r>12) then Exit;
    if not NuRel[r].known or (NuSet('webdiplomacylevel')='') then Exit;
    if (Race[player]=7) and (NuSet('crystalwebimmunity')='') then Exit;
    if NuWebImmune(r) then NuWebColor:=LightGreen
    else if NuSet('webdraindiplomacylevel')='' then Exit
    else if NuDrainLevel(r) then NuWebColor:=Yellow
    else NuWebColor:=LightRed;
  end;

{ 4.1.78: no web drain for ship h: immune""", s)
s = lit(f, """  var i,lv : int;
      o    : sptr;""", """  var i    : int;
      o    : sptr;""", s)
s = lit(f, """    if NuWebImmune(webowner) then Exit;
    lv:=NuSetInt('webdraindiplomacylevel');
    if (lv>0) and NuWebLevel(webowner,lv) then Exit;
""", """    if NuDrainLevel(webowner) then Exit;       {4.1.80: own function}
""", s)
save(f, s)

f = 'vpa/scores.pas'; s = load(f)
s = lit(f, "Messages,PHDiplo {4.1.73};", "Messages,PHDiplo {4.1.73},VPA2 {4.1.80: NuWebColor};", s)
s = lit(f, """          else SetColor(LightGray);
          OutTextXY(66*8,y,NuRelName(lfrom));""", """          else SetColor(LightGray);
          if Race[r]=7 then SetColor(NuWebColor(r));      {4.1.80: Crystals - his web mines}
          OutTextXY(66*8,y,NuRelName(lfrom));""", s)
s = lit(f, """    var y,l : int;
        s   : string[80];
    begin
      y:=Y0+rows*16+8;
      Clear(0,y,639,y+71);
""", """    var y,l : int;
        s   : string[80];
        crys: boolean;                                  {4.1.80}
    begin
      y:=Y0+rows*16+8;
      Clear(0,y,639,y+84);                              {4.1.80: was y+71}
      crys:=No;                                         {4.1.80: a Crystal player other than us}
      for l:=1 to rows do if (row[l]<>player) and (Race[row[l]]=7) then crys:=Yes;
      if crys then
      begin
        SetColor(LightGray);   OutTextXY(4,y+76,'Crystal webs:       = safe         = hits      = hits + drain        = unknown');
        SetColor(LightGreen);  OutTextXY(4+14*8,y+76,'green');
        SetColor(Yellow);      OutTextXY(4+28*8,y+76,'yellow');
        SetColor(LightRed);    OutTextXY(4+43*8,y+76,'red');
        SetColor(White);       OutTextXY(4+63*8,y+76,'white');
      end;
""", s)
save(f, s)

f = 'vpa/phdiplo.pas'; s = load(f)
s = lit(f, """  procedure DrawRow (n:int);
    var r,y,c,bit : int;
""", """  { 4.1.80: his web mines (minefield level): green = no hit and no drain, red = both, white =
    no alliance report.  As the PHost PDK: PlayersAreAllies and PlayerAllowsAlly - both must
    offer the alliance, a conditional level counts only when we offer it too }
  function WebColor (r:int) : byte;
    begin
      if not PAllyValid then WebColor:=White
      else if (old.OfferedFrom[r] and new.OfferedTo[r] and pha_Valid<>0) and (old.OfferedFrom[r] and pha_Mines<>0) and
              ((old.ConditionalFrom[r] and pha_Mines=0) or (new.OfferedTo[r] and pha_Mines<>0)) then WebColor:=LightGreen
      else WebColor:=LightRed;
    end;

  procedure DrawRow (n:int);
    var r,y,c,bit : int;
""", s)
s = lit(f, "          if b='.' then SetColor(DarkGray) else SetColor(LightGreen);\n",
"""          if b='.' then SetColor(DarkGray) else SetColor(LightGreen);
          if (c=3) and (Race[r]=7) then SetColor(WebColor(r));    {4.1.80: Crystals}
""", s)
s = lit(f, """    var y : int;
    begin
      y:=Y0+rows*16+6;
      Clear(0,y,639,479);
""", """    var y,i : int;
        crys: boolean;                                  {4.1.80}
    begin
      y:=Y0+rows*16+6;
      Clear(0,y,639,479);
      crys:=No;                                         {4.1.80: a Crystal player other than us}
      for i:=1 to rows do if (row[i]<>player) and (Race[row[i]]=7) then crys:=Yes;
      if crys then
      begin
        SetColor(LightGray);   OutTextXY(4,y+90,'Crystal webs, column Mine:       = safe      = hits + drain        = unknown');
        SetColor(LightGreen);  OutTextXY(4+27*8,y+90,'green');
        SetColor(LightRed);    OutTextXY(4+41*8,y+90,'red');
        SetColor(White);       OutTextXY(4+61*8,y+90,'white');
      end;
""", s)
save(f, s)
