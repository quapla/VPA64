# 4.1.71 (db): PHost repair reports (UTIL.DAT record 56) in the database (REPR block)
# and on the message screen (F3: HOST REPORTS row); VPA-Linux databases are taken over.
#
# The REPR block, the RepairRec layout, ClearRepairs/AddRepair and the text of the report
# are taken from VPA-Linux commits 56d6239 and 5c4fc99, (c) 2026 Pablo Romano Gomez
# (fixes to VPA files: MPL 2.0). The block format is the same as in VPA-Linux, so a REPR
# block of a VPA-Linux database (DB version 6, copied unchanged by ConvertDatabase6)
# is read as it is.

# ---------------------------------------------------------------- vpadata.pas
f = 'vpa/vpadata.pas'; s = load(f)
s = lit(f, "        BuildQData    = array[0..NUM_PLANETS] of int;      {0: Last Base that built, 1..NUM: 1 = built}\n",
"""        BuildQData    = array[0..NUM_PLANETS] of int;      {0: Last Base that built, 1..NUM: 1 = built}
        {4.1.71: PHost repair report (UTIL.DAT record 56), kept in the REPR block of the database.
         Taken from VPA-Linux 56d6239, (c) 2026 Pablo Romano Gomez (MPL 2.0); same layout there.}
        RepairRec     = record
                          sid, reason, unitid, damage, crew : int;
                        end;
        RepairArr     = array[1..NUM_SHIPS] of RepairRec;
""", s)
s = lit(f, "                            buildQ         : ^BuildQData;       {last Base that built}\n                          end;\n",
"""                            buildQ         : ^BuildQData;       {last Base that built}
                            repnum         : int;               {4.1.71: # of repair reports (REPR)}
                            repair         : ^RepairArr;        {4.1.71: only repnum entries allocated}
                          end;
""", s)
s = lit(f, "        FL_TAG  = $454C4946;    { FILE  4.1.66: a working file of the turn - name, then the bytes }\n",
"""        FL_TAG  = $454C4946;    { FILE  4.1.66: a working file of the turn - name, then the bytes }
        RP_TAG  = $52504552;    { REPR  4.1.71: PHost repair reports, N*10 bytes (as in VPA-Linux 56d6239) }
""", s)
s = lit(f, "procedure NewBuildQData(t : tptr);\nprocedure PutBuildQ(pid, exp : int);\n",
"""procedure NewBuildQData(t : tptr);
procedure PutBuildQ(pid, exp : int);
procedure ClearRepairs(t : tptr);                           {4.1.71}
procedure AddRepair(t : tptr; const r : RepairRec);         {4.1.71}
""", s)
# implementation: after PutBuildQ
i = s.index("procedure PutBuildQ(pid, exp : int);\n  begin")
j = s.index("    end;\n  end;\n", i) + len("    end;\n  end;\n")
s = s[:j] + """
{4.1.71: repair reports of a turn. Taken from VPA-Linux 56d6239,
 (c) 2026 Pablo Romano Gomez (MPL 2.0).}
procedure ClearRepairs(t : tptr);
  begin
    if (t=nil) or (t^.data=nil) then Exit;
    with t^.data^ do
    begin
      if repair<>nil then FreeMem(repair, long(repnum)*SizeOf(RepairRec));
      repair:=nil;
      repnum:=0;
    end;
  end;

{4.1.71: one more report; the data come unchecked from UTIL.DAT or the database,
 ship ids out of range are dropped}
procedure AddRepair(t : tptr; const r : RepairRec);
  var   p       : ^RepairArr;
  begin
    if (t=nil) or (t^.data=nil) then Exit;
    if (r.sid<1) or (r.sid>NUM_SHIPS) then Exit;
    with t^.data^ do
    begin
      if repnum>=NUM_SHIPS then Exit;
      GetMem(p, long(repnum+1)*SizeOf(RepairRec));
      if repair<>nil then
      begin
        Move(repair^, p^, long(repnum)*SizeOf(RepairRec));
        FreeMem(repair, long(repnum)*SizeOf(RepairRec));
      end;
      repair:=p;
      inc(repnum);
      repair^[repnum]:=r;
    end;
  end;
""" + s[j:]
s = lit(f, "      if planetexp<>nil then Dispose(planetexp);\n    end;\n    Dispose(t^.data);\n",
"""      if planetexp<>nil then Dispose(planetexp);
    end;
    ClearRepairs(t);                    {4.1.71}
    Dispose(t^.data);
""", s)
s = lit(f, """          BlockRead(f,BuildQ^,i);
          Seek(f,fp+b.size);
        end else
        if b.tag<>T_TAG then
""", """          BlockRead(f,BuildQ^,i);
          Seek(f,fp+b.size);
        end else
        if b.tag=RP_TAG then            {4.1.71: repair reports (also from VPA-Linux databases)}
        begin
          ClearRepairs(t);
          k:=b.number;
          if long(k)*SizeOf(RepairRec)>b.size then k:=b.size div SizeOf(RepairRec);
          for i:=1 to k do
          begin
            BlockRead(f,rep,SizeOf(RepairRec));
            AddRepair(t,rep);
          end;
          Seek(f,fp+b.size);
        end else
        if b.tag<>T_TAG then
""", s)
s = lit(f, """        f       : file;
        isxyplan: boolean;
  function NoMem (m:word) : boolean;
""", """        f       : file;
        isxyplan: boolean;
        rep     : RepairRec;            {4.1.71}
  function NoMem (m:word) : boolean;
""", s)
s = lit(f, "    Writeln('Converting VPA database to the 4.0 format (one time)...');\n",
           "    Writeln('Converting VPA database to the 4.0 format (one time)...');\n"
           "    {4.1.71: also databases of VPA-Linux (version 6 as well); its REPR blocks are copied as they are}\n", s)
save(f, s)

# ---------------------------------------------------------------- vpaexit.pas
f = 'vpa/vpaexit.pas'; s = load(f)
s = lit(f, "const   KnownTagN\t= 23;\n", "const   KnownTagN\t= 24;   {4.1.71: REPR}\n", s)
s = lit(f, "        SEXP_TAG,PEXP_TAG,BQ_TAG,NS_TAG,FL_TAG );   {4.1.66: NUSC, FILE}\n",
           "        SEXP_TAG,PEXP_TAG,BQ_TAG,NS_TAG,FL_TAG,RP_TAG );   {4.1.66: NUSC, FILE; 4.1.71: REPR}\n", s)
s = lit(f, """        BlockWrite(f,BuildQ^,Sizeof(BuildQ^));
        IF IOResult<>0 then RunError(252);
      end;
""", """        BlockWrite(f,BuildQ^,Sizeof(BuildQ^));
        IF IOResult<>0 then RunError(252);
      end;

      if (repnum>0) and (repair<>nil) then begin  {4.1.71: repair reports, as in VPA-Linux 56d6239}
        b.tag := RP_TAG;
        b.size := long(repnum)*SizeOf(RepairRec);
        b.number := repnum;
        BlockWrite(f,b,Sizeof(b));
        BlockWrite(f,repair^,b.size);
        IF IOResult<>0 then RunError(252);
      end;
""", s)
save(f, s)

# ---------------------------------------------------------------- vpainit.pas
f = 'vpa/vpainit.pas'; s = load(f)
s = lit(f, """      TEnd^.data:=TTurn^.data;  { copy last turn's data into today's }
      TTurn^.data:=nil;
""", """      TEnd^.data:=TTurn^.data;  { copy last turn's data into today's }
      TTurn^.data:=nil;
      ClearRepairs(TEnd);       {4.1.71: the repair reports of the last turn are not today's}
""", s)
save(f, s)

# ---------------------------------------------------------------- simul.pas (copies of turn data)
f = 'vpa/simul.pas'; s = load(f)
s = lit(f, """      if buildQ<>nil then begin New(buildQ); buildQ^:=src^.buildQ^ end;
    end;
    CopyTD:=d;
""", """      if buildQ<>nil then begin New(buildQ); buildQ^:=src^.buildQ^ end;
      if (repair<>nil) and (repnum>0) then       {4.1.71}
      begin
        GetMem(repair,long(repnum)*SizeOf(RepairRec));
        Move(src^.repair^,repair^,long(repnum)*SizeOf(RepairRec));
      end
      else begin repair:=nil; repnum:=0 end;
    end;
    CopyTD:=d;
""", s)
s = lit(f, """      if buildQ<>nil then Dispose(buildQ);
    end;
    Dispose(p);
""", """      if buildQ<>nil then Dispose(buildQ);
      if repair<>nil then FreeMem(repair,long(repnum)*SizeOf(RepairRec));   {4.1.71}
    end;
    Dispose(p);
""", s)
save(f, s)

# ---------------------------------------------------------------- msgread.pas: UTIL record 56
f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, "        util_surr : Util19Surrender ABSOLUTE util_buf;\n",
"""        util_surr : Util19Surrender ABSOLUTE util_buf;
        util_rep  : Util56Repair ABSOLUTE util_buf;   {4.1.71}
        rep       : RepairRec;                        {4.1.71}
""", s)
s = lit(f, """      UTIL_DAT:='UTIL'+pls+'.DAT';
      if not OpenRW(f,UTIL_DAT,No) then Exit;
      Writeln('Reading ',addir,UTIL_DAT,'...');
""", """      UTIL_DAT:='UTIL'+pls+'.DAT';
      if not OpenRW(f,UTIL_DAT,No) then Exit;
      {4.1.71: PHost only - UTIL.DAT read again: its repair reports replace those from the database}
      if (race=player) and PHOST and not Addon.NU then ClearRepairs(TEnd);
      Writeln('Reading ',addir,UTIL_DAT,'...');
""", s)
s = lit(f, "          40    : begin                       { Web drain complete }\n",
"""          56    : if (race=player) and PHOST and (not Addon.NU) and (uh.rsize>=SizeOf(util_rep)) then
                  begin                 {4.1.71: repair report (PHost 3.4k/4.0i+), taken from VPA-Linux 56d6239}
                    BlockRead(f,util_rep,SizeOf(util_rep));
                    rep.sid:=util_rep.sid;
                    rep.reason:=util_rep.reason;
                    rep.unitid:=util_rep.repairer_id;
                    rep.damage:=util_rep.damage;
                    rep.crew:=util_rep.crew;
                    AddRepair(TEnd,rep);
                  end;
          40    : begin                       { Web drain complete }
""", s)
save(f, s)

# ---------------------------------------------------------------- messages.pas: HOST REPORTS row
# (VPA-Linux 56d6239/5c4fc99; here the row comes last, so the numbers of the other types stay)
f = 'vpa/messages.pas'; s = load(f)
s = lit(f, "\tMsgType\t= (m_In,m_Out,m_VCR);\n", "\tMsgType\t= (m_In,m_Out,m_VCR,m_Rpt);\t{4.1.71: m_Rpt = host reports (UTIL.DAT)}\n", s)
s = lit(f, "const\tnmsg    : array [MsgType] of word = (0,0,0);", "const\tnmsg    : array [MsgType] of word = (0,0,0,0);", s)
s = lit(f, "\tmsgn\t: array [MsgType] of word = (1,1,1);", "\tmsgn\t: array [MsgType] of word = (1,1,1,1);", s)
s = lit(f, "\tIOMY\t: array [MsgType] of byte = (0,30,60);\n", "\tIOMY\t: array [MsgType] of byte = (0,22,44,66);\t{4.1.71: four rows}\n", s)
s = lit(f, "\tCRChar\t: array [MsgType] of char = 'mev';\n", "\tCRChar\t: array [MsgType] of char = 'mevm';\n", s)
s = lit(f, "\tMHStr\t: array [MsgType] of str8 = ('INCOMING','OUTGOING','VCR');\n\tMVStr\t: array [boolean] of string[7] = ('MESSAGE','RECORD');\n",
           "\tMHStr\t: array [MsgType] of str8 = ('INCOMING','OUTGOING','VCR','HOST');\n\tMVStr\t: array [MsgType] of string[7] = ('MESSAGE','MESSAGE','RECORD','REPORT');\t{4.1.71}\n", s)
s = lit(f, "procedure OpenMsgFile;\n  begin\n", "procedure OpenMsgFile;\n  begin\n    if msgt=m_Rpt then Exit;\t{4.1.71: the reports are in memory (TurnData)}\n", s)
s = lit(f, "MHStr[io]+' '+MVStr[io=m_VCR]));", "MHStr[io]+' '+MVStr[io]));", s)
s = lit(f, "    for ii:=m_In to m_VCR do WriteMsgLine(ii);\n    if nm1[m_In] or nm1[m_Out] or nm1[m_VCR]<>0 then DrawMsgRectangle;\n",
           "    for ii:=m_In to m_Rpt do WriteMsgLine(ii);\n    if nm1[m_In] or nm1[m_Out] or nm1[m_VCR] or nm1[m_Rpt]<>0 then DrawMsgRectangle;\n", s)
s = lit(f, """		    WriteLine(1,'<<< Visual Combat Recording >>>');
		    di:=2;
		  end;
""", """		    WriteLine(1,'<<< Visual Combat Recording >>>');
		    di:=2;
		  end;
	m_Rpt	: begin			{4.1.71}
		    TextAttr:=cMsg xor 8;
		    WriteLine(1,text[1]);
		    j:=2;
		    di:=0;
		  end;
""", s)
s = lit(f, "procedure GetMessage (n:word; var m:Msg; io:MsgType);\n  var\ti\t: int;\n  begin\n",
"""{4.1.71: text of a PHost repair report (UTIL.DAT record 56). PHost sends no message for it;
 VPA writes it from the record and the ship of that turn. Taken from VPA-Linux 56d6239,
 (c) 2026 Pablo Romano Gomez (MPL 2.0).}
procedure GetRptMessage (n:word; var m:Msg);
  var	r	: RepairRec;
	sp	: sptr;
	s	: string[40];
  procedure AddL (const s:string);
    begin
      if m.lines<20 then begin inc(m.lines); m.text[m.lines]:=Copy(s,1,40) end;
    end;
  function ShipStr (id:int) : string;
    var	sp1	: sptr;
	s1	: string[20];
    begin
      sp1:=nil;
      if (id>=1) and (id<=NUM_SHIPS) then sp1:=TTurn^.data^.ship[id];
      if sp1<>nil then begin s1:=sp1^.name; ShipStr:=ITrim(s1)+' #'+NStr(id) end
		  else ShipStr:='ship #'+NStr(id);
    end;
  function PlanStr (id:int) : string;
    var	s1	: string[20];
    begin
      if (id>=1) and (id<=NUM_PLANETS) and (PlanName<>nil) then
	begin s1:=PlanName^[id]; PlanStr:=ITrim(s1)+' #'+NStr(id) end
      else PlanStr:='planet #'+NStr(id);
    end;
  begin
    m.lines:=0;
    with TTurn^.data^ do
    begin
      if (repair=nil) or (n<1) or (n>repnum) then Exit;
      r:=repair^[n];
      sp:=ship[r.sid];
    end;
    AddL('<<< Repair Report >>>');
    AddL('');
    if sp<>nil then begin s:=sp^.name; AddL(ITrim(s)) end;
    AddL('ID # '+NStr(r.sid));
    case r.reason of
      0 : AddL('Supply repair');
      1 : begin AddL('Starbase Fix order'); AddL('at '+PlanStr(r.unitid)) end;
      2 : AddL('Self Repair mission');
      3 : begin AddL('Super Refit mission'); AddL('at '+PlanStr(r.unitid)) end;
      4 : begin AddL('Repair Ship mission'); AddL('by '+ShipStr(r.unitid)) end;
      else AddL('Repair (reason '+NStr0(r.reason)+')');
    end;
    if r.damage>0 then AddL('Damage repaired: '+NStr(r.damage)+'%');
    if (r.reason=0) and (r.damage>0) then AddL('Supplies used: '+NStr(5*long(r.damage)));
    if r.crew>0 then AddL('Crew given: '+NStr(r.crew));
    if (sp<>nil) and (sp^.damage>=0) then AddL('Damage is now at '+NStr0(sp^.damage)+'%');
    AddL('');
    AddL('(written by VPA from UTIL.DAT)');
    if sp<>nil then msgobj:=r.sid or LockS;
  end;

procedure GetMessage (n:word; var m:Msg; io:MsgType);
  var	i	: int;
  begin
""", s)
s = lit(f, """    if io=m_VCR then
    begin
      GetVCRMessage(n,m);
      m_to:=0;
      Exit;
    end;
""", """    if io=m_VCR then
    begin
      GetVCRMessage(n,m);
      m_to:=0;
      Exit;
    end;
    if io=m_Rpt then			{4.1.71}
    begin
      GetRptMessage(n,m);
      m_to:=0;
      Exit;
    end;
""", s)
s = lit(f, """      nm[m_VCR]:=TTurn^.data^.vnum;
    end;
    Move(nm,nm1,SizeOf(nm));
""", """      nm[m_VCR]:=TTurn^.data^.vnum;
    end;
    nm[m_Rpt]:=TTurn^.data^.repnum;	{4.1.71: in memory, for every turn}
    Move(nm,nm1,SizeOf(nm));
""", s)
s = lit(f, """    for ii:=m_In to m_VCR do
      if nm1[ii]=0 then msgn[ii]:=0
""", """    for ii:=m_In to m_Rpt do
      if nm1[ii]=0 then msgn[ii]:=0
""", s)
s = lit(f, "\t  if nm1[m_VCR]>0 then msgt:=m_VCR else msgt:=m_In;\n",
           "\t  if nm1[m_VCR]>0 then msgt:=m_VCR else\n\t    if nm1[m_Rpt]>0 then msgt:=m_Rpt else msgt:=m_In;\n", s)
s = lit(f, """	$5000	: if msgt<>m_VCR then
		  begin
		    repeat msgt:=succ(msgt) until (nm1[msgt]>0) or (msgt=m_VCR);
""", """	$5000	: if msgt<>m_Rpt then
		  begin
		    repeat msgt:=succ(msgt) until (nm1[msgt]>0) or (msgt=m_Rpt);
""", s)
save(f, s)
