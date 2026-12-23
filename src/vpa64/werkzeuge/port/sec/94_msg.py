# ==== 4.1.75 C2: VPA64.MSG line search "n+" / "[text]+" (C) 2026 by Steffen Frey, MPL 2.0 ====
# 40: the planets.nu message rules took values at fixed line numbers (Dark Sense: "ID 9,[ID#]").
#     c2nu wraps the text at 40 characters, so a long planet/race name moves the value one line
#     down -> "Bad string position" and the data of the message was lost.
#     New line form in VPA64.MSG (old files unchanged):
#       9+,[str]       the first line from line 9 on that contains str
#       [text]+,[str]  the first line from the line with "text" on that contains str
#       [text]+n,...   the n-th line after the line with "text" (fixed, no search)
#     The position part ([str]) is searched only in that one first position call; the end
#     marker of a name (third part) is taken from the same line as before.

f = 'vpa/msgread.pas'; s = load(f)

s = lit(f, """        writeUtilData : boolean;

  procedure Warning (s:string; cancel:boolean);""",
"""        writeUtilData : boolean;
        lplus   : boolean;      {4.1.75: line given as "9+" or "[text]+": search the line}
        lplusk  : byte;         {4.1.75: the line found by that search (0: none)}

  procedure Warning (s:string; cancel:boolean);""", s)

s = lit(f, """  function GetLinePos (LineNo:byte; before:boolean) : byte;
    var k       : byte;
        ss      : string[79];
        lss     : byte absolute ss;
    begin
      Parse(s,ss,','); RTrim(ss);
      GetLinePos:=0;
      if ss[1]<>'[' then""",
"""  function GetLinePos (LineNo:byte; before:boolean) : byte;
    var k       : byte;
        ss      : string[79];
        lss     : byte absolute ss;
        scan    : boolean;      {4.1.75}
        loffs   : int;          {4.1.75: "+n" after "[text]"}
    begin
      Parse(s,ss,','); RTrim(ss);
      GetLinePos:=0;
      {4.1.75: "9+" or "[text]+" - the next position ([str]) is searched from that line on}
      scan:=lplus and (LineNo<>0);
      loffs:=0;
      if LineNo=0 then
      begin
        lplus:=No; lplusk:=0;
        if (lss>1) and (ss[lss]='+') then begin dec(lss); RTrim(ss); lplus:=Yes end
        else begin                      {4.1.75: "[text]+n" - n lines after the line with text}
          k:=Pos(']+',ss);
          if (k>1) and (k+1<lss) then
          begin
            loffs:=Value(Copy(ss,k+2,lss-k-1));
            if loffs<=0 then begin Warning('Syntax error',Yes); Exit end;
            lss:=k;
          end;
        end;
      end
      else lplus:=No;
      if lss=0 then begin Warning('Syntax error',Yes); Exit end;   {4.1.75: empty part}
      if ss[1]<>'[' then""", s)

s = lit(f, """        else begin                      { searching for pos in line }
          k:=PosInStr(ss,mm.text[LineNo]);
          if (k<>0) and not before then inc(k,lss);""",
"""        else begin                      { searching for pos in line }
          if scan then                  {4.1.75: first line from LineNo on with the string}
          begin
            k:=0; lplusk:=LineNo;
            while (k=0) and (lplusk<=mm.lines) do
            begin
              k:=PosInStr(ss,mm.text[lplusk]);
              if k=0 then inc(lplusk);
            end;
            if k=0 then lplusk:=0;
          end
          else k:=PosInStr(ss,mm.text[LineNo]);
          if (k<>0) and not before then inc(k,lss);""", s)

s = lit(f, """          repeat inc(k) until (k>mm.lines) or (PosInStr(ss,mm.text[k])<>0);
          if k>mm.lines then k:=0;""",
"""          repeat inc(k) until (k>mm.lines) or (PosInStr(ss,mm.text[k])<>0);
          if k>mm.lines then k:=0;
          if (k<>0) and (loffs>0) then  {4.1.75: "[text]+n"}
          begin
            inc(k,loffs);
            if k>mm.lines then k:=0;
          end;""", s)

# Check: take the line found by the search
s = lit(f, """          i:=GetLinePos(k,No);
          if i=0 then
            begin mt:=mUnknown; Continue end;
          if ls=0 then Continue;        { no str specified }""",
"""          i:=GetLinePos(k,No);
          if i=0 then
            begin mt:=mUnknown; Continue end;
          if lplusk<>0 then k:=lplusk;  {4.1.75: "9+" / "[text]+"}
          if ls=0 then Continue;        { no str specified }""", s)

# fields: the same
s = lit(f, """          i:=GetLinePos(k,No);
          if i=0 then
            begin Warning('Bad string position',Yes); Continue end;""",
"""          i:=GetLinePos(k,No);
          if i=0 then
            begin Warning('Bad string position',Yes); Continue end;
          if lplusk<>0 then k:=lplusk;  {4.1.75: "9+" / "[text]+"}""", s)

save(f, s)

# A field that is not found ("Bad string position") keeps its warning and drops only that rule;
# the next rules are still tried for the message and all other messages are read. 4.1.75: a rule
# starts with the values of a fresh message, so values of a failed rule (owner, id ...) do not
# leak into the next rule that matches the same message.
f = 'vpa/msgread.pas'; s = load(f)
s = lit(f, """          else begin
            fl:=MsgFl[mt];
            keep:=No;
          end;""",
"""          else begin
            fl:=MsgFl[mt];
            keep:=No;
            id:=0; owner:=-1;           {4.1.75: as for a fresh message (a failed rule left values)}
            dist:=-1; sdist:=-1; minesDest:=-1;
            x:=0; y:=0; x2:=-1; y2:=-1; radius:=-1;
          end;""", s)
save(f, s)
