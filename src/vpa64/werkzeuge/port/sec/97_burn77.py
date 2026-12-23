# ==== 4.1.77: Burn with the sum (C) 2026 by Steffen Frey, MPL 2.0 ====
# "44+24 = 68kt" - the movement and cloak fuel with the total
f = 'vpa/screen.pas'; s = load(f)
s = lit(f, "            s1:=NStr0(i-CloakBurnSum)+'+'+NStr0(CloakBurnSum);",
           "            s1:=NStr0(i-CloakBurnSum)+'+'+NStr0(CloakBurnSum)+'='+NStr0(i);   {4.1.77: with the sum}", s)
s = lit(f, "          if i>0 then OutTextXY(MX0,152,'Burn: '+s1+' kt') else",
           """          if (i>0) and (Pos('=',s1)>0) then OutTextXY(MX0,152,'Burn: '+s1+'kt') else   {4.1.77: 45+24=69kt}
          if i>0 then OutTextXY(MX0,152,'Burn: '+s1+' kt') else""", s)
save(f, s)
