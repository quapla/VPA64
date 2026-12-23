{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}Unit	Details;	(* VPA Detailed Explanation *)

Interface

procedure DetailedInfo;

Implementation

uses TPCompat,	AuxF,StrF,Mouse,Keyboard,Screen,ptcgraph,VPAData,UtilExt;   {4.1.73: A3 UtilExt}

var	number	: int;

procedure ExplainPlanet;
  var	p	: pptr;
	ep	: EPln;
	newpln	: byte;
	s,s1	: string[40];
	iswas	: string[3];
	i,k,t0	: int;
  begin
    OutTextXY(0,20,'Planet '+NStr(number)+' - '+PlanName^[number]);
    with TTurn^.data^ do
    begin
      p:=planet[number];
      ep:=eplan[number];
      newpln:=newplan[number];
    end;
    SetColor(LightGray);
    if (p=nil) and (ep.activity=0) then
    begin
      OutTextXY(0,40,'We know absolutely nothing about this planet');
      Exit;
    end;
    if p=nil then
    begin
      if ep.owner<>0 then
      begin
	if ep.when=turn then iswas:='is' else iswas:='was';
	s:=RaceFull[ep.owner]; RTrim(s);
	if ep.when=turn then s1:='now'
			else s1:=NStr(turn-ep.when)+Proper(turn-ep.when,' turn')+' ago';
	OutTextXY(0,40,'All we know about this planet is that it '+iswas);
	OutTextXY(0,48,'owned by '+s+' '+s1);
	k:=ep.activity and 7;
	if k>0 then
	begin
	  if k>5 then k:=0;
	  OutTextXY(0,56,'and there '+iswas+' '+Industry[k]+' industrial activity there');
	end;
      end;
    end
    else with p^ do
    begin
      i:=Max(when,ep.when);
      k:=when0;
      if (ep.when<>0) and (ep.when<when0) then k:=ep.when;
      if i=turn then
        begin
          OutTextXY(0,40,'Our information about this planet had been gathered ');
          s:='now'
      end else s:=NStr(turn-i);
      s:='('+s;
      if t0<>i then s:=s+' - '+NStr(turn-t0)+' trn ago'
      else if t0<>turn then s:=s+Proper(turn-t0,' turn')+' ago';
      s:=s+')';
      OutTextXY(MX0,88,s);
    end;
  end;

procedure ExplainShip;          {4.1.73: A3 - experience (PHost 4); estimate as in PCC2ng getNumTurnsUntil}
  var   h       : sptr;
        lv,g,k  : int;
        n       : int;
        yy      : int;
        p       : longint;
        t       : string;
  procedure L (c:byte; const tx:string);
    begin
      SetColor(c); OutTextXY(0,yy,tx); inc(yy,10);
    end;
  begin
    yy:=20;
    h:=TTurn^.data^.ship[number];
    t:='';
    if (h<>nil) and (h^.name[1]<>#$FF) then begin t:=h^.name; Trim(t); t:=' - '+t end;
    L(White,'Ship '+NStr0(number)+t);
    inc(yy,10);
    if NumExperienceLevels<=0 then
    begin
      L(LightGray,'Experience levels are not used in this game');
      L(LightGray,'(NumExperienceLevels = 0 in PCONFIG.SRC).');
      Exit;
    end;
    lv:=ShipExpLevelX(number);
    p:=ShipExpPoints(number);
    if (lv<0) and (p<0) then
    begin
      L(LightGray,'The experience of this ship is not known.');
      L(LightGray,'PHost reports it in UTIL.DAT for own and allied ships.');
      Exit;
    end;
    L(LightGray,'Experience level: '+NStr0(lv)+' ('+ExpLevelName(lv)+')');
    if p>=0 then L(LightGray,'Experience points: '+NStr0(p))
            else L(LightGray,'Experience points: not reported');
    if ShipExpGrowthId=number then g:=ShipExpGrowth else g:=EPShipAging;
    L(LightGray,'Expected gain: about '+NStr0(g)+' points per turn');
    L(DarkGray,'(aging, movement, training, alchemy, building; no combat)');
    inc(yy,10);
    L(White,'Level  Name                 From points  Reached');
    for k:=0 to Min(NumExperienceLevels,MaxExpLevels) do
    begin
      t:=NStr0(k); RPad(t,7);
      t:=t+ExpLevelName(k);
      RPad(t,28);
      if k=0 then t:=t+'          0'
      else begin
        t:=t+NStr0Pad(ExpLevelPts[k],11);
      end;
      if k<=lv then t:=t+'  yes'
      else if p>=0 then
      begin
        n:=ExpTurnsUntil(ExpLevelPts[k],p,g);
        if n>0 then t:=t+'  in ~'+NStr0(n)+Proper(n,' turn');
      end;
      L(IIF(k=lv,Yellow,LightGray),t);
    end;
    inc(yy,10);
    L(DarkGray,'ExperienceLimit: '+NStr0(ExperienceLimit)+' points');
  end;

procedure ExplainMines;
  begin
  end;

procedure ExplainIons;
  begin
  end;

procedure ExplainWormhole;      {4.1.73: A3 - PHost stability bands as in PDK worm.c}
  var   w,ww    : wptr;
        yy,k    : int;
        d       : long;
        dx,dy   : long;
        t       : string;
  procedure L (c:byte; const tx:string);
    begin
      SetColor(c); OutTextXY(0,yy,tx); inc(yy,10);
    end;
  begin
    yy:=20;
    if (number<0) or (number>199) then Exit;
    w:=TTurn^.data^.worm[number];
    L(White,'Wormhole '+NStr0(number));
    inc(yy,10);
    if w=nil then begin L(LightGray,'We know nothing about this wormhole.'); Exit end;
    with w^ do
    begin
      if when=turn then t:='this turn' else t:=NStr(turn-when)+Proper(turn-when,' turn')+' ago';
      L(LightGray,'Seen '+t+' at ('+NStr0(x)+','+NStr0(y)+')');
      L(LightGray,'Mass: '+NStr0(mass)+' kt, radius '+NStr0(Round(Exp(Ln(Max(mass,1))*WormPower/100)/2))+' ly');
      if (stable>=1) and (stable<=6) then
        L(LightGray,'Stability: '+Stability[stable]+' '+Stability2[stable]+' instability')
      else L(LightGray,'Stability: unknown');
      inc(yy,6);
      L(DarkGray,'PHost stability bands (instability):');
      for k:=1 to 6 do
        if k=6 then L(IIF(k=stable,Yellow,DarkGray),'  Completely unstable '+Stability2[k])
        else L(IIF(k=stable,Yellow,DarkGray),'  '+Stability[k]+' '+Stability2[k]);
      inc(yy,6);
      if (when=today) and (turn=today) and (WormBidir[number]>=0) then
        L(LightGray,StrIf(WormBidir[number]=1,'Bidirectional: ships can travel both ways',
                                             'One-way wormhole (not bidirectional)'));
      if (when=today) and (turn=today) and (WormUfo[number]>0) then
        L(LightGray,'Shown by the host as Ufo #'+NStr0(WormUfo[number]));
      k:=number xor 1;
      ww:=TTurn^.data^.worm[k];
      if ww=nil then L(LightGray,'Other end: wormhole '+NStr0(k)+' (not seen)')
      else begin
        dx:=Abs(long(x)-ww^.x); dy:=Abs(long(y)-ww^.y);
        if MapWrap then
        begin
          if dx>MapSize div 2 then dx:=MapSize-dx;
          if dy>MapSize div 2 then dy:=MapSize-dy;
        end;
        d:=Round(Sqrt(dx*dx+dy*dy));
        L(LightGray,'Other end: wormhole '+NStr0(k)+' at ('+NStr0(ww^.x)+','+NStr0(ww^.y)+'), '+NStr0(d)+' ly away');
        if PHOST and (WrmTravelDistDivisor>0) then
          L(LightGray,'Travel equals '+NStr0(Round(d/WrmTravelDistDivisor))+' ly at warp '+NStr0(WrmTravelWarpSpeed));
      end;
      if PHOST then
        L(LightGray,StrIf(WrmTravelCloaked,'Cloaked ships stay cloaked in the wormhole',
                                          'Cloaked ships decloak in the wormhole'));
    end;
  end;

procedure DetailedInfo;
  var	mx,my	: int;
  begin
    if (lock=0) or (ltype=LockA) then Exit;
    MouseOff;
    MouseDisabled:=True;
    mx:=MouseX; my:=MouseY;
    Clear(0,0,479,479);
    SetColor(White);
    OutTextXY(0,0,'DETAILED EXPLANATION');
    Line(0,10,20*8-1,10);
    number:=lock and LockLo;
    case ltype of
      LockP	: ExplainPlanet;
      LockS	: ExplainShip;
      LockM	: ExplainMines;
      LockI	: ExplainIons;
      LockW	: ExplainWormhole;
    end;
    ReadKey;
    MoveMouseTo(mx,my);
    MouseDisabled:=False;
    MouseOn;
    ch:=2;	{ redraw map }
  end;

End.
