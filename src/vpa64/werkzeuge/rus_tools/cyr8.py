import re,sys
s=open('/home/claude/ref/vpa-linux/VENDOR/fontdata.inc',encoding='latin-1').read()
b=[int(x,2) for x in re.findall(r'%([01]{8})',s)]
assert len(b)==2048
up=b[1024:]
open('/home/claude/w32_rus/tools/cyr8.bin','wb').write(bytes(up))
def show(c):
  g=b[c*8:c*8+8]; return [''.join('#' if r&(0x80>>i) else '.' for i in range(8)) for r in g]
for c in [0x80,0x81,0x8e,0x9f,0xa0,0xae,0xe0,0xef,0xf0,0xf1]:
  print(hex(c),' '.join(show(c)))
