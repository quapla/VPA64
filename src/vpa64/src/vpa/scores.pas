{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}Unit	Scores;

Interface

uses TPCompat,	VPAData,AuxF;

type	Score2          =       array [1..11,1..2] of int;
	Scor	= record
		    sc	: ScoreList;
		    sl	: Score2;
		    pbp	: PBPList;
		  end;

procedure ArrangeScores (var sc:Scor);
procedure ReArrangeScores (var sc,sc0:Scor);
procedure WriteScores;
procedure NuDiplomacy;         {4.1.21}
procedure NuTable;             {4.1.22}
procedure NuAdvList (r0:int);  {4.1.23}
procedure ScoreScreens (k:word);   {4.1.39: F10 / Alt-D and from one to the other}

Implementation

uses	UtilExt, {4.1.73: A3}
	ptcgraph,StrF,Screen,Mouse,Keyboard,NuGame,Messages,PHDiplo {4.1.73},VPA2 {4.1.80: NuWebColor};   {4.1.20; 4.1.42 Messages: the outbox}

var	ScoreJump	: word;     {4.1.39: the screen to go to after this one}
	ScoreOpenNu	: boolean;  {4.1.66: F10 opens the NU table straight away}
	NuChatJump	: int;      {4.1.66: Alt-D opens the mail page of this race}

const	RaceColor	: array [1..11] of byte =
			(White,Yellow,LightGreen,Brown,Cyan,LightMagenta,
			 LightGray,LightRed,Magenta,LightBlue,LightCyan);

{4.1.36: the countdown the message reader found for this turn (VPA64WIN<n>.INI)}
procedure NuWinLoad;
  var t : text;
      l : string;
      tu,n,mi,code : int;
  begin
    NuVicTurns:=0; NuVicMine:=False;
    tu:=-1; n:=0; mi:=0;
    if IOResult<>0 then ;
    Assign(t,addir+'VPA64WIN'+NStr(player)+'.INI');
    {$I-} Reset(t); {$I+}
    if IOResult<>0 then Exit;
    while not Eof(t) do
    begin
      ReadLn(t,l);
      if Copy(l,1,5)='Turn=' then Val(Copy(l,6,9),tu,code)
      else if Copy(l,1,6)='Turns=' then Val(Copy(l,7,9),n,code)
      else if Copy(l,1,5)='Mine=' then Val(Copy(l,6,9),mi,code);
    end;
    Close(t);
    if tu<>TTurn^.turn then Exit;
    NuVicTurns:=n; NuVicMine:=mi=1;
  end;

function CalcScore (sc:Score4) : int;
  const kF      = 1;
	kP      = 10;
	kC      = 10;
	kB      = 120;
  begin
    CalcScore:=sc[1]*kP+sc[2]*kC+sc[3]*kF+sc[4]*kB;
  end;

procedure ArrangeScores (var sc:Scor);
  var   i,j,k,p	: int;
	s       : Score4;
  begin
    with sc do
    begin
      for i:=1 to 11 do
      begin
	sl[i,1]:=i;
	sl[i,2]:=CalcScore(sc[i]);
      end;
      for i:=1 to 10 do
	for j:=i+1 to 11 do
	  if sl[j,2]>sl[i,2] then
	  begin
	    s:=sc[i]; sc[i]:=sc[j]; sc[j]:=s;
	    p:=pbp[i]; pbp[i]:=pbp[j]; pbp[j]:=p;
	    k:=sl[i,1]; sl[i,1]:=sl[j,1]; sl[j,1]:=k;
	    k:=sl[i,2]; sl[i,2]:=sl[j,2]; sl[j,2]:=k;
	  end;
    end;
  end;

procedure ReArrangeScores (var sc,sc0:Scor);
  var	sc1	: Scor;
	i,j	: byte;
  begin
    for i:=1 to 11 do
    begin
      j:=1;
      while sc0.sl[j,1]<>sc.sl[i,1] do inc(j);
      sc1.sc[i]:=sc0.sc[j];
      sc1.pbp[i]:=sc0.pbp[j];
      sc1.sl[i]:=sc0.sl[j];
    end;
    sc0:=sc1;
  end;

procedure DrawHistory;
  const	XSize	= 550;
	YSize	= 200;
	X0	= 54;
	Y0	= 465;
	Yn	= 10;
  var	t	: tptr;
	i,k,sc	: int;
	m1,m2	: int;
	t0	: int;
	dx,dy	: int;
	r	: array [1..11] of boolean;
  begin
    if (TRoot=nil) or (TRoot=TEnd) then Exit;
    SetColor(DarkGray);
    Rectangle(X0-1,Y0+1,X0+XSize,Y0-YSize);
    FillChar(r,11,No);
    t:=TRoot; m1:=20000; m2:=0;
    t0:=t^.turn;
    while t<>nil do
    begin
      for i:=1 to 11 do
      begin
	k:=CalcScore(t^.score[i]);
	if k>0 then
	begin
	  r[i]:=Yes;
	  m1:=Min(m1,k);
	  m2:=Max(m2,k);
	end;
      end;
      t:=t^.next;
    end;
    dx:=Max(XSize div (today-t0),1);	{ pixels per turn }
    dy:=(m2-m1) div YSize+1;    	{ points per pixel }
    for i:=1 to 11 do
      if r[i] then
      begin
	SetColor(RaceColor[i]);
	MoveTo(X0+(TRoot^.turn-t0)*dx,Y0-(CalcScore(TRoot^.score[i])-m1) div dy);
	t:=TRoot^.next;
	while t<>nil do
	begin
	  sc:=CalcScore(t^.score[i]);
	  if sc>0 then LineTo(X0+(t^.turn-t0)*dx,Y0-(sc-m1) div dy)
		  else MoveTo(X0+(t^.turn-t0)*dx,Y0-(sc-m1) div dy);
	  t:=t^.next;
	end;
      end;
    SetTextJustify(CenterText,TopText);
    SetColor(White);
    OutTextXY(X0+XSize div 2,Y0-YSize+16,'POWER GRAPH');
    SetColor(DarkGray);
    t:=TRoot; i:=0;
    while t<>nil do
    begin
      k:=X0+(t^.turn-t0)*dx;
      MoveTo(k,Y0+1);
      if k-i<32 then LineRel(0,2)
      else begin
	LineRel(0,3);
	OutTextXY(k,Y0+7,NStr(t^.turn));
	i:=k;
      end;
      t:=t^.next;
    end;
    SetTextJustify(RightText,CenterText);

    dx:=Max((((m2-m1) div Yn) div 5)*5,10);
    i:=(m1 div 5)*5;
    while i<m1+YSize*dy do
    begin
      k:=Y0-(i-m1) div dy;
      MoveTo(X0-1,k); LineRel(-3,0);
      OutTextXY(X0-5,k,NStr(i));
      inc(i,dx);
    end;
    SetTextJustify(LeftText,TopText);
    OutTextXY(0,Y0+7,'turn:');
  end;

procedure WriteScores;
  const	CX1	= 21*8+4;
	CX2	= 57*8+4;
	CX3	= 70*8+4;
  var	sc,sc0	: Scor;
	i,lnr	: byte;
	s	: string[80];   {4.1.20: was 20}
	s1,s2,s3,s4,s5,s6	: string[6];
	t,t0	: tptr;
	chh	: word;
	n1,n2,n3,n4	: int;
	n01,n02,n03,n04	: int;
	mx,my	: int;
	RName	: array [1..11,1..20] of char;
	f	: file;
        show    : boolean;
  procedure Clr;
    var	yy	: int;
    begin
      yy:=40+i*16+24+7;
      Clear(1,56-4,CX1-1,yy);
      Clear(CX1+1,56-4,CX2-1,yy);
      Clear(CX2+1,56-4,IIF(PHOST,638,CX3-1),yy);
      if not PHOST then Clear(CX3+1,56-4,638,yy);
    end;
  procedure DrawFirst;
    begin
      ClearDevice;
      SetLineStyle(SolidLn,0,NormWidth);
      SetColor(White);
      OutTextXY(640-22*8,0,'G A M E   S C O R E S');
      Line(640-22*8,9,639,9);
      if not PHOST then s:='P.B.P.'
      else if TTurn^.IsPBP then s:='PAL' else s:='';     {4.1.73: A3 - PHost build points (UTIL.DAT 48)}
      if PHOST and (not Addon.NU) and UtilXHaveScores and (TTurn^.turn=today) then
      begin
        SetColor(LightGray); OutTextXY(34*8,0,'U - PHost scores');
        SetColor(Yellow);    OutTextXY(34*8,0,'U');
      end;
      SetColor(LightGray);
      OutTextXY(0+4,32,'         Race name    Planets  Bases   Warships  Freight.  Score        '+s);
      Line(0,24,639,24);
      Line(0,47,639,47);
      Line(0,24,0,63);
      Line(CX1,24,CX1,55);
      Line(CX2,24,CX2,55);
      if not PHOST then Line(CX3,24,CX3,55);
      Line(639,24,639,55);
      if Addon.NU and NuInfo then               {4.1.20: Fight or Fail, win condition}
      begin
        SetColor(LightGray); OutTextXY(34*8,0,'N - planets.nu table');   {4.1.24}
        SetColor(Yellow);    OutTextXY(34*8,0,'N');
        n1:=NuFofInfo(TTurn^.turn,TTurn^.score[player,1],s);
        if n1>0 then
        begin
          case n1 of
            1 : SetColor(LightGreen);
            2 : SetColor(Yellow);
            3 : SetColor(LightRed);
          end;
          OutTextXY(4,13,s);
        end;
        NuWinLoad;
        s:=NuWinInfo(TTurn^.score[player,1]);
        SetColor(NuWinColor);                  {4.1.36: green - we hold, red - an enemy holds}
        OutTextXY(636-Length(s)*8,13,s);
      end;
      DrawHistory;
    end;
  begin
    MouseOff;
    MouseDisabled:=True;
    mx:=MouseX; my:=MouseY;
    OpenData(f,'RACE.NM',Yes);
    Seek(f,11*30);
    BlockRead(f,RName,11*20);
    CloseData(f);
    DrawFirst;
    helpscr:=7;
    t:=TTurn;
    t0:=t^.prev;
    chh:=27;
    repeat
      s:=NStr(t^.turn);
      Clear(5*8,0,5*8+24*8-1,7);
      SetColor(White);
      OutTextXY(0,0,'Turn '+s);
      if t0<>nil then
      begin
        SetColor(DarkGray);
        OutTextXY(5*8+byte(s[0])*8+8,0,'(compared to '+NStr(t0^.turn)+')');
      end;
      sc.sc:=t^.score;
      FillChar(sc.pbp,SizeOf(PBPList),$FF);
      if t^.IsPBP then sc.pbp:=t^.PBP;
      ArrangeScores(sc);
      FillChar(sc0,SizeOf(sc0),0);      {4.1.80: the first turn has none before it}
      if t0<>nil then
      begin
        sc0.sc:=t0^.score;
        FillChar(sc0.pbp,SizeOf(PBPList),$FF);
        if t0^.IsPBP then sc0.pbp:=t0^.PBP;
        ArrangeScores(sc0);
        RearrangeScores(sc,sc0);
      end;
      n1:=0; n2:=0; n3:=0; n4:=0;
      n01:=0; n02:=0; n03:=0; n04:=0;
      i:=1;
      lnr:=1;
      while (i<=11) {and ((sc.sl[i,2]<>0) or (sc0.sl[i,2]<>0))} do
      begin
        show:=((sc.sl[i,2]<>0) or (sc0.sl[i,2]<>0));
	with sc do
	begin
	  inc(n1,sc[i,1]);
	  inc(n2,sc[i,4]);
	  inc(n3,sc[i,2]);
	  inc(n4,sc[i,3]);
	  s:=RName[sl[i,1]]; Trim(s); LPad(s,20);
	  s1:=NStrMax(sc[i,1],3,'+');
	  s2:=NStrMax(sc[i,4],3,'+');
	  s3:=NStrMax(sc[i,2],3,'+');
	  s4:=NStrMax(sc[i,3],3,'+');
	  s5:=NStrMax(sl[i,2],5,'+');
	  if pbp[i]<>-1 then s6:=NStrMax(pbp[i],3,'+') else s6:='';
	  SetColor(RaceColor[sl[i,1]]);
          if show then begin
	    OutTextXY(0+4,40+lnr*16,s+'  '+s1+'     '+s2+'      '+s3+'      '+s4+'       '+s5+'        '+s6);
	    {12345678901234567890  PPP(+19)BBB(+11) CCC(+19) FFF(+19)  SSSSS(+111) PBP(-12)}
	    if sl[i,1]=player then Rectangle(2,36+lnr*16,637,51+lnr*16);
          end;
	end;
	if t0<>nil then
	begin
	  inc(n01,sc0.sc[i,1]);
	  inc(n02,sc0.sc[i,4]);
	  inc(n03,sc0.sc[i,2]);
	  inc(n04,sc0.sc[i,3]);
	  s1:=NStrDiff(sc.sc[i,1]-sc0.sc[i,1],2);
	  s2:=NStrDiff(sc.sc[i,4]-sc0.sc[i,4],2);
	  s3:=NStrDiff(sc.sc[i,2]-sc0.sc[i,2],2);
	  s4:=NStrDiff(sc.sc[i,3]-sc0.sc[i,3],2);
	  s5:=NStrDiff(sc.sl[i,2]-sc0.sl[i,2],3);
	  if (sc.pbp[i]<>-1) and (sc0.pbp[i]<>-1) then s6:=NStrDiff(sc.pbp[i]-sc0.pbp[i],2) else s6:='';
	  SetColor(DarkGray);
          if show then
	    OutTextXY(20*8+4,40+lnr*16,'     '+s1+'   '+s2+'    '+s3+'    '+s4+'       '+s5+'     '+s6);
	    {  PPP(+19)BBB(+11) CCC(+19) FFF(+19)  SSSSS(+111)  PB(-12)}
	end;
	inc(i);
        if show then inc(lnr);
      end;
      i:=11;
      dec(lnr);
      SetColor(LightGray);
      Line(0,56-4,0,56+lnr*16);
      Line(CX1,56-4,CX1,56+lnr*16);
      Line(CX2,56-4,CX2,56+lnr*16);
      if not PHOST then Line(CX3,56-4,CX3,56+lnr*16);
      Line(639,56-4,639,56+lnr*16);
      Line(0,56+lnr*16,639,56+lnr*16);
      Clear(0,56+lnr*16+1,639,40+11*16+24+7);
      s1:=NStrMax(n1,3,'+');
      s2:=NStrMax(n2,3,'+');
      s3:=NStrMax(n3,3,'+');
      s4:=NStrMax(n4,3,'+');
      s5:=NStrMax(n3+n4,3,'+');
      OutTextXY(14*8+4,40+lnr*16+24,'Total:  '+s1+'     '+s2+'      '+s3+'      '+s4+'       Total ships: '+s5);
      {Total:  PPP(+19)BBB(+11) CCC(+19) FFF(+19)  Total ships: AAA(+12)}
      if t0<>nil then
      begin
	s1:=NStrDiff(n1-n01,2);
	s2:=NStrDiff(n2-n02,2);
	s3:=NStrDiff(n3-n03,2);
	s4:=NStrDiff(n4-n04,2);
	s5:=NStrDiff(n3+n4-n03-n04,2);
	SetColor(DarkGray);
	OutTextXY(14*8+4,40+lnr*16+24,'           '+s1+'   '+s2+'    '+s3+'    '+s4+'                  '+s5);
	{Total:  PPP(+19)BBB(+11) CCC(+19) FFF(+19)  Total ships: AAA(+12)}
      end;
      if ScoreOpenNu then begin ScoreOpenNu:=No; chh:=ord('n') end   {4.1.66: back from Alt-D}
      else chh:=ReadKey;
      case chh of
	ord('n'),ord('N')       {4.1.22}
		: if Addon.NU and NuInfo then
		  begin
		    NuTable;
		    if ScoreJump<>0 then chh:=27 else DrawFirst;      {4.1.66: Enter - to Alt-D}
		  end;
	$2000	: if Addon.NU and NuInfo then begin ScoreJump:=$2000; chh:=27 end;   {4.1.39: Alt-D}
	ord('-'),ord('_')
		: if KbdFlags and KbdShft=0 then
		  begin
		    if t^.prev<>nil then
		    begin
		      t:=t^.prev;
		      if t0=t then t0:=t0^.prev;
		      Clr;
		    end;
		  end
		  else if (t0<>nil) and (t0^.prev<>nil) then
			 begin t0:=t0^.prev; Clr end;
	ord('+'),ord('=')
		: if KbdFlags and KbdShft=0 then
		  begin
		    if t^.next<>nil then
		    begin
		      if t0=t^.prev then t0:=t;
		      t:=t^.next;
		      Clr;
		    end;
		  end
		  else if (t0<>nil) and (t0^.next<>nil) and (t0^.next<>t) then
			 begin t0:=t0^.next; Clr end;
	$8E00	: if t<>TRoot then begin t:=TRoot; t0:=nil; Clr end;
	$9000	: if t<>TEnd then begin if t0=t^.prev then t0:=TEnd^.prev;
					t:=TEnd; Clr			end;
	$3B00	: begin
		    ClearDevice;
		    Help;
		    DrawFirst;
		  end;
	ord('u'),ord('U')                       {4.1.73: A3 - PHost score tables (UTIL.DAT 38/43/48/51)}
		: if PHOST and not Addon.NU then
		  begin
		    UtilXScorePage;
		    DrawFirst;
		    Clr;
		  end;
      end;
    until chh=27;
    helpscr:=0;
    DrawRightScreen;
    MoveMouseTo(mx,my);
    MouseDisabled:=False;
    MouseOn;
    ResetMouse;
    if lock<>0 then begin force:=lock; ForceKey:=13 end;
    ch:=2;		{ redraw map }
  end;

{ 4.1.39: F10 and Alt-D; from one straight to the other }
procedure ScoreScreens (k:word);
  begin
    repeat
      ScoreJump:=0;
      if k=$2000 then NuDiplomacy
      else begin
        ScoreOpenNu:=(k=ord('N'));          {4.1.66: N/F10 in Alt-D - back to the NU table}
        WriteScores;
      end;
      k:=ScoreJump;
    until k=0;
  end;

{ 4.1.23: the advantages a race can have (VPA64NU.INI: [RACEADV], [ADVINFO],
  [ADVANTAGES]). For the own race the active ones are marked; of the other
  players only the advantages that are part of the race are certain. }
procedure NuAdvList (r0:int);
  const MaxA = 300;
        PerPage = 24;
  var   RName  : array [1..11,1..20] of char;
        f      : file;
        name   : array [1..MaxA] of string[40];
        val_   : array [1..MaxA] of int;
        flag   : array [1..MaxA] of byte;       { bit 0 active for us, bit 1 part of the race }
        desc   : array [1..MaxA] of AnsiString;
        list   : array [1..MaxA] of int;
        n,cur,top,r,i : int;
        k      : word;

  procedure LoadAll;
    var t   : text;
        l,sec,a : AnsiString;
        p,id,code,i : int;
        fm  : byte;
    begin
      for i:=1 to MaxA do begin name[i]:=''; val_[i]:=0; flag[i]:=0; desc[i]:='' end;
      if IOResult<>0 then ;
      fm:=FileMode; FileMode:=0;
      Assign(t,NuIniName); {$I-} Reset(t); {$I+}
      FileMode:=fm;
      if IOResult<>0 then Exit;
      sec:='';
      while not Eof(t) do
      begin
        {$I-} ReadLn(t,l); {$I+}
        if IOResult<>0 then Break;
        if (l<>'') and (l[1]='[') then begin sec:=UpCase(Copy(l,2,Pos(']',l)-2)); Continue end;
        if (l='') or (l[1]=';') then Continue;
        if (sec<>'ADVANTAGES') and (sec<>'ADVINFO') then Continue;
        p:=Pos('=',l);
        if p=0 then Continue;
        a:=Copy(l,1,p-1);
        while (a<>'') and (a[Length(a)]=' ') do Delete(a,Length(a),1);
        Val(a,id,code);
        if (code<>0) or (id<1) or (id>MaxA) then Continue;
        Delete(l,1,p);
        while (l<>'') and (l[1]=' ') do Delete(l,1,1);
        if sec='ADVANTAGES' then
        begin                                   { Yes / No ; name }
          if UpCase(Copy(l,1,1))='Y' then flag[id]:=flag[id] or 1;
          p:=Pos(';',l);
          if p>0 then
          begin
            Delete(l,1,p);
            while (l<>'') and (l[1]=' ') do Delete(l,1,1);
            name[id]:=Copy(l,1,40);
          end;
        end
        else begin                              { points|B or -|description }
          p:=Pos('|',l);
          Val(Copy(l,1,p-1),val_[id],code);
          Delete(l,1,p);
          if Copy(l,1,1)='B' then flag[id]:=flag[id] or 2;
          p:=Pos('|',l);
          Delete(l,1,p);
          desc[id]:=l;
        end;
      end;
      Close(t);
    end;

  procedure LoadRace;
    var t   : text;
        l,sec : AnsiString;
        p,id,code,pass,i : int;
        fm  : byte;
        tmp : array [1..MaxA] of int;
        m   : int;
    begin
      n:=0; m:=0;
      if IOResult<>0 then ;
      fm:=FileMode; FileMode:=0;
      Assign(t,NuIniName); {$I-} Reset(t); {$I+}
      FileMode:=fm;
      if IOResult<>0 then Exit;
      sec:='';
      while not Eof(t) do
      begin
        {$I-} ReadLn(t,l); {$I+}
        if IOResult<>0 then Break;
        if (l<>'') and (l[1]='[') then begin sec:=UpCase(Copy(l,2,Pos(']',l)-2)); Continue end;
        if (sec<>'RACEADV') or (l='') or (l[1]=';') then Continue;
        p:=Pos('=',l);
        Val(Copy(l,1,p-2),id,code);
        if (code<>0) or (id<>NuR(r)) then Continue;       {4.1.85}
        Delete(l,1,p);
        l:=l+',';
        while l<>'' do
        begin
          p:=Pos(',',l);
          while (l<>'') and (l[1]=' ') do begin Delete(l,1,1); dec(p) end;
          Val(Copy(l,1,p-1),id,code);
          if (code=0) and (id>=1) and (id<=MaxA) and (m<MaxA) then begin inc(m); tmp[m]:=id end;
          Delete(l,1,p);
        end;
      end;
      Close(t);
      { active ones first, then those that belong to the race, then the rest }
      for pass:=1 to 3 do
        for i:=1 to m do
        begin
          id:=tmp[i];
          if ((pass=1) and (r=player) and (flag[id] and 1<>0)) or
             ((pass=2) and not ((r=player) and (flag[id] and 1<>0)) and (flag[id] and 2<>0)) or
             ((pass=3) and not ((r=player) and (flag[id] and 1<>0)) and (flag[id] and 2=0)) then
          begin inc(n); list[n]:=id end;
        end;
    end;

  procedure Draw;
    var y,j,id,sum,p,e,b,ln : int;
        s : string[80];
        d : AnsiString;
    begin
      ClearDevice;
      SetLineStyle(SolidLn,0,NormWidth);
      s:=RName[r]; Trim(s);
      SetColor(RaceColor[r]);
      OutTextXY(0,0,s);
      SetColor(White);
      OutTextXY(640-20*8,0,'A D V A N T A G E S');
      Line(640-20*8,9,639,9);
      sum:=0;
      for j:=1 to n do if flag[list[j]] and 1<>0 then inc(sum,val_[list[j]]);
      SetColor(LightGray);
      if r=player then OutTextXY(0,14,'Your race. Active advantages: '+NStr0(sum)+' points.   * = active   B = part of the race')
      else OutTextXY(0,14,'B = part of the race. Which of the others this player has is not in the turn data.');
      Line(0,26,639,26);
      if n=0 then OutTextXY(4,40,'No data: it comes with the next turn fetched by c2nu.pl 0.4.26 or later.');
      for j:=top to Min(n,top+PerPage-1) do
      begin
        id:=list[j];
        y:=32+(j-top)*13;
        if (r=player) and (flag[id] and 1<>0) then begin SetColor(LightGreen); OutTextXY(4,y,'*') end
        else if flag[id] and 2<>0 then begin SetColor(LightCyan); OutTextXY(4,y,'B') end;
        if (flag[id] and 3)<>0 then SetColor(White) else SetColor(LightGray);
        if (r=player) and (flag[id] and 1=0) then SetColor(DarkGray);
        OutTextXY(3*8,y,name[id]);
        OutTextXY(50*8-Length(NStr0(val_[id]))*8,y,NStr0(val_[id]));
        if j=cur then begin SetColor(White); Rectangle(2,y-3,400,y+9) end;
      end;
      SetColor(DarkGray);
      Line(0,352,639,352);
      if (cur>=1) and (cur<=n) then
      begin
        d:=desc[list[cur]];
        SetColor(Yellow);
        OutTextXY(4,358,name[list[cur]]);
        SetColor(LightGray);
        p:=1; ln:=0;
        while (p<=Length(d)) and (ln<8) do
        begin
          e:=p+77;
          if e>=Length(d) then e:=Length(d)
          else begin
            b:=e;
            while (b>p) and (d[b+1]<>' ') and (d[b]<>' ') do dec(b);
            if b>p then e:=b;
          end;
          OutTextXY(4,372+ln*10,Copy(d,p,e-p+1));
          inc(ln);
          p:=e+1;
          while (p<=Length(d)) and (d[p]=' ') do inc(p);
        end;
      end;
      SetColor(LightGray);
      OutTextXY(0,468,'Up/Down - advantage  Left/Right - other race  Home - your race  F1 - help  Esc');
      SetColor(White);
      OutTextXY(0,468,'Up/Down              Left/Right               Home              F1         Esc');
    end;

  procedure SetRace (nr:int);
    begin
      if nr<1 then nr:=11;
      if nr>11 then nr:=1;
      r:=nr; LoadRace; cur:=1; top:=1; Draw;
    end;

  begin
    if not (Addon.NU and NuInfo) then Exit;
    OpenData(f,'RACE.NM',Yes);
    Seek(f,11*30);
    BlockRead(f,RName,11*20);
    CloseData(f);
    LoadAll;
    if (r0<1) or (r0>11) then r0:=player;
    SetRace(r0);
    repeat
      k:=ReadKey;
      case k of
        $4800 : if cur>1 then begin dec(cur); if cur<top then top:=cur; Draw end;
        $5000 : if cur<n then begin inc(cur); if cur>=top+PerPage then top:=cur-PerPage+1; Draw end;
        $4900 : begin cur:=Max(1,cur-PerPage); top:=Max(1,top-PerPage); Draw end;
        $5100 : if n>0 then begin cur:=Min(n,cur+PerPage); if cur>=top+PerPage then top:=cur-PerPage+1; Draw end;
        $4B00 : SetRace(r-1);
        $4D00 : SetRace(r+1);
        $4700 : SetRace(player);
        $3B00 : begin i:=helpscr; helpscr:=19; ClearDevice; Help; helpscr:=i; Draw end;   {4.1.24}
      end;
    until k=27;
  end;

{ 4.1.21: planets.nu diplomacy. One line for each other player; the level we
  offer is chosen with the cursor keys and waits in VPA64DIP.INI until c2nu
  sends the turn. }
{ 4.1.34: planets.nu player profiles - VPA64PLAYERS.INI, written by
  c2nu.pl 0.4.32 "players" (the VPA64 Suite fetches them) }
type  TPProf = record
                 ok        : boolean;
                 name      : string[30];
                 country,tz: string[30];
                 joined,seen : string[10];
                 title     : string[30];
                 verdict   : string[80];
                 err       : string[60];
                 race,turns,missed,games,fin,drop,run,wins,podium,avgp,
                 rgames,rfin,rbest,rwins,stars : longint;
                 ng        : int;
                 g         : array [1..12] of string[90];
                 nt        : int;                       {4.1.41: games played together}
                 tg        : array [1..8] of string[90];
               end;
var   PProf    : array [1..11] of TPProf;
      PProfOK  : boolean;
      PProfDate: string[10];

const NuRaceShort : array [1..12] of string[10] =
        ('Feds','Lizards','Bird Men','Fury','Privateers','Cyborg',
         'Crystals','Empire','Robots','Rebels','Colonies','Horwasp');

function PTrim (s:string) : string;
  begin
    while (s<>'') and (s[1] in [' ',#9]) do Delete(s,1,1);
    while (s<>'') and (s[Length(s)] in [' ',#9,#13]) do Delete(s,Length(s),1);
    PTrim:=s;
  end;

function PVal (s:string) : longint;
  var v : longint;
      c : integer;
  begin
    Val(PTrim(s),v,c);
    if c<>0 then v:=0;
    PVal:=v;
  end;

{ days since 1.1.2000 of 'YYYY-MM-DD', -1 = no date }
function PDay (s:string) : longint;
  var y,m,d,r : longint;
  const cum : array [1..12] of int = (0,31,59,90,120,151,181,212,243,273,304,334);
  begin
    PDay:=-1;
    if (Length(s)<10) or (s[5]<>'-') then Exit;
    y:=PVal(Copy(s,1,4)); m:=PVal(Copy(s,6,2)); d:=PVal(Copy(s,9,2));
    if (y<2000) or (m<1) or (m>12) then Exit;
    r:=(y-2000)*365+(y-2000+3) div 4+cum[m]+d;
    if (m>2) and (y mod 4=0) then inc(r);
    PDay:=r;
  end;

procedure PProfLoad;
  var t     : text;
      l,k,v : string;
      sec,p : int;
      fm    : byte;
  begin
    FillChar(PProf,SizeOf(PProf),0);
    PProfOK:=False; PProfDate:='';
    if IOResult<>0 then ;
    fm:=FileMode; FileMode:=0;
    Assign(t,addir+'VPA64PLAYERS.INI');
    {$I-} Reset(t); {$I+}
    FileMode:=fm;
    if IOResult<>0 then Exit;
    PProfOK:=True;
    sec:=-1;
    while not Eof(t) do
    begin
      ReadLn(t,l);
      p:=Pos(';',l);
      if (p>0) and (Pos('=',l)=0) then l:=Copy(l,1,p-1);
      l:=PTrim(l);
      if l='' then Continue;
      if l[1]='[' then
      begin
        k:=UpCase(Copy(l,2,Pos(']',l)-2));
        if k='INFO' then sec:=0
        else begin sec:=PVal(k); if (sec<1) or (sec>11) then sec:=-1 end;
        Continue;
      end;
      p:=Pos('=',l);
      if (p=0) or (sec<0) then Continue;
      k:=UpCase(PTrim(Copy(l,1,p-1)));
      v:=PTrim(Copy(l,p+1,255));
      if (k<>'G1') and (k[1]<>'G') or (k='GAMES') or (k='GAME') then   { a comment after a value }
      begin
        p:=Pos(' ;',v);
        if p>0 then v:=PTrim(Copy(v,1,p-1));
      end;
      if sec=0 then
      begin
        if k='DATE' then PProfDate:=Copy(v,1,10);
        Continue;
      end;
      with PProf[sec] do
      begin
        ok:=True;
        if k='NAME' then name:=v
        else if k='RACE' then race:=PVal(v)
        else if k='COUNTRY' then country:=v
        else if k='TZ' then tz:=v
        else if k='JOINED' then joined:=Copy(v,1,10)
        else if k='LASTSEEN' then seen:=Copy(v,1,10)
        else if k='TURNS' then turns:=PVal(v)
        else if k='MISSED' then missed:=PVal(v)
        else if k='TITLE' then title:=v
        else if k='GAMES' then games:=PVal(v)
        else if k='FINISHED' then fin:=PVal(v)
        else if k='DROPPED' then drop:=PVal(v)
        else if k='RUNNING' then run:=PVal(v)
        else if k='WINS' then wins:=PVal(v)
        else if k='PODIUM' then podium:=PVal(v)
        else if k='AVGPLACE' then avgp:=PVal(v)
        else if k='RACEGAMES' then rgames:=PVal(v)
        else if k='RACEFINISHED' then rfin:=PVal(v)
        else if k='RACEBEST' then rbest:=PVal(v)
        else if k='RACEWINS' then rwins:=PVal(v)
        else if k='STARS' then stars:=PVal(v)
        else if k='VERDICT' then verdict:=v
        else if k='ERROR' then err:=v
        else if (Length(k)>=2) and (k[1]='T') and (k[2] in ['0'..'9']) then   {4.1.41}
        begin
          if nt<8 then begin inc(nt); tg[nt]:=v end;
        end
        else if (Length(k)>=2) and (k[1]='G') and (k[2] in ['0'..'9']) and (ng<12) then
        begin
          inc(ng); g[ng]:=v;
        end;
      end;
    end;
    Close(t);
  end;

function PStarColor (n:int) : byte;
  begin
    case n of
      0..2 : PStarColor:=LightGray;
      3    : PStarColor:=White;
      4    : PStarColor:=Yellow;
      else   PStarColor:=LightRed;
    end;
  end;

{ the stars: big as '*' 10 pixels apart, small as dots 6 pixels apart }
procedure PStars (x,y,n:int; big:boolean);
  var i,c : int;
  begin
    for i:=1 to 5 do
    begin
      if i<=n then c:=PStarColor(n) else c:=DarkGray;
      SetColor(c);
      if big then
      begin
        if i<=n then OutTextXY(x+(i-1)*10,y,'*') else OutTextXY(x+(i-1)*10,y,'.');
      end
      else
      if i<=n then
      begin
        SetFillStyle(SolidFill,c);
        Bar(x+(i-1)*6,y+2,x+(i-1)*6+3,y+5);
      end
      else PutPixel(x+(i-1)*6+1,y+4,c);
    end;
  end;

{ the profile page of one player; PgUp/PgDn change the player in list }
{4.1.42: 1st 2nd 3rd 4th ..}
function Place (n:int) : string;
  var a : string;
  begin
    Str(n,a);
    if (n mod 100>=11) and (n mod 100<=13) then Place:=a+'th'
    else case n mod 10 of
      1 : Place:=a+'st';
      2 : Place:=a+'nd';
      3 : Place:=a+'rd';
      else Place:=a+'th';
    end;
  end;

function PadR (const a:string; w:int) : string;
  begin
    PadR:=Copy(a+'                              ',1,w);
  end;

procedure PProfPage (var list:array of byte; cnt:int; var cur:int);
  var k      : word;
      r      : int;

  function Days (d:string) : string;
    var n : longint;
    begin
      Days:='';
      n:=PDay(d);
      if (n<0) or (PDay(PProfDate)<0) then Exit;
      n:=PDay(PProfDate)-n;
      if n<=0 then Days:='today'
      else if n=1 then Days:='yesterday'
      else if n<730 then Days:=NStr0(n)+' days ago'
      else Days:=NStr0(n div 365)+' years ago';
    end;

  procedure Draw;
    var y,i,p,n : int;
        s,a,gs  : string;
        fld     : array [1..7] of string[60];
    begin
      ClearDevice;
      SetLineStyle(SolidLn,0,NormWidth);
      SetColor(White);
      OutTextXY(0,0,'Turn '+NStr(TTurn^.turn));
      OutTextXY(640-12*8,0,'P L A Y E R');
      Line(640-12*8,9,639,9);
      SetColor(LightGray);
      OutTextXY(0,14,'PgUp/PgDn - other player   F1 - help   Esc - back');
      SetColor(White);
      OutTextXY(0,14,'PgUp/PgDn                  F1          Esc');
      SetColor(LightGray);
      Line(0,28,639,28);
      r:=list[cur-1];
      if not PProfOK then
      begin
        SetColor(LightRed);
        OutTextXY(4,44,'No player profiles yet - the VPA64 Suite fetches them');
        SetColor(LightGray);
        OutTextXY(4,58,'from planets.nu (or: perl c2nu.pl players in the game folder).');
        Exit;
      end;
      with PProf[r] do
      begin
        y:=40;
        SetColor(White);
        if name<>'' then s:=name else s:=NuRel[r].name;
        OutTextXY(4,y,s);
        SetColor(RaceColor[r]);
        if (race>=1) and (race<=12) then a:=NuRaceShort[race] else a:='';
        OutTextXY(4+(Length(s)+2)*8,y,'- '+a+'  (player '+NStr0(r)+')');
        if not ok then
        begin
          SetColor(LightRed); OutTextXY(4,y+16,'No profile of this player in VPA64PLAYERS.INI.');
          Exit;
        end;
        if err<>'' then
        begin
          SetColor(LightRed); OutTextXY(4,y+16,'planets.nu: '+Copy(err,1,64));
          Exit;
        end;
        y:=y+18;
        SetColor(LightGray);
        if country<>'' then s:=country else s:='unknown';
        if tz<>'' then s:=s+' ('+tz+')';
        OutTextXY(4,y,'Country:      '+s);
        SetColor(DarkGray); OutTextXY(4+(14+Length(s)+2)*8,y,'flag in the profile');
        SetColor(LightGray);
        y:=y+12; OutTextXY(4,y,'Member since: '+joined+'  ('+Days(joined)+')');
        y:=y+12; OutTextXY(4,y,'Last seen:    '+seen+'  ('+Days(seen)+')');
        y:=y+12; s:='Turns:        '+NStr0(turns)+' played, '+NStr0(missed)+' missed';
        if turns>0 then
        begin
          n:=(missed*1000+turns div 2) div turns;
          s:=s+' ('+NStr0(n div 10)+'.'+NStr0(n mod 10)+'%)';
        end;
        OutTextXY(4,y,s);
        y:=y+12; OutTextXY(4,y,'Rank:         '+title);
        y:=y+18;
        SetColor(White); OutTextXY(4,y,'Games');
        SetColor(LightGray);
        y:=y+12;
        OutTextXY(4,y,NStr0(games)+' in all: '+NStr0(fin)+' finished, '+NStr0(wins)+' won, '+NStr0(podium)+
                      ' on the podium, '+NStr0(drop)+' dropped, '+NStr0(run)+' running');
        y:=y+12;
        if fin>0 then OutTextXY(4,y,'Average place: '+NStr0(avgp)+'%  (100% = always first, 0% = always last)')
        else OutTextXY(4,y,'No finished games yet.');
        y:=y+12;
        SetColor(RaceColor[r]);
        s:='With the '+a+': '+NStr0(rgames)+' games, '+NStr0(rfin)+' finished';
        if rbest>0 then s:=s+', best place '+NStr0(rbest);
        if rwins>0 then s:=s+', '+NStr0(rwins)+' won';
        OutTextXY(4,y,s);
        y:=y+18;
        if nt>0 then                                   {4.1.41}
        begin
          SetColor(White); OutTextXY(4,y,'Played with you');
          SetColor(LightGray); OutTextXY(4+16*8,y,'(green: you ended better, red: he did, cyan: running)');
          for i:=1 to nt do
          begin
            gs:=tg[i];
            for n:=1 to 7 do
            begin
              p:=Pos(',',gs);
              if p=0 then p:=Length(gs)+1;
              fld[n mod 7+1]:=Copy(gs,1,p-1);     { 2..7 = id,year,state,myrace,myrank,hisrace; 1 = hisrank }
              Delete(gs,1,p);
            end;
            { fields: 2 id, 3 year, 4 state, 5 my race, 6 my rank, 7 his race, 1 his rank; slots and name in gs }
            p:=Pos(',',gs); a:=Copy(gs,1,p-1); Delete(gs,1,p);
            s:=fld[3]+' '+PadR(gs,19)+' '+PadR(a+' pl',6);
            n:=PVal(fld[5]);
            if (n>=1) and (n<=12) then s:=s+'you: '+PadR(NuRaceShort[n],10) else s:=s+'you: ?         ';
            if PVal(fld[6])>0 then s:=s+' '+PadR(Place(PVal(fld[6])),5) else s:=s+'      ';
            n:=PVal(fld[7]);
            if (n>=1) and (n<=12) then s:=s+'he: '+PadR(NuRaceShort[n],10) else s:=s+'he: ?         ';
            if PVal(fld[1])>0 then s:=s+' '+Place(PVal(fld[1]));
            if fld[4]='running' then begin SetColor(LightCyan); s:=s+'  running' end
            else if (PVal(fld[6])>0) and (PVal(fld[1])>0) and (PVal(fld[6])<PVal(fld[1])) then SetColor(LightGreen)
            else if (PVal(fld[6])>0) and (PVal(fld[1])>0) and (PVal(fld[6])>PVal(fld[1])) then SetColor(LightRed)
            else SetColor(LightGray);
            if fld[4]='idropped' then s:=s+'  you left'
            else if fld[4]='hedropped' then s:=s+'  he left';
            OutTextXY(4,y+12*i,Copy(s,1,79));
          end;
          y:=y+12*nt+18;
          if ng>10-nt then ng:=10-nt;                  { the last games below get less room }
        end;
        SetColor(White); OutTextXY(4,y,'Last games');
        SetColor(DarkGray);
        OutTextXY(4,y+12,'Game                           Race        State     Place  Turn');
        SetColor(LightGray);
        Line(0,y+22,639,y+22);
        y:=y+26;
        for i:=1 to ng do
        begin
          gs:=g[i];
          for n:=1 to 6 do
          begin
            p:=Pos(',',gs);
            if p=0 then p:=Length(gs)+1;
            fld[n]:=Copy(gs,1,p-1);
            Delete(gs,1,p);
          end;
          fld[7]:=gs;
          n:=PVal(fld[2]);
          if (n>=1) and (n<=12) then a:=NuRaceShort[n] else a:='';
          if fld[3]='running' then SetColor(LightCyan)
          else if fld[3]='dropped' then SetColor(LightRed)
          else if (PVal(fld[4])=1) then SetColor(Yellow)
          else SetColor(LightGray);
          s:=Copy(fld[7]+'                              ',1,30)+' '+Copy(a+'            ',1,12)+
             Copy(fld[3]+'          ',1,10);
          if PVal(fld[4])>0 then s:=s+Copy(NStr0(PVal(fld[4]))+'/'+fld[5]+'       ',1,7)
          else s:=s+'-      ';
          s:=s+fld[6];
          OutTextXY(4,y,s);
          y:=y+11;
        end;
        y:=402;
        SetColor(LightGray);
        Line(0,y-6,639,y-6);
        PStars(4,y+2,stars,Yes);
        SetColor(PStarColor(stars));
        OutTextXY(4,y+14,Copy(verdict,1,79));
        SetColor(DarkGray);
        OutTextXY(4,y+30,'Stars: experience (turns), success (podium, wins), reliability.');
        OutTextXY(4,y+42,'A guess from the public profile only.');
        OutTextXY(639-Length('Fetched '+PProfDate)*8,31,'Fetched '+PProfDate);   {4.1.66}
      end;
    end;

  begin
    if cnt<=0 then Exit;
    Draw;
    repeat
      k:=ReadKey;
      case k of
        $4900 : begin if cur>1 then dec(cur) else cur:=cnt; Draw end;
        $5100 : begin if cur<cnt then inc(cur) else cur:=1; Draw end;
        $3B00 : begin helpscr:=21; ClearDevice; Help; helpscr:=17; Draw end;
      end;
    until k=27;
  end;

procedure NuDiplomacy;
  const LX   : array [-1..4] of int = (33,39,44,49,54,60);
        LN   : array [-1..4] of string[5] = ('Block','None','Amb.','Safe','Intel','Ally');
        Y0   = 56;
  var   RName  : array [1..11,1..20] of char;
        f      : file;
        row    : array [1..11] of byte;
        rows,cur,i : int;
        ChSeen : array [1..11] of AnsiString;     {4.1.49: ids of the messages read}
        NewCnt : array [1..11] of int;
        SeenNew: boolean;
        chh    : word;
        mx,my  : int;
        msg    : string[80];
        canEdit: boolean;

  function Limit (level:int) : int;
    begin
      case level of
        2 : Limit:=NuSetInt('maxsafepassage');
        3 : Limit:=NuSetInt('maxshareintel');
        4 : Limit:=NuSetInt('maxallies');
        else Limit:=99;
      end;
    end;

  { 4.1.49: new messages. The ids of the messages already read (Enter) are
    kept in VPA64CHAT.SEE, one "race<tab>id" a line. Without the file, the
    messages of earlier turns count as read. }
  function ChLine (l:AnsiString; var id:AnsiString; var tu,ra:int) : boolean;
    var code : int;
        d    : AnsiString;
    function Fld : AnsiString;
      var p : int;
      begin
        p:=Pos(#9,l);
        if p=0 then begin Fld:=l; l:='' end
        else begin Fld:=Copy(l,1,p-1); Delete(l,1,p) end;
      end;
    begin
      id:=Fld;
      Val(Fld,tu,code);
      d:=Fld;                   { date }
      d:=Fld+' ';
      Val(Fld,ra,code);
      ChLine:=(id<>'') and (ra>=1) and (ra<=11) and (ra<>player) and (d[1] in ['I','P']);
    end;

  procedure ChSeenSave;
    var t : text;
        r,p : int;
        s : AnsiString;
    begin
      if IOResult<>0 then ;
      Assign(t,addir+'VPA64CHAT.SEE');
      {$I-} Rewrite(t); {$I+}
      if IOResult<>0 then Exit;
      for r:=1 to 11 do
      begin
        s:=Copy(ChSeen[r],2,Length(ChSeen[r]));
        while s<>'' do
        begin
          p:=Pos('|',s);
          if p=0 then p:=Length(s)+1;
          if p>1 then WriteLn(t,r,#9,Copy(s,1,p-1));
          Delete(s,1,p);
        end;
      end;
      Close(t);
      if IOResult<>0 then ;
    end;

  { only: 0 = count the new ones of all players, r = mark those of r as read }
  procedure ChScan (only:int);
    var t : text;
        l,id : AnsiString;
        tu,ra,r,code,p : int;
        fm : byte;
        chg : boolean;
    begin
      chg:=No;
      if only=0 then
      begin
        for r:=1 to 11 do begin ChSeen[r]:='|'; NewCnt[r]:=0 end;
        SeenNew:=No;
        if IOResult<>0 then ;
        fm:=FileMode; FileMode:=0;
        Assign(t,addir+'VPA64CHAT.SEE');
        {$I-} Reset(t); {$I+}
        FileMode:=fm;
        if IOResult<>0 then SeenNew:=Yes
        else begin
          while not Eof(t) do
          begin
            {$I-} ReadLn(t,l); {$I+}
            if IOResult<>0 then Break;
            p:=Pos(#9,l);
            if p=0 then Continue;
            Val(Copy(l,1,p-1),r,code);
            if (code=0) and (r>=1) and (r<=11) then ChSeen[r]:=ChSeen[r]+Copy(l,p+1,40)+'|';
          end;
          Close(t);
        end;
      end
      else NewCnt[only]:=0;
      if IOResult<>0 then ;
      fm:=FileMode; FileMode:=0;
      Assign(t,addir+'VPA64CHAT.TXT');
      {$I-} Reset(t); {$I+}
      FileMode:=fm;
      if IOResult<>0 then Exit;
      while not Eof(t) do
      begin
        {$I-} ReadLn(t,l); {$I+}
        if IOResult<>0 then Break;
        if not ChLine(l,id,tu,ra) then Continue;
        if (only<>0) and (ra<>only) then Continue;
        if Pos('|'+id+'|',ChSeen[ra])>0 then Continue;
        if (only<>0) or (SeenNew and (tu<today)) then
        begin
          ChSeen[ra]:=ChSeen[ra]+id+'|';
          chg:=Yes;
        end
        else inc(NewCnt[ra]);
      end;
      Close(t);
      if IOResult<>0 then ;
      if chg and RWMode then ChSeenSave;
    end;

  procedure Envelope (x,y:int);
    begin
      SetLineStyle(SolidLn,0,NormWidth);
      Rectangle(x,y,x+14,y+8);
      Line(x,y,x+7,y+5);
      Line(x+7,y+5,x+14,y);
    end;

  function PlName (r:int) : string;      {4.1.35: the own one is not in RELATIONS}
    begin
      if NuRel[r].name<>'' then PlName:=NuRel[r].name else PlName:=NuPlName[r];
    end;

  procedure DrawRow (n:int);
    var r,l,y : int;
        s     : string[80];
    begin
      r:=row[n];
      y:=Y0+(n-1)*16;
      Clear(1,y-4,638,y+11);
      with NuRel[r] do
      begin
        s:=RName[r]; Trim(s);
        SetColor(RaceColor[r]);
        OutTextXY(4,y,s);
        SetColor(LightGray);
        if PProfOK then                         {4.1.34: stars of the profile}
        begin
          if PProf[r].nt>0 then SetColor(White);       {4.1.41: played together before}
          OutTextXY(18*8,y,Copy(PlName(r),1,10));
          SetColor(LightGray);
          if PProf[r].ok and (PProf[r].err='') then PStars(29*8-4,y,PProf[r].stars,No);
        end
        else OutTextXY(18*8,y,Copy(PlName(r),1,14));
        if r=player then                 {4.1.35: own row - nothing to offer to oneself}
        else
        for l:=-1 to 4 do
        begin
          if l=lnew then
          begin
            if lnew<>lto then SetColor(Yellow) else SetColor(White);
            OutTextXY(LX[l]*8,y,'[X]');
          end
          else if l=lto then
          begin
            SetColor(DarkGray);
            OutTextXY(LX[l]*8,y,'(x)');
          end
          else begin
            SetColor(DarkGray);
            OutTextXY(LX[l]*8+8,y,'.');
          end;
        end;
        if r<>player then
        begin
          if (lfrom>=4) and (lnew>=4) then SetColor(LightCyan)
          else if (lfrom>=2) and (lnew>=2) then SetColor(LightGreen)
          else if lfrom<0 then SetColor(LightRed)
          else SetColor(LightGray);
          if Race[r]=7 then SetColor(NuWebColor(r));      {4.1.80: Crystals - his web mines}
          OutTextXY(66*8,y,NuRelName(lfrom));
        end;
        if NewCnt[r]>0 then                     {4.1.49: new messages from him}
        begin
          SetColor(Yellow);
          Envelope(618,y-1);
        end;
      end;
      if n=cur then
      begin
        SetColor(White);
        Rectangle(2,y-4,637,y+11);
      end;
    end;

  procedure DrawFoot;
    var y,l : int;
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
      SetColor(LightGray);
      s:='Limits:';
      for l:=2 to 4 do
      begin
        s:=s+'  '+NuRelName(l)+' '+NStr0(NuRelUsed(l,0));
        if Limit(l)<rows then s:=s+'/'+NStr(Limit(l));
      end;
      OutTextXY(4,y,s);
      SetColor(DarkGray);
      OutTextXY(4,y+12,'Share Intel also uses a Safe Passage slot, a Full Alliance one at each level.');
      SetColor(LightGreen);  OutTextXY(4,y+28,'green');
      SetColor(LightGray);   OutTextXY(4+6*8,y+28,'= both offer Safe Passage or more (peace)');
      SetColor(LightCyan);   OutTextXY(4+50*8,y+28,'cyan');
      SetColor(LightGray);   OutTextXY(4+55*8,y+28,'= allied');
      SetColor(Yellow);      OutTextXY(4,y+40,'[X]');
      SetColor(LightGray);   OutTextXY(4+4*8,y+40,'= changed here, sent with the turn');
      SetColor(DarkGray);    OutTextXY(4+41*8,y+40,'(x)');
      SetColor(LightGray);   OutTextXY(4+45*8,y+40,'= level the host has now');
      if PProfOK and (msg='') then                     {4.1.41}
      begin
        SetColor(White);     OutTextXY(4,y+52,'white name');
        SetColor(LightGray); OutTextXY(4+11*8,y+52,'= you have played with him before (P: the games)');
      end;
      if msg='' then                                   {4.1.49}
      begin
        SetColor(Yellow);    Envelope(4,y+63);
        SetColor(LightGray); OutTextXY(4+3*8,y+64,'= new messages from this player (Enter reads them)');
      end;
      if msg<>'' then begin SetColor(LightRed); OutTextXY(4,y+56,msg) end;
    end;

  procedure DrawAll;
    var n,l : int;
    begin
      ClearDevice;
      SetLineStyle(SolidLn,0,NormWidth);
      SetColor(White);
      OutTextXY(0,0,'Turn '+NStr(TTurn^.turn));
      OutTextXY(640-18*8,0,'D I P L O M A C Y');
      Line(640-18*8,9,639,9);
      SetColor(LightGray);
      if canEdit then
      begin
        OutTextXY(0,14,'Up/Dn player  Left/Right level  Enter messages  A advantages  P profile  F1 Esc');
        SetColor(White);
        OutTextXY(0,14,'Up/Dn         Left/Right        Enter           A             P          F1 Esc');
      end
      else OutTextXY(0,14,'View only.   Enter - messages   A - advantages   P - profile   Esc - leave');   {4.1.34}
      SetColor(LightGray);
      OutTextXY(4,36,'Race');
      OutTextXY(18*8,36,'Player');
      if PProfOK then OutTextXY(29*8-4,36,'Exp');   {4.1.34}
      for l:=-1 to 4 do OutTextXY(LX[l]*8,36,LN[l]);
      OutTextXY(66*8,36,'they offer');
      Line(0,28,639,28);
      Line(0,48,639,48);
      for n:=1 to rows do DrawRow(n);
      DrawFoot;
    end;

  { 4.1.22: the messages from and to one player (VPA64CHAT.TXT written by
    c2nu), messages waiting to be sent (VPA64CHAT.OUT) and a note of one's own
    (VPA64NOTE.INI) }
  { 4.1.47: OutTextXY with readable capital Oe/Ue (CP437 $99/$9A) }
  procedure ChatOut (x,y:int; const t:string);
    const GO : array[0..7] of byte = ($C6,$7C,$C6,$C6,$C6,$C6,$7C,0);
          GU : array[0..7] of byte = ($28,$C6,$C6,$C6,$C6,$C6,$7C,0);
    var i,a,b,c : int;
        g : byte;
  begin
    OutTextXY(x,y,t);
    c:=GetColor;
    for i:=1 to Length(t) do
      if (t[i]=#$99) or (t[i]=#$9A) then
      begin
        SetFillStyle(SolidFill,Black); Bar(x+(i-1)*8,y,x+i*8-1,y+7);
        for a:=0 to 7 do
        begin
          if t[i]=#$99 then g:=GO[a] else g:=GU[a];
          for b:=0 to 7 do
            if (g shr (7-b)) and 1<>0 then PutPixel(x+(i-1)*8+b,y+a,c);
        end;
      end;
  end;

  procedure Chat (r:int);
    const MaxM = 200;
          W    = 52;                        { characters in one line of a message }
    type  TMsg = record
                   dir  : char;             { I in, O out, P public, Q queued }
                   turn : int;
                   ra   : int;              { 4.1.35: the other player (-1: several) }
                   date : string[16];
                   txt  : AnsiString;
                 end;
    var   m      : array [1..MaxM] of TMsg;
          n,top  : int;
          note   : string[60];
          k      : word;
          inp    : AnsiString;
          rs     : string[20];
          lbot   : int;                    {4.1.72: lowest line of the list (the editor sits below)}

    function Field (var l:AnsiString) : AnsiString;
      var p : int;
      begin
        p:=Pos(#9,l);
        if p=0 then p:=Length(l)+1;
        Field:=Copy(l,1,p-1);
        Delete(l,1,p);
      end;

    { 4.1.35: letters and digits only, small - to find the same text twice }
    function MKey (const s:AnsiString) : AnsiString;
      var i : int;
          c : char;
          k : AnsiString;
      begin
        k:='';
        for i:=1 to Length(s) do
        begin
          c:=LowerCase(s[i]);
          if c in ['a'..'z','0'..'9'] then k:=k+c;
        end;
        MKey:=k;
      end;

    function Side (d:char) : char;
      begin
        if d in ['O','Q'] then Side:='O' else Side:=d;
      end;

    function Mine (const x:TMsg) : boolean;
      begin
        Mine:=(x.dir in ['O','Q']) or ((x.dir='P') and (x.ra=player));
      end;

    function Before (const a,b:TMsg) : boolean;     { a comes before b }
      begin
        if (a.dir='Q')<>(b.dir='Q') then Before:=b.dir='Q'
        else if a.turn<>b.turn then Before:=a.turn<b.turn
        else if (a.date<>'') and (b.date<>'') then Before:=a.date<b.date
        else Before:=No;
      end;

    { one copy of each message (the board and the turn message of planets.nu,
      a sent one and its copy that comes back), then in the order of time }
    procedure Tidy;
      var i,j   : int;
          ki,kj : AnsiString;
          drop  : array [1..MaxM] of boolean;
          same  : boolean;
          x     : TMsg;
      begin
        for i:=1 to n do drop[i]:=No;
        for i:=1 to n do
        begin
          if drop[i] then Continue;
          ki:=MKey(m[i].txt);
          for j:=i+1 to n do
          begin
            if drop[j] or (Side(m[j].dir)<>Side(m[i].dir)) or (m[j].dir='Q') or (m[i].dir='Q') then Continue;
            kj:=MKey(m[j].txt);
            if (Length(ki)<12) or (Length(kj)<12) then same:=(ki=kj) and (m[i].turn=m[j].turn)
            else if Length(ki)<=Length(kj) then same:=Pos(ki,kj)>0
            else same:=Pos(kj,ki)>0;
            if not same then Continue;
            if m[j].ra<>m[i].ra then m[i].ra:=-1;      { one message to several players }
            if ((m[i].date='') and (m[j].date<>'')) or (Length(kj)<Length(ki)) then
            begin                                        { keep the one with date / without the headline }
              if m[j].date='' then m[j].date:=m[i].date;  {4.1.66: the date stays}
              m[j].ra:=m[i].ra; m[i]:=m[j]; ki:=kj;
            end
            else if m[i].date='' then m[i].date:=m[j].date;
            drop[j]:=Yes;
          end;
        end;
        j:=0;
        for i:=1 to n do
          if not drop[i] then begin inc(j); if j<>i then m[j]:=m[i] end;
        n:=j;
        for i:=2 to n do                                 { stable insertion sort }
        begin
          x:=m[i]; j:=i-1;
          while (j>=1) and Before(x,m[j]) do begin m[j+1]:=m[j]; dec(j) end;
          m[j+1]:=x;
        end;
      end;

    procedure Load;
      var t    : text;
          l,a  : AnsiString;
          d    : char;
          tu,ra,code,pass,i : int;
          oc   : AnsiString;
          fm   : byte;
      begin
        n:=0;
        for pass:=1 to 3 do
        begin
          if IOResult<>0 then ;
          fm:=FileMode; FileMode:=0;
          case pass of
            1 : Assign(t,addir+'VPA64CHAT.TXT');
            2 : Assign(t,addir+'VPA64CHAT.SNT');
            3 : Assign(t,addir+'VPA64CHAT.OUT');
          end;
          {$I-} Reset(t); {$I+}
          FileMode:=fm;
          if IOResult<>0 then Continue;
          while not Eof(t) do
          begin
            {$I-} ReadLn(t,l); {$I+}
            if IOResult<>0 then Break;
            if pass=1 then
            begin
              a:=Field(l);                              { id }
              Val(Field(l),tu,code);
              a:=Field(l);                              { date }
              d:=(Field(l)+' ')[1];
            end
            else begin
              a:='';
              if (pass=2) and (Copy(l,1,1)='D') then begin a:=Field(l); Delete(a,1,1) end;   {4.1.66: sent at}
              Val(Field(l),tu,code);
              if pass=2 then d:='O' else d:='Q';
              {4.1.37: sent ones of all turns - they do not always come back with the turn}
            end;
            Val(Field(l),ra,code);
            if (l='') or (n>=MaxM) then Continue;
            if r=player then                    {4.1.35: own row - public ones and all one has sent}
            begin
              if not (d in ['P','O','Q']) then Continue;
            end
            else if ra<>r then Continue;
            inc(n);
            m[n].dir:=d; m[n].turn:=tu; m[n].ra:=ra; m[n].date:=Copy(a,1,16); m[n].txt:=l;
          end;
          Close(t);
        end;
        { 4.1.42: the outbox of this turn (written here or in the message editor) }
        for i:=1 to ChatOutCount do
        begin
          if n>=MaxM then Break;
          ra:=ChatOutRead(i,oc);
          if (oc='') or (ra<1) or (ra>11) then Continue;
          if r=player then
          begin
            if (n>0) and (m[n].dir='Q') and (m[n].txt=oc) then begin m[n].ra:=-1; Continue end;
          end
          else if ra<>r then Continue;
          inc(n);
          m[n].dir:='Q'; m[n].turn:=today; m[n].ra:=ra; m[n].date:=''; m[n].txt:=oc;
        end;
        Tidy;
      end;

    procedure LoadNote;
      var t : text;
          l : string;
          p,ra,code : int;
          fm : byte;
      begin
        note:='';
        if IOResult<>0 then ;
        fm:=FileMode; FileMode:=0;
        Assign(t,addir+'VPA64NOTE.INI'); {$I-} Reset(t); {$I+}
        FileMode:=fm;
        if IOResult<>0 then Exit;
        while not Eof(t) do
        begin
          {$I-} ReadLn(t,l); {$I+}
          if IOResult<>0 then Break;
          p:=Pos('=',l);
          if p=0 then Continue;
          Val(Copy(l,1,p-1),ra,code);
          if (code=0) and (ra=r) then note:=Copy(l,p+1,60);
        end;
        Close(t);
      end;

    procedure SaveNote;
      var t,o : text;
          l   : string;
          p,ra,code : int;
          have : boolean;
      begin
        if IOResult<>0 then ;
        Assign(o,addir+'VPA64NOTE.NEW'); {$I-} Rewrite(o); {$I+}
        if IOResult<>0 then Exit;
        have:=No;
        Assign(t,addir+'VPA64NOTE.INI'); {$I-} Reset(t); {$I+}
        if IOResult=0 then
        begin
          while not Eof(t) do
          begin
            {$I-} ReadLn(t,l); {$I+}
            if IOResult<>0 then Break;
            p:=Pos('=',l);
            Val(Copy(l,1,p-1),ra,code);
            if (p>0) and (code=0) and (ra=r) then
            begin
              if note<>'' then WriteLn(o,r,'=',note);
              have:=Yes;
            end
            else WriteLn(o,l);
          end;
          Close(t);
          {$I-} Erase(t); {$I+}
          if IOResult<>0 then ;
        end;
        if (not have) and (note<>'') then WriteLn(o,r,'=',note);
        Close(o);
        {$I-} Rename(o,addir+'VPA64NOTE.INI'); {$I+}
        if IOResult<>0 then ;
      end;

    { line number "want" of the text, broken at blanks; the result of the
      function is the number of lines of the text }
    function Wrap (const s:AnsiString; want:int; var res:string) : int;
      var p,e,cnt,b : int;
      begin
        p:=1; cnt:=0; res:='';
        while p<=Length(s) do
        begin
          e:=p+W-1;
          if e>=Length(s) then e:=Length(s)
          else begin
            b:=e;
            while (b>p) and (s[b+1]<>' ') and (s[b]<>' ') do dec(b);
            if b>p then e:=b;
          end;
          inc(cnt);
          if cnt=want then res:=Copy(s,p,e-p+1);
          p:=e+1;
          while (p<=Length(s)) and (s[p]=' ') do inc(p);
        end;
        if cnt=0 then cnt:=1;
        Wrap:=cnt;
      end;

    function Lines (const s:AnsiString) : int;      { lines a message needs }
      var dummy : string;
      begin
        Lines:=Wrap(s,0,dummy);
      end;

    function RN (x:int) : string;
      var q : string;
      begin
        if (x>=1) and (x<=11) then begin q:=RName[x]; Trim(q); RN:=q end else RN:='?';
      end;

    procedure Draw;
      var i,j,y,h,x,cnt,first : int;
          s : string[80];
          wl : string;
      begin
        ClearDevice;
        SetLineStyle(SolidLn,0,NormWidth);
        SetColor(RaceColor[r]);
        OutTextXY(0,0,rs);
        SetColor(LightGray);
        if r=player then OutTextXY((Length(rs)+2)*8,0,'(you) - public and sent messages')     {4.1.35}
        else OutTextXY((Length(rs)+2)*8,0,NuRel[r].name);
        SetColor(White);
        OutTextXY(640-16*8,0,'M E S S A G E S');
        Line(640-16*8,9,639,9);
        SetColor(LightGray);
        OutTextXY(0,14,'Note: ');
        SetColor(Yellow);
        ChatOut(6*8,14,note);
        SetColor(DarkGray);
        Line(0,26,639,26);
        if lbot>=436 then Line(0,440,639,440);
        { the newest messages that fit, counted back from "top" }
        y:=lbot; first:=top+1;
        for i:=top downto 1 do
        begin
          h:=Lines(m[i].txt)*10+14;
          if y-h<30 then Break;
          dec(y,h); first:=i;
        end;
        y:=30;
        for i:=first to top do
        begin
          cnt:=Lines(m[i].txt);
          if Mine(m[i]) then x:=639-(W+2)*8 else x:=0;      {4.1.35: own ones on the right}
          case m[i].dir of
            'O' : SetColor(LightGreen);
            'Q' : SetColor(Yellow);
            'P' : SetColor(DarkGray);
            else  SetColor(LightCyan);
          end;
          Rectangle(x,y,x+(W+2)*8-1,y+cnt*10+11);
          s:='T'+NStr0(m[i].turn);
          if m[i].date<>'' then s:=s+'  '+m[i].date;
          case m[i].dir of
            'Q' : s:=s+'  waiting for the upload';
            'P' : if (r=player) and (m[i].ra<>player) then s:=s+'  from '+RN(m[i].ra)+' to all'
                  else s:=s+'  to all';
          end;
          if (r=player) and (m[i].dir in ['O','Q']) then      {4.1.35: own row - to whom}
          begin
            if m[i].ra=player then s:=s+'  to all'
            else if m[i].ra<0 then s:=s+'  to several'
            else s:=s+'  to '+RN(m[i].ra);
          end;
          s:=Copy(s,1,W);
          ChatOut(x+8,y+2,s);
          if m[i].dir='P' then SetColor(LightGray) else SetColor(White);
          for j:=0 to cnt-1 do
          begin
            Wrap(m[i].txt,j+1,wl);
            ChatOut(x+8,y+11+j*10,wl);
          end;
          inc(y,cnt*10+14);
        end;
        if n=0 then begin SetColor(LightGray); OutTextXY(8,40,'No messages.') end;
        if lbot<436 then Exit;                 {4.1.72: the editor is below}
        SetColor(LightGray);
        OutTextXY(0,468,'Enter - write   N - note   PgUp/PgDn - older/newer   F1 - help   Esc - back');
        SetColor(White);
        OutTextXY(0,468,'Enter           N          PgUp/PgDn                 F1          Esc');
        if first>1 then begin SetColor(DarkGray); OutTextXY(640-11*8,14,'more: PgUp') end;
      end;

    { 4.1.47: a message of up to 20 lines of 40 characters, written as it will be
      sent (VGAP message lines): Enter starts a new line (paragraph); 4.1.74: Esc asks
      "Save message? Y/N" as F3 does: Y/Enter into the outbox, N/Esc throws it away;
      Ctrl-Enter is a new line like Enter.  #13 in inp = paragraph end }
    procedure Write1;
      const EY = 312;                      { first line of the editor; 4.1.72: 15 lines (was 262, 20) }
      var kk   : word;
          mm   : Messages.Msg;
          ls   : array [1..21] of longint; { start of each line in inp }
          ll   : array [1..21] of longint; { its length }
          nl,cp,i,q,col,ln : longint;
          ok   : boolean;
          doSave : boolean;                 {4.1.74: Esc answered with Y}
          t    : AnsiString;
      function Wrap (const s:AnsiString) : boolean;   { fills ls/ll/nl; No when over 15 lines }
        var p,e,k,lim : longint;
        begin
          Wrap:=Yes; nl:=0; p:=1;
          repeat
            e:=p; while (e<=Length(s)) and (s[e]<>#13) do inc(e);      { paragraph p..e-1 }
            repeat
              if nl>=15 then begin Wrap:=No; Exit end;   {4.1.72}
              inc(nl); ls[nl]:=p;
              if e-p<=40 then begin ll[nl]:=e-p; p:=e end
              else begin
                lim:=p+40; k:=lim;
                while (k>p) and (s[k]<>' ') do dec(k);
                if k>p then begin ll[nl]:=k-p; p:=k+1 end
                else begin ll[nl]:=40; p:=p+40 end;
              end;
            until p>=e;
            if e>Length(s) then Break;
            p:=e+1;
            if p>Length(s) then
            begin                                   { ends with a new line: an empty last line }
              if nl>=15 then begin Wrap:=No; Exit end;   {4.1.72}
              inc(nl); ls[nl]:=p; ll[nl]:=0;
              Break;
            end;
          until No;
        end;
      procedure Where;                     { line and column of the cursor cp }
        var k : longint;
        begin
          ln:=1;
          for k:=1 to nl do if ls[k]<=cp+1 then ln:=k;
          col:=cp+1-ls[ln];
          if col>ll[ln] then col:=ll[ln];
        end;
      begin
        inp:=''; cp:=0; doSave:=No;          {4.1.74}
        lbot:=EY-16; Draw;                 {4.1.72: the older messages move up above the editor}
        repeat
          Wrap(inp); Where;
          Clear(0,EY-10,639,479);
          SetColor(DarkGray); Rectangle(0,EY-6,41*8+4,EY+15*10+1);
          for i:=1 to nl do
          begin
            SetColor(Yellow);
            ChatOut(4,EY+(i-1)*10,Copy(inp,ls[i],ll[i]));
          end;
          SetColor(White);
          OutTextXY(4+col*8,EY+(ln-1)*10+2,'_');
          SetColor(LightGray);
          OutTextXY(44*8,EY,      'To: ');
          SetColor(White);
          if r=player then OutTextXY(48*8,EY,'everybody') else OutTextXY(48*8,EY,Copy(rs,1,20));
          SetColor(LightGray);
          OutTextXY(44*8,EY+20,   'Enter      new line');
          OutTextXY(44*8,EY+32,   'Esc        end: save?');           {4.1.74: no Ctrl-Enter}
          OutTextXY(44*8,EY+44,   '           Y outbox, N discard');
          OutTextXY(44*8,EY+68,   'It is a normal outgoing');
          OutTextXY(44*8,EY+80,   'message (F3): edit or');
          OutTextXY(44*8,EY+92,   'delete it there.');
          SetColor(IIF(nl>=20,LightRed,DarkGray));
          OutTextXY(44*8,EY+116,  NStr0(nl)+' of 15 lines');
          kk:=ReadKey;
          case kk of
            $4B00 : if cp>0 then dec(cp);
            $4D00 : if cp<Length(inp) then inc(cp);
            $4700 : cp:=ls[ln]-1;
            $4F00 : cp:=ls[ln]-1+ll[ln];
            $4800 : if ln>1 then cp:=ls[ln-1]-1+Min(col,ll[ln-1]);
            $5000 : if ln<nl then cp:=ls[ln+1]-1+Min(col,ll[ln+1]);
            $5300 : if cp<Length(inp) then Delete(inp,cp+1,1);
            8     : if cp>0 then begin Delete(inp,cp,1); dec(cp) end;
            10,13 : begin                  {4.1.74: Ctrl-Enter (10) is a new line too}
                      t:=inp; Insert(#13,t,cp+1);
                      if Wrap(t) then begin inp:=t; inc(cp) end;
                    end;
            27    : begin                  {4.1.74: as F3: Save message? Y/N}
                      doSave:=No;
                      if inp<>'' then
                      begin
                        Clear(44*8,EY+140,639,EY+150);
                        SetColor(LightGray);
                        OutTextXY(44*8,EY+140,'Save message? Y/N');
                        SetColor(Yellow);
                        OutTextXY((44+14)*8,EY+140,'Y N');
                        repeat q:=ReadKey
                        until (q=13) or (q=27) or (q=ord('y')) or (q=ord('Y')) or (q=ord('j')) or (q=ord('J'))
                              or (q=ord('n')) or (q=ord('N'));
                        doSave:=(q=13) or (q=ord('y')) or (q=ord('Y')) or (q=ord('j')) or (q=ord('J'));
                      end;
                    end;
            else if (kk>=32) and (kk<=255) and (kk<>127) then
                 begin
                   t:=inp; Insert(chr(kk),t,cp+1);
                   if Wrap(t) then begin inp:=t; inc(cp) end;
                 end;
          end;
        until kk=27;
        if doSave and (inp<>'') then              { 4.1.42: as a normal outbox message; 4.1.74: Esc + Y }
        begin
          Wrap(inp);
          mm.lines:=0;
          for i:=1 to nl do
          begin
            inc(mm.lines);
            mm.text[mm.lines]:=Copy(inp,ls[i],ll[i]);
            while (mm.text[mm.lines]<>'') and (mm.text[mm.lines][Length(mm.text[mm.lines])]=' ') do
              Delete(mm.text[mm.lines],Length(mm.text[mm.lines]),1);
          end;
          while (mm.lines>0) and (mm.text[mm.lines]='') do dec(mm.lines);
          ok:=No;
          for i:=1 to mm.lines do if mm.text[i]<>'' then ok:=Yes;
          if ok then
            if r<>player then ChatAddOut(r,mm)
            else for q:=1 to 11 do                    { own row: to every other player }
              if (q<>player) and NuRel[q].known then ChatAddOut(q,mm);
        end;
      end;

    begin
      rs:=RName[r]; Trim(rs);
      lbot:=436;                          {4.1.72}
      Load; LoadNote;
      top:=n;
      Draw;
      repeat
        k:=ReadKey;
        case k of
          $4900 : if top>1 then begin dec(top); Draw end;
          $5100 : if top<n then begin inc(top); Draw end;
          13    : if canEdit then begin Write1; lbot:=436; Load; top:=n; Draw end;   {4.1.72: list back to full height}
          $3B00 : begin helpscr:=18; ClearDevice; Help; helpscr:=17; Draw end;   {4.1.24}
          $4400 : begin ScoreJump:=ord('N'); k:=27 end;                         {4.1.66: F10 - back to the NU table}
          ord('n'),ord('N')
                : begin
                    Clear(0,12,639,24);
                    SetColor(LightGray); OutTextXY(0,14,'Note: ');
                    note:=GetStrMore(6*8,14,40,Copy(note,1,40));
                    SaveNote; Draw;
                  end;
        end;
      until k=27;
    end;

  procedure SetLevel (r,l:int);
    var lv : int;
        k  : word;
    begin
      msg:='';
      if (l<-1) or (l>4) then Exit;
      with NuRel[r] do
      begin
        for lv:=4 downto 2 do              { a higher level needs a free slot at every level below it }
          if (l>=lv) and (lnew<lv) and (NuRelUsed(lv,r)>=Limit(lv)) then
          begin
            if Limit(lv)=0 then msg:='This game allows no '+NuRelName(lv)+' offers.'
            else msg:=NuRelName(lv)+' limit reached ('+NStr(Limit(lv))+'). Lower another offer first.';
            Exit;
          end;
        if (lto>=4) and (lnew>=4) and (l<4) then
        begin
          msg:='Break the alliance? The host announces this to all players.  Y - yes';
          DrawFoot;
          k:=ReadKey;
          msg:='';
          if (k<>ord('y')) and (k<>ord('Y')) then Exit;
        end;
        lnew:=l;
      end;
    end;

  begin
        if SimBlock then Exit;  {4.1.48}
    if not Addon.NU then begin ClassicDiplomacy; Exit end;   {4.1.73: PHost / THost diplomacy}
    if not (Addon.NU and NuInfo) then Exit;
    MouseOff;
    MouseDisabled:=True;
    mx:=MouseX; my:=MouseY;
    OpenData(f,'RACE.NM',Yes);
    Seek(f,11*30);
    BlockRead(f,RName,11*20);
    CloseData(f);
    rows:=0;
    for i:=1 to 11 do
      if NuRel[i].known or (i=player) then begin inc(rows); row[rows]:=i end;   {4.1.35: own row too}
    canEdit:=RWMode and NuHasRel;
    NuRelLoad(addir+'VPA64DIP.INI',TTurn^.turn);
    PProfLoad;                  {4.1.34}
    ChScan(0);                  {4.1.49}
    cur:=1;
    helpscr:=17;                {4.1.24}
    msg:='';
    if not NuHasRel then msg:='No diplomacy data yet: it comes with the next turn fetched by c2nu.pl 0.4.22 or later.';
    DrawAll;
    if NuChatJump>0 then                        {4.1.66: from the NU table: straight to the mail page}
    begin
      for i:=1 to rows do if row[i]=NuChatJump then cur:=i;
      NuChatJump:=0;
      DrawAll;
      if row[cur]<>player then begin Chat(row[cur]); if ScoreJump=0 then begin ChScan(row[cur]); DrawAll end end;
    end;
    if ScoreJump<>0 then chh:=27 else
    repeat
      chh:=ReadKey;
      if (chh=$4400) or (chh=ord('n')) or (chh=ord('N')) then begin ScoreJump:=ord('N'); chh:=27 end;   {4.1.39: F10; 4.1.66: F10/N - the NU table}
      if (rows>0) then
      case chh of
        $4800 : if cur>1 then begin dec(cur); DrawRow(cur+1); DrawRow(cur) end;
        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur) end;
        $4B00 : if canEdit and (row[cur]<>player) then begin SetLevel(row[cur],NuRel[row[cur]].lnew-1); DrawRow(cur); DrawFoot end;
        $4D00 : if canEdit and (row[cur]<>player) then begin SetLevel(row[cur],NuRel[row[cur]].lnew+1); DrawRow(cur); DrawFoot end;
        13    : begin Chat(row[cur]); if ScoreJump<>0 then chh:=27 else begin ChScan(row[cur]); DrawAll end end;     {4.1.22; 4.1.49 read; 4.1.66 F10}
        ord('a'),ord('A') : begin NuAdvList(row[cur]); DrawAll end;   {4.1.23}
        ord('p'),ord('P') : begin PProfPage(row,rows,cur); helpscr:=17; DrawAll end;   {4.1.34}
        $3B00 : begin ClearDevice; Help; DrawAll end;   {4.1.24}
      end;
    until chh=27;
    if canEdit then NuRelSave(addir+'VPA64DIP.INI',TTurn^.turn);
    helpscr:=0;
    DrawRightScreen;
    MoveMouseTo(mx,my);
    MouseDisabled:=False;
    MouseOn;
    ResetMouse;
    if lock<>0 then begin force:=lock; ForceKey:=13 end;
    ch:=2;		{ redraw map }
  end;

{ 4.1.22: planets.nu score table - ship limit, build queue, priority points and
  the military score with its change for every player (c2nu 0.4.25, [SCORES]) }
procedure NuTable;
  const RE : array [1..9] of byte = (24,30,37,45,54,62,68,74,79);   {4.1.23: right edge of the columns}
  var RName  : array [1..11,1..20] of char;
      f      : file;
      row    : array [1..11] of byte;
      rows,cur,i,j,ships,lim,idle,nb : int;
      chh    : word;
      s      : string[80];
      again  : boolean;
      ht     : int;                     {4.1.66: the turn shown (history)}
      svS    : array [1..12,1..15] of longint;
      svB    : array [0..5] of longint;

  procedure MakeRows;                   {4.1.66}
    var i : int;
    begin
      rows:=0;
      for i:=1 to 11 do
        if (NuScore[i,1]<>0) or (NuScore[i,2]<>0) or (NuScore[i,3]<>0) or (NuScore[i,4]<>0) then
        begin
          inc(rows); row[rows]:=i;
          if i=player then cur:=rows;
        end;
      if cur>rows then cur:=rows;
      if cur<1 then cur:=1;
    end;

  { 4.1.66: the scores of turn t (the current one from memory, older ones
    from the database); No if the database has none for it }
  function LoadTurn (t:int) : boolean;
    var p : pointer;
        size : long;
    begin
      LoadTurn:=No;
      if t=TTurn^.turn then
      begin
        Move(svS,NuScore,SizeOf(svS)); Move(svB,NuBonus,SizeOf(svB));
        LoadTurn:=Yes;
        Exit;
      end;
      if not DBGetBlock(TSearch(t),NS_TAG,'',p,size) then Exit;
      if size=SizeOf(NuScore)+SizeOf(NuBonus) then
      begin
        Move(p^,NuScore,SizeOf(NuScore));
        Move((PChar(p)+SizeOf(NuScore))^,NuBonus,SizeOf(NuBonus));
        LoadTurn:=Yes;
      end;
      if p<>nil then FreeMem(p,size);
    end;

  { the worth of a ship in the military score: megacredits + 5 x minerals }
  function HullWorth (h:int; best:boolean) : long;
    var v : long;
        e,w,t : int;
    begin
      v:=long(Hulls[h].cost)+5*(long(Hulls[h].T)+Hulls[h].D+Hulls[h].M);
      if best then begin e:=9; w:=10; t:=10 end else begin e:=1; w:=1; t:=1 end;
      v:=v+long(Hulls[h].engines)*(long(Engines[e].cost)+5*(long(Engines[e].T)+Engines[e].D+Engines[e].M));
      if best then
      begin
        v:=v+long(Hulls[h].weapons)*(long(Beams[w].cost)+5*(long(Beams[w].T)+Beams[w].D+Beams[w].M));
        v:=v+long(Hulls[h].launchers)*(long(Torps[t].tcost)+5*(long(Torps[t].T)+Torps[t].D+Torps[t].M));
      end;
      HullWorth:=v;
    end;

  procedure Guess (r:int);
    var d,lo,hi,big : long;
        k,h,cnt : int;
        ss : string[80];
        hn : string[20];
    begin
      Clear(0,272,639,322);
      d:=NuScore[r,6];
      SetColor(LightGray);
      if d<=0 then
      begin
        if d<0 then OutTextXY(4,276,'Military score fell by '+NStr0(-d)+': ships or defense lost, or mines swept or decayed.')
        else OutTextXY(4,276,'Military score unchanged.');
        Exit;
      end;
      OutTextXY(4,276,'Military score rose by '+NStr0(d)+'. One new war ship of this size could be:');
      ss:=''; cnt:=0; big:=0;
      for k:=1 to MAX_RH do              {4.1.74: was 20}
      begin
        h:=RaceHull[r,k];
        if (h<1) or (h>NUM_HULLS) then Continue;
        if (Hulls[h].weapons=0) and (Hulls[h].launchers=0) and (Hulls[h].bays=0) then Continue;
        lo:=HullWorth(h,No); hi:=HullWorth(h,Yes);
        if hi>big then big:=hi;
        if (d>=lo) and (d<=hi) and (cnt<4) then
        begin
          hn:=Hulls[h].name; Trim(hn);
          if ss<>'' then ss:=ss+', ';
          ss:=ss+hn;
          inc(cnt);
        end;
      end;
      SetColor(White);
      if ss<>'' then OutTextXY(4,288,Copy(ss,1,78))
      else if d>big then OutTextXY(4,288,'more than one ship (or ships plus defense, fighters, torpedoes, mines)')
      else OutTextXY(4,288,'no hull fits - defense, fighters, torpedoes or mines');
      SetColor(DarkGray);
      OutTextXY(4,302,'Estimate: megacredits + 5 x minerals of hull, engines and weapons. Defense,');
      OutTextXY(4,312,'base fighters and mine fields count half; torpedoes and fighters count too.');
    end;

  procedure DrawRow (n:int);
    var r,y,k : int;
        s1 : string[20];
    begin
      r:=row[n];
      y:=92+(n-1)*16;
      Clear(1,y-4,638,y+11);
      s1:=RName[r]; Trim(s1);
      SetColor(RaceColor[r]);
      OutTextXY(4,y,s1);
      SetColor(IIF(r=player,White,LightGray));
      for k:=1 to 5 do OutTextXY(RE[k]*8-Length(NStr0(NuScore[r,k]))*8,y,NStr0(NuScore[r,k]));
      if NuScore[r,6]>0 then begin SetColor(LightRed); s1:='+'+NStr0(NuScore[r,6]) end
      else if NuScore[r,6]<0 then begin SetColor(LightGreen); s1:=NStr0(NuScore[r,6]) end
      else begin SetColor(DarkGray); s1:='0' end;
      OutTextXY(RE[6]*8-Length(s1)*8,y,s1);
      SetColor(IIF(r=player,White,LightGray));
      OutTextXY(RE[7]*8-Length(NStr0(NuScore[r,9]))*8,y,NStr0(NuScore[r,9]));      {4.1.23: score}
      OutTextXY(RE[8]*8-Length(NStr0(NuScore[r,7]))*8,y,NStr0(NuScore[r,7]));
      if NuScore[r,8]<>0 then
      begin
        s1:=NStr0(NuScore[r,8]); if NuScore[r,8]>0 then s1:='+'+s1;
        SetColor(DarkGray);
        OutTextXY(RE[9]*8-Length(s1)*8,y,s1);
      end;
      if n=cur then begin SetColor(White); Rectangle(2,y-4,637,y+11) end;
    end;

  begin
    if not (Addon.NU and NuInfo) then Exit;
    OpenData(f,'RACE.NM',Yes);
    Seek(f,11*30);
    BlockRead(f,RName,11*20);
    CloseData(f);
    Move(NuScore,svS,SizeOf(svS)); Move(NuBonus,svB,SizeOf(svB));   {4.1.66}
    ht:=TTurn^.turn;
    rows:=0; ships:=0; cur:=1;
    for i:=1 to 11 do
      if (NuScore[i,1]<>0) or (NuScore[i,2]<>0) or (NuScore[i,3]<>0) or (NuScore[i,4]<>0) then
      begin
        inc(rows); row[rows]:=i;
        if i=player then cur:=rows;
        inc(ships,NuScore[i,3]+NuScore[i,4]);
      end;
    idle:=0; nb:=0;
    with TTurn^.data^ do
      for i:=1 to NUM_PLANETS do
        if (base[i]<>nil) and (base[i]^.owner=player) then
        begin
          inc(nb);
          if base[i]^.cHl=0 then inc(idle);
        end;
    repeat                              {4.1.23: drawn again after the advantages list}
    again:=No;
    ships:=0;
    for i:=1 to rows do inc(ships,NuScore[row[i],3]+NuScore[row[i],4]);
    ClearDevice;
    SetLineStyle(SolidLn,0,NormWidth);
    SetColor(White);
    if ht=TTurn^.turn then OutTextXY(0,0,'Turn '+NStr(ht)+'   +/- other turns')
    else begin SetColor(Yellow); OutTextXY(0,0,'Turn '+NStr(ht)+' (history, + newer, - older)'); SetColor(White) end;
    OutTextXY(640-18*8,0,'N U   T A B L E');
    Line(640-18*8,9,639,9);
    if not NuHasScore then
    begin
      SetColor(LightRed);
      OutTextXY(4,40,'No score data yet: it comes with the next turn fetched by c2nu.pl 0.4.25 or later.');
    end
    else begin
      lim:=NuSetInt('shiplimit');
      SetColor(LightGray);
      s:='Ships in the game: '+NStr0(ships);
      if lim>0 then s:=s+' of '+NStr0(lim);
      OutTextXY(4,20,s);
      if lim>0 then
        if ships>=lim then begin SetColor(Yellow); OutTextXY((Length(s)+3)*8,20,'SHIP LIMIT REACHED') end
        else begin SetColor(LightGreen); OutTextXY((Length(s)+3)*8,20,NStr0(lim-ships)+' to go') end;
      SetColor(LightGray);
      if NuSetOn('planetaryproductionqueue') then s:='Queue: planetary production queue (PPQ)'
      else if NuSetOn('productionqueue') then s:='Queue: production queue (PQ)'
      else s:='Queue: classic (priority build points)';
      OutTextXY(4,32,s+'      Your points: '+NStr0(NuMyPP));
      if ht<>TTurn^.turn then s:='' else      {4.1.66: only the current turn}
      s:='Your starbases: '+NStr0(nb)+', without a build order: '+NStr0(idle);
      if (s<>'') and NuSetOn('productionqueue') and (idle>0) and (NuSetInt('productionstarbasereward')>0) then
        s:=s+'  (+'+NStr0(NuSetInt('productionstarbasereward'))+' points each once the limit is reached)';
      OutTextXY(4,44,s);
      if (not NuSetOn('productionqueue')) and (NuMyPP>20) then
      begin
        SetColor(Yellow);
        OutTextXY(4,56,'More than 20 points: give a base a PBx code, or the next base in the queue spends them.');
      end;
      SetColor(LightGray);
      OutTextXY(4,72,'Race            Planets Bases WarSh. Freight Military  change Score Points');
      Line(0,66,639,66); Line(0,84,639,84);
      for i:=1 to rows do DrawRow(i);
      if rows>0 then Guess(row[cur]);
      { 4.1.23: the victory bonuses }
      SetColor(LightGray);
      Line(0,326,639,326);
      OutTextXY(4,332,'Bonus                        Owner                 Owner score    My score');
      for i:=1 to 5 do
      begin
        case i of
          1 : begin s:='Technological Accumulator'; j:=11 end;
          2 : begin s:='Biggest Stockpile';         j:=7  end;
          3 : begin s:='Widest Reach';              j:=12 end;
          4 : begin s:='Greatest Warrior';          j:=13 end;
          5 : begin s:='Happy Beings';              j:=14 end;
        end;
        SetColor(LightGray);
        OutTextXY(4,334+i*10,s);
        if (NuBonus[i]>=1) and (NuBonus[i]<=11) then
        begin
          s:=RName[NuBonus[i]]; Trim(s);
          SetColor(RaceColor[NuBonus[i]]);
          OutTextXY(30*8-4,334+i*10,s);
          SetColor(LightGray);
          OutTextXY(63*8-Length(NStr0(NuScore[NuBonus[i],j]))*8,334+i*10,NStr0(NuScore[NuBonus[i],j]));
        end
        else begin SetColor(DarkGray); OutTextXY(30*8-4,334+i*10,'nobody') end;
        SetColor(White);
        OutTextXY(75*8-Length(NStr0(NuScore[player,j]))*8,334+i*10,NStr0(NuScore[player,j]));
      end;
      SetColor(DarkGray);
      OutTextXY(4,396,'Each bonus is worth '+NStr0(NuBonus[0])+' victory points.');
      { 4.1.23: the next goal }
      if NuGoalName<>'' then
      begin
        SetColor(LightGray);
        Line(0,408,639,408);
        OutTextXY(4,414,'Goal: '+NuGoalName+' (level '+NStr0(NuGoal[1])+', '+NStr0(NuGoal[3])+' achievement) - by turn '+NStr0(NuGoal[2])+':');
        j:=4;
        for i:=4 to 7 do
          if NuGoal[i]>0 then
          begin
            case i of
              4 : begin s:='planets ';   ships:=NuScore[player,1] end;
              5 : begin s:='ships ';     ships:=NuScore[player,3]+NuScore[player,4] end;
              6 : begin s:='starbases '; ships:=NuScore[player,2] end;
              7 : begin s:='military ';  ships:=NuScore[player,5] end;
            end;
            s:=s+NStr0(ships)+'/'+NStr0(NuGoal[i]);
            if ships>=NuGoal[i] then SetColor(LightGreen) else SetColor(Yellow);
            OutTextXY(j,428,s);
            inc(j,(Length(s)+3)*8);
          end;
        if NuGoal[8]>0 then begin SetColor(LightGray); OutTextXY(j,428,'battles won '+NStr0(NuGoal[8])) end;
      end;
      SetColor(LightGray);
      OutTextXY(0,468,'Up/Down - player  Enter - mail  P - player  A - advantages  F1 - help  Esc');
      SetColor(White);
      OutTextXY(0,468,'Up/Down           Enter         P           A               F1         Esc');
    end;
    repeat
      chh:=ReadKey;
      if rows>0 then
      case chh of
        $4800 : if cur>1 then begin dec(cur); DrawRow(cur+1); DrawRow(cur); Guess(row[cur]) end;
        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur); Guess(row[cur]) end;
        ord('a'),ord('A') : begin NuAdvList(row[cur]); chh:=0; again:=Yes end;   {4.1.23}
        $3B00 : begin helpscr:=16; ClearDevice; Help; helpscr:=7; chh:=0; again:=Yes end;   {4.1.24}
        13    : if row[cur]<>player then begin ScoreJump:=$2000; NuChatJump:=row[cur]; chh:=27 end;   {4.1.66: the mail page (Alt-D)}
        ord('-'),ord('_') : begin                                {4.1.66: an older turn}
                              i:=ht-1;
                              while (i>0) and (TSearch(i)<>nil) and not LoadTurn(i) do dec(i);
                              if (i>0) and (TSearch(i)<>nil) then begin ht:=i; MakeRows end;
                              chh:=0; again:=Yes;
                            end;
        ord('+'),ord('=') : begin                                {4.1.66: a newer turn}
                              i:=ht+1;
                              while (i<TTurn^.turn) and not LoadTurn(i) do inc(i);
                              if i<=TTurn^.turn then begin if i=TTurn^.turn then LoadTurn(i); ht:=i; MakeRows end;
                              chh:=0; again:=Yes;
                            end;
        ord('p'),ord('P') : begin PProfLoad; PProfPage(row,rows,cur); helpscr:=7; chh:=0; again:=Yes end;   {4.1.66: the player page}
      end;
    until (chh=27) or (chh=ord('n')) or (chh=ord('N')) or again;
    until not again;
    Move(svS,NuScore,SizeOf(svS)); Move(svB,NuBonus,SizeOf(svB));   {4.1.66: back to the current turn}
  end;

End.
