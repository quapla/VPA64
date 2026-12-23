# 4.1.80: PHost command messages: the block of a command was 4 bytes too small in 64 bits
f='cc/phostm.pas'; s=load(f)
s=lit(f,"CONST phostcommand_Fixed1 = 9;   { Next + Cmd + Id + Arg[0] }","CONST phostcommand_Fixed1 = SizeOf(Pointer)+5;   { Next + Cmd + Id + Arg[0] }  {4.1.80: was 9, right only for 4 byte pointers}",s)
save(f,s)
