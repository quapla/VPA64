# ==== 4.1.81: displays (backlog 34, 35, 52c, 52d, 58c, 58d, 60, 61) ====
# (C) 2026 by Steffen Frey, MPL 2.0.

# ---------------------------------------------------------------- screen.pas: 34, 60, 61
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "procedure WriteMaxPop(cpos:integer;cdiff:longint);\n",
"""procedure WriteMaxPop(cpos:integer;cdiff,sdiff,fdiff:longint);   {4.1.81: sdiff, fdiff = supplies, MC being beamed}
procedure WriteBaseNeed (y:int; dT,dD,dM,dF:longint);          {4.1.81}
procedure WriteDiskFood (y:int; cdiff,sdiff,fdiff:longint);    {4.1.81}
""", s) if s.count("procedure WriteMaxPop(cpos:integer;cdiff:longint);\n") == 1 else s.replace(
"procedure WriteMaxPop(cpos:integer;cdiff:longint);\n",
"""procedure WriteMaxPop(cpos:integer;cdiff,sdiff,fdiff:longint);   {4.1.81: sdiff, fdiff = supplies, MC being beamed}
procedure WriteBaseNeed (y:int; dT,dD,dM,dF:longint);          {4.1.81}
procedure WriteDiskFood (y:int; cdiff,sdiff,fdiff:longint);    {4.1.81}
""", 1)
s = lit(f, "procedure WriteMaxPop(cpos:integer;cdiff:longint);\n",
"""{ 4.1.81: small font, what a starbase (mining station) here costs: green = lies on the planet,
  yellow = with the cargo of the own ships in orbit, red = missing.  d.. = being beamed down;
  supplies count as megacredits }
procedure WriteBaseNeed (y:int; dT,dD,dM,dF:longint);
  var c    : TFullPrice;
      j,id : int;
      sT,sD,sM,sF : longint;
      x    : int;
      may  : boolean;
      h    : sptr;
  function Col (need,have,ships:longint) : byte;
    begin
      if have>=need then Col:=LightGreen
      else if have+ships>=need then Col:=Yellow
      else Col:=LightRed;
    end;
  procedure Put (cl:byte; const t:string);
    begin
      SetColor(cl);
      OutTextXY(x,y,t);
      x:=x+TextWidth(t)+4;
    end;
  begin
    if lplan=nil then Exit;
    if (lplan^.owner<>0) and (lplan^.owner<>player) then Exit;
    id:=PlanetIdOf(lplan);
    if (id=0) or (TTurn^.data^.base[id]<>nil) or (lplan^.build=1) then Exit;
    GetBaseCost(player,c);
    PlanetoidBaseCost(lplan,c);
    sT:=0; sD:=0; sM:=0; sF:=0;
    for j:=1 to NUM_SHIPS do
    begin
      h:=TTurn^.data^.ship[j];
      if h<>nil then
        if (h^.owner=player) and (h^.when=turn) and
           (h^.x=TTurn^.data^.xyplan[id,1]) and (h^.y=TTurn^.data^.xyplan[id,2]) then
        begin
          inc(sT,MaxL(h^.T,0)); inc(sD,MaxL(h^.D,0)); inc(sM,MaxL(h^.M,0));
          inc(sF,MaxL(h^.credits,0)+MaxL(h^.sup,0));
        end;
    end;
    sT:=MaxL(sT-dT,0); sD:=MaxL(sD-dD,0); sM:=MaxL(sM-dM,0); sF:=MaxL(sF-dF,0);
    with lplan^ do
    begin
      dT:=dT+MaxL(T,0); dD:=dD+MaxL(D,0); dM:=dM+MaxL(M,0);
      dF:=dF+MaxL(funds,0)+MaxL(supplies,0);
    end;
    may:=(dT+sT>=c.Tri) and (dD+sD>=c.Dur) and (dM+sM>=c.Mol) and (dF+sF>=c.MC+c.Supplies);
    SetTextStyle(SmallFont,HorizDir,4);
    x:=MX0;
    if may then Put(cPInfo,'May build:') else Put(cPInfo,'Base:');
    Put(Col(c.Tri,dT,sT),'T'+NStr0(c.Tri));
    Put(Col(c.Dur,dD,sD),'D'+NStr0(c.Dur));
    Put(Col(c.Mol,dM,sM),'M'+NStr0(c.Mol));
    Put(Col(longint(c.MC)+c.Supplies,dF,sF),NStr0(longint(c.MC)+c.Supplies)+'$');
    SetTextStyle(DefaultFont,HorizDir,1);
  end;

{ 4.1.81: planetoid in a debris disk with more clans than the limit: the supplies eaten in the
  next turn and how many clans stay for good, with the best number of factories that the
  megacredits and supplies pay for (3 MC and 1 supply each).  A colony that lands in this turn
  can build them one turn later }
procedure WriteDiskFood (y:int; cdiff,sdiff,fdiff:longint);
  var id,k,bk : int;
      lim,cl,su,mc,fa,best,r,die,eat : longint;
      landed : boolean;
      t : string;
  function Stay (k:int) : longint;
    var c,s,f,d,e : longint;
        n : int;
    begin
      c:=cl; s:=su; f:=fa;
      for n:=1 to 150 do
      begin
        if c<=lim then Break;
        if n=IIF(landed,1,2) then
        begin
          if (k>s) or (f+k>c) then begin Stay:=-1; Exit end;
          dec(s,k); inc(f,k);
        end;
        if f>c then f:=c;                          { not more factories than clans }
        s:=s+f;
        NuOverpop(c,lim,s,d,e);
        dec(s,e); dec(c,d);
      end;
      Stay:=c;
    end;
  begin
    if (lplan=nil) or not ADDON.NU then Exit;
    if (lplan^.owner<>0) and (lplan^.owner<>player) then Exit;
    id:=PlanetIdOf(lplan);
    if not NuPlanetoid(id) then Exit;
    landed:=(lplan^.owner=player);
    lim:=NuPlanetoidMaxFor(id,Race[player]);
    cl:=MaxL(lplan^.colonists,0)+cdiff;
    su:=MaxL(lplan^.supplies,0)+sdiff;
    mc:=MaxL(lplan^.funds,0)+fdiff;
    fa:=MaxL(lplan^.factories,0);
    if (cl<=lim) or (cl<=0) then Exit;
    best:=-1; bk:=0;
    for k:=0 to MinL(100,MinL(mc div 3,su)) do
    begin
      r:=Stay(k);
      if r>best then begin best:=r; bk:=k end;
    end;
    NuOverpop(cl,lim,su+MinL(fa,cl),die,eat);
    SetTextStyle(SmallFont,HorizDir,4);
    t:='eats '+NStr0(eat)+' sup, ';
    if best<=0 then begin SetColor(LightRed); t:=t+'dies out' end
    else begin
      SetColor(Green);
      t:=t+NStr0(best)+' cl. stay';
      if fa+bk>0 then t:=t+' ('+NStr0(fa+bk)+' fact.)';
    end;
    OutTextXY(MX0,y,t);
    SetTextStyle(DefaultFont,HorizDir,1);
  end;

procedure WriteMaxPop(cpos:integer;cdiff,sdiff,fdiff:longint);
""", s)
s = lit(f, "      dp,r,cline:integer;\n      enemy:boolean;", "      dp,r,cline:integer;\n      sup0:longint;   {4.1.81}\n      enemy:boolean;", s)
s = lit(f, "    if not enemy then lplan^.colonists:=lplan^.colonists+cdiff;",
"""    sup0:=lplan^.supplies;
    if not enemy and (sdiff<>0) then lplan^.supplies:=MaxL(sup0,0)+sdiff;    {4.1.81}
    if not enemy then lplan^.colonists:=lplan^.colonists+cdiff;""", s)
s = lit(f, "    if not enemy then lplan^.colonists:=lplan^.colonists-cdiff;",
"""    if not enemy then lplan^.colonists:=lplan^.colonists-cdiff;
    lplan^.supplies:=sup0;""", s)
i = s.index("        s:=''; if (GAmax>GAmin) then s:=NStr(GAmin)+'-';")
j = s.index("          OutTextXY(MX0+8,cline,'GC   : >9999');") + len("          OutTextXY(MX0+8,cline,'GC   : >9999');")
s = s[:i] + """        if GAmin>=10000 then s:='>9999'                 {4.1.81: shorter, was cut off at the right edge}
        else begin
          s:=''; if (GAmax>GAmin) then s:=NStr0(GAmin)+'-';
          if (GAmax<10000) then s:=s+NStr0(GAmax) else s:=s+'>9999';
        end;
        OutTextXY(MX0+8,cline,'GC:'+s);
        if (lplan^.defense>=0) and (GAmax>GAmin) then   { with the defense posts there are now }
        begin
          SetTextStyle(SmallFont,HorizDir,4);
          OutTextXY(MX0+10+(3+Length(s))*8,cline-1,'='+NStr0(long(Ceil(colo*long(GroundDefenseFactor[lplan^.owner])*
                    ((1+lplan^.defense/20.0)/long(GroundKillFactor[player]))))));
          SetTextStyle(DefaultFont,HorizDir,1);
        end;""" + s[j:]
s = lit(f, "      Clear(MX0+8,nline,639,nline+7);\n      if (maxnat>0) then begin",
           "      Clear(MX0,nline,639,nline+7);\n      if not enemy and (maxnat<=0) then WriteDiskFood(nline-1,0,0,0);    {4.1.81}\n      if (maxnat>0) then begin", s)
save(f, s)

# ---------------------------------------------------------------- vpa3.pas: cargo screen, 52c helper
f = 'vpa/vpa3.pas'; s = load(f)
s = lit(f, """      if ((i=6) and showpop) then begin
        if (lr=2) then
          WriteMaxPop(CY0+72,a[2,6])
        else
          WriteMaxPop(CY0+72,-a[3,6]);
      end else
        Clear(MX0,CY0+72,639,CY0+72+7);
""", """      Clear(MX0,CY0+72,639,CY0+72+15);                       {4.1.81}
      if showpop and (lplan<>nil) then
      begin
        own:=(lplan^.owner=player) and (lplan^.when=today);
        for k:=2 to 7 do if own then un[k]:=-a[3,k] else un[k]:=a[2,k];   { what comes down to the planet }
        if (i=6) or ((i=5) and (own or (lplan^.owner=0))) then
        begin
          WriteMaxPop(CY0+72,un[6],un[5],un[7]);
          WriteDiskFood(CY0+78,un[6],un[5],un[7]);
        end
        else if i in [2,3,4,7] then WriteBaseNeed(CY0+76,un[2],un[3],un[4],long(un[5])+un[7]);
      end;
""", s)
save(f, s)

s = load(f)
s = lit(f, "        s       : string[5];\n        allowss : boolean;\n",
           "        s       : string[5];\n        allowss : boolean;\n        own     : boolean;                       {4.1.81}\n        un      : array [2..7] of int;\n", s)
save(f, s)

# ---------------------------------------------------------------- vpa4.pas
f = 'vpa/vpa4.pas'; s = load(f)
assert s.count("WriteMaxPop(-1,0)") == 2
s = s.replace("WriteMaxPop(-1,0)", "WriteMaxPop(-1,0,0,0)")
s = lit(f, """        end else if PlanetMayBuildBase(number) then begin
          SetColor(cPInfo);
          OutTextXY(MX0,351,'May build Starbase');
        end;""", """        end else WriteBaseNeed(350,0,0,0,0);          {4.1.81: what it costs; "May build:" with the cargo of the ships}""", s)
save(f, s)

# ---------------------------------------------------------------- vpa2.pas: 52c, 52d, 35
f = 'vpa/vpa2.pas'; s = load(f)
s = lit(f, """              j:=j+trunc((Sup div 3)*EPShipAlchemy100KT / 100);""",
"""          if Addon.NU then                      {4.1.81: planets.nu client: 1 point for each 100 supplies used}
          begin
            if UpCase(fcode)<>'NAL' then
              if NuExtraAlchemy(fcode) then j:=j+(Sup div 6)*6 div 100
                                       else j:=j+(Sup div 9)*9 div 100;
          end
          else
              j:=j+trunc((Sup div 3)*EPShipAlchemy100KT / 100);""", s)
s = lit(f, "{ 4.1.79: planets.nu client MoveShip/SafePassage: normal mines",
"""{ 4.1.81: planets.nu client SweepMines: nobody sweeps the mines or webs of a player to whom
  he gives Safe Passage or more himself }
function FieldSpared (i:int) : boolean;
  var o : int;
  begin
    o:=TTurn^.data^.mines[i]^.owner;
    FieldSpared:=ADDON.NU and (o>=1) and (o<=12) and NuRel[o].known and (NuRel[o].lto>=2);
  end;

{ 4.1.79: planets.nu client MoveShip/SafePassage: normal mines""", s)
s = lit(f, """      OwnSw[i]:=0;
      if FieldFoe(i) then
""", """      OwnSw[i]:=0;
      if FieldFoe(i) and not FieldSpared(i) then   {4.1.81}
""", s)
s = lit(f, "      if (j<>i) and FieldFoe(j) then\n", "      if (j<>i) and FieldFoe(j) and not FieldSpared(j) then   {4.1.81}\n", s)
s = lit(f, "    if i=0 then i:=FieldAt(tx,ty,No);\n    if i=0 then Exit;\n    WebAltE:=Yes;\n    if not FieldFoe(i) then",
"""    if i=0 then i:=FieldAt(tx,ty,No);
    if i=0 then Exit;
    WebAltE:=Yes;
    if FieldFoe(i) and FieldSpared(i) then                       {4.1.81: another field here that can be swept?}
    begin
      ox:=0;
      for oy:=1 to NUM_MINES do
        if (ox=0) and FieldFoe(oy) then
          if not FieldSpared(oy) then
            with TTurn^.data^.mines[oy]^ do
              if Sqr(1.0*tx-x)+Sqr(1.0*ty-y)<=units then ox:=oy;
      if ox=0 then
      begin
        Say(Yellow,FieldName(i)+': you give its owner Safe Passage - your ships do not sweep it');
        Exit;
      end;
      i:=ox;
    end;
    if not FieldFoe(i) then""", s)
s = lit(f, "      if (ox<>i) and FieldFoe(ox) and (FldN<16) then\n", "      if (ox<>i) and FieldFoe(ox) and (FldN<16) then if not FieldSpared(ox) then   {4.1.81}\n", s)

# 35: place of the planet names
s = lit(f, """        SetColor(LightGray);
        for i:=1 to NUM_PLANETS do if (planet[i]<>NIL) then 
          if (xyplan[i,1]<>-1) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then
          begin
            if showP then begin
              c:=eplan[i].owner;
              if c=255 then c:=0;
              SetColor(RaceColor[c,_P_]);
              if ShowN and (planet[i]^.natives>0) then OutTextXY(xx,yy-13,PlName(i,No))
              else OutTextXY(xx,yy-4,PlName(i,No));
            end;""", """        SetColor(LightGray);
        if showP then NamesStart(ShowN);          {4.1.81}
        for i:=1 to NUM_PLANETS do if (planet[i]<>NIL) then 
          if (xyplan[i,1]<>-1) and Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then
          begin
            if showP then begin
              c:=eplan[i].owner;
              if c=255 then c:=0;
              SetColor(RaceColor[c,_P_]);
              if ShowN and (planet[i]^.natives>0) then OutTextXY(xx,yy-13,PlName(i,No))
              else NamePut(i,xx,yy,PlName(i,No));
            end;""", s)
k = s.index("procedure DrawMap (")
k = s.index("procedure DrawMap (", k + 10) if s.count("procedure DrawMap (") > 1 else k
s = s[:k] + """{ 4.1.81: planet names on the map.  A name stands above its planet; where it would cover the
  point of another planet or a name written before, it goes below, to the right or to the left
  of its own planet - the place that covers the least, points of planets first }
type  TNameBox = record x1,y1,x2,y2 : int end;
var   NameN  : int;                                      { names written }
      NameB  : array [1..NUM_PLANETS] of TNameBox;
      NamePN : int;                                      { planets on the screen }
      NamePX,NamePY,NamePI : array [1..NUM_PLANETS] of int;

procedure NamesStart (nat:boolean);
  var i,xx,yy,w : int;
  begin
    NameN:=0; NamePN:=0;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if xyplan[i,1]<>-1 then
          if Abs2Scr(xyplan[i,1],xyplan[i,2],xx,yy) then
          begin
            inc(NamePN);
            NamePX[NamePN]:=xx; NamePY[NamePN]:=yy; NamePI[NamePN]:=i;
            if nat and (planet[i]<>nil) then
              if planet[i]^.natives>0 then             { two lines above the point: they stay there }
              begin
                w:=Max(TextWidth(PlName(i,No)),TextWidth('9999'+#39+' Amorp (100%)')) div 2;
                inc(NameN);
                with NameB[NameN] do begin x1:=xx-w; x2:=xx+w; y2:=yy-5; y1:=yy-13-TextHeight('H') end;
              end;
          end;
  end;

procedure NamePut (id,xx,yy:int; const nm:string);
  var w,h,k,j,bk : int;
      cost,best  : longint;
      b,bb       : TNameBox;
  begin
    w:=TextWidth(nm); h:=TextHeight('H');
    best:=MaxLongint; bk:=1;
    for k:=1 to 4 do
    begin
      case k of
        1 : begin b.x1:=xx-w div 2; b.y2:=yy-4 end;          { above, as ever }
        2 : begin b.x1:=xx-w div 2; b.y2:=yy+4+h end;        { below }
        3 : begin b.x1:=xx+5;       b.y2:=yy+h div 2 end;    { right }
        4 : begin b.x1:=xx-5-w;     b.y2:=yy+h div 2 end;    { left }
      end;
      b.x2:=b.x1+w; b.y1:=b.y2-h;
      cost:=0;
      if k>1 then
        if (b.x1<0) or (b.x2>479) or (b.y1<0) or (b.y2>479) then cost:=5000;
      for j:=1 to NamePN do
        if NamePI[j]<>id then
          if (NamePX[j]>=b.x1-1) and (NamePX[j]<=b.x2+1) and (NamePY[j]>=b.y1) and (NamePY[j]<=b.y2+1) then cost:=cost+1000;
      for j:=1 to NameN do
        with NameB[j] do
          if (b.x1<x2) and (b.x2>x1) and (b.y1<y2) and (b.y2>y1) then
            cost:=cost+Min(b.x2,x2)-Max(b.x1,x1)+20;
      if cost<best then begin best:=cost; bk:=k; bb:=b end;
      if cost=0 then Break;
    end;
    if NameN<NUM_PLANETS then begin inc(NameN); NameB[NameN]:=bb end;
    if bk=1 then OutTextXY(xx,yy-4,nm)
    else begin
      SetTextJustify(LeftText,BottomText);
      OutTextXY(bb.x1,bb.y2,nm);
      SetTextJustify(CenterText,BottomText);
    end;
  end;

""" + s[k:]
save(f, s)

# ---------------------------------------------------------------- extfeat.pas: 58c, 58d
f = 'vpa/extfeat.pas'; s = load(f)
s = lit(f, """          {rebel}
          if (temp<20) and (owner=10) then
            l:=90000;
""", "", s)
s = lit(f, """              l:=60;
        end;
""", """              l:=60;
        end;
      {rebel; 4.1.81: also from 15 to 19 degrees, was only below 15}
      if (temp<20) and (owner=10) then
        l:=MaxL(l,90000);
""", s)
s = lit(f, "    i       : int;\n    rec     : ResStatPtr;\n", "    i       : int;\n    rec     : ResStatPtr;\n    img     : array [0..15+StatBody] of byte;   {4.1.81}\n", s)
s = lit(f, "      rec := New(ResStatPtr);\n      DecodeObject(buf,rec^,SizeOf(rec^));\n",
"""      { 4.1.81: the record is 8 + 100 bytes from the DOS versions of VPA (pointers of 4 bytes) and
        from VPA64 since 4.1.81, 16 + 100 bytes from older versions of VPA64.  The two pointers
        are never used from the message }
      if (dl[1]<>8+StatBody) and (dl[1]<>16+StatBody) then begin
        InitWarning('Data rejected: statistics of an unknown version');
        Exit;
      end;
      DecodeObject(buf,img,dl[1]);
      rec := New(ResStatPtr);
      rec^.prev:=nil; rec^.next:=nil;
      Move(img[dl[1]-StatBody],rec^.race,StatBody);
""", s)
s = lit(f, "                  ExtFeatTransmitDataChoose('Statistic T'+NStr0(rec^.turn), rec, SizeOf(rec^));",
"""                  FillChar(stImg,SizeOf(stImg),0);      {4.1.81: the record of the DOS versions, for all versions of VPA}
                  Move(rec^.race,stImg[8],StatBody);
                  ExtFeatTransmitDataChoose('Statistic T'+NStr0(rec^.turn), @stImg, SizeOf(stImg));""", s)
s = lit(f, "procedure WriteResourceStats;\n", "var stImg : array [0..7+StatBody] of byte;    {4.1.81}\n\nprocedure WriteResourceStats;\n", s)
save(f, s)

# ---------------------------------------------------------------- vpadata.pas: 35, the real cause
# Since 4.1.1 this unit uses SysUtils, whose function Trim hid the procedure Trim of StrF: names of
# planets kept their blanks (20 characters) and stood left of their points on the map.
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "    Trim(s);\n    PlName:=s;", "    StrF.Trim(s);    {4.1.81: not the function of SysUtils}\n    PlName:=s;", s)
save(f, s)
