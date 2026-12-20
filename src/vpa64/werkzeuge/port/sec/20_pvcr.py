# ==== 4.1.71: native PHost combat (PVCRALG, derived from PCC2ng, taken from VPA-Linux a2c358a) ====
# New unit port/files/pvcralg.pas.  PHost VCRs are played without PVCR.EXE; the combat simulator
# (F5), its statistics and the forecast of the simulation use the PHost rules in PHost games.
# THost and planets.nu (Addon.NU) are unchanged.

import shutil as _sh
_sh.copy(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'files', 'pvcralg.pas'),
         os.path.join(T, 'vpa', 'pvcralg.pas'))

# ---------------------------------------------------------------- config.pas: PHost combat keys
f = 'vpa/config.pas'; s = load(f)
s = lit(f, "uses    Screen,ptcgraph,VPAData,Messages,VPAInit,RST_TRN,ExtFeat",
           "uses    Screen,ptcgraph,VPAData,Messages,VPAInit,RST_TRN,ExtFeat,PVCRALG {4.1.71}", s)
s = lit(f, """                kmExplMap       : ExplMap:=YesNo;
              end;
            end;
        end;
    end;
    Close(f);
    ReadConfigFile:=Yes;""", """                kmExplMap       : ExplMap:=YesNo;
              end;
            end
          else if sec=sPHOST then PvcrConfigKey(s1,s);   {4.1.71: PHost combat keys for the native combat}
        end;
    end;
    Close(f);
    ReadConfigFile:=Yes;""", s)
s = lit(f, """procedure ReadConfig2 (RWMode:boolean);
  begin
    if PHOST then PHOSTget""", """procedure ReadConfig2 (RWMode:boolean);
  begin
    InitCombatCfgDefaults;              {4.1.71: PHost combat defaults, pconfig.src overrides them}
    if PHOST then PHOSTget""", s)
save(f, s)

# ---------------------------------------------------------------- tcombat.pas: the PHost viewer
f = 'vpa/tcombat.pas'; s = load(f)
s = lit(f, """procedure NuCombatDefaults;
procedure LoadPic (lr:LRtype; pic:byte; rot,fli,truncpal,process:boolean);""",
"""procedure NuCombatDefaults;
{ 4.1.71: native PHost combat (PVCRALG).  caps = capabilities of the VCR file,
  phost3 = PHost 3/4 (False: PHost 2), simul = the record comes from the combat
  simulator: dd[].race is then the race and PvcrSimPlayer the player whose
  PHost options apply (0 = the first player of this race) }
const   PvcrSimPlayer : array [LRtype] of int = (0,0);
procedure CombatPHost (var vcr:VCRData; Animate:boolean; speed:byte; Sounds,KeyIntr:boolean;
                       caps:word; phost3,simul:boolean);
procedure LoadPic (lr:LRtype; pic:byte; rot,fli,truncpal,process:boolean);""", s)
s = lit(f, "uses    ptcgraph,StrF,Screen,Keyboard;", "uses    ptcgraph,StrF,Screen,Keyboard,PVCRALG;   {4.1.71: PVCRALG}", s)

pv = r"""

{ ===========================================================================
  4.1.71: native PHost combat viewer.  Taken from VPA-Linux a2c358a
  (TCOMBAT.PAS, CombatPHost and the pv* visualizer callbacks, (c) 2026 Pablo
  Romano Gomez; the parts derived from PCC2ng (c) Stefan Reuther &
  contributors, PCC II License Terms).  PVCRALG does the arithmetic, these
  callbacks only draw its state.  VPA64 changes: PortPutPic and the image
  header of VPA64, fighter rows as in the THost viewer (fy[]), beams from the
  laser points of the picture, the planet drawn as in the THost viewer (no
  planet disc), Lemmings on a capture, torpedo/fighter count of the record,
  options of the simulator (race, player, capabilities).
  Screen x = 320 + metres/100.
  =========================================================================== }

const pvMaxFtr = 50;   { = VCR_MAX_FTRS of PVCRALG }
      pvMaxWpn = 20;   { = VCR_MAX_BEAMS = VCR_MAX_TORPS of PVCRALG (and size of bb[]/cc[]) }

var   pvFX : array [TVcrSide, 0..pvMaxFtr-1] of int;  { last screen x, -1 = none }
      pvFH : array [TVcrSide, 0..pvMaxFtr-1] of int;  { heading it was drawn with }
      pvDead : array [LRtype] of boolean;             { destroyed: explosion at the end }

function pvSX (m:longint) : int;
  begin pvSX := 320 + m div 100; end;

function pvLR (side:TVcrSide) : LRtype;
  begin if side=vsLeft then pvLR:=Left else pvLR:=Right; end;

function pvFY (side:TVcrSide; track:int) : int;   { y of a fighter: the rows of the THost viewer }
  begin
    if side=vsLeft then pvFY := fy[1+(track mod 10)]
                   else pvFY := fy[11+(track mod 10)];
  end;

function pvFmt1 (t:longint; w:byte) : string;      { tenths -> 'nn.n', right aligned }
  var r : string; neg : boolean;
  begin
    neg := t<0; if neg then t:=-t;
    Str(t div 10,r); r:=r+'.'+chr(48+t mod 10);
    if neg then r:='-'+r;
    while Length(r)<w do r:=' '+r;
    pvFmt1:=r;
  end;

procedure pvDrawFighter (x,y,h,c:int);
  begin
    if not Show then Exit;
    SetColor(c); h:=h*2-3;
    Line(x+h,y-2,x+h,y+2); Line(x+h,y-2,x-h,y); Line(x+h,y+2,x-h,y);
  end;

procedure pvPutShip (lr:LRtype);
  begin
    if useSVGA then
    begin
      convertImage(img[lr]^,img256);
      PortPutPic(x[lr],y[lr],img256,NormalPut);
    end
    else PortPutPic(x[lr],y[lr],img[lr]^,NormalPut);
  end;

procedure pvRefreshAmmo (side:TVcrSide);
  var lr:LRtype; nf:int; oi:TVcrObject;
  begin
    lr:=pvLR(side); oi:=VcrObjInfo(side);
    { as PVCR: only the fighters in the bays, not those in flight }
    if oi.numBays>0 then nf:=oi.numFighters
                    else nf:=oi.numTorps;
    if Show and ((oi.numBays>0) or (oi.numLaunchers>0)) then
    begin
      Gauge(barX[lr],bamY,White,tf[lr],nf);
      Str(nf:4,s); WriteXY(23+byte(lr)*40,22,s);
    end;
    tf[lr]:=nf;
  end;

procedure pvRefreshGauges (side:TVcrSide);
  var lr:LRtype; ns,nd,nc:int;
  begin
    lr:=pvLR(side);
    ns:=VcrCurShield(side); nd:=VcrCurDamage(side); nc:=VcrCurCrew(side);
    if Show then
    begin
      DrawShield(lr,Off);
      Gauge(barX[lr],bshY,_Green,shld[lr],ns);
      Gauge(barX[lr],bdaY,_Red,dam[lr],nd);
      if (lr=Left) or (planet=0) then Gauge(barX[lr],bcrY,_Yellow,crew[lr],nc);
      shld[lr]:=ns; DrawShield(lr,On);
      WriteXY(TX[lr]+8,19, pvFmt1(VcrCurShieldT(side),5));
      WriteXY(TX[lr]+8,20, pvFmt1(VcrCurDamageT(side),5));
      if (lr=Left) or (planet=0) then WriteXY(TX[lr]+8,21, pvFmt1(VcrCurCrewT(side),6));
    end;
    shld[lr]:=ns; dam[lr]:=nd; crew[lr]:=nc;
  end;

procedure pvShipPoint (lr:LRtype; var px,py:int);   { a laser point of the picture }
  var i:int;
  begin
    if nlas[lr]>0 then
    begin
      i:=Random(nlas[lr])+1;
      px:=x[lr]+las[lr,i,1]; py:=y[lr]+las[lr,i,2];
    end
    else begin px:=pvSX(VcrObjectX(TVcrSide(byte(lr)))); py:=SY end;
  end;

{ --- the 8 events of the visualizer (TVcrVisualizer of PVCRALG) --- }

procedure pvStartFighter (side:TVcrSide; track:int);
  begin
    pvFX[side,track]:=-1;
    pvRefreshAmmo(side);
  end;

procedure pvLandFighter (side:TVcrSide; track:int);
  begin
    if pvFX[side,track]>=0 then pvDrawFighter(pvFX[side,track],pvFY(side,track),pvFH[side,track],Black);
    pvFX[side,track]:=-1;
    pvRefreshAmmo(side);
  end;

procedure pvKillFighter (side:TVcrSide; track:int);
  begin
    if pvFX[side,track]>=0 then
    begin
      pvDrawFighter(pvFX[side,track],pvFY(side,track),pvFH[side,track],Black);
      if Show then Blast(pvFX[side,track],pvFY(side,track));
    end;
    pvFX[side,track]:=-1;
    pvRefreshAmmo(side);
  end;

procedure pvFireBeam (side:TVcrSide; track,target,hit,damage,kill:int);
  var opp:TVcrSide; x1,y1,x2,y2,c:int;
  begin
    if side=vsLeft then opp:=vsRight else opp:=vsLeft;
    if Show then
    begin
      if track<0 then pvShipPoint(pvLR(side),x1,y1)
                 else begin x1:=pvSX(VcrFighterX(side,track)); y1:=pvFY(side,track); end;
      if target<0 then pvShipPoint(pvLR(opp),x2,y2)
                  else begin x2:=pvSX(VcrFighterX(opp,target)); y2:=pvFY(opp,target); end;
      if track>=0 then c:=_Red else if hit>0 then c:=bclr[pvLR(side)] else c:=_Gray;
      if track<0 then Beam(x1,y1,x2,y2,c,wl[pvLR(side)]) else Beam(x1,y1,x2,y2,c,0);
    end;
    if (hit>0) and (target<0) then pvRefreshGauges(opp);
  end;

procedure pvFireTorpedo (side:TVcrSide; hit,launcher:int);
  var opp:TVcrSide; lr:LRtype; x1,y1,x2,y2:int;
  begin
    if side=vsLeft then opp:=vsRight else opp:=vsLeft;
    lr:=pvLR(side);
    if Show then
    begin
      x1:=pvSX(VcrObjectX(side)); y1:=SY+(launcher+1-(launs[lr]+1) div 2)*TR;
      if hit>=0 then pvShipPoint(pvLR(opp),x2,y2)
      else begin
        if lr=Left then x2:=639+TR else x2:=-TR;
        y2:=SY+((launcher and 1)*2-1)*SR*2;
      end;
      Torpedo(x1,y1,x2,y2,_Green,Min(Max(tl[lr],0),10));
    end;
    if hit>=0 then pvRefreshGauges(opp);
    pvRefreshAmmo(side);
  end;

procedure pvKillObject (side:TVcrSide);
  var i:int;
  begin
    pvDead[pvLR(side)]:=true;
    if Show and Beep then
    begin
      for i:=1 to 150 do begin Sound(100+Random(500)); Delay(5); end;
      NoSound;
    end;
  end;

procedure pvUpdateBeam (side:TVcrSide; id:int);
  var lr:LRtype;
  begin
    if (id<0) or (id>=pvMaxWpn) then Exit;
    lr:=pvLR(side);
    bb[lr,id+1]:=Min(VcrBeamStatus(side,id) div 10,100);
    Laser(lr,id+1);
  end;

procedure pvUpdateLauncher (side:TVcrSide; id:int);
  var lr:LRtype; step:int;
  begin
    if (id<0) or (id>=pvMaxWpn) then Exit;
    lr:=pvLR(side);
    case VcrLauncherStatus(side,id) of
      0..499   : step:=1;
      500..999 : step:=15;
      else       step:=30;
    end;
    if cc[lr,id+1]=step then Exit;
    cc[lr,id+1]:=step;
    Launcher(lr,id+1);
  end;

procedure pvDrawWeapons;
  var side:TVcrSide; oi:TVcrObject; i:int;
  begin
    FillChar(bb,SizeOf(bb),0);
    FillChar(cc,SizeOf(cc),0);
    for side:=vsLeft to vsRight do
    begin
      oi:=VcrObjInfo(side);
      for i:=0 to Min(oi.numBeams,10)-1     do pvUpdateBeam(side,i);
      for i:=0 to Min(oi.numLaunchers,10)-1 do pvUpdateLauncher(side,i);
    end;
  end;

procedure pvUpdateShips;
  var nx:int;
  begin
    if not Show then Exit;
    SX[Left]:=pvSX(VcrObjectX(vsLeft));
    SX[Right]:=pvSX(VcrObjectX(vsRight));
    Dist:=VcrDistance div 100;
    Str(Dist:3,s); WriteXY(42,17,s);
    nx:=SX[Left]-szx[Left] div 2;
    if planet<>0 then
      if nx > x[Right]-10-szx[Left] then nx := x[Right]-10-szx[Left];
    if nx<0 then nx:=0;
    if nx<>x[Left] then begin DrawShield(Left,Off); x[Left]:=nx; end;
    DrawShield(Left,On);
    pvPutShip(Left);
    if planet=0 then
    begin
      nx:=SX[Right]-szx[Right] div 2; if nx>640-szx[Right] then nx:=640-szx[Right];
      if nx<>x[Right] then begin DrawShield(Right,Off); x[Right]:=nx; end;
    end;
    DrawShield(Right,On);
    pvPutShip(Right);
  end;

procedure pvUpdateFighters;
  var side:TVcrSide; track,nx,h,c,st:int;
  begin
    if not Show then Exit;
    for side:=vsLeft to vsRight do
      for track:=0 to pvMaxFtr-1 do
      begin
        st:=VcrFighterStatus(side,track);
        if st<>0 then
        begin
          if pvFX[side,track]>=0 then pvDrawFighter(pvFX[side,track],pvFY(side,track),pvFH[side,track],Black);
          nx:=pvSX(VcrFighterX(side,track));
          if st=1 then h:=IIF(side=vsLeft,1,2) else h:=IIF(side=vsLeft,2,1);
          if side=vsLeft then c:=_Green else c:=_Yellow;
          pvDrawFighter(nx,pvFY(side,track),h,c);
          pvFX[side,track]:=nx; pvFH[side,track]:=h;
        end
        else if pvFX[side,track]>=0 then
        begin
          pvDrawFighter(pvFX[side,track],pvFY(side,track),pvFH[side,track],Black);
          pvFX[side,track]:=-1;
        end;
      end;
  end;

procedure CombatPHost (var vcr:VCRData; Animate:boolean; speed:byte; Sounds,KeyIntr:boolean;
                       caps:word; phost3,simul:boolean);
  var lobj,robj : TVcrObject;
      seed,sig,flags,btype : word;
      vis : TVcrVisualizer;
      lr  : LRtype; xx,yy1,yy2,p : int; side:TVcrSide; track:int; ch:word;
      ex  : int;
      res : TVcrResult;
      aborted : boolean;
  function RClass (p:int) : int;                 { race class of the simulator: 1,2,5 or 3 = other }
    begin
      if VPAData.Race[p] in [1,2,5] then RClass:=VPAData.Race[p] else RClass:=3;   { tcombat has its own race[] }
    end;
  function SimOwner (lr:LRtype; rc:int) : int;   { the player whose PHost options apply }
    var p:int;
    begin
      SimOwner:=1;
      if (PvcrSimPlayer[lr] in [1..11]) and (RClass(PvcrSimPlayer[lr])=rc) then
        begin SimOwner:=PvcrSimPlayer[lr]; Exit end;
      for p:=11 downto 1 do if RClass(p)=rc then SimOwner:=p;
    end;
  begin
    Show:=Animate; Beep:=Sounds; KeyStop:=KeyIntr; WAIT:=(10-speed)*DDelay;
    planet:=vcr.planet; r:=vcr.K0;
    MapVCR(vcr,lobj,robj,seed,sig,flags,btype);
    if simul then
    begin
      lobj.race:=vcr.dd[Left].race;  lobj.owner:=SimOwner(Left,lobj.race);
      robj.race:=vcr.dd[Right].race; robj.owner:=SimOwner(Right,robj.race);
    end;
    for lr:=Left to Right do
    begin
      shpw[lr]:=vcr.shpw[lr]; dam[lr]:=vcr.dd[lr].dam; crew[lr]:=vcr.dd[lr].crew;
      race[lr]:=vcr.dd[lr].race; pic[lr]:=vcr.dd[lr].pic; wl[lr]:=vcr.dd[lr].wl;
      bays[lr]:=vcr.dd[lr].bays; tl[lr]:=vcr.dd[lr].tl;
      shld[lr]:=Max(vcr.shld[lr],0); name[lr]:=vcr.dd[lr].name;
    end;
    { counts as PVCRALG sees them (weaps has the experience level in its high byte,
      launs of a planet with tubes the torpedoes) }
    weaps[Left]:=Min(lobj.numBeams,20);      weaps[Right]:=Min(robj.numBeams,20);
    launs[Left]:=Min(lobj.numLaunchers,20);  launs[Right]:=Min(robj.numLaunchers,20);
    if lobj.numBays>0 then tfn[Left]:=lobj.numFighters else tfn[Left]:=lobj.numTorps;
    if robj.numBays>0 then tfn[Right]:=robj.numFighters else tfn[Right]:=robj.numTorps;
    tf[Left]:=tfn[Left]; tf[Right]:=tfn[Right];
    if pic[Right]=0 then pic[Right]:=vcr.plnpic;
    Trim(name[Left]); LPad(name[Left],20);
    SX[Left]:=pvSX(-29000); SX[Right]:=pvSX(29000); Dist:=SX[Right]-SX[Left];
    for lr:=Left to Right do begin i:=Max(100-dam[lr],0); if i<shld[lr] then shld[lr]:=i; end;

    if Show then
    begin
      LoadPic(Left,pic[Left],pic[Left] in RotPic,pic[Left] in FliPic,Yes,Yes); AnalysePic(Left,pic[Left]);
      LoadPic(Right,pic[Right],pic[Right] in RotPic,not(pic[Right] in FliPic),Yes,Yes); AnalysePic(Right,pic[Right]);
      ClearDevice; SetPal; TextAttr:=White;
      WriteXY(10,0,name[Left]+'       versus       '+name[Right]);
      WriteXY(32,17,'Distance:    00');
      WriteXY(36,1,'PHost combat');
      for lr:=Left to Right do
      begin
        xx:=TX[lr];
        if ((caps and 2) <> 0) and not simul then   { the simulator has no experience levels }
        begin
          ex := (word(vcr.dd[lr].weaps) shr 8) and $FF;
          if ex > NumExperienceLevels then ex := 0;
          WriteXY(xx,18,'Rank  : '+ExpLevelName(ex));
        end;
        WriteXY(xx,19,'Shield: '+pvFmt1(longint(shld[lr])*10,5)+'% ('+NStr0(shpw[lr])+'tw)');
        WriteXY(xx,20,'Damage: '+pvFmt1(longint(dam[lr])*10,5)+'%');
        if (lr=Left) or (planet=0) then WriteXY(xx,21,'Crew  : '+pvFmt1(longint(crew[lr])*10,6));
        if (tl[lr]>0) and (launs[lr] or tf[lr]>0) and (tl[lr]<=10) then
        begin
          Str(tf[lr]:4,s); WriteXY(xx,22,'Torps :   '+s);
          s:=Torps[tl[lr]].name; Trim(s);
          WriteXY(xx,23,s+Proper(launs[lr],' tube')+' ('+NStr00(launs[lr],'NTP')+')');
        end else
        if bays[lr] or tf[lr]>0 then
        begin
          Str(tf[lr]:4,s); WriteXY(xx,22,'Fgtrs :   '+s);
          WriteXY(xx,23,Proper(bays[lr],'Fighter bay')+' ('+NStr00(bays[lr],'NTP')+')');
        end;
        if (weaps[lr]>0) and (wl[lr] in [1..10]) then
        begin s:=Beams[wl[lr]].name; Trim(s); WriteXY(xx,25,Proper(weaps[lr],s)+' ('+NStr0(weaps[lr])+')'); end;
        xx:=barX[lr];
        Gauge(xx,bshY,_Green,0,shld[lr]);
        Gauge(xx,bdaY,_Red,0,dam[lr]);
        if (lr=Left) or (planet=0) then Gauge(xx,bcrY,_Yellow,0,crew[lr]);
        Gauge(xx,bamY,White,0,tf[lr]);
      end;
      szx[Left]:=img[Left]^[1]+1;  szx[Right]:=img[Right]^[1]+1;
      szy[Left]:=img[Left]^[2]+1;  szy[Right]:=img[Right]^[2]+1;
      x[Left]:=Max(SX[Left]-szx[Left] div 2,0);
      if planet=0 then x[Right]:=Min(SX[Right]-szx[Right] div 2,640-szx[Right])
                  else x[Right]:=$23A-szx[Right] div 2;     { the planet stands where the THost viewer has it }
      y[Left]:=SY-szy[Left] div 2; y[Right]:=SY-szy[Right] div 2;
      yy1:=szy[Left]; yy2:=szy[Right];                    { fighter rows as in Battle }
      if yy1>yy2 then begin yy2:=y[Left]+yy1; yy1:=y[Left] end
                 else begin yy1:=y[Right]; yy2:=y[Right]+yy2 end;
      for p:=1 to 10 do begin fy[p]:=yy1-FR*p; fy[p+10]:=yy2+FR*p; end;
    end;

    for side:=vsLeft to vsRight do for track:=0 to pvMaxFtr-1 do begin pvFX[side,track]:=-1; pvFH[side,track]:=1; end;
    pvDead[Left]:=false; pvDead[Right]:=false;
    vis.startFighter:=pvStartFighter; vis.landFighter:=pvLandFighter; vis.killFighter:=pvKillFighter;
    vis.fireBeam:=pvFireBeam; vis.fireTorpedo:=pvFireTorpedo;
    vis.updateBeam:=pvUpdateBeam; vis.updateLauncher:=pvUpdateLauncher; vis.killObject:=pvKillObject;
    SetCapabilities(caps);
    SetPhost3(phost3);
    InitBattle(lobj,robj,seed,vis);
    pvDrawWeapons;

    aborted:=No;
    while PlayCycle do
      if Show then
      begin
        pvUpdateShips;
        pvUpdateFighters;
        Delay(WAIT);
        if KeyPressed then
        begin
          ch:=ReadKey;
          case ch of
            27                 : Show:=No;
            ord('1')..ord('9') : WAIT:=(10-(ch-ord('0')))*DDelay;
            ord('-')           : if WAIT<9*DDelay then inc(WAIT,DDelay);
            ord('+')           : if WAIT>1*DDelay then dec(WAIT,DDelay);
            ord('o')           : Beep:=not Beep;
          end;
        end;
      end
      else if KeyStop and FastKeyPressed then begin aborted:=Yes; Break end;
    if aborted then Exit;               { message list: the next key comes, no result needed }

    DoneBattle(lobj,robj);
    pvRefreshGauges(vsLeft); pvRefreshGauges(vsRight);
    pvRefreshAmmo(vsLeft); pvRefreshAmmo(vsRight);

    if Show then
      for lr:=Left to Right do
        if pvDead[lr] then
        begin
          DrawShield(lr,Off);
          xx:=x[lr]+szx[lr] div 2;
          LoadPic(lr,ExplPic,No,No,Yes,Yes);
          szx[lr]:=img[lr]^[1]+1; szy[lr]:=img[lr]^[2]+1;
          x[lr]:=xx-szx[lr] div 2; y[lr]:=SY-szy[lr] div 2;
          SetPal;
          if useSVGA then
          begin
            convertImage(img[lr]^,img256);
            PortPutPic(x[lr],y[lr],img256,OrPut);
          end
          else PortPutPic(x[lr],y[lr],img[lr]^,OrPut);
        end;

    vcr.shld[Left]:=VcrCurShield(vsLeft);   vcr.shld[Right]:=VcrCurShield(vsRight);
    vcr.dd[Left].dam:=VcrCurDamage(vsLeft); vcr.dd[Right].dam:=VcrCurDamage(vsRight);
    vcr.dd[Left].crew:=VcrCurCrew(vsLeft);  vcr.dd[Right].crew:=VcrCurCrew(vsRight);
    vcr.dd[Left].tfn:=tf[Left];             vcr.dd[Right].tfn:=tf[Right];   { fighters or torpedoes left }
    res:=BattleResult;
    if res.leftDestroyed  then vcr.dd[Left].pic :=ExplPic else if res.leftCaptured  then vcr.dd[Left].pic :=SurrPic;
    if res.rightDestroyed then vcr.dd[Right].pic:=ExplPic else if res.rightCaptured then vcr.dd[Right].pic:=SurrPic;

    if Show and (res.leftCaptured or res.rightCaptured) then
    begin
      if res.leftCaptured then Lemmings(Left) else Lemmings(Right);
      TextAttr:=_Yellow;
      WriteXY(28,2,'SHIP HAS BEEN CAPTURED!');
    end;
    if Show then ReadKey;               { pause at the end, as the THost viewer }
    if Animate then ClearDevice;
  end;
"""
s = lit(f, """procedure TCombatInit (VCRPalette:boolean);
  begin""", pv.lstrip('\n') + """
procedure TCombatInit (VCRPalette:boolean);
  begin""", s)
save(f, s)

# ---------------------------------------------------------------- messages.pas: PHost VCRs without PVCR.EXE
f = 'vpa/messages.pas'; s = load(f)
s = lit(f, "uses	StrF,ptcgraph,Screen,Mouse,Keyboard,TCombat,DOS,ConfigIO,nugame\n",
           "uses	StrF,ptcgraph,Screen,Mouse,Keyboard,TCombat,DOS,ConfigIO,nugame,PVCRALG {4.1.71}\n", s)
s = lit(f, "      if (msgvcr<>0) and ((not pvcr) or pvcrexe) then WriteKey('View');",
           "      if msgvcr<>0 then WriteKey('View');   {4.1.71: PHost battles are shown without PVCR.EXE}", s)
s = lit(f, """      if not pvcrexe then
      begin
	m.text[6]:='';
	m.text[7]:='Copy '+PVCR_EXE+' to your PLANETS directory';
	m.text[8]:='to view PHOST-generated battles';
	m.lines:=8;
      end;
""", "", s)
s = lit(f, """    if pvcr then exit;
    DrawMessage(m);
    for lr:=Left to Right do vcr.dd[lr].race:=Race[vcr.dd[lr].race];
    NuVcrRules(n,vcr);                  {4.1.15}
    Combat(vcr,No,9,Off,Yes);
    NuCombatDefaults;""", """    DrawMessage(m);
    if pvcr then                        {4.1.71: native PHost combat, the record as it is (owner = player)}
      CombatPHost(vcr,No,9,Off,Yes,VcrFileCaps,not pvcrlast,No)
    else begin
    for lr:=Left to Right do vcr.dd[lr].race:=Race[vcr.dd[lr].race];
    NuVcrRules(n,vcr);                  {4.1.15}
    Combat(vcr,No,9,Off,Yes);
    NuCombatDefaults;
    end;""", s)
# the result of a PHost battle: only the outcome line 5 already has it with VPACC; line 4 as THost
s = lit(f, """    else begin
     GetVCR(1, vcrp);
     magic := vcrp.plnpic;""", """    else if True then                   {4.1.71: native PHost combat viewer instead of PVCR.EXE}
    begin
      UnlockReservedMemory(ReservedMemory);
      TCombatInit(Yes);
      CombatPHost(vcr,Yes,VCSpeed,VCSet and 8<>0,No,VcrFileCaps,not pvcrlast,No);
      TCombatFinish;
      LockReservedMemory;
    end
    else begin                          {4.1.71: the old way with PVCR.EXE, no longer used}
     GetVCR(1, vcrp);
     magic := vcrp.plnpic;""", s)
s = lit(f, """    pvcr:=(word(vcr.K0+vcr.int0)=48879);
    if pvcr then
    begin""", """    pvcr:=(word(vcr.K0+vcr.int0)=48879);
    VcrFileCaps:=0;                     {4.1.71: PCC2 rule - the first record holds the capabilities}
    if pvcr and (word(vcr.plnpic) and $8000<>0) then VcrFileCaps:=word(vcr.plnpic) and $7FFF;
    if pvcr then
    begin""", s)
s = lit(f, "	ord('v'): if (msgn[msgt]>0) and (msgvcr<>0) and ((not pvcr) or pvcrexe) then",
           "	ord('v'): if (msgn[msgt]>0) and (msgvcr<>0) then   {4.1.71: PHost too}", s)
save(f, s)

# ---------------------------------------------------------------- vcs.pas: F5 simulator, statistics, forecast
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "procedure StartCombat (RND:byte; Show:boolean);\n",
"""{ 4.1.71: PHost games (not planets.nu) fight with the native PHost combat.
  PvSeed <> 0: the PHost random seed of the next fight (statistics), else
  the seed is the number 1..119 of the fight }
const   PvSeed  : word = 0;
function PvcrOn : boolean;
  begin
    PvcrOn:=PHOST and not Addon.NU;
  end;
function PvcrCaps : word;              { capabilities: those of the VCR file, else by host version }
  begin
    if VcrFileCaps<>0 then PvcrCaps:=VcrFileCaps
    else if PHOSTver>='4' then PvcrCaps:=7      { death ray, experience, beam behaviour 4.0k (as PCC2) }
    else PvcrCaps:=0;
  end;
procedure PvcrFight (Show:boolean);
  begin
    if PvSeed<>0 then d.K0:=int(PvSeed);
    if Show then CombatPHost(d,Show,VCSpeed,VCSet and 8<>0,No,PvcrCaps,PHOSTver>='3',Yes)
            else CombatPHost(d,No,0,No,No,PvcrCaps,PHOSTver>='3',Yes);
  end;

procedure StartCombat (RND:byte; Show:boolean);
""", s)
s = lit(f, """    if Addon.NU and NuInfo then NuRules(pln);
    Combat(d,Show,VCSpeed,VCSet and 8<>0,No);
    NuCombatDefaults;""", """    if Addon.NU and NuInfo then NuRules(pln);
    if PvcrOn then PvcrFight(Show) else {4.1.71}
    Combat(d,Show,VCSpeed,VCSet and 8<>0,No);
    NuCombatDefaults;""", s)
s = lit(f, """      if Addon.NU and NuInfo then NuRules(pln);
      Combat(d,No,0,No,No);""", """      if Addon.NU and NuInfo then NuRules(pln);
      if PvcrOn then                    {4.1.71: PHost: the fights spread over the PHost seeds}
      begin
        PvSeed:=1+((i-1)*long(65534)) div SimFN;
        PvcrFight(No);
        PvSeed:=0;
      end else
      Combat(d,No,0,No,No);""", s)
s = lit(f, """      alw_rnd:=Random(1000);
      StartCombat(((rnd0+step*(k+1)-1) mod 119 + 119) mod 119 + 1,No);""",
"""      alw_rnd:=Random(1000);
      if PvcrOn then PvSeed:=1+Random(65535);   {4.1.71: PHost: any of its 65535 seeds}
      StartCombat(((rnd0+step*(k+1)-1) mod 119 + 119) mod 119 + 1,No);
      PvSeed:=0;""", s)
# the player whose PHost options apply (per player arrays of pconfig.src)
s = lit(f, "      v[lr].owner:=IIF(Race[owner] in [1,2,3,5],Race[owner],IIF(Addon.NU and (Race[owner]=4),4,3));   {4.1.15: Fascist beams}\n",
           "      v[lr].owner:=IIF(Race[owner] in [1,2,3,5],Race[owner],IIF(Addon.NU and (Race[owner]=4),4,3));   {4.1.15: Fascist beams}\n"
           "      PvcrSimPlayer[lr]:=owner;         {4.1.71}\n", s)
s = lit(f, "\tv[lr].owner:=IIF(Race[owner] in [1,2,3,5],Race[owner],IIF(Addon.NU and (Race[owner]=4),4,3));\n",
           "\tv[lr].owner:=IIF(Race[owner] in [1,2,3,5],Race[owner],IIF(Addon.NU and (Race[owner]=4),4,3));\n"
           "\tPvcrSimPlayer[lr]:=owner;           {4.1.71}\n", s)
s = lit(f, "      owner:=IIF(Race[p^.owner] in [1,2,3,5],Race[p^.owner],IIF(Addon.NU and (Race[p^.owner]=4),4,3));   {4.1.15}\n",
           "      owner:=IIF(Race[p^.owner] in [1,2,3,5],Race[p^.owner],IIF(Addon.NU and (Race[p^.owner]=4),4,3));   {4.1.15}\n"
           "      PvcrSimPlayer[Right]:=p^.owner;   {4.1.71}\n", s)
s = lit(f, "\towner:=IIF(Race[p^.owner] in [1,2,3,5],Race[p^.owner],IIF(Addon.NU and (Race[p^.owner]=4),4,3));\n",
           "\towner:=IIF(Race[p^.owner] in [1,2,3,5],Race[p^.owner],IIF(Addon.NU and (Race[p^.owner]=4),4,3));\n"
           "\tPvcrSimPlayer[Right]:=p^.owner;     {4.1.71}\n", s)
save(f, s)
f = 'vpa/vcs.pas'; s = load(f)
s = lit(f, "uses TPCompat,	VPAData,ptcgraph,Screen,Mouse,Keyboard,StrF,AuxF,TCombat,NuGame;",
           "uses TPCompat,	VPAData,ptcgraph,Screen,Mouse,Keyboard,StrF,AuxF,TCombat,NuGame,PVCRALG; {4.1.71: PVCRALG}", s)
save(f, s)

# ---------------------------------------------------------------- tcombat.pas: AnalysePic word underflow
# (found with the PHost viewer: a picture whose outline touches row 0 let "dec(y)" wrap to 65535
#  and read far outside buf^ - a crash under Win64; only graphics, results do not change)
f = 'vpa/tcombat.pas'; s = load(f)
s = lit(f, """procedure AnalysePic (lr:LRtype; pic:byte);
  var   x,y     : word;""", """procedure AnalysePic (lr:LRtype; pic:byte);
  var   x,y     : longint;  {4.1.71: was word - y below 0 wrapped to 65535 (access violation)}""", s)
save(f, s)
