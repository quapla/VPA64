# ==== 4.1.79: stop construction sells the parts again (C) 2026 by Steffen Frey, MPL 2.0 ====
# Since 4.1.65 BuildPart keeps the parts of the current order, so CancelBuild sold nothing:
# the order was still there.  Now the order goes first, then its parts.
f = 'vpa/building.pas'; s = load(f)
s = lit(f, """procedure CancelBuild;
  var   bldN0   : array [bldType] of byte;
        j0      : bldType;
""", """procedure CancelBuild;
  var   bldN0   : array [bldType] of byte;
        j0      : bldType;
        oH,oE,oW,oWn,oT,oTn : byte;     {4.1.79: the order that is stopped}
""", s)
s = lit(f, """      with lbase^ do
      begin
        bldN[bldH]:=cHl;
        j:=bldH;
        BuildPart(-1);
        bldN[bldE]:=cEl;
        j:=bldE;
        BuildPart(-Hulls[RaceHull[myrace,cHl]].engines);
        if cWl<>0 then
        begin
          bldN[bldW]:=cWl;
          j:=bldW;
          BuildPart(-cWn);
        end;
        if cTl<>0 then
        begin
          bldN[bldT]:=cTl;
          j:=bldT;
          BuildPart(-cTn);
        end;
        cHl:=0; cEl:=0;
        cWl:=0; cWn:=0;
        cTl:=0; cTn:=0;
      end;
""", """      with lbase^ do
      begin                             {4.1.79: first the order, then its parts (BuildPart keeps the parts of an order)}
        oH:=cHl; oE:=cEl; oW:=cWl; oWn:=cWn; oT:=cTl; oTn:=cTn;
        cHl:=0; cEl:=0;
        cWl:=0; cWn:=0;
        cTl:=0; cTn:=0;
      end;
      bldN[bldH]:=oH;
      j:=bldH;
      BuildPart(-1);
      if oE<>0 then
      begin
        bldN[bldE]:=oE;
        j:=bldE;
        BuildPart(-Hulls[RaceHull[myrace,oH]].engines);
      end;
      if oW<>0 then
      begin
        bldN[bldW]:=oW;
        j:=bldW;
        BuildPart(-oWn);
      end;
      if oT<>0 then
      begin
        bldN[bldT]:=oT;
        j:=bldT;
        BuildPart(-oTn);
      end;
""", s)
save(f, s)
