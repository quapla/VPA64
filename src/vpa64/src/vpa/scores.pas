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

Implementation

uses	ptcgraph,StrF,Screen,Mouse,Keyboard,NuGame;   {4.1.20}

const	RaceColor	: array [1..11] of byte =
			(White,Yellow,LightGreen,Brown,Cyan,LightMagenta,
			 LightGray,LightRed,Magenta,LightBlue,LightCyan);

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
      Line(640-22*8,9,637-8,9);
      if PHOST then s:='' else s:='P.B.P.';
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
        SetColor(LightGray);
        s:=NuWinInfo(TTurn^.score[player,1]);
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
      chh:=ReadKey;
      case chh of
	ord('n'),ord('N')       {4.1.22}
		: if Addon.NU and NuInfo then begin NuTable; DrawFirst end;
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
        if (code<>0) or (id<>r) then Continue;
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
      Line(640-20*8,9,637-8,9);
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
procedure NuDiplomacy;
  const LX   : array [-1..4] of int = (33,39,44,49,54,60);
        LN   : array [-1..4] of string[5] = ('Block','None','Amb.','Safe','Intel','Ally');
        Y0   = 56;
  var   RName  : array [1..11,1..20] of char;
        f      : file;
        row    : array [1..11] of byte;
        rows,cur,i : int;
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
        OutTextXY(18*8,y,Copy(name,1,14));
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
        if (lfrom>=4) and (lnew>=4) then SetColor(LightCyan)
        else if (lfrom>=2) and (lnew>=2) then SetColor(LightGreen)
        else if lfrom<0 then SetColor(LightRed)
        else SetColor(LightGray);
        OutTextXY(66*8,y,NuRelName(lfrom));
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
    begin
      y:=Y0+rows*16+8;
      Clear(0,y,639,y+71);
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
      Line(640-18*8,9,637-8,9);
      SetColor(LightGray);
      if canEdit then
      begin
        OutTextXY(0,14,'Up/Down - player  Left/Right - level  Enter - messages  A - advantages  F1  Esc');
        SetColor(White);
        OutTextXY(0,14,'Up/Down           Left/Right          Enter             A               F1  Esc');
      end
      else OutTextXY(0,14,'View only.   Enter - messages   A - advantages   Esc - leave');
      SetColor(LightGray);
      OutTextXY(4,36,'Race');
      OutTextXY(18*8,36,'Player');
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
  procedure Chat (r:int);
    const MaxM = 200;
          W    = 52;                        { characters in one line of a message }
    type  TMsg = record
                   dir  : char;             { I in, O out, P public, Q queued }
                   turn : int;
                   date : string[16];
                   txt  : AnsiString;
                 end;
    var   m      : array [1..MaxM] of TMsg;
          n,top  : int;
          note   : string[60];
          k      : word;
          inp    : AnsiString;
          rs     : string[20];

    function Field (var l:AnsiString) : AnsiString;
      var p : int;
      begin
        p:=Pos(#9,l);
        if p=0 then p:=Length(l)+1;
        Field:=Copy(l,1,p-1);
        Delete(l,1,p);
      end;

    procedure Load;
      var t    : text;
          l,a  : AnsiString;
          d    : char;
          tu,ra,code,pass : int;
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
              Val(Field(l),tu,code);
              a:='';
              if pass=2 then d:='O' else d:='Q';
              if (pass=2) and (tu<>TTurn^.turn) then Continue;  { older ones come back with the turn }
            end;
            Val(Field(l),ra,code);
            if (ra<>r) or (l='') or (n>=MaxM) then Continue;
            inc(n);
            m[n].dir:=d; m[n].turn:=tu; m[n].date:=Copy(a,1,16); m[n].txt:=l;
          end;
          Close(t);
        end;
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
        OutTextXY((Length(rs)+2)*8,0,NuRel[r].name);
        SetColor(White);
        OutTextXY(640-16*8,0,'M E S S A G E S');
        Line(640-16*8,9,637-8,9);
        SetColor(LightGray);
        OutTextXY(0,14,'Note: ');
        SetColor(Yellow);
        OutTextXY(6*8,14,note);
        SetColor(DarkGray);
        Line(0,26,639,26);
        Line(0,440,639,440);
        { the newest messages that fit, counted back from "top" }
        y:=436; first:=top+1;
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
          if m[i].dir in ['O','Q'] then x:=639-(W+2)*8 else x:=0;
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
            'P' : s:=s+'  to all';
          end;
          OutTextXY(x+8,y+2,s);
          if m[i].dir='P' then SetColor(LightGray) else SetColor(White);
          for j:=0 to cnt-1 do
          begin
            Wrap(m[i].txt,j+1,wl);
            OutTextXY(x+8,y+11+j*10,wl);
          end;
          inc(y,cnt*10+14);
        end;
        if n=0 then begin SetColor(LightGray); OutTextXY(8,40,'No messages.') end;
        SetColor(LightGray);
        OutTextXY(0,468,'Enter - write   N - note   PgUp/PgDn - older/newer   F1 - help   Esc - back');
        SetColor(White);
        OutTextXY(0,468,'Enter           N          PgUp/PgDn                 F1          Esc');
        if first>1 then begin SetColor(DarkGray); OutTextXY(640-11*8,14,'more: PgUp') end;
      end;

    procedure Write1;
      var t : text;
          kk : word;
      begin
        inp:='';
        repeat
          Clear(0,444,639,479);
          SetColor(Yellow);
          OutTextXY(0,444,'> '+Copy(inp,1,76));
          OutTextXY(0,454,'  '+Copy(inp,77,76));
          OutTextXY(0,464,'  '+Copy(inp,153,76)+'_');
          SetColor(LightGray);
          OutTextXY(640-30*8,474-8,'Enter - queue   Esc - cancel');
          kk:=ReadKey;
          if (kk>=32) and (kk<=255) and (Length(inp)<228) then inp:=inp+chr(kk)
          else if (kk=8) and (inp<>'') then Delete(inp,Length(inp),1);
        until (kk=13) or (kk=27);
        if (kk=13) and (inp<>'') then
        begin
          if IOResult<>0 then ;
          Assign(t,addir+'VPA64CHAT.OUT');
          {$I-} Append(t); {$I+}
          if IOResult<>0 then begin {$I-} Rewrite(t); {$I+} end;
          if IOResult=0 then
          begin
            WriteLn(t,TTurn^.turn,#9,r,#9,inp);
            Close(t);
          end;
        end;
      end;

    begin
      rs:=RName[r]; Trim(rs);
      Load; LoadNote;
      top:=n;
      Draw;
      repeat
        k:=ReadKey;
        case k of
          $4900 : if top>1 then begin dec(top); Draw end;
          $5100 : if top<n then begin inc(top); Draw end;
          13    : if canEdit then begin Write1; Load; top:=n; Draw end;
          $3B00 : begin helpscr:=18; ClearDevice; Help; helpscr:=17; Draw end;   {4.1.24}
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
      if NuRel[i].known and (i<>player) then begin inc(rows); row[rows]:=i end;
    canEdit:=RWMode and NuHasRel;
    NuRelLoad(addir+'VPA64DIP.INI',TTurn^.turn);
    cur:=1;
    helpscr:=17;                {4.1.24}
    msg:='';
    if not NuHasRel then msg:='No diplomacy data yet: it comes with the next turn fetched by c2nu.pl 0.4.22 or later.';
    DrawAll;
    repeat
      chh:=ReadKey;
      if (rows>0) then
      case chh of
        $4800 : if cur>1 then begin dec(cur); DrawRow(cur+1); DrawRow(cur) end;
        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur) end;
        $4B00 : if canEdit then begin SetLevel(row[cur],NuRel[row[cur]].lnew-1); DrawRow(cur); DrawFoot end;
        $4D00 : if canEdit then begin SetLevel(row[cur],NuRel[row[cur]].lnew+1); DrawRow(cur); DrawFoot end;
        13    : begin Chat(row[cur]); DrawAll end;     {4.1.22}
        ord('a'),ord('A') : begin NuAdvList(row[cur]); DrawAll end;   {4.1.23}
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
      for k:=1 to 20 do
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
    OutTextXY(0,0,'Turn '+NStr(TTurn^.turn));
    OutTextXY(640-18*8,0,'N U   T A B L E');
    Line(640-18*8,9,637-8,9);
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
      s:='Your starbases: '+NStr0(nb)+', without a build order: '+NStr0(idle);
      if NuSetOn('productionqueue') and (idle>0) and (NuSetInt('productionstarbasereward')>0) then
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
      OutTextXY(0,468,'Up/Down - player   A - advantages of this race   F1 - help   Esc - back');
      SetColor(White);
      OutTextXY(0,468,'Up/Down            A                             F1          Esc');
    end;
    repeat
      chh:=ReadKey;
      if rows>0 then
      case chh of
        $4800 : if cur>1 then begin dec(cur); DrawRow(cur+1); DrawRow(cur); Guess(row[cur]) end;
        $5000 : if cur<rows then begin inc(cur); DrawRow(cur-1); DrawRow(cur); Guess(row[cur]) end;
        ord('a'),ord('A') : begin NuAdvList(row[cur]); chh:=0; again:=Yes end;   {4.1.23}
        $3B00 : begin helpscr:=16; ClearDevice; Help; helpscr:=7; chh:=0; again:=Yes end;   {4.1.24}
      end;
    until (chh=27) or (chh=ord('n')) or (chh=ord('N')) or again;
    until not again;
  end;

End.
